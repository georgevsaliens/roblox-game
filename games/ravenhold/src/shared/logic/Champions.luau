--!strict
-- Which champion, if any, comes with a wave: a trait and a name from
-- config/Champions. logic/Waves chooses the invader who is promoted.

local Champions = require("../config/Champions")

export type Trait = Champions.Trait
export type Champion = { trait: string, name: string }

local FIRST_WAVE = 3
local CHANCE = 0.8 -- of a champion in a wave from FIRST_WAVE on

local byId: { [string]: Trait } = {}
for _, trait in Champions.TRAITS do
	byId[trait.id] = trait
end

local Pick = {}

function Pick.trait(id: string): Trait?
	return byId[id]
end

-- An item of a list for a roll from 0 to 1.
local function choose<T>(list: { T }, roll: number): T
	return list[math.clamp(math.floor(roll * #list) + 1, 1, #list)]
end

-- A champion whose trait may come on this wave; nil before any may.
-- `other` is one already coming, whose trait and name this one does not share.
function Pick.draw(wave: number, random: () -> number, other: Champion?): Champion?
	local traits: { string } = {}
	for _, trait in Champions.TRAITS do
		if trait.firstWave <= wave and not (other and other.trait == trait.id) then
			table.insert(traits, trait.id)
		end
	end
	if #traits == 0 then
		return nil
	end
	local names: { string } = {}
	for _, name in Champions.NAMES do
		if not (other and other.name == name) then
			table.insert(names, name)
		end
	end
	return { trait = choose(traits, random()), name = choose(names, random()) }
end

-- The champion of an ordinary wave: most waves from the third have one.
function Pick.pick(wave: number, random: () -> number): Champion?
	if wave < FIRST_WAVE or random() >= CHANCE then
		return nil
	end
	return Pick.draw(wave, random)
end

return Pick
