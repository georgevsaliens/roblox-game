--!strict
-- The gatehouse and the sally port, both in the north wall.
--
-- Gatehouse, after Harlech and Caernarfon: two D-shaped towers in front of
-- the gate, rising 20 studs above the curtain's walk on battered feet, with
-- string courses, arrow loops, a window, banners and a door onto the walk.
-- Each carries a corbelled, machicolated parapet (a real slot between the
-- tower face and the parapet) and a stair turret under a steep slate cone.
-- Between them a gate hall spans the passage on a deep, two-centred
-- (pointed) arch of two orders under a hood mould, with a recessed tympanum
-- behind; the passage ceiling behind the arch has murder holes, and the
-- portcullis hangs raised in its grooves just behind the hall. The hall has
-- its own machicolated parapet and Ravenhold's arms carved below it.
-- The murder holes are real shafts up into the hall, dark at the top, in a
-- ceiling of paler dressed slabs so they read from the road; the
-- portcullis's bottom rail carries iron-shod, four-sided teeth.
--
-- The doorway itself (GATE_WIDTH x GATE_HEIGHT through the wall) stays empty:
-- GateService builds and breaks the doors. Between the towers nothing comes
-- below Y = GATE_HEIGHT except flat stains at most 0.05 thick, and the slot
-- between the hall and the wall (Z = -56.5..-53.5) stays open for the oil,
-- which pours from the outer face of the wall's parapet above it (Walls).
--
-- Sally port: an invisible "SallyBarrier" fills the doorway (defenders pass,
-- invaders do not), with the heavy door swung open against the passage side,
-- quoined jambs, a lintel under a segmental relieving arch and drip mould on
-- both faces, torches, and a "SALLY PORT" sign above it on both faces.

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
local GATE_HALF = MapLayout.GATE_WIDTH / 2
local GATE_TOP = MapLayout.GATE_HEIGHT
local WALL_FACE = W.minZ

-- The towers: a straight part X = +-(9..19.5) out to DRUM_Z, ending in a
-- half drum, so the front is at DRUM_Z - DRUM_R.
local TOWER_INNER = GATE_HALF
local TOWER_OUTER = 19.5
local DRUM_R = (TOWER_OUTER - TOWER_INNER) / 2
local DRUM_X = (TOWER_OUTER + TOWER_INNER) / 2
local DRUM_Z = WALL_FACE - 6.5
local DRUM_SIDES = 16
local BASE_Y = -4
local HEAD = 42 -- the roof; the parapet stands on corbels below it
local PARAPET_BASE = HEAD - 1.2
local PARAPET_IN = 0.6 -- the machicolation slot, out from the face
local PARAPET_OUT = 2.1
local SILL = HEAD + 3
local STRING_Y = 18.2 -- level with the curtain's
local STRING_HIGH = 32
local PLINTH_TOP = 6 -- level with the curtain's
local BATTER = 1.8
local TURRET_R = 2.4
local TURRET_TOP = 54
local TURRET_CONE = 10

-- The gate hall over the passage, with its pointed arch.
local HALL_HALF = 9.8
local HALL_FRONT = WALL_FACE - 9
local HALL_BACK = WALL_FACE - 5 -- the oil slot runs from here (-57) to the parapet (-53.5)
local ARCH_HALF = 8.5 -- half the opening at the springing
local ARCH_RADIUS = 11.9 -- each side's arc; centred ARCH_RADIUS - ARCH_HALF beyond the middle
local ARCH_OFFSET = ARCH_RADIUS - ARCH_HALF
local INNER_ORDER = 1.2
local OUTER_ORDER = 1.2
local ARCH_DEPTH = 1.6 -- how deep the arch ring runs before the tympanum
local EXTRADOS = ARCH_RADIUS + INNER_ORDER + OUTER_ORDER
local CEILING = 24 -- the passage ceiling behind the arch
local SHAFT = 2.4 -- how high the murder holes rise into the hall
local MURDER_HOLES = { -4.8, -1.6, 1.6, 4.8 }
local MURDER_HALF = 0.65
local PORTCULLIS_Z = HALL_BACK + 0.25
-- The arch springs just above the gateway, so its lowest voussoirs (set at
-- an angle) stay above GATE_HEIGHT.
local SPRING = GATE_TOP + 0.2

local SALLY = MapLayout.SALLY_PORT_CENTER
local SALLY_HALF = MapLayout.SALLY_PORT_WIDTH / 2
local SALLY_HEIGHT = MapLayout.SALLY_PORT_HEIGHT
local SIGN_Y = 14.8

