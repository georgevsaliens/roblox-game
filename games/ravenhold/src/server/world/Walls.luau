--!strict
-- The curtain wall, modelled on Edward I's castles in Wales (Conwy,
-- Caernarfon, Harlech): four walls WALL_THICKNESS deep, each face one large
-- textured part, on a battered plinth, with a string course under a
-- corbelled, machicolated parapet. The parapet stands on stepped corbels
-- just out from the outer face, so a slot open to the ground runs between
-- the wall walk and the parapet; its battlement has merlons 5-6 studs wide
-- with copings, arrow loops in every other merlon, and crenel sills 3
-- studs above the walk (low enough for a knight's bow).
--
-- At each wall build pad (MapLayout.PADS of kind "wall") the battlement
-- gives way to a wide ballista embrasure: no merlons for EMBRASURE_HALF either
-- side of the pad, the walk carried out 1 stud on a ledge so the bolt tip is
-- clear of stone, and a low breastwork beyond it whose sill slopes from
-- EMB_SILL down to EMB_SILL_LOW, so a ballista sees down onto the field.
--
-- Four corner drum towers rise 14 studs above the walk, which runs through
-- them under an open arch on the courtyard side. The two to the north have
-- open battlements and a stair turret; the two to the south steep slate
-- cones inside their battlements. Each side wall has a D-shaped wall tower.
-- Then the two stairs up from the courtyard. The gate and sally port
-- doorways are left open here; Gates builds the gatehouse and dresses them.
-- All gameplay geometry (walk, stairs, ladder gaps, pads, doorways) stays
-- where MapLayout puts it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.CastleKit)
local Props = require(script.Parent.Props)

local Walls = {}

local K = Kit.colors

local W = MapLayout.WALL
local T = MapLayout.WALL_THICKNESS
local TOP = MapLayout.WALKWAY_Y
local BASE_Y = -4 -- walls start below the ground so no gap shows
local PAVING = 0.4 -- the walk's flagstones, the top of the wall

-- The corbelled parapet: its inner face SLOT out from the wall face (the
-- machicolation slot), its outer face PARAPET_OUT out.
local SLOT = 0.9
local PARAPET_OUT = 2.9
local PARAPET_BASE = TOP - 1.2
local SILL = TOP + 3 -- top of the coping: every crenel's sill
local STRING_Y = 18.2 -- the string course under the corbels
local PLINTH_TOP = 5
local PLINTH_DEPTH = 2.4

-- Ballista embrasures at the wall pads.
local EMBRASURE_HALF = 5.5
local LEDGE_OUT = 1 -- the walk carried out over the slot
local EMB_OUT = 2.2 -- the embrasure breastwork's outer face
local EMB_SILL = TOP + 1.5 -- 23.5 at its inner edge
local EMB_SILL_LOW = TOP + 1 -- 23.0 at its outer edge

-- Corner towers.
local TOWER_R = MapLayout.CORNER_TOWER_RADIUS
local TOWER_SIDES = 24
local TOWER_SHELL = 2
local TOWER_HEAD = 36 -- the roof-walk, 14 above the wall walk
local TOWER_SILL = TOWER_HEAD + 3
local ARCH_TOP = TOP + 8.5 -- top of the opening the walk passes through
local CONE_RADIUS = 6.8
local CONE_HEIGHT = 25 -- apex at 61.2, below the gatehouse turrets

-- The D-shaped wall tower on each side wall.
local SIDE_TOWER_Z = 44
local SIDE_TOWER_R = 5
local SIDE_TOWER_REACH = 5.5 -- the straight part, out from the wall face
local SIDE_TOWER_HEAD = 34

local GATE_HALF = MapLayout.GATE_WIDTH / 2
local SALLY = MapLayout.SALLY_PORT_CENTER
local SALLY_HALF = MapLayout.SALLY_PORT_WIDTH / 2
local GATEHOUSE_HALF = 19.5 -- the gatehouse towers stand in front of x = +-9..19.5 (Gates)
local LADDER_Z = MapLayout.LADDERS.west.top.z
local LADDER_GAP = 3 -- half the gap in the parapet at each ladder top

