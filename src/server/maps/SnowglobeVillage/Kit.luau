--!strict
-- Shared drawing helpers and small props for Snowglobe Village. Every helper works
-- in a local frame (`Ctx.origin`) so a building or prop is described once and then
-- turned to face wherever it should. Local -Z is the "front" of a frame made with
-- Kit.face; Kit.ctx(parent, x, z, yaw) is the plain turned frame.

local Build = require(script.Parent.Parent.Build)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

export type Ctx = { parent: Instance, origin: CFrame }

local Kit = {}

Kit.SNOW = Color3.fromRGB(238, 243, 250)
Kit.SNOW_SHADE = Color3.fromRGB(205, 217, 234)
Kit.ICE = Color3.fromRGB(168, 214, 240)
Kit.ICE_DEEP = Color3.fromRGB(120, 180, 224)
Kit.PINE = Color3.fromRGB(34, 96, 72)
Kit.PINE_LIGHT = Color3.fromRGB(50, 126, 90)
Kit.ROCK = Color3.fromRGB(128, 138, 156)
Kit.ROCK_DARK = Color3.fromRGB(96, 106, 126)
Kit.PATH = Color3.fromRGB(196, 204, 218)
Kit.COBBLE = Color3.fromRGB(170, 172, 184)
Kit.BRICK = Color3.fromRGB(176, 88, 72)
Kit.RED = Color3.fromRGB(198, 62, 62)
Kit.GREEN = Color3.fromRGB(54, 140, 92)
Kit.WARM = Color3.fromRGB(255, 226, 150)
Kit.PALETTE = {
	Color3.fromRGB(232, 120, 100),
	Color3.fromRGB(238, 196, 96),
	Color3.fromRGB(112, 170, 200),
	Color3.fromRGB(150, 190, 130),
	Color3.fromRGB(214, 150, 170),
	Color3.fromRGB(236, 224, 196),
}

-- A frame at (x, 0, z), turned `yaw` degrees.
function Kit.ctx(parent: Instance, x: number, z: number, yaw: number?): Ctx
	return { parent = parent, origin = Build.at(x, 0, z, yaw) }
end

-- A frame at (x, 0, z) whose front (local -Z) looks at (tx, tz).
function Kit.face(parent: Instance, x: number, z: number, tx: number, tz: number): Ctx
	return { parent = parent, origin = CFrame.lookAt(V(x, 0, z), V(tx, 0, tz)) }
end

-- A frame inside another one.
function Kit.sub(c: Ctx, x: number, y: number, z: number, yaw: number?): Ctx
	return { parent = c.parent, origin = c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0) }
end

