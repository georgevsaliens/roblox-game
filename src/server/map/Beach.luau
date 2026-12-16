--!strict
-- Beach and dock, south side. Footprint: x -60..60, z 55..190 (dock over water past z 160).
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).

local Build = require(script.Parent.Build)

local Beach = {}

function Beach.build(parent: Instance): { Build.Spot }
	local area = Build.model("Beach", parent)
	local spots: { Build.Spot } = {}
	local _ = area
	return spots
end

return Beach