local NORTH_OUT: Kit.Face = { alongX = true, face = W.minZ, out = -1 }
local SOUTH_OUT: Kit.Face = { alongX = true, face = W.maxZ, out = 1 }
local WEST_OUT: Kit.Face = { alongX = false, face = W.minX, out = -1 }
local EAST_OUT: Kit.Face = { alongX = false, face = W.maxX, out = 1 }
local NORTH_IN: Kit.Face = { alongX = true, face = W.minZ + T, out = 1 }
local SOUTH_IN: Kit.Face = { alongX = true, face = W.maxZ - T, out = -1 }
local WEST_IN: Kit.Face = { alongX = false, face = W.minX + T, out = 1 }
local EAST_IN: Kit.Face = { alongX = false, face = W.maxX - T, out = -1 }

-- Where the parapet meets a corner tower's drum, along each face.
local DRUM_MEET = math.sqrt(TOWER_R * TOWER_R - PARAPET_OUT * PARAPET_OUT) - 0.2
local X0, X1 = W.minX + DRUM_MEET, W.maxX - DRUM_MEET
local Z0, Z1 = W.minZ + DRUM_MEET, W.maxZ - DRUM_MEET

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- The parapet's inner side, facing the wall walk, as a face.
local function walkSide(f: Kit.Face): Kit.Face
	return { alongX = f.alongX, face = f.face + f.out * SLOT, out = -f.out }
end

-- The wall pads on face f, as positions along it.
local function padsOn(f: Kit.Face): { number }
	local found: { number } = {}
	for _, pad in MapLayout.PADS do
		if pad.kind ~= "wall" then
			continue
		end
		local p = pad.position
		local onSide = math.abs(p.x) >= W.maxX - T
		if f.alongX and not onSide and math.sign(p.z - (W.minZ + W.maxZ) / 2) == math.sign(f.out) then
			table.insert(found, p.x)
		elseif not f.alongX and onSide and math.sign(p.x) == math.sign(f.out) then
			table.insert(found, p.z)
		end
	end
	return found
end

---------------------------------------------------------------------------
-- Wall bodies, walk and the outer faces.

local function walls(model: Model)
	local z0, z1 = W.minZ, W.minZ + T
	local top = TOP - PAVING
	local holes = { { -GATE_HALF, GATE_HALF }, { SALLY.x - SALLY_HALF, SALLY.x + SALLY_HALF } }
	for _, span in Kit.spans(W.minX, W.maxX, holes) do
		Kit.box(model, "Wall", v(span[1], BASE_Y, z0), v(span[2], top, z1), "ashlar", K.stone)
	end
	-- The masonry over each doorway.
	Kit.box(model, "Wall", v(-GATE_HALF, MapLayout.GATE_HEIGHT, z0), v(GATE_HALF, top, z1), "ashlar", K.stone)
	Kit.box(
		model,
		"Wall",
		v(SALLY.x - SALLY_HALF, MapLayout.SALLY_PORT_HEIGHT, z0),
		v(SALLY.x + SALLY_HALF, top, z1),
		"ashlar",
		K.stone
	)
	Kit.box(model, "Wall", v(W.minX, BASE_Y, W.maxZ - T), v(W.maxX, top, W.maxZ), "ashlar", K.stone)
	Kit.box(model, "Wall", v(W.minX, BASE_Y, W.minZ + T), v(W.minX + T, top, W.maxZ - T), "ashlar", K.stone)
	Kit.box(model, "Wall", v(W.maxX - T, BASE_Y, W.minZ + T), v(W.maxX, top, W.maxZ - T), "ashlar", K.stone)
end

