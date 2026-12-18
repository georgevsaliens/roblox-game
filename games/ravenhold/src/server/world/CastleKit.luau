--!strict
-- Pieces the castle's walls, towers and gatehouse share (Walls and Gates only):
-- textured blocks, boxes on a wall face, corbels, battlements, arrow slits,
-- windows, torch sconces, moss and soot stains, ivy, and slate roofs.
--
-- A face frame is a CFrame on a wall face whose -Z (LookVector) points out of
-- the wall, X runs along the face and Y up. Kit.onFace places a box in such a
-- frame by its extent: x0..x1 along, y0..y1 up, out0..out1 studs out of the
-- face (negative is inside the wall).

local Build = require(script.Parent.Build)
local Surfaces = require(script.Parent.Surfaces)

local Kit = {}

local rgb = Build.rgb

-- Part colours multiply the surface textures, so they stay light and close to
-- neutral; the textures carry the detail.
Kit.colors = {
	ashlar = rgb(200, 193, 180),
	paleAshlar = rgb(216, 209, 194),
	rubble = rgb(170, 163, 151),
	flagstone = rgb(186, 180, 168),
	damp = rgb(122, 119, 108),
	dampLight = rgb(156, 151, 138),
	moss = rgb(104, 118, 74),
	ivy = rgb(50, 72, 38),
	soot = rgb(28, 25, 23),
	hole = rgb(17, 15, 14),
	splay = rgb(46, 42, 38),
	oak = rgb(196, 172, 144),
	darkOak = rgb(140, 116, 94),
	iron = rgb(170, 166, 160),
	slate = rgb(172, 172, 178),
	lead = rgb(96, 98, 102),
	glass = rgb(214, 132, 62),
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

-- Cuts a0..a1 into pieces between minLength and maxLength (the last one takes
-- what is left) and calls fn(from, to) for each.
function Kit.pieces(a0: number, a1: number, minLength: number, maxLength: number, fn: (number, number) -> ())
	local at = a0
	while at < a1 - 0.01 do
		local piece = Build.random:NextNumber(minLength, maxLength)
		if a1 - (at + piece) < minLength * 0.6 then
			piece = a1 - at
		end
		fn(at, at + piece)
		at += piece
	end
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
-- Stonework details.

-- A corbel: three stepped stones growing out of the face, the top one reaching
-- `reach`. `frame` is on the face at the corbel's top centre.
function Kit.corbel(parent: Instance, frame: CFrame, reach: number, width: number)
	local step = 0.55
	local color = Build.vary(Kit.colors.paleAshlar, 0.04)
	for k = 1, 3 do
		local top = -(3 - k) * step
		local half = width * (0.36 + 0.05 * k)
		Kit.onFace(parent, frame, "Corbel", -half, half, top - step, top, -0.2, reach * k / 3, "ashlar", color, "trim")
	end
end

export type MerlonOptions = {
	width: number?,
	gap: number?,
	height: number?,
	-- Arrow slits in every other merlon.
	slits: boolean?,
	-- Chance of a moss tuft on a merlon's top.
	moss: number?,
}

-- A battlement on a parapet top at yBase between a0 and a1 along face f: a
-- coping course, then merlons of varied height (some with a knocked corner,
-- the rest capped), occupying out0..out1 from the face.
function Kit.merlons(
	parent: Instance,
	f: Face,
	a0: number,
	a1: number,
	yBase: number,
	out0: number,
	out1: number,
	options: MerlonOptions?
)
	local opts: MerlonOptions = options or {}
	local width = opts.width or 2.8
	local gap = opts.gap or 2
	local baseHeight = opts.height or 3.5
	local depth = out1 - out0
	local length = a1 - a0
	local c = Kit.colors
	-- The coping the merlons stand on, also the sill of every gap.
	Kit.pieces(a0, a1, 4, 7, function(p0: number, p1: number)
		Kit.slab(
			parent,
			f,
			"Coping",
			p0,
			p1,
			yBase,
			yBase + 0.3,
			out0 - 0.15,
			out1 + 0.15,
			"ashlar",
			Build.vary(c.paleAshlar, 0.04),
			"ledge"
		)
	end)
	if length < width then
		return
	end
	local count = math.max(1, math.floor((length + gap) / (width + gap)))
	local spacing = if count > 1 then (length - count * width) / (count - 1) else 0
	for i = 0, count - 1 do
		local centre = if count > 1 then a0 + width / 2 + i * (width + spacing) else (a0 + a1) / 2
		local lo, hi = centre - width / 2, centre + width / 2
		local h = baseHeight + Build.random:NextNumber(-0.35, 0.35)
		local color = Build.vary(c.ashlar, 0.05)
		local top = yBase + h
		if Build.random:NextNumber() < 0.25 then
			-- A knocked corner: one end stands lower and has no cap.
			local broken = width * Build.random:NextNumber(0.25, 0.4)
			local drop = Build.random:NextNumber(0.5, 1.1)
			local cut = if Build.random:NextNumber() < 0.5 then lo + broken else hi - broken
			local lowFirst = cut < centre
			Kit.slab(
				parent,
				f,
				"Merlon",
				if lowFirst then cut else lo,
				if lowFirst then hi else cut,
				yBase,
				top,
				out0,
				out1,
				"ashlar",
				color
			)
			Kit.slab(
				parent,
				f,
				"Merlon",
				if lowFirst then lo else cut,
				if lowFirst then cut else hi,
				yBase,
				top - drop,
				out0,
				out1,
				"ashlar",
				color
			)
		else
			Kit.slab(parent, f, "Merlon", lo, hi, yBase, top, out0, out1, "ashlar", color)
			Kit.slab(
				parent,
				f,
				"MerlonCap",
				lo - 0.12,
				hi + 0.12,
				top,
				top + 0.3,
				out0 - 0.12,
				out1 + 0.12,
				"ashlar",
				Build.vary(c.paleAshlar, 0.04),
				"trim"
			)
			top += 0.3
		end
		if opts.slits and i % 2 == 1 and h > 3 then
			Kit.slab(
				parent,
				f,
				"ArrowSlit",
				centre - 0.18,
				centre + 0.18,
				yBase + 0.7,
				yBase + h - 0.7,
				out1,
				out1 + 0.05,
				nil,
				c.hole,
				"decor"
			)
			Kit.slab(
				parent,
				f,
				"SlitSplay",
				centre - 0.45,
				centre + 0.45,
				yBase + 0.5,
				yBase + h - 0.55,
				out0 - 0.05,
				out0,
				nil,
				c.splay,
				"decor"
			)
		end
		if Build.random:NextNumber() < (opts.moss or 0) then
			local tuft = width * Build.random:NextNumber(0.2, 0.35)
			local at = centre + Build.random:NextNumber(-0.3, 0.3)
			Kit.slab(
				parent,
				f,
				"Moss",
				at - tuft,
				at + tuft,
				top,
				top + 0.16,
				out0 + depth * 0.2,
				out1 - depth * 0.15,
				Enum.Material.LeafyGrass,
				Build.vary(c.ivy, 0.15),
				"decor"
			)
		end
	end
end

-- An arrow slit with a stone surround. `frame` is on the face at its centre.
function Kit.slit(parent: Instance, frame: CFrame, height: number)
	local c = Kit.colors
	local stone = Build.vary(c.paleAshlar, 0.04)
	local h = height / 2
	Kit.onFace(parent, frame, "ArrowSlit", -0.18, 0.18, -h, h, 0, 0.06, nil, c.hole, "decor")
	Kit.onFace(parent, frame, "SlitJamb", -0.6, -0.18, -h - 0.25, h + 0.25, -0.1, 0.26, "ashlar", stone, "decor")
	Kit.onFace(parent, frame, "SlitJamb", 0.18, 0.6, -h - 0.25, h + 0.25, -0.1, 0.26, "ashlar", stone, "decor")
	Kit.onFace(parent, frame, "SlitHead", -0.6, 0.6, h, h + 0.42, -0.1, 0.3, "ashlar", stone, "decor")
	Kit.onFace(parent, frame, "SlitSill", -0.65, 0.65, -h - 0.36, -h, -0.1, 0.38, "ashlar", stone, "decor")
end

-- A cross-shaped crossbow loop on a dressed panel. `frame` is at its centre.
function Kit.crossSlit(parent: Instance, frame: CFrame, height: number)
	local c = Kit.colors
	local h = height / 2
	Kit.onFace(
		parent,
		frame,
		"LoopPanel",
		-0.95,
		0.95,
		-h - 0.4,
		h + 0.4,
		-0.1,
		0.12,
		"ashlar",
		Build.vary(c.paleAshlar, 0.04),
		"decor"
	)
	Kit.onFace(parent, frame, "ArrowSlit", -0.18, 0.18, -h, h, 0.12, 0.17, nil, c.hole, "decor")
	Kit.onFace(parent, frame, "ArrowSlit", -0.75, 0.75, h * 0.2, h * 0.2 + 0.32, 0.12, 0.17, nil, c.hole, "decor")
	for _, y in { -h, h } do
		Kit.onFace(parent, frame, "Oillet", -0.3, 0.3, y - 0.3, y + 0.3, 0.12, 0.17, nil, c.hole, "decor")
	end
end

-- A window with a deep stone reveal, a sill and an iron bar; glowing warm
-- (with a soft light) when lit. `frame` is on the face at the opening's centre.
function Kit.window(parent: Instance, frame: CFrame, width: number, height: number, lit: boolean)
	local c = Kit.colors
	local w, h = width / 2, height / 2
	local stone = Build.vary(c.paleAshlar, 0.04)
	local glass = Kit.onFace(
		parent,
		frame,
		"Window",
		-w,
		w,
		-h,
		h,
		0,
		0.06,
		if lit then Enum.Material.Neon else nil,
		if lit then c.glass else c.hole,
		"decor"
	)
	if lit then
		glass.Transparency = 0.15
		local light = Instance.new("PointLight")
		light.Range = 10
		light.Brightness = 0.7
		light.Color = c.fireLight
		light.Shadows = false
		light.Parent = glass
	end
	Kit.onFace(parent, frame, "WindowBar", -0.07, 0.07, -h, h, 0.06, 0.16, "iron", c.iron, "decor")
	Kit.onFace(parent, frame, "WindowBar", -w, w, -0.07, 0.07, 0.06, 0.16, "iron", c.iron, "decor")
	Kit.onFace(parent, frame, "Reveal", -w - 0.55, -w, -h, h + 0.1, -0.1, 0.55, "ashlar", stone, "trim")
	Kit.onFace(parent, frame, "Reveal", w, w + 0.55, -h, h + 0.1, -0.1, 0.55, "ashlar", stone, "trim")
	Kit.onFace(parent, frame, "Sill", -w - 0.75, w + 0.75, -h - 0.4, -h, -0.1, 0.8, "ashlar", stone, "trim")
	Kit.onFace(parent, frame, "Lintel", -w - 0.65, w + 0.65, h + 0.1, h + 0.7, -0.1, 0.62, "ashlar", stone, "trim")
end

export type LightOptions = { range: number?, brightness: number?, shadows: boolean? }

-- A wrought-iron wall sconce holding a burning torch, with a warm light.
-- `mount` is on the face at the back plate's centre, -Z pointing out.
function Kit.sconce(parent: Instance, mount: CFrame, options: LightOptions?)
	local opts: LightOptions = options or {}
	local c = Kit.colors
	Kit.onFace(parent, mount, "SconcePlate", -0.3, 0.3, -0.6, 0.6, 0, 0.14, "iron", c.iron, "decor")
	Kit.rod(
		parent,
		"SconceArm",
		mount:PointToWorldSpace(v(0, -0.45, -0.1)),
		mount:PointToWorldSpace(v(0, 0.2, -0.85)),
		0.14,
		"iron",
		c.iron
	)
	Kit.rod(
		parent,
		"SconceArm",
		mount:PointToWorldSpace(v(0, 0.4, -0.1)),
		mount:PointToWorldSpace(v(0, 0.3, -0.85)),
		0.1,
		"iron",
		c.iron
	)
	local cup = mount:PointToWorldSpace(v(0, 0.4, -0.92))
	Kit.cylinder(parent, "SconceCup", v(0.5, 0.55, 0.55), Build.upright(cup), "iron", c.iron, "decor")
	local tip = mount:PointToWorldSpace(v(0, 1.45, -1.08))
	Kit.rod(parent, "Torch", cup - v(0, 0.3, 0), tip, 0.22, "bark", c.darkOak, true)
	local head = Kit.block(
		parent,
		"TorchHead",
		v(0.42, 0.55, 0.42),
		CFrame.new(tip),
		Enum.Material.Fabric,
		rgb(44, 34, 28),
		"decor"
	)
	local core = Kit.block(
		parent,
		"Flame",
		v(0.24, 0.5, 0.24),
		CFrame.new(tip + v(0, 0.45, 0)),
		Enum.Material.Neon,
		c.flame,
		"decor"
	)
	core.Transparency = 0.25
	local fire = Instance.new("Fire")
	fire.Size = 1.7
	fire.Heat = 4
	fire.Color = rgb(255, 128, 40)
	fire.SecondaryColor = rgb(255, 60, 10)
	fire.Parent = head
	local light = Instance.new("PointLight")
	light.Range = opts.range or 16
	light.Brightness = opts.brightness or 1.4
	light.Color = c.fireLight
	light.Shadows = opts.shadows == true
	light.Parent = head
end

---------------------------------------------------------------------------
-- Weathering and plants.

-- A moss and damp streak running down a face from its top. `frame` is on the
-- face at the streak's top centre.
function Kit.streak(parent: Instance, frame: CFrame, length: number, width: number)
	local c = Kit.colors
	local w = width / 2
	local color = Build.vary(c.moss, 0.1)
	Kit.onFace(parent, frame, "MossStreak", -w, w, -length, 0, 0, 0.12, "rock", color, "decor")
	local tail = length * Build.random:NextNumber(0.35, 0.8)
	local x = Build.random:NextNumber(-w * 0.4, w * 0.4)
	Kit.onFace(
		parent,
		frame,
		"MossStreak",
		x - w * 0.35,
		x + w * 0.35,
		-length - tail,
		-length + 0.3,
		0,
		0.08,
		"rock",
		Build.vary(color, 0.06),
		"decor"
	)
	Kit.onFace(
		parent,
		frame,
		"MossStreak",
		-w * 1.5,
		w * 1.5,
		-0.9,
		0,
		0,
		0.16,
		"rock",
		Build.vary(color, 0.06),
		"decor"
	)
end

-- Soot above a torch or window. `frame` is on the face at its bottom centre.
function Kit.soot(parent: Instance, frame: CFrame, width: number, height: number)
	local c = Kit.colors
	local w = width / 2
	local outer = Kit.onFace(parent, frame, "Soot", -w, w, 0, height, 0, 0.09, nil, c.soot, "decor")
	outer.Transparency = 0.55
	local inner =
		Kit.onFace(parent, frame, "Soot", -w * 0.5, w * 0.5, 0.2, height * 0.75, 0, 0.13, nil, c.soot, "decor")
	inner.Transparency = 0.4
end

-- A battered (sloping) rubble plinth along a face's foot, from below the
-- ground up to `top`, `depth` deep at the ground, with a course on top.
function Kit.plinth(parent: Instance, f: Face, a0: number, a1: number, top: number, depth: number)
	local height = top + 1
	Kit.pieces(a0, a1, 8, 13, function(p0, p1)
		local frame = Kit.frame(f, (p0 + p1) / 2, -1 + height / 2, depth / 2)
		Kit.wedge(parent, "Plinth", v(p1 - p0, height, depth), frame, "rubble", Build.vary(Kit.colors.rubble, 0.05))
		Kit.slab(
			parent,
			f,
			"PlinthCourse",
			p0,
			p1,
			top,
			top + 0.45,
			-0.1,
			0.32,
			"ashlar",
			Build.vary(Kit.colors.paleAshlar, 0.04),
			"trim"
		)
	end)
end

-- A darker damp band rising from y0 along a face, its top edge ragged.
function Kit.damp(parent: Instance, f: Face, a0: number, a1: number, y0: number)
	Kit.pieces(a0, a1, 6, 12, function(p0, p1)
		local top = y0 + Build.random:NextNumber(1.4, 2.4)
		Kit.slab(parent, f, "Damp", p0, p1, y0, top, 0, 0.05, "ashlar", Build.vary(Kit.colors.damp, 0.05), "decor")
		local fade = top + Build.random:NextNumber(0.8, 1.6)
		Kit.slab(
			parent,
			f,
			"Damp",
			p0,
			p1,
			top,
			fade,
			0,
			0.04,
			"ashlar",
			Build.vary(Kit.colors.dampLight, 0.04),
			"decor"
		)
	end)
end

-- A moulded string course along a face from y: a broad band over a fillet.
function Kit.stringCourse(parent: Instance, f: Face, a0: number, a1: number, y: number)
	Kit.pieces(a0, a1, 5, 9, function(p0, p1)
		local color = Build.vary(Kit.colors.paleAshlar, 0.04)
		Kit.slab(parent, f, "StringCourse", p0, p1, y + 0.3, y + 0.8, -0.1, 0.38, "ashlar", color, "trim")
		Kit.slab(parent, f, "StringCourse", p0, p1, y, y + 0.3, -0.1, 0.22, "ashlar", color, "trim")
	end)
end

-- Uneven masonry: a wavering levelling course and stones standing a little proud.
function Kit.stones(parent: Instance, f: Face, a0: number, a1: number, y0: number, y1: number)
	if a1 - a0 < 4 then
		return
	end
	local line = Build.random:NextNumber(10.5, 11.5)
	Kit.pieces(a0, a1, 7, 14, function(p0, p1)
		local y = line + Build.random:NextNumber(-0.25, 0.25)
		Kit.slab(
			parent,
			f,
			"Course",
			p0,
			p1,
			y,
			y + 0.22,
			0,
			0.07,
			"ashlar",
			Build.vary(Kit.colors.paleAshlar, 0.03),
			"decor"
		)
	end)
	for _ = 1, math.floor((a1 - a0) / 3.5) do
		local along = Build.random:NextNumber(a0 + 1.5, a1 - 1.5)
		local y = Build.random:NextNumber(y0, y1)
		local w = Build.random:NextNumber(1.6, 2.6)
		Kit.slab(
			parent,
			f,
			"Stone",
			along - w / 2,
			along + w / 2,
			y,
			y + Build.random:NextNumber(0.85, 1.15),
			0,
			Build.random:NextNumber(0.1, 0.2),
			"ashlar",
			Build.vary(Kit.colors.ashlar, 0.08),
			"decor"
		)
	end
end

-- Putlog holes left by the builders' scaffolding, in two rows.
function Kit.putlogs(parent: Instance, f: Face, a0: number, a1: number)
	for _, y in { 8.2, 14.4 } do
		local along = a0 + Build.random:NextNumber(2, 5)
		while along < a1 - 1 do
			if Build.random:NextNumber() < 0.7 then
				Kit.slab(
					parent,
					f,
					"Putlog",
					along - 0.3,
					along + 0.3,
					y,
					y + 0.6,
					0,
					0.09,
					nil,
					Kit.colors.hole,
					"decor"
				)
			end
			along += Build.random:NextNumber(5.5, 7)
		end
	end
end

-- Ivy climbing a face: a few woody stems and a leafy mass that widens and
-- thins out toward its top. `frame` is on the face at the foot's centre.
function Kit.ivy(parent: Instance, frame: CFrame, height: number, width: number)
	local c = Kit.colors
	for _ = 1, 3 do
		local x = Build.random:NextNumber(-width * 0.2, width * 0.2)
		local y = 0
		for _ = 1, 3 do
			local nx = x + Build.random:NextNumber(-width * 0.25, width * 0.25)
			local ny = y + height * Build.random:NextNumber(0.22, 0.32)
			Kit.rod(
				parent,
				"IvyStem",
				frame:PointToWorldSpace(v(x, y, -0.15)),
				frame:PointToWorldSpace(v(nx, ny, -0.15)),
				0.16,
				"bark",
				c.darkOak,
				true
			)
			x, y = nx, ny
		end
	end
	local leaves = math.floor(height * width * 0.85)
	for _ = 1, leaves do
		local t = Build.random:NextNumber() ^ 0.85
		local half = width / 2 * (0.4 + 0.6 * t)
		local x = Build.random:NextNumber(-half, half)
		local y = t * height
		-- Thin the ragged top edge.
		if t > 0.85 and Build.random:NextNumber() < 0.5 then
			continue
		end
		local s = Build.random:NextNumber(0.7, 1.5)
		local cf = frame
			* CFrame.new(x, y, -Build.random:NextNumber(0.12, 0.42))
			* CFrame.Angles(
				Build.random:NextNumber(-0.5, 0.5),
				Build.random:NextNumber(-0.5, 0.5),
				Build.random:NextNumber(0, math.pi)
			)
		Kit.block(
			parent,
			"IvyLeaf",
			v(s, s * 0.8, 0.12),
			cf,
			Enum.Material.LeafyGrass,
			Build.vary(c.ivy, 0.15),
			"decor"
		)
	end
end

---------------------------------------------------------------------------
-- Roofs.

-- One triangular roof face from the midpoint of its bottom edge (`base`, the
-- edge running along the unit vector `along`, `edge` long) up to `apex`. The
-- apex must lie square above the edge's midpoint (true for cones and
-- pyramids). Two wedges, as in Build.gable.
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
			Build.vary(color, 0.03),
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

-- A four-sided pyramid roof over a sizeX by sizeZ eave rectangle centred at
-- `centre`, with lead-covered hips.
function Kit.pyramid(
	parent: Instance,
	centre: Vector3,
	sizeX: number,
	sizeZ: number,
	height: number,
	look: Look,
	color: Color3
)
	local apex = centre + v(0, height, 0)
	for _, side in { -1, 1 } do
		Kit.facet(parent, centre + v(0, 0, side * sizeZ / 2), Vector3.xAxis, sizeX + 0.1, apex, 0.5, look, color)
		Kit.facet(parent, centre + v(side * sizeX / 2, 0, 0), Vector3.zAxis, sizeZ + 0.1, apex, 0.5, look, color)
	end
	for _, corner in { v(-1, 0, -1), v(1, 0, -1), v(-1, 0, 1), v(1, 0, 1) } do
		local at = centre + v(corner.X * sizeX / 2, 0.2, corner.Z * sizeZ / 2)
		Kit.rod(parent, "RoofHip", at, apex + v(0, 0.2, 0), 0.4, "iron", Kit.colors.lead)
	end
end

return Kit
