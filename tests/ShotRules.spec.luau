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

tests["shots may bunch up a little, but the long-run rate is the blaster's"] = function()
	-- A burst of three bunched-up shots is allowed, a fourth at the same moment is not.
	local ok, left = ShotRules.takeShot(nil, nil, 100)
	assert(ok and left == 2)
	ok, left = ShotRules.takeShot(left, 100, 100)
	assert(ok and left == 1)
	ok, left = ShotRules.takeShot(left, 100, 100)
	assert(ok and left == 0)
	local refused = ShotRules.takeShot(left, 100, 100)
	assert(not refused)
	-- One interval later exactly one more shot is allowed.
	ok, left = ShotRules.takeShot(0, 100, 100 + Blaster.FIRE_INTERVAL)
	assert(ok and left < 1e-6)
	-- Firing steadily at the blaster's rate never runs out.
	local tokens, at = nil :: number?, nil :: number?
	for i = 1, 50 do
		local now = 200 + i * Blaster.FIRE_INTERVAL
		local allowed, remaining = ShotRules.takeShot(tokens, at, now)
		assert(allowed)
		tokens, at = remaining, now
	end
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
