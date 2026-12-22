--!strict
-- Which waves of a siege come with an omen (config/Omens). Drawn afresh for
-- each siege, about every other wave.

local Omens = require("../config/Omens")

export type Omen = Omens.Omen

-- None on wave 1 (a newcomer's first), nor on the two great bosses' waves,
-- which are twist enough.
local FIRST_WAVE = 2
local NO_OMEN: { [number]: boolean } = { [10] = true, [20] = true }
local CHANCE = 0.45
local LONGEST_GAP = 2 -- waves without an omen before one is certain

local byId: { [string]: Omen } = {}
for _, omen in Omens do
	byId[omen.id] = omen
end

local Schedule = {}

function Schedule.byId(id: string): Omen?
	return byId[id]
end

-- One omen that may come on this wave, by weight, other than `last`.
local function draw(wave: number, last: string?, random: () -> number): string?
	local total = 0
	local fitting: { Omen } = {}
	for _, omen in Omens do
		if omen.firstWave <= wave and omen.id ~= last then
			table.insert(fitting, omen)
			total += omen.weight
		end
	end
	local roll = random() * total
	for _, omen in fitting do
		roll -= omen.weight
		if roll < 0 then
			return omen.id
		end
	end
	return if #fitting > 0 then fitting[#fitting].id else nil
end

-- The omens of a siege, wave -> omen id. A wave with no entry has none.
function Schedule.schedule(maxWave: number, random: () -> number): { [number]: string }
	local schedule: { [number]: string } = {}
	local last: string? = nil
	local gap = 0
	for wave = FIRST_WAVE, maxWave do
		if not NO_OMEN[wave] then
			local id = if random() < CHANCE or gap >= LONGEST_GAP then draw(wave, last, random) else nil
			if id then
				schedule[wave] = id
				last = id
				gap = 0
			else
				gap += 1
			end
		end
	end
	return schedule
end

return Schedule
