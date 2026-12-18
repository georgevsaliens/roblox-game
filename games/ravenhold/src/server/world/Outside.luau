--!strict
-- Everything outside the walls but the bridge: the field and battlefield
-- (OutsideField), the Black Banner's two war camps (OutsideCamp), and the
-- forest with its undergrowth and rocks (OutsideTrees). Positions come from
-- WorldPlan where it has them (trees, rocks, camp and field spots), whose spec
-- proves none lands on a road, the field, a camp's spawn circle or another
-- gameplay spot; the extra pieces check the same rules where they are placed.

local Abbey = require(script.Parent.Abbey)
local RiverWalk = require(script.Parent.RiverWalk)
local OutsideCamp = require(script.Parent.OutsideCamp)
local OutsideField = require(script.Parent.OutsideField)
local OutsideTrees = require(script.Parent.OutsideTrees)

local Outside = {}

function Outside.build(map: Folder)
	OutsideField.build(map)
	OutsideCamp.build(map, "west")
	OutsideCamp.build(map, "east")
	task.wait()
	OutsideTrees.build(map)
	Abbey.build(map)
	RiverWalk.build(map)
end

return Outside
