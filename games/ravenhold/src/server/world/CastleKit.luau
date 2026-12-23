--!strict
-- Pieces the castle's walls, towers and gatehouse share (Walls and Gates; the
-- Keep takes its stone colours and a few details from here too):
-- textured blocks, boxes on a wall face, drum towers built as rings of tall
-- faces, battered plinths, string courses, corbels, battlements with copings,
-- arrow loops with splayed reveals, doors, sconces, pointed and round arches,
-- and slate roofs.
--
-- The castle follows docs/notes/art-direction.md: a wall face is one or a few
-- large textured parts, never a part per stone, and all stone uses the three
-- close tones in Kit.colors (stone, light for dressings and quoins, dark for
-- plinths and grime). Detail comes from structure, not colour.
--
-- A face frame is a CFrame on a wall face whose -Z (LookVector) points out of
-- the wall, X runs along the face and Y up. Kit.onFace places a box in such a
-- frame by its extent: x0..x1 along, y0..y1 up, out0..out1 studs out of the
-- face (negative is inside the wall).

local Build = require(script.Parent.Build)
local PropsKit = require(script.Parent.PropsKit)
local Surfaces = require(script.Parent.Surfaces)

local Kit = {}

local rgb = Build.rgb

-- Part colours multiply the surface textures. Stone keeps to three tones
-- close in rendered value. Sandstone needs a much darker tint than rubble.
Kit.colors = {
	stone = rgb(160, 154, 142), -- wall faces
	light = rgb(84, 80, 74), -- dressings: copings, quoins, string courses, jambs
	dark = rgb(150, 145, 135), -- weathered courses in the wall texture
	foot = rgb(60, 57, 52), -- bare Cobblestone renders much brighter than the coursed wall
	splay = rgb(73, 70, 65),
	-- Walk flagstones: worn grey-brown, darker than the walls (Slate renders
	-- light, and at 156, 150, 140 it read pinkish-white in the sun).
	paving = rgb(122, 116, 107),
	worn = rgb(108, 103, 95), -- the path feet have worn down the middle of a walk
	-- Not a stone tone: rain and soot streaks under drains, loops and spouts.
	grime = rgb(124, 118, 110),
	patch = rgb(166, 157, 143), -- repairs in a warmer stone, in the rubble surface
	recess = rgb(39, 37, 35), -- the shadowed inside of loops and putlog holes
	planks = rgb(140, 132, 124), -- weathered oak boards (the texture carries the brown)
	beam = rgb(88, 72, 58), -- weathered grey-brown timber
	iron = rgb(170, 166, 160),
	slate = rgb(84, 86, 90),
	lead = rgb(96, 98, 102),
	flame = rgb(255, 150, 60),
	fireLight = Build.colors.fireLight,
}

-- solid: collides (wall masses). ledge: collides, no Touched (raycasts still
-- hit it: Roblox ignores CanQuery while CanCollide is on).
-- trim: no collision, still casts shadow. decor: no collision, no shadow.
export type Kind = "solid" | "ledge" | "trim" | "decor"
-- A Surfaces name, or a plain material.
export type Look = string | Enum.Material
-- A wall face: the face's coordinate on the axis across it, and +1/-1 outward.
export type Face = { alongX: boolean, face: number, out: number }

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function lookOf(look: Look?): (Enum.Material, string?)
	if type(look) == "string" then
		local surface = Surfaces.get(look)
		return surface.material, surface.variant
	elseif look then
		return look :: Enum.Material, nil
	end
	return Enum.Material.Slate, nil
end

local function specFor(name: string, size: Vector3, cframe: CFrame, look: Look?, color: Color3, kind: Kind): Build.Spec
	local material, variant = lookOf(look)
	return {
		name = name,
		size = size,
		cframe = cframe,
		color = color,
		material = material,
		variant = variant,
		collide = kind == "solid" or kind == "ledge",
		decor = kind == "decor",
	}
end

local function quiet(part: BasePart, kind: Kind)
	if kind == "ledge" or kind == "trim" then
		part.CanTouch = false
		part.CanQuery = false
	end
end

function Kit.block(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	look: Look?,
	color: Color3,
	kind: Kind?
): Part
	local k: Kind = kind or "solid"
	local part = Build.part(parent, specFor(name, size, cframe, look, color, k))
	quiet(part, k)
	return part
end

-- A wedge: tall at its back (+Z), sloping down to its front (-Z).
function Kit.wedge(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	look: Look?,
	color: Color3,
	kind: Kind?
): WedgePart
	local k: Kind = kind or "solid"
	local part = Build.wedge(parent, specFor(name, size, cframe, look, color, k))
	quiet(part, k)
	return part
