--!strict
-- Town square, the centre of the island. Footprint: x -50..50, z -50..50.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).
--
-- Layout: a round paved plaza (radius 32) with a fountain in the middle and the
-- six spawn pads on a ring at radius 22. Seven little buildings stand around it:
-- cafe (enterable), town hall with a clock tower, bakery (flat roof you can reach
-- with the launch pad), market stalls, two-storey house, toy shop, ice cream kiosk.
-- Roads (|x| < 5 or |z| < 5) stay free of props.

local Build = require(script.Parent.Parent.Build)

local C = Build.COLORS
local M = Enum.Material

type Ctx = { parent: Instance, root: CFrame }

type Opening = {
	kind: "window" | "door" | "gap",
	at: number, -- centre, along the wall, from the wall's middle
	width: number,
	bottom: number,
	top: number,
	closed: boolean?, -- door only: fill it with a door panel
	panel: Color3?,
	shutters: Color3?,
	flowers: boolean?,
}

type WallOpts = {
	height: number,
	thickness: number,
	color: Color3,
	material: Enum.Material,
	trim: Color3,
	openings: { Opening },
	y0: number?,
	outward: number?,
}

type Sides = { front: { Opening }, back: { Opening }, left: { Opening }, right: { Opening } }

local PAVEMENT = Color3.fromRGB(214, 206, 190)
local COBBLE = Color3.fromRGB(226, 218, 200)
local TERRACOTTA = Color3.fromRGB(226, 150, 110)
local SLATE_BLUE = Color3.fromRGB(70, 110, 190)
local BRICK = Color3.fromRGB(190, 90, 70)
local FLOWERS = {
	C.red,
	C.yellow,
	C.pink,
	C.white,
	C.orange,
	C.purple,
}
local BUNTING = { C.red, C.yellow, C.blue, C.lime, C.pink, C.orange }

local LAMP_ANGLES = { 22.5, 67.5, 112.5, 157.5, 202.5, 247.5, 292.5, 337.5 }
local LAMP_RADIUS = 30.8
local PLAZA_RADIUS = 32

local Town = {}

----------------------------------------------------------------------------
-- Small drawing helpers. Every helper works in a local frame (`Ctx.root`) so a
-- building can be described once and turned to face the plaza.
----------------------------------------------------------------------------

local function sub(c: Ctx, offset: CFrame): Ctx
	return { parent = c.parent, root = c.root * offset }
end

local function placeAt(area: Instance, name: string, x: number, z: number, faceX: number, faceZ: number): Ctx
	return {
		parent = Build.model(name, area),
		root = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(faceX, 0, faceZ)),
	}
end

