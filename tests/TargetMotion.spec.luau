--!strict
local TargetMotion = require("../src/shared/logic/TargetMotion")

local tests = {}

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

tests["a static target never moves"] = function()
	local dx, dy, dz, yaw = TargetMotion.offset(nil, 5, 4, 0, 123.4)
	assert(dx == 0 and dy == 0 and dz == 0 and yaw == 0)
end

tests["a sliding target stays within ±amount along its right vector only"] = function()
	for t = 0, 10, 0.37 do
		local dx, dy, dz = TargetMotion.offset("slide", 6, 4, 0.25, t)
		assert(math.abs(dx) <= 6 + 1e-9 and dy == 0 and dz == 0)
	end
	local peak = TargetMotion.offset("slide", 6, 4, 0, 1) -- a quarter period in
	assert(near(peak, 6))
end

tests["a bobbing target moves only up and down"] = function()
	local dx, dy, dz = TargetMotion.offset("bob", 2, 3, 0, 0.75)
	assert(dx == 0 and dz == 0 and near(dy, 2))
end

tests["an orbiting target stays on its circle and spins"] = function()
	for t = 0, 30, 1.3 do
		local dx, dy, dz, yaw = TargetMotion.offset("orbit", 55, 26, 0, t)
		assert(near(math.sqrt(dx * dx + dz * dz), 55) and dy == 0)
		assert(yaw >= 0 and yaw < 2 * math.pi)
	end
end

tests["a zero period never divides by zero"] = function()
	local dx = TargetMotion.offset("slide", 5, 0, 0, 10)
	assert(dx == 0)
end

tests["after a hit the target falls flat, then rises upright again"] = function()
	assert(TargetMotion.flipAngle(true, 0, 100) == 0) -- standing since long ago
	assert(near(TargetMotion.flipAngle(false, 10, 10), 0)) -- just hit
	assert(near(TargetMotion.flipAngle(false, 10, 10 + TargetMotion.FALL_SECONDS), math.pi / 2))
	assert(near(TargetMotion.flipAngle(true, 20, 20), math.pi / 2)) -- just respawned: still flat
	assert(near(TargetMotion.flipAngle(true, 20, 20 + TargetMotion.RISE_SECONDS), 0))
	assert(TargetMotion.isFlipping(false, 10, 10.1))
	assert(not TargetMotion.isFlipping(false, 10, 11))
end

tests["phases spread neighbouring spots across the cycle"] = function()
	local a, b = TargetMotion.phaseFor(1), TargetMotion.phaseFor(2)
	assert(a >= 0 and a < 1 and b >= 0 and b < 1 and math.abs(a - b) > 0.1)
end

return tests