-- The flagstone walk, one strip along each wall.
local function walkway(model: Model)
	local y0, y1 = TOP - PAVING, TOP
	Kit.box(model, "Walkway", v(W.minX, y0, W.minZ), v(W.maxX, y1, W.minZ + T), "flagstone", K.paving)
	Kit.box(model, "Walkway", v(W.minX, y0, W.maxZ - T), v(W.maxX, y1, W.maxZ), "flagstone", K.paving)
	Kit.box(model, "Walkway", v(W.minX, y0, W.minZ + T), v(W.minX + T, y1, W.maxZ - T), "flagstone", K.paving)
	Kit.box(model, "Walkway", v(W.maxX - T, y0, W.minZ + T), v(W.maxX, y1, W.maxZ - T), "flagstone", K.paving)
end

-- Plinth, string course and a few putlog holes on an outer face, between
-- the corner towers and around the holes.
local function outerFace(model: Model, f: Kit.Face, a0: number, a1: number, plinthHoles: { { number } })
	for _, span in Kit.spans(a0, a1, plinthHoles) do
		Kit.plinth(model, f, span[1], span[2], PLINTH_TOP, PLINTH_DEPTH)
	end
	for _, y in { 8.6, 14.2 } do
		local along = a0 + Build.random:NextNumber(3, 8)
		while along < a1 - 2 do
			local clear = true
			for _, hole in plinthHoles do
				if along > hole[1] - 1.5 and along < hole[2] + 1.5 then
					clear = false
				end
			end
			if clear and Build.random:NextNumber() < 0.55 then
				Kit.putlog(model, Kit.frame(f, along, y))
			end
			along += Build.random:NextNumber(10, 14)
		end
	end
end

local function outerFaces(model: Model)
	local gatehouse = { -GATEHOUSE_HALF, GATEHOUSE_HALF }
	local sally = { SALLY.x - SALLY_HALF - 2.4, SALLY.x + SALLY_HALF + 2.4 }
	local towerSpan = { SIDE_TOWER_Z - SIDE_TOWER_R, SIDE_TOWER_Z + SIDE_TOWER_R }
	outerFace(model, NORTH_OUT, X0, X1, { sally, gatehouse })
	outerFace(model, SOUTH_OUT, X0, X1, {})
	outerFace(model, WEST_OUT, Z0, Z1, { towerSpan })
	outerFace(model, EAST_OUT, Z0, Z1, { towerSpan })
	for _, span in Kit.spans(X0, X1, { { -GATEHOUSE_HALF, -GATE_HALF }, { GATE_HALF, GATEHOUSE_HALF } }) do
		Kit.stringCourse(model, NORTH_OUT, span[1], span[2], STRING_Y)
	end
	Kit.stringCourse(model, SOUTH_OUT, X0, X1, STRING_Y)
	for _, f in { WEST_OUT, EAST_OUT } do
		for _, span in Kit.spans(Z0, Z1, { towerSpan }) do
			Kit.stringCourse(model, f, span[1], span[2], STRING_Y)
		end
	end
end

---------------------------------------------------------------------------
-- Parapets.

-- Corbels under a parapet between a0 and a1, reaching `reach`.
local function corbels(model: Model, f: Kit.Face, a0: number, a1: number, reach: number)
	local count = math.max(1, math.floor((a1 - a0) / 3.6))
	local step = (a1 - a0) / count
	for i = 0, count - 1 do
		Kit.corbel(model, Kit.frame(f, a0 + (i + 0.5) * step, PARAPET_BASE), reach, 1.4)
	end
end

-- A ballista embrasure between a0 and a1: the walk carried out on a ledge,
-- then a low breastwork whose sill slopes down toward the field.
local function embrasure(model: Model, f: Kit.Face, a0: number, a1: number)
	corbels(model, f, a0, a1, EMB_OUT)
	Kit.slab(model, f, "EmbrasureLedge", a0, a1, TOP - PAVING, TOP, 0, LEDGE_OUT, "flagstone", K.paving, "ledge")
	Kit.slab(model, f, "Parapet", a0, a1, PARAPET_BASE, EMB_SILL_LOW, LEDGE_OUT, EMB_OUT, "ashlar", K.stone)
	local frame = Kit.frame(f, (a0 + a1) / 2, (EMB_SILL + EMB_SILL_LOW) / 2, (LEDGE_OUT + EMB_OUT) / 2)
	Kit.wedge(
		model,
		"EmbrasureSill",
		v(a1 - a0, EMB_SILL - EMB_SILL_LOW, EMB_OUT - LEDGE_OUT),
		frame,
		"ashlar",
		K.light,
		"ledge"
	)
