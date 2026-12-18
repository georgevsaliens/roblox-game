--!strict
-- Where WorldService may and may not put scenery, as pure geometry on plain
-- numbers (x, z in studs, Y up). It decides:
-- - how far a point is from the open ground (field, roads, castle, river, camps)
--   that must stay flat, so the terrain only rises away from it;
-- - where the trees and rocks of the forest stand (a fixed seed, so every
--   server builds the same forest);
-- - where the courtyard clutter and the war-camp props stand, checked against
--   the zones gameplay needs clear (the spec proves every spot is clear).

local MapLayout = require("../config/MapLayout")

type Point = MapLayout.Point
type Box = MapLayout.Box

export type Spot = { kind: string, x: number, z: number, yaw: number, size: number }

local WorldPlan = {}

-- Half the width of the clear corridor along every road.
WorldPlan.ROAD_HALF_WIDTH = 12
-- How far the castle's flat apron reaches beyond the outer wall faces.
WorldPlan.CASTLE_APRON = 30
-- Flat circle around each war camp (props stand inside it, trees outside).
WorldPlan.CAMP_RADIUS = 75
-- Circle around each enemy spawn point kept free of everything.
WorldPlan.SPAWN_CLEAR_RADIUS = 30
-- The forest is scattered over this box (minus everything open).
WorldPlan.FOREST = { minX = -470, maxX = 470, minZ = -500, maxZ = 270 } :: Box

-- Every polyline the invaders walk: the routes and the ladder routes.
local function allRoads(): { { Point } }
	return {
		MapLayout.ROUTES.west,
		MapLayout.ROUTES.east,
		MapLayout.LADDER_ROUTES.west,
		MapLayout.LADDER_ROUTES.east,
	}
end
local ROADS = allRoads()

-- Distance from (x, z) to the segment a-b, in the ground plane.
function WorldPlan.distanceToSegment(x: number, z: number, a: Point, b: Point): number
	local dx, dz = b.x - a.x, b.z - a.z
	local lengthSq = dx * dx + dz * dz
	local t = 0
	if lengthSq > 0 then
		t = math.clamp(((x - a.x) * dx + (z - a.z) * dz) / lengthSq, 0, 1)
	end
	local px, pz = a.x + t * dx - x, a.z + t * dz - z
	return math.sqrt(px * px + pz * pz)
end

function WorldPlan.distanceToPolyline(x: number, z: number, points: { Point }): number
	local best = math.huge
	for i = 1, #points - 1 do
		best = math.min(best, WorldPlan.distanceToSegment(x, z, points[i], points[i + 1]))
	end
	return best
end

-- Distance from (x, z) to the nearest road centre line.
function WorldPlan.distanceToRoads(x: number, z: number): number
	local best = math.huge
	for _, road in ROADS do
		best = math.min(best, WorldPlan.distanceToPolyline(x, z, road))
	end
	return best
end

-- Distance from (x, z) to a box (0 inside it).
function WorldPlan.distanceToBox(x: number, z: number, box: Box): number
	local dx = math.max(box.minX - x, 0, x - box.maxX)
	local dz = math.max(box.minZ - z, 0, z - box.maxZ)
	return math.sqrt(dx * dx + dz * dz)
end

-- How far (x, z) is from the open ground that must stay flat and clear: the
-- field, the road corridors, the castle and its apron, the river and bridge,
-- and the war camps. 0 on the open ground itself. Also returns the distance to
-- the nearest road centre line, which it works out on the way.
function WorldPlan.openDistance(x: number, z: number): (number, number)
	local road = WorldPlan.distanceToRoads(x, z)
	local d = WorldPlan.distanceToBox(x, z, MapLayout.FIELD)
	d = math.min(d, WorldPlan.distanceToBox(x, z, MapLayout.WALL) - WorldPlan.CASTLE_APRON)
	d = math.min(d, WorldPlan.distanceToBox(x, z, MapLayout.RIVER))
	d = math.min(d, WorldPlan.distanceToBox(x, z, MapLayout.BRIDGE))
	d = math.min(d, road - WorldPlan.ROAD_HALF_WIDTH)
	for _, spawn in { MapLayout.ENEMY_SPAWNS.west, MapLayout.ENEMY_SPAWNS.east } do
		local sx, sz = x - spawn.x, z - spawn.z
		d = math.min(d, math.sqrt(sx * sx + sz * sz) - WorldPlan.CAMP_RADIUS)
	end
	return math.max(d, 0), road