local NORTH_OUT: Kit.Face = { alongX = true, face = WALL_FACE, out = -1 }
local NORTH_IN: Kit.Face = { alongX = true, face = W.minZ + T, out = 1 }
local HALL: Kit.Face = { alongX = true, face = HALL_FRONT, out = -1 }
local HALL_REAR: Kit.Face = { alongX = true, face = HALL_BACK, out = 1 }
local REAR: Kit.Face = { alongX = true, face = WALL_FACE, out = 1 }

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function sorted(a: number, b: number): (number, number)
	return math.min(a, b), math.max(a, b)
end

---------------------------------------------------------------------------
-- The D towers. `side` is -1 (west) or 1 (east). Angles on the drum are
-- measured as phi: 0 straight out along the flank, 90 degrees straight
-- ahead (north), 180 toward the passage.

local function drumOf(side: number): Kit.Drum
	return { x = side * DRUM_X, z = DRUM_Z, radius = DRUM_R, sides = DRUM_SIDES }
end

local function angleAt(side: number, phi: number): number
	return if side > 0 then -phi else math.pi + phi
end

local function phiOf(side: number, angle: number): number
	local phi = if side > 0 then -angle else angle - math.pi
	return (phi + math.pi) % (2 * math.pi) - math.pi
end

local function flankOf(side: number): Kit.Face
	return { alongX = false, face = side * TOWER_OUTER, out = side }
end

-- The drum faces' angles, phi from 11.25 degrees in steps of 22.5 up to maxPhi.
local function drumFaces(side: number, maxPhi: number): { number }
	local angles: { number } = {}
	local step = 2 * math.pi / DRUM_SIDES
	local phi = step / 2
	while phi <= maxPhi + 1e-6 do
		table.insert(angles, angleAt(side, phi))
		phi += step
	end
	return angles
end

