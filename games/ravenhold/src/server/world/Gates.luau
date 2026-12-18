--!strict
-- The gatehouse and the sally port, both in the north wall.
-- Gatehouse: two square towers in front of the main gate, joined by a screen
-- wall with a deep round arch (two orders of voussoirs, a keystone and a hood
-- mould), the raised portcullis in its slot behind the arch, and a chamber
-- over the passage with murder holes in its floor. One corbelled,
-- machicolated parapet runs across the whole front, with the castle's arms
-- carved in it over the arch. The towers have battered plinths, quoins, a
-- string course level with the curtain wall's, crossbow loops, a lit window,
-- banners, torches, slate pyramid roofs with flags, and a door onto the walk.
-- The doorway itself (GATE_WIDTH x GATE_HEIGHT through the wall) stays empty:
-- GateService builds and breaks the doors. Between the towers nothing comes
-- below Y = GATE_HEIGHT except flat stains at most 0.05 thick, and the slot
-- between the chamber and the wall (Z = -56..-53.5) stays open for the oil,
-- which pours from the outer face of the wall's parapet above it.
-- Sally port: an invisible "SallyBarrier" fills the doorway (defenders pass,
-- invaders do not), with the heavy door swung open against the passage side,
-- a dressed stone surround with a relieving arch, torches, and a "SALLY PORT"
-- sign above it on both faces.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.CastleKit)
local Props = require(script.Parent.Props)

local Gates = {}

local K = Kit.colors

local W = MapLayout.WALL
local T = MapLayout.WALL_THICKNESS
local TOP = MapLayout.WALKWAY_Y
local GATE_HALF = MapLayout.GATE_WIDTH / 2
local GATE_TOP = MapLayout.GATE_HEIGHT

-- The gatehouse towers: X = +-(9..21), standing out 10 studs from the wall.
local TOWER_INNER = GATE_HALF
local TOWER_OUTER = 21
local TOWER_FRONT = W.minZ - 10
local TOWER_BACK = W.minZ
local TOWER_TOP = 28.5 -- top of the masonry; the parapet stands on corbels here
local REACH = 1.2 -- how far the corbelled parapet stands out from a face
local PARAPET_DEPTH = 1.5
local PARAPET_TOP = TOWER_TOP + 3
local CORBEL_BOTTOM = TOWER_TOP - 1.65
local FRONT_EDGE = TOWER_OUTER + REACH -- the front parapet runs X = -22.2..22.2
local PARAPET_INNER = REACH - PARAPET_DEPTH -- inner side of a corbelled parapet
local STRING_Y = 16.6 -- level with the curtain wall's string course
local PLINTH_TOP = 5

-- Between the towers: the screen wall with the arch, the portcullis slot,
-- then the chamber over the passage. Z = -56..-53.5 stays open to the sky.
local SCREEN_BACK = TOWER_FRONT + 2
local PORTCULLIS_Z = SCREEN_BACK + 0.4
local CHAMBER_FRONT = SCREEN_BACK + 0.8
local CHAMBER_BACK = W.minZ - 4
local CHAMBER_FLOOR = TOP + 0.5
local ARCH_RING = 1.8 -- radial depth of the outer order's voussoirs

local SALLY = MapLayout.SALLY_PORT_CENTER
local SALLY_HALF = MapLayout.SALLY_PORT_WIDTH / 2
local SALLY_HEIGHT = MapLayout.SALLY_PORT_HEIGHT
local SIGN_Y = 15.55 -- between the relieving arch and the string course

local FRONT: Kit.Face = { alongX = true, face = TOWER_FRONT, out = -1 }
local BACK: Kit.Face = { alongX = true, face = TOWER_BACK, out = 1 }
local NORTH_OUT: Kit.Face = { alongX = true, face = W.minZ, out = -1 }
local NORTH_IN: Kit.Face = { alongX = true, face = W.minZ + T, out = 1 }

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- A gatehouse tower's outer side face (facing west or east).
local function outerFace(side: number): Kit.Face
	return { alongX = false, face = side * TOWER_OUTER, out = side }