end

-- A cylinder's axis is its local X; size is (length, diameter, diameter).
function Kit.cylinder(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	look: Look?,
	color: Color3,
	kind: Kind?
): Part
	local k: Kind = kind or "solid"
	local part = Build.cylinder(parent, specFor(name, size, cframe, look, color, k))
	quiet(part, k)
	return part
end

-- An axis-aligned box from corner a to corner b.
function Kit.box(parent: Instance, name: string, a: Vector3, b: Vector3, look: Look?, color: Color3, kind: Kind?): Part
	local min, max = a:Min(b), a:Max(b)
	return Kit.block(parent, name, max - min, CFrame.new((min + max) / 2), look, color, kind)
end

-- An upright cylinder from y0 to y1 around (x, z).
function Kit.column(
	parent: Instance,
	name: string,
	x: number,
	z: number,
	y0: number,
	y1: number,
	radius: number,
	look: Look?,
	color: Color3,
	kind: Kind?
): Part
	return Kit.cylinder(
		parent,
		name,
		v(y1 - y0, radius * 2, radius * 2),
		Build.upright(v(x, (y0 + y1) / 2, z)),
		look,
		color,
		kind
	)
end

-- A square (or round) rod from a to b.
function Kit.rod(
	parent: Instance,
	name: string,
	a: Vector3,
	b: Vector3,
	thickness: number,
	look: Look?,
	color: Color3,
	round: boolean?,
	kind: Kind?
): BasePart
	local length = (b - a).Magnitude
	local up = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local frame = CFrame.lookAt((a + b) / 2, b, up)
	if round then
		return Kit.cylinder(
			parent,
			name,
			v(length, thickness, thickness),
			frame * CFrame.Angles(0, math.pi / 2, 0),
			look,
			color,
			kind or "decor"
		)
	end
	return Kit.block(parent, name, v(thickness, thickness, length), frame, look, color, kind or "decor")
end

---------------------------------------------------------------------------
-- Faces.

function Kit.point(f: Face, along: number, y: number, out: number): Vector3
	local across = f.face + f.out * out
	return if f.alongX then v(along, y, across) else v(across, y, along)
end

function Kit.outward(f: Face): Vector3
	return if f.alongX then v(0, 0, f.out) else v(f.out, 0, 0)
end

-- The face frame at a point on (or `out` studs off) the face.
function Kit.frame(f: Face, along: number, y: number, out: number?): CFrame
	local p = Kit.point(f, along, y, out or 0)
	return CFrame.lookAt(p, p + Kit.outward(f))
end

-- A box in a face frame, by its extent (see the top of this file).
function Kit.onFace(
	parent: Instance,
	frame: CFrame,
	name: string,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	out0: number,
	out1: number,
	look: Look?,
	color: Color3,
	kind: Kind?
): Part
	return Kit.block(
		parent,
		name,
		v(math.abs(x1 - x0), y1 - y0, out1 - out0),
		frame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, -(out0 + out1) / 2),
		look,
		color,
		kind
	)
end

-- A wedge in a face frame, by its extent: full height at out0 (against the
-- wall), sloping down to nothing at out1. Upside down (`under`), its top is
-- flat and its underside slopes up to the top at out1, like a corbel.
function Kit.onFaceWedge(
	parent: Instance,
	frame: CFrame,
	name: string,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	out0: number,
	out1: number,
	look: Look?,
	color: Color3,
	kind: Kind?,
	under: boolean?
): WedgePart
	local cf = frame * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, -(out0 + out1) / 2)
	if under then
		cf *= CFrame.Angles(0, 0, math.pi)
	end
	return Kit.wedge(parent, name, v(math.abs(x1 - x0), y1 - y0, out1 - out0), cf, look, color, kind)
end

-- A box on a wall face between a0 and a1 along it (either order).
function Kit.slab(
	parent: Instance,
	f: Face,
	name: string,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	out0: number,
	out1: number,
	look: Look?,
	color: Color3,
	kind: Kind?
): Part
	local frame = Kit.frame(f, (a0 + a1) / 2, 0)
	local half = math.abs(a1 - a0) / 2
	return Kit.onFace(parent, frame, name, -half, half, y0, y1, out0, out1, look, color, kind)
end

