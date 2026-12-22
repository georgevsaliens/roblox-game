--!strict
-- The siege simulator (README.md).
--   lune run games/ravenhold/tools/sim/run.luau <gameFolder> [runs] [seed] [out.json] [setting,setting...]
--   lune run games/ravenhold/tools/sim/run.luau sweep <gameFolder> <runs> <seed> <setting,setting...> ...
-- A setting is Name=number: a config number (Balance.ENEMY_HEALTH_PER_WAVE), a
-- service's (EnemyService.DOUBLE_TIME) or a rules module's (Waves.DAMAGE_PER_WAVE).

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Build = require("./Build")
local Crew = require("./Crew")
local Measure = require("./Measure")

local KINDS = { "newcomer", "average", "expert" }
local COPIES = Build.absolute(`{Build.HERE}/../../../../.cache/sim`) -- not in git

local function parse(text: string?): { [string]: number }
	local settings: { [string]: number } = {}
	for _, part in string.split(text or "", ",") do
		if part ~= "" then
			local name, value = string.match(part, "^([%w_%.]+)=(%-?[%d%.]+)$")
			settings[assert(name, `not a setting: {part}`)] = assert(tonumber(value), part)
		end
	end
	return settings
end

local function percent(e: Measure.Estimate): string
	return string.format("%.1f%% (%.1f to %.1f)", e.value * 100, e.low * 100, e.high * 100)
end

local function number(e: Measure.Estimate): string
	return string.format("%.2f (%.2f to %.2f)", e.value, e.low, e.high)
end

local function report(result: any)
	print(`\n{result.folder}\n{result.runs} runs of each kind, seed {result.seed}. In brackets: 95% interval.`)
	for name, value in result.settings do
		print(`  with {name} = {value}`)
	end
	if #result.missing > 0 then
		print(`  not found in the source, baseline value used: {table.concat(result.missing, ", ")}`)
	end
	for _, party in { "1", "2", "4" } do
		print(`\nKnights: {party} ({result.players[party].average.runs} runs of each kind)`)
		print(string.format("%-22s %-25s %-25s %-25s", "", KINDS[1], KINDS[2], KINDS[3]))
		local function line(label: string, get: (any) -> string)
			local cells: { string } = {}
			for _, kind in KINDS do
				table.insert(cells, string.format("%-25s", get(result.players[party][kind])))
			end
			print(string.format("%-22s %s", label, table.concat(cells, " ")))
		end
		line("Mean wave reached", function(p)
			return number(p.meanReached)
		end)
		line("Median wave reached", function(p)
			return number(p.medianReached)
		end)
		line("Wins", function(p)
			return percent(p.wins)
		end)
		line("Lost in waves 1-2", function(p)
			return percent(p.earlyLosses)
		end)
		line("Worst wave's losses", function(p)
			return `{percent(p.worstShare)} w{p.worstWave}`
		end)
		line("Minutes", function(p)
			return number(p.minutes)
		end)
		line("Decisions", function(p)
			return number(p.decisions)
		end)
		line("  one per shop visit", function(p)
			return number(p.visits)
		end)
		line("  per 10 minutes", function(p)
			return number(p.decisionsPer10Minutes)
		end)
		line("Deaths, level", function(p)
			return string.format("%.1f, %.1f", p.deaths, p.level)
		end)
		line("Runs that stalled", function(p)
			return string.format("%.1f%%", p.stalled * 100)
		end)
	end
	print("\nShare of solo runs lost in each wave, %")
	print("wave       " .. string.rep("%5d", 20):format(table.unpack((function()
		local list = {}
		for wave = 1, 20 do
			list[wave] = wave
		end
		return list
	end)())))
	for _, kind in KINDS do
		local cells: { string } = {}
		for _, value in result.players["1"][kind].lossShare do
			table.insert(cells, string.format("%5.1f", value * 100))
		end
		print(string.format("%-11s%s", kind, table.concat(cells)))
	end
	print(`\nSkill gap: experts reach {number(result.gap.ratio)} times as far, {number(result.gap.waves)} waves more`)
	print(`Two runs' line-ups differ by {number(result.variety.lineUps)}`)
	print(`Waves whose omen or champion differs: {percent(result.variety.twists)}`)
	if result.boons then
		local builds, boons = result.builds, result.boons
		print(`Evenness of boons picked (every boon open): {percent(builds.picks)} of the maximum`)
		print(
			`Whole builds: {builds.distinct} different in {builds.runs} runs, {string.format(
				"%.1f%%",
				builds.builds * 100
			)}`
		)
		print(
			string.format(
				"\nEach boon forced to its most stacks, %d runs each; average of all boons %.2f waves, random drafts %.2f",
				boons.runsEach,
				boons.average,
				boons.control
			)
		)
		for _, effect in boons.effects do
			print(
				string.format(
					"  %-15s %6.2f waves  %+6.1f%% over the average boon   %s over random drafts",
					effect.id,
					effect.reached,
					effect.overAverage * 100,
					percent(effect.overNone)
				)
			)
		end
		print(
			`Best boon over the average: {percent(boons.bestOverAverage)}; without the luck of being the best: {string.format(
				"%.1f%%",
				boons.bestOverAverageFair * 100
			)}`
		)
	end
	if result.unlocks then
		local u = result.unlocks
		print(`\nRuns an average player needs for every boon (rank {u.lastBoonRank}): {number(u.everyBoon)}`)
		print(`Runs for the last title (rank {u.lastRank}): {number(u.everyRank)}`)
		local ranks: { string } = {}
		for _, step in u.ranks do
			table.insert(ranks, string.format("%d: %.0f", step.runs, step.rank))
		end
		print(`Rank after so many runs   {table.concat(ranks, "   ")}`)
		print(string.format("Renown a run %.0f, at %d runs a day", u.renownPerRun, u.runsPerDay))
		local n = result.newcomerUnlocks
		print(`A newcomer who never got better: {number(n.everyBoon)} and {number(n.everyRank)} runs`)
	end