end

-- The corbelled parapet between a0 and a1 on face f, with embrasures at the
-- pads on it.
local function parapet(model: Model, f: Kit.Face, a0: number, a1: number)
	local holes: { { number } } = {}
	for _, at in padsOn(f) do
		local e0, e1 = math.max(a0, at - EMBRASURE_HALF), math.min(a1, at + EMBRASURE_HALF)
		if e1 > e0 then
			embrasure(model, f, e0, e1)
			table.insert(holes, { e0, e1 })
		end
	end
	for _, span in Kit.spans(a0, a1, holes) do
		corbels(model, f, span[1], span[2], PARAPET_OUT)
		Kit.slab(model, f, "Parapet", span[1], span[2], PARAPET_BASE, SILL - 0.3, SLOT, PARAPET_OUT, "ashlar", K.stone)
		Kit.battlement(model, f, span[1], span[2], SLOT, PARAPET_OUT, { sill = SILL, loops = true })
	end
end

-- Over the gate the parapet stands flush on the wall top, on a corbel table,
-- and the oil pours from a stone chute in its outer face (EffectsController
-- starts the stream 1.5 studs out from the wall at Y = WALKWAY_Y + 1).
local function gateParapet(model: Model)
	local f = NORTH_OUT
	local depth = 1.5
	corbels(model, f, -GATE_HALF, GATE_HALF, depth)
	Kit.slab(model, f, "Parapet", -GATE_HALF, GATE_HALF, PARAPET_BASE, SILL - 0.3, 0, depth, "ashlar", K.stone)
	Kit.battlement(model, f, -GATE_HALF, GATE_HALF, 0, depth, { sill = SILL })
	local hole = Kit.frame(f, MapLayout.GATE_FRONT.x, TOP + 1, depth)
	Kit.onFace(model, hole, "OilHole", -0.5, 0.5, -0.6, 0.2, -0.05, 0.03, nil, K.recess, "decor")
end

local function parapets(model: Model)
	for _, span in Kit.spans(X0, X1, { { -GATEHOUSE_HALF, GATEHOUSE_HALF } }) do
		parapet(model, NORTH_OUT, span[1], span[2])
	end
	gateParapet(model)
	parapet(model, SOUTH_OUT, X0, X1)
	local sideHoles = {
		{ LADDER_Z - LADDER_GAP, LADDER_Z + LADDER_GAP },
		{ SIDE_TOWER_Z - SIDE_TOWER_R, SIDE_TOWER_Z + SIDE_TOWER_R },
	}
	for _, f in { WEST_OUT, EAST_OUT } do
		for _, span in Kit.spans(Z0, Z1, sideHoles) do
			parapet(model, f, span[1], span[2])
		end
	end
end

-- Torches in iron sconces on the parapet's walk side, clear of the pads.
local function walkTorches(model: Model)
	local y = TOP + 1.8
	for _, x in { -44, -27, 28, 43 } do
		Kit.sconce(model, Kit.frame(walkSide(NORTH_OUT), x, y))
	end
	for _, x in { -32, 32 } do
		Kit.sconce(model, Kit.frame(walkSide(SOUTH_OUT), x, y))
	end
	for _, z in { -36, 34 } do
		Kit.sconce(model, Kit.frame(walkSide(WEST_OUT), z, y))
		Kit.sconce(model, Kit.frame(walkSide(EAST_OUT), z, y))
	end
end