-- Box standing on local height y0, centred at x, z.
function Kit.box(
	c: Ctx,
	x: number,
	y0: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return Build.block(c.parent, c.origin * CFrame.new(x, y0 + sy / 2, z), V(sx, sy, sz), color, mat)
end

-- Upright cylinder standing on y0.
function Kit.cyl(
	c: Ctx,
	x: number,
	y0: number,
	z: number,
	height: number,
	diameter: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return Build.cylinder(c.parent, c.origin * CFrame.new(x, y0 + height / 2, z), height, diameter, color, mat)
end

-- Ball centred at height y.
function Kit.ball(c: Ctx, x: number, y: number, z: number, diameter: number, color: Color3, mat: Enum.Material?): Part
	return Build.ball(c.parent, c.origin:PointToWorldSpace(V(x, y, z)), diameter, color, mat)
end

-- Wedge standing on y0 (low edge towards local -Z, see Build.wedge), turned `yaw`.
function Kit.wedge(
	c: Ctx,
	x: number,
	y0: number,
	z: number,
	size: Vector3,
	color: Color3,
	mat: Enum.Material?,
	yaw: number?
): WedgePart
	local cframe = c.origin * CFrame.new(x, y0 + size.Y / 2, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	return Build.wedge(c.parent, cframe, size, color, mat)
end

-- A ladder (TrussPart) standing on y0.
function Kit.truss(c: Ctx, x: number, y0: number, z: number, height: number, color: Color3): TrussPart
	local part = Instance.new("TrussPart")
	part.Size = V(2, height, 2)
	part.CFrame = c.origin * CFrame.new(x, y0 + height / 2, z)
	part.Anchored = true
	part.Color = color
	part.Parent = c.parent
	return part
end

-- Tiny details cast no shadow and never block anyone.
function Kit.ghost<T>(part: T & BasePart): T
	part.CastShadow = false
	part.CanCollide = false
	return part
end

function Kit.glassy(part: BasePart, transparency: number)
	part.Transparency = transparency
	part.CastShadow = false
end

function Kit.light(part: BasePart, range: number, brightness: number, color: Color3)
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Parent = part
end

-- A small warm lamp bulb (the only Neon we use).
function Kit.bulb(c: Ctx, x: number, y: number, z: number, diameter: number, lit: boolean)
	local b = Kit.ghost(Kit.ball(c, x, y, z, diameter, Kit.WARM, M.Neon))
	if lit then
		Kit.light(b, 18, 0.7, Color3.fromRGB(255, 214, 150))
	end
end

function Kit.label(part: BasePart, text: string, color: Color3, face: Enum.NormalId)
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
function Kit.sign(c: Ctx, x: number, y0: number, z: number, w: number, h: number, text: string, bg: Color3, fg: Color3)
	local board = Kit.box(c, x, y0, z, w, h, 0.4, bg, M.Wood)
	Kit.label(board, text, fg, Enum.NormalId.Front)
end

-- One target spot: the face centre is (x, y, z) and looks horizontally at (lx, lz).
function Kit.spot(
	spots: { Build.Spot },
	tier: Build.Tier,
	x: number,
	y: number,
	z: number,
	lx: number,
	lz: number,
	post: boolean?,
	motion: Build.Motion?
)
	table.insert(spots, {
		cframe = CFrame.lookAt(V(x, y, z), V(lx, y, lz)),
		tier = tier,
		post = post,
		motion = motion,
	})
end

-- A spot placed in a frame: (x, y, z) are local, the face looks along the frame's
-- front (local -Z) turned `yaw` degrees.
function Kit.spotLocal(
	spots: { Build.Spot },
	c: Ctx,
	tier: Build.Tier,
	x: number,
	y: number,
	z: number,
	post: boolean?,
	motion: Build.Motion?,
	yaw: number?
)
	table.insert(spots, {
		cframe = c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0),
		tier = tier,
		post = post,
		motion = motion,
	})
end

-- A local point of a frame in world space (on the ground, y kept).
function Kit.world(c: Ctx, x: number, y: number, z: number): Vector3
	return c.origin * V(x, y, z)
end

function Kit.slide(amount: number, period: number): Build.Motion
	return { kind = "slide", amount = amount, period = period }
end

function Kit.bob(amount: number, period: number): Build.Motion
	return { kind = "bob", amount = amount, period = period }
end

----------------------------------------------------------------------------
-- Trees and nature
----------------------------------------------------------------------------

-- A snowy pine: trunk plus three tiers, each with a white cap. Foliage never blocks
-- walking; only the trunk does. `scale` 1 is about 18 studs tall.
function Kit.pine(parent: Instance, x: number, z: number, scale: number, tint: Color3?)
	local c = Kit.ctx(parent, x, z)
	local s = scale
	local green = tint or Kit.PINE
	Kit.cyl(c, 0, 0, 0, 4 * s, 1.6 * s, C.trunk, M.Wood)
	local tiers = { { 2.5, 11 }, { 7.5, 8.4 }, { 12, 5.6 } }
	for i, t in tiers do
		local tier = Kit.ghost(Kit.cyl(c, 0, t[1] * s, 0, 5.5 * s, t[2] * s, if i == 2 then Kit.PINE_LIGHT else green))
		tier.CanQuery = true
		Kit.ghost(Kit.cyl(c, 0, (t[1] + 5.2) * s, 0, 0.6 * s, t[2] * 0.72 * s, Kit.SNOW))
	end
	Kit.ghost(Kit.ball(c, 0, 17.8 * s, 0, 2.4 * s, Kit.SNOW))
end

-- A cheaper pine for far scenery: trunk and two tiers.
function Kit.pineLite(parent: Instance, x: number, z: number, scale: number)
	local c = Kit.ctx(parent, x, z)
	local s = scale
	Kit.cyl(c, 0, 0, 0, 5 * s, 1.8 * s, C.trunk, M.Wood).CanCollide = false
	Kit.ghost(Kit.cyl(c, 0, 3 * s, 0, 9 * s, 12 * s, Kit.PINE))
	Kit.ghost(Kit.cyl(c, 0, 10 * s, 0, 9 * s, 7.5 * s, Kit.PINE_LIGHT))
	Kit.ghost(Kit.ball(c, 0, 19 * s, 0, 3 * s, Kit.SNOW))
end

-- A low rounded snowdrift (flattened ball). It never blocks anyone.
function Kit.drift(parent: Instance, x: number, z: number, w: number, h: number, d: number)
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = V(w, h, d)
	part.Position = V(x, h * 0.3, z)
	part.Anchored = true
	part.Color = Kit.SNOW
	part.Material = M.SmoothPlastic
	part.CanCollide = false
	part.CastShadow = false
	part.Parent = parent
end

-- A boulder: two stacked blocks turned a little, with snow on top.
function Kit.rock(parent: Instance, x: number, z: number, size: number, yaw: number)
	local c = Kit.ctx(parent, x, z, yaw)
	Kit.box(c, 0, 0, 0, size * 1.3, size * 0.8, size, Kit.ROCK, M.Slate)
	Kit.box(c, size * 0.2, size * 0.8, 0, size * 0.8, size * 0.5, size * 0.7, Kit.ROCK_DARK, M.Slate)
	Kit.ghost(Kit.box(c, size * 0.2, size * 1.3, 0, size * 0.9, size * 0.2, size * 0.8, Kit.SNOW))
end

----------------------------------------------------------------------------
-- Street furniture
----------------------------------------------------------------------------

function Kit.lamp(parent: Instance, x: number, z: number, lit: boolean?)
	local c = Kit.ctx(parent, x, z)
	Kit.cyl(c, 0, 0, 0, 0.8, 1.8, C.black)
	Kit.cyl(c, 0, 0.8, 0, 8.2, 0.5, C.black)
	Kit.box(c, 0, 9, 0, 2.0, 0.4, 2.0, C.black)
	Kit.bulb(c, 0, 10.2, 0, 1.7, lit ~= false)
	Kit.cyl(c, 0, 11.2, 0, 0.4, 2.2, C.black)
	Kit.ghost(Kit.cyl(c, 0, 11.6, 0, 0.5, 1.8, Kit.SNOW))
end

function Kit.bench(parent: Instance, x: number, z: number, faceX: number, faceZ: number)
	local b = Kit.face(parent, x, z, faceX, faceZ)
	for i = 0, 2 do
		Kit.box(b, 0, 1.5, -0.55 + i * 0.55, 4.6, 0.25, 0.45, C.wood, M.WoodPlanks)
	end
	for i = 0, 1 do
		Kit.box(b, 0, 2.3 + i * 0.6, 0.9, 4.6, 0.4, 0.2, C.wood, M.WoodPlanks)
	end
	for _, sx in { -2.1, 2.1 } do
		Kit.box(b, sx, 0, 0, 0.35, 1.5, 1.8, C.black)
		Kit.box(b, sx, 1.5, 0.9, 0.35, 1.9, 0.3, C.black)
	end
	Kit.ghost(Kit.box(b, 0, 1.75, -0.3, 4.4, 0.25, 1.2, Kit.SNOW))
end

-- A snowman: three balls, a hat, a carrot nose, two sticks and a scarf.
function Kit.snowman(
	parent: Instance,
	x: number,
	z: number,
	faceX: number,
	faceZ: number,
	scale: number?,
	scarf: Color3?
)
	local s = scale or 1
	local c = Kit.face(parent, x, z, faceX, faceZ)
	Kit.ball(c, 0, 2.2 * s, 0, 4.6 * s, Kit.SNOW)
	Kit.ball(c, 0, 5.4 * s, 0, 3.4 * s, Kit.SNOW)
	Kit.ball(c, 0, 7.8 * s, 0, 2.5 * s, Kit.SNOW)
	Kit.ghost(Kit.cyl(c, 0, 8.9 * s, 0, 1.4 * s, 1.8 * s, C.black))
	Kit.ghost(Kit.cyl(c, 0, 8.8 * s, 0, 0.25 * s, 2.8 * s, C.black))
	local nose = Kit.ghost(Kit.box(c, 0, 7.7 * s, -1.6 * s, 0.3 * s, 0.3 * s, 1.2 * s, C.orange))
	nose.Name = "Nose"
	Kit.ghost(Kit.ball(c, -0.5 * s, 8.2 * s, -1.1 * s, 0.35 * s, C.black))
	Kit.ghost(Kit.ball(c, 0.5 * s, 8.2 * s, -1.1 * s, 0.35 * s, C.black))
	Kit.ghost(Kit.cyl(c, 0, 6.7 * s, 0, 0.7 * s, 2.7 * s, scarf or Kit.RED, M.Fabric))
	for _, side in { -1, 1 } do
		local arm = Kit.sub(c, side * 1.7 * s, 5.8 * s, 0, side * 30)
		Kit.ghost(Kit.box(arm, side * 0.8 * s, 0, 0, 2.2 * s, 0.2 * s, 0.2 * s, C.trunk))
	end
	for i = 0, 2 do
		Kit.ghost(Kit.ball(c, 0, (5.7 - i * 0.7) * s, -1.7 * s, 0.4 * s, C.black))
	end
end

-- A rail fence along local x between two points, `rails` boards, with posts.
function Kit.fence(parent: Instance, x1: number, z1: number, x2: number, z2: number, color: Color3?)
	local dx, dz = x2 - x1, z2 - z1
	local length = math.sqrt(dx * dx + dz * dz)
	local c = {
		parent = parent,
		origin = CFrame.lookAt(V((x1 + x2) / 2, 0, (z1 + z2) / 2), V(x2, 0, z2)) * CFrame.Angles(0, math.rad(90), 0),
	}
	local col = color or C.woodLight
	local n = math.max(1, math.floor(length / 5))
	for i = 0, n do
		local px = -length / 2 + i * length / n
		Kit.box(c, px, 0, 0, 0.5, 3, 0.5, col, M.WoodPlanks).CanCollide = false
	end
	Kit.box(c, 0, 1, 0, length, 0.4, 0.3, col, M.WoodPlanks).CanCollide = false
	Kit.box(c, 0, 2.1, 0, length, 0.4, 0.3, col, M.WoodPlanks).CanCollide = false
	Kit.ghost(Kit.box(c, 0, 2.5, 0, length, 0.25, 0.5, Kit.SNOW))
end

function Kit.crate(parent: Instance, x: number, y0: number, z: number, yaw: number, size: number)
	local k = Kit.ctx(parent, x, z, yaw)
	Kit.box(k, 0, y0, 0, size, size, size, C.wood, M.Wood)
	Kit.box(k, 0, y0, -size / 2, size + 0.1, 0.3, 0.2, C.woodDark, M.Wood)
	Kit.box(k, 0, y0 + size - 0.3, -size / 2, size + 0.1, 0.3, 0.2, C.woodDark, M.Wood)
	Kit.box(k, 0, y0, -size / 2, 0.3, size, 0.25, C.woodDark, M.Wood)
end

function Kit.barrel(parent: Instance, x: number, z: number)
	local c = Kit.ctx(parent, x, z)
	Kit.cyl(c, 0, 0, 0, 2.6, 2.0, C.woodDark, M.Wood)
	Kit.cyl(c, 0, 0.5, 0, 0.25, 2.1, C.black)
	Kit.cyl(c, 0, 1.9, 0, 0.25, 2.1, C.black)
	Kit.ghost(Kit.cyl(c, 0, 2.6, 0, 0.25, 1.7, Kit.SNOW))
end

-- A wrapped present.
function Kit.gift(parent: Instance, x: number, z: number, size: number, color: Color3, ribbon: Color3, yaw: number)
	local c = Kit.ctx(parent, x, z, yaw)
	Kit.box(c, 0, 0, 0, size, size, size, color)
	Kit.ghost(Kit.box(c, 0, 0, 0, size + 0.1, size + 0.1, size * 0.18, ribbon))
	Kit.ghost(Kit.box(c, 0, 0, 0, size * 0.18, size + 0.1, size + 0.1, ribbon))
	Kit.ghost(Kit.ball(c, 0, size + 0.2, 0, size * 0.3, ribbon))
end

-- A wooden sled leaning on the snow (CanCollide off: it would snag feet).
function Kit.sled(parent: Instance, x: number, z: number, yaw: number, color: Color3)
	local c = Kit.ctx(parent, x, z, yaw)
	for _, side in { -1, 1 } do
		Kit.ghost(Kit.box(c, side * 0.9, 0.2, 0, 0.3, 0.3, 5.2, C.black))
		Kit.ghost(Kit.box(c, side * 0.9, 0.5, -2.6, 0.3, 0.9, 0.3, C.black))
	end
	for i = 0, 3 do
		Kit.ghost(Kit.box(c, 0, 0.8, -1.8 + i * 1.2, 2.6, 0.3, 0.9, color, M.WoodPlanks))
	end
end

-- Candy-striped pole with a ball on top.
function Kit.candyCane(parent: Instance, x: number, z: number, height: number)
	local c = Kit.ctx(parent, x, z)
	local n = math.floor(height / 1.2)
	for i = 0, n - 1 do
		Kit.cyl(c, 0, i * 1.2, 0, 1.2, 0.7, if i % 2 == 0 then Kit.RED else C.white).CanCollide = i == 0
	end
	Kit.ghost(Kit.ball(c, 0, n * 1.2 + 0.2, 0, 1.2, Kit.RED))
end

----------------------------------------------------------------------------
-- Buildings: walls with openings, gable roofs, chimneys
----------------------------------------------------------------------------

export type Opening = {
	kind: "window" | "door",
	at: number, -- centre along the wall, from the wall's middle
	width: number,
	bottom: number,
	top: number,
}

-- One wall along local x, centred at (cx, cz) in `c`, turned `yaw` (0 = along x).
-- Solid slabs between the openings; windows get glass and a frame, doors only a
-- frame. `outward` is +1 or -1: which local side of the wall faces outside.
function Kit.wall(
	c: Ctx,
	cx: number,
	cz: number,
	yaw: number,
	length: number,
	height: number,
	thick: number,
	color: Color3,
	mat: Enum.Material,
	trim: Color3,
	openings: { Opening },
	outward: number,
	y0: number?
)
	local wc = Kit.sub(c, cx, y0 or 0, cz, yaw)
	local sorted = table.clone(openings)
	table.sort(sorted, function(a: Opening, b: Opening)
		return a.at < b.at
	end)
	local function slab(a: number, b: number, y: number, h: number)
		if b - a > 0.05 and h > 0.05 then
			Kit.box(wc, (a + b) / 2, y, 0, b - a, h, thick, color, mat)
		end
	end
	local cursor = -length / 2
	for _, op in sorted do
		local left, right = op.at - op.width / 2, op.at + op.width / 2
		local h = op.top - op.bottom
		slab(cursor, left, 0, height)
		slab(left, right, 0, op.bottom)
		slab(left, right, op.top, height - op.top)
		cursor = right
		local zf = outward * (thick / 2 + 0.15)
		Kit.box(wc, op.at, op.top, zf, op.width + 1.2, 0.6, 0.5, trim)
		Kit.box(wc, op.at - op.width / 2 - 0.25, op.bottom, zf, 0.5, h, 0.5, trim)
		Kit.box(wc, op.at + op.width / 2 + 0.25, op.bottom, zf, 0.5, h, 0.5, trim)
		if op.kind == "window" then
			Kit.glassy(Kit.box(wc, op.at, op.bottom, 0, op.width, h, 0.2, C.glass), 0.45)
			Kit.box(wc, op.at, op.bottom - 0.4, outward * (thick / 2 + 0.3), op.width + 1.2, 0.4, 0.9, trim)
			Kit.box(wc, op.at, op.bottom, outward * (thick / 2 + 0.1), 0.25, h, 0.3, trim)
			Kit.box(wc, op.at, op.bottom + h / 2 - 0.12, outward * (thick / 2 + 0.1), op.width, 0.25, 0.3, trim)
			Kit.ghost(
				Kit.box(wc, op.at, op.bottom - 0.05, outward * (thick / 2 + 0.3), op.width + 1.0, 0.25, 0.8, Kit.SNOW)
			)
		end
	end
	slab(cursor, length / 2, 0, height)
end

-- A gable roof, ridge along local x, with a snow blanket and fascia. `y` is the
-- eave height. Returns the ridge height.
function Kit.gableRoof(
	c: Ctx,
	w: number,
	d: number,
	y: number,
	rise: number,
	overhang: number,
	color: Color3,
	mat: Enum.Material?
): number
	local halfD = d / 2 + overhang
	local size = V(w + 2 * overhang, rise, halfD)
	Build.wedge(c.parent, c.origin * CFrame.new(0, y + rise / 2, -halfD / 2), size, color, mat)
	Build.wedge(
		c.parent,
		c.origin * CFrame.new(0, y + rise / 2, halfD / 2) * CFrame.Angles(0, math.pi, 0),
		size,
		color,
		mat
	)
	-- Snow on top: the same shape, a little higher and shorter.
	local snow = V(w + 2 * overhang - 0.8, rise, halfD)
	Kit.ghost(Build.wedge(c.parent, c.origin * CFrame.new(0, y + rise / 2 + 0.55, -halfD / 2), snow, Kit.SNOW))
	Kit.ghost(
		Build.wedge(
			c.parent,
			c.origin * CFrame.new(0, y + rise / 2 + 0.55, halfD / 2) * CFrame.Angles(0, math.pi, 0),
			snow,
			Kit.SNOW
		)
	)
	Kit.box(c, 0, y, -halfD, w + 2 * overhang, 0.5, 0.35, Kit.SNOW_SHADE)
	Kit.box(c, 0, y, halfD, w + 2 * overhang, 0.5, 0.35, Kit.SNOW_SHADE)
	return y + rise
end

-- Height of the gable roof surface at local z.
function Kit.roofHeight(y: number, rise: number, d: number, overhang: number, z: number): number
	return y + rise * (1 - math.abs(z) / (d / 2 + overhang))
end

function Kit.chimney(c: Ctx, x: number, z: number, roofY: number, rise: number, d: number, overhang: number)
	local bottom = Kit.roofHeight(roofY, rise, d, overhang, z) - 0.8
	local top = roofY + rise + 2.6
	Kit.box(c, x, bottom, z, 2.2, top - bottom, 2.2, Kit.BRICK, M.Brick)
	Kit.box(c, x, top, z, 2.8, 0.5, 2.8, C.stoneDark)
	Kit.ghost(Kit.box(c, x, top + 0.5, z, 2.6, 0.3, 2.6, Kit.SNOW))
end

return Kit
