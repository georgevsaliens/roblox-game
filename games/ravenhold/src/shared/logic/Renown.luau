--!strict
-- Renown (config/Renown): what a siege pays, and the rank, title, purse and
-- boons that a total brings. Pure: no game, no Instances.

local Boons = require("../config/Boons")
local Config = require("../config/Renown")

-- For having been there: with this, no siege pays nothing.
local TOOK_PART = 10

export type Run = {
	won: boolean,
	waves: number, -- waves cleared with this knight there
	kills: number,
	champions: number,
	bosses: number,
	revives: number,
	friends: number, -- friends on the server
}
export type Line = { label: string, renown: number }

local Renown = {}

-- Renown needed to go from `rank` to the next.
function Renown.needs(rank: number): number
	return math.floor(Config.BASE * rank ^ Config.POWER)
end

-- The rank a total brings, the Renown into it, and the Renown from it to the
-- next. At the last rank the bar is simply full: 1 of 1.
function Renown.progress(total: number): (number, number, number)
	local rank = 1
	local into = math.max(0, math.floor(total))
	while rank < Config.MAX_RANK do
		local needs = Renown.needs(rank)
		if into < needs then
			return rank, into, needs
		end
		into -= needs
		rank += 1
	end
	return rank, 1, 1
end

function Renown.title(rank: number): string
	local title = Config.TITLES[1].title
	for _, step in Config.TITLES do
		if rank >= step.rank then
			title = step.title
		end
	end
	return title
end

-- Extra gold a knight of this rank starts a siege with.
function Renown.startingGold(rank: number): number
	return math.min(Config.GOLD_MAX, Config.GOLD_PER_RANK * math.max(0, rank - 1))
end

-- Names of the boons that ranks above `from`, up to `to`, open.
function Renown.unlocks(from: number, to: number): { string }
	local names = {}
	for _, boon in Boons do
		if boon.rank > from and boon.rank <= to then
			table.insert(names, boon.name)
		end
	end
	return names
end

-- The next boon a knight of this rank will open, if any is left.
function Renown.nextUnlock(rank: number): { name: string, rank: number }?
	local best: { name: string, rank: number }? = nil
	for _, boon in Boons do
		if boon.rank > rank and (not best or boon.rank < best.rank) then
			best = { name = boon.name, rank = boon.rank }
		end
	end
	return best
end

local function counted(n: number, one: string, many: string): string
	return `{n} {if n == 1 then one else many}`
end

-- What a siege pays, won or lost, line by line. The lines add up to the total.
function Renown.forRun(run: Run): { total: number, lines: { Line } }
	local lines: { Line } = {}
	local total = 0
	local function add(label: string, renown: number)
		local whole = math.floor(renown + 0.5)
		if whole > 0 then
			total += whole
			table.insert(lines, { label = label, renown = whole })
		end
	end

	add("Stood for Ravenhold", TOOK_PART)
	local w = run.waves
	add(
		counted(w, "wave cleared", "waves cleared"),
		w * Config.PER_WAVE + Config.PER_WAVE_GROWTH * w * math.max(0, w - 1) / 2
	)
	add(counted(run.kills, "kill", "kills"), run.kills * Config.PER_KILL)
	add(counted(run.champions, "champion felled", "champions felled"), run.champions * Config.PER_CHAMPION)
	add(counted(run.bosses, "boss defeated", "bosses defeated"), run.bosses * Config.PER_BOSS)
	add(counted(run.revives, "knight raised", "knights raised"), run.revives * Config.PER_REVIVE)
	if run.won then
		add("Victory", Config.VICTORY)
	end
	local bonus = math.min(Config.FRIEND_BONUS_MAX, run.friends * Config.FRIEND_BONUS)
	add(`Fighting beside friends, +{math.floor(bonus * 100 + 0.5)}%`, total * bonus)
	return { total = total, lines = lines }
end

return Renown