local function towerBody(model: Model, side: number)
	local d = drumOf(side)
	local x0, x1 = sorted(side * TOWER_INNER, side * TOWER_OUTER)
	Kit.box(model, "Tower", v(x0, BASE_Y, DRUM_Z), v(x1, HEAD, WALL_FACE), "ashlar", K.stone)
	Kit.column(model, "Tower", d.x, d.z, BASE_Y, HEAD, DRUM_R, "ashlar", K.stone)
	for _, angle in drumFaces(side, math.pi) do
		Kit.drumFacing(model, d, angle, BASE_Y, HEAD)
	end
	-- A battered foot round the front and the outer flank, none on the
	-- passage side (nothing may stand in the gateway below its top).
	local battered = drumFaces(side, math.rad(124))
	for _, angle in battered do
		Kit.drumBatter(model, d, angle, -1, PLINTH_TOP, BATTER)
		Kit.drumFace(
			model,
			d,
			angle,
			DRUM_R - 0.25,
			DRUM_R + 0.3,
			PLINTH_TOP - 0.15,
			PLINTH_TOP + 0.35,
			"dressed",
			K.light,
			"trim",
			"PlinthCourse"
		)
	end
	-- Close the exposed end of the taper on the passage side.
	local corner = battered[#battered] - side * math.pi / DRUM_SIDES
	local scale = 1 / math.cos(math.pi / DRUM_SIDES)
	local endFrame = Kit.drumFrame(d, corner, (PLINTH_TOP - 1) / 2, (DRUM_R + BATTER / 2) * scale - DRUM_R)
	Kit.wedge(model, "BatterEnd", v(0.06, PLINTH_TOP + 1, BATTER * scale), endFrame, "rubble", K.foot, "trim")
	local flank = flankOf(side)
	Kit.plinth(model, flank, DRUM_Z, WALL_FACE, PLINTH_TOP, BATTER)
	-- String courses: one level with the curtain's, one at the upper floor.
	for _, y in { STRING_Y, STRING_HIGH } do
		Kit.column(model, "StringCourse", d.x, d.z, y, y + 0.5, DRUM_R + 0.36, "dressed", K.light, "trim")
		Kit.stringCourse(model, flank, DRUM_Z, WALL_FACE, y)
	end
	Kit.stringCourse(model, REAR, x0, x1, STRING_HIGH)
	Kit.quoins(model, flank, WALL_FACE, -1, PLINTH_TOP + 0.4, HEAD - 2.5, if side > 0 then 0 else 1)
end

-- Loops, a window and a banner on the front; a door and window at the back;
-- the hero torch by the gate.
local function towerDress(model: Model, side: number)
	local d = drumOf(side)
	-- Mount the openings on the new polygon skin, clear of its vertices.
	d.radius += 0.14
	for _, phi in { 40, 90, 140 } do
		Kit.loop(model, Kit.drumFrame(d, angleAt(side, math.rad(phi)), 10), 2.8, phi == 90)
	end
	for _, phi in { 50, 130 } do
		local angle = angleAt(side, math.rad(phi))
		Kit.loop(model, Kit.drumFrame(d, angle, 26), 2.6)
		Kit.streak(model, Kit.drumFrame(d, angle, 0), 0, 24.3, 20.4, 0.5)
	end
	Kit.loop(model, Kit.frame(flankOf(side), (DRUM_Z + WALL_FACE) / 2, 10), 2.8)
	Kit.window(model, Kit.drumFrame(d, angleAt(side, math.pi / 2), 35), 1.3, 2.6)
	for _, phi in { 70, 110 } do
		Kit.putlog(model, Kit.drumFrame(d, angleAt(side, math.rad(phi)), 14.5))
		Kit.putlog(model, Kit.drumFrame(d, angleAt(side, math.rad(phi + 5)), 29.5))
	end
	local front = d.z - DRUM_R - 0.55
	Props.banner(model, CFrame.lookAt(v(d.x, 31, front), v(d.x, 31, front - 1)), 3.6, 9, "ravenhold")
	-- The door from the walk, and a window over it.
	Kit.door(model, Kit.frame(REAR, d.x, MapLayout.WALKWAY_Y), 3, 6.5)
	-- A worn step before it: a dressed sill, hollowed in the middle.
	local sill = Kit.frame(REAR, d.x, MapLayout.WALKWAY_Y)
	Kit.onFace(model, sill, "Threshold", -2, 2, -0.02, 0.14, 0, 1.1, "dressed", K.light, "decor")
	Kit.onFace(model, sill, "ThresholdWear", -1.1, 1.1, 0.14, 0.16, 0, 0.8, "flagstone", K.worn, "decor")
	Kit.window(model, Kit.frame(REAR, d.x, 35), 1.3, 2.4)
	-- A torch on each tower by the gate: the gatehouse's two shadow casters.
	Kit.sconce(
		model,
		Kit.drumFrame(d, angleAt(side, math.rad(120)), 9),
		{ range = 18, brightness = 1.4, shadows = true }
	)
end

-- The corbelled, machicolated parapet round the drum and the outer flank, a
-- plain one at the back, then the stair turret.
local function towerTop(model: Model, side: number)
	local d = drumOf(side)
	local faces = drumFaces(side, math.rad(150))
	for _, angle in faces do
		Kit.corbel(model, Kit.drumFrame(d, angle, PARAPET_BASE), PARAPET_OUT, 1.3)
		Kit.drumFace(
			model,
			d,
			angle,
			DRUM_R + PARAPET_IN,
			DRUM_R + PARAPET_OUT,
			PARAPET_BASE,
			SILL - 0.3,
			"ashlar",
			K.stone,
			"solid",
			"Parapet"
		)
	end
	local parapetDrum: Kit.Drum = { x = d.x, z = d.z, radius = DRUM_R + PARAPET_OUT, sides = DRUM_SIDES }
	Kit.drumBattlement(
		model,
		parapetDrum,
		DRUM_R + PARAPET_IN,
		DRUM_R + PARAPET_OUT,
		SILL,
		6,
		4.5,
		Kit.MERLON_HEIGHT,
		angleAt(side, math.pi / 2),
		function(_i: number, angle: number): boolean
			return phiOf(side, angle) < math.rad(100)
		end,
		function(angle: number): boolean
			local phi = phiOf(side, angle)
			return phi < -0.02 or phi > math.rad(152)
		end,
		faces[1]
	)
	local flank = flankOf(side)
	for _, z in { DRUM_Z + 1, DRUM_Z + 3.2, DRUM_Z + 5.4 } do
		Kit.corbel(model, Kit.frame(flank, z, PARAPET_BASE), PARAPET_OUT, 1.3)
	end
	Kit.slab(
		model,
		flank,
		"Parapet",
		DRUM_Z,
		WALL_FACE,
		PARAPET_BASE,
		SILL - 0.3,
		PARAPET_IN,
		PARAPET_OUT,
		"ashlar",
		K.stone
	)
	Kit.battlement(model, flank, DRUM_Z, WALL_FACE - 0.6, PARAPET_IN, PARAPET_OUT, { sill = SILL, width = 5.9 })
	-- At the back a plain parapet over the walk; the turret takes its outer half.
	local x0, x1 = sorted(side * TOWER_INNER, side * TOWER_OUTER)
	Kit.slab(model, REAR, "Parapet", x0, x1, HEAD, SILL - 0.3, -1.5, 0, "ashlar", K.stone)
	local m0, m1 = sorted(side * (TOWER_INNER + 0.2), side * (TOWER_INNER + 4.8))
	Kit.battlement(model, REAR, m0, m1, -1.5, 0, { sill = SILL, width = 4.6 })

	-- The stair turret, coped, under a slate cone.
	local tx, tz = side * (TOWER_OUTER - 2.9), WALL_FACE - 2.6
	local turret: Kit.Drum = { x = tx, z = tz, radius = TURRET_R, sides = 12 }
	Kit.column(model, "Turret", tx, tz, HEAD - 0.5, TURRET_TOP, TURRET_R, "ashlar", K.stone)
	for i = 0, turret.sides - 1 do
		Kit.drumFacing(model, turret, Kit.faceAngle(turret, i), HEAD, TURRET_TOP)
	end
	Kit.column(model, "Coping", tx, tz, TURRET_TOP, TURRET_TOP + 0.35, TURRET_R + 0.25, "dressed", K.light, "trim")
	for _, phi in { 0, 90 } do
		Kit.loop(model, Kit.drumFrame(turret, angleAt(side, math.rad(phi)), TURRET_TOP - 3.5), 2)
	end
	local eave = TURRET_TOP + 0.35
	Kit.cone(model, v(tx, eave, tz), TURRET_R + 0.5, TURRET_CONE, 12, "slateRoof", K.slate)
	local apex = eave + TURRET_CONE
	Kit.column(model, "RoofCap", tx, tz, apex - 1, apex + 0.3, 0.35, "iron", K.lead, "trim")
	if side < 0 then
		Props.flag(model, v(tx, apex + 0.3, tz), 6, 4.5, "ravenhold")
	end
end

---------------------------------------------------------------------------
-- The gate hall.

-- The hall's front, laid in courses round the arch so no stone enters the
-- opening and none leaves a gap outside the ring; then the hall behind the
-- arch from the passage ceiling up, with murder holes in the ceiling.
local function hallMasonry(model: Model)
	local front, ringBack = HALL_FRONT, HALL_FRONT + ARCH_DEPTH
	local y = GATE_TOP
	while true do
		local inner = Kit.pointedHalf(ARCH_HALF, ARCH_RADIUS, ARCH_RADIUS, math.max(0, y - SPRING))
		if inner <= 0 then
			break
		end
		local rise = math.sqrt(EXTRADOS * EXTRADOS - (inner + ARCH_OFFSET) ^ 2)
		local top = math.min(SPRING + rise, HEAD)
		for _, side in { -1, 1 } do
			local a, b = sorted(side * inner, side * HALL_HALF)
			Kit.box(model, "Wall", v(a, y, front), v(b, top, ringBack), "ashlar", K.stone)
		end
		y = top
	end
	Kit.box(model, "Wall", v(-HALL_HALF, y, front), v(HALL_HALF, HEAD, ringBack), "ashlar", K.stone)
	-- The ceiling course, cut round the murder holes, then the hall above.
	local top = CEILING + SHAFT
	local z = (ringBack + HALL_BACK) / 2
	local z0, z1 = z - MURDER_HALF, z + MURDER_HALF
	Kit.box(model, "Ceiling", v(-HALL_HALF, CEILING, ringBack), v(HALL_HALF, top, z0), "dressed", K.light)
	Kit.box(model, "Ceiling", v(-HALL_HALF, CEILING, z1), v(HALL_HALF, top, HALL_BACK), "dressed", K.light)
	local holes: { { number } } = {}
	for _, x in MURDER_HOLES do
		table.insert(holes, { x - MURDER_HALF, x + MURDER_HALF })
		Kit.box(
			model,
			"MurderHole",
			v(x - MURDER_HALF, top - 0.05, z0),
			v(x + MURDER_HALF, top, z1),
			nil,
			K.recess,
			"decor"
		)
	end
	for _, span in Kit.spans(-HALL_HALF, HALL_HALF, holes) do
		Kit.box(model, "Ceiling", v(span[1], CEILING, z0), v(span[2], top, z1), "dressed", K.light)
	end
	Kit.box(model, "Wall", v(-HALL_HALF, top, ringBack), v(HALL_HALF, HEAD, HALL_BACK), "ashlar", K.stone)
end

-- The pointed arch: an inner order running the ring's depth (its soffit is
-- what you see overhead), a proud outer order, and a hood mould.
local function hallArch(model: Model)
	local frame = Kit.frame(HALL, 0, SPRING)
	Kit.pointedArch(model, frame, ARCH_HALF, ARCH_RADIUS, ARCH_RADIUS, INNER_ORDER, 9, -ARCH_DEPTH, 0.15)
	Kit.pointedArch(model, frame, ARCH_HALF, ARCH_RADIUS, ARCH_RADIUS + INNER_ORDER, OUTER_ORDER, 9, -0.05, 0.35)
	Kit.pointedArch(model, frame, ARCH_HALF, ARCH_RADIUS, EXTRADOS, 0.4, 9, -0.05, 0.6, {
		-- The hood starts where it clears the towers.
		keep = function(index: number): boolean
			return index >= 2
		end,
	})
