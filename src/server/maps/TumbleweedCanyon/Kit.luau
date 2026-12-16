--!strict
-- Drawing helpers shared by Tumbleweed Canyon's areas. Everything is built in a
-- local frame (Ctx) so a building can be described once and turned to face the
-- street. Local +z is the "front"; yaw 180 turns a building to face world -z.

local Build = require(script.Parent.Parent.Build)

local V = Vector3.new

export type Ctx = { parent: Instance, origin: CFrame }

-- A doorway or window cut into a wall. `at` is the centre along the wall.
export type Opening = {
	at: number,
	width: number,
	bottom: number,
	top: number,
	glass: boolean?, -- fill with a see-through pane (windows)
	frame: Color3?, -- trim colour around the opening
}

-- Sides of a rock block that may be eroded (see Kit.strata).
export type Free = { nx: boolean?, px: boolean?, nz: boolean?, pz: boolean? }

local Kit = {}

Kit.rng = Random.new(1851)

function Kit.ctx(parent: Instance, x: number, z: number, yaw: number?): Ctx
	return { parent = parent, origin = Build.at(x, 0, z, yaw) }
end

function Kit.sub(c: Ctx, x: number, y: number, z: number, yaw: number?): Ctx
	return { parent = c.parent, origin = c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0) }
end

function Kit.model(c: Ctx, name: string): Ctx
	return { parent = Build.model(name, c.parent), origin = c.origin }
end

-- Tiny details cast no shadow and never block anyone.
function Kit.ghost<T>(part: T & BasePart): T
	part.CastShadow = false
	part.CanCollide = false
	return part
end

-- A box standing on local height y0.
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

-- A box centred at local (x, y, z).
function Kit.slab(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return Build.block(c.parent, c.origin * CFrame.new(x, y, z), V(sx, sy, sz), color, mat)
end

-- A box centred at local (x, y, z) and then turned (degrees about x, y, z).
function Kit.tilt(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	rx: number,
	ry: number,
	rz: number,
	color: Color3,
	mat: Enum.Material?
): Part
	local turn = CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
	return Build.block(c.parent, c.origin * CFrame.new(x, y, z) * turn, V(sx, sy, sz), color, mat)
end

-- A square beam from local point a to local point b.
function Kit.beam(c: Ctx, a: Vector3, b: Vector3, thick: number, color: Color3, mat: Enum.Material?): Part
	local length = (b - a).Magnitude
	local middle = (a + b) / 2
	local cframe = c.origin * CFrame.lookAt(middle, b)
	return Build.block(c.parent, cframe, V(thick, thick, length), color, mat)
end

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

-- Cylinder lying along local x, centred.
function Kit.cylX(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	length: number,
	diameter: number,
	color: Color3,
	mat: Enum.Material?
): Part
	local cf = c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	return Build.cylinder(c.parent, cf, length, diameter, color, mat)
end

-- Cylinder lying along local z, centred.
function Kit.cylZ(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	length: number,
	diameter: number,
	color: Color3,
	mat: Enum.Material?
): Part
	local cf = c.origin * CFrame.new(x, y, z) * CFrame.Angles(math.rad(90), 0, 0)
	return Build.cylinder(c.parent, cf, length, diameter, color, mat)
end

function Kit.ball(c: Ctx, x: number, y: number, z: number, d: number, color: Color3, mat: Enum.Material?): Part
	return Build.ball(c.parent, c.origin:PointToWorldSpace(V(x, y, z)), d, color, mat)
end

-- A wedge standing on y0 whose slope faces local yaw `yaw` (0 = local -z, 90 =
-- local -x, 180 = local +z). The low edge is on that side.
function Kit.wedge(
	c: Ctx,
	x: number,
	y0: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	color: Color3,
	mat: Enum.Material?
): WedgePart
	local cf = c.origin * CFrame.new(x, y0 + sy / 2, z) * CFrame.Angles(0, math.rad(yaw), 0)
	return Build.wedge(c.parent, cf, V(sx, sy, sz), color, mat)
end

function Kit.truss(c: Ctx, x: number, y0: number, z: number, height: number, color: Color3?): TrussPart
	local part = Instance.new("TrussPart")
	part.Size = V(2, height, 2)
	part.CFrame = c.origin * CFrame.new(x, y0 + height / 2, z)
	part.Anchored = true
	part.Color = color or Build.COLORS.woodDark
	part.Parent = c.parent
	return part
end

-- A small lamp: a dim neon bead with a soft warm light.
function Kit.lamp(c: Ctx, x: number, y: number, z: number, range: number?)
	local bead = Kit.ghost(Kit.slab(c, x, y, z, 0.7, 0.7, 0.7, Color3.fromRGB(255, 226, 160), Enum.Material.Neon))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 130)
	light.Range = range or 14
	light.Brightness = 0.9
	light.Shadows = false
	light.Parent = bead
