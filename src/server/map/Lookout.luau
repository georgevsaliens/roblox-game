--!strict
-- Lookout hill and watchtower, east side. Footprint: x 55..135, z -55..55.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).

local Build = require(script.Parent.Build)

local Lookout = {}

function Lookout.build(parent: Instance): { Build.Spot }
	local area = Build.model("Lookout", parent)
	local spots: { Build.Spot } = {}
	local _ = area
	return spots
end

return Lookout
