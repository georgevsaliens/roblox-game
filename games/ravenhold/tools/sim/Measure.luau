--!strict
--!native
-- Turns simulated sieges into the numbers of docs/measurements/README.md,
-- groups C, D and E3, each with a 95% interval. What each one means exactly is
-- in README.md, "What is measured".

local Rng = require("./Rng")

local RESAMPLES = 1000
local PAIRS = 400 -- pairs of sieges whose line-ups are compared
local CAREERS = 300 -- players followed from their first siege for E3
local RUNS_PER_DAY = 3 -- how many sieges a player fits in a day (for the daily oaths)
local MAX_CAREER = 1500
local MILESTONES = { 1, 5, 10, 25, 50, 100 } -- sieges after which the rank is noted

export type Row = {
	reached: number,
	won: boolean,
	stalled: boolean,
	seconds: number,
	boons: { string },
	level: number,
	log: { [string]: number },
}
export type Estimate = { value: number, low: number, high: number }
type Random = () -> number

local Measure = {}

local function sum(list: { number }): number
	local total = 0
	for _, value in list do
		total += value
	end
	return total
end

local function mean(list: { number }): number
	return if #list > 0 then sum(list) / #list else 0
end

local function median(list: { number }): number
	local sorted = table.clone(list)
	table.sort(sorted)
	local n = #sorted
	return if n % 2 == 1 then sorted[(n + 1) // 2] else (sorted[n // 2] + sorted[n // 2 + 1]) / 2
end

local function map<T>(rows: { Row }, get: (Row) -> T): { T }
	local list = table.create(#rows)
	for _, row in rows do
		table.insert(list, get(row))
	end
	return list
end

-- A statistic of one or more independent samples, with the interval that holds
-- 95% of its values over samples drawn again from them.
local function estimate(statistic: (...any) -> number, ...: { any }): Estimate
	local samples = { ... }
	local random = Rng.new(20261222, #samples[1])
	local values = table.create(RESAMPLES)
	for _ = 1, RESAMPLES do
		local again = {}
		for s, sample in samples do
			local drawn = table.create(#sample)
			for i = 1, #sample do
				drawn[i] = sample[1 + math.floor(random() * #sample)]
			end
			again[s] = drawn
		end
		table.insert(values, statistic(table.unpack(again)))
	end
	table.sort(values)
	return {
		value = statistic(...),
		low = values[math.floor(RESAMPLES * 0.025) + 1],
		high = values[math.ceil(RESAMPLES * 0.975)],
	}
end

local function reachedOf(row: Row): number
	return row.reached
end

-- The wave a run was lost in; 0 for a win.
local function lostIn(row: Row): number
	return if row.won then 0 else row.reached
end

-- The largest share of these players lost in one wave.
local function worstShare(lost: { number }): number
	local counts: { [number]: number } = {}
	local worst = 0
	for _, wave in lost do
		if wave > 0 then
			counts[wave] = (counts[wave] or 0) + 1
			worst = math.max(worst, counts[wave])
		end
	end
	return worst / #lost
end

local function share(flags: { boolean }): number
	local n = 0
	for _, flag in flags do
		n += if flag then 1 else 0
	end
	return n / #flags
end

local function logged(rows: { Row }, name: string): { number }
	return map(rows, function(row: Row): number
		return row.log[name] or 0
	end)
end

-- One kind of player: everything about how far they get and how long it takes.
function Measure.players(rows: { Row }, maxWave: number): any
	local reached = map(rows, reachedOf)
	local lost = map(rows, lostIn)
	local distribution, lossShare = {}, {}
	for wave = 1, maxWave do
		distribution[wave], lossShare[wave] = 0, 0
	end
	for i, wave in reached do
		distribution[wave] += 1
		if lost[i] > 0 then
			lossShare[wave] += 1 / #rows
		end
	end
	local worstWave = 1
	for wave, value in lossShare do
		if value > lossShare[worstWave] then
			worstWave = wave
		end
	end
	local decisions = logged(rows, "decisions")
	return {
		runs = #rows,
		stalled = share(map(rows, function(row: Row): boolean
			return row.stalled
		end)),
		reached = distribution, -- how many runs ended in each wave (wins in the last)
		lossShare = lossShare,
		worstWave = worstWave,
		meanReached = estimate(mean, reached),
		medianReached = estimate(median, reached),
		wins = estimate(
			share,
			map(rows, function(row: Row): boolean
				return row.won
			end)
		),
		earlyLosses = estimate(
			share,
			map(rows, function(row: Row): boolean
				return not row.won and row.reached <= 2
			end)
		),
		worstShare = estimate(worstShare, lost),
		minutes = estimate(
			mean,
			map(rows, function(row: Row): number
				return row.seconds / 60
			end)
		),
		decisions = estimate(mean, decisions),
		-- The same with a whole visit to the shop counted once.
		visits = estimate(
			mean,
			map(rows, function(row: Row): number
				return (row.log.shopVisits or 0) + (row.log.draftDecisions or 0)
			end)
		),
		decisionsPer10Minutes = estimate(
			mean,
			map(rows, function(row: Row): number
				return (row.log.decisions or 0) / row.seconds * 600
			end)
		),
		deaths = mean(logged(rows, "deaths")),
		level = mean(map(rows, function(row: Row): number
			return row.level
		end)),
	}
end

-- How much further experts get than newcomers.
function Measure.skillGap(experts: { Row }, newcomers: { Row }): any
	local a, b = map(experts, reachedOf), map(newcomers, reachedOf)
	return {
		ratio = estimate(function(x: { number }, y: { number }): number
			return mean(x) / mean(y)
		end, a, b),
		waves = estimate(function(x: { number }, y: { number }): number
			return mean(x) - mean(y)
		end, a, b),
	}
end

-- Line-ups ----------------------------------------------------------------------

type LineUp = { { counts: { [string]: number }, total: number, twist: string } }

-- One siege's waves as counts of "invader|side|route|champion's trait". An omen
-- is one entry more.
local function lineUp(build: any, seed: number): LineUp
	local random = Rng.new(seed, 3)
	local Waves, Omens = build.logic.Waves, build.logic.Omens
	local maxWave = build.config.Balance.MAX_WAVE
	local schedule = if Omens then Omens.schedule(maxWave, random) else {}
	local waves: LineUp = {}
	for wave = 1, maxWave do
		local plan = if Omens or build.logic.Champions
			then Waves.plan(wave, 1, { omen = schedule[wave], random = random })
			else Waves.plan(wave, 1)
		local counts: { [string]: number } = {}
		local total = 0
		local function add(token: string)
			counts[token] = (counts[token] or 0) + 1
			total += 1
		end
		local twist = schedule[wave] or ""
		for _, spawn in plan.spawns do
			local trait = if spawn.champion then spawn.champion.trait else ""
			add(`{spawn.enemy}|{spawn.side}|{spawn.route}|{trait}`)
			twist ..= trait
		end
		if schedule[wave] then
			add(`omen {schedule[wave]}`)
		end
		waves[wave] = { counts = counts, total = total, twist = twist }
	end
	return waves
end

-- The mean over waves of 1 - (what both have) / (the larger of each count).
local function distance(a: LineUp, b: LineUp): (number, number)
	local total, twisted = 0, 0
	for wave, left in a do
		local right = b[wave]
		local both = 0
		for token, count in left.counts do
			both += math.min(count, right.counts[token] or 0)
		end
		total += 1 - both / (left.total + right.total - both)
		twisted += if left.twist ~= right.twist then 1 else 0
	end
	return total / #a, twisted / #a
end

function Measure.variety(build: any, seed: number): any
	local distances, twists = {}, {}
	for i = 1, PAIRS do
		local a, b = lineUp(build, seed * 1000 + 2 * i), lineUp(build, seed * 1000 + 2 * i + 1)
		local far, twisted = distance(a, b)
		table.insert(distances, far)
		table.insert(twists, twisted)
	end
	return { lineUps = estimate(mean, distances), twists = estimate(mean, twists) }
end

-- Boons -------------------------------------------------------------------------

local function entropy(counts: { [string]: number }): number
	local total = 0
	for _, count in counts do
		total += count
	end
	local bits = 0
	for _, count in counts do
		bits -= count / total * math.log(count / total)
	end
	return bits
end

-- How varied the builds are that players choose for themselves, every boon open.
function Measure.builds(rows: { Row }, boonCount: number): any
	local function pickShare(sample: { Row }): number
		local picks: { [string]: number } = {}
		for _, row in sample do
			for _, id in row.boons do
				picks[id] = (picks[id] or 0) + 1
			end
		end
		return entropy(picks) / math.log(boonCount)
	end
	local builds: { [string]: number } = {}
	local distinct = 0
	local picked: { [string]: number } = {}
	for _, row in rows do
		local held = table.clone(row.boons)
		for _, id in held do
			picked[id] = (picked[id] or 0) + 1
		end
		table.sort(held)
		local key = table.concat(held, ",")
		if not builds[key] then
			distinct += 1
		end
		builds[key] = (builds[key] or 0) + 1
	end
	return {
		picks = estimate(pickShare, rows),
		builds = entropy(builds) / math.log(#rows),
		distinct = distinct,
		runs = #rows,
		picked = picked,
	}
end

-- The forced-boon experiment: `arms` holds the runs in which each boon was taken
-- as often as it may be; `control` those in which every draft was random.
function Measure.boons(arms: { [string]: { Row } }, control: { Row }): any
	local ids: { string } = {}
	for id in arms do
		table.insert(ids, id)
	end
	table.sort(ids)
	local samples: { [string]: { number } } = {}
	local means: { [string]: number } = {}
	local average = 0
	for _, id in ids do
		samples[id] = map(arms[id], reachedOf)
		means[id] = mean(samples[id])
		average += means[id] / #ids
	end
	local plain = map(control, reachedOf)
	local effects: { any } = {}
	for _, id in ids do
		table.insert(effects, {
			id = id,
			reached = means[id],
			overAverage = means[id] / average - 1,
			overNone = estimate(function(a: { number }, b: { number }): number
				return mean(a) / mean(b) - 1
			end, samples[id], plain),
		})
	end
	table.sort(effects, function(a: any, b: any): boolean
		return if a.reached == b.reached then a.id < b.id else a.reached > b.reached
	end)
	-- The best of many is partly the luckiest: choose it on one half of the
	-- runs and measure it on the other, both ways round.
	local fair = 0
	for half = 0, 1 do
		local bestMean, others, chosenMean = -1, 0, 0
		for _, id in ids do
			local mine, other = {}, {}
			for i, value in samples[id] do
				table.insert(if i % 2 == half then mine else other, value)
			end
			local here = mean(mine)
			others += mean(other) / #ids
			if here > bestMean then
				bestMean, chosenMean = here, mean(other)
			end
		end
		fair += (chosenMean / others - 1) / 2
	end
	local best = effects[1]
	return {
		best = best.id,
		bestOverAverage = estimate(function(a: { number }): number
			return mean(a) / average - 1
		end, samples[best.id]),
		bestOverAverageFair = fair,
		average = average,
		control = mean(plain),
		runsEach = #samples[best.id],
		effects = effects,
	}
end

-- Renown ------------------------------------------------------------------------

local COUNTERS = {
	"kills",
	"finishers",
	"perfects",
	"furies",
	"champions",
	"bosses",
	"builds",
	"boons",
	"earlyStarts",
	"bestStreak",
	"flawless",
}

-- Follows players from their first siege, each siege drawn from those simulated:
-- from `first` (rank 1) until every boon is open, from `later` after that.
-- Returns the sieges it took to open every boon, and to the last rank.
function Measure.unlocks(build: any, first: { Row }, later: { Row }, seed: number): any
	local Renown, Oaths = build.logic.Renown, build.logic.Oaths
	local maxRank = build.config.Renown.MAX_RANK
	local lastBoon = 1
	for _, boon in build.config.Boons do
		lastBoon = math.max(lastBoon, boon.rank)
	end
	local boonsAt, ranksAt, perRun = {}, {}, {}
	local rankAfter: { [number]: { number } } = {}
	for _, milestone in MILESTONES do
		rankAfter[milestone] = {}
	end
	for career = 1, CAREERS do
		local random = Rng.new(seed * 1000 + career, 4)
		local total, runs, rank = 0, 0, 1
		local lifetime, feats = {}, {}
		local today, sworn = {}, {}
		local day = 20000 + math.floor(random() * 1000)
		local opened: number? = nil
		while rank < maxRank and runs < MAX_CAREER do
			if runs % RUNS_PER_DAY == 0 then
				day += 1
				today, sworn = {}, {}
			end
			runs += 1
			local bank = if rank < lastBoon then first else later
			local row = bank[1 + math.floor(random() * #bank)]
			local waves = if row.won then row.reached else row.reached - 1
			local log = row.log
			local paid = Renown.forRun({
				won = row.won,
				waves = waves,
				kills = log.kills or 0,
				champions = log.champions or 0,
				bosses = log.bosses or 0,
				revives = 0,
				friends = 0,
			}).total
			if Oaths then
				local function deed(counter: string, amount: number)
					for _, goal in Oaths.advance(Oaths.today(day), today, sworn, counter, amount) do
						paid += goal.renown
					end
					for _, goal in Oaths.advance(build.config.Oaths.FEATS, lifetime, feats, counter, amount) do
						paid += goal.renown
					end
				end
				for _, counter in COUNTERS do
					deed(counter, log[counter] or 0)
				end
				deed("waves", waves)
				deed("bestWave", waves)
				deed("wins", if row.won then 1 else 0)
			end
			total += paid
			table.insert(perRun, paid)
			rank = Renown.progress(total)
			if rankAfter[runs] then
				table.insert(rankAfter[runs], rank)
			end
			if not opened and rank >= lastBoon then
				opened = runs
			end
		end
		table.insert(boonsAt, opened or MAX_CAREER)
		table.insert(ranksAt, runs)
	end
	local ranks: { any } = {}
	for _, milestone in MILESTONES do
		-- Players no longer followed by then had reached the last rank.
		local list = rankAfter[milestone]
		for _ = #list + 1, CAREERS do
			table.insert(list, maxRank)
		end
		table.insert(ranks, { runs = milestone, rank = median(list) })
	end
	return {
		lastBoonRank = lastBoon,
		lastRank = maxRank,
		everyBoon = estimate(median, boonsAt),
		everyRank = estimate(median, ranksAt),
		ranks = ranks,
		renownPerRun = mean(perRun),
		runsPerDay = RUNS_PER_DAY,
	}
end

return Measure