-- Spans of a..b left after removing the holes ({from, to} pairs).
function Kit.spans(a: number, b: number, holes: { { number } }): { { number } }
	local sorted = table.clone(holes)
	table.sort(sorted, function(p: { number }, q: { number }): boolean
		return p[1] < q[1]
	end)
	local result: { { number } } = {}
	local at = a
	for _, hole in sorted do
		if hole[1] > at then
			table.insert(result, { at, math.min(hole[1], b) })
		end
		at = math.max(at, hole[2])
	end
	if at < b then
		table.insert(result, { at, b })
	end
	return result
end

---------------------------------------------------------------------------
-- Drum towers. A drum is a ring of `sides` tall faces (blocks standing on
-- the polygon whose apothem is the outer radius), so each face is one big
-- textured part. Angles are radians from +X toward +Z.

export type Drum = { x: number, z: number, radius: number, sides: number }

-- The direction at `angle`, and the face frame on a drum's face there,
-- `out` studs beyond the outer radius, -Z pointing out.
function Kit.dir(angle: number): Vector3
	return v(math.cos(angle), 0, math.sin(angle))
end

function Kit.drumFrame(d: Drum, angle: number, y: number, out: number?): CFrame
	local dir = Kit.dir(angle)
	local p = v(d.x, y, d.z) + dir * (d.radius + (out or 0))
	return CFrame.lookAt(p, p + dir)
end

-- The angle of face i (0-based) of a drum, offset so face 0 is centred on `start`.
function Kit.faceAngle(d: Drum, i: number, start: number?): number
	return (start or 0) + i * 2 * math.pi / d.sides
end

-- One face of a drum's ring: a block from radius r0 to r1 (r1 the apothem),
-- y0..y1, as wide as the polygon side at r1 plus `grow` (so neighbours meet).
function Kit.drumFace(
	parent: Instance,
	d: Drum,
	angle: number,
	r0: number,
	r1: number,
	y0: number,
	y1: number,
	look: Look?,
	color: Color3,
	kind: Kind?,
	name: string?
): Part
	local width = 2 * r1 * math.tan(math.pi / d.sides) + 0.06
	local dir = Kit.dir(angle)
	local centre = v(d.x, (y0 + y1) / 2, d.z) + dir * ((r0 + r1) / 2)
	return Kit.block(
		parent,
		name or "Tower",
		v(width, y1 - y0, r1 - r0),
		CFrame.lookAt(centre, centre + dir),
		look,
		color,
		kind
	)
end

-- The texture turns sideways on an upright cylinder. Face the exposed
-- arcs with thin, upright panels while keeping the round collision body.
function Kit.drumFacing(parent: Instance, d: Drum, angle: number, y0: number, y1: number)
	Kit.drumFace(
		parent,
		d,
		angle,
		d.radius - 0.15,
		d.radius + 0.025,
		y0,
		y1,
		"ashlar",
		Kit.colors.stone,
		"trim",
		"Facing"
	)
end

-- A drum face is wider at the toe than at the top. Preserve the original
-- broad collision wedge but taper the visible stone to meet its neighbours.
function Kit.drumBatter(parent: Instance, d: Drum, angle: number, y0: number, y1: number, depth: number)
	local tangent = math.tan(math.pi / d.sides)
	local width = 2 * (d.radius + depth) * tangent + 0.08
	local height = y1 - y0
	local frame = Kit.drumFrame(d, angle, (y0 + y1) / 2, depth / 2)
	local color = Kit.colors.foot
	Kit.wedge(parent, "Batter", v(width, height, depth), frame, "rubble", color).Transparency = 1

	-- A solid centre with a triangular strip on either side, flush with
	-- the sloping face. The narrow end of each strip is at the top.
	local half = d.radius * tangent
	local flare = depth * tangent
	local slope = frame * CFrame.Angles(math.atan2(depth, height), 0, 0)
	local slant = math.sqrt(height * height + depth * depth)
	Kit.wedge(parent, "BatterStone", v(2 * half, height, depth), frame, "rubble", color, "trim")
	for _, side in { -1, 1 } do
		local edge = slope * CFrame.new(side * (half + flare / 2), 0, 0.04) * CFrame.Angles(0, -side * math.pi / 2, 0)
		Kit.wedge(parent, "BatterEdge", v(0.08, slant, flare), edge, "rubble", color, "trim")
	end
end

---------------------------------------------------------------------------
-- Stonework details.