end

-- The raised portcullis in the slot behind the hall: oak bars behind a
-- lattice of oak rails, an iron-bound bottom rail, and under every bar an
-- iron shoe ending in a four-sided tooth whose point stops just above the
-- gateway; all in grooves cut in both towers' passage faces.
local PORTCULLIS_FOOT = GATE_TOP + 1.6 -- the bottom rail's underside
local TOOTH = 1.15 -- the teeth's length below the shoes
local SHOE = 0.4

local function tooth(model: Model, x: number)
	local top = CFrame.new(x, PORTCULLIS_FOOT - SHOE, PORTCULLIS_Z) * CFrame.Angles(0, 0, math.pi)
	-- Two crossed pairs of wedges, each pair a downward triangle.
	for _, turn in { 0, math.pi / 2 } do
		for _, side in { -1, 1 } do
			Kit.wedge(
				model,
				"PortcullisTooth",
				v(0.2, TOOTH, 0.21),
				top
					* CFrame.Angles(0, turn, 0)
					* CFrame.new(side * 0.105, TOOTH / 2, 0)
					* CFrame.Angles(0, -side * math.pi / 2, 0),
				"iron",
				K.iron,
				"trim"
			)
		end
	end
	Kit.block(
		model,
		"PortcullisShoe",
		v(0.5, SHOE, 0.5),
		CFrame.new(x, PORTCULLIS_FOOT - SHOE / 2, PORTCULLIS_Z),
		"iron",
		K.iron,
		"trim"
	)
