--!strict
-- How many points a hit is worth. A hit near the centre of the face (the yellow
-- bullseye) counts double. Pure: tested in tests/Scoring.spec.luau.

local Targets = require("../config/Targets")

local Scoring = {}

-- True if a hit `offCentre` studs from the face centre lands in the bullseye.
function Scoring.isBullseye(offCentre: number, radius: number): boolean
	return offCentre <= radius * Targets.BULLSEYE_FRACTION
end

-- Points for hitting a target of `tier`, doubled for a bullseye.
function Scoring.points(tier: Targets.Tier, bullseye: boolean): number
	local base = Targets.TIERS[tier].points
	return if bullseye then base * Targets.BULLSEYE_MULTIPLIER else base
end

return Scoring