-- A corbel: three stepped stones growing out of the face, the top one
-- reaching `reach` with its top at the frame's origin.
function Kit.corbel(parent: Instance, frame: CFrame, reach: number, width: number)
	local step = 0.7
	for k = 1, 3 do
		local top = -(3 - k) * step
		local half = width * (0.38 + 0.04 * k)
		Kit.onFace(
			parent,
			frame,
			"Corbel",
			-half,
			half,
			top - step,
			top,
			-0.2,
			reach * k / 3,
			"dressed",
			Kit.colors.light,
			"trim"
		)
	end
end

-- A battered plinth along a face's foot from below the ground up to `top`,
-- `depth` out at the ground, with a dressed course on top whose upper edge is
-- chamfered back to the face to shed rain. Three parts.
function Kit.plinth(parent: Instance, f: Face, a0: number, a1: number, top: number, depth: number)
	local height = top + 1
	local frame = Kit.frame(f, (a0 + a1) / 2, -1 + height / 2, depth / 2)
	Kit.wedge(parent, "Plinth", v(math.abs(a1 - a0), height, depth), frame, "rubble", Kit.colors.foot)
	Kit.slab(parent, f, "PlinthCourse", a0, a1, top - 0.2, top + 0.25, -0.1, 0.45, "dressed", Kit.colors.light, "trim")
	local half = math.abs(a1 - a0) / 2
	local course = Kit.frame(f, (a0 + a1) / 2, 0)
	Kit.onFaceWedge(
		parent,
		course,
		"PlinthChamfer",
		-half,
		half,
		top + 0.25,
		top + 0.65,
		-0.1,
		0.45,
		"dressed",
		Kit.colors.light,
		"trim"
	)
end

-- A rain or soot streak down a face from `top` to `bottom`, `width` wide,
-- in a face frame (x along the face). Flat and pass-through.
function Kit.streak(
	parent: Instance,
	frame: CFrame,
	x: number,
	top: number,
	bottom: number,
	width: number,
	out: number?
)
	local o = out or 0
	Kit.onFace(
		parent,
		frame,
		"Streak",
		x - width / 2,
		x + width / 2,
		bottom,
		top,
		o - 0.05,
		o + 0.07,
		"ashlar",
		Kit.colors.grime,
		"decor"
	).Transparency =
		0.57
end

-- A moulded string course along a face at y: one band.
function Kit.stringCourse(parent: Instance, f: Face, a0: number, a1: number, y: number)
	Kit.slab(parent, f, "StringCourse", a0, a1, y, y + 0.5, -0.1, 0.36, "dressed", Kit.colors.light, "trim")
end

-- A putlog hole left by the builders' scaffolding. `frame` is at its centre.
-- It stands just proud of the face so it shows over streaks and patches.
function Kit.putlog(parent: Instance, frame: CFrame)
	Kit.onFace(parent, frame, "Putlog", -0.32, 0.32, -0.32, 0.32, -0.05, 0.12, nil, Kit.colors.recess, "decor")
end

-- Quoins: dressed corner stones, alternately long and short, a little proud
-- of face f from `corner` running `dir` (+1/-1) along it, between y0 and y1.
function Kit.quoins(parent: Instance, f: Face, corner: number, dir: number, y0: number, y1: number, first: number)
	local n = math.max(1, math.floor((y1 - y0) / 1.6))
	local h = (y1 - y0) / n
	for i = 0, n - 1 do
		local length = if (i + first) % 2 == 0 then 2.4 else 1.4
		local a, b = corner, corner + dir * length
		Kit.slab(
			parent,
			f,
			"Quoin",
			math.min(a, b),
			math.max(a, b),
			y0 + i * h + 0.05,
			y0 + (i + 1) * h - 0.05,
			-0.05,
			0.1,
			"dressed",
			Kit.colors.light,
			"trim"
		)
	end
end

