--!strict
-- The keep and the princess's dais in front of it.
-- Keep: a Norman great tower in the manner of Rochester or Dover. The main
-- block (42 by 23) stands on a battered plinth, with square clasping turrets
-- at its corners that rise a storey above the crenellated parapet, pilaster
-- buttresses, string courses at each floor, long-and-short quoins, and
-- round-arched windows with dressed surrounds and drip moulds, from loops in
-- the basement to the great hall's tall windows at the top. A twin-span slate
-- roof sits behind the parapet. On the courtyard face (toward -Z) a stone
-- stair climbs along the wall, under a sloped parapet, into the porch of a
-- forebuilding, where an iron-strapped oak door in Romanesque orders opens
-- into the first floor. The forebuilding's east bay is the chapel. Masonry is
-- the "ashlar" surface in three close tones, copings and steps "flagstone",
-- roofs "slateRoof", with colours from Surfaces.luau's comment.
-- The porch leads into a double-height hall with a gallery at the east end.
-- Dais: two round tiers, the throne on its south side behind the princess, a
-- canopy on four posts, candles, and a short runner up to
-- the dais. PRINCESS's own spot stays free.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Castle = require(script.Parent.CastleKit)
local CourtyardKit = require(script.Parent.CourtyardKit)
local Props = require(script.Parent.Props)
local Kit = require(script.Parent.PropsKit)

local KeepInterior = require(script.Parent.KeepInterior)

local Keep = {}

local T = Kit.tint
local v = Kit.v
local vary = Build.vary
local rgb = Build.rgb

local K = MapLayout.KEEP

-- Colours: stone in three tones matched by eye. Sandstone renders
-- lighter than coursed rubble at the same tint.
local STONE = rgb(160, 154, 142)
local DRESSED = rgb(84, 80, 74) -- quoins, window and door dressings
local LOW = rgb(142, 137, 127) -- the plinth and the grime at the foot
local ROOF_SLATE = rgb(84, 86, 90)
local LEAD = rgb(96, 98, 100)
local OAK = rgb(138, 122, 106) -- weathered oak boards (texture carries the brown)
local OAK_SEAM = rgb(74, 62, 52)
local HOLE = rgb(50, 48, 46) -- putlog holes and the dark inside a loop

-- The great tower: main faces, the corner turrets (TURRET square, standing
-- PROJECT proud of both faces they clasp) and the floor levels.
local X0, X1 = K.minX + 1, K.maxX - 1 -- main faces at x = -21 and 21
local Z0, Z1 = 37, K.maxZ - 1 -- courtyard face and back face
local TURRET = 7
local PROJECT = 1
local WALK = 39.5 -- the roof walk behind the parapet
local SILL = 43 -- crenel sill: the top of the parapet wall
local MERLON_TOP = MapLayout.KEEP_HEIGHT
local PARAPET = 2.5 -- parapet thickness
local TURRET_TOP = 54.5 -- turret crenel sill
local PLINTH_TOP = 4
local COURSES = { 10.2, 24.2, 38.8 } -- string courses: bottom of each band

-- The forebuilding along the courtyard face: the porch bay (west) over the
-- landing, then the chapel bay; the stair climbs to the landing from the west.
local FB_X0, FB_X1 = -10, 14
local FB_Z0 = K.minZ -- 31, its front face
local FB_WALK = 26
local FLOOR = 11 -- the first floor: the landing, the porch and the door sill
local PORCH_X1 = 0 -- the porch bay is FB_X0..PORCH_X1
local DOOR_X = -5
local STAIR_X0 = -21 -- the foot of the stair
local STAIR_Z0 = 32 -- treads run from here back to the tower
local STEPS = 11

-- An axis-aligned block from corner a to corner b.
local function box(model: Instance, a: Vector3, b: Vector3, color: Color3, surface: string, name: string?): Part
	local lo, hi = a:Min(b), a:Max(b)
	return Kit.block(model, CFrame.new((lo + hi) / 2), hi - lo, color, surface, name)
end

-- A small block that casts no shadow and lets people through.
local function trim(model: Instance, cf: CFrame, size: Vector3, color: Color3, surface: string, name: string): Part
	local part = Kit.block(model, cf, size, color, surface, name, true)
	part.CanCollide = false
	return part
end

-- A string course: a band of stone people pass through.
local function course(model: Instance, a: Vector3, b: Vector3)
	box(model, a, b, DRESSED, "dressed", "StringCourse").CanCollide = false
end

-- A frame on a wall face at ground level: X runs along the face, Y up, -Z out.
local function faceAt(x: number, z: number, out: Vector3): CFrame
	return CFrame.lookAt(v(x, 0, z), v(x, 0, z) + out)
end

local MID_Z = (Z0 + Z1) / 2
local FRONT = faceAt(0, Z0, -Vector3.zAxis)
local BACK = faceAt(0, Z1, Vector3.zAxis)
local WEST = faceAt(X0, MID_Z, -Vector3.xAxis)
local EAST = faceAt(X1, MID_Z, Vector3.xAxis)
local FB_FRONT = faceAt(0, FB_Z0, -Vector3.zAxis)
local FB_EAST = faceAt(FB_X1, (FB_Z0 + Z0) / 2, Vector3.xAxis)

-- A ring of voussoirs, all one tone (dressed stone is cut from one bed).
-- `centre` is the circle's centre: X right, Y up, Z through the wall; the
-- stones are `depth` deep, centred on it. Degrees run 0 (right) to 180.
local function ring(
	model: Instance,
	centre: CFrame,
	inner: number,
	width: number,
	depth: number,
	stones: number,
	color: Color3,
	solid: boolean?
)
	local step = math.pi / stones
	local middle = inner + width / 2
	local chord = 2 * (inner + width) * math.sin(step / 2) * 1.04
	for i = 0, stones - 1 do
		local angle = step * (i + 0.5)
		local cf = centre
			* CFrame.new(math.cos(angle) * middle, math.sin(angle) * middle, 0)
			* CFrame.Angles(0, 0, angle - math.pi / 2)
		if solid then
			Kit.block(model, cf, v(chord, width, depth), color, "dressed", "Voussoir")
		else
			trim(model, cf, v(chord, width, depth), color, "dressed", "Voussoir")
		end
	end
end

-- A drip mould (hood mould) over an arch of outer radius `r`, with label stops.
local function dripMould(model: Instance, spring: CFrame, r: number, proud: number, stones: number)
	local depth = proud + 0.3
	ring(model, spring * CFrame.new(0, 0, -depth / 2), r, 0.3, depth, stones, DRESSED)
	for _, s in { -1, 1 } do
		trim(
			model,
			spring * CFrame.new(s * (r + 0.15), -0.3, -depth / 2),
			v(0.5, 0.6, depth),
			DRESSED,
			"dressed",
			"LabelStop"
		)
	end
end

