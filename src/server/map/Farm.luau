--!strict
-- Farm, north side of the island. Footprint: x -55..55, z -135..-55.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).

local Build = require(script.Parent.Build)

local Farm = {}

function Farm.build(parent: Instance): { Build.Spot }
	local area = Build.model("Farm", parent)
	local spots: { Build.Spot } = {}
	local _ = area
	return spots
end

return Farm
