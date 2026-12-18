--!strict
-- Where everything in Ravenhold stands, in studs. The ground is at Y = 0 and the
-- invaders come from the north (negative Z) toward the castle's north gate.
-- WorldService builds the scenery to fit these points; the gameplay services
-- put the gate, build pads, troops, the princess and the enemies on them.
-- Plain tables, not Vector3, so pure rules and Lune specs can read this file.

export type Point = { x: number, y: number, z: number }
export type Box = { minX: number, maxX: number, minZ: number, maxZ: number }
export type Pad = { id: string, kind: string, position: Point }
export type Ladder = { id: string, base: Point, top: Point, drop: Point }

local function p(x: number, y: number, z: number): Point
	return { x = x, y = y, z = z }
end

local MapLayout = {}

MapLayout.GROUND_Y = 0

-- Curtain wall: outer faces. The wall is THICKNESS deep inward from each face, and
-- its walkway (the top you walk on) is at WALKWAY_Y. The parapet (merlons) runs
-- along the outer edge only; the inner edge is open.
MapLayout.WALL = { minX = -72, maxX = 72, minZ = -52, maxZ = 72 } :: Box
MapLayout.WALL_THICKNESS = 8
MapLayout.WALKWAY_Y = 22
MapLayout.CORNER_TOWER_RADIUS = 11
MapLayout.CORNER_TOWER_HEIGHT = 34

-- The courtyard inside the walls.
MapLayout.COURTYARD = { minX = -64, maxX = 64, minZ = -44, maxZ = 64 } :: Box

-- The main gate: a doorway through the middle of the north wall. GateService
-- builds and breaks the doors themselves; WorldService leaves the opening empty
-- and builds the gatehouse around it (towers at X = +-15, 12 wide, about 30 tall).
MapLayout.GATE_CENTER = p(0, 8, -48) -- centre of the doorway
MapLayout.GATE_WIDTH = 18
MapLayout.GATE_HEIGHT = 16
MapLayout.GATE_FRONT = p(0, 0, -57) -- where attackers stand to batter the gate
MapLayout.GATE_INSIDE = p(0, 0, -36) -- first point inside once the gate is down

-- The sally port: a small open doorway through the north wall. Defenders walk
-- through it; an invisible barrier part in it (CollisionGroup "EnemyBarrier")
-- stops invaders. 6 wide, 10 tall, through the full wall thickness.
MapLayout.SALLY_PORT_CENTER = p(-34, 5, -48)
MapLayout.SALLY_PORT_WIDTH = 6
MapLayout.SALLY_PORT_HEIGHT = 10
MapLayout.SALLY_PORT_OUTSIDE = p(-34, 0, -60)
MapLayout.SALLY_PORT_INSIDE = p(-34, 0, -36)

-- Stairs from the courtyard up to the north walkway, along the inner face of the
-- north wall. Each rises from the courtyard at its inner end to the walkway at
-- its outer end (west: bottom at X = -40, top at X = -64).
MapLayout.STAIRS = {
	{ minX = -64, maxX = -40, minZ = -44, maxZ = -38, bottomX = -40, topX = -64 },
	{ minX = 40, maxX = 64, minZ = -44, maxZ = -38, bottomX = 40, topX = 64 },
}

-- The keep, at the south of the courtyard; its (decorative) door faces north.
MapLayout.KEEP = { minX = -22, maxX = 22, minZ = 31, maxZ = 61 } :: Box
MapLayout.KEEP_HEIGHT = 46

-- Princess Elara stands on a round dais in front of the keep door, facing north.
MapLayout.DAIS_CENTER = p(0, 0, 22)
MapLayout.DAIS_RADIUS = 7
MapLayout.DAIS_HEIGHT = 1.5
MapLayout.PRINCESS = p(0, 1.5, 22)
MapLayout.PRINCESS_FRONT = p(0, 0, 13) -- where attackers stand to strike her

-- Players spawn here (a SpawnLocation), facing north toward the gate.
MapLayout.PLAYER_SPAWN = p(0, 0, 4)

-- Buildings along the courtyard walls (scenery; keep their footprints clear of
-- the ladder drop points below).
MapLayout.BARRACKS = { minX = -62, maxX = -42, minZ = 16, maxZ = 46 } :: Box
MapLayout.ARMORY = { minX = 42, maxX = 62, minZ = -30, maxZ = -10 } :: Box

-- The river north of the castle, crossed by one stone bridge on the road.
MapLayout.RIVER = { minX = -700, maxX = 700, minZ = -162, maxZ = -126 } :: Box
MapLayout.BRIDGE = { minX = -10, maxX = 10, minZ = -172, maxZ = -116 } :: Box
MapLayout.BRIDGE_DECK_Y = 0.5