-- An arrow loop: a tall slit, its dressed reveals splaying outward to the
-- face, with a head and a sill. `frame` is on the face at the loop's centre.
-- `cross` adds a crossbow slot. Five or six parts.
function Kit.loop(parent: Instance, frame: CFrame, height: number, cross: boolean?)
	local c = Kit.colors
	local h = height / 2
	local slit = 0.4
	local reveal = 0.145 -- how far the splayed reveals stand out of the face
	local mouth = 0.62 -- half the splay's width at the face line
	Kit.onFace(parent, frame, "Loop", -slit / 2, slit / 2, -h, h, -0.05, 0.1, nil, c.recess, "decor")
	if cross then
		Kit.onFace(parent, frame, "Loop", -0.65, 0.65, h * 0.15, h * 0.15 + 0.3, -0.05, 0.11, nil, c.recess, "decor")
	end
	local length = math.sqrt((mouth - slit / 2) ^ 2 + reveal ^ 2)
	local angle = math.atan2(reveal, mouth - slit / 2)
	for _, side in { -1, 1 } do
		local mid = (slit / 2 + mouth) / 2
		Kit.block(
			parent,
			"LoopReveal",
			v(length, height, 0.09),
			frame * CFrame.new(side * mid, 0, -reveal / 2) * CFrame.Angles(0, side * angle, 0),
			"rubble",
			c.splay,
			"trim"
		)
	end
	Kit.onFace(
		parent,
		frame,
		"LoopHead",
		-mouth - 0.1,
		mouth + 0.1,
		h,
		h + 0.4,
		-0.05,
		reveal,
		"rubble",
		c.splay,
		"trim"
	)
	Kit.onFace(
		parent,
		frame,
		"LoopSill",
		-mouth - 0.15,
		mouth + 0.15,
		-h - 0.4,
		-h,
		-0.05,
		reveal + 0.08,
		"rubble",
		c.splay,
		"trim"
	)
end

-- A window: a dark opening with an iron bar, deep dressed reveals, a sill
-- and a drip mould. `frame` is on the face at the opening's centre.
function Kit.window(parent: Instance, frame: CFrame, width: number, height: number)
	local c = Kit.colors
	local w, h = width / 2, height / 2
	local pane = Kit.onFace(parent, frame, "Window", -w, w, -h, h, -0.05, 0.03, nil, c.recess, "decor")
	PropsKit.pane(pane, false)
	pane:AddTag("RavenholdCasement")
	for _, y in { -h / 3, h / 3 } do
		Kit.onFace(parent, frame, "SaddleBar", -w, w, y - 0.04, y + 0.04, 0.03, 0.1, "iron", c.iron, "decor")
	end
	Kit.onFace(parent, frame, "WindowBar", -0.07, 0.07, -h, h, 0.03, 0.12, "iron", c.iron, "decor")
	Kit.onFace(parent, frame, "Reveal", -w - 0.5, -w, -h, h, -0.05, 0.45, "dressed", c.light, "trim")
	Kit.onFace(parent, frame, "Reveal", w, w + 0.5, -h, h, -0.05, 0.45, "dressed", c.light, "trim")
	Kit.onFace(parent, frame, "Sill", -w - 0.7, w + 0.7, -h - 0.35, -h, -0.05, 0.6, "dressed", c.light, "trim")
	Kit.onFace(parent, frame, "Lintel", -w - 0.6, w + 0.6, h, h + 0.6, -0.05, 0.5, "dressed", c.light, "trim")
	Kit.onFace(parent, frame, "Drip", -w - 0.9, w + 0.9, h + 0.6, h + 0.85, -0.05, 0.62, "dressed", c.light, "trim")
end

-- An oak door, iron-strapped and studded, in a dressed surround with a drip
-- mould. `frame` is on the face at the threshold's centre.
function Kit.door(parent: Instance, frame: CFrame, width: number, height: number)
	local c = Kit.colors
	local w = width / 2
	Kit.onFace(parent, frame, "Door", -w, w, 0, height, -0.25, -0.05, "planks", c.planks, "trim")
	for _, side in { -1, 1 } do
		local a, b = side * w, side * (w + 0.7)
		Kit.onFace(
			parent,
			frame,
			"DoorJamb",
			math.min(a, b),
			math.max(a, b),
			0,
			height,
			-0.1,
			0.3,
			"dressed",
			c.light,
			"trim"
		)
	end
	Kit.onFace(
		parent,
		frame,
		"DoorLintel",
		-w - 0.9,
		w + 0.9,
		height,
		height + 0.9,
		-0.1,
		0.34,
		"dressed",
		c.light,
		"trim"
	)
	Kit.onFace(
		parent,
		frame,
		"Drip",
		-w - 1.2,
		w + 1.2,
		height + 0.9,
		height + 1.15,
		-0.1,
		0.5,
		"dressed",
		c.light,
		"trim"
	)
	for _, y in { height * 0.2, height * 0.75 } do
		Kit.onFace(
			parent,
			frame,
			"DoorStrap",
			-w + 0.15,
			w - 0.5,
			y - 0.12,
			y + 0.12,
			-0.05,
			0.02,
			"iron",
			c.iron,
			"decor"
		)
		for k = 0, 3 do
			local x = -w + 0.6 + k * (width - 1.4) / 3
			Kit.onFace(
				parent,
				frame,
				"DoorStud",
				x - 0.08,
				x + 0.08,
				y - 0.08,
				y + 0.08,
				0.02,
				0.1,
				"iron",
				c.iron,
				"decor"
			)
		end
	end
	Kit.cylinder(
		parent,
		"DoorRing",
		v(0.08, 0.5, 0.5),
		frame * CFrame.new(w * 0.55, height * 0.48, -0.06) * CFrame.Angles(0, math.pi / 2, 0),
		"iron",
		c.iron,
		"decor"
	)
