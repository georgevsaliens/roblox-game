--!strict
local Coins = require("../src/shared/logic/Coins")

local tests = {}

tests["ring puts every point on the circle"] = function()
	local points = Coins.ring(6, 16)
	assert(#points == 6, `expected 6 points, got {#points}`)
	for _, point in points do
		local radius = math.sqrt(point.x * point.x + point.z * point.z)
		assert(math.abs(radius - 16) < 1e-9, `point is off the circle: radius {radius}`)
	end
end

tests["a coin nobody has collected can be collected"] = function()
	assert(Coins.canCollect(nil, 0))
end

tests["a collected coin waits RESPAWN_SECONDS before it can be collected again"] = function()
	assert(not Coins.canCollect(100, 100 + Coins.RESPAWN_SECONDS - 0.1))
	assert(Coins.canCollect(100, 100 + Coins.RESPAWN_SECONDS))
end

tests["a touch counts only within MAX_REACH, and NaN never counts"] = function()
	assert(Coins.inReach(0))
	assert(Coins.inReach(Coins.MAX_REACH))
	assert(not Coins.inReach(Coins.MAX_REACH + 0.01))
	assert(not Coins.inReach(0 / 0))
end

return tests