-- Dark glass in a round-headed opening `w` wide, `h` to the springing, on a
-- face frame at the sill's centre.
local function glazing(model: Instance, base: CFrame, w: number, h: number, clear: boolean?)
	local pane = trim(model, base * CFrame.new(0, h / 2, -0.05), v(w, h, 0.2), HOLE, "ashlar", "Window")
	Kit.pane(pane, false)
	local head = Kit.cylinder(
		model,
		base * CFrame.new(0, h, -0.06) * CFrame.Angles(0, math.pi / 2, 0),
		v(0.2, w, w),
		HOLE,
		"ashlar",
		"WindowHead",
		true
	)
	head.CanCollide = false
	Kit.pane(head, false)
	if clear then
		for _, glass in { pane, head } do
			glass.Transparency = 0.82
			glass.Color = rgb(154, 171, 182)
			glass.CanCollide = true
		end
	elseif w >= 1.4 then
		pane:AddTag("RavenholdCasement")
		head:AddTag("RavenholdCasement")
	end
	-- Iron glazing bars set in the reveal of the great hall lights.
	if w >= 1.4 then
		trim(model, base * CFrame.new(0, (h + w / 2) / 2, -0.2), v(0.09, h + w / 2, 0.12), LEAD, "iron", "Mullion")
		for _, y in { h * 0.45, h } do
			trim(model, base * CFrame.new(0, y, -0.2), v(w, 0.09, 0.12), LEAD, "iron", "SaddleBar")
		end
	end
end

-- A round-arched window: glass, dressed jambs, a voussoir head, a sill and a
-- drip mould. `face` is a wall-face frame; `a` is along it, `sill` the height.
local function window(model: Instance, face: CFrame, a: number, sill: number, w: number, h: number, clear: boolean?)
	local base = face * CFrame.new(a, sill, 0)
	local jamb = if w >= 2.4 then 0.75 else 0.6
	local proud = 0.5
	glazing(model, base, w, h, clear)
	for _, s in { -1, 1 } do
		trim(
			model,
			base * CFrame.new(s * (w + jamb) / 2, h / 2, -proud / 2),
			v(jamb, h, proud),
			DRESSED,
			"dressed",
			"Jamb"
		)
	end
	ring(model, base * CFrame.new(0, h, -proud / 2), w / 2, jamb, proud, if w >= 2.4 then 7 else 5, DRESSED)
	trim(model, base * CFrame.new(0, -0.2, -0.45), v(w + 2 * jamb + 0.5, 0.4, 0.9), DRESSED, "flagstone", "Sill")
	dripMould(model, base * CFrame.new(0, h, 0), w / 2 + jamb, proud, 7)
end

-- A Norman twin window: two small lights and a shaft under one arch.
local function twinWindow(model: Instance, face: CFrame, a: number, sill: number)
	local base = face * CFrame.new(a, sill, 0)
	local light, gap, h = 1.2, 0.6, 2.4
	local half = light + gap / 2 -- half the whole opening
	local jamb, proud = 0.6, 0.5
	for _, s in { -1, 1 } do
		glazing(model, base * CFrame.new(s * (gap + light) / 2, 0, 0), light, h)
		trim(
			model,
			base * CFrame.new(s * (half + jamb / 2), h / 2, -proud / 2),
			v(jamb, h, proud),
			DRESSED,
			"dressed",
			"Jamb"
		)
	end
	local shaft = Kit.drum(model, base * CFrame.new(0, h / 2, -0.3), h, 0.22, DRESSED, "dressed", "Shaft", true)
	shaft.CanCollide = false
	trim(model, base * CFrame.new(0, h + 0.15, -0.3), v(0.7, 0.3, 0.7), DRESSED, "dressed", "Capital")
	ring(model, base * CFrame.new(0, h + half, -proud / 2) * CFrame.new(0, -half, 0), half, jamb, proud, 7, DRESSED)
	trim(model, base * CFrame.new(0, -0.2, -0.45), v(2 * half + 2 * jamb + 0.5, 0.4, 0.9), DRESSED, "flagstone", "Sill")
	dripMould(model, base * CFrame.new(0, h, 0), half + jamb, proud, 7)
end

-- A loop: a narrow slit in a dressed stone surround.
local function loop(model: Instance, face: CFrame, a: number, sill: number, h: number)
	local base = face * CFrame.new(a, sill, 0)
	trim(model, base * CFrame.new(0, h / 2, -0.12), v(1.3, h + 0.9, 0.24), DRESSED, "dressed", "LoopSurround")
	local slit = trim(model, base * CFrame.new(0, h / 2, -0.26), v(0.36, h, 0.06), HOLE, "ashlar", "Loop")
	Kit.pane(slit, false)
end

-- A putlog hole: the socket a scaffold pole stood in while the walls rose.
local function putlog(model: Instance, face: CFrame, a: number, y: number)
	trim(model, face * CFrame.new(a, y, -0.02), v(0.6, 0.6, 0.06), HOLE, "rubble", "PutlogHole")
end

-- Merlons with copings on the line along a face frame from a0 to a1, standing
-- on `y0`, `depth` thick into the wall. They start and end with a merlon;
-- crenels are about CRENEL wide.
local CRENEL = 2.7
local function merlons(model: Instance, face: CFrame, a0: number, a1: number, y0: number, top: number, depth: number)
	local length = a1 - a0
	local count = math.max(1, math.round((length + CRENEL) / (5.5 + CRENEL)))
	if count == 1 and length > 5 then
		count = 2
	end
	local width = if count == 1 then length else (length - (count - 1) * CRENEL) / count
	for i = 0, count - 1 do
		local along = a0 + width / 2 + i * (width + CRENEL)
		Kit.block(
			model,
			face * CFrame.new(along, (y0 + top) / 2, depth / 2),
			v(width, top - y0, depth),
			STONE,
			"ashlar",
			"Merlon"
		)
		Kit.block(
			model,
			face * CFrame.new(along, top + 0.15, depth / 2 - 0.1),
			v(width + 0.3, 0.3, depth + 0.3),
			STONE,
			"flagstone",
			"MerlonCoping"
		)
	end
end

-- A battered plinth along a face frame from a0 to a1: `out` proud at the
-- ground, flush at PLINTH_TOP.
local function batter(model: Instance, face: CFrame, a0: number, a1: number, out: number)
	Kit.wedge(
		model,
		face * CFrame.new((a0 + a1) / 2, (PLINTH_TOP - 1) / 2, -out / 2),
		v(a1 - a0, PLINTH_TOP + 1, out),
		LOW,
		"ashlar",
		"Plinth"
	)
end

-- Long-and-short quoins up a salient corner at (x, z); sx and sz point out
-- of the two faces. Each stone stands a little proud of both.
local function quoins(model: Instance, x: number, z: number, sx: number, sz: number, y0: number, y1: number)
	local step = 1.9
	local i = 0
	local y = y0
	while y + step <= y1 + 0.01 do
		local long = i % 2 == 0
		local ax, az = if long then 2.3 else 1.3, if long then 1.3 else 2.3
		local proud = 0.08
		trim(
			model,
			CFrame.new(x - sx * (ax / 2 - proud), y + step / 2, z - sz * (az / 2 - proud)),
			v(ax, step - 0.08, az),
			DRESSED,
			"dressed",
			"Quoin"
		)
		y += step
		i += 1
	end