---------------------------------------------------------------------------
-- The inner faces: a coping along the walk's open edge, a band of grime at
-- the foot, and a few putlog holes.

local function innerFace(model: Model, f: Kit.Face, a0: number, a1: number, grime: { { number } })
	Kit.slab(model, f, "WalkEdge", a0, a1, TOP - 0.5, TOP - 0.06, -0.1, 0.32, "ashlar", K.light, "trim")
	for _, span in grime do
		Kit.slab(model, f, "Grime", span[1], span[2], 0, 1.8, -0.05, 0.04, "ashlar", K.dark, "decor")
		local along = span[1] + Build.random:NextNumber(4, 9)
		while along < span[2] - 3 do
			if Build.random:NextNumber() < 0.5 then
				Kit.putlog(model, Kit.frame(f, along, 14.2))
			end
			along += Build.random:NextNumber(12, 17)
		end
	end
end

local function innerFaces(model: Model)
	local inMin, inMax = W.minX + T, W.maxX - T
	-- The stairs run along the north wall, so the side walls' grime starts past them.
	local clear = MapLayout.STAIRS[1].maxZ
	innerFace(model, NORTH_IN, inMin, inMax, {
		{ -40, SALLY.x - SALLY_HALF - 1 },
		{ SALLY.x + SALLY_HALF + 1, -GATE_HALF - 1 },
		{ GATE_HALF + 1, 40 },
	})
	innerFace(model, SOUTH_IN, inMin, inMax, { { inMin, inMax } })
	innerFace(model, WEST_IN, W.minZ + T, W.maxZ - T, { { clear, W.maxZ - T } })
	innerFace(model, EAST_IN, W.minZ + T, W.maxZ - T, { { clear, W.maxZ - T } })
end

---------------------------------------------------------------------------
-- Corner towers: a ring of tall faces on a battered foot, solid below the
-- walk; above it the walk passes through under an arch on the courtyard
-- quarter. A string course at the roof-walk, a coped battlement with loops,
-- then a stair turret (north) or a slate cone (south), and the flag.