end

local function portcullis(model: Model)
	local bottom, top = PORTCULLIS_FOOT, 30
	local railZ = PORTCULLIS_Z - 0.42 -- the rails stand in front of the bars
	local x = -GATE_HALF + 0.75
	while x < GATE_HALF - 0.5 do
		Kit.block(
			model,
			"PortcullisBar",
			v(0.46, top - bottom, 0.5),
			CFrame.new(x, (bottom + top) / 2, PORTCULLIS_Z),
			"beam",
			K.beam,
			"trim"
		)
		tooth(model, x)
		for j = 1, 5 do
			local y = bottom + j * 1.7
			Kit.cylinder(
				model,
				"ClenchBolt",
				v(0.17, 0.21, 0.21),
				CFrame.new(x, y, railZ - 0.2) * CFrame.Angles(0, math.pi / 2, 0),
				"steel",
				K.lead,
				"decor"
			)
		end
		x += 1.5
	end
	for y = bottom + 1.7, top - 0.3, 1.7 do
		Kit.block(
			model,
			"PortcullisRail",
			v(GATE_HALF * 2, 0.36, 0.34),
			CFrame.new(0, y, railZ),
			"beam",
			K.beam,
			"trim"
		)
	end
	-- Dark oak behind the upper lattice hides the slit of sky between
	-- hall and parapet. Leave the oil chute behind the hoist open.
	Kit.box(
		model,
		"HoistCase",
		v(-GATE_HALF, bottom + 3 * 1.7, PORTCULLIS_Z + 0.25),
		v(GATE_HALF, top, PORTCULLIS_Z + 0.65),
		"beam",
		K.recess,
		"trim"
	)
	-- The bottom rail, bound in iron, across the bars' feet.
	Kit.block(
		model,
		"PortcullisRail",
		v(GATE_HALF * 2, 0.55, 0.42),
		CFrame.new(0, bottom + 0.275, railZ),
		"beam",
		K.beam,
		"trim"
	)
	Kit.block(
		model,
		"PortcullisBand",
		v(GATE_HALF * 2, 0.16, 0.46),
		CFrame.new(0, bottom + 0.08, railZ),
		"iron",
		K.iron,
		"trim"
	)
	for _, side in { -1, 1 } do
		local passage: Kit.Face = { alongX = false, face = side * TOWER_INNER, out = -side }
		Kit.slab(
			model,
			passage,
			"PortcullisGroove",
			PORTCULLIS_Z - 0.35,
			PORTCULLIS_Z + 0.35,
			0,
			HEAD,
			0,
			0.04,
			nil,
			K.recess,
			"decor"
		)
	end