end

-- An opening with a round head through a wall, and the wall around it. In
-- the face frame the wall runs from a0 to a1 along X and `thick` inward (+Z);
-- the opening is centred on c, 2r wide, rising from y0 to its springing.
local function archedWall(
	model: Instance,
	face: CFrame,
	a0: number,
	a1: number,
	thick: number,
	c: number,
	r: number,
	y0: number,
	spring: number,
	top: number
)
	local o = r * 1.3 -- the ring's outer radius
	local function fill(x0: number, x1: number, y00: number, y11: number)
		if x1 - x0 > 0.01 and y11 - y00 > 0.01 then
			Kit.block(
				model,
				face * CFrame.new((x0 + x1) / 2, (y00 + y11) / 2, thick / 2),
				v(x1 - x0, y11 - y00, thick),
				STONE,
				"ashlar",
				"Wall"
			)
		end
	end
	for _, s in { -1, 1 } do
		local function span(near: number, far: number): (number, number)
			local p, q = c + s * near, c + s * far
			return math.min(p, q), math.max(p, q)
		end
		local edge = if s < 0 then c - a0 else a1 - c
		local p, q = span(r, edge)
		fill(p, q, y0, spring)
		p, q = span(o, edge)
		fill(p, q, spring, spring + o)
		-- The spandrel between the ring and the square around it.
		p, q = span(0.74 * r, o)
		fill(p, q, spring + 0.74 * r, spring + o)
		p, q = span(0, o)
		fill(p, q, spring + 1.02 * r, spring + o)
		p, q = span(r, o)
		fill(p, q, spring, spring + 0.74 * r)
	end
	fill(a0, a1, spring + o, top)
	ring(model, face * CFrame.new(c, spring, thick / 2), r, o - r, thick, if r > 2.5 then 11 else 9, DRESSED, true)
end

---------------------------------------------------------------------------
-- The great tower.

-- The turrets' footprints: x0, x1, z0, z1, and the corner's outward signs.
type Turret = { x0: number, x1: number, z0: number, z1: number, sx: number, sz: number }
local TURRETS: { Turret } = {}
for _, sx in { -1, 1 } do
	for _, sz in { -1, 1 } do
		local cx = if sx < 0 then X0 - PROJECT else X1 + PROJECT
		local cz = if sz < 0 then Z0 - PROJECT else Z1 + PROJECT
		table.insert(TURRETS, {
			x0 = math.min(cx, cx - sx * TURRET),
			x1 = math.max(cx, cx - sx * TURRET),
			z0 = math.min(cz, cz - sz * TURRET),
			z1 = math.max(cz, cz - sz * TURRET),
			sx = sx,
			sz = sz,
		})
	end
end

local function tower(model: Model)
	-- The four turrets close the corners. Between them the shell is 2.5
	-- studs deep. Split the masonry at each window to admit real daylight.
	box(model, v(X0, -4, Z0), v(X1, FLOOR - 0.4, Z1), STONE, "ashlar", "KeepWall")
	box(model, v(X0, FLOOR - 0.4, Z0), v(X1, FLOOR, Z1), Build.rgb(110, 106, 100), "flagstone", "HallFloor")
	box(model, v(X0, WALK - 0.7, Z0), v(X1, WALK, Z1), Kit.tone.board, "planks", "RoofDeck")
	local function bay(
		face: CFrame,
		a: number,
		half: number,
		bottom: number,
		top: number,
		sill: number,
		width: number,
		height: number
	)
		local function wall(x: number, y: number, w: number, h: number)
			Kit.block(model, face * CFrame.new(a + x, y, PARAPET / 2), v(w, h, PARAPET), STONE, "ashlar", "KeepWall")
		end
		local r = width / 2
		local spring = sill + height
		local crown = spring + r
		wall(0, (bottom + sill) / 2, half * 2, sill - bottom)
		wall(0, (top + crown) / 2, half * 2, top - crown)
		for _, sign in { -1, 1 } do
			wall(sign * (half + r) / 2, (crown + sill) / 2, half - r, crown - sill)
			trim(
				model,
				face * CFrame.new(a + sign * (r + 0.26), sill + height / 2, PARAPET + 0.1),
				v(0.52, height, 0.2),
				DRESSED,
				"dressed",
				"Reveal"
			)
		end
		-- The ring fills the two square corners of the opening.
		ring(model, face * CFrame.new(a, spring, PARAPET / 2 + 0.1), r, r * 0.45, PARAPET + 0.2, 7, DRESSED, true)
		trim(
			model,
			face * CFrame.new(a, sill - 0.18, PARAPET + 0.25),
			v(width + 1.6, 0.36, 0.5),
			DRESSED,
			"flagstone",
			"WindowSeat"
		)
		window(model, face, a, sill, width, height, true)
	end
	for _, face in { WEST, EAST } do
		bay(face, 0, 5.5, FLOOR, 24.2, 15.5, 1.8, 3.6)
		bay(face, 0, 5.5, 24.2, WALK, 27.5, 2.6, 5)
	end
	for _, sign in { -1, 1 } do
		bay(BACK, sign * 11.85, 3.15, FLOOR, 24.2, 15.5, 1.8, 3.6)
		bay(BACK, sign * 11.85, 3.15, 24.2, WALK, 27.5, 2.6, 5)
	end
	box(model, v(-8.7, FLOOR, Z1 - PARAPET), v(8.7, WALK, Z1), STONE, "ashlar", "ChimneyWall")
	bay(FRONT, -11.85, 3.15, FLOOR, 24.2, 15.5, 1.8, 3.6)
	bay(FRONT, -11.85, 3.15, 24.2, WALK, 27.5, 2.6, 5)
	archedWall(model, FRONT, -8.7, 15, PARAPET, DOOR_X, 2.2, FLOOR, FLOOR + 5.4, WALK)
	box(
		model,
		v(X0 - PROJECT, -1, Z0 - PROJECT),
		v(X1 + PROJECT, PLINTH_TOP, Z1 + PROJECT),
		LOW,
		"ashlar",
		"PlinthCore"
	)
	local inner0, inner1 = X0 + PARAPET, X1 - PARAPET
	box(model, v(X0, WALK, Z0), v(X1, SILL, Z0 + PARAPET), STONE, "ashlar", "Parapet")
	box(model, v(X0, WALK, Z1 - PARAPET), v(X1, SILL, Z1), STONE, "ashlar", "Parapet")
	box(model, v(X0, WALK, Z0 + PARAPET), v(inner0, SILL, Z1 - PARAPET), STONE, "ashlar", "Parapet")
	box(model, v(inner1, WALK, Z0 + PARAPET), v(X1, SILL, Z1 - PARAPET), STONE, "ashlar", "Parapet")
	-- Copings over the crenel sills, lapping the outer face.
	local c = 0.25
	box(model, v(X0 - c, SILL, Z0 - c), v(X1 + c, SILL + 0.3, Z0 + PARAPET), STONE, "flagstone", "Coping")
	box(model, v(X0 - c, SILL, Z1 - PARAPET), v(X1 + c, SILL + 0.3, Z1 + c), STONE, "flagstone", "Coping")
	box(model, v(X0 - c, SILL, Z0 + PARAPET), v(inner0, SILL + 0.3, Z1 - PARAPET), STONE, "flagstone", "Coping")
	box(model, v(inner1, SILL, Z0 + PARAPET), v(X1 + c, SILL + 0.3, Z1 - PARAPET), STONE, "flagstone", "Coping")
	-- Merlons between the turrets.
	local tx = X1 + PROJECT - TURRET -- the turrets' inner edge along the long faces
	local tz0, tz1 = Z0 - PROJECT + TURRET, Z1 + PROJECT - TURRET
	local y0 = SILL + 0.3
	merlons(model, FRONT, -tx, tx, y0, MERLON_TOP, PARAPET)
	merlons(model, BACK, -tx, tx, y0, MERLON_TOP, PARAPET)
	merlons(model, WEST, MID_Z - tz1, MID_Z - tz0, y0, MERLON_TOP, PARAPET)
	merlons(model, EAST, tz0 - MID_Z, tz1 - MID_Z, y0, MERLON_TOP, PARAPET)
	-- String courses: one band round the whole tower at each floor.
	for _, y in COURSES do
		for _, face in { FRONT, BACK, WEST, EAST } do
			local length = if face == FRONT or face == BACK then 30 else 11
			trim(model, face * CFrame.new(0, y + 0.35, -0.2), v(length, 0.7, 0.4), DRESSED, "dressed", "StringCourse")
		end
	end
	-- Pilaster buttresses on the long faces, with a weathered top.
	for _, face in { FRONT, BACK } do
		local foot = if face == FRONT then FB_WALK else PLINTH_TOP
		for _, a in { -7.5, 7.5 } do
			Kit.block(
				model,
				face * CFrame.new(a, (foot + SILL) / 2, -0.45),
				v(2.4, SILL - foot, 0.9),
				STONE,
				"ashlar",
				"Pilaster"
			)
			Kit.wedge(model, face * CFrame.new(a, SILL + 0.3, -0.45), v(2.4, 0.6, 0.9), STONE, "flagstone", "SetOff")
		end
	end
	-- The battered plinth, along the turrets' faces. The courtyard side has
	-- it only east of the forebuilding; the stair and forebuilding cover the rest.
	local ox, oz = X1 + PROJECT, Z1 + PROJECT - MID_Z
	local out = 1.5
	local frontAt = faceAt(0, Z0 - PROJECT, -Vector3.zAxis)
	batter(model, frontAt, FB_X1, ox + out, out)
	batter(model, faceAt(0, Z1 + PROJECT, Vector3.zAxis), -ox - out, ox + out, out)
	batter(model, faceAt(X0 - PROJECT, MID_Z, -Vector3.xAxis), -oz - out, oz + out, out)
	batter(model, faceAt(X1 + PROJECT, MID_Z, Vector3.xAxis), -oz - out, oz + out, out)