local function cornerTower(model: Model, cx: number, cz: number, roofed: boolean)
	local d: Kit.Drum = { x = cx, z = cz, radius = TOWER_R, sides = TOWER_SIDES }
	local inX, inZ = -math.sign(cx), -math.sign(cz) -- toward the courtyard
	local outAngle = math.atan2(-inZ, -inX)
	local step = 2 * math.pi / TOWER_SIDES
	-- Faces start half a step off the outward line, so the courtyard quarter
	-- (where the walks cross the tower) is exactly six faces.
	local start = outAngle + step / 2
	local inner = TOWER_R - TOWER_SHELL
	local function facesIn(angle: number): boolean
		return math.cos(angle) * inX > 0.01 and math.sin(angle) * inZ > 0.01
	end
	-- The face nearest an angle, so loops sit flat on a face.
	local function snap(angle: number): number
		return start + math.round((angle - start) / step) * step
	end

	Kit.column(model, "TowerCore", cx, cz, BASE_Y, TOP - PAVING, inner + 0.3, "ashlar", K.stone)
	Kit.column(model, "TowerFloor", cx, cz, TOP - PAVING, TOP - 0.05, inner + 0.3, "flagstone", K.paving)
	for i = 0, TOWER_SIDES - 1 do
		local angle = Kit.faceAngle(d, i, start)
		if facesIn(angle) then
			Kit.drumFace(model, d, angle, inner, TOWER_R, ARCH_TOP, TOWER_SILL - 0.3, "ashlar", K.stone)
		else
			Kit.drumFace(model, d, angle, inner, TOWER_R, BASE_Y, TOWER_SILL - 0.3, "ashlar", K.stone)
			Kit.drumBatter(model, d, angle, -1, PLINTH_TOP, 1.8)
		end
	end
	-- The lintel course over the walk's opening.
	for i = 0, TOWER_SIDES - 1 do
		local angle = Kit.faceAngle(d, i, start)
		if facesIn(angle) then
			Kit.drumFace(
				model,
				d,
				angle,
				inner - 0.2,
				TOWER_R + 0.2,
				ARCH_TOP - 0.5,
				ARCH_TOP,
				"ashlar",
				K.light,
				"trim"
			)
		end
	end
	Kit.column(
		model,
		"PlinthCourse",
		cx,
		cz,
		PLINTH_TOP - 0.15,
		PLINTH_TOP + 0.35,
		TOWER_R + 0.3,
		"ashlar",
		K.light,
		"trim"
	)
	Kit.column(model, "StringCourse", cx, cz, STRING_Y, STRING_Y + 0.5, TOWER_R + 0.36, "ashlar", K.light, "trim")
	-- The roof-walk, its edge a string course round the tower.
	Kit.column(model, "TowerRoof", cx, cz, TOWER_HEAD - 0.6, TOWER_HEAD, TOWER_R + 0.4, "ashlar", K.light, "ledge")

	-- Merlons every 45 degrees, one facing straight out, loops in those facing
	-- the field; a north tower leaves out the one its stair turret stands on.
	local inAngle = outAngle + math.pi
	Kit.drumBattlement(
		model,
		d,
		inner,
		TOWER_R,
		TOWER_SILL,
		8,
		5.5,
		Kit.MERLON_HEIGHT,
		outAngle,
		function(i: number, angle: number): boolean
			return i % 2 == 0 and math.cos(angle - outAngle) > -0.1
		end,
		function(angle: number): boolean
			return not roofed and math.cos(angle - inAngle) > 0.99
		end,
		start
	)

	-- Loops in the shell: low ones over the field, high ones lighting the
	-- room the walk passes through.
	for _, offset in { -0.75, 0, 0.75 } do
		local angle = snap(outAngle + offset)
		Kit.loop(model, Kit.drumFrame(d, angle, 10), 2.8, offset == 0)
	end
	for _, offset in { -1.1, -0.38, 0.38, 1.1 } do
		local angle = snap(outAngle + offset)
		Kit.loop(model, Kit.drumFrame(d, angle, TOP + 5.5), 2.6)
	end
	for k = 0, 3 do
		local angle = snap(outAngle + (k - 1.5) * 0.55)
		Kit.putlog(model, Kit.drumFrame(d, angle, 8 + k * 6.5))
	end
	-- A stone spout off the roof-walk either side, with the grime it leaves.
	for _, offset in { -0.95, 0.95 } do
		local angle = snap(outAngle + offset)
		local frame = Kit.drumFrame(d, angle, TOWER_HEAD - 0.3)
		Kit.onFace(model, frame, "Spout", -0.35, 0.35, -0.3, 0.15, -0.1, 1.4, "ashlar", K.light, "trim")
		Kit.onFace(model, frame, "Grime", -0.45, 0.45, -7.5, -0.3, -0.05, 0.04, "ashlar", K.dark, "decor")
	end
	-- A torch inside, by the walk.
	local dir = Kit.dir(snap(outAngle))
	local mount = v(cx, TOP + 2.6, cz) + dir * inner
	Kit.sconce(model, CFrame.lookAt(mount, mount - dir), { range = 14 })

	if roofed then
		local eave = TOWER_HEAD + 0.2
		Kit.cone(model, v(cx, eave, cz), CONE_RADIUS, CONE_HEIGHT, 16, "slateRoof", K.slate)
		local apex = eave + CONE_HEIGHT
		Kit.column(model, "RoofCap", cx, cz, apex - 1.4, apex + 0.4, 0.5, "iron", K.lead, "trim")
		Props.flag(model, v(cx, apex + 0.4, cz), 6, 4.2, "ravenhold")
	else
		-- A stair turret rising over the courtyard quarter, corbelled out.
		local t = v(cx, 0, cz) + Kit.dir(inAngle) * (inner - 0.6)
		local base, top = TOWER_HEAD - 0.6, TOWER_HEAD + 10.5
		Kit.column(model, "TurretCorbel", t.X, t.Z, base - 1.2, base - 0.6, 2.4, "ashlar", K.light, "trim")
		Kit.column(model, "TurretCorbel", t.X, t.Z, base - 0.6, base, 2.75, "ashlar", K.light, "trim")
		Kit.column(model, "Turret", t.X, t.Z, base, top, 3, "ashlar", K.stone)
		local turret: Kit.Drum = { x = t.X, z = t.Z, radius = 3, sides = 12 }
		Kit.column(model, "Coping", t.X, t.Z, top, top + 0.3, 3.2, "ashlar", K.light, "ledge")
		for k = 0, 3 do
			local angle = inAngle + math.pi / 4 + k * math.pi / 2
			local p = v(t.X, top + 0.3 + 1.2, t.Z) + Kit.dir(angle) * 2.55
			local frame = CFrame.lookAt(p, p + Kit.dir(angle))
			Kit.block(model, "Merlon", v(2.2, 2.4, 0.9), frame, "ashlar", K.stone)
			Kit.block(model, "MerlonCap", v(2.4, 0.25, 1.1), frame * CFrame.new(0, 1.32, 0), "ashlar", K.light, "trim")
		end
		for _, angle in { inAngle, inAngle + math.pi / 2, inAngle - math.pi / 2 } do
			Kit.loop(model, Kit.drumFrame(turret, angle, top - 3), 2)
		end
		Props.flag(model, v(t.X, top + 0.3, t.Z), 6, 4.2, "ravenhold")
	end