end

export type LightOptions = { range: number?, brightness: number?, shadows: boolean? }

-- A wrought-iron wall sconce holding a burning torch, with a warm light: a
-- thin back plate, a bracket of two round bars, an open basket of three prongs
-- under a ring, and a rag-wrapped torch. `mount` is on the face at the back
-- plate's centre, -Z pointing out.
function Kit.sconce(parent: Instance, mount: CFrame, options: LightOptions?)
	local opts: LightOptions = options or {}
	local c = Kit.colors
	local function at(x: number, y: number, out: number): Vector3
		return mount * v(x, y, -out)
	end
	Kit.onFace(parent, mount, "SconcePlate", -0.2, 0.2, -0.75, 0.6, 0, 0.08, "iron", c.iron, "decor")
	Kit.rod(parent, "SconceArm", at(0, -0.55, 0.05), at(0, 0.3, 0.86), 0.1, "iron", c.iron, true)
	Kit.rod(parent, "SconceArm", at(0, 0.38, 0.05), at(0, 0.38, 0.86), 0.1, "iron", c.iron, true)
	local ringY, out = 0.62, 0.92
	Kit.cylinder(parent, "SconceRing", v(0.07, 0.62, 0.62), Build.upright(at(0, ringY, out)), "iron", c.iron, "decor")
	local foot = at(0, 0.12, out)
	for k = 0, 2 do
		local angle = math.pi / 2 + k * 2 * math.pi / 3
		local rim = at(math.cos(angle) * 0.27, ringY, out + math.sin(angle) * 0.27)
		Kit.rod(parent, "SconceProng", rim, foot, 0.06, "iron", c.iron, true)
	end
	local tip = at(0, 1.45, 1.08)
	Kit.rod(parent, "Torch", foot, tip, 0.2, "bark", c.beam, true)
	Kit.cylinder(
		parent,
		"TorchHead",
		v(0.33, 0.31, 0.31),
		Build.upright(tip - v(0, 0.15, 0)),
		Enum.Material.Fabric,
		rgb(44, 34, 28),
		"decor"
	)
	-- Start the fire above the charred wrapping so the head does not
	-- silhouette against the centre of the flame.
	local ember = Kit.cylinder(
		parent,
		"Ember",
		v(0.08, 0.27, 0.27),
		Build.upright(tip + v(0, 0.05, 0)),
		Enum.Material.Neon,
		PropsKit.emberColor,
		"decor"
	)
	local fire = Instance.new("Fire")
	fire.Size = 1.15
	fire.Heat = 5
	fire.Color = rgb(235, 110, 32)
	fire.SecondaryColor = rgb(255, 176, 78)
	fire.Parent = ember
	local light = Instance.new("PointLight")
	light.Range = opts.range or 14
	local full = opts.brightness or 1.1
	light.Brightness = full * 0.38
	light:SetAttribute("FullLight", full)
	light:AddTag("RavenholdTorch")
	light.Color = rgb(255, 183, 112)
	light.Shadows = opts.shadows == true
	light.Parent = ember
end

---------------------------------------------------------------------------
-- Battlements.