end

-- The warder's paired lights sit either side of the arms. The reveal,
-- roll moulding and projecting sill put each pane in a pocket of shade.
local function warderLights(model: Model)
	for _, side in { -1, 1 } do
		local f = Kit.frame(HALL, side * 5.25, 35.7)
		Kit.onFace(model, f, "Recess", -1.24, 1.24, -3.8, 0, 0, 0.12, "flagstone", K.recess, "decor")
		Kit.cylinder(
			model,
			"Recess",
			v(0.18, 2.48, 2.48),
			f * CFrame.new(0, 0, -0.06) * CFrame.Angles(0, math.pi / 2, 0),
			"flagstone",
			K.recess,
			"decor"
		)
		Kit.roundArch(model, f, 1.24, 0.54, 0, math.pi, 9, -0.05, 0.47)
		Kit.roundArch(model, f, 1.78, 0.22, 0, math.pi, 9, 0, 0.67)
		for _, sign in { -1, 1 } do
			local x = sign * 1.51
			Kit.onFace(model, f, "Reveal", x - 0.27, x + 0.27, -3.8, 0, -0.05, 0.46, "dressed", K.light, "trim")
			Kit.onFace(model, f, "Capital", x - 0.45, x + 0.45, -0.3, 0, -0.05, 0.64, "dressed", K.light, "trim")
		end
		for y = -3, -1 do
			Kit.onFace(model, f, "SaddleBar", -1.24, 1.24, y, y + 0.09, 0.12, 0.21, "iron", K.iron, "decor")
		end
		Kit.onFace(model, f, "Mullion", -0.13, 0.13, -3.8, 1.25, 0, 0.31, "dressed", K.light, "trim")
		Kit.onFace(model, f, "Sill", -2, 2, -4.23, -3.8, -0.05, 0.74, "dressed", K.light, "trim")
	end
end

-- Ravenhold's arms carved over the arch: a dressed panel and a shield of
-- weathered paint (a woad field, an ochre chief and roundel).
local function arms(model: Model)
	local frame = Kit.frame(HALL, 0, 34.5)
	local field = Build.rgb(92, 102, 124)
	local ochre = Build.rgb(176, 148, 92)
	Kit.onFace(model, frame, "ArmsPanel", -1.6, 1.6, -1.5, 1.5, -0.05, 0.14, "dressed", K.light, "trim")
	Kit.onFace(model, frame, "Arms", -0.95, 0.95, -0.3, 1.05, 0.14, 0.3, "ashlar", field, "trim")
	Kit.block(
		model,
		"Arms",
		v(1.34, 1.34, 0.15),
		frame * CFrame.new(0, -0.3, -0.21) * CFrame.Angles(0, 0, math.pi / 4),
		"ashlar",
		field,
		"trim"
	)
	Kit.onFace(model, frame, "ArmsChief", -0.95, 0.95, 0.6, 1.05, 0.3, 0.34, "ashlar", ochre, "trim")
	Kit.cylinder(
		model,
		"ArmsRoundel",
		v(0.06, 0.7, 0.7),
		frame * CFrame.new(0, 0.05, -0.35) * CFrame.Angles(0, math.pi / 2, 0),
		"ashlar",
		ochre,
		"trim"
	)
end

