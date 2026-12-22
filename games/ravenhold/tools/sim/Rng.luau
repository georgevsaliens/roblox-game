--!strict
-- A small seeded random number generator (L'Ecuyer's combined generator, 1988),
-- so a run depends only on its seed: not on the machine, nor on how runs are
-- shared out among processes.

local M1, M2 = 2147483563, 2147483399

local Rng = {}

-- Returns a function giving numbers in [0, 1).
function Rng.new(seed: number, stream: number): () -> number
	local a = 1 + (seed * 40014 + stream * 7919 + 12345) % (M1 - 1)
	local b = 1 + (seed * 40692 + stream * 104729 + 67891) % (M2 - 1)
	local function next(): number
		a = (a * 40014) % M1
		b = (b * 40692) % M2
		local d = a - b
		if d < 1 then
			d += M1 - 1
		end
		return (d - 1) / (M1 - 1)
	end
	for _ = 1, 12 do
		next()
	end
	return next
end

-- A normally distributed number from two uniform ones.
function Rng.normal(random: () -> number): number
	return math.sqrt(-2 * math.log(1 - random())) * math.cos(2 * math.pi * random())
end

return Rng
