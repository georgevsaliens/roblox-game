--!strict
-- Counting deeds toward oaths and feats (config/Oaths). Deeds are kept per
-- counter, not per goal, so a goal added later already knows what a knight has
-- done. Pure: no game, no Instances.

local Config = require("../config/Oaths")

export type Counts = { [string]: number } -- by counter
export type Done = { [string]: boolean } -- by goal id

-- Counters that keep the best single value instead of adding up.
local RECORDS: { [string]: boolean } = { bestWave = true, bestStreak = true }

local SECONDS_PER_DAY = 86400

local Oaths = {}

-- The UTC day a time (os.time) falls on.
function Oaths.day(time: number): number
	return time // SECONDS_PER_DAY
end

-- A day's oaths, the same on every server: one from each list. Each list moves
-- on every day, at its own pace, so no oath comes twice running and the three
-- come together again only after months.
function Oaths.today(day: number): { Config.Goal }
	local goals = {}
	for i, list in Config.DAILY do
		table.insert(goals, list[(day + (i - 1) * (day // #list)) % #list + 1])
	end
	return goals
end

function Oaths.byId(id: string): Config.Goal?
	for _, goal in Config.FEATS do
		if goal.id == id then
			return goal
		end
	end
	for _, list in Config.DAILY do
		for _, goal in list do
			if goal.id == id then
				return goal
			end
		end
	end
	return nil
end

-- Adds a deed to `counts`: records keep the higher value, the rest add up.
function Oaths.add(counts: Counts, counter: string, amount: number)
	local before = counts[counter] or 0
	counts[counter] = if RECORDS[counter] then math.max(before, amount) else before + amount
end

function Oaths.merge(into: Counts, from: Counts)
	for counter, amount in from do
		Oaths.add(into, counter, amount)
	end
end

-- How far along a goal is, never past its amount.
function Oaths.progress(goal: Config.Goal, counts: Counts): number
	return math.min(goal.amount, math.floor(counts[goal.counter] or 0))
end

-- Adds a deed to `counts` and returns the goals it fulfilled, marking them in
-- `done` so that each is returned once.
function Oaths.advance(
	goals: { Config.Goal },
	counts: Counts,
	done: Done,
	counter: string,
	amount: number
): { Config.Goal }
	Oaths.add(counts, counter, amount)
	local fulfilled = {}
	for _, goal in goals do
		if not done[goal.id] and Oaths.progress(goal, counts) >= goal.amount then
			done[goal.id] = true
			table.insert(fulfilled, goal)
		end
	end
	return fulfilled
end

-- The goal not yet done that is closest to it, by share.
function Oaths.nearest(goals: { Config.Goal }, counts: Counts, done: Done): Config.Goal?
	local best: Config.Goal? = nil
	local bestShare = -1
	for _, goal in goals do
		local share = Oaths.progress(goal, counts) / goal.amount
		if not done[goal.id] and share > bestShare then
			best, bestShare = goal, share
		end
	end
	return best
end

-- "id:progress" for each goal, comma-separated (the OATHS attribute).
function Oaths.encode(goals: { Config.Goal }, counts: Counts): string
	local parts = {}
	for _, goal in goals do
		table.insert(parts, `{goal.id}:{Oaths.progress(goal, counts)}`)
	end
	return table.concat(parts, ",")
end

function Oaths.decode(text: string): { { goal: Config.Goal, progress: number } }
	local out = {}
	for id, progress in string.gmatch(text, "([%w_]+):(%d+)") do
		local goal = Oaths.byId(id)
		if goal then
			table.insert(out, { goal = goal, progress = tonumber(progress) or 0 })
		end
	end
	return out
end

return Oaths