end

---------------------------------------------------------------------------
-- The D-shaped wall tower on a side wall: a straight part out from the wall
-- face ending in a half drum, on a battered foot, solid to its battlement.

local function sideTower(model: Model, side: number)
	local face = side * W.maxX
	local cx = face + side * SIDE_TOWER_REACH
	local cz = SIDE_TOWER_Z
	local z0, z1 = cz - SIDE_TOWER_R, cz + SIDE_TOWER_R
	local outAngle = if side < 0 then math.pi else 0
	local d: Kit.Drum = { x = cx, z = cz, radius = SIDE_TOWER_R, sides = 24 }
	local head = SIDE_TOWER_HEAD
	local x0, x1 = math.min(face, cx), math.max(face, cx)
	Kit.box(model, "Tower", v(x0, BASE_Y, z0), v(x1, head, z1), "ashlar", K.stone)
	Kit.column(model, "Tower", cx, cz, BASE_Y, head, SIDE_TOWER_R, "ashlar", K.stone)
	-- The half drum's faces point within 90 degrees of straight out.
	local function outward(angle: number): boolean
		return math.cos(angle - outAngle) > 0.02
	end
	local flankS: Kit.Face = { alongX = true, face = z0, out = -1 }
	local flankN: Kit.Face = { alongX = true, face = z1, out = 1 }
	local rear: Kit.Face = { alongX = false, face = face, out = -side }
	for i = 0, d.sides - 1 do
		local angle = Kit.faceAngle(d, i, outAngle + math.pi / d.sides)
		if outward(angle) then
			Kit.drumBatter(model, d, angle, -1, PLINTH_TOP, 1.6)
		end
	end
	for _, f in { flankS, flankN } do
		Kit.plinth(model, f, x0, x1, PLINTH_TOP, 1.6)
		Kit.stringCourse(model, f, x0, x1, STRING_Y)
	end
	Kit.column(
		model,
		"PlinthCourse",
		cx,
		cz,
		PLINTH_TOP - 0.15,
		PLINTH_TOP + 0.35,
		SIDE_TOWER_R + 0.3,
		"ashlar",
		K.light,
		"trim"
	)
	Kit.column(model, "StringCourse", cx, cz, STRING_Y, STRING_Y + 0.5, SIDE_TOWER_R + 0.36, "ashlar", K.light, "trim")
	-- Battlement: merlons on the half drum straight out and at 45 degrees,
	-- one on each flank, two over the walk.
	local sill = head + 0.3
	Kit.drumBattlement(
		model,
		d,
		SIDE_TOWER_R - 1.5,
		SIDE_TOWER_R,
		sill,
		8,
		4.6,
		Kit.MERLON_HEIGHT,
		outAngle,
		function(i: number): boolean
			return i == 0
		end,
		function(angle: number): boolean
			return not outward(angle)
		end
	)
	for _, f in { flankS, flankN } do
		local a0, a1 = if side > 0 then x0 + 0.5 else x0 + 1, if side > 0 then x1 - 1 else x1 - 0.5
		Kit.slab(model, f, "Coping", x0, x1, sill - 0.3, sill, -1.65, 0.15, "ashlar", K.light, "ledge")
		Kit.battlement(model, f, a0, a1, -1.5, 0, { sill = sill, width = 4 })
	end
	Kit.battlement(model, rear, z0, z1, -1.5, 0, { sill = sill, width = 5 })
	for _, offset in { -0.8, 0, 0.8 } do
		Kit.loop(model, Kit.drumFrame(d, outAngle + offset, 10), 2.8, offset == 0)
	end
	for _, offset in { -0.45, 0.45 } do
		Kit.loop(model, Kit.drumFrame(d, outAngle + offset, TOP + 5), 2.6)
	end
