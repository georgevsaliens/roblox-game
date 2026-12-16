--!strict
-- Wooden fort and construction yard, west side. Footprint: x -135..-55, z -55..55.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).

local Build = require(script.Parent.Build)

local Fort = {}

function Fort.build(parent: Instance): { Build.Spot }
	local area = Build.model("Fort", parent)
	local spots: { Build.Spot } = {}
	local _ = area
	return spots
end

return Fort