end

local function lastBoonRank(build: Build.Build): number
	local rank = 1
	for _, boon in build.config.Boons or {} do
		rank = math.max(rank, boon.rank)
	end
	return rank
end

local function full(folder: string, runs: number, seed: number, out: string?, settings: { [string]: number })
	local copy = `{COPIES}/run-{seed}-{math.floor(os.clock() * 1e6)}`
	local place, rest = Build.patched(folder, settings, copy)
	local build = Build.load(place, rest)
	local groups: { Crew.Group } = {}
	for _, party in { 1, 2, 4 } do
		for _, kind in KINDS do
			table.insert(groups, {
				key = `{party}{kind}`,
				runs = if party == 1 then runs else math.ceil(runs / 5),
				options = { kind = kind, knights = party },
			})
		end
	end
	local open = lastBoonRank(build)
	if build.features.boons then
		local function boonGroup(key: string, count: number, forced: string?)
			local options = { kind = "average", knights = 1, rank = open, forced = forced }
			table.insert(groups, { key = key, runs = count, options = options })
		end
		boonGroup("open", runs, nil)
		boonGroup("control", runs, "none") -- no such boon: every draft is random
		for _, boon in build.config.Boons do
			boonGroup(`boon {boon.id}`, math.ceil(runs / 2), boon.id)
		end
	end
	local rows = Crew.play(place, rest, seed, groups)
	local maxWave = build.config.Balance.MAX_WAVE
	local result: any = {
		folder = Build.absolute(folder),
		settings = settings,
		features = build.features,
		missing = build.missing,
		runs = runs,
		seed = seed,
		players = {},
		gap = Measure.skillGap(rows["1expert"], rows["1newcomer"]),
		variety = Measure.variety(build, seed),
	}
	for _, party in { "1", "2", "4" } do
		result.players[party] = {}
		for _, kind in KINDS do
			result.players[party][kind] = Measure.players(rows[party .. kind], maxWave)
		end
	end
	if build.features.boons then
		local arms: { [string]: { Measure.Row } } = {}
		for _, boon in build.config.Boons do
			arms[boon.id] = rows[`boon {boon.id}`]
		end
		result.builds = Measure.builds(rows.open, #build.config.Boons)
		result.boons = Measure.boons(arms, rows.control)
	end
	if build.features.renown then
		result.unlocks = Measure.unlocks(build, rows["1average"], rows.open, seed)
		result.newcomerUnlocks = Measure.unlocks(build, rows["1newcomer"], rows["1newcomer"], seed)
	end
	if place == copy then
		fs.removeDir(copy)
	end
	report(result)
	if out and out ~= "-" then
		fs.writeFile(out, serde.encode("json", result, true))
		print(`\nWritten to {out}`)
	end
end

-- A row for each setting: the targets of group D, C1 and E3, solo knights only.
local function sweep(folder: string, runs: number, seed: number, texts: { string })
	table.insert(texts, 1, "")
	local groups: { Crew.Group } = {}
	local builds: { Build.Build } = {}
	local copies: { string } = {}
	for i, text in texts do
		local copy = `{COPIES}/sweep-{seed}-{i}-{math.floor(os.clock() * 1e6)}`
		local place, rest = Build.patched(folder, parse(text), copy)
		if place == copy then
			table.insert(copies, copy)
		end
		builds[i] = Build.load(place, rest)
		for _, kind in KINDS do
			table.insert(groups, {
				key = `{i}{kind}`,
				runs = runs,
				options = { kind = kind, knights = 1 },
				folder = place,
				settings = rest,
			})
		end
	end
	local rows = Crew.play(folder, {}, seed, groups)
	print(`{runs} solo runs of each kind for each row, seed {seed}`)
	print("D1 newcomers lost in waves 1-2 | D2 their median wave | D3 experts who win | average players who win")
	print(
		"D4 worst wave for average players | D5 experts over newcomers | C1 decisions | E3 runs to every boon, to the last rank\n"
	)
	print(
		"   D1    D2  (mean)   D3   avg win     D4       D5     C1    E3        average players lost in waves 5, 10, 15, 20"
	)
	for i, text in texts do
		local newcomer = Measure.players(rows[`{i}newcomer`], 20)
		local average = Measure.players(rows[`{i}average`], 20)
		local expert = Measure.players(rows[`{i}expert`], 20)
		local gap = Measure.skillGap(rows[`{i}expert`], rows[`{i}newcomer`])
		local unlocks = if builds[i].features.renown
			then Measure.unlocks(builds[i], rows[`{i}average`], rows[`{i}average`], seed)
			else nil
		print(
			string.format(
				"%5.1f %5.1f %6.1f %6.1f %7.1f   %5.1f w%-2d %5.2f %7.1f   %-8s %4.0f %4.0f %4.0f %4.0f   %s",
				newcomer.earlyLosses.value * 100,
				newcomer.medianReached.value,
				newcomer.meanReached.value,
				expert.wins.value * 100,
				average.wins.value * 100,
				average.worstShare.value * 100,
				average.worstWave,
				gap.ratio.value,
				average.decisions.value,
				if unlocks then string.format("%.0f, %.0f", unlocks.everyBoon.value, unlocks.everyRank.value) else "-",
				average.lossShare[5] * 100,
				average.lossShare[10] * 100,
				average.lossShare[15] * 100,
				average.lossShare[20] * 100,
				if text == "" then "as it is" else text
			)
		)
	end
	for _, copy in copies do
		fs.removeDir(copy)
	end
end

local args = process.args
if args[1] == "work" then
	Crew.work(args[2])
elseif args[1] == "sweep" then
	local texts: { string } = {}
	for i = 5, #args do
		table.insert(texts, args[i])
	end
	sweep(args[2], assert(tonumber(args[3])), assert(tonumber(args[4])), texts)
elseif args[1] then
	full(args[1], tonumber(args[2]) or 500, tonumber(args[3]) or 1, args[4], parse(args[5]))
else
	print("lune run games/ravenhold/tools/sim/run.luau <gameFolder> [runs] [seed] [out.json] [settings]")
end