-- Lays n merlons of width m with crenels of width m/2 evenly along a run of
-- `length`, choosing n so m is as close to `ideal` as it can be (the art
-- direction wants merlons 5-6 studs, crenels 2.5-3). Returns the centres
-- (from the run's start) and the width; no merlons if the run is too short.
function Kit.merlonLayout(length: number, ideal: number): ({ number }, number)
	if length < 2.5 then
		return {}, 0
	end
	local bestN, bestWidth = 1, length
	for n = 1, 60 do
		local width = length / (n + (n - 1) / 2)
		if math.abs(width - ideal) < math.abs(bestWidth - ideal) then
			bestN, bestWidth = n, width
		end
	end
	local centres: { number } = {}
	for i = 0, bestN - 1 do
		table.insert(centres, bestWidth / 2 + i * bestWidth * 1.5)
	end
	return centres, bestWidth
end

-- Crenel sills stand 3 studs above the walk behind them, low enough for a
-- knight's bow (arrows leave 1.5 above the root) to shoot down over them;
-- merlons rise 3.75 above the sill.
Kit.MERLON_HEIGHT = 3.75

export type BattlementOptions = {
	-- Merlons stand from `sill` (the coped top of the breastwork) up `height`
	-- (default MERLON_HEIGHT).
	sill: number,
	height: number?,
	width: number?,
	-- Arrow loops on the outer face of every other merlon.
	loops: boolean?,
}

-- A battlement along face f between a0 and a1, out0..out1 from the face:
-- the coping that is every crenel's sill, then merlons with capping stones.
-- The breastwork below the coping is built by the caller.
function Kit.battlement(
	parent: Instance,
	f: Face,
	a0: number,
	a1: number,
	out0: number,
	out1: number,
	opts: BattlementOptions
)
	local c = Kit.colors
	local sill = opts.sill
	local height = opts.height or Kit.MERLON_HEIGHT
	Kit.slab(parent, f, "Coping", a0, a1, sill - 0.3, sill, out0 - 0.15, out1 + 0.15, "dressed", c.light, "ledge")
	local centres, width = Kit.merlonLayout(a1 - a0, opts.width or 5.5)
	for i, centre in centres do
		local lo, hi = a0 + centre - width / 2, a0 + centre + width / 2
		Kit.slab(parent, f, "Merlon", lo, hi, sill, sill + height, out0, out1, "ashlar", c.stone)
		Kit.slab(
			parent,
			f,
			"MerlonCap",
			lo - 0.12,
			hi + 0.12,
			sill + height,
			sill + height + 0.3,
			out0 - 0.12,
			out1 + 0.12,
			"dressed",
			c.light,
			"trim"
		)
		if opts.loops and i % 2 == 0 and width > 3.5 then
			Kit.loop(parent, Kit.frame(f, a0 + centre, sill + height * 0.48, out1), height * 0.62)
		end
	end
end

-- A battlement round a drum: a coping ring on the breastwork's top at `sill`
-- (one stone per drum face), then `count` merlons of `width` from r0 to r1,
-- the first centred on `start`, with caps. Loops in those `looped` says;
-- `skip` leaves out coping stones and merlons. The coping's faces are centred
-- on `faceStart` (default `start`), to match the ring below.
function Kit.drumBattlement(
	parent: Instance,
	d: Drum,
	r0: number,
	r1: number,
	sill: number,
	count: number,
	width: number,
	height: number,
	start: number,
	looped: ((index: number, angle: number) -> boolean)?,
	skip: ((angle: number) -> boolean)?,
	faceStart: number?
)
	local c = Kit.colors
	for i = 0, d.sides - 1 do
		local angle = Kit.faceAngle(d, i, faceStart or start)
		if not (skip and skip(angle)) then
			Kit.drumFace(
				parent,
				d,
				angle,
				r0 - 0.15,
				r1 + 0.15,
				sill - 0.3,
				sill,
				"dressed",
				c.light,
				"ledge",
				"Coping"
			)
		end
	end
	for i = 0, count - 1 do
		local angle = start + i * 2 * math.pi / count
		if skip and skip(angle) then
			continue
		end
		local dir = Kit.dir(angle)
		local centre = v(d.x, sill + height / 2, d.z) + dir * ((r0 + r1) / 2)
		local frame = CFrame.lookAt(centre, centre + dir)
		Kit.block(parent, "Merlon", v(width, height, r1 - r0), frame, "ashlar", c.stone)
		Kit.block(
			parent,
			"MerlonCap",
			v(width + 0.24, 0.3, r1 - r0 + 0.24),
			frame * CFrame.new(0, height / 2 + 0.15, 0),
			"dressed",
			c.light,
			"trim"
		)
		if looped and looped(i, angle) then
			local face = v(d.x, sill + height * 0.48, d.z) + dir * r1
			Kit.loop(parent, CFrame.lookAt(face, face + dir), height * 0.62)
		end
	end
end

---------------------------------------------------------------------------
-- Arches. `frame` is on the face at the arch's springing line, centred on
-- the opening (-Z out of the face).

export type ArchOptions = {
	look: Look?,
	color: Color3?,
	kind: Kind?,
	-- Only stones whose index (from the springing, per side) passes are built.
	keep: ((index: number, count: number) -> boolean)?,
}

-- Voussoirs of a two-centred (pointed) arch: each side's arc has radius
-- `radius` and is centred `radius - half` beyond the opening's middle, so it
-- springs at `half` from the middle. `r0`..`r0 + depth` is the ring (r0
-- measured like radius, on the same centres), out0..out1 from the face.
function Kit.pointedArch(
	parent: Instance,
	frame: CFrame,
	half: number,
	radius: number,
	r0: number,
	depth: number,
	perSide: number,
	out0: number,
	out1: number,
	options: ArchOptions?
)
	local opts: ArchOptions = options or {}
	local offset = radius - half
	local mid = r0 + depth / 2
	local top = math.acos(math.clamp(offset / mid, -1, 1))
	local step = top / perSide
	local chord = 2 * (r0 + depth) * math.sin(step / 2) + 0.05
	for _, side in { 1, -1 } do
		local centre = frame * CFrame.new(-side * offset, 0, 0)
		for i = 0, perSide - 1 do
			if opts.keep and not opts.keep(i, perSide) then
				continue
			end
			local angle = step * (i + 0.5)
			local a = if side == 1 then angle else math.pi - angle
			local p = Vector3.new(math.cos(a) * mid, math.sin(a) * mid, -(out0 + out1) / 2)
			Kit.block(
				parent,
				"Voussoir",
				v(chord, depth, out1 - out0),
				centre * CFrame.new(p) * CFrame.Angles(0, 0, a - math.pi / 2),
				opts.look or "dressed",
				opts.color or Kit.colors.light,
				opts.kind or "trim"
			)
		end
	end
end

-- Half the width of a pointed arch's opening `rise` above its springing, for
-- the ring's inner (r = r0) or any other radius on the same centres.
function Kit.pointedHalf(half: number, radius: number, r: number, rise: number): number
	local offset = radius - half
	if rise >= r then
		return 0
	end
	return math.max(0, math.sqrt(r * r - rise * rise) - offset)
end

-- Voussoirs of a round or segmental arch on one centre, from angle a0 to a1
-- (radians from the frame's +X), between radius r0 and r0 + depth. `frame`
-- is on the face at the circle's centre.
function Kit.roundArch(
	parent: Instance,
	frame: CFrame,
	r0: number,
	depth: number,
	a0: number,
	a1: number,
	count: number,
	out0: number,
	out1: number,
	options: ArchOptions?
)
	local opts: ArchOptions = options or {}
	local step = (a1 - a0) / count
	local mid = r0 + depth / 2
	local chord = 2 * (r0 + depth) * math.sin(step / 2) + 0.05
	for i = 0, count - 1 do
		local a = a0 + step * (i + 0.5)
		local p = Vector3.new(math.cos(a) * mid, math.sin(a) * mid, -(out0 + out1) / 2)
		Kit.block(
			parent,
			"Voussoir",
			v(chord, depth, out1 - out0),
			frame * CFrame.new(p) * CFrame.Angles(0, 0, a - math.pi / 2),
			opts.look or "dressed",
			opts.color or Kit.colors.light,
			opts.kind or "trim"
		)
	end
end

---------------------------------------------------------------------------
-- Roofs.

-- One triangular roof face from the midpoint of its bottom edge (`base`, the
-- edge running along the unit vector `along`, `edge` long) up to `apex`. The
-- apex must lie square above the edge's midpoint (true for cones). Two wedges.
function Kit.facet(
	parent: Instance,
	base: Vector3,
	along: Vector3,
	edge: number,
	apex: Vector3,
	thickness: number,
	look: Look,
	color: Color3
)
	local rise = apex - base
	local slant = rise.Magnitude
	local frame = CFrame.fromMatrix(base, along, rise.Unit)
	for _, side in { -1, 1 } do
		Kit.wedge(
			parent,
			"Roof",
			v(thickness, slant, edge / 2),
			frame * CFrame.new(side * edge / 4, slant / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
			look,
			color,
			"trim"
		)
	end
end

-- A cone roof of `sides` faces whose eave circle (radius) is centred at `centre`.
function Kit.cone(
	parent: Instance,
	centre: Vector3,
	radius: number,
	height: number,
	sides: number,
	look: Look,
	color: Color3
)
	local apex = centre + v(0, height, 0)
	local half = math.pi / sides
	local apothem = radius * math.cos(half)
	-- A little wider than exact so neighbouring faces overlap at the hips.
	local edge = 2 * radius * math.sin(half) + 0.1
	for i = 0, sides - 1 do
		local angle = (i + 0.5) * 2 * half
		local d = v(math.cos(angle), 0, math.sin(angle))
		local t = v(-math.sin(angle), 0, math.cos(angle))
		Kit.facet(parent, centre + d * apothem, t, edge, apex, 0.5, look, color)
	end
end

return Kit