end

-- The rear pair shelter the roof stair. The louvres are open between
-- oak posts, with an overhanging slate cap and lead rolls along the hips.
local function stairRoof(model: Model, x: number, z: number)
	local base = CFrame.new(x, TURRET_TOP + 0.3, z)
	local eave, half = 5.3, 4.45
	local apex = base * v(0, eave + 13, 0)
	Castle.block(model, "RoofStair", v(5.7, 5, 5.7), base * CFrame.new(0, 2.5, 0), "beam", OAK_SEAM, "trim")
	for i = 0, 3 do
		local f = base * CFrame.Angles(0, i * math.pi / 2, 0)
		local edge = f * v(0, eave, -half)
		Castle.facet(model, edge, f.RightVector, half * 2 + 0.18, apex, 0.42, "slateRoof", ROOF_SLATE)
		Castle.rod(model, "HipRoll", f * v(half, eave, -half), apex, 0.18, "steel", LEAD, true)
		Castle.onFace(model, f, "Eaves", -half, half, eave - 0.38, eave, half - 0.55, half, "beam", OAK_SEAM, "trim")
		for _, side in { -1, 1 } do
			local u = side * 2.65
			Castle.rod(model, "Knee", f * v(u, 3.4, -2.75), f * v(u, 5, -4.1), 0.32, "beam", OAK_SEAM, false, "trim")
		end
		Castle.onFace(model, f, "LoftShadow", -2, 2, 2.3, 4.9, 2.8, 2.88, "beam", HOLE, "decor")
		for j = 1, 4 do
			Castle.block(
				model,
				"Louvre",
				v(4, 0.18, 0.68),
				f * CFrame.new(0, 2.72 + j * 0.49, -3.05) * CFrame.Angles(-0.65, 0, 0),
				"beam",
				Kit.tone.oakGrey,
				"trim"
			)
		end
	end
	Castle.column(model, "Finial", x, z, apex.Y - 1, apex.Y + 1.9, 0.13, "steel", LEAD, "trim")
	Kit.ball(model, CFrame.new(apex + v(0, 1, 0)), 0.78, T.gilt, "steel", "Knop", true).CanCollide = false
end

-- The corner turrets, a storey above the parapet, with their own crenellation.
local function turrets(model: Model)
	for _, t in TURRETS do
		box(model, v(t.x0, -1, t.z0), v(t.x1, TURRET_TOP, t.z1), STONE, "ashlar", "Turret")
		for _, y in COURSES do
			course(model, v(t.x0 - 0.4, y, t.z0 - 0.4), v(t.x1 + 0.4, y + 0.7, t.z1 + 0.4))
		end
		course(model, v(t.x0 - 0.4, 51.4, t.z0 - 0.4), v(t.x1 + 0.4, 52.1, t.z1 + 0.4))
		box(
			model,
			v(t.x0 - 0.25, TURRET_TOP, t.z0 - 0.25),
			v(t.x1 + 0.25, TURRET_TOP + 0.3, t.z1 + 0.25),
			STONE,
			"flagstone",
			"Coping"
		)
		local m = 2.2
		for _, x in { t.x0 + m / 2, t.x1 - m / 2 } do
			for _, z in { t.z0 + m / 2, t.z1 - m / 2 } do
				local y0 = TURRET_TOP + 0.3
				Kit.block(model, CFrame.new(x, y0 + 1.35, z), v(m, 2.7, m), STONE, "ashlar", "Merlon")
				Kit.block(
					model,
					CFrame.new(x, y0 + 2.85, z),
					v(m + 0.3, 0.3, m + 0.3),
					STONE,
					"flagstone",
					"MerlonCoping"
				)
			end
		end
		-- Quoins up the keep's corner, and loops in the two outer faces.
		local cx = if t.sx < 0 then t.x0 else t.x1
		local cz = if t.sz < 0 then t.z0 else t.z1
		quoins(model, cx, cz, t.sx, t.sz, PLINTH_TOP, 51.4)
		local midX, midZ = (t.x0 + t.x1) / 2, (t.z0 + t.z1) / 2
		if t.sz > 0 then
			stairRoof(model, midX, midZ)
		end
		local faceX = faceAt(midX, cz, v(0, 0, t.sz))
		local faceZ = faceAt(cx, midZ, v(t.sx, 0, 0))
		for _, y in { 15, 30, 46.5 } do
			loop(model, faceX, 0, y, 2.6)
			loop(model, faceZ, 0, y, 2.6)
		end
	end
	-- Ravenhold's flag over the turret nearest the gate road's view.
	local flagTurret = TURRETS[3] -- east, courtyard side
	Props.flag(
		model,
		v((flagTurret.x0 + flagTurret.x1) / 2, TURRET_TOP + 0.3, (flagTurret.z0 + flagTurret.z1) / 2),
		9,
		7,
		"ravenhold"
	)