end

-- A small deterministic random number generator (a linear congruential
-- generator), so the forest is the same on every server and in the spec.
function WorldPlan.makeRandom(seed: number): () -> number
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

-- Trees: a jittered grid over the forest box. Each candidate is kept if it is
-- clear of the open ground (by its own size plus a margin), with a density that
-- is high at the forest edge near the field and thins out further away.
local TREE_CELL = 21

function WorldPlan.treeSpots(): { Spot }
	local random = WorldPlan.makeRandom(1066)
	local spots: { Spot } = {}
	local forest = WorldPlan.FOREST
	local x = forest.minX
	while x <= forest.maxX do
		local z = forest.minZ
		while z <= forest.maxZ do
			local px = x + (random() - 0.5) * TREE_CELL * 0.9
			local pz = z + (random() - 0.5) * TREE_CELL * 0.9
			local size = 0.75 + random() * 0.65
			local kind = if random() < 0.6 then "pine" else "oak"
			local yaw = random() * math.pi * 2
			local roll = random()
			local open = WorldPlan.openDistance(px, pz)
			-- Near the open ground the forest is dense; far away it thins.
			local density = if open < 90 then 0.55 elseif open < 180 then 0.34 else 0.16
			if open > 6 + size * 7 and roll < density then
				table.insert(spots, { kind = kind, x = px, z = pz, yaw = yaw, size = size })
			end
			z += TREE_CELL
		end
		x += TREE_CELL
	end
	return spots
end

-- Rocks and boulders among the trees, on the same rules but sparser.
function WorldPlan.rockSpots(): { Spot }
	local random = WorldPlan.makeRandom(1215)
	local spots: { Spot } = {}
	local forest = WorldPlan.FOREST
	local count = 0
	while count < 600 and #spots < 70 do
		count += 1
		local px = forest.minX + random() * (forest.maxX - forest.minX)
		local pz = forest.minZ + random() * (forest.maxZ - forest.minZ)
		local size = 1 + random() * 2.2
		local yaw = random() * math.pi * 2
		if WorldPlan.openDistance(px, pz) > 4 + size * 3 then
			table.insert(spots, { kind = "rock", x = px, z = pz, yaw = yaw, size = size })
		end
	end
	return spots
end

---------------------------------------------------------------------------
-- Inside the castle.

local function rect(minX: number, maxX: number, minZ: number, maxZ: number): Box
	return { minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ }
end

local function around(point: Point, half: number): Box
	return rect(point.x - half, point.x + half, point.z - half, point.z + half)
end

-- Boxes in the courtyard that clutter must never touch: gameplay spots, the
-- breach corridor, the buildings themselves and the stairs.
WorldPlan.COURTYARD_KEEP_CLEAR = {
	rect(-10, 10, -64, 13), -- the breach corridor from the gate to the princess
	around(MapLayout.PLAYER_SPAWN, 5),
	rect(-8, 8, 14, 30), -- the dais
	rect(-64, -46, -4, 4), -- west ladder drop and the strip below the ladder
	rect(46, 64, -4, 4), -- east ladder drop
	rect(-38, -30, -44, -32), -- inside the sally port
	rect(-64, -40, -44, -37), -- west stairs
	rect(40, 64, -44, -37), -- east stairs
	rect(-23, 23, 29.5, 62), -- the keep and its door step
	rect(-62.5, -41.5, 15.5, 46.5), -- barracks
	rect(-42, -35, 27, 35), -- in front of the barracks door
	rect(41.5, 62.5, -30.5, -9.5), -- armory
} :: { Box }

-- Paths people walk often, kept clear as bands (half width in studs).
local spawn = MapLayout.PLAYER_SPAWN
WorldPlan.COURTYARD_PATHS = {
	{ points = { spawn, MapLayout.SALLY_PORT_INSIDE }, half = 5 },
	{ points = { spawn, { x = -40, y = 0, z = -41 } }, half = 4 },
	{ points = { spawn, { x = 40, y = 0, z = -41 } }, half = 4 },
}

