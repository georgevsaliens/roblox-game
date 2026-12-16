--!strict
-- The server's checks on a shot a client reports. A client can lie, so each check
-- has a little slack for lag but no more. Pure: tested in tests/ShotRules.spec.luau.

local Blaster = require("../config/Blaster")
local Targets = require("../config/Targets")

local ShotRules = {}

-- Shots may arrive a bit bunched up by the network, so allow 70% of the interval.
local COOLDOWN_SLACK = 0.7
-- How far the reported muzzle may be from the character's head on the server.
local MAX_ORIGIN_OFFSET = 15
-- Oldest shot time accepted, in seconds before now (covers a slow connection).
local MAX_SHOT_AGE = 0.6
-- Extra room around the face for rounding and the target's rise animation.
local FACE_SLACK = 0.3
local DEPTH_SLACK = 0.9

-- True for a real number (not NaN, not infinite).
function ShotRules.isFinite(value: unknown): boolean
	return type(value) == "number" and math.isfinite(value)
end

-- True if enough time has passed since this player's last accepted shot.
function ShotRules.cooldownOk(lastShotAt: number?, now: number): boolean
	return lastShotAt == nil or now - lastShotAt >= Blaster.FIRE_INTERVAL * COOLDOWN_SLACK
end

-- True if the shot starts close enough to the shooter's head.
function ShotRules.originOk(distanceFromHead: number): boolean
	return distanceFromHead <= MAX_ORIGIN_OFFSET
end

-- True if the hit point is within the blaster's range of the shot origin.
function ShotRules.inRange(distance: number): boolean
	return distance <= Blaster.RANGE + 1
end

-- The moment to judge the shot at: the client's claimed time, kept within the
-- last MAX_SHOT_AGE seconds so nobody can claim a time when a target was elsewhere.
function ShotRules.judgeTime(claimed: number, now: number): number
	if not ShotRules.isFinite(claimed) then
		return now
	end
	return math.clamp(claimed, now - MAX_SHOT_AGE, now)
end

-- True if a hit at (x, y, z) in the face's own space lies on the disc. The disc's
-- flat sides face local ±Z; x and y are across the face.
function ShotRules.onFace(x: number, y: number, z: number, radius: number): boolean
	local offCentre = math.sqrt(x * x + y * y)
	return offCentre <= radius + FACE_SLACK and math.abs(z) <= Targets.THICKNESS / 2 + DEPTH_SLACK
end

return ShotRules