end

-- Windows: loops in the basement, modest windows on the first floor and the
-- great hall's tall ones above. The courtyard face shows only what the stair
-- and forebuilding leave clear. Putlog holes in a few rows.
local function towerWindows(model: Model)
	local bay = 11.85 -- the outer bays' centres on the long faces

	twinWindow(model, FRONT, 0, 33.6)
	window(model, FRONT, bay, 33.6, 1.4, 2.2)
	for _, a in { -bay, 0, bay } do
		if a ~= 0 then
			loop(model, BACK, a, 5, 2.4)
		else
			-- Blind lights behind the chimney breast.
			window(model, BACK, 0, 15.5, 1.8, 3.6)
			window(model, BACK, 0, 27.5, 2.6, 5)
		end
	end
	for _, face in { WEST, EAST } do
		loop(model, face, 0, 5, 2.4)

		putlog(model, face, -3.4, 21.6)
		putlog(model, face, 3.2, 21.6)
		putlog(model, face, -3.6, 36.6)
	end
	for _, a in { -14.2, -5.4, 4.8, 14 } do
		putlog(model, BACK, a, 21.6)
	end
	for _, a in { -9.6, 3.4, 10.2 } do
		putlog(model, BACK, a, 36.6)
	end
	putlog(model, FRONT, -13.6, 21.8)
	putlog(model, FRONT, -10, 36.6)
end

-- A twin-span slate roof behind the parapet: two ridges east to west, stone
-- gables at the ends, a lead gutter in the valley.
local function roof(model: Model)
	local x0, x1 = X0 + PARAPET, X1 - PARAPET
	local z0, z1 = Z0 + PARAPET, Z1 - PARAPET
	local valley = (z0 + z1) / 2
	local rise = 12
	-- The hall and solar fireplaces share the two roof ridges.
	CourtyardKit.chimney(model, CFrame.identity, -8, (z0 + valley) / 2, WALK, WALK + rise + 5, true)
	CourtyardKit.chimney(model, CFrame.identity, 6, (z1 + valley) / 2, WALK, WALK + rise + 3, false)
	local width = x1 - x0
	for _, span in { { z0, valley }, { valley, z1 } } do
		local mid = (span[1] + span[2]) / 2
		local ridge = WALK + rise
		for _, eave in span do
			Kit.slab(
				model,
				v(0, WALK + 0.3, eave),
				v(0, ridge, mid),
				Vector3.xAxis,
				width,
				0.6,
				ROOF_SLATE,
				"slateRoof",
				"Roof"
			)
		end
		Kit.block(model, CFrame.new(0, ridge + 0.2, mid), v(width, 0.5, 0.9), ROOF_SLATE, "slateRoof", "Ridge")
		for _, x in { x0 + 0.6, x1 - 0.6 } do
			Kit.triangle(
				model,
				CFrame.fromMatrix(v(x, WALK, mid), Vector3.zAxis, Vector3.yAxis),
				span[2] - span[1],
				rise + 0.3,
				1.2,
				STONE,
				"ashlar"
			)
		end
	end
	box(model, v(x0, WALK, valley - 0.6), v(x1, WALK + 0.45, valley + 0.6), LEAD, "flagstone", "Gutter")
end

---------------------------------------------------------------------------
-- The forebuilding, the stair and the door.

-- A blind arcade under the chapel parapet. Recessed spandrels and
-- a common sill break the tall face without another tier of battlements.
local function arcade(model: Model)
	local face = FB_FRONT * CFrame.new(2, 23.25, 0)
	for i = 0, 7 do
		local x = (i - 3.5) * 2.7
		local frame = face * CFrame.new(x, 2.68, 0)
		Castle.roundArch(model, frame, 1.08, 0.36, 0, math.pi, 7, -0.1, 0.52, { color = DRESSED })
	end
	for i = -4, 4 do
		local x = i * 2.7
		Castle.column(model, "ArcadeShaft", 2 + x, FB_Z0 - 0.22, 23.25, 25.78, 0.25, "dressed", DRESSED, "trim")
		Castle.onFace(model, face, "Abacus", x - 0.45, x + 0.45, 2.31, 2.68, 0, 0.72, "dressed", DRESSED, "trim")
	end
	Castle.onFace(model, face, "Drip", -11.6, 11.6, 4.22, 4.55, -0.1, 0.73, "dressed", DRESSED, "trim")
end