local function overlaps(x: number, z: number, radius: number, box: Box): boolean
	return x + radius > box.minX and x - radius < box.maxX and z + radius > box.minZ and z - radius < box.maxZ
end

-- True if a prop of this radius at (x, z) is inside the courtyard and touches no
-- clear zone or path.
function WorldPlan.courtyardClear(x: number, z: number, radius: number): boolean
	local yard = MapLayout.COURTYARD
	if x - radius < yard.minX or x + radius > yard.maxX or z - radius < yard.minZ or z + radius > yard.maxZ then
		return false
	end
	for _, box in WorldPlan.COURTYARD_KEEP_CLEAR do
		if overlaps(x, z, radius, box) then
			return false
		end
	end
	for _, path in WorldPlan.COURTYARD_PATHS do
		if WorldPlan.distanceToPolyline(x, z, path.points) < path.half + radius then
			return false
		end
	end
	return true
end

-- How much ground each kind of clutter covers (a radius, in studs).
WorldPlan.PROP_RADIUS = {
	well = 4,
	hayStack = 3,
	cart = 5,
	barrels = 2.5,
	crates = 2.5,
	woodpile = 3,
	dummy = 1.5,
	target = 2.5,
	brazier = 1.5,
	bannerPole = 1,
	weaponRack = 3,
	bench = 2.5,
	tent = 6,
	campfire = 3,
	banner = 1,
	lumber = 4,
	ladders = 4,
	stakes = 3,
} :: { [string]: number }

local function spot(kind: string, x: number, z: number, yawDegrees: number): Spot
	return { kind = kind, x = x, z = z, yaw = math.rad(yawDegrees), size = 1 }
end

-- Life in the courtyard: where each piece of clutter stands. Yaw turns it
-- about Y, counter-clockwise seen from above: 0 faces north (-Z), 90 west,
-- 270 east.
WorldPlan.COURTYARD_PROPS = {
	spot("well", -26, 12, 0),
	spot("hayStack", -37.5, 20, 90),
	spot("barrels", -38.5, 39, 0),
	spot("cart", -32, 46, 160),
	spot("crates", -38, 51, 20),
	spot("woodpile", -30, 58, 90),
	spot("weaponRack", -36, 11.5, 270),
	spot("barrels", -20, -40, 0),
	spot("crates", -15, -40, 10),
	spot("brazier", -14, -33, 0),
	spot("brazier", 14, -33, 0),
	spot("crates", -60, -24, 0),
	spot("barrels", -60, -15, 0),
	spot("hayStack", -59.5, 9, 0),
	spot("cart", -56, -30, 80),
	spot("bench", -20, 24, 90),
	spot("dummy", 20, -2, 0),
	spot("dummy", 27, -2, 10),
	spot("dummy", 34, -2, -10),
	spot("target", 36, 12, 90),
	spot("barrels", 38.5, -12.5, 0),
	spot("crates", 58, -34, 0),
	spot("hayStack", 59.5, 12, 0),
	spot("hayStack", 59.5, 19, 0),
	spot("cart", 54, 32, 90),
	spot("barrels", 60, 44, 0),
	spot("crates", 60, 52, 0),
	spot("woodpile", 32, 58, 90),
	spot("bench", 20, 24, 270),
	spot("brazier", 9.5, 17, 0),
	spot("brazier", -9.5, 17, 0),
	spot("bannerPole", -12.5, 26, 0),
	spot("bannerPole", 12.5, 26, 0),
	spot("weaponRack", 37.5, 40, 90),
} :: { Spot }

---------------------------------------------------------------------------
-- The war camps.

