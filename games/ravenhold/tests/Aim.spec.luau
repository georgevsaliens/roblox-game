--!strict
local Aim = require("../src/shared/logic/Aim")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

return {
	["mouse right turns east, up raises the view and pitch stops short of vertical"] = function()
		local yaw, pitch = Aim.orbit(0, 0, 360, -40)
		assert(near(yaw, -math.pi / 2) and pitch > 0)
		local _, high = Aim.orbit(yaw, pitch, 0, -10000)
		local _, low = Aim.orbit(yaw, pitch, 0, 10000)
		assert(high < math.pi / 2 and high > pitch and low > -math.pi / 2 and low < 0)
		local x, y = Aim.orbit(yaw, pitch, -360, 40)
		assert(near(x, 0) and near(y, 0))
	end,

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
	["a miss lands beside the line and a little past the target"] = function()
		-- Shooting along +Z: across is X, along is Z.
		local x, z = Aim.missOffset(0, 10, 0.9, 0, 0)
		assert(near(x, -2.5) and near(z, 0), `{x} {z}`)
		x, z = Aim.missOffset(0, 10, 0.1, 1, 1)
		assert(near(x, 5) and near(z, 3), `{x} {z}`)
	end,

	["a miss is always 2.5 to about 5.8 studs from the target"] = function()
		for i = 0, 50 do
			local angle = i * 0.37
			local roll = (i % 7) / 7
			local x, z = Aim.missOffset(math.cos(angle) * 40, math.sin(angle) * 40, roll, 1 - roll, roll)
			local distance = math.sqrt(x * x + z * z)
			assert(distance >= 2.5 - 1e-9 and distance <= math.sqrt(34) + 1e-9, `{distance}`)
			-- The sideways part never falls under 2.5 studs.
			local across = math.abs((x * math.sin(angle) - z * math.cos(angle)))
			assert(across >= 2.5 - 1e-9, `{across}`)
		end
	end,

	["a shot straight down still misses to one side"] = function()
		local x, z = Aim.missOffset(0, 0, 0.2, 0.5, 0)
		assert(near(math.sqrt(x * x + z * z), 3.75), `{x} {z}`)
	end,
}