-- The open field between the bridge and the gate, where the fighting happens.
-- Keep it flat and free of trees and rocks.
MapLayout.FIELD = { minX = -130, maxX = 130, minZ = -126, maxZ = -52 } :: Box

-- Enemy war camps at the forest edge, and the routes each spawn follows.
-- Every route ends at GATE_FRONT. Keep a clear, flat corridor at least 24 studs
-- wide along every route (the road), with no trees, rocks or props on it.
MapLayout.ENEMY_SPAWNS = {
	west = p(-260, 0, -330),
	east = p(260, 0, -330),
}
MapLayout.ROUTES = {
	west = {
		p(-260, 0, -330),
		p(-180, 0, -270),
		p(-90, 0, -215),
		p(0, 0, -186),
		p(0, 0, -170),
		p(0, 0, -118),
		p(0, 0, -90),
		p(0, 0, -57),
	},
	east = {
		p(260, 0, -330),
		p(180, 0, -270),
		p(90, 0, -215),
		p(0, 0, -186),
		p(0, 0, -170),
		p(0, 0, -118),
		p(0, 0, -90),
		p(0, 0, -57),
	},
}

-- Once the gate is down, attackers go from GATE_FRONT through these to the princess.
MapLayout.BREACH_ROUTE = { p(0, 0, -57), p(0, 0, -36), p(0, 0, 13) }

-- Ladder squads leave the road south of the bridge, go around the north-west or
-- north-east tower, raise a ladder against a side wall and climb. EnemyService
-- builds the ladder (rails and rungs) at runtime; WorldService leaves a gap in the
-- parapet at each top point and keeps the ground at each base clear.
MapLayout.LADDER_ROUTES = {
	west = { p(0, 0, -118), p(-60, 0, -100), p(-100, 0, -60), p(-96, 0, 0), p(-80, 0, 0) },
	east = { p(0, 0, -118), p(60, 0, -100), p(100, 0, -60), p(96, 0, 0), p(80, 0, 0) },
}
MapLayout.LADDERS = {
	west = { id = "west", base = p(-80, 0, 0), top = p(-68, 22, 0), drop = p(-50, 0, 0) },
	east = { id = "east", base = p(80, 0, 0), top = p(68, 22, 0), drop = p(50, 0, 0) },
} :: { [string]: Ladder }

-- Build pads. "wall" pads take an Archer Post or a Ballista, the "gate" pad over
-- the gate takes Boiling Oil, "field" pads on the road take Caltrops.
-- DefenseService creates the pads; WorldService keeps these spots clear.
MapLayout.PADS = {
	{ id = "N1", kind = "wall", position = p(-52, 22, -49) },
	{ id = "N2", kind = "wall", position = p(-20, 22, -49) },
	{ id = "N3", kind = "wall", position = p(20, 22, -49) },
	{ id = "N4", kind = "wall", position = p(52, 22, -49) },
	{ id = "W1", kind = "wall", position = p(-69, 22, -24) },
	{ id = "W2", kind = "wall", position = p(-69, 22, 24) },
	{ id = "E1", kind = "wall", position = p(69, 22, -24) },
	{ id = "E2", kind = "wall", position = p(69, 22, 24) },
	{ id = "G1", kind = "gate", position = p(0, 22, -49) },
	{ id = "F1", kind = "field", position = p(0, 0, -78) },
	{ id = "F2", kind = "field", position = p(0, 0, -100) },
	{ id = "F3", kind = "field", position = p(-16, 0, -90) },
	{ id = "F4", kind = "field", position = p(16, 0, -90) },
} :: { Pad }

-- Hired troops. Melee troops march out of the sally port and hold the line in
-- front of the gate; crossbowmen stand on the north walkway.
MapLayout.TROOP_SPAWN_OUTSIDE = p(-34, 0, -62)
MapLayout.MELEE_POSTS = {
	p(-10, 0, -66),
	p(10, 0, -66),
	p(-4, 0, -70),
	p(4, 0, -70),
	p(-16, 0, -72),
	p(16, 0, -72),
	p(-9, 0, -77),
	p(9, 0, -77),
	p(0, 0, -82),
	p(-20, 0, -82),
	p(20, 0, -82),
	p(0, 0, -74),
}
MapLayout.RANGED_POSTS = {
	p(-60, 22, -47),
	p(-36, 22, -47),
	p(-8, 22, -47),
	p(8, 22, -47),
	p(36, 22, -47),
	p(60, 22, -47),
	p(-69, 22, -40),
	p(69, 22, -40),
}

return MapLayout