-- Camp props by angle (degrees from the camp's road, which leaves the spawn
-- point at angle 0) and distance from the spawn point.
local CAMP_RING = {
	{ kind = "tent", angle = 62, radius = 44 },
	{ kind = "tent", angle = 98, radius = 50 },
	{ kind = "tent", angle = 132, radius = 45 },
	{ kind = "tent", angle = 166, radius = 52 },
	{ kind = "tent", angle = -62, radius = 44 },
	{ kind = "tent", angle = -98, radius = 50 },
	{ kind = "tent", angle = -132, radius = 45 },
	{ kind = "tent", angle = -166, radius = 52 },
	{ kind = "campfire", angle = 112, radius = 34 },
	{ kind = "campfire", angle = -112, radius = 34 },
	{ kind = "campfire", angle = 180, radius = 36 },
	{ kind = "banner", angle = 40, radius = 34 },
	{ kind = "banner", angle = -40, radius = 34 },
	{ kind = "banner", angle = 145, radius = 33 },
	{ kind = "banner", angle = -145, radius = 33 },
	{ kind = "weaponRack", angle = 78, radius = 60 },
	{ kind = "weaponRack", angle = -78, radius = 60 },
	{ kind = "lumber", angle = 150, radius = 62 },
	{ kind = "ladders", angle = -150, radius = 62 },
	{ kind = "crates", angle = 35, radius = 56 },
	{ kind = "barrels", angle = -35, radius = 56 },
}
-- The palisade: short runs of stakes around the camp, with a gap for the road.
local PALISADE_RADIUS = 68
local PALISADE_GAP_DEGREES = 22

-- Every prop of the camp around ENEMY_SPAWNS[name] ("west" or "east"); yaw
-- faces the spawn point.
function WorldPlan.campProps(name: "west" | "east"): { Spot }
	local centre = if name == "west" then MapLayout.ENEMY_SPAWNS.west else MapLayout.ENEMY_SPAWNS.east
	local route = if name == "west" then MapLayout.ROUTES.west else MapLayout.ROUTES.east
	local base = math.atan2(route[2].z - centre.z, route[2].x - centre.x)
	local spots: { Spot } = {}
	local function place(kind: string, angleDegrees: number, radius: number)
		local angle = base + math.rad(angleDegrees)
		local x = centre.x + math.cos(angle) * radius
		local z = centre.z + math.sin(angle) * radius
		-- Yaw that turns -Z (a model's front) toward the spawn point.
		local yaw = math.atan2(-(centre.x - x), -(centre.z - z))
		table.insert(spots, { kind = kind, x = x, z = z, yaw = yaw, size = 1 })
	end
	for _, item in CAMP_RING do
		place(item.kind, item.angle, item.radius)
	end
	local angle = PALISADE_GAP_DEGREES
	while angle <= 360 - PALISADE_GAP_DEGREES do
		place("stakes", angle, PALISADE_RADIUS)
		angle += 16
	end
	return spots
end

---------------------------------------------------------------------------
-- The field: a few stones and anti-cavalry stakes at its far edges only.

WorldPlan.FIELD_PROPS = {
	spot("stakes", -124, -116, 0),
	spot("stakes", -124, -106, 0),
	spot("stakes", -124, -96, 0),
	spot("stakes", -124, -86, 0),
	spot("stakes", -124, -76, 0),
	spot("stakes", 124, -116, 0),
	spot("stakes", 124, -106, 0),
	spot("stakes", 124, -96, 0),
	spot("stakes", 124, -86, 0),
	spot("stakes", 124, -76, 0),
	spot("stone", -112, -122, 30),
	spot("stone", 104, -121, 75),
	spot("stone", -70, -123, 140),
	spot("stone", 66, -122, 10),
	spot("stone", -118, -60, 200),
	spot("stone", 116, -64, 300),
	spot("stone", 40, -123, 50),
} :: { Spot }

-- True if a field prop of this radius at (x, z) stays off the roads and every
-- gameplay spot outside the walls.
function WorldPlan.fieldClear(x: number, z: number, radius: number): boolean
	if WorldPlan.distanceToRoads(x, z) < WorldPlan.ROAD_HALF_WIDTH + radius then
		return false
	end
	local function near(point: Point, half: number): boolean
		return overlaps(x, z, radius, around(point, half))
	end
	for _, post in MapLayout.MELEE_POSTS do
		if near(post, 2) then
			return false
		end
	end
	for _, pad in MapLayout.PADS do
		if near(pad.position, 3) then
			return false
		end
	end
	if
		near(MapLayout.TROOP_SPAWN_OUTSIDE, 5)
		or near(MapLayout.SALLY_PORT_OUTSIDE, 5)
		or near(MapLayout.GATE_FRONT, 10)
	then
		return false
	end
	return WorldPlan.distanceToBox(x, z, MapLayout.WALL) > radius + 12
end

return WorldPlan