end

-- A board with fixed text on its +z face (the street side of our buildings).
function Kit.sign(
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
	local board = Kit.slab(c, x, y, z, w, h, 0.4, bg)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(w * 40, h * 40)
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = fg
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Parent = gui
	return board
end

-- A straight wall along local x from x0 to x1 at depth z, standing on y0, with
-- openings cut out of it. Walls are solid; windows get a thin glass pane.
function Kit.wall(
	c: Ctx,
	x0: number,
	x1: number,
	y0: number,
	height: number,
	z: number,
	thick: number,
	color: Color3,
	mat: Enum.Material?,
	openings: { Opening }?
)
	local list: { Opening } = {}
	local given: { Opening } = openings or {}
	for _, o in given do
		table.insert(list, o)
	end
	table.sort(list, function(a: Opening, b: Opening)
		return a.at < b.at
	end)
	local cursor = x0
	local top = y0 + height
	for _, o in list do
		local left, right = o.at - o.width / 2, o.at + o.width / 2
		if left > cursor + 0.05 then
			Kit.box(c, (cursor + left) / 2, y0, z, left - cursor, height, thick, color, mat)
		end
		if o.bottom > y0 + 0.05 then
			Kit.box(c, o.at, y0, z, o.width, o.bottom - y0, thick, color, mat)
		end
		if o.top < top - 0.05 then
			Kit.box(c, o.at, o.top, z, o.width, top - o.top, thick, color, mat)
		end
		if o.frame then
			local f = o.frame
			local fh = o.top - o.bottom
			Kit.ghost(Kit.box(c, left - 0.25, o.bottom, z, 0.5, fh, thick + 0.3, f))
			Kit.ghost(Kit.box(c, right + 0.25, o.bottom, z, 0.5, fh, thick + 0.3, f))
			Kit.ghost(Kit.box(c, o.at, o.top, z, o.width + 1, 0.5, thick + 0.3, f))
			if o.glass then
				Kit.ghost(Kit.box(c, o.at, o.bottom - 0.3, z, o.width + 1, 0.4, thick + 0.5, f))
			end
		end
		if o.glass then
			local pane = Kit.slab(
				c,
				o.at,
				(o.bottom + o.top) / 2,
				z,
				o.width,
				o.top - o.bottom,
				0.2,
				Build.COLORS.glass,
				Enum.Material.Glass
			)
			pane.Transparency = 0.55
			pane.CastShadow = false
		end
		cursor = right
	end
	if x1 > cursor + 0.05 then
		Kit.box(c, (cursor + x1) / 2, y0, z, x1 - cursor, height, thick, color, mat)
	end
end

-- Thin vertical boards over a wall face, so a plain wall reads as planks.
function Kit.planks(
	c: Ctx,
	x0: number,
	x1: number,
	y0: number,
	height: number,
	z: number,
	spacing: number,
	color: Color3,
	skip: { { number } }?
)
	local x = x0 + spacing / 2
	while x < x1 do
		local blocked = false
		for _, range in skip or {} do
			if x > range[1] - 0.6 and x < range[2] + 0.6 then
				blocked = true
			end
		end
		if not blocked then
			Kit.ghost(Kit.box(c, x, y0, z, 0.25, height, 0.25, color, Enum.Material.Wood))
		end
		x += spacing
	end
end

-- A target spot in local coordinates, facing local point (lookX, lookZ) at its own height.
function Kit.spotAt(
	c: Ctx,
	spots: { Build.Spot },
	tier: Build.Tier,
	x: number,
	y: number,
	z: number,
	lookX: number,
	lookZ: number,
	post: boolean?,
	motion: Build.Motion?
)
	local from = c.origin:PointToWorldSpace(V(x, y, z))
	local to = c.origin:PointToWorldSpace(V(lookX, y, lookZ))
	table.insert(spots, { cframe = CFrame.lookAt(from, to), tier = tier, post = post, motion = motion })
end

-- A target spot in world coordinates.
function Kit.spot(
	spots: { Build.Spot },
	tier: Build.Tier,
	x: number,
	y: number,
	z: number,
	lookX: number,
	lookZ: number,
	post: boolean?,
	motion: Build.Motion?
)
	table.insert(spots, {
		cframe = CFrame.lookAt(V(x, y, z), V(lookX, y, lookZ)),
		tier = tier,
		post = post,
		motion = motion,
	})
end

function Kit.slide(amount: number, period: number): Build.Motion
	return { kind = "slide", amount = amount, period = period }
end

function Kit.bob(amount: number, period: number): Build.Motion
	return { kind = "bob", amount = amount, period = period }
end

-- A ramp in world space: footprint centre (cx, cz), `width` across, climbing
-- `rise` over `run` in the axis direction (dx, dz); standing on y0.
function Kit.ramp(
	parent: Instance,
	cx: number,
	y0: number,
	cz: number,
	width: number,
	rise: number,
	run: number,
	dx: number,
	dz: number,
	color: Color3,
	mat: Enum.Material?
): WedgePart
	local centre = V(cx, y0 + rise / 2, cz)
	local cf = CFrame.lookAt(centre, centre - V(dx, 0, dz))
	return Build.wedge(parent, cf, V(width, rise, run), color, mat)
end

-- Stacked bands of rock from y0 to y1 over x0..x1, z0..z1. Sides listed in `free`
-- may be eroded (each band pulled in by up to `jitter` studs); the others stay
-- flush so ramps and neighbouring pieces meet them. The top band is always full.
function Kit.strata(
	parent: Instance,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y0: number,
	y1: number,
	palette: { Color3 },
	free: Free,
	jitter: number,
	mat: Enum.Material?
)
	local rng = Kit.rng
	local y = y0
	local colorIndex = rng:NextInteger(1, #palette)
	while y < y1 - 0.01 do
		local thick = math.min(rng:NextNumber(3, 6.5), y1 - y)
		if y1 - y - thick < 2 then
			thick = y1 - y
		end
		local isTop = y + thick >= y1 - 0.01
		local function pull(on: boolean?): number
			if on and not isTop and jitter > 0 then
				return rng:NextNumber(0, jitter)
			end
			return 0
		end
		local ax0, ax1 = x0 + pull(free.nx), x1 - pull(free.px)
		local az0, az1 = z0 + pull(free.nz), z1 - pull(free.pz)
		colorIndex = (colorIndex + rng:NextInteger(1, #palette - 1) - 1) % #palette + 1
		Build.block(
			parent,
			CFrame.new((ax0 + ax1) / 2, y + thick / 2, (az0 + az1) / 2),
			V(ax1 - ax0, thick, az1 - az0),
			palette[colorIndex],
			mat
		)
		y += thick
	end
end

return Kit
