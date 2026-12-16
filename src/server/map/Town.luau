--!strict
-- Town square, the centre of the island. Footprint: x -50..50, z -50..50.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).

local Build = require(script.Parent.Build)

local Town = {}

function Town.build(parent: Instance): { Build.Spot }
	local area = Build.model("Town", parent)
	local spots: { Build.Spot } = {}
	local _ = area
	return spots
end

return Town