end

---------------------------------------------------------------------------
-- Stairs: real steps no higher than 1.2 studs (ashlar risers, flagstone
-- treads with a nosing), with a timber handrail on the courtyard side.

local function stairs(model: Model)
	for _, stair in MapLayout.STAIRS do
		local length = math.abs(stair.topX - stair.bottomX)
		local count = math.ceil(TOP / 1.15)
		local rise, run = TOP / count, length / count
		local direction = math.sign(stair.topX - stair.bottomX)
		for i = 1, count do
			local x0 = stair.bottomX + direction * (i - 1) * run
			local x1 = stair.bottomX + direction * i * run
			local top = i * rise
			Kit.box(model, "Step", v(x0, -1, stair.minZ), v(x1, top - 0.3, stair.maxZ), "ashlar", K.stone)
			Kit.box(
				model,
				"Step",
				v(x0 - direction * 0.15, top - 0.3, stair.minZ),
				v(x1, top, stair.maxZ + 0.1),
				"flagstone",
				K.paving
			)
		end
		local railZ = stair.maxZ - 0.3
		local railLow = v(stair.bottomX, rise + 3, railZ)
		local railHigh = v(stair.topX, TOP + 3, railZ)
		-- The rail and its posts collide, so nobody steps off the stair side.
		Kit.rod(model, "Handrail", railLow, railHigh, 0.35, "beam", K.beam, false, "ledge")
		for i = 1, count, 3 do
			local x = stair.bottomX + direction * (i - 0.5) * run
			Kit.rod(
				model,
				"RailPost",
				v(x, i * rise, railZ),
				v(x, i * rise + 3, railZ),
				0.35,
				"beam",
				K.beam,
				false,
				"ledge"
			)
		end
	end
end

function Walls.build(map: Folder)
	local model = Build.model("CurtainWall", map)
	walls(model)
	walkway(model)
	task.wait()
	parapets(model)
	task.wait()
	local detail = Build.model("CurtainWallDetail", map)
	outerFaces(detail)
	innerFaces(detail)
	walkTorches(detail)
	task.wait()
	local towers = Build.model("CornerTowers", map)
	cornerTower(towers, W.minX, W.minZ, false)
	cornerTower(towers, W.maxX, W.minZ, false)
	cornerTower(towers, W.minX, W.maxZ, true)
	cornerTower(towers, W.maxX, W.maxZ, true)
	local wallTowers = Build.model("WallTowers", map)
	sideTower(wallTowers, -1)
	sideTower(wallTowers, 1)
	stairs(Build.model("Stairs", map))
end

return Walls
