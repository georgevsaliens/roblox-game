--!strict
-- The boon draft: which three boons a knight is offered, and what the boons
-- they hold add up to. `held` is boon id -> stacks. The catalogue is
-- config/Boons.

local Catalogue = require("../config/Boons")
local Stats = require("./Stats")

export type Boon = Catalogue.Boon
export type Held = { [string]: number }
export type Kind = "fighting" | "living" | "castle"

local OFFER_SIZE = 3
-- How likely a boon is to be drawn, against the others on the table.
local WEIGHTS: { [Catalogue.Rarity]: number } = { common = 10, rare = 6, epic = 3 }

-- What each effect is for: fighting harder, staying alive, or the castle and
-- its soldiers (gold counts there: it is what buys them).
local KINDS: { [string]: Kind } = {
	damage = "fighting",
	attackSpeed = "fighting",
	finisherDamage = "fighting",
	championDamage = "fighting",
	valourGain = "fighting",
	furyDamage = "fighting",
	furyRadius = "fighting",
	critChance = "fighting",
	reach = "fighting",
	targets = "fighting",
	arrows = "fighting",
	riposte = "fighting",
	burn = "fighting",
	finisherSplash = "fighting",
	moveSpeed = "living",
	dodgeHaste = "living",
	maxHealth = "living",
	armor = "living",
	killHeal = "living",
	lifesteal = "living",
	thorns = "living",
	secondWind = "living",
	goldGain = "castle",
	troopDamage = "castle",
	troopHealth = "castle",
	defenceDamage = "castle",
}
local KIND_ORDER: { Kind } = { "castle", "living", "fighting" }

-- The most any build may reach, however it was put together (now, or when the
-- catalogue grows). Armour here comes on top of what the knight wears.
local CAPS: { [string]: number } = {
	attackSpeed = 1.5,
	moveSpeed = 1.25,
	critChance = 0.4,
	armor = 0.3,
	lifesteal = 0.12,
}

local byId: { [string]: Boon } = {}
for _, boon in Catalogue do
	byId[boon.id] = boon
end

local Boons = {}

function Boons.byId(id: string): Boon?
	return byId[id]
end

-- What a boon is mostly for: the kind most of its helpful effects belong to.
-- On a tie the scarcer kind wins.
function Boons.kind(boon: Boon): Kind
	local counts: { [Kind]: number } = { fighting = 0, living = 0, castle = 0 }
	for effect, amount in boon.effects do
		local kind = assert(KINDS[effect], `{boon.id}: no kind for the effect {effect}`)
		if amount > 0 then
			counts[kind] += 1
		end
	end
	local best = KIND_ORDER[1]
	for _, kind in KIND_ORDER do
		if counts[kind] > counts[best] then
			best = kind
		end
	end
	return best
end

-- Takes one boon out of `pool`, the commoner ones more often.
local function draw(pool: { Boon }, random: () -> number): Boon
	local total = 0
	for _, boon in pool do
		total += WEIGHTS[boon.rarity]
	end
	local roll = random() * total
	local chosen = #pool
	for i, boon in pool do
		roll -= WEIGHTS[boon.rarity]
		if roll < 0 then
			chosen = i
			break
		end
	end
	return table.remove(pool, chosen) :: Boon
end

-- Three different boon ids to choose from, of at least two kinds, so the choice
-- is about a plan. Fewer only when the knight can take fewer.
function Boons.offer(held: Held, rank: number, random: () -> number): { string }
	local pool: { Boon } = {}
	for _, boon in Catalogue do
		if rank >= boon.rank and (held[boon.id] or 0) < boon.max then
			table.insert(pool, boon)
		end
	end

	local ids: { string } = {}
	local firstKind: Kind? = nil
	local mixed = false
	while #ids < OFFER_SIZE and #pool > 0 do
		-- The last card must differ in kind if the others are all the same.
		if #ids == OFFER_SIZE - 1 and not mixed then
			local others: { Boon } = {}
			for _, boon in pool do
				if Boons.kind(boon) ~= firstKind then
					table.insert(others, boon)
				end
			end
			if #others > 0 then
				pool = others
			end
		end
		local boon = draw(pool, random)
		local kind = Boons.kind(boon)
		if firstKind == nil then
			firstKind = kind
		elseif kind ~= firstKind then
			mixed = true
		end
		table.insert(ids, boon.id)
	end
	return ids
end

-- Everything a knight holds as one Stats. Each stack adds its effects to the
-- neutral value, multipliers included: two +15% damage boons make 1.30, not
-- 1.32, so stacks never compound with themselves. Different fields still
-- multiply each other where they meet (damage and attack speed, say).
function Boons.stats(held: Held): Stats.Stats
	local total = Stats.neutral()
	local fields = total :: any
	for id, stacks in held do
		local boon = byId[id]
		if boon then
			for effect, amount in boon.effects do
				fields[effect] += amount * stacks
			end
		end
	end
	for effect, cap in CAPS do
		fields[effect] = math.min(fields[effect], cap)
	end
	return total
end

-- "id:stacks" comma-separated, in catalogue order; "" for none.
function Boons.encode(held: Held): string
	local parts: { string } = {}
	for _, boon in Catalogue do
		local stacks = held[boon.id] or 0
		if stacks > 0 then
			table.insert(parts, `{boon.id}:{stacks}`)
		end
	end
	return table.concat(parts, ",")
end

-- The reverse of encode. Skips anything that is not a boon and a count.
function Boons.decode(text: string): Held
	local held: Held = {}
	for id, count in string.gmatch(text, "([%w_]+):(%d+)") do
		local stacks = tonumber(count)
		if byId[id] and stacks and stacks > 0 then
			held[id] = stacks
		end
	end
	return held
end

return Boons