local function forebuilding(model: Model)
	-- The chapel bay is solid; under the porch, the podium carries the landing.
	box(model, v(PORCH_X1, -1, FB_Z0), v(FB_X1, FB_WALK, Z0), STONE, "ashlar", "Forebuilding")
	box(model, v(FB_X0, -1, FB_Z0), v(PORCH_X1, FLOOR, Z0), STONE, "ashlar", "Landing")
	-- The porch: an arch to the courtyard, an arch on the stair side, a vault.
	local frontWall = 1.2
	local r, spring = 3, FLOOR + 5
	archedWall(model, FB_FRONT, FB_X0, PORCH_X1, frontWall, DOOR_X, r, FLOOR, spring, FB_WALK)
	local west = faceAt(FB_X0, 0, -Vector3.xAxis) -- along it, a = -z
	local wz0 = FB_Z0 + frontWall
	local wc = -(wz0 + Z0 - 1) / 2
	archedWall(model, west, -Z0, -wz0, 1, wc, (Z0 - 1 - wz0) / 2, FLOOR, FLOOR + 6, FB_WALK)
	box(model, v(FB_X0, FLOOR + 9.5, wz0), v(PORCH_X1, FB_WALK, Z0), STONE, "ashlar", "Vault")
	-- The courtyard arch's outer order: nook shafts, an order ring and a hood.
	local springAt = FB_FRONT * CFrame.new(DOOR_X, spring, 0)
	for _, s in { -1, 1 } do
		local shaft = FB_FRONT * CFrame.new(DOOR_X + s * (r * 1.3 + 0.3), 0, -0.35)
		local col =
			Kit.drum(model, shaft * CFrame.new(0, FLOOR + 2.6, 0), 4.2, 0.3, DRESSED, "dressed", "Colonnette", true)
		col.CanCollide = false
		trim(model, shaft * CFrame.new(0, FLOOR + 0.25, 0), v(0.9, 0.5, 0.9), DRESSED, "dressed", "Base")
		trim(model, shaft * CFrame.new(0, spring - 0.3, 0), v(1, 0.6, 1), DRESSED, "dressed", "Capital")
	end
	ring(model, springAt * CFrame.new(0, 0, -0.35), r * 1.3, 0.6, 0.7, 11, DRESSED)
	dripMould(model, springAt, r * 1.3 + 0.6, 0.7, 11)
	-- String courses round the forebuilding, and its quoins and plinth.
	course(model, v(FB_X0, 10.3, FB_Z0 - 0.4), v(FB_X1 + 0.4, FLOOR, Z0))
	course(model, v(FB_X0 - 0.4, 22.5, FB_Z0 - 0.4), v(FB_X1 + 0.4, 23.2, Z0))
	quoins(model, FB_X0, FB_Z0, -1, -1, FLOOR + 9.5, 29.5) -- above the porch's arches
	quoins(model, FB_X1, FB_Z0, 1, -1, PLINTH_TOP, 29.5)
	batter(model, FB_FRONT, FB_X0, FB_X1 + 1.5, 1.5)
	batter(model, FB_EAST, -(Z0 - FB_Z0) / 2 - 1.5, (Z0 - FB_Z0) / 2, 1.5)
	-- The parapet, crenellated, over a lead flat.
	local t = 2
	box(model, v(FB_X0, FB_WALK, FB_Z0), v(FB_X1, 29.5, FB_Z0 + t), STONE, "ashlar", "Parapet")
	box(model, v(FB_X0, FB_WALK, FB_Z0 + t), v(FB_X0 + t, 29.5, Z0), STONE, "ashlar", "Parapet")
	box(model, v(FB_X1 - t, FB_WALK, FB_Z0 + t), v(FB_X1, 29.5, Z0), STONE, "ashlar", "Parapet")
	box(model, v(FB_X0 - 0.2, 29.5, FB_Z0 - 0.2), v(FB_X1 + 0.2, 29.8, FB_Z0 + t), STONE, "flagstone", "Coping")
	box(model, v(FB_X0 - 0.2, 29.5, FB_Z0 + t), v(FB_X0 + t, 29.8, Z0), STONE, "flagstone", "Coping")
	box(model, v(FB_X1 - t, 29.5, FB_Z0 + t), v(FB_X1 + 0.2, 29.8, Z0), STONE, "flagstone", "Coping")
	box(model, v(FB_X0 + t, FB_WALK, FB_Z0 + t), v(FB_X1 - t, FB_WALK + 0.2, Z0), LEAD, "flagstone", "LeadFlat")
	merlons(model, FB_FRONT, FB_X0, FB_X1, 29.8, 32.5, t)
	merlons(model, west, -Z0, -FB_Z0, 29.8, 32.5, t)
	merlons(model, FB_EAST, -(Z0 - FB_Z0) / 2, (Z0 - FB_Z0) / 2, 29.8, 32.5, t)
	-- The chapel's window and loop, front and east.
	local chapel = (PORCH_X1 + FB_X1) / 2
	loop(model, FB_FRONT, chapel, 5, 2.2)
	window(model, FB_FRONT, chapel, 14, 2.2, 4.2)
	loop(model, FB_EAST, 0, 5, 2.2)
	window(model, FB_EAST, 0, 14, 1.8, 3.6)
	arcade(model)
	-- Banners in Ravenhold's woad and ochre either side of the chapel window.
	for _, x in { chapel - 4.4, chapel + 4.4 } do
		Props.banner(model, CFrame.new(x, 21.6, FB_Z0 - 0.55), 2.4, 8.5, "ravenhold")
	end
	-- A lantern hanging in the porch: the keep's one shadow-casting light.
	local lz = (wz0 + Z0) / 2 - 0.6
	Kit.rod(model, v(DOOR_X, FLOOR + 9.5, lz), v(DOOR_X, FLOOR + 7.6, lz), 0.1, T.iron, "iron")
	trim(model, CFrame.new(DOOR_X, FLOOR + 7.55, lz), v(0.9, 0.2, 0.9), T.iron, "iron", "LanternCap")
	local glass = Kit.glow(model, CFrame.new(DOOR_X, FLOOR + 7, lz), v(0.65, 0.9, 0.65), Kit.glowColor, "LanternGlow")
	glass.CanCollide = false
	trim(model, CFrame.new(DOOR_X, FLOOR + 6.48, lz), v(0.8, 0.15, 0.8), T.iron, "iron", "LanternBase")
	local lamp = Instance.new("PointLight")
	lamp.Range = 14
	lamp.Brightness = 1
	lamp.Color = Build.colors.windowGlow
	lamp.Shadows = true
	lamp.Parent = glass
end

-- The stair: solid steps along the courtyard face from the west, up to the
-- landing, behind a parapet that follows the slope.
local function stair(model: Model)
	local run = (FB_X0 + 1 - STAIR_X0) / STEPS
	for i = 1, STEPS do
		local x0 = STAIR_X0 + (i - 1) * run
		local tone = if i % 3 == 0 then LOW else STONE
		box(model, v(x0, -1, STAIR_Z0), v(x0 + run, i * FLOOR / STEPS, Z0), tone, "flagstone", "Step")
	end
	-- The wall under the parapet, then the sloped parapet and its coping.
	local foot, head = v(STAIR_X0, 0, 0), v(FB_X0 + 1, FLOOR, 0)
	local z = FB_Z0 + 0.5
	local slope = (head - foot).Unit
	local below = foot - slope * (1 / slope.Y) -- where the line meets y = -1
	local length = (head - below).Magnitude * slope.X
	Kit.wedge(
		model,
		CFrame.fromMatrix(v((below.X + head.X) / 2, (FLOOR - 1) / 2, z), -Vector3.zAxis, Vector3.yAxis, Vector3.xAxis),
		v(1, FLOOR + 1, length),
		STONE,
		"ashlar",
		"StairWall"
	)
	local tall = 2.8
	local cos = slope.X
	-- The parapet stops where it meets the forebuilding's face.
	local meet = foot + slope * ((FB_X0 - foot.X) / slope.X)
	Kit.slab(
		model,
		v(foot.X, tall / 2, z),
		v(meet.X, meet.Y + tall / 2, z),
		Vector3.zAxis,
		1,
		tall * cos,
		STONE,
		"ashlar",
		"StairParapet"
	)
	Kit.slab(
		model,
		v(foot.X, tall + 0.15, z),
		v(meet.X, meet.Y + tall + 0.15, z),
		Vector3.zAxis,
		1.3,
		0.3,
		STONE,
		"flagstone",
		"StairCoping"
	)
	-- A newel at the foot.
	box(model, v(STAIR_X0 - 1, -1, FB_Z0), v(STAIR_X0 + 0.2, 3.6, FB_Z0 + 1.1), DRESSED, "dressed", "Newel")
	box(
		model,
		v(STAIR_X0 - 1.2, 3.6, FB_Z0 - 0.15),
		v(STAIR_X0 + 0.4, 3.9, FB_Z0 + 1.25),
		STONE,
		"flagstone",
		"NewelCap"
	)
	putlog(model, FB_FRONT, -18.6, 1.6)
	putlog(model, FB_FRONT, -13.8, 5.2)
