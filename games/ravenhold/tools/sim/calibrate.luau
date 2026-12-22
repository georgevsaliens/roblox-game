--!strict
-- Holds the simulated bot against the real one on the baseline:
--   lune run games/ravenhold/tools/sim/calibrate.luau <baseline gameFolder> [runs]
-- With recordings of another build it is a test instead: nothing was fitted to them.
--   lune run games/ravenhold/tools/sim/calibrate.luau <gameFolder> <runs> new
-- Prints what tools/playtest-bot.luau measured in Studio (docs/measurements/raw)
-- beside the same numbers from the simulator, for the three skills it was run at.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Build = require("./Build")
local Siege = require("./Siege")

local build = Build.load(process.args[1])
local runs = tonumber(process.args[2]) or 40
local PREFIX = if process.args[3] and process.args[3] ~= "fit" then process.args[3] else "baseline"
local raw = Build.absolute(`{Build.HERE}/../../docs/measurements/raw`)

local function real(name: string): { [string]: number }
	local report = serde.decode("json", fs.readFile(`{raw}/{PREFIX}-bot-{name}.json`))
	local row: { [string]: number } = {
		kills = report.kills,
		assists = report.counts.hit_kill - report.kills,
		swings = report.counts.swings,
		hits = report.counts.hit_hit + report.counts.hit_crit,
		dealt = report.damageDealt,
		damageTaken = report.damageTaken,
		timesHurt = report.counts.hit_hurt,
		deaths = report.deaths,
		level = report.level,
		wave = report.wave,
		purchases = report.counts.purchases,
	}
	-- Seconds each wave lasted; the last one was cut off.
	local started: { [number]: number } = {}
	for _, entry in report.phases do
		if entry.phase == "Wave" then
			started[entry.wave] = entry.t
		elseif started[entry.wave - 1] then
			row[`wave{entry.wave - 1}s`] = entry.t
				- started[entry.wave - 1]
				- build.constants["GameService.CLEARED_PAUSE"]
		end
	end
	return row
end

local ROWS = {
	"wave",
	"wave1s",
	"wave2s",
	"wave3s",
	"wave4s",
	"wave5s",
	"wave6s",
	"wave7s",
	"swings",
	"hits",
	"dealt",
	"kills",
	"assists",
	"damageTaken",
	"timesHurt",
	"deaths",
	"level",
	"purchases",
}

local GROUPS = {
	{ skill = 0.15, names = { "novice" } },
	{ skill = 0.5, names = { "1", "2", "3" } },
	{ skill = 0.95, names = { "expert" } },
}

local function simulate(skill: number, count: number): { [string]: { number } }
	local simulated: { [string]: { number } } = {}
	for _, row in ROWS do
		simulated[row] = {}
	end
	for seed = 1, count do
		local run = Siege.run(build, { kind = "average", bot = skill, knights = 1, seed = seed, stopAt = 600 })
		for _, row in ROWS do
			local wave = tonumber(string.match(row, "^wave(%d)s$"))
			local value = if wave
				then run.lengths[wave]
				elseif row == "wave" then run.reached
				elseif row == "level" then run.level
				else run.log[row] or 0
			if value and not (wave and wave == #run.lengths) then
				table.insert(simulated[row], value)
			end
		end
	end
	return simulated
end

local function mean(list: { number }): number
	local sum = 0
	for _, value in list do
		sum += value
	end
	return if #list > 0 then sum / #list else 0
end

-- How far off the simulator is: squared error in units of 10%, over the numbers
-- the fitted constants can move, at all three skills.
local function loss(): number
	local total = 0
	for _, group in GROUPS do
		local simulated = simulate(group.skill, 12)
		for _, row in
			{ "swings", "hits", "dealt", "kills", "assists", "damageTaken", "timesHurt", "wave5s", "wave6s", "wave7s" }
		do
			local seen = 0
			for _, name in group.names do
				seen += (real(name)[row] or 0) / #group.names
			end
			total += ((mean(simulated[row]) - seen) / (0.1 * seen)) ^ 2
		end
	end
	return total
end

if process.args[3] == "fit" then
	local fit: { [string]: number } = Siege.FIT :: any
	local steps = { knock = 0.04, stagger = 0.1, beside = 0.12, engage = 0.12, soldierLag = 0.3 }
	local order = { "soldierLag", "engage", "beside", "knock", "stagger" }
	local best = loss()
	print(string.format("start %.1f", best))
	for round = 1, 3 do
		for _, name in order do
			for _, sign in { 1, -1 } do
				while true do
					local before = fit[name]
					fit[name] = math.max(0, before + sign * (steps :: any)[name])
					local now = if fit[name] == before then math.huge else loss()
					if now >= best then
						fit[name] = before
						break
					end
					best = now
				end
			end
			(steps :: any)[name] /= 1.8
		end
		print(string.format("round %d %.1f", round, best))
	end
	for _, name in order do
		print(string.format("  %s = %.3f", name, fit[name]))
	end
end

for _, group in GROUPS do
	local simulated = simulate(group.skill, runs)
	print(`\nBot at skill {group.skill}: Studio ({#group.names} run(s)) against {runs} simulated`)
	print(string.format("%-12s %16s %10s   %s", "", "Studio", "sim mean", "sim 10% to 90%"))
	for _, row in ROWS do
		local seen: { string } = {}
		for _, name in group.names do
			table.insert(seen, string.format("%.0f", real(name)[row] or 0))
		end
		local list = simulated[row]
		table.sort(list)
		if #list > 0 then
			print(
				string.format(
					"%-12s %16s %10.1f   %.0f to %.0f",
					row,
					table.concat(seen, " "),
					mean(list),
					list[math.ceil(#list * 0.1)],
					list[math.ceil(#list * 0.9)]
				)
			)
		end
	end
end