end

-- A gatehouse tower's face on the passage between the towers.
local function passageFace(side: number): Kit.Face
	return { alongX = false, face = side * TOWER_INNER, out = -side }
end

local function sorted(a: number, b: number): (number, number)
	return math.min(a, b), math.max(a, b)
end

type RingOptions = {
	-- Extra radial length of every other stone, and of the middle (key) stone.
	long: number?,
	key: number?,
	-- Lowest Y (frame space) any stone may reach: the springing line.
	floor: number?,
	look: Kit.Look?,
	color: Color3?,
}

-- A ring of voussoirs in the plane of a face. `frame` is on the face at the
-- arch's centre (-Z out of the face). `count` stones run from angle a0 to a1
-- (radians from the frame's +X) between radius r0 and r0 + depth, out0..out1
-- from the face; alternate stones stand a little less proud so neighbours
-- never share a front face. A stone that would dip below the springing line
-- is lifted onto it.
local function ring(
	parent: Instance,
	frame: CFrame,
	r0: number,
	depth: number,
	a0: number,
	a1: number,
	count: number,
	out0: number,
	out1: number,
	options: RingOptions?
)
	local opts: RingOptions = options or {}
	local floor = opts.floor or 0
	local step = (a1 - a0) / count
	for i = 0, count - 1 do
		local key = opts.key ~= nil and i * 2 == count - 1
		local extra = if key then opts.key or 0 elseif i % 2 == 0 then opts.long or 0 else 0
		local outer = r0 + depth + extra
		local width = 2 * outer * math.sin(step / 2) + 0.06 + (if key then 0.2 else 0)
		local proud = out1 + (if key then 0.12 elseif i % 2 == 1 then -0.06 else 0)
		local length = outer - r0
		local angle = a0 + (i + 0.5) * step
		local mid = (r0 + outer) / 2
		local lowest = mid * math.sin(angle)
			- width / 2 * math.abs(math.cos(angle))
			- length / 2 * math.abs(math.sin(angle))
		local lift = math.max(0, floor - lowest)
		local cf = CFrame.new(0, lift, 0)
			* CFrame.Angles(0, 0, angle - math.pi / 2)
			* CFrame.new(0, mid, -(out0 + proud) / 2)
		Kit.block(
			parent,
			"Voussoir",
			v(width, length, proud - out0),
			frame * cf,
			opts.look or "ashlar",
			Build.vary(opts.color or K.paleAshlar, 0.05),
			"trim"
		)
	end
end

-- Quoins: dressed corner stones, alternately long and short, a little proud
-- of face f from `corner` along `dir` (+1 or -1), between y0 and y1. `first`
-- (0 or 1) sets which course starts long, so two faces of a corner interlock;
-- `lead` carries the stones past the corner to cover the other face's ends.
local function quoins(
	model: Model,
	f: Kit.Face,
	corner: number,
	dir: number,
	y0: number,
	y1: number,
	first: number,
	lead: number
)
	local n = math.max(1, math.floor((y1 - y0) / 1.15))
	local h = (y1 - y0) / n
	for i = 0, n - 1 do
		local length = if (i + first) % 2 == 0 then 1.8 else 1.1
		local a0, a1 = sorted(corner - dir * lead, corner + dir * length)
		Kit.slab(
			model,
			f,
			"Quoin",
			a0,
			a1,
			y0 + i * h + 0.04,
			y0 + (i + 1) * h - 0.04,
			-0.05,
			0.12,
			"ashlar",
			Build.vary(K.paleAshlar, 0.05),
			"trim"
		)
	end
end

-- Corbels under a projecting parapet at the given points along f, with a
-- murder slot (a dark gap in the parapet's underside) between neighbours.
local function corbelTable(model: Model, f: Kit.Face, positions: { number })
	local at = table.clone(positions)
	table.sort(at)
	for i, a in at do
		Kit.corbel(model, Kit.frame(f, a, TOWER_TOP), REACH, 1.3)
		local nextAt = at[i + 1]
		if nextAt and nextAt - a > 1.9 then
			Kit.slab(
				model,
				f,
				"MurderSlot",
				a + 0.7,
				nextAt - 0.7,
				TOWER_TOP - 0.08,
				TOWER_TOP,
				0.15,
				REACH - 0.15,
				nil,
				K.hole,
				"decor"
			)
		end
	end
end

-- A parapet on the tower tops along f from a0 to a1, out0..out1 from the face.
local function parapetRun(model: Model, f: Kit.Face, a0: number, a1: number, out0: number, out1: number)
	Kit.pieces(a0, a1, 5, 9, function(p0, p1)
		Kit.slab(model, f, "Parapet", p0, p1, TOWER_TOP, PARAPET_TOP, out0, out1, "ashlar", Build.vary(K.ashlar, 0.035))
	end)
end

---------------------------------------------------------------------------
-- Gatehouse towers.

-- A small oak door from the wall walk into a tower, in a stone surround.
-- `frame` is on the face at the threshold's centre.
local function towerDoor(model: Model, frame: CFrame)
	local stone = Build.vary(K.paleAshlar, 0.04)
	Kit.onFace(model, frame, "Door", -1.4, 1.4, 0, 5.2, -0.05, 0.1, "planks", Build.vary(K.oak, 0.05), "trim")
	Kit.onFace(model, frame, "DoorJamb", -2.05, -1.4, 0, 5.2, -0.1, 0.32, "ashlar", stone, "trim")
	Kit.onFace(model, frame, "DoorJamb", 1.4, 2.05, 0, 5.2, -0.1, 0.32, "ashlar", stone, "trim")
	Kit.onFace(model, frame, "DoorLintel", -2.25, 2.25, 5.2, 5.95, -0.1, 0.36, "ashlar", stone, "trim")
	for _, y in { 1.1, 4.1 } do
		Kit.onFace(model, frame, "DoorStrap", -1.35, 1.0, y - 0.11, y + 0.11, 0.1, 0.16, "iron", K.iron, "decor")
	end
	Kit.cylinder(
		model,
		"DoorRing",
		v(0.08, 0.5, 0.5),
		frame * CFrame.new(0.95, 2.6, -0.16) * CFrame.Angles(0, math.pi / 2, 0),
		"iron",
		K.iron,
		"decor"
	)
end

local function gatehouseTower(model: Model, side: number)
	local lo, hi = sorted(side * TOWER_INNER, side * TOWER_OUTER)
	local midX = side * (TOWER_INNER + TOWER_OUTER) / 2
	local outer = outerFace(side)
	local passage = passageFace(side)

	-- The body, in lifts a shade apart.
	local cuts = { -4, 6, 13, 21, TOWER_TOP }
	for i = 1, #cuts - 1 do
		Kit.box(
			model,
			"Wall",
			v(lo, cuts[i], TOWER_FRONT),
			v(hi, cuts[i + 1], TOWER_BACK),
			"ashlar",
			Build.vary(K.ashlar, 0.035)
		)
	end

	-- A battered plinth: shallow on the front (the road runs close by), full
	-- on the outer side; none in the passage. The front one runs past the
	-- corner to cover the end of the side one.
	local plinthLo, plinthHi = sorted(side * TOWER_INNER, side * (TOWER_OUTER + 2.4))
	Kit.plinth(model, FRONT, plinthLo, plinthHi, PLINTH_TOP, 1.2)
	Kit.plinth(model, outer, TOWER_FRONT, TOWER_BACK, PLINTH_TOP, 2.4)
	Kit.damp(model, FRONT, lo, hi, PLINTH_TOP + 0.45)
	Kit.damp(model, outer, TOWER_FRONT, TOWER_BACK, PLINTH_TOP + 0.45)
	Kit.damp(model, passage, TOWER_FRONT, W.minZ + T, 0)
	Kit.stones(model, FRONT, lo, hi, 6.5, 15.5)
	Kit.stones(model, outer, TOWER_FRONT, TOWER_BACK, 6.5, 15.5)
	Kit.putlogs(model, outer, TOWER_FRONT, TOWER_BACK)

	-- The string course, clear of the arch's hood mould, meeting the curtain
	-- wall's at the back corner.
	local courseLo, courseHi = sorted(side * 12, side * (TOWER_OUTER + 0.38))
	Kit.stringCourse(model, FRONT, courseLo, courseHi, STRING_Y)
	Kit.stringCourse(model, outer, TOWER_FRONT + 0.1, TOWER_BACK - 0.38, STRING_Y)

	-- Quoins at the outer corner (both faces) and the passage edge.
	for _, span in { { PLINTH_TOP + 0.45, STRING_Y }, { STRING_Y + 0.8, CORBEL_BOTTOM } } do
		quoins(model, FRONT, side * TOWER_OUTER, -side, span[1], span[2], 0, 0.12)
		quoins(model, outer, TOWER_FRONT, 1, span[1], span[2], 1, 0)
	end
	quoins(model, FRONT, side * TOWER_INNER, side, PLINTH_TOP + 0.45, GATE_TOP - 0.6, 0, 0)
	-- The impost the arch springs from.
	local impostLo, impostHi = sorted(side * TOWER_INNER, side * (TOWER_INNER + 1.9))
	Kit.slab(
		model,
		FRONT,
		"Impost",
		impostLo,
		impostHi,
		GATE_TOP - 0.6,
		GATE_TOP,
		-0.1,
		0.34,
		"ashlar",
		Build.vary(K.paleAshlar, 0.04),
		"trim"
	)

	-- Loops and a window; the front's upper slits flank the banner.
	Kit.crossSlit(model, Kit.frame(FRONT, midX, 9), 4)
	Kit.slit(model, Kit.frame(FRONT, side * 12.4, 20.5), 2.4)
	Kit.slit(model, Kit.frame(FRONT, side * 18.4, 20.5), 2.4)
	local sideZ = (TOWER_FRONT + TOWER_BACK) / 2
	Kit.crossSlit(model, Kit.frame(outer, sideZ, 10), 4)
	Kit.window(model, Kit.frame(outer, sideZ, 19.8), 1.4, 2.4, true)
	Kit.soot(model, Kit.frame(outer, sideZ, 21.75), 1.6, 2.5)

	-- The hero torch by the gate (one of the two lights with shadows).
	Kit.sconce(model, Kit.frame(FRONT, side * 11.6, 9), { range = 20, brightness = 2, shadows = true })
	Kit.soot(model, Kit.frame(FRONT, side * 11.6, 10.9), 1.4, 3.2)
	Props.banner(model, CFrame.new(midX, 26.4, TOWER_FRONT - 0.55), 3.6, 9, "ravenhold")

	-- Moss down the north and side faces from under the corbels.
	Kit.streak(model, Kit.frame(FRONT, side * 10.6, CORBEL_BOTTOM), 3, 0.9)
	Kit.streak(model, Kit.frame(outer, TOWER_BACK - 2.5, CORBEL_BOTTOM), 3.5, 1)

	-- The corbelled parapet on the outer side. Its last stretch, above the
	-- curtain wall's battlements, stands flush instead (the back parapet).
	corbelTable(model, outer, { TOWER_FRONT + 1, TOWER_FRONT + 3.4, TOWER_FRONT + 5.6, TOWER_FRONT + 7.8 })
	local flushZ = TOWER_BACK - PARAPET_DEPTH
	parapetRun(model, outer, TOWER_FRONT - PARAPET_INNER, flushZ, PARAPET_INNER, REACH)
	Kit.merlons(
		model,
		outer,
		TOWER_FRONT - PARAPET_INNER + 0.15,
		flushZ - 0.15,
		PARAPET_TOP,
		PARAPET_INNER,
		REACH,
		{ slits = true, moss = 0.15 }
	)
	-- Flush parapets on the back (over the walk) and on the passage side.
	local backLo, backHi = sorted(side * TOWER_INNER, side * TOWER_OUTER)
	parapetRun(model, BACK, backLo, backHi, -PARAPET_DEPTH, 0)
	Kit.merlons(model, BACK, backLo, backHi, PARAPET_TOP, -PARAPET_DEPTH, 0, { moss = 0.1 })
	parapetRun(model, passage, TOWER_FRONT - PARAPET_INNER, flushZ, -PARAPET_DEPTH, 0)
	Kit.merlons(model, passage, TOWER_FRONT - PARAPET_INNER + 0.15, flushZ - 0.15, PARAPET_TOP, -PARAPET_DEPTH, 0)

	-- A slate pyramid roof inside the parapets, with the flag on its apex.
	local innerLo, innerHi = sorted(side * (TOWER_INNER + PARAPET_DEPTH), side * (TOWER_OUTER + PARAPET_INNER))
	local cx = (innerLo + innerHi) / 2
	local cz = (TOWER_FRONT - PARAPET_INNER + flushZ) / 2
	local sizeX = innerHi - innerLo - 0.8
	local sizeZ = flushZ - (TOWER_FRONT - PARAPET_INNER) - 0.8
	local eave = TOWER_TOP + 1.1
	Kit.box(
		model,
		"RoofPlate",
		v(cx - sizeX / 2, TOWER_TOP, cz - sizeZ / 2),
		v(cx + sizeX / 2, eave, cz + sizeZ / 2),
		"ashlar",
		K.ashlar,
		"trim"
	)
	Kit.pyramid(model, v(cx, eave, cz), sizeX, sizeZ, 9, "slateRoof", K.slate)
	Props.flag(model, v(cx, eave + 8.8, cz), 7, 4.5, "ravenhold")

	towerDoor(model, Kit.frame(BACK, midX, TOP))
end

---------------------------------------------------------------------------
-- Between the towers.

-- The screen wall: a deep round arch springing from the gate's top, solid
-- coursed fill around it, and a hood mould over it.
local function screenWall(model: Model)
	local z0, z1 = TOWER_FRONT, SCREEN_BACK
	local outerRadius = GATE_HALF + ARCH_RING
	-- Fill course by course, each cut where the ring's outer circle crosses
	-- its top so the ring stones cover the joint.
	local y = GATE_TOP
	while y < TOWER_TOP - 0.01 do
		local top = math.min(y + Build.random:NextNumber(1.3, 1.7), TOWER_TOP)
		if TOWER_TOP - top < 0.6 then
			top = TOWER_TOP
		end
		local rise = top - GATE_TOP
		local half = if rise < outerRadius then math.sqrt(outerRadius * outerRadius - rise * rise) else 0
		local color = Build.vary(K.ashlar, 0.035)
		if half <= 0.05 then
			Kit.box(model, "Wall", v(-GATE_HALF, y, z0), v(GATE_HALF, top, z1), "ashlar", color)
		elseif half < GATE_HALF - 0.1 then
			Kit.box(model, "Wall", v(-GATE_HALF, y, z0), v(-half, top, z1), "ashlar", color)
			Kit.box(model, "Wall", v(half, y, z0), v(GATE_HALF, top, z1), "ashlar", color)
		end
		y = top
	end

	local centre = Kit.frame(FRONT, 0, GATE_TOP)
	local depth = SCREEN_BACK - TOWER_FRONT
	-- Outer order: long and short voussoirs and a keystone, standing proud.
	ring(model, centre, GATE_HALF, ARCH_RING, 0, math.pi, 15, -depth - 0.05, 0.3, { long = 0.4, key = 0.6 })
	-- Inner order, recessed, so the arch reads deep.
	ring(model, centre, GATE_HALF - 0.7, 0.7, 0, math.pi, 13, -depth - 0.05, -0.45)
	-- Hood mould with label stops.
	ring(model, centre, outerRadius + 0.7, 0.4, 0, math.pi, 18, -0.1, 0.32)
	for _, side in { -1, 1 } do
		local a0, a1 = sorted(side * (outerRadius + 0.7), side * (outerRadius + 1.1))
		Kit.slab(
			model,
			FRONT,
			"LabelStop",
			a0,
			a1,
			GATE_TOP - 0.6,
			GATE_TOP,
			-0.1,
			0.36,
			"ashlar",
			Build.vary(K.paleAshlar, 0.04),
			"trim"
		)
		Kit.streak(model, Kit.frame(FRONT, side * 8, CORBEL_BOTTOM), 2.4, 0.8)
	end
end

-- The portcullis, raised into its slot: an oak lattice shod with iron, its
-- spiked bottom hanging in the top of the opening, above GATE_TOP. Iron-dark
-- grooves run down the towers' passage faces where it would drop.
local function portcullis(model: Model)
	local bottom, top = GATE_TOP + 1.4, TOWER_TOP - 1
	local x = -GATE_HALF + 0.75
	while x < GATE_HALF - 0.5 do
		Kit.block(
			model,
			"PortcullisBar",
			v(0.42, top - bottom, 0.42),
			CFrame.new(x, (bottom + top) / 2, PORTCULLIS_Z),
			"beam",
			Build.vary(K.darkOak, 0.05),
			"trim"
		)
		Kit.block(
			model,
			"PortcullisShoe",
			v(0.3, 0.6, 0.3),
			CFrame.new(x, bottom - 0.3, PORTCULLIS_Z),
			"iron",
			K.iron,
			"trim"
		)
		Kit.block(
			model,
			"PortcullisSpike",
			v(0.16, 0.4, 0.16),
			CFrame.new(x, bottom - 0.8, PORTCULLIS_Z),
			"iron",
			K.iron,
			"trim"
		)
		x += 1.5
	end
	for y = bottom + 0.5, top - 0.3, 1.7 do
		Kit.block(
			model,
			"PortcullisBar",
			v(GATE_HALF * 2, 0.36, 0.34),
			CFrame.new(0, y, PORTCULLIS_Z),
			"beam",
			Build.vary(K.darkOak, 0.05),
			"trim"
		)
	end
	Kit.block(
		model,
		"PortcullisShoe",
		v(GATE_HALF * 2, 0.3, 0.48),
		CFrame.new(0, bottom + 0.15, PORTCULLIS_Z),
		"iron",
		K.iron,
		"trim"
	)
	for _, side in { -1, 1 } do
		Kit.slab(
			model,
			passageFace(side),
			"PortcullisGroove",
			PORTCULLIS_Z - 0.35,
			PORTCULLIS_Z + 0.35,
			0,
			TOWER_TOP,
			0,
			0.04,
			nil,
			K.hole,
			"decor"
		)
	end
end

-- The chamber over the passage, behind the portcullis slot, with murder
-- holes in its floor.
local function chamber(model: Model)
	Kit.box(
		model,
		"Wall",
		v(-GATE_HALF, CHAMBER_FLOOR, CHAMBER_FRONT),
		v(GATE_HALF, TOWER_TOP, CHAMBER_BACK),
		"ashlar",
		Build.vary(K.ashlar, 0.035)
	)
	local z = (CHAMBER_FRONT + CHAMBER_BACK) / 2
	for _, x in { -6, -2, 2, 6 } do
		Kit.box(
			model,
			"MurderHole",
			v(x - 0.55, CHAMBER_FLOOR - 0.05, z - 0.55),
			v(x + 0.55, CHAMBER_FLOOR, z + 0.55),
			nil,
			K.hole,
			"decor"
		)
	end
end

-- Ravenhold's arms carved in the parapet over the arch: a dressed panel and
-- a shield of weathered paint (a blue field, a gold chief and roundel).
local function arms(model: Model)
	local frame = Kit.frame(FRONT, 0, (TOWER_TOP + PARAPET_TOP) / 2, REACH)
	local field = Build.rgb(118, 128, 150)
	local gold = Build.rgb(214, 186, 112)
	Kit.onFace(
		model,
		frame,
		"ArmsPanel",
		-1.5,
		1.5,
		-1.35,
		1.35,
		-0.05,
		0.12,
		"ashlar",
		Build.vary(K.paleAshlar, 0.03),
		"trim"
	)
	Kit.onFace(model, frame, "Arms", -0.95, 0.95, -0.3, 1.05, 0.12, 0.3, "ashlar", field, "trim")
	Kit.block(
		model,
		"Arms",
		v(1.34, 1.34, 0.15),
		frame * CFrame.new(0, -0.3, -0.195) * CFrame.Angles(0, 0, math.pi / 4),
		"ashlar",
		field,
		"trim"
	)
	Kit.onFace(model, frame, "ArmsChief", -0.95, 0.95, 0.6, 1.05, 0.3, 0.34, "ashlar", gold, "trim")
	Kit.cylinder(
		model,
		"ArmsRoundel",
		v(0.06, 0.7, 0.7),
		frame * CFrame.new(0, 0.05, -0.35) * CFrame.Angles(0, math.pi / 2, 0),
		"ashlar",
		gold,
		"trim"
	)
end

-- One corbelled, machicolated parapet across the whole front.
local function frontParapet(model: Model)
	local corbels: { number } = {}
	for _, x in { 3.2, 6.4, 9.6, 12.4, 15.2, 18, 20.6 } do
		table.insert(corbels, x)
		table.insert(corbels, -x)
	end
	corbelTable(model, FRONT, corbels)
	parapetRun(model, FRONT, -FRONT_EDGE, FRONT_EDGE, PARAPET_INNER, REACH)
	Kit.merlons(model, FRONT, -FRONT_EDGE, FRONT_EDGE, PARAPET_TOP, PARAPET_INNER, REACH, { slits = true, moss = 0.15 })
	arms(model)
end

-- The courtyard side of the gate: a segmental rear arch over the doorway and
-- a torch either side.
local function rearArch(model: Model)
	local rise = 2
	local radius = (GATE_HALF * GATE_HALF + rise * rise) / (2 * rise)
	local centreY = GATE_TOP + rise - radius
	local half = math.asin(GATE_HALF / radius)
	Kit.slab(
		model,
		NORTH_IN,
		"Tympanum",
		-GATE_HALF,
		GATE_HALF,
		GATE_TOP,
		GATE_TOP + rise,
		0,
		0.05,
		"ashlar",
		Build.vary(K.dampLight, 0.04),
		"decor"
	)
	ring(
		model,
		Kit.frame(NORTH_IN, 0, centreY),
		radius,
		2,
		math.pi / 2 - half,
		math.pi / 2 + half,
		11,
		-0.1,
		0.22,
		{ key = 0.4, floor = GATE_TOP - centreY }
	)
	for _, side in { -1, 1 } do
		Kit.sconce(model, Kit.frame(NORTH_IN, side * (GATE_HALF + 2.5), 9))
		Kit.soot(model, Kit.frame(NORTH_IN, side * (GATE_HALF + 2.5), 10.9), 1.4, 3)
	end
end

local function gatehouse(map: Folder)
	local model = Build.model("Gatehouse", map)
	gatehouseTower(model, -1)
	gatehouseTower(model, 1)
	screenWall(model)
	portcullis(model)
	chamber(model)
	frontParapet(model)
	rearArch(model)
end

---------------------------------------------------------------------------
-- Sally port.

-- A wooden sign reading "SALLY PORT" on one face of the wall.
local function sign(model: Model, z: number, facing: Enum.NormalId)
	local board = Kit.block(
		model,
		"SallyPortSign",
		v(5.6, 1.4, 0.3),
		CFrame.new(SALLY.x, SIGN_Y, z),
		"planks",
		K.darkOak,
		"decor"
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = facing
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.6
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "SALLY PORT"
	label.TextScaled = true
	label.FontFace = Font.fromEnum(Enum.Font.Fantasy)
	label.TextColor3 = Build.rgb(236, 204, 120)
	label.TextStrokeTransparency = 0.4
	label.TextStrokeColor3 = Build.rgb(30, 20, 12)
	label.Parent = gui
end

-- The doorway's dressed surround on one face: quoined jambs, a lintel, and a
-- round relieving arch over a rubble tympanum.
local function surround(model: Model, f: Kit.Face)
	local courses = 8
	local h = SALLY_HEIGHT / courses
	for _, side in { -1, 1 } do
		for i = 0, courses - 1 do
			local length = if i % 2 == 0 then 1.4 else 0.9
			local a0, a1 = sorted(SALLY.x + side * SALLY_HALF, SALLY.x + side * (SALLY_HALF + length))
			Kit.slab(
				model,
				f,
				"SallyJamb",
				a0,
				a1,
				i * h + 0.04,
				(i + 1) * h - 0.04,
				-0.05,
				0.18,
				"ashlar",
				Build.vary(K.paleAshlar, 0.05),
				"trim"
			)
		end
	end
	local springY = SALLY_HEIGHT + 0.7
	Kit.slab(
		model,
		f,
		"SallyLintel",
		SALLY.x - SALLY_HALF - 0.8,
		SALLY.x + SALLY_HALF + 0.8,
		SALLY_HEIGHT,
		springY,
		-0.05,
		0.24,
		"ashlar",
		Build.vary(K.paleAshlar, 0.04),
		"trim"
	)
	Kit.slab(
		model,
		f,
		"Tympanum",
		SALLY.x - 2.4,
		SALLY.x + 2.4,
		springY,
		springY + 2.5,
		0,
		0.06,
		"rubble",
		Build.vary(K.rubble, 0.05),
		"decor"
	)
	ring(model, Kit.frame(f, SALLY.x, springY), 2.5, 1, 0, math.pi, 9, -0.05, 0.2, { long = 0.25, key = 0.4 })
end

local function sallyPort(map: Folder)
	local model = Build.model("SallyPort", map)
	local width = MapLayout.SALLY_PORT_WIDTH
	local height = SALLY_HEIGHT
	local outerZ, innerZ = W.minZ, W.minZ + T

	-- The barrier: invaders collide with it, defenders pass (CollisionService
	-- sets which groups collide).
	local barrier = Build.part(model, {
		name = "SallyBarrier",
		size = v(width, height, T),
		cframe = CFrame.new(SALLY.x, SALLY.y, (outerZ + innerZ) / 2),
		color = Build.rgb(255, 255, 255),
		transparency = 1,
	})
	barrier.CanQuery = false
	barrier.CastShadow = false
	barrier.CollisionGroup = CollisionGroups.ENEMY_BARRIER

	-- The door, swung open into the passage against its east side, with iron
	-- straps and nail heads on the face toward the passage.
	local doorX = SALLY.x + width / 2 - 0.3
	local doorLength = 5.6
	local doorZ = innerZ - doorLength / 2
	Kit.block(
		model,
		"SallyDoor",
		v(0.5, height - 0.4, doorLength),
		CFrame.new(doorX, (height - 0.4) / 2, doorZ),
		"planks",
		Build.vary(K.oak, 0.05),
		"solid"
	)
	for _, y in { 1.6, height / 2, height - 2 } do
		Kit.block(
			model,
			"DoorBand",
			v(0.6, 0.35, doorLength - 0.4),
			CFrame.new(doorX - 0.06, y, doorZ),
			"iron",
			K.iron,
			"decor"
		)
		for _, dz in { -2, -0.7, 0.7, 2 } do
			Kit.block(
				model,
				"DoorStud",
				v(0.12, 0.2, 0.2),
				CFrame.new(doorX - 0.42, y, doorZ + dz),
				"iron",
				K.iron,
				"decor"
			)
		end
	end

	-- Surround and sign on both faces; two torches outside, one inside.
	surround(model, NORTH_OUT)
	surround(model, NORTH_IN)
	sign(model, outerZ - 0.2, Enum.NormalId.Front)
	sign(model, innerZ + 0.2, Enum.NormalId.Back)
	for _, side in { -1, 1 } do
		Kit.sconce(model, Kit.frame(NORTH_OUT, SALLY.x + side * 4.9, 7), { range = 14, brightness = 1.3 })
	end
	Kit.sconce(model, Kit.frame(NORTH_IN, SALLY.x - 4.9, 7), { range = 14, brightness = 1.3 })
end

function Gates.build(map: Folder)
	gatehouse(map)
	sallyPort(map)
end

return Gates
