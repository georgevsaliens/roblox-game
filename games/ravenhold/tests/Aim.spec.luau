--!strict
local Aim = require("../src/shared/logic/Aim")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return {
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
