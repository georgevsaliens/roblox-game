--!strict
local Pennant = require("../src/shared/logic/Pennant")

return {
	["the hoist holds and a gust never folds the cloth back through the pole"] = function()
		for frame = 0, 300 do
			local time = frame / 30
			assert(Pennant.bearing(1, time, 2) == Pennant.bearing(1, 0, 0))
			for i = 1, Pennant.PANELS do
				assert(math.cos(Pennant.bearing(i, time, 2)) > 0)
			end
		end
	end,
	["the trailing edge moves and separate standards are out of phase"] = function()
		local tip = Pennant.PANELS
		assert(Pennant.bearing(tip, 0, 0) ~= Pennant.bearing(tip, 0.5, 0))
		assert(Pennant.bearing(tip, 0, 0) ~= Pennant.bearing(tip, 0, 1))
	end,
}
