--!strict
-- Where a ranged shot that misses goes.

local Aim = {}

local MISS_SIDE_MIN = 2.5 -- a miss lands at least this far to one side of the target
local MISS_SIDE_MAX = 5
local MISS_PAST_MAX = 3 -- and up to this far beyond it

-- The ground-plane offset (x, z) from a target to where a missed shot lands,
-- for a shot travelling along (dirX, dirZ). It lands 2.5 to 5 studs to the
-- left or right of the line, and up to 3 studs past the target, so it is
-- always a visible miss. The rolls are numbers in [0, 1) (math.random() in
-- the game, fixed in tests).
function Aim.missOffset(
	dirX: number,
	dirZ: number,
	sideRoll: number,
	spreadRoll: number,
	pastRoll: number
): (number, number)
	local length = math.sqrt(dirX * dirX + dirZ * dirZ)
	local ux, uz = 0, 1
	if length > 1e-6 then
		ux, uz = dirX / length, dirZ / length
	end
	local side = if sideRoll < 0.5 then -1 else 1
	local across = side * (MISS_SIDE_MIN + (MISS_SIDE_MAX - MISS_SIDE_MIN) * math.clamp(spreadRoll, 0, 1))
	local along = MISS_PAST_MAX * math.clamp(pastRoll, 0, 1)
	-- (-uz, ux) is the line turned a quarter to the left.
	return -uz * across + ux * along, ux * across + uz * along
end

return Aim