-- The hall's machicolated parapet in front, a low coped wall behind.
local function hallParapet(model: Model)
	for _, x in { -7, -4.2, -1.4, 1.4, 4.2, 7 } do
		Kit.corbel(model, Kit.frame(HALL, x, PARAPET_BASE), PARAPET_OUT, 1.3)
	end
	Kit.slab(
		model,
		HALL,
		"Parapet",
		-HALL_HALF,
		HALL_HALF,
		PARAPET_BASE,
		SILL - 0.3,
		PARAPET_IN,
		PARAPET_OUT,
		"ashlar",
		K.stone
	)
	Kit.battlement(
		model,
		HALL,
		-HALL_HALF,
		HALL_HALF,
		PARAPET_IN,
		PARAPET_OUT,
		{ sill = SILL, width = 5, loops = true }
	)
	Kit.slab(model, HALL_REAR, "Parapet", -TOWER_INNER, TOWER_INNER, HEAD, HEAD + 2.2, -1, 0, "ashlar", K.stone)
	Kit.slab(
		model,
		HALL_REAR,
		"Coping",
		-TOWER_INNER,
		TOWER_INNER,
		HEAD + 2.2,
		HEAD + 2.5,
		-1.15,
		0.15,
		"dressed",
		K.light,
		"trim"
	)
end

-- The courtyard side of the gate: a segmental rear arch over the doorway and
-- a torch either side.
local function rearArch(model: Model)
	local rise = 2
	local radius = (GATE_HALF * GATE_HALF + rise * rise) / (2 * rise)
	local centreY = GATE_TOP + rise - radius
	local half = math.asin(GATE_HALF / radius)
	local frame = Kit.frame(NORTH_IN, 0, centreY)
	Kit.roundArch(model, frame, radius, 1.8, math.pi / 2 - half, math.pi / 2 + half, 11, -0.1, 0.22)
	for _, side in { -1, 1 } do
		Kit.sconce(model, Kit.frame(NORTH_IN, side * (GATE_HALF + 2.5), 9))
	end
end

-- A pent roof protects the two door leaves and the men working the bar.
-- Its back edge stops at the courtyard face, short of the wall walk.
local function pentRoof(model: Model)
	local f = Kit.frame(NORTH_IN, 0, 0)
	local a, b = f * v(0, 21.85, 0), f * v(0, 19.85, -4.5)
	Kit.block(
		model,
		"GatePent",
		v(21.5, 0.35, (a - b).Magnitude),
		CFrame.lookAt((a + b) / 2, b),
		"slateRoof",
		K.slate,
		"trim"
	)
	Kit.onFace(model, f, "Bressummer", -10.65, 10.65, 19.23, 19.78, 3.56, 4.06, "beam", K.beam, "trim")
	Kit.onFace(model, f, "LeadFlashing", -10.86, 10.86, 21.7, 22, 0, 0.32, "steel", K.lead, "trim")
	for i = -5, 5 do
		local x = i * 1.96
		Kit.rod(model, "Rafter", f * v(x, 21.49, 0), f * v(x, 19.49, -4.5), 0.29, "beam", K.beam, false, "trim")
	end
	for _, side in { -1, 1 } do
		local x = side * 9.87
		Kit.onFace(model, f, "WallPost", x - 0.36, x + 0.36, 13.85, 21.6, 0, 0.64, "beam", K.beam, "trim")
		Kit.rod(model, "Knee", f * v(x, 15.35, -0.35), f * v(x, 19.45, -3.9), 0.54, "beam", K.beam, false, "trim")
		for _, y in { 14.3, 16.2, 19.55 } do
			Kit.onFace(model, f, "Strap", x - 0.41, x + 0.41, y, y + 0.23, 0, 0.7, "iron", K.iron, "decor")
		end
	end
end

