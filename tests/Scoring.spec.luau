--!strict
local Scoring = require("../src/shared/logic/Scoring")
local Targets = require("../src/shared/config/Targets")

local tests = {}

tests["the yellow centre is a bullseye, the rings outside it are not"] = function()
	local radius = 2.5
	assert(Scoring.isBullseye(0, radius))
	assert(Scoring.isBullseye(radius * Targets.BULLSEYE_FRACTION, radius))
	assert(not Scoring.isBullseye(radius * Targets.BULLSEYE_FRACTION + 0.01, radius))
	assert(not Scoring.isBullseye(radius, radius))
end

tests["a bullseye doubles the tier's points"] = function()
	assert(Scoring.points("Common", false) == 10)
	assert(Scoring.points("Common", true) == 20)
	assert(Scoring.points("Legendary", true) == 150)
end

tests["rarer tiers are worth more, smaller and slower to come back"] = function()
	local order: { Targets.Tier } = { "Common", "Rare", "Epic", "Legendary" }
	for i = 2, #order do
		local lower, higher = Targets.TIERS[order[i - 1]], Targets.TIERS[order[i]]
		assert(higher.points > lower.points, `{order[i]} should be worth more than {order[i - 1]}`)
		assert(higher.respawnSeconds > lower.respawnSeconds, `{order[i]} should respawn slower`)
	end
	assert(Targets.TIERS.Epic.radius < Targets.TIERS.Common.radius)
end

tests["isTier accepts the four tiers only"] = function()
	assert(Targets.isTier("Epic"))
	assert(not Targets.isTier("Mythic"))
	assert(not Targets.isTier(5))
	assert(not Targets.isTier(nil))
end

return tests