-- Box standing on y (its bottom), centred at x, z.
local function box(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.block(c.parent, c.root * CFrame.new(x, y + sy / 2, z), Vector3.new(sx, sy, sz), color, material)
end

-- Upright cylinder standing on y.
local function cyl(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.cylinder(c.parent, c.root * CFrame.new(x, y + height / 2, z), height, diameter, color, material)
end

-- Ball centred at y.
local function ball(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.ball(c.parent, c.root:PointToWorldSpace(Vector3.new(x, y, z)), diameter, color, material)
end

-- Wedge standing on y; the low edge faces local -Z (see Build.wedge).
local function wedge(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	size: Vector3,
	color: Color3,
	material: Enum.Material?,
	yawDegrees: number?
): WedgePart
	local cframe = c.root * CFrame.new(x, y + size.Y / 2, z) * CFrame.Angles(0, math.rad(yawDegrees or 0), 0)
	return Build.wedge(c.parent, cframe, size, color, material)
end

-- Tiny details cast no shadow and never block anyone.
local function ghost<T>(part: T & BasePart): T
	part.CastShadow = false
	part.CanCollide = false
	return part
end

local function glassy(part: BasePart, transparency: number)
	part.Transparency = transparency
	part.CastShadow = false
end

local function label(part: BasePart, text: string, color: Color3, face: Enum.NormalId)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	local across = if face == Enum.NormalId.Front or face == Enum.NormalId.Back then part.Size.X else part.Size.Z
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(across * 40, part.Size.Y * 40)
	gui.Parent = part
	local text_ = Instance.new("TextLabel")
	text_.Size = UDim2.fromScale(1, 1)
	text_.BackgroundTransparency = 1
	text_.Text = text
	text_.TextColor3 = color
	text_.TextScaled = true
	text_.Font = Enum.Font.FredokaOne
	text_.Parent = gui
end

-- A board with fixed text on its front (local -Z) face.
local function sign(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	text: string,
	bg: Color3,
	fg: Color3
): Part
	local board = box(c, x, y, z, w, h, 0.4, bg)
	label(board, text, fg, Enum.NormalId.Front)
	return board
end

local function pointLight(part: BasePart, range: number, brightness: number, color: Color3)
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Parent = part
end

----------------------------------------------------------------------------
-- Walls with doors and windows
----------------------------------------------------------------------------

local function decorate(wc: Ctx, op: Opening, o: WallOpts, out: number, solid: boolean)
	local t = o.thickness
	local w = op.width
	local h = op.top - op.bottom
	local at = op.at
	if op.kind == "window" then
		local zf = out * (t / 2 + 0.15)
		if solid then
			glassy(box(wc, at, op.bottom, out * (t / 2 + 0.02), w, h, 0.2, Color3.fromRGB(80, 120, 180)), 0.1)
		else
			glassy(box(wc, at, op.bottom, 0, w, h, 0.2, C.glass), 0.5)
		end
		-- Frame, mullions and sill.
		box(wc, at, op.top, zf, w + 1.2, 0.6, 0.5, o.trim)
		box(wc, at - w / 2 - 0.25, op.bottom, zf, 0.5, h, 0.5, o.trim)
		box(wc, at + w / 2 + 0.25, op.bottom, zf, 0.5, h, 0.5, o.trim)
		box(wc, at, op.bottom - 0.4, out * (t / 2 + 0.3), w + 1.2, 0.4, 0.9, o.trim)
		box(wc, at, op.bottom, out * (t / 2 + 0.1), 0.25, h, 0.3, o.trim)
		box(wc, at, op.bottom + h / 2 - 0.12, out * (t / 2 + 0.1), w, 0.25, 0.3, o.trim)
		if op.shutters then
			local color = op.shutters
			box(wc, at - w / 2 - 1.05, op.bottom, zf, 1.1, h, 0.35, color)
			box(wc, at + w / 2 + 1.05, op.bottom, zf, 1.1, h, 0.35, color)
		end
		if op.flowers then
			local zb = out * (t / 2 + 0.5)
			box(wc, at, op.bottom - 1.9, zb, w + 0.6, 0.9, 1.1, C.woodDark, M.Wood)
			ghost(box(wc, at, op.bottom - 1.0, zb, w + 0.4, 0.3, 0.9, C.leaf))
			local n = math.max(3, math.floor(w))
			for i = 1, n do
				local fx = at - w / 2 + (i - 0.5) * w / n
				ghost(ball(wc, fx, op.bottom - 0.6 + (i % 2) * 0.15, zb, 0.8, FLOWERS[(i % #FLOWERS) + 1]))
			end
		end
	elseif op.kind == "gap" then
		-- An open hatch (serving window): frame only.
		local zf = out * (t / 2 + 0.15)
		box(wc, at, op.top, zf, w + 1.2, 0.6, 0.5, o.trim)
		box(wc, at - w / 2 - 0.25, op.bottom, zf, 0.5, h, 0.5, o.trim)
		box(wc, at + w / 2 + 0.25, op.bottom, zf, 0.5, h, 0.5, o.trim)
	elseif op.kind == "door" then
		local zf = out * (t / 2 + 0.2)
		box(wc, at - w / 2 - 0.3, op.bottom, zf, 0.6, h, 0.6, o.trim)
		box(wc, at + w / 2 + 0.3, op.bottom, zf, 0.6, h, 0.6, o.trim)
		box(wc, at, op.top, zf, w + 1.6, 0.7, 0.7, o.trim)
		if op.closed then
			box(wc, at, op.bottom, 0, w, h, 0.4, op.panel or C.woodDark, M.WoodPlanks)
			glassy(box(wc, at, op.bottom + h * 0.55, out * 0.02, w * 0.5, h * 0.25, 0.5, C.glass), 0.4)
			ghost(ball(wc, at + w / 2 - 0.8, op.bottom + h * 0.4, out * 0.35, 0.5, C.yellow))
		end
	end
end

-- One wall from (x0, z0) to (x1, z1) in the local frame: solid pieces between
-- the openings, plus whatever decorate() adds for each opening.
local function wall(c: Ctx, x0: number, z0: number, x1: number, z1: number, o: WallOpts, solid: boolean?)
	local dx, dz = x1 - x0, z1 - z0
	local length = math.sqrt(dx * dx + dz * dz)
	local theta = math.atan2(-dz, dx)
	local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
	local out = o.outward or (if math.sin(theta) * mx + math.cos(theta) * mz >= 0 then 1 else -1)
	local wc = sub(c, CFrame.new(mx, o.y0 or 0, mz) * CFrame.Angles(0, theta, 0))
	local t = o.thickness
	local sorted = table.clone(o.openings)
	table.sort(sorted, function(a: Opening, b: Opening)
		return a.at < b.at
	end)
	local function slab(a: number, b: number, y: number, h: number)
		if b - a > 0.05 and h > 0.05 then
			box(wc, (a + b) / 2, y, 0, b - a, h, t, o.color, o.material)
		end
	end
	local cursor = -length / 2
	for _, op in sorted do
		local left, right = op.at - op.width / 2, op.at + op.width / 2
		slab(cursor, left, 0, o.height)
		slab(left, right, 0, op.bottom)
		slab(left, right, op.top, o.height - op.top)
		cursor = right
		decorate(wc, op, o, out, solid == true)
	end
	slab(cursor, length / 2, 0, o.height)
end

-- Four walls, corner posts and a cornice that doubles as the ceiling.
local function shell(
	c: Ctx,
	w: number,
	d: number,
	h: number,
	color: Color3,
	material: Enum.Material,
	trim: Color3,
	sides: Sides,
	y0: number?
)
	local t = 1
	local base = y0 or 0
	local function opts(openings: { Opening }): WallOpts
		return {
			height = h,
			thickness = t,
			color = color,
			material = material,
			trim = trim,
			openings = openings,
			y0 = y0,
		}
	end
	wall(c, -w / 2, -d / 2 + t / 2, w / 2, -d / 2 + t / 2, opts(sides.front))
	wall(c, -w / 2, d / 2 - t / 2, w / 2, d / 2 - t / 2, opts(sides.back))
	wall(c, -(w / 2 - t / 2), -d / 2 + t, -(w / 2 - t / 2), d / 2 - t, opts(sides.left))
	wall(c, w / 2 - t / 2, -d / 2 + t, w / 2 - t / 2, d / 2 - t, opts(sides.right))
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			box(c, sx * (w / 2 - 0.4), base, sz * (d / 2 - 0.4), 1.2, h, 1.2, trim)
		end
	end
	box(c, 0, base + h - 0.7, 0, w + 0.8, 0.7, d + 0.8, trim)
end

-- Gable roof, ridge along local X, with overhang and fascia boards.
local function gableRoof(
	c: Ctx,
	w: number,
	d: number,
	y: number,
	rise: number,
	overhang: number,
	color: Color3,
	material: Enum.Material,
	trim: Color3
)
	local halfD = d / 2 + overhang
	local size = Vector3.new(w + 2 * overhang, rise, halfD)
	Build.wedge(c.parent, c.root * CFrame.new(0, y + rise / 2, -halfD / 2), size, color, material)
	Build.wedge(
		c.parent,
		c.root * CFrame.new(0, y + rise / 2, halfD / 2) * CFrame.Angles(0, math.pi, 0),
		size,
		color,
		material
	)
	box(c, 0, y + rise - 0.2, 0, w + 2 * overhang + 0.4, 0.5, 0.9, trim)
	box(c, 0, y, -halfD, w + 2 * overhang, 0.5, 0.35, trim)
	box(c, 0, y, halfD, w + 2 * overhang, 0.5, 0.35, trim)
end

-- Height of the roof surface above the ground at local z.
local function roofHeight(y: number, rise: number, d: number, overhang: number, z: number): number
	return y + rise * (1 - math.abs(z) / (d / 2 + overhang))
end

local function chimney(c: Ctx, x: number, z: number, roofY: number, rise: number, d: number, overhang: number)
	local bottom = roofHeight(roofY, rise, d, overhang, z) - 0.8
	local top = roofY + rise + 2.2
	box(c, x, bottom, z, 1.8, top - bottom, 1.8, BRICK, M.Brick)
	box(c, x, top, z, 2.4, 0.4, 2.4, C.stoneDark)
	box(c, x, top - 1.6, z, 2.1, 0.3, 2.1, C.stoneDark)
end

-- A striped awning over a window or counter: strips of colour sloping down to the front.
local function awning(c: Ctx, x: number, y: number, z: number, width: number, depth: number, a: Color3, b: Color3)
	local strips = math.max(2, math.floor(width / 1.3))
	local sw = width / strips
	for i = 1, strips do
		local color = if i % 2 == 1 then a else b
		local sx = x - width / 2 + (i - 0.5) * sw
		wedge(c, sx, y, z - depth / 2, Vector3.new(sw, 1.5, depth), color, M.Fabric)
		box(c, sx, y - 0.7, z - depth, sw, 0.8, 0.2, color, M.Fabric)
	end
end

----------------------------------------------------------------------------
-- Street furniture (placed straight into the world frame)
----------------------------------------------------------------------------

local function lamp(c: Ctx, x: number, z: number)
	cyl(c, x, 0, z, 0.8, 2.0, C.black)
	cyl(c, x, 0.8, z, 8.2, 0.6, C.black)
	cyl(c, x, 4.2, z, 0.5, 1.0, C.stoneDark)
	local head = ball(c, x, 9.6, z, 1.8, Color3.fromRGB(255, 236, 160), M.Neon)
	head.CastShadow = false
	cyl(c, x, 10.3, z, 0.4, 2.3, C.black)
	pointLight(head, 20, 0.9, Color3.fromRGB(255, 220, 150))
end

local function bench(c: Ctx, x: number, z: number, faceX: number, faceZ: number)
	local b: Ctx = { parent = c.parent, root = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(faceX, 0, faceZ)) }
	for i = 0, 2 do
		box(b, 0, 1.5, -0.55 + i * 0.55, 4.6, 0.25, 0.45, C.wood, M.WoodPlanks)
	end
	for i = 0, 1 do
		box(b, 0, 2.3 + i * 0.6, 0.9, 4.6, 0.4, 0.2, C.wood, M.WoodPlanks)
	end
	for _, sx in { -2.1, 2.1 } do
		box(b, sx, 0, 0, 0.35, 1.5, 1.8, C.black)
		box(b, sx, 1.5, 0.9, 0.35, 1.9, 0.3, C.black)
		box(b, sx, 2.4, -0.3, 0.35, 0.25, 1.5, C.black)
	end
end

local function bin(c: Ctx, x: number, z: number, color: Color3)
	cyl(c, x, 0, z, 2.4, 1.8, color)
	cyl(c, x, 2.4, z, 0.3, 2.0, C.stoneDark)
	cyl(c, x, 0.6, z, 0.25, 1.9, C.black)
end

local function crate(c: Ctx, x: number, y: number, z: number, yaw: number, size: number?)
	local s = size or 2
	local k = sub(c, CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0))
	box(k, 0, 0, 0, s, s, s, C.wood, M.Wood)
	box(k, 0, 0, -s / 2, s + 0.1, 0.3, 0.2, C.woodDark, M.Wood)
	box(k, 0, s - 0.3, -s / 2, s + 0.1, 0.3, 0.2, C.woodDark, M.Wood)
	box(k, 0, 0, -s / 2, 0.3, s, 0.25, C.woodDark, M.Wood)
end

local function barrel(c: Ctx, x: number, z: number)
	cyl(c, x, 0, z, 2.6, 2.0, C.woodDark, M.Wood)
	cyl(c, x, 0.5, z, 0.25, 2.1, C.black)
	cyl(c, x, 1.9, z, 0.25, 2.1, C.black)
	cyl(c, x, 2.6, z, 0.2, 1.7, C.woodLight, M.Wood)
end

local function planter(c: Ctx, x: number, z: number, flowerA: Color3, flowerB: Color3)
	cyl(c, x, 0, z, 1.4, 3.2, C.stone)
	cyl(c, x, 1.4, z, 0.2, 2.8, Color3.fromRGB(90, 60, 40))
	ghost(ball(c, x, 2.0, z, 2.2, C.leaf))
	for i = 0, 5 do
		local a = math.rad(i * 60 + 15)
		local color = if i % 2 == 0 then flowerA else flowerB
		ghost(ball(c, x + math.cos(a) * 0.9, 2.5 + (i % 2) * 0.3, z + math.sin(a) * 0.9, 0.8, color))
	end
end

local function hedge(c: Ctx, x: number, z: number, length: number, yaw: number)
	local h = sub(c, CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0))
	box(h, 0, 0, 0, length, 1.8, 1.6, C.leaf, M.Grass)
	local n = math.max(2, math.floor(length / 1.4))
	for i = 1, n do
		ghost(ball(h, -length / 2 + (i - 0.5) * length / n, 1.8, 0, 1.7, if i % 2 == 0 then C.leaf else C.grassDark))
	end
end

local function noticeBoard(c: Ctx, x: number, z: number, faceX: number, faceZ: number)
	local n: Ctx = { parent = c.parent, root = CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(faceX, 0, faceZ)) }
	box(n, -2.3, 0, 0, 0.5, 6, 0.5, C.woodDark, M.Wood)
	box(n, 2.3, 0, 0, 0.5, 6, 0.5, C.woodDark, M.Wood)
	box(n, 0, 2.2, 0, 4.6, 3.2, 0.4, C.woodLight, M.WoodPlanks)
	box(n, 0, 5.2, 0, 5.4, 0.3, 1.4, C.red, M.Wood)
	wedge(n, 0, 5.5, 0, Vector3.new(5.4, 0.9, 1.4), C.red, M.Wood, 180)
	sign(n, 0, 5.3, -0.1, 4.0, 0.8, "WELCOME", C.cream, C.red)
	local notes = { C.yellow, C.pink, C.glass, C.lime, C.orange, C.white }
	for i, color in notes do
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		box(n, -1.4 + col * 1.4, 2.6 + row * 1.4, -0.25, 1.0, 1.1, 0.2, color)
	end
end

local function fence(c: Ctx, x: number, z: number, length: number, yaw: number)
	local f = sub(c, CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0))
	box(f, 0, 0.5, 0, length, 0.3, 0.3, C.white)
	box(f, 0, 1.5, 0, length, 0.3, 0.3, C.white)
	local n = math.floor(length / 0.9)
	for i = 1, n do
		box(f, -length / 2 + (i - 0.5) * length / n, 0, 0, 0.5, 2.0, 0.2, C.white, M.WoodPlanks)
	end
end

-- A rope from a to b with square pennants hanging off it.
local function bunting(c: Ctx, a: Vector3, b: Vector3, sag: number)
	local length = (b - a).Magnitude
	local n = math.max(2, math.floor(length / 2.2))
	local function point(i: number): Vector3
		local s = i / n
		return a:Lerp(b, s) - Vector3.new(0, sag * 4 * s * (1 - s), 0)
	end
	for i = 0, n - 1 do
		local p0, p1 = point(i), point(i + 1)
		local mid = (p0 + p1) / 2
		ghost(Build.block(c.parent, CFrame.lookAt(mid, p1), Vector3.new(0.2, 0.2, (p1 - p0).Magnitude), C.black))
		local d = (p1 - p0).Unit
		local zAxis = d:Cross(Vector3.yAxis).Unit
		local yAxis = zAxis:Cross(d)
		local frame = CFrame.fromMatrix(mid - Vector3.new(0, 0.8, 0), d, yAxis, zAxis)
		ghost(Build.block(c.parent, frame, Vector3.new(1.3, 1.4, 0.2), BUNTING[(i % #BUNTING) + 1], M.Fabric))
	end
end

-- Round table with a parasol and two stools or chairs.
local function cafeTable(c: Ctx, x: number, z: number, parasol: Color3, other: Color3)
	cyl(c, x, 0, z, 0.3, 1.8, C.black)
	cyl(c, x, 0.3, z, 2.2, 0.5, C.black)
	cyl(c, x, 2.5, z, 0.3, 3.2, C.white)
	cyl(c, x, 0.3, z, 5.8, 0.35, C.stoneDark)
	cyl(c, x, 6.1, z, 0.35, 6.4, parasol, M.Fabric)
	cyl(c, x, 6.45, z, 0.3, 3.6, other, M.Fabric)
	ball(c, x, 6.95, z, 0.7, C.yellow)
	for _, side in { -1, 1 } do
		local sx = x + side * 2.6
		cyl(c, sx, 0, z, 1.8, 1.3, C.woodDark, M.Wood)
		cyl(c, sx, 1.8, z, 0.3, 1.8, parasol, M.Fabric)
	end
end

----------------------------------------------------------------------------
-- Ground: pavement, plaza, fountain
----------------------------------------------------------------------------

local BANDS = {
	{ radius = 31, top = 0.32, color = C.cream, material = M.SmoothPlastic },
	{ radius = 30, top = 0.34, color = COBBLE, material = M.Cobblestone },
	{ radius = 22.8, top = 0.36, color = TERRACOTTA, material = M.Cobblestone },
	{ radius = 21, top = 0.38, color = COBBLE, material = M.Cobblestone },
	{ radius = 14.5, top = 0.4, color = C.cream, material = M.SmoothPlastic },
	{ radius = 13.3, top = 0.42, color = Color3.fromRGB(190, 210, 225), material = M.Cobblestone },
}

-- Top of the paving at (x, z): used to stand target posts on the right surface.
local function groundTop(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	if r > PLAZA_RADIUS + 0.8 then
		return 0.2
	elseif r > PLAZA_RADIUS then
		return 0.22
	end
	local top = 0.3
	for _, band in BANDS do
		if r <= band.radius then
			top = band.top
		end
	end
	return top
end

local function buildGround(c: Ctx)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			box(c, sx * 27.5, 0, sz * 27.5, 45, 0.2, 45, PAVEMENT, M.Pavement)
		end
	end
	local kerb = Build.cylinder(c.parent, CFrame.new(0, 0.11, 0), 0.22, PLAZA_RADIUS * 2 + 1.6, C.stoneDark)
	kerb.Name = "Kerb"
	local floor = Build.cylinder(c.parent, CFrame.new(0, 0.15, 0), 0.3, PLAZA_RADIUS * 2, COBBLE, M.Cobblestone)
	floor.Name = "PlazaFloor"
	for _, band in BANDS do
		Build.cylinder(c.parent, CFrame.new(0, band.top / 2, 0), band.top, band.radius * 2, band.color, band.material)
	end
	-- Eight cream spokes leading from the fountain ring towards the roads and corners.
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local spoke = box(
			sub(c, CFrame.new(math.cos(a) * 17.5, 0, math.sin(a) * 17.5) * CFrame.Angles(0, -a, 0)),
			0,
			0,
			0,
			7,
			0.44,
			1.4,
			C.cream
		)
		spoke.Name = "Spoke"
	end
end

local function buildFountain(c: Ctx)
	local fc: Ctx = { parent = Build.model("Fountain", c.parent), root = c.root }
	local water = Color3.fromRGB(110, 205, 245)
	cyl(fc, 0, 0, 0, 1.2, 13.4, C.stoneDark)
	glassy(cyl(fc, 0, 1.2, 0, 0.3, 11.8, water), 0.3)
	-- Basin rim: sixteen stone blocks round the water.
	for i = 0, 15 do
		local a = math.rad(i * 22.5)
		local rim = sub(fc, CFrame.new(math.cos(a) * 6.1, 0, math.sin(a) * 6.1) * CFrame.Angles(0, -a + math.pi / 2, 0))
		box(rim, 0, 1.2, 0, 2.6, 1.1, 1.1, C.stone, M.Cobblestone)
		ghost(ball(rim, 0, 2.5, 0, 0.9, C.yellow))
	end
	-- Pedestal, wide middle bowl, slim stem, top bowl and a bubbling ball of water.
	cyl(fc, 0, 0.3, 0, 3.4, 3.0, C.stone)
	cyl(fc, 0, 3.4, 0, 0.8, 7.2, C.stone)
	glassy(cyl(fc, 0, 4.2, 0, 0.3, 6.2, water), 0.3)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		ghost(ball(fc, math.cos(a) * 3.5, 4.3, math.sin(a) * 3.5, 0.9, C.stoneDark))
	end
	cyl(fc, 0, 4.3, 0, 2.4, 1.4, C.stone)
	cyl(fc, 0, 6.5, 0, 0.6, 3.8, C.stone)
	glassy(cyl(fc, 0, 7.1, 0, 0.3, 3.0, water), 0.3)
	glassy(ball(fc, 0, 8.2, 0, 1.6, water), 0.3)
	for i = 0, 5 do
		local a = math.rad(i * 60)
		glassy(ball(fc, math.cos(a) * 1.5, 7.6, math.sin(a) * 1.5, 0.7, water), 0.3)
	end
end

----------------------------------------------------------------------------
-- Buildings
----------------------------------------------------------------------------

local function buildCafe(area: Instance)
	local c = placeAt(area, "Cafe", 22, -41, 22, 0)
	local W, D, H = 18, 14, 10
	local wallColor = Color3.fromRGB(255, 224, 120)
	box(c, 0, 0, 0, W, 0.3, D, C.woodLight, M.WoodPlanks)
	shell(c, W, D, H, wallColor, M.SmoothPlastic, C.white, {
		front = {
			{ kind = "door", at = 0, width = 7, bottom = 0, top = 9 },
			{ kind = "window", at = -6.3, width = 4, bottom = 3, top = 8, flowers = true },
			{ kind = "window", at = 6.3, width = 4, bottom = 3, top = 8, flowers = true },
		},
		back = {
			{ kind = "window", at = -4.5, width = 4, bottom = 3, top = 8 },
			{ kind = "window", at = 4.5, width = 4, bottom = 3, top = 8 },
		},
		left = {
			{ kind = "window", at = -2.5, width = 3.5, bottom = 3, top = 8 },
			{ kind = "window", at = 2.5, width = 3.5, bottom = 3, top = 8 },
		},
		right = {
			{ kind = "window", at = -2.5, width = 3.5, bottom = 3, top = 8 },
			{ kind = "window", at = 2.5, width = 3.5, bottom = 3, top = 8 },
		},
	})
	gableRoof(c, W, D, H, 5, 1.5, C.red, M.Slate, C.white)
	chimney(c, -5.5, 2.5, H, 5, D, 1.5)
	local board = sign(c, 0, H, -7.45, 8, 3, "CAFE", C.red, C.white)
	board.Name = "CafeSign"
	awning(c, -6.3, 8.4, -7, 5.2, 3.4, C.red, C.white)
	awning(c, 6.3, 8.4, -7, 5.2, 3.4, C.red, C.white)

	-- Outdoor tables on the pavement in front.
	cafeTable(c, -6, -13, C.red, C.white)
	cafeTable(c, 6, -13, C.teal, C.white)

	-- Inside: a counter at the back, tables, stools, lamps and plants.
	box(c, 3, 0.3, 4.6, 9, 3.2, 1.8, C.woodDark, M.WoodPlanks)
	box(c, 3, 3.5, 4.6, 9.6, 0.3, 2.4, C.woodLight, M.WoodPlanks)
	for i = 0, 3 do
		box(c, -0.5 + i * 2.3, 1.2, 3.65, 1.7, 1.6, 0.15, if i % 2 == 0 then C.red else C.cream)
	end
	box(c, 1, 3.8, 4.6, 1.8, 1.4, 1.2, C.black, M.Metal)
	box(c, 1, 5.2, 4.6, 0.8, 0.4, 0.8, C.stoneDark, M.Metal)
	glassy(box(c, 5.2, 3.8, 4.2, 2.8, 1.3, 1.4, C.glass), 0.5)
	cyl(c, 5.2, 3.8, 4.2, 0.5, 1.2, C.pink)
	ball(c, 5.2, 4.55, 4.2, 0.7, C.red)
	box(c, 3, 5.4, 5.6, 9.4, 0.3, 0.7, C.woodDark, M.Wood)
	box(c, 3, 7.2, 5.6, 9.4, 0.3, 0.7, C.woodDark, M.Wood)
	local jarColors = { C.red, C.yellow, C.lime, C.teal, C.pink, C.orange, C.purple, C.blue }
	for i = 1, 8 do
		ghost(cyl(c, -0.8 + (i - 1) * 1.15, 5.7, 5.6, 1.1, 0.8, jarColors[i]))
		ghost(cyl(c, -0.8 + (i - 1) * 1.15, 7.5, 5.6, 0.9, 0.7, jarColors[9 - i]))
	end
	local menu = box(c, -7.8, 4.2, 0, 0.3, 2.8, 5, Color3.fromRGB(40, 80, 60))
	label(menu, "MENU", C.white, Enum.NormalId.Right)
	box(c, 0, 0.3, -1, 6, 0.2, 5, C.teal, M.Fabric)
	for _, spot in { Vector3.new(-4.5, 0, -3), Vector3.new(1.5, 0, -2.5), Vector3.new(-4.5, 0, 2) } do
		cyl(c, spot.X, 0.3, spot.Z, 2.4, 0.5, C.black)
		cyl(c, spot.X, 2.7, spot.Z, 0.3, 3.0, C.white)
		cyl(c, spot.X, 0.3, spot.Z, 0.3, 1.6, C.black)
		for _, side in { -1, 1 } do
			cyl(c, spot.X + side * 2.2, 0.3, spot.Z, 1.6, 1.2, if side < 0 then C.red else C.teal, M.Wood)
		end
		local shade = ball(c, spot.X, 6.6, spot.Z, 1.5, Color3.fromRGB(255, 220, 140), M.Neon)
		shade.CastShadow = false
		ghost(cyl(c, spot.X, 7.3, spot.Z, 2.0, 0.25, C.black))
	end
	local lightPart = box(c, 0, 9.0, 0, 1, 0.3, 1, C.cream)
	lightPart.CastShadow = false
	pointLight(lightPart, 24, 0.7, Color3.fromRGB(255, 235, 200))
	for _, sx in { -7.2, 7.2 } do
		cyl(c, sx, 0.3, -5.2, 1.2, 1.4, TERRACOTTA)
		ghost(ball(c, sx, 2.6, -5.2, 2.4, C.leaf))
	end
end

local function buildHall(area: Instance, spots: { Build.Spot })
	local c = placeAt(area, "TownHall", -20, -41, -20, 0)
	local W, D, H = 20, 14, 12
	local stone = Color3.fromRGB(246, 238, 216)
	box(c, 0, 0, 0, W, 0.3, D, C.stone)
	shell(c, W, D, H, stone, M.SmoothPlastic, C.white, {
		front = {
			{ kind = "window", at = -7.1, width = 3.4, bottom = 3.5, top = 8.5, shutters = C.blue },
			{ kind = "window", at = 7.1, width = 3.4, bottom = 3.5, top = 8.5, shutters = C.blue },
		},
		back = {
			{ kind = "window", at = -6, width = 3.4, bottom = 3.5, top = 8.5 },
			{ kind = "window", at = 0, width = 3.4, bottom = 3.5, top = 8.5 },
			{ kind = "window", at = 6, width = 3.4, bottom = 3.5, top = 8.5 },
		},
		left = {
			{ kind = "window", at = -3, width = 3.4, bottom = 3.5, top = 8.5 },
			{ kind = "window", at = 3, width = 3.4, bottom = 3.5, top = 8.5 },
		},
		right = {
			{ kind = "window", at = -3, width = 3.4, bottom = 3.5, top = 8.5 },
			{ kind = "window", at = 3, width = 3.4, bottom = 3.5, top = 8.5 },
		},
	})
	gableRoof(c, W, D, H, 5.5, 1.4, SLATE_BLUE, M.Slate, C.white)
	chimney(c, -6, 3, H, 5.5, D, 1.4)
	chimney(c, 6, 3, H, 5.5, D, 1.4)

	-- Clock tower in front: solid block, clock stage, then a stepped spire.
	local tw = 8.4
	local tz = -4.25
	box(c, 0, 0, tz, tw, 24, 8.5, stone)
	for _, sx in { -1, 1 } do
		box(c, sx * (tw / 2 + 0.1), 0, -8.2, 1.2, 24, 1.2, C.white)
	end
	for i = 1, 3 do
		box(c, 0, i * 6 - 0.3, tz, tw + 0.6, 0.6, 9.1, C.white)
	end
	local frontPlane = sub(c, CFrame.new(0, 0, -8.5 + 0.5))
	local towerOpts: WallOpts = {
		height = 24,
		thickness = 1,
		color = stone,
		material = M.SmoothPlastic,
		trim = C.white,
		openings = {},
	}
	decorate(
		frontPlane,
		{ kind = "door", at = 0, width = 6, bottom = 0, top = 9, closed = true, panel = Color3.fromRGB(110, 70, 40) },
		towerOpts,
		-1,
		true
	)
	decorate(frontPlane, { kind = "window", at = 0, width = 2.6, bottom = 13, top = 18 }, towerOpts, -1, true)
	-- Steps up to the door.
	box(c, 0, 0, -9.7, 10, 0.4, 2.2, C.stone)
	box(c, 0, 0, -9.1, 9, 0.8, 1.0, C.stone)
	-- Clock stage.
	box(c, 0, 24, tz, 9.6, 5.4, 9.6, C.white)
	box(c, 0, 29.4, tz, 10.6, 0.6, 10.6, SLATE_BLUE)
	local faces = {
		{ 0, -1, 0 },
		{ 0, 1, 180 },
		{ -1, 0, 90 },
		{ 1, 0, -90 },
	}
	for _, f in faces do
		local fcx = sub(c, CFrame.new(f[1] * 4.8, 26.7, tz + f[2] * 4.8) * CFrame.Angles(0, math.rad(f[3]), 0))
		local axis = fcx.root * CFrame.Angles(math.rad(90), 0, 0)
		Build.cylinder(c.parent, axis * CFrame.new(0, 0.05, 0), 0.3, 5.6, C.blue)
		Build.cylinder(c.parent, axis * CFrame.new(0, 0.1, 0), 0.4, 4.6, C.white)
		box(fcx, 0, 0, -0.35, 0.25, 1.7, 0.2, C.black)
		box(fcx, 0.6, -0.12, -0.35, 1.2, 0.25, 0.2, C.black)
		local marks = { { 0, 2 }, { 0, -2 }, { 2, 0 }, { -2, 0 } }
		for _, m in marks do
			ghost(box(fcx, m[1], m[2] - 0.2, -0.3, 0.4, 0.4, 0.2, C.red))
		end
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			ghost(ball(c, sx * 5.0, 30.0, tz + sz * 5.0, 1.2, C.yellow, M.Metal))
		end
	end
	local widths = { 8.6, 6.6, 4.8, 3.2, 1.8 }
	for i, wd in widths do
		box(c, 0, 29.9 + (i - 1) * 1.2, tz, wd, 1.2, wd, if i % 2 == 1 then SLATE_BLUE else C.blue)
	end
	ball(c, 0, 36.5, tz, 1.2, C.yellow, M.Metal)
	cyl(c, 0, 36.2, tz, 1.6, 0.3, C.black)
	local flag = box(c, 0.9, 36.7, tz, 1.5, 0.9, 0.2, C.red, M.Fabric)
	flag.CastShadow = false

	-- Epic target: hovers above the hall roof, beside the tower, facing the plaza.
	local pos = c.root:PointToWorldSpace(Vector3.new(11.5, 27, 0))
	local epic: Build.Spot = {
		cframe = CFrame.lookAt(pos, pos + c.root.LookVector),
		tier = "Epic",
		motion = { kind = "bob", amount = 2, period = 3 },
	}
	table.insert(spots, epic)
end

local function buildBakery(area: Instance, spots: { Build.Spot })
	local c = placeAt(area, "Bakery", 42, -18, 0, -18)
	local W, D, H = 14, 12, 11.5
	local peach = Color3.fromRGB(255, 178, 120)
	local trim = Color3.fromRGB(120, 70, 40)
	box(c, 0, 0, 0, W, 0.3, D, C.woodLight, M.WoodPlanks)
	shell(c, W, D, H, peach, M.SmoothPlastic, trim, {
		front = {
			{
				kind = "door",
				at = 3.8,
				width = 4.4,
				bottom = 0,
				top = 8,
				closed = true,
				panel = Color3.fromRGB(60, 120, 190),
			},
			{ kind = "window", at = -2.2, width = 6.2, bottom = 2.5, top = 7.4 },
			{ kind = "window", at = -3.5, width = 2.2, bottom = 8.8, top = 10.4 },
			{ kind = "window", at = 3.5, width = 2.2, bottom = 8.8, top = 10.4 },
		},
		back = {
			{ kind = "window", at = -3.5, width = 3, bottom = 3, top = 8 },
			{ kind = "window", at = 3.5, width = 3, bottom = 3, top = 8 },
		},
		left = { { kind = "window", at = 0, width = 3, bottom = 3, top = 8 } },
		right = { { kind = "window", at = 0, width = 3, bottom = 3, top = 8 } },
	})
	-- Flat deck at Y = 12 with a low parapet all round.
	box(c, 0, 11.5, 0, W + 0.8, 0.5, D + 0.8, C.stone)
	local px, pz = W / 2 + 0.05, D / 2 + 0.05
	box(c, 0, 12, -pz, W + 0.8, 1.4, 0.7, peach)
	box(c, 0, 12, pz, W + 0.8, 1.4, 0.7, peach)
	box(c, -px, 12, 0, 0.7, 1.4, D - 0.6, peach)
	box(c, px, 12, 0, 0.7, 1.4, D - 0.6, peach)
	box(c, 0, 13.4, -pz, W + 1.2, 0.4, 1.0, trim)
	box(c, 0, 13.4, pz, W + 1.2, 0.4, 1.0, trim)
	box(c, -px, 13.4, 0, 1.0, 0.4, D + 0.2, trim)
	box(c, px, 13.4, 0, 1.0, 0.4, D + 0.2, trim)
	awning(c, -2.2, 7.4, -D / 2, 6.8, 2.8, C.blue, C.white)
	local board = sign(c, 0, 8.8, -D / 2 - 0.3, 4.4, 2.0, "BAKERY", Color3.fromRGB(120, 70, 40), C.cream)
	board.Name = "BakerySign"
	-- Bread in the window.
	local breads = { 0, 1.8, 3.6 }
	for i, off in breads do
		box(c, -4.1 + off, 2.8, -D / 2 + 1.5, 1.4, 0.9, 0.9, C.woodLight, M.SmoothPlastic)
		ghost(ball(c, -4.1 + off, 3.9 + 0.0 * i, -D / 2 + 1.5, 1.0, Color3.fromRGB(215, 160, 90)))
	end
	box(c, -2.2, 2.0, -D / 2 + 1.5, 6, 0.8, 1.8, C.woodDark, M.Wood)
	cyl(c, -0.5, 2.8, -D / 2 + 2.6, 0.8, 1.8, C.pink)
	ball(c, -0.5, 3.8, -D / 2 + 2.6, 0.6, C.red)

	-- Rooftop: chimney with smoke, water tank, planters. Keep the middle clear.
	box(c, -5.4, 12, 3.8, 1.8, 5.5, 1.8, BRICK, M.Brick)
	box(c, -5.4, 17.5, 3.8, 2.4, 0.4, 2.4, C.stoneDark)
	local puffs = { { 1.6, 18.4 }, { 2.0, 19.9 }, { 2.4, 21.6 } }
	for i, p in puffs do
		ghost(ball(c, -5.4 + i * 0.35, p[2], 3.8, p[1], C.white))
	end
	for _, lx in { 4.0, 6.0 } do
		for _, lz in { 3.4, 5.0 } do
			box(c, lx, 12, lz, 0.4, 1.4, 0.4, C.woodDark, M.Wood)
		end
	end
	cyl(c, 5, 13.4, 4.2, 2.6, 2.8, C.woodDark, M.WoodPlanks)
	cyl(c, 5, 16.0, 4.2, 0.4, 3.2, C.black)
	box(c, -1.5, 12, 4.4, 2.6, 1.2, 1.4, C.stoneDark, M.Metal)
	box(c, -1.5, 13.2, 4.4, 2.2, 0.3, 1.0, C.black)
	for i = 0, 2 do
		box(c, 1 + i * 0.1, 12, 4.8, 1.2, 0.8, 0.9, C.woodDark, M.Wood)
		ghost(ball(c, 1 + i * 0.1, 13.2, 4.8, 1.0, FLOWERS[i + 1]))
	end
	-- Sacks and crates stacked at the side of the shop.
	crate(c, -9.5, 0, -4.5, 20)
	crate(c, -9.5, 0, -1.5, -10)
	crate(c, -9.4, 2, -3.0, 5, 1.8)
	barrel(c, -9.4, 2)
	barrel(c, -9.4, 4.6)

	-- The launch pad on the plaza edge: players bounce up and steer onto the roof.
	local pad = Build.launchPad(c.parent, c.root * CFrame.new(1, 0, -14.5) * CFrame.Angles(0, math.pi, 0))
	pad.Name = "BakeryLaunchPad"
	local hint = sign(c, 7.2, 3.5, -14.5, 3.8, 1.8, "JUMP!", C.lime, C.black)
	box(c, 7.2, 0, -14.7, 0.5, 3.5, 0.5, C.woodDark, M.Wood)
	hint.Name = "JumpSign"

	-- Epic target above the deck, facing the plaza.
	local pos = c.root:PointToWorldSpace(Vector3.new(0, 20, -1.2))
	local epic: Build.Spot = {
		cframe = CFrame.lookAt(pos, pos + c.root.LookVector),
		tier = "Epic",
		motion = { kind = "bob", amount = 1.5, period = 3 },
	}
	table.insert(spots, epic)
end

local function buildStall(c: Ctx, x: number, canopyA: Color3, canopyB: Color3, text: string, goods: { Color3 })
	local s = sub(c, CFrame.new(x, 0, 0))
	for _, sx in { -2.6, 2.6 } do
		box(s, sx, 0, -2.0, 0.5, 6.8, 0.5, C.woodDark, M.Wood)
		box(s, sx, 0, 2.0, 0.5, 8.4, 0.5, C.woodDark, M.Wood)
	end
	local strips = 5
	local sw = 6.2 / strips
	for i = 1, strips do
		local color = if i % 2 == 1 then canopyA else canopyB
		local sxc = -3.1 + (i - 0.5) * sw
		wedge(s, sxc, 6.8, -0.3, Vector3.new(sw, 1.6, 5.2), color, M.Fabric)
		box(s, sxc, 6.1, -2.9, sw, 0.7, 0.2, color, M.Fabric)
	end
	box(s, 0, 0, -1.2, 5, 3, 1.8, C.woodDark, M.WoodPlanks)
	box(s, 0, 3, -1.2, 5.4, 0.3, 2.2, C.woodLight, M.WoodPlanks)
	local front = box(s, 0, 0.9, -2.15, 4.4, 1.0, 0.2, C.cream)
	label(front, text, C.black, Enum.NormalId.Front)
	box(s, 0, 4.4, 2.0, 5.0, 0.3, 0.8, C.woodDark, M.Wood)
	for i = 1, 10 do
		local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
		ghost(ball(s, -1.8 + col * 0.9, 3.75 + row * 0.1, -1.8 + row * 0.9, 0.9, goods[(i % #goods) + 1]))
	end
	for i = 1, 4 do
		ghost(cyl(s, -1.8 + i * 0.9, 4.7, 2.0, 0.9, 0.6, goods[(i % #goods) + 1]))
	end
	crate(s, 3.8, 0, 3.6, 12)
	crate(s, -3.9, 0, 3.4, -8)
	crate(s, 3.9, 2, 3.5, 30, 1.6)
end

local function buildMarket(area: Instance)
	local c = placeAt(area, "Market", 42, 23.5, 0, 23.5)
	buildStall(c, -10.5, C.red, C.white, "FRUIT", { C.red, C.orange, C.yellow, C.lime })
	buildStall(c, -3.5, C.blue, C.white, "FLOWERS", { C.pink, C.yellow, C.purple, C.white })
	buildStall(c, 3.5, C.lime, C.white, "VEG", { C.lime, C.orange, C.purple, C.red })
	buildStall(c, 10.5, C.yellow, C.white, "CHEESE", { C.yellow, C.cream, C.orange })
	for _, side in { -1, 1 } do
		barrel(c, side * 14.6, 3.6)
	end
	hedge(c, 0, 6, 28, 0)
end

local function buildHouse(area: Instance)
	local c = placeAt(area, "House", -42, 22, 0, 22)
	local W, D = 14, 12
	local mint = Color3.fromRGB(150, 225, 190)
	local trim = C.white
	local teal = Color3.fromRGB(40, 150, 140)
	box(c, 0, 0, 0, W, 0.3, D, C.woodLight, M.WoodPlanks)
	-- Ground floor.
	shell(c, W, D, 9, mint, M.SmoothPlastic, trim, {
		front = {
			{ kind = "door", at = 0, width = 4.8, bottom = 0, top = 7.8, closed = true, panel = teal },
			{ kind = "window", at = -4.7, width = 3.2, bottom = 3, top = 6.8, flowers = true, shutters = teal },
			{ kind = "window", at = 4.7, width = 3.2, bottom = 3, top = 6.8, flowers = true, shutters = teal },
		},
		back = { { kind = "window", at = 0, width = 3.4, bottom = 3, top = 7 } },
		left = { { kind = "window", at = 0, width = 3.4, bottom = 3, top = 7 } },
		right = { { kind = "window", at = 0, width = 3.4, bottom = 3, top = 7 } },
	})
	-- Upper floor sits on the cornice slab (top at 9.0 + 0.0).
	shell(c, W, D, 8, mint, M.SmoothPlastic, trim, {
		front = {
			{ kind = "door", at = 0, width = 4.6, bottom = 0.2, top = 6.6, closed = true, panel = teal },
			{ kind = "window", at = -4.8, width = 3, bottom = 2.2, top = 6, shutters = teal },
			{ kind = "window", at = 4.8, width = 3, bottom = 2.2, top = 6, shutters = teal },
		},
		back = {
			{ kind = "window", at = -3.5, width = 3, bottom = 2.2, top = 6 },
			{ kind = "window", at = 3.5, width = 3, bottom = 2.2, top = 6 },
		},
		left = { { kind = "window", at = 0, width = 3, bottom = 2.2, top = 6 } },
		right = { { kind = "window", at = 0, width = 3, bottom = 2.2, top = 6 } },
	}, 9)
	gableRoof(c, W, D, 17, 5.5, 1.4, C.orange, M.Slate, trim)
	chimney(c, 4.5, -2.5, 17, 5.5, D, 1.4)
	-- Balcony on posts, with a gap for the ladder at the front-left corner.
	box(c, 0, 8.7, -7.9, 9.6, 0.5, 3.8, C.woodLight, M.WoodPlanks)
	for _, sx in { -4.4, 4.4 } do
		cyl(c, sx, 0, -9.5, 8.7, 0.7, C.white)
	end
	box(c, 0, 9.2, -9.65, 9.6, 0.3, 0.3, trim)
	for i = 0, 6 do
		box(c, -4.5 + i * 1.5, 9.2, -9.65, 0.25, 1.0, 0.25, trim)
	end
	box(c, 0, 10.4, -9.65, 9.6, 0.3, 0.4, trim)
	for _, sx in { -4.6, 4.6 } do
		box(c, sx, 9.2, -9.65, 0.4, 1.4, 0.4, trim)
		box(c, sx, 9.2, -6.3, 0.4, 1.4, 0.4, trim)
	end
	box(c, 4.6, 10.4, -7.9, 0.4, 0.3, 3.8, trim) -- right side rail
	box(c, -4.6, 10.4, -6.7, 0.4, 0.3, 1.4, trim) -- left side: short rail, gap for the ladder
	-- Ladder up the balcony's left side.
	local truss = Instance.new("TrussPart")
	truss.Size = Vector3.new(2, 10.6, 2)
	truss.CFrame = c.root * CFrame.new(-5.7, 5.3, -8.4)
	truss.Anchored = true
	truss.Color = C.woodLight
	truss.Material = M.Wood
	truss.Parent = c.parent
	-- Little front garden fence with a gate gap.
	fence(c, -5.5, -14, 7, 0)
	fence(c, 5.5, -14, 7, 0)
	fence(c, -9, -10.5, 7, 90)
	fence(c, 9, -10.5, 7, 90)
	for _, sx in { -2.0, 2.0 } do
		box(c, sx, 0, -14, 0.7, 2.6, 0.7, C.white)
	end
	for i = 0, 3 do
		ghost(ball(c, -8 + i * 1.0, 0.6, -11.5, 0.9, FLOWERS[(i % #FLOWERS) + 1]))
		ghost(ball(c, 8 - i * 1.0, 0.6, -11.5, 0.9, FLOWERS[((i + 2) % #FLOWERS) + 1]))
	end
end

local function buildToyShop(area: Instance)
	local c = placeAt(area, "ToyShop", -22, 41, -22, 0)
	local W, D, H = 16, 12, 10
	local lilac = Color3.fromRGB(170, 150, 255)
	box(c, 0, 0, 0, W, 0.3, D, C.woodLight, M.WoodPlanks)
	shell(c, W, D, H, lilac, M.SmoothPlastic, C.white, {
		front = {
			{ kind = "door", at = 0, width = 5, bottom = 0, top = 8, closed = true, panel = C.red },
			{ kind = "window", at = -5.5, width = 4.2, bottom = 2.5, top = 7.2, shutters = C.orange },
			{ kind = "window", at = 5.5, width = 4.2, bottom = 2.5, top = 7.2, shutters = C.orange },
		},
		back = {
			{ kind = "window", at = -4, width = 3.4, bottom = 3, top = 7.5 },
			{ kind = "window", at = 4, width = 3.4, bottom = 3, top = 7.5 },
		},
		left = { { kind = "window", at = 0, width = 3.4, bottom = 3, top = 7.5 } },
		right = { { kind = "window", at = 0, width = 3.4, bottom = 3, top = 7.5 } },
	})
	gableRoof(c, W, D, H, 4.5, 1.3, C.yellow, M.Slate, C.white)
	chimney(c, 5, 2.5, H, 4.5, D, 1.3)
	sign(c, 0, H, -7.2, 8.4, 2.8, "TOY BOX", C.purple, C.yellow)
	-- Window displays: blocks, a ball and a teddy bear.
	local blockColors = { C.red, C.blue, C.yellow, C.lime }
	for i, color in blockColors do
		box(c, -6.6 + (i - 1) * 0.9, 0.3, -4.5, 0.9, 0.9, 0.9, color)
	end
	box(c, -5.5, 2.0, -5.4, 3.6, 0.3, 1.8, C.woodLight, M.WoodPlanks)
	box(c, -5.5, 2.3, -5.4, 1.0, 1.0, 1.0, C.red)
	box(c, -5.5, 3.3, -5.4, 0.8, 0.8, 0.8, C.blue)
	ball(c, -4.4, 2.8, -5.4, 1.0, C.yellow)
	local bearBrown = Color3.fromRGB(190, 130, 80)
	box(c, 5.5, 2.0, -5.4, 3.6, 0.3, 1.8, C.woodLight, M.WoodPlanks)
	ball(c, 5.5, 3.3, -5.4, 1.9, bearBrown)
	ball(c, 5.5, 4.7, -5.4, 1.3, bearBrown)
	ball(c, 4.95, 5.35, -5.4, 0.6, bearBrown)
	ball(c, 6.05, 5.35, -5.4, 0.6, bearBrown)
	ball(c, 5.5, 4.6, -6.0, 0.55, C.cream)
	-- Big toy cubes beside the door.
	local cubeX = { 7.2, 5.3, 6.3 }
	local cubeY = { 0, 0, 2.0 }
	local cubeSize = { 2.0, 1.6, 1.4 }
	local cubeColors = { C.red, C.blue, C.yellow }
	local cubeYaw = { 6, -10, 20 }
	for i = 1, 3 do
		local k = sub(c, CFrame.new(cubeX[i], 0, -7.1) * CFrame.Angles(0, math.rad(cubeYaw[i]), 0))
		box(k, 0, cubeY[i], 0, cubeSize[i], cubeSize[i], cubeSize[i], cubeColors[i])
	end
	-- Three balloons tied to a hook at the corner.
	local bx, bz = -8.9, -8.2
	box(c, bx, 0, bz, 0.5, 1.0, 0.5, C.black)
	local balloonColors = { C.red, C.yellow, C.blue }
	for i, color in balloonColors do
		local height = 7 + i * 1.3
		ghost(cyl(c, bx + (i - 2) * 0.35, 1.0, bz, height - 1.0, 0.2, C.white))
		ghost(ball(c, bx + (i - 2) * 0.9, height + 1.1, bz, 2.4, color))
	end
end

local function buildKiosk(area: Instance)
	local c = placeAt(area, "IceCreamKiosk", -42, -20, 0, -20)
	local W, D, H = 9, 8, 7.5
	local pinkWall = Color3.fromRGB(255, 190, 215)
	box(c, 0, 0, 0, W, 0.3, D, C.cream)
	shell(c, W, D, H, pinkWall, M.SmoothPlastic, C.white, {
		front = { { kind = "gap", at = 0, width = 5.4, bottom = 3.2, top = 6.4 } },
		back = { { kind = "window", at = 0, width = 3, bottom = 3, top = 6 } },
		left = { { kind = "window", at = 0, width = 3, bottom = 3, top = 6 } },
		right = { { kind = "door", at = 0, width = 3, bottom = 0, top = 6, closed = true } },
	})
	-- Serving counter, striped awning and scalloped roof edge.
	box(c, 0, 3.0, -4.2, 6.2, 0.4, 1.6, C.woodLight, M.WoodPlanks)
	awning(c, 0, 6.2, -4, 6.4, 2.6, C.pink, C.white)
	box(c, 0, 7.5, 0, W + 1, 0.5, D + 1, C.white)
	for i = 1, 10 do
		local color = if i % 2 == 1 then C.pink else C.white
		box(c, -W / 2 - 0.5 + (i - 0.5) * (W + 1) / 10, 7.0, -D / 2 - 0.45, (W + 1) / 10, 0.6, 0.2, color)
	end
	-- Freezer and tubs seen through the window.
	box(c, 0, 0.3, -1.5, 4.8, 2.6, 1.6, C.white)
	local tubs = { C.pink, C.cream, C.lime, C.orange, C.purple }
	for i, color in tubs do
		ghost(cyl(c, -1.9 + (i - 1) * 0.95, 2.9, -1.5, 0.5, 0.8, color))
	end
	sign(c, 0, 8.0, -4.8, 7.4, 1.5, "ICE CREAM", C.pink, C.white)
	-- The giant cone on the roof: a stepped cone, three scoops and a cherry.
	local cone = Color3.fromRGB(235, 185, 110)
	local diameters = { 0.9, 1.8, 2.7, 3.6, 4.4 }
	for i, d in diameters do
		cyl(c, 0, 8 + (i - 1) * 1.2, 1, 1.2, d, cone, M.Wood)
	end
	ball(c, 0, 15.8, 1, 5.0, C.pink)
	ball(c, 0, 18.6, 1, 4.4, Color3.fromRGB(190, 240, 215))
	ball(c, 0, 21.0, 1, 3.6, C.cream)
	ball(c, 0, 23.0, 1, 1.2, C.red)
	-- A little patio.
	cafeTable(c, 0, -9, C.pink, C.white)
end

local function buildPocketPark(area: Instance)
	local c = placeAt(area, "PocketPark", 22, 41, 22, 0)
	-- Hedge on three sides, a tree, benches and flower beds, open towards the plaza.
	hedge(c, 0, 5.5, 17, 0)
	hedge(c, -8.5, 0, 11, 90)
	hedge(c, 8.5, 0, 11, 90)
	hedge(c, -6.2, -5.5, 4.4, 0)
	hedge(c, 6.2, -5.5, 4.4, 0)
	cyl(c, 0, 0.3, 1, 5.5, 1.3, C.trunk, M.Wood)
	ball(c, 0, 8.2, 1, 6.4, C.leaf)
	ball(c, 2.0, 7.3, 1.4, 4.6, C.leafLight)
	ball(c, -2.0, 7.4, 0.6, 4.6, C.leaf)
	for _, sx in { -5, 5 } do
		box(c, sx, 0, 1, 3, 0.6, 3, C.stone)
		box(c, sx, 0.6, 1, 2.6, 0.3, 2.6, Color3.fromRGB(90, 60, 40))
		for i = 0, 4 do
			local a = math.rad(i * 72)
			local color = FLOWERS[((i + (if sx > 0 then 2 else 0)) % #FLOWERS) + 1]
			ghost(ball(c, sx + math.cos(a) * 0.9, 1.3, 1 + math.sin(a) * 0.9, 0.8, color))
		end
	end
end

----------------------------------------------------------------------------
-- Targets
----------------------------------------------------------------------------

local function faceTowards(x: number, y: number, z: number, tx: number, tz: number): CFrame
	local pos = Vector3.new(x, y, z)
	return CFrame.lookAt(pos, Vector3.new(tx, y, tz))
end

local function groundSpot(
	spots: { Build.Spot },
	x: number,
	z: number,
	tier: Build.Tier,
	motion: Build.Motion?,
	faceX: number?,
	faceZ: number?
)
	table.insert(spots, {
		cframe = faceTowards(x, groundTop(x, z) + 4.5, z, faceX or 0, faceZ or 0),
		tier = tier,
		motion = motion,
		post = true,
	})
end

----------------------------------------------------------------------------
-- Street details and assembly
----------------------------------------------------------------------------

local function buildStreet(area: Instance)
	local c: Ctx = { parent = Build.model("Street", area), root = CFrame.new() }

	-- Eight lamps round the plaza edge, two flanking each road mouth.
	for _, degrees in LAMP_ANGLES do
		local a = math.rad(degrees)
		lamp(c, math.cos(a) * LAMP_RADIUS, math.sin(a) * LAMP_RADIUS)
		bin(
			c,
			math.cos(a) * (LAMP_RADIUS - 2.2),
			math.sin(a) * (LAMP_RADIUS - 2.2),
			if degrees % 90 == 22.5 then C.teal else C.red
		)
	end

	-- Benches and flower planters in a ring round the fountain.
	for i = 0, 5 do
		local a = math.rad(i * 60)
		bench(c, math.cos(a) * 11.4, math.sin(a) * 11.4, 0, 0)
		local b = math.rad(i * 60 + 30)
		planter(
			c,
			math.cos(b) * 11.4,
			math.sin(b) * 11.4,
			FLOWERS[(i % #FLOWERS) + 1],
			FLOWERS[((i + 3) % #FLOWERS) + 1]
		)
	end

	-- Two benches in the pocket park, one by the kiosk.
	bench(c, 16.8, 38.8, 22, 42)
	bench(c, 27.2, 38.8, 22, 42)

	-- Hedges between the buildings.
	hedge(c, -38, -33, 8, 0)
	hedge(c, 35, -40, 8, 0)
	hedge(c, -37, 34, 8, 0)
	hedge(c, 38, 44, 8, 0)

	-- Crates and barrels beside the hall and the cafe.
	crate(c, -8.2, 0, -45.5, 15)
	crate(c, -8.4, 0, -43.0, -10)
	crate(c, -8.3, 2, -44.4, 40, 1.6)
	barrel(c, -8.4, -39.5)
	barrel(c, -8.4, -37.2)
	crate(c, 10.8, 0, -45.5, -20)
	crate(c, 10.8, 0, -43.0, 8)
	barrel(c, 10.6, -39.5)

	noticeBoard(c, 12, 33.5, 12, 0)

	-- Bunting: across the road between hall and cafe, from the cafe to the bakery
	-- roof, and along the front posts of the market stalls.
	bunting(c, Vector3.new(-9.9, 10, -41), Vector3.new(12.9, 9, -41), 2.2)
	bunting(c, Vector3.new(31.4, 9.5, -38), Vector3.new(36.3, 13.2, -24.6), 2.0)
	for i = 0, 2 do
		local z0 = 34 - i * 7
		bunting(c, Vector3.new(39.1, 6.9, z0), Vector3.new(39.1, 6.9, z0 - 7), 0.9)
	end
end

function Town.build(parent: Instance): { Build.Spot }
	local area = Build.model("Town", parent)
	local spots: { Build.Spot } = {}

	local world: Ctx = { parent = Build.model("Ground", area), root = CFrame.new() }
	buildGround(world)
	buildFountain(world)

	buildCafe(area)
	buildHall(area, spots)
	buildBakery(area, spots)
	buildMarket(area)
	buildHouse(area)
	buildToyShop(area)
	buildKiosk(area)
	buildPocketPark(area)
	buildStreet(area)

	-- Eight Common targets on posts: four on the plaza diagonals, four in front of buildings.
	groundSpot(spots, 20.5, 20.5, "Common")
	groundSpot(spots, -20.5, 20.5, "Common")
	groundSpot(spots, -20.5, -20.5, "Common")
	groundSpot(spots, 22, 30, "Common")
	groundSpot(spots, -27, -27.5, "Common")
	groundSpot(spots, 39.5, -31.5, "Common")
	groundSpot(spots, -33, -8, "Common")
	groundSpot(spots, 33, 8, "Common")
	-- Two Rare targets sliding along shop fronts.
	groundSpot(spots, -21, 28.5, "Rare", { kind = "slide", amount = 4, period = 4 }, -21, 0)
	groundSpot(spots, 32.5, 25, "Rare", { kind = "slide", amount = 4, period = 4.5 }, 0, 25)
	return spots
end

return Town
