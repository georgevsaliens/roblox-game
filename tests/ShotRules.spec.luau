--!strict
local Blaster = require("../src/shared/config/Blaster")
local ShotRules = require("../src/shared/logic/ShotRules")

local tests = {}

tests["NaN and infinity are not finite numbers; strings are not numbers"] = function()
	assert(ShotRules.isFinite(3.5))
	assert(not ShotRules.isFinite(0 / 0))
	assert(not ShotRules.isFinite(math.huge))
	assert(not ShotRules.isFinite(-math.huge))
	assert(not ShotRules.isFinite("3"))
end

tests["a first shot is always allowed; a second must wait most of the interval"] = function()
	assert(ShotRules.cooldownOk(nil, 100))
	assert(not ShotRules.cooldownOk(100, 100 + Blaster.FIRE_INTERVAL * 0.5))
	assert(ShotRules.cooldownOk(100, 100 + Blaster.FIRE_INTERVAL))
end

tests["a shot must start near the head and land within range"] = function()
	assert(ShotRules.originOk(2))
	assert(not ShotRules.originOk(25))
	assert(not ShotRules.originOk(0 / 0))
	assert(ShotRules.inRange(Blaster.RANGE))
	assert(not ShotRules.inRange(Blaster.RANGE + 50))
	assert(not ShotRules.inRange(0 / 0))
end

tests["the judged time is the claimed time, kept within the last moments"] = function()
	assert(ShotRules.judgeTime(99.8, 100) == 99.8)
	assert(ShotRules.judgeTime(105, 100) == 100) -- no shots from the future
	assert(ShotRules.judgeTime(50, 100) < 100 and ShotRules.judgeTime(50, 100) > 99) -- no shots from long ago
	assert(ShotRules.judgeTime(0 / 0, 100) == 100)
end

tests["a hit counts only on the disc, not beside it or far in front of it"] = function()
	local radius = 2.5
	assert(ShotRules.onFace(0, 0, 0, radius))
	assert(ShotRules.onFace(1.5, 1.5, 0.3, radius))
	assert(not ShotRules.onFace(3, 2, 0, radius)) -- beside the disc
	assert(not ShotRules.onFace(0, 0, 3, radius)) -- in the air in front of it
	assert(not ShotRules.onFace(0 / 0, 0, 0, radius))
end

return tests
