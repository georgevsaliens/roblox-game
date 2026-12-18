--!strict
local Aim = require("../src/shared/logic/Aim")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

return {
	["yaw points the look vector at the target"] = function()
		for _, offset in { { 0, -1 }, { 1, 0 }, { -3, 4 }, { 0, 5 } } do
			local yaw = Aim.yawToward(offset[1], offset[2])
			local length = math.sqrt(offset[1] ^ 2 + offset[2] ^ 2)
			-- LookVector of CFrame.Angles(0, yaw, 0)
			assert(near(-math.sin(yaw), offset[1] / length), `x for {offset[1]},{offset[2]}`)
			assert(near(-math.cos(yaw), offset[2] / length), `z for {offset[1]},{offset[2]}`)
		end
	end,

	["turning takes the shorter way and never overshoots"] = function()
		-- From just under +pi to just over -pi is a small step across the seam.
		local turned = Aim.turn(math.pi - 0.1, -math.pi + 0.1, 1 / 60, 20)
		assert(turned > math.pi - 0.1, `{turned}`)
		assert(turned < math.pi + 0.1, `{turned}`)
		local step = Aim.turn(0, 1, 1 / 60, 20)
		assert(step > 0 and step < 1, `{step}`)
		assert(near(Aim.turn(0, 1, 10, 20), 1))
		assert(near(Aim.turn(0.5, 0.5, 1 / 60, 20), 0.5))
	end,

	["a downward ray meets the ground plane"] = function()
		local x, y, z = Aim.groundPoint(0, 10, 0, 1, -1, 0, 0)
		assert(x and y and z and near(x, 10) and near(y, 0) and near(z, 0))
	end,

	["a level or upward ray never meets the ground"] = function()
		assert(Aim.groundPoint(0, 10, 0, 1, 0, 0, 0) == nil)
		assert(Aim.groundPoint(0, 10, 0, 1, 0.5, 0, 0) == nil)
		-- A plane above a falling ray is behind it.
		assert(Aim.groundPoint(0, 10, 0, 0, -1, 0, 20) == nil)
	end,

	["aim points must be finite and near"] = function()
		assert(Aim.validPoint(10, 0, 10, 0, 0, 0, 1000))
		assert(not Aim.validPoint(2000, 0, 0, 0, 0, 0, 1000))
		assert(not Aim.validPoint(0 / 0, 0, 0, 0, 0, 0, 1000))
		assert(not Aim.validPoint(math.huge, 0, 0, 0, 0, 0, 1000))
		assert(not Aim.validPoint(0, -math.huge, 0, 0, 0, 0, 1000))
	end,

	["a line finds how near it passes a point"] = function()
		-- Along +X from the origin, 100 long; a point 3 to the side at x = 40.
		local t, distance = Aim.alongLine(0, 0, 0, 1, 0, 0, 100, 40, 3, 0)
		assert(near(t, 40) and near(distance, 3), `{t} {distance}`)
		-- Behind the start clamps to 0.
		local tBehind, dBehind = Aim.alongLine(0, 0, 0, 1, 0, 0, 100, -4, 3, 0)
		assert(near(tBehind, 0) and near(dBehind, 5), `{tBehind} {dBehind}`)
		-- Past the end clamps to the length.
		local tPast = Aim.alongLine(0, 0, 0, 1, 0, 0, 100, 150, 0, 0)
		assert(near(tPast, 100))
	end,
}
