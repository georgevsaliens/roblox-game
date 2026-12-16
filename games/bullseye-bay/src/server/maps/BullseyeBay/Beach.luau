--!strict
-- Beach and dock, south side. Footprint: x -60..60, z 55..190 (dock over water past z 168).
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).
--
-- Layout, north to south:
--   z 55..95    seaside grass strip: arch, snack shack, ice-cream cart, lifeguard tower,
--               showers, bike rack, picnic tables, bushes and flowers.
--   z 95..159   sand: umbrellas, towels, sandcastles, volleyball, palms, deck chairs, boat.
--   z 150..190  a wooden dock out over the sea with a boathouse, a sailboat and buoys.
-- A raised boardwalk (x -5..5) carries the road from z = 55 all the way to the dock.

local Build = require(script.Parent.Parent.Build)

local C = Build.COLORS
local MAT = Enum.Material
local V3 = Vector3.new
local PI = math.pi

local DECK_Y = 1.5 -- top of the dock deck
local WALK_Y = 0.6 -- top of the boardwalk planks
local SAND_SHADE = Color3.fromRGB(224, 196, 128)

local Beach = {}

type Gap = { a: number, b: number, bottom: number, top: number }

-- ---------------------------------------------------------------------------
-- Local helpers
-- ---------------------------------------------------------------------------

