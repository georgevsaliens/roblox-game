--!strict
-- Trees, rocks, bushes and flowers in the four corner zones between areas.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).

local Build = require(script.Parent.Build)

local Nature = {}

function Nature.build(parent: Instance): { Build.Spot }
	local area = Build.model("Nature", parent)
	local spots: { Build.Spot } = {}
	local _ = area
	return spots
end

return Nature