end

-- The great door in the tower face behind the porch: an oak leaf with iron
-- strap hinges and studs, in two receding orders of dressed stone with nook
-- shafts, under a hood mould.
local function door(model: Model)
	local frame = FRONT * CFrame.new(DOOR_X, FLOOR, 0)
	local w, h = 4.4, 5.4 -- the opening, and its height to the springing
	local r = w / 2
	-- Fold the leaf against the west return, beyond the inner jamb.
	local base = frame * CFrame.new(-r - 0.4, 0, PARAPET) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.new(r, 0, 0)
	Kit.block(model, base * CFrame.new(0, h / 2, -0.15), v(w, h, 0.3), OAK, "planks", "DoorLeaf")
	Kit.cylinder(
		model,
		base * CFrame.new(0, h, -0.16) * CFrame.Angles(0, math.pi / 2, 0),
		v(0.3, w, w),
		OAK,
		"planks",
		"DoorHead"
	)
	for _, x in { -1.65, -0.55, 0.55, 1.65 } do
		local tall = h + math.sqrt(r * r - x * x)
		trim(model, base * CFrame.new(x, tall / 2, -0.32), v(0.07, tall, 0.05), OAK_SEAM, "planks", "Seam")
	end
	-- Strap hinges from the hinge side (west), each ending in a split curl.
	local iron = T.iron
	for _, y in { 1, 3, 5 } do
		local reach = 3.6
		local endX = -r + reach
		trim(model, base * CFrame.new(-r + reach / 2, y, -0.34), v(reach, 0.32, 0.06), iron, "iron", "Strap")
		for _, turn in { -0.6, 0.6 } do
			trim(
				model,
				base * CFrame.new(endX, y, -0.34) * CFrame.Angles(0, 0, turn) * CFrame.new(0.3, 0, 0),
				v(0.7, 0.18, 0.06),
				iron,
				"iron",
				"StrapCurl"
			)
		end
		for _, x in { -1.6, -0.6, 0.4 } do
			local stud = Kit.ball(model, base * CFrame.new(x, y, -0.37), 0.2, iron, "iron", "Stud", true)
			stud.CanCollide = false
		end
	end
	-- A ring pull on a boss, and the lock plate under it.
	local pull = base * CFrame.new(1.35, 4, -0.38)
	local boss = Kit.ball(model, pull, 0.4, iron, "iron", "Boss", true)
	boss.CanCollide = false
	local ringPoints = { v(0, 0, -0.05), v(0.38, -0.45, -0.05), v(0, -0.9, -0.05), v(-0.38, -0.45, -0.05) }
	for i, p in ringPoints do
		local q = ringPoints[i % #ringPoints + 1]
		local rod = Kit.stick(model, pull, p, q, 0.09, iron, "iron", true)
		rod.CanCollide = false
	end
	trim(model, base * CFrame.new(1.35, 2.5, -0.33), v(0.4, 0.7, 0.06), iron, "iron", "LockPlate")
	-- A worn threshold stone.
	box(
		model,
		v(DOOR_X - r - 0.6, FLOOR - 0.2, Z0 - 1.2),
		v(DOOR_X + r + 0.6, FLOOR + 0.08, Z0),
		DRESSED,
		"flagstone",
		"Threshold"
	)
	-- The inner order: plain jambs and a ring.
	for _, s in { -1, 1 } do
		trim(model, frame * CFrame.new(s * (r + 0.35), h / 2, -0.4), v(0.7, h, 0.8), DRESSED, "dressed", "Jamb")
	end
	ring(model, frame * CFrame.new(0, h, -0.4), r, 0.7, 0.8, 7, DRESSED)
	-- The outer order: jambs with nook shafts, capitals, bases and a ring.
	local outer = r + 0.7
	for _, s in { -1, 1 } do
		trim(model, frame * CFrame.new(s * (outer + 0.35), h / 2, -0.5), v(0.7, h, 1), DRESSED, "dressed", "Jamb")
		local shaftX = s * (outer + 0.35)
		local col = Kit.drum(
			model,
			frame * CFrame.new(shaftX, 0.5 + 2.2, -1.25),
			4.4,
			0.3,
			DRESSED,
			"dressed",
			"Colonnette",
			true
		)
		col.CanCollide = false
		trim(model, frame * CFrame.new(shaftX, 0.25, -1.1), v(0.9, 0.5, 0.9), DRESSED, "dressed", "Base")
		trim(model, frame * CFrame.new(shaftX, h - 0.275, -1.1), v(0.95, 0.55, 0.95), DRESSED, "dressed", "Capital")
	end
	ring(model, frame * CFrame.new(0, h, -0.8), outer, 0.7, 1.6, 9, DRESSED)
	dripMould(model, frame * CFrame.new(0, h, 0), outer + 0.7, 1.6, 9)
end

---------------------------------------------------------------------------
-- The dais, throne, canopy and carpet.

local function dais(model: Model): (Vector3, number)
	local centre = MapLayout.DAIS_CENTER
	local top = MapLayout.DAIS_HEIGHT
	local radius = MapLayout.DAIS_RADIUS
	local c3 = v(centre.x, 0, centre.z)
	-- Two tiers, so each step is low enough to walk up.
	Kit.drum(
		model,
		CFrame.new(c3 + v(0, (top / 2 - 1) / 2, 0)),
		top / 2 + 1,
		radius,
		vary(Castle.colors.worn, 0.03),
		"flagstone",
		"DaisStep"
	)
	Kit.drum(model, CFrame.new(c3 + v(0, (top - 1) / 2, 0)), top + 1, radius - 1.6, DRESSED, "dressed", "DaisTop")
	local cloth = Kit.drum(
		model,
		CFrame.new(c3 + v(0, top + 0.03, 0)),
		0.06,
		radius - 2.2,
		Build.rgb(110, 30, 32),
		"wool",
		"DaisCarpet",
		true
	)
	cloth.CanCollide = false
	return c3, top
end

-- The throne, on the south side of the dais facing north, behind the princess.
local function throne(model: Model, centre: Vector3, top: number)
	local base = CFrame.new(centre.X, top, centre.Z + 4)
	local oak = Build.rgb(112, 86, 64)
	local blue = Kit.heraldry.ravenhold.main
	local function piece(name: string, size: Vector3, offset: Vector3, color: Color3, surface: string)
		Kit.block(model, base * CFrame.new(offset), size, color, surface, name)
	end
	piece("ThroneSeat", v(3.4, 1.8, 2.4), v(0, 0.9, 0), oak, "beam")
	piece("ThroneCushion", v(2.8, 0.35, 2), v(0, 1.95, -0.1), blue, "wool")
	piece("ThroneBack", v(3.4, 6, 0.6), v(0, 3, 1.2), oak, "beam")
	piece("ThroneBackCloth", v(2.6, 4, 0.2), v(0, 4, 0.85), blue, "wool")
	piece("ThroneCrest", v(1.2, 1.2, 0.25), v(0, 5, 0.7), T.gilt, "iron")
	for _, x in { -1.6, 1.6 } do
		piece("ThroneArm", v(0.4, 1, 2.4), v(x, 2.3, 0), oak, "beam")
		piece("ThroneFinial", v(0.6, 0.6, 0.6), v(x, 6.3, 1.2), T.gilt, "iron")
	end
end

local function canopy(model: Model, centre: Vector3, top: number)
	local h = 13
	local corner = 4.6
	local blue, gold = Kit.heraldry.ravenhold.main, Kit.heraldry.ravenhold.accent
	for _, x in { -corner, corner } do
		for _, z in { -corner, corner } do
			Kit.drum(
				model,
				CFrame.new(centre.X + x, (top / 2 + h) / 2, centre.Z + z),
				h - top / 2,
				0.25,
				Build.rgb(112, 86, 64),
				"beam",
				"CanopyPost",
				true
			)
			Kit.ball(model, CFrame.new(centre.X + x, h + 0.2, centre.Z + z), 0.5, T.gilt, "iron", "Finial", true)
		end
	end
	Kit.block(
		model,
		CFrame.new(centre.X, h + 0.15, centre.Z),
		v(2 * corner + 0.8, 0.3, 2 * corner + 0.8),
		blue,
		"wool",
		"Canopy",
		true
	)
	-- A gold-trimmed valance on all four sides.
	for _, side in { -1, 1 } do
		local edge = side * (corner + 0.4)
		local long = 2 * corner + 1
		Kit.block(
			model,
			CFrame.new(centre.X, h - 0.6, centre.Z + edge),
			v(long, 1.2, 0.16),
			blue,
			"wool",
			"Valance",
			true
		)
		Kit.block(
			model,
			CFrame.new(centre.X + edge, h - 0.6, centre.Z),
			v(0.16, 1.2, long),
			blue,
			"wool",
			"Valance",
			true
		)
		Kit.block(
			model,
			CFrame.new(centre.X, h - 1.3, centre.Z + edge),
			v(long, 0.2, 0.2),
			gold,
			"wool",
			"Fringe",
			true
		)
		Kit.block(
			model,
			CFrame.new(centre.X + edge, h - 1.3, centre.Z),
			v(0.2, 0.2, long),
			gold,
			"wool",
			"Fringe",
			true
		)
	end
	-- Tension the cloth over a central peak. A stitched welt runs down
	-- each hip to a carved post head, above the short pendant dags.
	local peak = centre + v(0, h + 5.15, 0)
	local edge = corner + 0.4
	for i = 0, 3 do
		local f = CFrame.new(centre + v(0, h + 0.29, 0)) * CFrame.Angles(0, i * math.pi / 2, 0)
		Castle.facet(model, f * v(0, 0, -edge), f.RightVector, edge * 2 + 0.04, peak, 0.11, "wool", blue)
		Castle.rod(model, "Welt", f * v(edge, 0.08, -edge), peak + v(0, 0.08, 0), 0.14, "wool", gold, true)
		for j = -3, 3 do
			local hem = f * CFrame.new(j * 1.41, -1.65, -edge) * CFrame.Angles(0, 0, math.pi)
			for _, dag in Kit.triangle(model, hem, 1.38, 0.72, 0.09, blue, "wool", true) do
				dag.CanCollide = false
			end
		end
		local post = f * CFrame.new(corner, 0, -corner)
		for _, dy in { -0.6, -1.2, -10.15 } do
			Kit.drum(model, post * CFrame.new(0, dy, 0), 0.19, 0.36, T.gilt, "steel", "PostBand", true).CanCollide =
				false
		end
		for _, dir in { v(-2, 0, 0), v(0, 0, 2) } do
			Castle.rod(
				model,
				"Brace",
				post * v(0, -2.6, 0),
				post * (dir - v(0, 0.45, 0)),
				0.23,
				"beam",
				Kit.tone.oak,
				false,
				"trim"
			)
		end
	end
	Kit.ball(model, CFrame.new(peak), 0.8, T.gilt, "steel", "CanopyFinial", true).CanCollide = false
end

-- Candles on stands around the back of the dais, one light for them all.
local function candles(model: Model, centre: Vector3, top: number)
	for i = 0, 5 do
		local a = math.rad(25 + i * 26)
		local x, z = centre.X + math.cos(a) * 6.2, centre.Z + math.sin(a) * 6.2
		Kit.drum(model, CFrame.new(x, top / 2 + 1.2, z), 2.4, 0.15, T.iron, "iron", "CandleStand", true)
		local base = top / 2 + 2.4
		Castle.column(model, "DripPan", x, z, base - 0.06, base + 0.02, 0.3, "steel", T.gilt, "decor")
		Castle.column(
			model,
			"Candle",
			x,
			z,
			base,
			base + 0.7,
			0.18,
			Enum.Material.SmoothPlastic,
			rgb(197, 171, 125),
			"ledge"
		)
		local wick =
			Castle.block(model, "Wick", v(0.04, 0.09, 0.04), CFrame.new(x, base + 0.74, z), "beam", T.soot, "decor")
		local flame = Instance.new("ParticleEmitter")
		flame.Name = "CandleFlame"
		flame.Texture = "rbxasset://textures/particles/fire_main.dds"
		flame.Color = ColorSequence.new(rgb(255, 216, 133), rgb(226, 105, 29))
		flame.LightEmission = 0.75
		flame.LightInfluence = 0
		flame.Rate = 32
		flame.Lifetime = NumberRange.new(0.22, 0.31)
		flame.Speed = NumberRange.new(0.96, 1.18)
		flame.SpreadAngle = Vector2.new(5, 5)
		flame.Size = NumberSequence.new(0.24, 0.03)
		flame.Transparency = NumberSequence.new(0.13, 0.78)
		flame.Parent = wick
		if i == 2 then
			Build.light(wick, 12, 0.65, rgb(255, 190, 120))
		end
	end
end

-- The short runner at the foot of the dais lies on the plaza
-- paving and nothing collides with it.
local function carpet(model: Model)
	local daisFront = MapLayout.DAIS_CENTER.z - MapLayout.DAIS_RADIUS
	local z0, z1 = daisFront - 3.8, daisFront + 0.2
	local function strip(x0: number, x1: number, color: Color3, y: number)
		local part = box(model, v(x0, -0.1, z0), v(x1, y, z1), color, "wool", "Carpet")
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
	strip(-2, 2, Build.rgb(112, 28, 32), 0.3)
	strip(-2.2, -1.8, Kit.heraldry.ravenhold.accent, 0.32)
	strip(1.8, 2.2, Kit.heraldry.ravenhold.accent, 0.32)
end

function Keep.build(map: Folder)
	local keep = Build.model("Keep", map)
	tower(keep)
	turrets(keep)
	task.wait()
	towerWindows(keep)
	roof(keep)
	task.wait()
	forebuilding(keep)
	stair(keep)
	door(keep)
	KeepInterior.build(keep)
	task.wait()
	local daisModel = Build.model("Dais", map)
	local centre, top = dais(daisModel)
	throne(daisModel, centre, top)
	canopy(daisModel, centre, top)
	candles(daisModel, centre, top)
	carpet(daisModel)
end

return Keep