-- The horn loft bridges the inner towers. Its steep slate roof and
-- louvred lantern mark the gate from both roads, above the archers' walk.
local function hornLoft(model: Model)
	local z = HALL_FRONT + 4.5
	local cf = CFrame.new(0, HEAD, z)
	Kit.block(model, "Loft", v(17, 12, 8), cf * CFrame.new(0, 5.8, 0), "ashlar", K.stone, "trim")
	for _, side in { -1, 1 } do
		local face = cf * CFrame.Angles(0, if side == 1 then math.pi else 0, 0) * CFrame.new(0, 0, -4)
		for _, x in { -5.5, 0, 5.5 } do
			Kit.window(model, face * CFrame.new(x, 8, 0), 2.2, 3.1)
		end
		Kit.block(model, "Bressummer", v(18.4, 0.7, 0.9), face * CFrame.new(0, 11.8, -0.25), "beam", K.beam, "trim")
		for x = -8, 8, 4 do
			Kit.rod(model, "Knee", face * v(x, 10, 0), face * v(x, 12, -1.25), 0.33, "beam", K.beam, false, "trim")
		end
	end
	local ridge = HEAD + 24
	for _, side in { -1, 1 } do
		local eave = v(0, HEAD + 12, z + side * 5.6)
		local top = v(0, ridge, z)
		Kit.block(
			model,
			"Slate",
			v(19, 0.6, (top - eave).Magnitude),
			CFrame.lookAt((top + eave) / 2, top),
			"slateRoof",
			K.slate,
			"trim"
		)
		for _, sx in { -1, 1 } do
			local frame = CFrame.new(8.7 * sx, HEAD + 18, z + side * 2.8)
				* CFrame.Angles(0, if side == 1 then math.pi else 0, 0)
			Kit.wedge(model, "Gable", v(0.55, 12, 5.6), frame, "ashlar", K.stone, "trim")
		end
	end
	Kit.block(model, "Ridge", v(19.2, 0.6, 0.65), CFrame.new(0, ridge, z), "iron", K.lead, "trim")
	Kit.column(model, "Lantern", 0, z, ridge - 5, ridge + 3.5, 2.15, "planks", K.beam, "trim")
	for i = 0, 7 do
		local frame = CFrame.new(0, ridge + 5, z) * CFrame.Angles(0, i * math.pi / 4, 0)
		Kit.block(model, "Post", v(0.32, 4, 0.32), frame * CFrame.new(0, 0, -1.95), "beam", K.beam, "trim")
	end
	Kit.cone(model, v(0, ridge + 7, z), 3.25, 12, 8, "slateRoof", K.slate)
	Props.flag(model, v(0, ridge + 18.8, z), 8, 7, "ravenhold")
end

local function gatehouse(map: Folder)
	local model = Build.model("Gatehouse", map)
	for _, side in { -1, 1 } do
		towerBody(model, side)
		towerDress(model, side)
		towerTop(model, side)
	end
	hallMasonry(model)
	hallArch(model)
	portcullis(model)
	arms(model)
	warderLights(model)
	hallParapet(model)
	hornLoft(model)
	rearArch(model)
	pentRoof(model)
end

---------------------------------------------------------------------------
-- Sally port.

-- A wooden sign reading "SALLY PORT" on one face of the wall.
local function sign(model: Model, z: number, facing: Enum.NormalId)
	local board =
		Kit.block(model, "SallyPortSign", v(5.6, 1.4, 0.3), CFrame.new(SALLY.x, SIGN_Y, z), "planks", K.beam, "decor")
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
	label.FontFace = Font.fromEnum(Enum.Font.Garamond)
	label.TextColor3 = Build.rgb(236, 204, 120)
	label.TextStrokeTransparency = 0.4
	label.TextStrokeColor3 = Build.rgb(30, 20, 12)
	label.Parent = gui
end

-- The doorway's dressed surround on one face: quoined jambs, a lintel, a
-- segmental relieving arch over a tympanum, and a drip mould.
local function surround(model: Model, f: Kit.Face)
	for _, side in { -1, 1 } do
		Kit.quoins(model, f, SALLY.x + side * SALLY_HALF, side, 0, SALLY_HEIGHT, 0)
	end
	local lintelTop = SALLY_HEIGHT + 0.8
	local span, rise = SALLY_HALF + 0.8, 1.6
	Kit.slab(
		model,
		f,
		"SallyLintel",
		SALLY.x - span,
		SALLY.x + span,
		SALLY_HEIGHT,
		lintelTop,
		-0.05,
		0.24,
		"dressed",
		K.light,
		"trim"
	)
	local radius = (span * span + rise * rise) / (2 * rise)
	local centreY = lintelTop + rise - radius
	local half = math.asin(span / radius)
	local frame = Kit.frame(f, SALLY.x, centreY)
	Kit.slab(
		model,
		f,
		"Tympanum",
		SALLY.x - span + 0.6,
		SALLY.x + span - 0.6,
		lintelTop,
		lintelTop + rise - 0.1,
		-0.05,
		0.03,
		"ashlar",
		K.dark,
		"decor"
	)
	Kit.roundArch(model, frame, radius, 0.8, math.pi / 2 - half, math.pi / 2 + half, 9, -0.05, 0.2)
	Kit.roundArch(model, frame, radius + 0.8, 0.25, math.pi / 2 - half, math.pi / 2 + half, 9, -0.05, 0.42)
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
		K.planks,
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
