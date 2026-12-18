--!strict
-- How a hired soldier gets to where they want to be (their place behind the
-- knight, or an invader they chase): walk straight, follow a computed path, or
-- catch up by being moved next to the knight. Also when to ask for a new path,
-- and the detour through the sally port for a soldier on the other side of the
-- north wall. Pure: no game; TroopService measures and acts.

local MapLayout = require("../config/MapLayout")

export type Mode = "direct" | "path" | "catchup"
export type Point = MapLayout.Point

export type Situation = {
	knightDistance: number?, -- studs to the knight, nil while the knight is dead
	stuckFor: number, -- seconds without progress while trying to move
	clear: boolean, -- nothing solid in the way and dry ground all along the line
	flatDistance: number, -- studs to the goal on the ground plane
	rise: number, -- height difference to the goal, in studs (either way)
}

export type PathState = {
	now: number,
	computedAt: number?, -- when the last path was computed, nil if never
	goalMoved: number?, -- studs the goal moved since then, nil without a path
	blocked: boolean, -- Path.Blocked fired ahead of the soldier
	finished: boolean, -- every waypoint walked but the goal not reached
}

local Follow = {}

Follow.CATCHUP_DISTANCE = 120 -- farther than this from the knight: move them next to the knight
Follow.STUCK_SECONDS = 4 -- this long without progress: the same
Follow.CLOSE = 4 -- this near the goal, always walk straight
Follow.LEVEL_RISE = 3 -- a climb this small is level ground
Follow.LEVEL_SLOPE = 0.35 -- or a climb this steep or gentler (hills, not stairs or walls)
Follow.REPATH_MOVED = 8 -- recompute once the goal has moved this far
Follow.REPATH_SECONDS = 1.5 -- and never more often than this per soldier
Follow.PORT_REACHED = 4 -- this near one end of the sally port, head for the other

-- How to move toward the goal this tick.
function Follow.decide(situation: Situation): Mode
	local knight = situation.knightDistance
	if knight and (knight > Follow.CATCHUP_DISTANCE or situation.stuckFor >= Follow.STUCK_SECONDS) then
		return "catchup"
	end
	if situation.flatDistance <= Follow.CLOSE and situation.rise <= Follow.LEVEL_RISE then
		return "direct"
	end
	local level = situation.rise <= math.max(Follow.LEVEL_RISE, situation.flatDistance * Follow.LEVEL_SLOPE)
	if situation.clear and level then
		return "direct"
	end
	return "path"
end

-- Whether a soldier in path mode should ask for a new path now.
function Follow.shouldRepath(state: PathState): boolean
	local computedAt = state.computedAt
	if computedAt and state.now - computedAt < Follow.REPATH_SECONDS then
		return false
	end
	local moved = state.goalMoved
	return moved == nil or moved > Follow.REPATH_MOVED or state.blocked or state.finished
end

export type Side = "in" | "out" | "wall" | "port"

-- Where a point is relative to the curtain wall: inside the courtyard, outside,
-- up on the wall walk or a tower, or in the sally port's passage.
function Follow.side(point: Point): Side
	local wall = MapLayout.WALL
	local inside = point.x > wall.minX and point.x < wall.maxX and point.z > wall.minZ and point.z < wall.maxZ
	if not inside then
		return "out"
	end
	if point.y > MapLayout.WALKWAY_Y - 6 then
		return "wall"
	end
	local port = MapLayout.SALLY_PORT_CENTER
	if point.z <= wall.minZ + MapLayout.WALL_THICKNESS and math.abs(point.x - port.x) <= MapLayout.SALLY_PORT_WIDTH then
		return "port"
	end
	return "in"
end

local function flat(a: Point, b: Point): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- The point to head for instead of `to` when getting there means going
-- through the sally port (from inside the castle to outside or back), or nil
-- to head straight for `to`. A soldier first walks to the near end of the
-- passage, then through it to the far end, then on.
function Follow.sallyWaypoint(from: Point, to: Point): Point?
	local a, b = Follow.side(from), Follow.side(to)
	local fromOut, toOut = a == "out", b == "out"
	if a == "port" then
		if b == "port" then
			return nil
		end
		return if toOut then MapLayout.SALLY_PORT_OUTSIDE else MapLayout.SALLY_PORT_INSIDE
	end
	if b == "port" then
		return if fromOut then MapLayout.SALLY_PORT_OUTSIDE else MapLayout.SALLY_PORT_INSIDE
	end
	if fromOut == toOut then
		return nil
	end
	local near = if fromOut then MapLayout.SALLY_PORT_OUTSIDE else MapLayout.SALLY_PORT_INSIDE
	local far = if fromOut then MapLayout.SALLY_PORT_INSIDE else MapLayout.SALLY_PORT_OUTSIDE
	if a ~= "wall" and flat(from, near) <= Follow.PORT_REACHED then
		return far
	end
	return near
end

return Follow