local function box(
	parent: Instance,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.block(parent, CFrame.new(x, y, z), V3(sx, sy, sz), color, material)
end

-- A box standing on `y0` (its bottom face), centred on x and z.
local function slab(
	parent: Instance,
	x: number,
	y0: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	material: Enum.Material?
): Part
	return box(parent, x, y0 + sy / 2, z, sx, sy, sz, color, material)
end

-- Marks a part as a tiny detail: no collision, no shadow.
local function tiny<T>(part: T & BasePart): T
	part.CanCollide = false
	part.CastShadow = false
	return part
end

-- A square beam running from point a to point b.
local function beam(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	thick: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.block(parent, CFrame.lookAt((a + b) / 2, b), V3(thick, thick, (b - a).Magnitude), color, material)
end

-- A round pole running from point a to point b (not for exactly vertical runs).
local function limb(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(-PI / 2, 0, 0)
	return Build.cylinder(parent, cf, (b - a).Magnitude, diameter, color, material)
end

-- A vertical pole standing on y0.
local function pole(
	parent: Instance,
	x: number,
	y0: number,
	z: number,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.cylinder(parent, CFrame.new(x, y0 + height / 2, z), height, diameter, color, material)
end

-- A flat tilted block from a to b, `width` wide (fronds, sails, awnings).
local function flat(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	width: number,
	thick: number,
	color: Color3,
	material: Enum.Material?
): Part
	return Build.block(parent, CFrame.lookAt((a + b) / 2, b), V3(width, thick, (b - a).Magnitude), color, material)
end

-- A straight axis-aligned wall from (x1, z1) to (x2, z2) with openings cut out.
local function wall(
	parent: Instance,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	y0: number,
	height: number,
	thickness: number,
	color: Color3,
	material: Enum.Material?,
	gaps: { Gap }?
)
	local alongX = z1 == z2
	local lo = if alongX then math.min(x1, x2) else math.min(z1, z2)
	local hi = if alongX then math.max(x1, x2) else math.max(z1, z2)
	local fixed = if alongX then z1 else x1
	local function piece(a: number, b: number, ya: number, yb: number)
		if b - a < 0.05 or yb - ya < 0.05 then
			return
		end
		if alongX then
			box(parent, (a + b) / 2, (ya + yb) / 2, fixed, b - a, yb - ya, thickness, color, material)
		else
			box(parent, fixed, (ya + yb) / 2, (a + b) / 2, thickness, yb - ya, b - a, color, material)
		end
	end
	local sorted: { Gap } = {}
	for _, gap in gaps or {} do
		table.insert(sorted, gap)
	end
	table.sort(sorted, function(p: Gap, q: Gap)
		return p.a < q.a
	end)
	local cursor = lo
	for _, gap in sorted do
		piece(cursor, gap.a, y0, y0 + height)
		piece(gap.a, gap.b, y0, gap.bottom)
		piece(gap.a, gap.b, gap.top, y0 + height)
		cursor = gap.b
	end
	piece(cursor, hi, y0, y0 + height)
end

-- A painted frame around an opening cut by wall(). `window` adds a sill and mullions.
local function frameGap(
	parent: Instance,
	alongX: boolean,
	fixed: number,
	gap: Gap,
	depth: number,
	color: Color3,
	window: boolean
)
	local t = 0.45
	local function strip(a1: number, a2: number, y1: number, y2: number)
		if alongX then
			box(parent, (a1 + a2) / 2, (y1 + y2) / 2, fixed, a2 - a1, y2 - y1, depth, color)
		else
			box(parent, fixed, (y1 + y2) / 2, (a1 + a2) / 2, depth, y2 - y1, a2 - a1, color)
		end
	end
	strip(gap.a - t, gap.b + t, gap.top, gap.top + t)
	strip(gap.a - t, gap.a, gap.bottom, gap.top)
	strip(gap.b, gap.b + t, gap.bottom, gap.top)
	if window then
		strip(gap.a - t, gap.b + t, gap.bottom - t, gap.bottom)
		local mid = (gap.a + gap.b) / 2
		strip(mid - 0.12, mid + 0.12, gap.bottom, gap.top)
		strip(gap.a, gap.b, (gap.bottom + gap.top) / 2 - 0.12, (gap.bottom + gap.top) / 2 + 0.12)
	end
end

-- A gable roof over a w x d building. Ridge runs along X when ridgeX, else along Z.
local function gable(
	parent: Instance,
	cx: number,
	baseY: number,
	cz: number,
	w: number,
	d: number,
	rise: number,
	overhang: number,
	ridgeX: boolean,
	color: Color3,
	material: Enum.Material?
)
	if ridgeX then
		local run = d / 2 + overhang
		local len = w + overhang * 2
		Build.wedge(parent, CFrame.new(cx, baseY + rise / 2, cz - run / 2), V3(len, rise, run), color, material)
		Build.wedge(
			parent,
			CFrame.new(cx, baseY + rise / 2, cz + run / 2) * CFrame.Angles(0, PI, 0),
			V3(len, rise, run),
			color,
			material
		)
	else
		local run = w / 2 + overhang
		local len = d + overhang * 2
		Build.wedge(
			parent,
			CFrame.new(cx - run / 2, baseY + rise / 2, cz) * CFrame.Angles(0, PI / 2, 0),
			V3(len, rise, run),
			color,
			material
		)
		Build.wedge(
			parent,
			CFrame.new(cx + run / 2, baseY + rise / 2, cz) * CFrame.Angles(0, -PI / 2, 0),
			V3(len, rise, run),
			color,
			material
		)
	end
end

-- A walk-up ramp. `dir` is the horizontal direction you walk to climb it.
local function ramp(
	parent: Instance,
	x: number,
	y0: number,
	z: number,
	width: number,
	rise: number,
	run: number,
	dir: Vector3,
	color: Color3,
	material: Enum.Material?
): WedgePart
	local pos = V3(x, y0 + rise / 2, z)
	return Build.wedge(parent, CFrame.lookAt(pos, pos - dir), V3(width, rise, run), color, material)
end

local function ladder(parent: Instance, x: number, y0: number, z: number, height: number): TrussPart
	local truss = Instance.new("TrussPart")
	truss.Size = V3(2, height, 2)
	truss.CFrame = CFrame.new(x, y0 + height / 2, z)
	truss.Anchored = true
	truss.Color = C.woodLight
	truss.Material = MAT.Wood
	truss.Parent = parent
	return truss
end

-- A board with fixed text on its front face (and on the back too when `both`).
local function signBoard(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	text: string,
	bg: Color3,
	fg: Color3,
	both: boolean
): Part
	local board = Build.block(parent, cf, size, bg)
	for _, face in if both then { Enum.NormalId.Front, Enum.NormalId.Back } else { Enum.NormalId.Front } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextColor3 = fg
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.Parent = gui
	end
	return board
end

-- A flat rail with posts between two points at the same height, on a surface at y.
local function railing(
	parent: Instance,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	y: number,
	color: Color3,
	spacing: number
)
	local a, b = V3(x1, y, z1), V3(x2, y, z2)
	local length = (b - a).Magnitude
	local count = math.max(1, math.round(length / spacing))
	for i = 0, count do
		local p = a:Lerp(b, i / count)
		slab(parent, p.X, y, p.Z, 0.45, 3.2, 0.45, color, MAT.Wood)
	end
	beam(parent, a + V3(0, 3.1, 0), b + V3(0, 3.1, 0), 0.35, color, MAT.Wood)
	beam(parent, a + V3(0, 1.7, 0), b + V3(0, 1.7, 0), 0.3, color, MAT.Wood)
end

-- A hanging or standing lantern: a glowing box in a black cage. Optional light.
local function lantern(parent: Instance, x: number, y: number, z: number, light: boolean)
	local glow = box(parent, x, y, z, 0.9, 1.1, 0.9, Color3.fromRGB(255, 226, 140), MAT.Neon)
	tiny(box(parent, x, y - 0.65, z, 1.2, 0.2, 1.2, C.black))
	tiny(box(parent, x, y + 0.65, z, 1.2, 0.2, 1.2, C.black))
	if light then
		local point = Instance.new("PointLight")
		point.Color = Color3.fromRGB(255, 214, 140)
		point.Range = 22
		point.Brightness = 1.2
		point.Shadows = false
		point.Parent = glow
	end
end

-- A striped beach/cart umbrella: pole, flat canopy disc and four colour spokes.
local function umbrella(parent: Instance, o: CFrame, poleHeight: number, radius: number, stripe: Color3, base: Color3)
	Build.cylinder(parent, o * CFrame.new(0, poleHeight / 2, 0), poleHeight, 0.5, C.white)
	local top = o * CFrame.new(0, poleHeight, 0)
	Build.cylinder(parent, top * CFrame.new(0, 0.2, 0), 0.4, radius * 2, base, MAT.Fabric)
	for i = 0, 3 do
		local spoke = Build.block(
			parent,
			top * CFrame.Angles(0, i * PI / 4, 0) * CFrame.new(0, 0.45, 0),
			V3(radius * 0.34, 0.2, radius * 2 - 0.2),
			stripe,
			MAT.Fabric
		)
		spoke.CastShadow = false
	end
	Build.ball(parent, (top * CFrame.new(0, 0.7, 0)).Position, 0.9, C.yellow)
end

local function towel(parent: Instance, o: CFrame, color: Color3, stripe: Color3)
	tiny(Build.block(parent, o * CFrame.new(0, 0.1, 0), V3(2.4, 0.2, 4.6), color, MAT.Fabric))
	tiny(Build.block(parent, o * CFrame.new(0, 0.2, 0), V3(1.1, 0.2, 4.7), stripe, MAT.Fabric))
end

local function crate(parent: Instance, x: number, y0: number, z: number, size: number, yaw: number)
	local o = CFrame.new(x, y0 + size / 2, z) * CFrame.Angles(0, yaw, 0)
	Build.block(parent, o, V3(size, size, size), C.wood, MAT.WoodPlanks)
	local s = size + 0.2
	Build.block(parent, o, V3(s, 0.4, s), C.woodDark, MAT.Wood)
	Build.block(parent, o * CFrame.new(0, size * 0.4, 0), V3(s, 0.4, s), C.woodDark, MAT.Wood)
	Build.block(parent, o * CFrame.new(0, -size * 0.4, 0), V3(s, 0.4, s), C.woodDark, MAT.Wood)
end

local function barrel(parent: Instance, x: number, y0: number, z: number, color: Color3)
	Build.cylinder(parent, CFrame.new(x, y0 + 1.4, z), 2.8, 2.2, color, MAT.Wood)
	Build.cylinder(parent, CFrame.new(x, y0 + 0.7, z), 0.3, 2.3, C.black)
	Build.cylinder(parent, CFrame.new(x, y0 + 2.1, z), 0.3, 2.3, C.black)
end

local function bench(parent: Instance, o: CFrame, color: Color3)
	Build.block(parent, o * CFrame.new(0, 1.6, 0), V3(5, 0.3, 1.4), color, MAT.WoodPlanks)
	Build.block(parent, o * CFrame.new(0, 2.8, 0.6), V3(5, 1.2, 0.3), color, MAT.WoodPlanks)
	for _, sx in { -2, 2 } do
		Build.block(parent, o * CFrame.new(sx, 0.8, 0), V3(0.4, 1.6, 1.2), C.woodDark, MAT.Wood)
	end
end

local function picnicTable(parent: Instance, o: CFrame, topColor: Color3)
	Build.block(parent, o * CFrame.new(0, 2.7, 0), V3(6, 0.4, 3), topColor, MAT.WoodPlanks)
	for _, sz in { -2.1, 2.1 } do
		Build.block(parent, o * CFrame.new(0, 1.6, sz), V3(6, 0.3, 1.1), C.woodLight, MAT.WoodPlanks)
	end
	for _, sx in { -2, 2 } do
		Build.block(parent, o * CFrame.new(sx, 1.3, 0), V3(0.5, 2.6, 4.8), C.woodDark, MAT.Wood)
	end
end

local function lampPost(parent: Instance, x: number, z: number)
	pole(parent, x, 0, z, 8, 0.6, C.black)
	Build.cylinder(parent, CFrame.new(x, 0.4, z), 0.8, 1.6, C.black)
	box(parent, x, 8.6, z, 1.5, 1.4, 1.5, Color3.fromRGB(255, 226, 140), MAT.Neon)
	box(parent, x, 9.5, z, 2.2, 0.4, 2.2, C.black)
	Build.ball(parent, V3(x, 10, z), 0.8, C.red)
end

local function bush(parent: Instance, x: number, z: number, rng: Random)
	local colors = { C.leaf, C.leafLight, C.grassDark }
	for i = 1, 3 do
		local d = rng:NextNumber(2.4, 3.8)
		local px = x + rng:NextNumber(-1.4, 1.4)
		local pz = z + rng:NextNumber(-1.4, 1.4)
		Build.ball(parent, V3(px, d * 0.42, pz), d, colors[i])
	end
end

local FLOWER_COLORS = { C.red, C.yellow, C.pink, C.white, C.orange, C.purple }

local function flowers(parent: Instance, x: number, z: number, count: number, rng: Random)
	for i = 1, count do
		local fx = x + rng:NextNumber(-3, 3)
		local fz = z + rng:NextNumber(-3, 3)
		tiny(Build.ball(parent, V3(fx, 0.5, fz), 1, FLOWER_COLORS[(i % #FLOWER_COLORS) + 1]))
	end
end

-- A palm: curved trunk of tilted rings, a crown of drooping fronds and coconuts.
local function palm(parent: Instance, x: number, z: number, height: number, bendYaw: number, bend: number)
	local segments = 6
	local dir = V3(math.cos(bendYaw), 0, math.sin(bendYaw))
	local points: { Vector3 } = {}
	for i = 0, segments do
		local t = i / segments
		table.insert(points, V3(x, 0, z) + dir * (bend * t * t) + V3(0, height * t, 0))
	end
	for i = 1, segments do
		local a, b = points[i], points[i + 1]
		local diameter = 2.0 - 0.9 * (i - 1) / segments
		limb(parent, a, b + (b - a).Unit * 0.4, diameter, if i % 2 == 0 then C.trunk else C.woodDark, MAT.Wood)
	end
	local top = points[segments + 1]
	Build.ball(parent, top + V3(0, 0.4, 0), 2, C.trunk)
	for k = 0, 5 do
		local ang = k * PI / 3 + bendYaw
		local out = V3(math.cos(ang), 0, math.sin(ang))
		local p1 = top + out * 4.4 + V3(0, 1.6, 0)
		local p2 = p1 + out * 4 + V3(0, -2.8, 0)
		local shade = if k % 2 == 0 then C.leaf else C.leafLight
		flat(parent, top + V3(0, 0.4, 0), p1, 2.6, 0.3, shade, nil)
		flat(parent, p1, p2, 1.8, 0.3, shade, nil)
	end
	for k = 0, 2 do
		local ang = k * PI * 2 / 3 + 0.5
		Build.ball(parent, top + V3(math.cos(ang) * 0.9, -0.5, math.sin(ang) * 0.9), 1, C.woodDark)
	end
end

local function deckChair(parent: Instance, o: CFrame, color: Color3)
	for _, sx in { -1.1, 1.1 } do
		Build.block(parent, o * CFrame.new(sx, 0.7, 1.1), V3(0.3, 1.4, 0.3), C.woodLight, MAT.Wood)
		Build.block(parent, o * CFrame.new(sx, 0.7, -1.1), V3(0.3, 1.4, 0.3), C.woodLight, MAT.Wood)
	end
	Build.block(parent, o * CFrame.new(0, 1.35, 0.1), V3(2.5, 0.25, 2.8), color, MAT.Fabric)
	Build.block(
		parent,
		o * CFrame.new(0, 2.3, -1.6) * CFrame.Angles(math.rad(-25), 0, 0),
		V3(2.5, 0.25, 2.8),
		color,
		MAT.Fabric
	)
	tiny(Build.block(parent, o * CFrame.new(0, 1.5, 0.1), V3(0.8, 0.2, 2.9), C.white, MAT.Fabric))
end

local function beachBall(parent: Instance, x: number, z: number, color: Color3, band: Color3)
	Build.ball(parent, V3(x, 1.2, z), 2.4, color)
	local cap = Build.cylinder(parent, CFrame.new(x, 1.2, z), 0.4, 2.42, band)
	cap.CanCollide = false
end

local function sandcastle(parent: Instance, x: number, z: number, scale: number)
	local function ring(dx: number, dz: number, h: number, d: number)
		Build.cylinder(
			parent,
			CFrame.new(x + dx * scale, h / 2 + 0.2, z + dz * scale),
			h,
			d * scale,
			SAND_SHADE,
			MAT.Sand
		)
		Build.cylinder(
			parent,
			CFrame.new(x + dx * scale, h + 0.2 + 0.3, z + dz * scale),
			0.6,
			(d + 0.4) * scale,
			C.sand,
			MAT.Sand
		)
	end
	Build.cylinder(parent, CFrame.new(x, 0.4, z), 0.8, 7 * scale, SAND_SHADE, MAT.Sand)
	ring(0, 0, 4, 3.2)
	for _, off in { { -2.4, -2.4 }, { 2.4, -2.4 }, { -2.4, 2.4 }, { 2.4, 2.4 } } do
		ring(off[1], off[2], 2.6, 1.6)
	end
	box(parent, x, 1.4, z - 1.6 * scale, 1.2 * scale, 1.6, 0.6, C.woodDark)
	tiny(box(parent, x, 6.6, z, 0.2, 2.4, 0.2, C.white))
	tiny(box(parent, x + 0.6, 7.4, z, 1.2, 0.8, 0.2, C.red))
end

-- ---------------------------------------------------------------------------
-- Boardwalk and welcome arch
-- ---------------------------------------------------------------------------

local function boardwalk(area: Instance)
	local m = Build.model("Boardwalk", area)
	-- Small ramp where the road meets the planks.
	Build.wedge(m, CFrame.new(0, 0.3, 56), V3(10, 0.6, 2), C.woodLight, MAT.WoodPlanks)
	local shades = { C.wood, C.woodLight, C.woodDark, C.wood }
	for i = 1, 24 do
		Build.block(
			m,
			CFrame.new(0, 0.3, 57 + (i - 0.5) * 3.75),
			V3(10, 0.6, 3.75),
			shades[(i % #shades) + 1],
			MAT.WoodPlanks
		)
	end
	for _, side in { -4.9, 4.9 } do
		tiny(box(m, side, 0.7, 102, 0.5, 0.2, 90, C.woodDark, MAT.Wood))
	end
	-- Rail posts with rope between them (the rope is only for looks; posts are easy to pass).
	for _, side in { -5.6, 5.6 } do
		local prev: Vector3? = nil
		for k = 0, 6 do
			local z = 62 + k * 12.4
			slab(m, side, 0, z, 0.6, 2.6, 0.6, C.woodDark, MAT.Wood)
			Build.ball(m, V3(side, 2.8, z), 0.9, C.white)
			local here = V3(side, 2.2, z)
			if prev then
				tiny(beam(m, prev, here, 0.25, C.cream, MAT.Fabric))
			end
			prev = here
		end
	end
	for _, z in { 80, 112, 142 } do
		lampPost(m, -7, z)
		lampPost(m, 7, z)
	end
end

local function archway(area: Instance)
	local m = Build.model("WelcomeArch", area)
	for _, side in { -7, 7 } do
		slab(m, side, 0, 63, 1.4, 12, 1.4, C.woodDark, MAT.Wood)
		slab(m, side, 0, 63, 2.4, 1, 2.4, C.stoneDark, MAT.Cobblestone)
		for k = 0, 2 do
			box(m, side, 3 + k * 3, 63, 1.8, 0.4, 1.8, if k % 2 == 0 then C.red else C.white)
		end
	end
	signBoard(m, CFrame.new(0, 12.6, 63), V3(17, 3.6, 0.8), "SUNNY SANDS", C.teal, C.white, true)
	box(m, 0, 14.7, 63, 17.6, 0.6, 1.4, C.woodDark, MAT.Wood)
	Build.ball(m, V3(-7, 13.4, 63), 2.2, C.yellow)
	Build.ball(m, V3(7, 13.4, 63), 2.2, C.yellow)
	-- Bunting between the posts' tops and the sign.
	local colors = { C.red, C.yellow, C.blue, C.pink, C.lime }
	for i = 0, 9 do
		local x = -7.5 + i * 1.65
		tiny(box(m, x, 10.1, 62.4, 1, 1, 0.2, colors[(i % #colors) + 1], MAT.Fabric))
	end
	tiny(beam(m, V3(-7, 10.7, 62.4), V3(7, 10.7, 62.4), 0.2, C.cream, MAT.Fabric))
end

-- ---------------------------------------------------------------------------
-- Seaside strip (z 55..95)
-- ---------------------------------------------------------------------------

local function snackShack(area: Instance)
	local m = Build.model("SnackShack", area)
	local x0, x1, z0, z1 = -34, -18, 66, 82
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local floorTop, wallH, th = 0.3, 10, 0.6

	slab(m, cx, 0, cz, 16.8, floorTop, 16.8, C.cream)
	for i = 0, 3 do
		for j = 0, 3 do
			if (i + j) % 2 == 0 then
				tiny(box(m, x0 + 2 + i * 4, floorTop + 0.05, z0 + 2 + j * 4, 4, 0.1, 4, C.red))
			end
		end
	end

	local door: Gap = { a = -30, b = -23, bottom = floorTop, top = 8.8 }
	local serving: Gap = { a = 70, b = 78, bottom = 4, top = 8 }
	local westWin: Gap = { a = 72, b = 76, bottom = 4, top = 8 }
	local southWin: Gap = { a = -29, b = -23, bottom = 4.3, top = 8 }
	wall(m, x0, z0, x1, z0, floorTop, wallH, th, C.cream, nil, { door })
	wall(m, x0, z1, x1, z1, floorTop, wallH, th, C.cream, nil, { southWin })
	wall(m, x1, z0, x1, z1, floorTop, wallH, th, C.cream, nil, { serving })
	wall(m, x0, z0, x0, z1, floorTop, wallH, th, C.cream, nil, { westWin })
	-- Painted lower band and corner posts.
	tiny(box(m, -32, 1.8, z0 - 0.35, 4, 3, 0.2, C.blue))
	tiny(box(m, -20.5, 1.8, z0 - 0.35, 5, 3, 0.2, C.blue))
	tiny(box(m, cx, 1.8, z1 + 0.35, 16.4, 3, 0.2, C.blue))
	tiny(box(m, x0 - 0.35, 1.8, cz, 0.2, 3, 16, C.blue))
	tiny(box(m, x1 + 0.35, 1.8, cz, 0.2, 3, 16, C.blue))
	for _, px in { x0, x1 } do
		for _, pz in { z0, z1 } do
			slab(m, px, floorTop, pz, 1, wallH, 1, C.woodDark, MAT.Wood)
		end
	end
	frameGap(m, true, z0, door, th + 0.4, C.woodDark, false)
	frameGap(m, false, x1, serving, th + 0.4, C.red, true)
	frameGap(m, false, x0, westWin, th + 0.4, C.woodDark, true)
	frameGap(m, true, z1, southWin, th + 0.4, C.woodDark, true)

	-- Flat roof with an overhang and a front sign.
	slab(m, cx, floorTop + wallH, cz, 18.4, 0.8, 18.4, C.woodDark, MAT.Wood)
	signBoard(
		m,
		CFrame.lookAt(V3(x1 + 0.2, 12.9, cz), V3(x1 + 5, 12.9, cz)),
		V3(11, 3.2, 0.6),
		"SUNNY BITES",
		C.red,
		C.white,
		true
	)
	for _, sz in { -4.5, 4.5 } do
		box(m, x1 + 0.2, 11.6, cz + sz, 0.5, 1.4, 0.5, C.woodDark, MAT.Wood)
	end

	-- Striped awning over the serving window, with a scalloped front edge.
	for i = 0, 5 do
		local z = 68.5 + i * 2.1
		local colour = if i % 2 == 0 then C.red else C.white
		Build.block(
			m,
			CFrame.new(x1 + 2.3, 9.5, z) * CFrame.Angles(0, 0, math.rad(-14)),
			V3(5, 0.4, 2.1),
			colour,
			MAT.Fabric
		)
		tiny(box(m, x1 + 4.55, 8.65, z, 0.3, 1.1, 1.8, colour, MAT.Fabric))
	end
	-- Outside ledge and stools.
	box(m, x1 + 0.9, 3.8, 74, 1.8, 0.4, 9, C.woodLight, MAT.WoodPlanks)
	for _, sz in { 71.5, 74, 76.5 } do
		pole(m, x1 + 3.6, 0, sz, 2, 0.4, C.black)
		Build.cylinder(m, CFrame.new(x1 + 3.6, 2.2, sz), 0.5, 1.8, C.red)
	end

	-- Inside: counter, till, shelves and jars, fridge, menu, lamp.
	slab(m, -19.7, floorTop, 74, 2.6, 3.2, 11, C.teal)
	slab(m, -19.7, floorTop + 3.2, 74, 3, 0.4, 11.4, C.woodLight, MAT.WoodPlanks)
	box(m, -19.7, 4.4, 71.5, 1.4, 1, 1.4, C.black)
	box(m, -19.5, 5.4, 71.5, 0.2, 1, 1.2, C.glass, MAT.Neon)
	for _, y in { 3.5, 5.7 } do
		box(m, x0 + 1, y, 72.5, 1.4, 0.3, 9, C.woodLight, MAT.WoodPlanks)
		for j = 0, 3 do
			local colour = ({ C.red, C.yellow, C.pink, C.lime, C.orange, C.purple })[j + 1]
			Build.cylinder(m, CFrame.new(x0 + 1, y + 0.8, 69 + j * 2.2), 1.3, 1.1, colour, MAT.Glass)
		end
	end
	slab(m, x0 + 1.8, floorTop, z1 - 2, 3, 7, 3, C.white)
	tiny(box(m, x0 + 3.4, 4, z1 - 1, 0.2, 2.4, 0.3, C.stoneDark))
	signBoard(
		m,
		CFrame.lookAt(V3(-32, 6, z0 + 0.6), V3(-32, 6, z0 + 5)),
		V3(3, 2, 0.3),
		"MENU",
		C.black,
		C.yellow,
		false
	)
	box(m, -26, 9.9, cz, 0.2, 0.9, 0.2, C.black)
	lantern(m, -26, 8.8, cz, true)
	-- Outside: crates and a barrel by the wall, and a bin.
	crate(m, -35.6, 0, 70, 2.4, 0.2)
	crate(m, -35.6, 0, 73, 2, -0.1)
	crate(m, -35.5, 2.4, 70.4, 1.8, 0.4)
	barrel(m, -35.6, 0, 77, C.blue)
	Build.cylinder(m, CFrame.new(-16.6, 1.4, 83.2), 2.8, 2, C.stoneDark)
	Build.cylinder(m, CFrame.new(-16.6, 2.9, 83.2), 0.3, 2.3, C.black)
end

local function iceCreamCart(area: Instance)
	local m = Build.model("IceCreamCart", area)
	local pos = V3(13, 0, 63)
	local o = CFrame.lookAt(pos, pos + V3(-1, 0, 0))
	Build.block(m, o * CFrame.new(0, 1.9, 0), V3(6.4, 0.5, 4), C.white)
	Build.block(m, o * CFrame.new(0, 3.9, 0), V3(6, 3.5, 3.6), C.pink)
	Build.block(m, o * CFrame.new(0, 2.5, 0), V3(6.2, 0.8, 3.8), C.white)
	-- Serving window on the local front (-Z), with a ledge and tubs.
	tiny(Build.block(m, o * CFrame.new(0, 4.4, -1.85), V3(4, 1.6, 0.2), C.glass, MAT.Glass))
	Build.block(m, o * CFrame.new(0, 3.5, -2.3), V3(4.6, 0.3, 1), C.white)
	for i = 0, 3 do
		local colour = ({ C.pink, C.yellow, C.lime, C.purple })[i + 1]
		Build.cylinder(m, o * CFrame.new(-1.5 + i, 3.9, -2.3), 0.6, 0.8, colour)
	end
	for _, side in { -2.3, 2.3 } do
		Build.cylinder(m, o * CFrame.new(-1.3, 1.5, side) * CFrame.Angles(PI / 2, 0, 0), 0.5, 3, C.black)
		Build.cylinder(m, o * CFrame.new(-1.3, 1.5, side * 1.12) * CFrame.Angles(PI / 2, 0, 0), 0.2, 1.4, C.stone)
	end
	Build.block(m, o * CFrame.new(3.2, 2.6, 0), V3(0.3, 0.3, 3), C.black)
	Build.block(m, o * CFrame.new(3.9, 2.6, 1.4), V3(1.8, 0.3, 0.3), C.black)
	Build.block(m, o * CFrame.new(3.9, 2.6, -1.4), V3(1.8, 0.3, 0.3), C.black)
	Build.block(m, o * CFrame.new(-3.2, 1.4, 0), V3(0.5, 1.6, 0.5), C.stoneDark)
	umbrella(m, o * CFrame.new(0, 5.65, 0), 4.2, 4.6, C.pink, C.white)
	-- A scoop stack on top.
	local scoopBase = o * CFrame.new(0, 5.65 + 4.2 + 0.9, 0)
	Build.cylinder(m, scoopBase, 1.4, 1.6, C.woodLight, MAT.Wood)
	Build.ball(m, (scoopBase * CFrame.new(0, 1.3, 0)).Position, 2.2, C.pink)
	Build.ball(m, (scoopBase * CFrame.new(0, 2.7, 0)).Position, 1.8, C.cream)
	Build.ball(m, (scoopBase * CFrame.new(0, 3.8, 0)).Position, 0.7, C.red)
end

local function lifeguardTower(area: Instance)
	local m = Build.model("LifeguardTower", area)
	local x0, x1, z0, z1 = 30, 38, 80, 88
	local floorY = 7
	local woodHigh = C.woodLight
	-- Stilts and braces.
	for _, sx in { x0 + 0.6, x1 - 0.6 } do
		for _, sz in { z0 + 0.6, z1 - 0.6 } do
			slab(m, sx, 0, sz, 1, floorY, 1, C.woodDark, MAT.Wood)
			slab(m, sx, 0, sz, 2, 0.4, 2, C.stoneDark, MAT.Cobblestone)
		end
	end
	for _, sz in { z1 - 0.6 } do
		beam(m, V3(x0 + 0.6, 0.8, sz), V3(x1 - 0.6, 6, sz), 0.5, C.woodDark, MAT.Wood)
		beam(m, V3(x1 - 0.6, 0.8, sz), V3(x0 + 0.6, 6, sz), 0.5, C.woodDark, MAT.Wood)
	end
	for _, sx in { x0 + 0.6, x1 - 0.6 } do
		beam(m, V3(sx, 0.8, z0 + 0.6), V3(sx, 6, z1 - 0.6), 0.5, C.woodDark, MAT.Wood)
		beam(m, V3(sx, 0.8, z1 - 0.6), V3(sx, 6, z0 + 0.6), 0.5, C.woodDark, MAT.Wood)
	end
	for _, sz in { z0 + 0.6, z1 - 0.6 } do
		beam(m, V3(x0 + 0.6, 3.5, sz), V3(x1 - 0.6, 3.5, sz), 0.5, C.wood, MAT.Wood)
	end
	-- Deck.
	slab(m, 34, floorY - 0.4, 84, 8.6, 0.4, 8.6, woodHigh, MAT.WoodPlanks)
	for i = 0, 3 do
		tiny(box(m, 34, floorY + 0.05, z0 + 1 + i * 2, 8.4, 0.1, 0.2, C.woodDark))
	end
	-- Hut: three walls, open on the porch side, with windows.
	local hx0, hx1, hz0, hz1, hh = 30.5, 37.5, 83, 87.5, 7
	local sideWin: Gap = { a = 84.2, b = 86.4, bottom = floorY + 2.4, top = floorY + 5 }
	local backWin: Gap = { a = 32, b = 36, bottom = floorY + 2.4, top = floorY + 5 }
	wall(m, hx0, hz1, hx1, hz1, floorY, hh, 0.5, C.red, nil, { backWin })
	wall(m, hx0, hz0, hx0, hz1, floorY, hh, 0.5, C.white, nil, { sideWin })
	wall(m, hx1, hz0, hx1, hz1, floorY, hh, 0.5, C.white, nil, { sideWin })
	frameGap(m, true, hz1, backWin, 0.9, C.woodLight, true)
	frameGap(m, false, hx0, sideWin, 0.9, C.woodLight, true)
	frameGap(m, false, hx1, sideWin, 0.9, C.woodLight, true)
	box(m, 34, floorY + hh - 0.6, hz0, 7.6, 1.2, 0.6, C.red) -- lintel over the open front
	for _, sx in { hx0, hx1 } do
		slab(m, sx, floorY, hz0, 0.7, hh, 0.7, C.red)
	end
	-- Inside: a bench and a first-aid box.
	slab(m, 34, floorY, 86.6, 5, 1.4, 1.2, C.woodLight, MAT.WoodPlanks)
	slab(m, 36.4, floorY + 1.4, 86.6, 1.2, 0.8, 0.9, C.white)
	tiny(box(m, 36.4, floorY + 1.8, 86.14, 0.7, 0.2, 0.1, C.red))
	-- Roof deck.
	slab(m, 34, floorY + hh, 84.3, 9.6, 0.8, 10.2, C.woodDark, MAT.Wood)
	slab(m, 34, floorY + hh + 0.8, 79.4, 9.6, 0.5, 0.5, C.red)
	slab(m, 34, floorY + hh + 0.8, 89.2, 9.6, 0.5, 0.5, C.red)
	slab(m, 29.3, floorY + hh + 0.8, 84.3, 0.5, 0.5, 10.2, C.red)
	slab(m, 38.7, floorY + hh + 0.8, 84.3, 0.5, 0.5, 10.2, C.red)
	-- Flag on the roof.
	pole(m, 38, floorY + hh + 0.8, 88.5, 6, 0.3, C.white)
	local flag = Build.block(m, CFrame.new(38, floorY + hh + 6, 87.4), V3(0.2, 1.6, 2.2), C.red, MAT.Fabric)
	flag.CanCollide = false
	-- Porch railing (open at the ramp and at the ladder).
	railing(m, x0 + 0.2, z0 + 0.2, x0 + 0.2, z1 - 0.2, floorY, woodHigh, 3.4)
	railing(m, x1 - 0.2, z0 + 0.2, x1 - 0.2, 82.4, floorY, woodHigh, 3.4)
	railing(m, x1 - 0.2, 85.6, x1 - 0.2, z1 - 0.2, floorY, woodHigh, 3.4)
	railing(m, 34.4, z0 + 0.2, x1 - 0.2, z0 + 0.2, floorY, woodHigh, 3.4)
	-- Ramp up from the north, with a handrail.
	ramp(m, 32, 0, 74.5, 3.8, floorY, 11, V3(0, 0, 1), C.wood, MAT.WoodPlanks)
	for _, side in { 30.1, 33.9 } do
		for i = 0, 3 do
			local z = 70.5 + i * 3
			local surface = (z - 69) / 11 * floorY
			slab(m, side, surface, z, 0.35, 3, 0.35, woodHigh, MAT.Wood)
		end
		beam(m, V3(side, 3, 69), V3(side, floorY + 3, 80), 0.35, woodHigh, MAT.Wood)
	end
	-- Ladder on the east side.
	ladder(m, 39.2, 0, 84, floorY + 1)
	-- Life ring and signs on the front.
	local ring =
		Build.cylinder(m, CFrame.new(34, floorY + 4.5, hz0 - 0.2) * CFrame.Angles(PI / 2, 0, 0), 0.5, 2.4, C.red)
	ring.CanCollide = false
	Build.cylinder(m, CFrame.new(34, floorY + 4.5, hz0 - 0.2) * CFrame.Angles(PI / 2, 0, 0), 0.6, 1.2, C.white).CanCollide =
		false
	signBoard(
		m,
		CFrame.lookAt(V3(34, floorY + hh + 2.4, 79.6), V3(34, floorY + hh + 2.4, 70)),
		V3(7, 2.2, 0.4),
		"LIFEGUARD",
		C.red,
		C.white,
		false
	)
	slab(m, 31.5, floorY + hh + 0.8, 79.6, 0.4, 0.8, 0.4, C.woodDark)
	slab(m, 36.5, floorY + hh + 0.8, 79.6, 0.4, 0.8, 0.4, C.woodDark)
	Build.launchPad(m, Build.at(24, 0, 85), 90)
end

local function showers(area: Instance)
	local m = Build.model("Showers", area)
	local panelColors = { C.teal, C.blue, C.lime }
	for i = 0, 2 do
		local x = -48 + i * 5
		local z = 90
		local c = panelColors[i + 1]
		slab(m, x, 0, z + 1.4, 4, 7, 0.4, c, MAT.WoodPlanks)
		slab(m, x - 1.9, 0, z, 0.4, 7, 3, c, MAT.WoodPlanks)
		slab(m, x + 1.9, 0, z, 0.4, 7, 3, c, MAT.WoodPlanks)
		slab(m, x, 7, z, 4.4, 0.4, 3.4, C.white)
		slab(m, x, 0, z, 3.4, 0.25, 2.6, C.woodLight, MAT.WoodPlanks)
		pole(m, x, 0, z + 1, 8.6, 0.35, C.stone, MAT.Metal)
		beam(m, V3(x, 8.6, z + 1), V3(x, 8.6, z + 0.1), 0.35, C.stone, MAT.Metal)
		Build.cylinder(m, CFrame.new(x, 8.4, z + 0.1), 0.3, 1.6, C.stone, MAT.Metal)
		box(m, x + 0.6, 4.4, z + 1.1, 0.6, 0.6, 0.6, C.red)
		box(m, x - 0.6, 4.4, z + 1.1, 0.6, 0.6, 0.6, C.blue)
		tiny(box(m, x - 1.5, 5, z - 0.6, 0.5, 0.2, 0.6, C.black)) -- towel hook
		Build.block(m, CFrame.new(x - 1.6, 4, z - 0.5), V3(0.2, 1.8, 1.2), c, MAT.Fabric).CanCollide = false
	end
end

local function bikeRack(area: Instance)
	local m = Build.model("BikeRack", area)
	local function hoop(x: number, z: number)
		for _, sz in { -1.2, 1.2 } do
			slab(m, x, 0, z + sz, 0.3, 2.2, 0.3, C.blue, MAT.Metal)
		end
		box(m, x, 2.2, z, 0.3, 0.3, 2.7, C.blue, MAT.Metal)
	end
	local function bike(x: number, z: number, color: Color3)
		for _, sz in { -1.9, 1.9 } do
			Build.cylinder(m, CFrame.new(x, 1.4, z + sz) * CFrame.Angles(0, 0, PI / 2), 0.3, 2.8, C.black)
			Build.ball(m, V3(x, 1.4, z + sz), 0.7, C.stone)
		end
		beam(m, V3(x, 1.4, z - 1.9), V3(x, 3.4, z - 0.4), 0.3, color)
		beam(m, V3(x, 3.4, z - 0.4), V3(x, 1.4, z + 1.9), 0.3, color)
		beam(m, V3(x, 3.4, z - 0.4), V3(x, 3.6, z + 1.4), 0.3, color)
		beam(m, V3(x, 3.6, z + 1.4), V3(x, 4.3, z + 1.5), 0.3, C.black)
		box(m, x, 4.4, z + 1.5, 1.8, 0.25, 0.25, C.black)
		box(m, x, 3.75, z - 0.5, 0.5, 0.25, 1.1, C.black)
	end
	for i = 0, 4 do
		hoop(14 + i * 3.2, 88)
	end
	bike(15.6, 88, C.red)
	bike(21.9, 88, C.yellow)
	signBoard(m, CFrame.lookAt(V3(23, 5.2, 91), V3(23, 5.2, 80)), V3(4, 1.4, 0.3), "BIKES", C.blue, C.white, false)
	slab(m, 23, 0, 91, 0.3, 4.5, 0.3, C.woodDark)
end

-- ---------------------------------------------------------------------------
-- Sand (z 95..159)
-- ---------------------------------------------------------------------------

local function volleyball(area: Instance)
	local m = Build.model("Volleyball", area)
	local x0, x1, z0, z1 = -45, -27, 112, 124
	local cx = (x0 + x1) / 2
	for _, z in { z0, z1 } do
		tiny(box(m, cx, 0.1, z, x1 - x0, 0.2, 0.5, C.white))
	end
	for _, x in { x0, cx, x1 } do
		tiny(box(m, x, 0.1, (z0 + z1) / 2, 0.5, 0.2, z1 - z0, C.white))
	end
	for _, z in { 110.5, 125.5 } do
		pole(m, cx, 0, z, 7.6, 0.5, C.white)
		Build.ball(m, V3(cx, 7.7, z), 0.9, C.red)
		Build.cylinder(m, CFrame.new(cx, 0.3, z), 0.6, 2.4, C.stoneDark)
	end
	local net = box(m, cx, 5.7, 118, 0.2, 2.4, 15, C.white)
	net.Transparency = 0.6
	net.CanCollide = false
	for i = 0, 12 do
		tiny(box(m, cx, 5.7, 111.5 + i * 1.0, 0.2, 2.4, 0.2, C.white))
	end
	tiny(box(m, cx, 6.95, 118, 0.3, 0.3, 15, C.white))
	tiny(box(m, cx, 4.45, 118, 0.3, 0.3, 15, C.white))
	beachBall(m, -32, 120, C.yellow, C.red)
	-- Referee chair at the side line.
	slab(m, cx, 0, 127, 0.3, 5, 0.3, C.woodLight)
	slab(m, cx, 5, 127, 2, 0.3, 2, C.woodLight, MAT.WoodPlanks)
end

local function beachBits(area: Instance, rng: Random)
	local m = Build.model("BeachProps", area)
	-- Umbrellas with towels.
	local umbrellas = {
		{ x = -14, z = 104, color = C.red },
		{ x = -22, z = 111, color = C.blue },
		{ x = -12, z = 126, color = C.yellow },
		{ x = -30, z = 145, color = C.teal },
		{ x = 14, z = 104, color = C.orange },
		{ x = 25, z = 112, color = C.purple },
		{ x = 13, z = 122, color = C.pink },
		{ x = 38, z = 106, color = C.lime },
		{ x = 48, z = 120, color = C.red },
		{ x = 20, z = 142, color = C.blue },
		{ x = -42, z = 134, color = C.orange },
		{ x = 8, z = 146, color = C.yellow },
	}
	local towelColors = { C.pink, C.teal, C.yellow, C.lime, C.orange, C.blue }
	for i, u in umbrellas do
		local tilt = CFrame.Angles(rng:NextNumber(-0.12, 0.12), rng:NextNumber(0, PI), rng:NextNumber(-0.12, 0.12))
		umbrella(m, CFrame.new(u.x, 0, u.z) * tilt, 8.4, 4.6, u.color, C.white)
		local yaw = rng:NextNumber(0, PI)
		towel(
			m,
			CFrame.new(u.x + 4, 0, u.z + 2) * CFrame.Angles(0, yaw, 0),
			towelColors[(i % #towelColors) + 1],
			C.white
		)
		if i % 2 == 0 then
			towel(
				m,
				CFrame.new(u.x - 3, 0, u.z + 4) * CFrame.Angles(0, yaw + 1, 0),
				C.white,
				towelColors[((i + 2) % #towelColors) + 1]
			)
		end
	end
	-- Deck chairs.
	local chairs =
		{ { -16, 109, 0.1 }, { -9, 128, -0.3 }, { 17, 108, 0.2 }, { 10, 126, 0.3 }, { 14, 150, 0 }, { -28, 143, -0.2 } }
	for i, c in chairs do
		deckChair(
			m,
			CFrame.new(c[1], 0, c[2]) * CFrame.Angles(0, c[3] + PI, 0),
			({ C.red, C.blue, C.yellow, C.teal })[(i % 4) + 1]
		)
	end
	-- Beach balls.
	beachBall(m, -6.5, 112, C.pink, C.white)
	beachBall(m, 30, 118, C.blue, C.yellow)
	beachBall(m, 40, 96, C.red, C.white)
	beachBall(m, -38, 150, C.teal, C.yellow)
	beachBall(m, 12, 141, C.orange, C.white)
	beachBall(m, 21, 100, C.lime, C.red)
	-- Sandcastles.
	sandcastle(m, -14, 147, 1)
	sandcastle(m, 43, 148, 1.2)
	sandcastle(m, 7, 114, 0.9)
	-- Palms.
	palm(m, -48, 101, 14, 0.8, 4)
	palm(m, -47, 131, 13, 0.6, 3.5)
	palm(m, 49, 99, 15, 3.9, 4)
	palm(m, 50, 146, 13, 2.6, 3)
	palm(m, -38, 154, 12, 1.2, 3)
	-- A rowing boat pulled up near the water, bow to the sea.
	local o = CFrame.new(-8, 0, 153) * CFrame.Angles(0, 0.35, 0)
	Build.block(m, o * CFrame.new(0, 0.2, 0), V3(0.8, 0.4, 7), C.woodDark, MAT.Wood)
	Build.block(m, o * CFrame.new(0, 0.6, 0), V3(3.4, 0.4, 8), C.wood, MAT.WoodPlanks)
	for _, sx in { -1.8, 1.8 } do
		Build.block(
			m,
			o * CFrame.new(sx, 1.5, 0) * CFrame.Angles(0, 0, sx * -0.07),
			V3(0.4, 1.8, 8),
			C.blue,
			MAT.WoodPlanks
		)
		tiny(Build.block(m, o * CFrame.new(sx * 1.02, 1.8, 0), V3(0.4, 0.4, 8.05), C.white))
	end
	Build.block(m, o * CFrame.new(0, 1.3, 4.2), V3(2.6, 1.6, 1.2), C.blue, MAT.WoodPlanks)
	Build.block(m, o * CFrame.new(0, 1.3, 5.1), V3(1.2, 1.4, 1), C.blue, MAT.WoodPlanks)
	Build.block(m, o * CFrame.new(0, 1.4, -4.1), V3(3.2, 1.8, 0.4), C.blue, MAT.WoodPlanks)
	for _, sz in { -2.2, 0.4, 2.6 } do
		Build.block(m, o * CFrame.new(0, 1.6, sz), V3(3.4, 0.25, 0.9), C.woodLight, MAT.WoodPlanks)
	end
	Build.block(m, o * CFrame.new(1.2, 2.6, 0.5) * CFrame.Angles(0.5, 0, 0.9), V3(0.3, 0.3, 6), C.woodDark, MAT.Wood)
	Build.block(m, o * CFrame.new(-1.2, 2.6, 0.5) * CFrame.Angles(0.5, 0, -0.9), V3(0.3, 0.3, 6), C.woodDark, MAT.Wood)
	tiny(Build.cylinder(m, o * CFrame.new(0, 0.95, -2.8), 0.3, 1.4, C.cream, MAT.Fabric))
end

-- ---------------------------------------------------------------------------
-- Seaside strip dressing
-- ---------------------------------------------------------------------------

local function stripDressing(area: Instance, rng: Random)
	local m = Build.model("Strip", area)
	-- Picnic tables and benches around the shack plaza.
	picnicTable(m, CFrame.new(-11.5, 0, 63), C.red)
	picnicTable(m, CFrame.new(-11.5, 0, 88), C.blue)
	picnicTable(m, CFrame.new(-26, 0, 90), C.yellow)
	for _, z in { 70, 86 } do
		bench(m, CFrame.lookAt(V3(9.5, 0, z), V3(0, 0, z)), C.teal)
	end
	bench(m, CFrame.lookAt(V3(-9.5, 0, 78), V3(0, 0, 78)), C.orange)
	-- Bushes and flower patches.
	local spots = {
		{ -18, 61 },
		{ 18, 61 },
		{ -42, 63 },
		{ 42, 63 },
		{ 49, 72 },
		{ -49, 74 },
		{ 28, 93.5 },
		{ -40, 80 },
		{ 54, 90 },
		{ -51, 66 },
		{ 24, 70 },
		{ -16, 94 },
	}
	for i, s in spots do
		bush(m, s[1], s[2], rng)
		flowers(m, s[1] + 3.5, s[2] + 2, 2, rng)
		if i % 2 == 0 then
			flowers(m, s[1] - 3, s[2] - 2.5, 1, rng)
		end
	end
	-- A low stone planter by each arch post.
	for _, side in { -1, 1 } do
		slab(m, side * 10.5, 0, 58, 4, 1.2, 4, C.stone, MAT.Cobblestone)
		slab(m, side * 10.5, 1.2, 58, 3.4, 0.4, 3.4, C.trunk, MAT.Ground)
		flowers(m, side * 10.5, 58, 4, rng)
	end
end

-- ---------------------------------------------------------------------------
-- Dock, boathouse, sailboat, buoys
-- ---------------------------------------------------------------------------

local function dock(area: Instance)
	local m = Build.model("Dock", area)
	-- Ramp from the boardwalk up to the deck.
	ramp(m, 0, 0, 147.5, 8, DECK_Y, 3, V3(0, 0, 1), C.woodLight, MAT.WoodPlanks)
	local shades = { C.wood, C.woodLight, C.woodDark }
	-- Main pier x -4..4, z 149..180.
	for i = 0, 9 do
		Build.block(m, CFrame.new(0, 1.25, 149 + (i + 0.5) * 3.1), V3(8, 0.5, 3.1), shades[(i % 3) + 1], MAT.WoodPlanks)
	end
	for k = 0, 5 do
		box(m, 0, 0.65, 150.5 + k * 5.8, 8.6, 0.7, 0.7, C.woodDark, MAT.Wood)
	end
	for _, x in { -3.4, 0, 3.4 } do
		box(m, x, 0.65, 164.5, 0.7, 0.7, 31, C.woodDark, MAT.Wood)
	end
	-- T-head x -16..16, z 180..190.
	for i = 0, 4 do
		Build.block(m, CFrame.new(0, 1.25, 181 + i * 2), V3(32, 0.5, 2), shades[(i % 3) + 1], MAT.WoodPlanks)
	end
	for _, z in { 181, 185, 189 } do
		box(m, 0, 0.65, z, 32.6, 0.7, 0.7, C.woodDark, MAT.Wood)
	end
	for _, x in { -15, -8, 0, 8, 15 } do
		box(m, x, 0.65, 185, 0.7, 0.7, 10, C.woodDark, MAT.Wood)
	end
	-- Piles down to the seabed (below the water nobody sees the ends).
	for k = 0, 5 do
		for _, side in { -4.3, 4.3 } do
			local z = 151 + k * 5.8
			Build.cylinder(m, CFrame.new(side, -2.6, z), 10.8, 1.1, C.woodDark, MAT.Wood)
			Build.ball(m, V3(side, 2.8, z), 1.1, C.woodLight)
		end
	end
	for _, x in { -16.3, 16.3 } do
		for _, z in { 181, 189.3 } do
			Build.cylinder(m, CFrame.new(x, -2.6, z), 10.8, 1.1, C.woodDark, MAT.Wood)
			Build.ball(m, V3(x, 2.8, z), 1.1, C.woodLight)
		end
	end
	for _, x in { -8, 0, 8 } do
		for _, z in { 181, 189.3 } do
			Build.cylinder(m, CFrame.new(x, -3.5, z), 9, 1.1, C.woodDark, MAT.Wood)
		end
	end
	-- Railings. The east side is open at z 170..177 where the sailboat ties up.
	railing(m, -3.6, 150.5, -3.6, 179.5, DECK_Y, C.woodLight, 4.2)
	railing(m, 3.6, 150.5, 3.6, 169, DECK_Y, C.woodLight, 4.2)
	railing(m, 3.6, 177.5, 3.6, 179.5, DECK_Y, C.woodLight, 4.2)
	railing(m, -15.6, 180.5, -4.6, 180.5, DECK_Y, C.woodLight, 4.2)
	railing(m, 4.6, 180.5, 15.6, 180.5, DECK_Y, C.woodLight, 4.2)
	railing(m, -15.6, 181, -15.6, 189.5, DECK_Y, C.woodLight, 4.2)
	railing(m, 15.6, 181, 15.6, 189.5, DECK_Y, C.woodLight, 4.2)
	railing(m, -15.6, 189.6, -7.6, 189.6, DECK_Y, C.woodLight, 4.2)
	railing(m, 7.6, 189.6, 15.6, 189.6, DECK_Y, C.woodLight, 4.2)
	-- Rope loops between pier piles, lanterns on a few of them.
	for k = 0, 4 do
		local z = 151 + k * 5.8
		tiny(beam(m, V3(-4.3, 2.3, z), V3(-4.3, 2.3, z + 5.8), 0.25, C.cream, MAT.Fabric))
	end
	lantern(m, -4.3, 3.9, 162.6, true)
	lantern(m, 4.3, 3.9, 168.4, true)
	lantern(m, -16.3, 3.9, 181, true)
	lantern(m, 16.3, 3.9, 181, true)
	lantern(m, -4.3, 3.9, 174.2, false)
	lantern(m, 16.3, 3.9, 189.3, false)
	lantern(m, -16.3, 3.9, 189.3, false)
	-- Fishing gear along the T-head: crates, barrels, buckets, a coil of rope.
	crate(m, -13, DECK_Y, 183, 2.4, 0.2)
	crate(m, -13, DECK_Y, 185.8, 2, -0.2)
	crate(m, -13, DECK_Y + 2, 183.3, 1.6, 0.5)
	barrel(m, -13.4, DECK_Y, 188, C.red)
	barrel(m, 13, DECK_Y, 183, C.teal)
	crate(m, 13, DECK_Y, 186, 2.2, 0.1)
	Build.cylinder(m, CFrame.new(11, DECK_Y + 0.25, 188), 0.5, 2, C.cream, MAT.Fabric).CanCollide = false
	Build.cylinder(m, CFrame.new(11.8, DECK_Y + 0.5, 187.3), 1, 1.2, C.yellow).CanCollide = false
	-- A fishing rod stand on the T-head's east edge.
	beam(m, V3(14.4, DECK_Y, 186.4), V3(14.4, DECK_Y + 3, 186.4), 0.4, C.woodDark, MAT.Wood)
	beam(m, V3(14.4, DECK_Y + 3, 186.4), V3(10.5, DECK_Y + 6, 186.4), 0.2, C.black)
	signBoard(
		m,
		CFrame.lookAt(V3(-3.6, DECK_Y + 4.7, 153), V3(-3.6, DECK_Y + 4.7, 140)),
		V3(5.5, 1.8, 0.3),
		"SEA DOCK",
		C.blue,
		C.white,
		true
	)
	slab(m, -3.6, DECK_Y, 153, 0.4, 4, 0.4, C.woodDark)
end

local function boathouse(area: Instance)
	local m = Build.model("Boathouse", area)
	local x0, x1, z0, z1 = -7, 7, 182.5, 188.5
	local y0, wallH, th = DECK_Y, 10, 0.6
	local door: Gap = { a = -3.5, b = 3.5, bottom = y0, top = y0 + 8.6 }
	local sideWin: Gap = { a = 184.2, b = 187, bottom = y0 + 4, top = y0 + 7.5 }
	local backWin: Gap = { a = -5, b = -1.5, bottom = y0 + 4, top = y0 + 7.5 }
	local backWin2: Gap = { a = 1.5, b = 5, bottom = y0 + 4, top = y0 + 7.5 }
	wall(m, x0, z0, x1, z0, y0, wallH, th, C.woodLight, MAT.WoodPlanks, { door })
	wall(m, x0, z1, x1, z1, y0, wallH, th, C.woodLight, MAT.WoodPlanks, { backWin, backWin2 })
	wall(m, x0, z0, x0, z1, y0, wallH, th, C.woodLight, MAT.WoodPlanks, { sideWin })
	wall(m, x1, z0, x1, z1, y0, wallH, th, C.woodLight, MAT.WoodPlanks, { sideWin })
	frameGap(m, true, z0, door, th + 0.4, C.blue, false)
	frameGap(m, true, z1, backWin, th + 0.4, C.blue, true)
	frameGap(m, true, z1, backWin2, th + 0.4, C.blue, true)
	frameGap(m, false, x0, sideWin, th + 0.4, C.blue, true)
	frameGap(m, false, x1, sideWin, th + 0.4, C.blue, true)
	for _, px in { x0, x1 } do
		for _, pz in { z0, z1 } do
			slab(m, px, y0, pz, 1, wallH, 1, C.blue, MAT.Wood)
		end
	end
	-- Red roof, gentle slope, with a ridge beam and a small dormer vent.
	gable(m, 0, y0 + wallH, (z0 + z1) / 2, x1 - x0, z1 - z0, 2.8, 1, true, C.red, MAT.Slate)
	box(m, 0, y0 + wallH + 2.9, (z0 + z1) / 2, 15.6, 0.4, 0.6, C.woodDark, MAT.Wood)
	signBoard(
		m,
		CFrame.lookAt(V3(0, y0 + wallH + 1.1, z0 - 0.3), V3(0, y0 + wallH + 1.1, z0 - 5)),
		V3(8, 1.5, 0.4),
		"BOAT HOUSE",
		C.blue,
		C.white,
		false
	)
	-- Inside: an upturned dinghy on trestles, nets, oars, crates and a hanging lantern.
	local dz = 186.4
	for _, tx in { -2.5, 2.5 } do
		slab(m, tx, y0, dz, 0.5, 2.2, 3, C.woodDark, MAT.Wood)
	end
	Build.block(m, CFrame.new(0, y0 + 3.2, dz), V3(8, 1.4, 2.8), C.teal, MAT.WoodPlanks)
	Build.block(m, CFrame.new(-4.4, y0 + 3.2, dz), V3(1.2, 1.4, 1.8), C.teal, MAT.WoodPlanks)
	Build.block(m, CFrame.new(4.4, y0 + 3.2, dz), V3(1.2, 1.4, 1.8), C.teal, MAT.WoodPlanks)
	tiny(box(m, 0, y0 + 3.95, dz, 8.2, 0.2, 0.5, C.white))
	for i, ox in { -6.2, -5.4, -4.6 } do
		local oar = Build.block(
			m,
			CFrame.new(ox, y0 + 5, z0 + 0.7) * CFrame.Angles(0, 0, 0.1),
			V3(0.3, 7, 0.3),
			C.woodLight,
			MAT.Wood
		)
		oar.CanCollide = false
		local blade = Build.block(
			m,
			CFrame.new(ox + 0.1, y0 + 1.9, z0 + 0.7),
			V3(0.9, 1.8, 0.2),
			if i == 2 then C.red else C.blue,
			MAT.Wood
		)
		blade.CanCollide = false
	end
	local net = box(m, -6.6, y0 + 5.2, 185.8, 0.2, 3, 4, C.teal, MAT.Fabric)
	net.CanCollide = false
	crate(m, 5.4, y0, 184.2, 2.2, 0.2)
	crate(m, 5.4, y0 + 2.2, 184.4, 1.8, -0.3)
	barrel(m, -5.4, y0, 184, C.orange)
	lantern(m, 0, y0 + 8.4, 185.5, true)
	box(m, 0, y0 + 9.5, 185.5, 0.2, 1.8, 0.2, C.black)
	-- Floor mat.
	tiny(box(m, 0, y0 + 0.1, 184, 6, 0.2, 2.4, C.red, MAT.Fabric))
end

local function sailboat(area: Instance)
	local m = Build.model("Sailboat", area)
	local o = CFrame.new(8.7, 0, 172.2)
	-- Hull: stacked layers, narrow at the keel, with a stepped bow toward the open sea (+Z).
	Build.block(m, o * CFrame.new(0, -3, 0), V3(3, 1, 8), C.blue)
	Build.block(m, o * CFrame.new(0, -2, 0), V3(4.2, 1.2, 9), C.blue)
	Build.block(m, o * CFrame.new(0, -0.9, 0), V3(5, 1.2, 9.4), C.white)
	tiny(Build.block(m, o * CFrame.new(0, -1.55, 0), V3(5.05, 0.3, 9.45), C.red))
	for i, w in { 3.6, 2 } do
		Build.block(m, o * CFrame.new(0, -0.9, 4.7 + (i - 0.5) * 1.1), V3(w, 1.2, 1.1), C.white)
		Build.block(m, o * CFrame.new(0, -2, 4.7 + (i - 0.5) * 0.9), V3(w * 0.8, 1.2, 0.9), C.blue)
	end
	Build.block(m, o * CFrame.new(0, 0.35, 0.4), V3(4.2, 0.3, 9.6), C.woodLight, MAT.WoodPlanks)
	for _, sx in { -2.3, 2.3 } do
		Build.block(m, o * CFrame.new(sx, 0.8, 0), V3(0.3, 0.8, 9.4), C.white)
	end
	Build.block(m, o * CFrame.new(0, 0.8, -4.8), V3(5, 0.8, 0.3), C.white)
	-- Cabin with windows.
	Build.block(m, o * CFrame.new(0, 1.4, -2.4), V3(3.4, 1.6, 3), C.cream)
	for _, sx in { -1.72, 1.72 } do
		tiny(Build.block(m, o * CFrame.new(sx, 1.6, -2.4), V3(0.2, 0.7, 1.6), C.glass, MAT.Glass))
	end
	Build.block(m, o * CFrame.new(0, 2.35, -2.4), V3(3.8, 0.3, 3.4), C.red)
	-- Mast, boom, sails, flag.
	Build.cylinder(m, o * CFrame.new(0, 9, 1.4), 17, 0.5, C.woodLight, MAT.Wood)
	Build.block(m, o * CFrame.new(0, 3.2, -2.6), V3(0.3, 0.3, 8.4), C.woodDark, MAT.Wood)
	Build.wedge(m, o * CFrame.new(0, 9.2, -2.55), V3(0.2, 11.6, 7.7), C.white, MAT.Fabric)
	tiny(Build.wedge(m, o * CFrame.new(0.15, 5.2, -2.2), V3(0.2, 2.4, 5), C.red, MAT.Fabric))
	Build.wedge(m, o * CFrame.new(0, 7.2, 4) * CFrame.Angles(0, PI, 0), V3(0.2, 7.5, 5), C.cream, MAT.Fabric)
	Build.block(m, o * CFrame.new(0.5, 17.8, 1.4), V3(0.2, 1.4, 2.2), C.yellow, MAT.Fabric).CanCollide = false
	-- Rigging to the bow and stern, and ropes to the pier.
	tiny(beam(m, o.Position + V3(0, 17, 1.4), o.Position + V3(0, 0.8, 5.5), 0.2, C.black))
	tiny(beam(m, o.Position + V3(0, 17, 1.4), o.Position + V3(0, 0.8, -4.6), 0.2, C.black))
	tiny(beam(m, V3(4.3, 2.3, 171), V3(6.4, 0.9, 170.4), 0.25, C.cream, MAT.Fabric))
	tiny(beam(m, V3(4.3, 2.3, 177), V3(6.4, 0.9, 177.8), 0.25, C.cream, MAT.Fabric))
	Build.ball(m, V3(8.7, 1.2, 178.4), 1, C.red)
end

local function buoy(m: Instance, x: number, z: number, color: Color3)
	Build.cylinder(m, CFrame.new(x, -1.2, z), 2.6, 4.4, color)
	Build.cylinder(m, CFrame.new(x, -1, z), 0.8, 4.5, C.white)
	Build.cylinder(m, CFrame.new(x, 0.6, z), 1, 2.2, color)
	Build.cylinder(m, CFrame.new(x, 2.1, z), 2, 0.5, C.stone, MAT.Metal)
	Build.ball(m, V3(x, 3.4, z), 0.9, C.yellow).Material = MAT.Neon
	-- Rim lights so it reads from far away.
	for k = 0, 3 do
		local ang = k * PI / 2
		tiny(box(m, x + math.cos(ang) * 2.25, -0.4, z + math.sin(ang) * 2.25, 0.6, 0.6, 0.6, C.yellow, MAT.Neon))
	end
end

local function sea(area: Instance)
	local m = Build.model("Sea", area)
	buoy(m, -31, 176, C.red)
	buoy(m, 32, 183, C.orange)
	-- A small raft with barrels, a flag and a life ring.
	local rx, rz = -47, 166
	box(m, rx, -1.7, rz, 7, 0.5, 7, C.woodLight, MAT.WoodPlanks)
	for _, dx in { -2.6, 2.6 } do
		for _, dz in { -2.6, 2.6 } do
			Build.cylinder(m, CFrame.new(rx + dx, -1.9, rz + dz), 2.2, 2, C.blue)
		end
	end
	for i = 0, 2 do
		tiny(box(m, rx, -1.4, rz - 2.4 + i * 2.4, 7, 0.2, 0.3, C.woodDark))
	end
	pole(m, rx - 2.8, -1.45, rz - 2.8, 5, 0.3, C.white)
	Build.block(m, CFrame.new(rx - 2.8, 1.8, rz - 2.2), V3(0.2, 1.2, 1.6), C.red, MAT.Fabric).CanCollide = false
	Build.cylinder(m, CFrame.new(rx + 1.5, -0.9, rz + 1.2), 0.5, 2, C.red)
end

-- ---------------------------------------------------------------------------
-- Target spots
-- ---------------------------------------------------------------------------

local function facing(x: number, y: number, z: number, toX: number, toZ: number): CFrame
	return CFrame.lookAt(V3(x, y, z), V3(toX, y, toZ))
end

local function spot(cframe: CFrame, tier: Build.Tier, motion: Build.Motion?, post: boolean?): Build.Spot
	return { cframe = cframe, tier = tier, motion = motion, post = post }
end

local function targets(): { Build.Spot }
	local spots: { Build.Spot } = {}
	-- Common: on posts on the boardwalk and the sand.
	for _, c in
		{
			{ -3.4, WALK_Y + 4.5, 98, 0, 60 },
			{ 3.4, WALK_Y + 4.5, 134, 0, 100 },
			{ -22, 4.5, 134, 0, 100 },
			{ 30, 4.5, 146, 0, 110 },
			{ -40, 4.5, 99, 0, 80 },
		}
	do
		table.insert(spots, spot(facing(c[1], c[2], c[3], c[4], c[5]), "Common", nil, true))
	end
	-- Rare: slide along the dock's railing, and between the umbrellas.
	table.insert(spots, spot(facing(0, 10, 162, 0, 120), "Rare", { kind = "slide", amount = 6, period = 4 }, nil))
	table.insert(spots, spot(facing(34, 7, 130, 0, 90), "Rare", { kind = "slide", amount = 6, period = 5 }, nil))
	-- Epic: bobbing above the buoys, out at sea.
	table.insert(spots, spot(facing(-31, 8.5, 176, 0, 150), "Epic", { kind = "bob", amount = 2, period = 3 }, nil))
	table.insert(spots, spot(facing(32, 8.5, 183, 0, 150), "Epic", { kind = "bob", amount = 2, period = 3.5 }, nil))
	return spots
end

function Beach.build(parent: Instance): { Build.Spot }
	local area = Build.model("Beach", parent)
	local rng = Random.new(1984)
	boardwalk(area)
	archway(area)
	snackShack(area)
	iceCreamCart(area)
	lifeguardTower(area)
	showers(area)
	bikeRack(area)
	stripDressing(area, rng)
	volleyball(area)
	beachBits(area, rng)
	dock(area)
	boathouse(area)
	sailboat(area)
	sea(area)
	return targets()
end

return Beach
