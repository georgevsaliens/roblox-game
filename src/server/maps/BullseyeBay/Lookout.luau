--!strict
-- Lookout hill and watchtower, east side. Footprint: x 55..135, z -55..55.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).
--
-- A four-step rocky hill (top Y 3.5, 7, 10.5, then the plateau at Y 14) climbed by a
-- winding path of ramps: road -> ramp 1 -> west side of the first terrace -> ramp 2 (south)
-- -> across the second terrace -> ramp 3 (north) -> across the third -> ramp 4 -> plateau.
-- On the plateau stands the watchtower (platform at Y 29), a camp and a telescope. Around
-- the hill: a rope bridge between two outcrops, a tunnel through a rock, a waterfall into a
-- pool, a ranger hut at the foot, and a launch pad on the east side.

local Build = require(script.Parent.Parent.Build)

local C = Build.COLORS
local MAT = Enum.Material
local V3 = Vector3.new
local PI = math.pi

type Gap = { a: number, b: number, bottom: number, top: number }
type Rect = { x0: number, x1: number, z0: number, z1: number }

local ROCK_WARM = Color3.fromRGB(164, 150, 138)
local ROCK_COLORS = { C.stone, C.stoneDark, ROCK_WARM }
local FLOWER_COLORS = { C.red, C.yellow, C.pink, C.white, C.orange, C.purple }

-- The four terraces: footprint and the height of the walkable top.
local TIER_A: Rect = { x0 = 70, x1 = 124, z0 = -36, z1 = 36 }
local TIER_B: Rect = { x0 = 78, x1 = 120, z0 = -28, z1 = 28 }
local TIER_C: Rect = { x0 = 84, x1 = 118, z0 = -20, z1 = 20 }
local TIER_D: Rect = { x0 = 92, x1 = 116, z0 = -14, z1 = 14 }
local TOP_A, TOP_B, TOP_C, TOP_D = 3.5, 7, 10.5, 14

local Lookout = {}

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

local function pick<T>(list: { T }, rng: Random): T
	return list[math.min(#list, math.floor(rng:NextNumber(1, #list + 1)))]
end

local function overlaps(r: Rect, x0: number, x1: number, z0: number, z1: number): boolean
	return x0 < r.x1 and x1 > r.x0 and z0 < r.z1 and z1 > r.z0
end

local function crate(parent: Instance, x: number, y0: number, z: number, size: number, yaw: number)
	local o = CFrame.new(x, y0 + size / 2, z) * CFrame.Angles(0, yaw, 0)
	Build.block(parent, o, V3(size, size, size), C.wood, MAT.WoodPlanks)
	local s = size + 0.2
	Build.block(parent, o, V3(s, 0.4, s), C.woodDark, MAT.Wood)
	Build.block(parent, o * CFrame.new(0, size * 0.4, 0), V3(s, 0.4, s), C.woodDark, MAT.Wood)
	Build.block(parent, o * CFrame.new(0, -size * 0.4, 0), V3(s, 0.4, s), C.woodDark, MAT.Wood)
end

local function bench(parent: Instance, o: CFrame, color: Color3)
	Build.block(parent, o * CFrame.new(0, 1.6, 0), V3(5, 0.3, 1.4), color, MAT.WoodPlanks)
	Build.block(parent, o * CFrame.new(0, 2.8, 0.6), V3(5, 1.2, 0.3), color, MAT.WoodPlanks)
	for _, sx in { -2, 2 } do
		Build.block(parent, o * CFrame.new(sx, 0.8, 0), V3(0.4, 1.6, 1.2), C.woodDark, MAT.Wood)
	end
end

-- A chunky boulder resting on y0.
local function boulder(parent: Instance, x: number, y0: number, z: number, size: number, rng: Random)
	local h = size * rng:NextNumber(0.6, 0.85)
	local cf = CFrame.new(x, y0 + h / 2 - 0.15, z)
		* CFrame.Angles(rng:NextNumber(-0.15, 0.15), rng:NextNumber(0, PI), rng:NextNumber(-0.15, 0.15))
	Build.block(parent, cf, V3(size, h, size * rng:NextNumber(0.8, 1.1)), pick(ROCK_COLORS, rng), MAT.Slate)
end

local function bush(parent: Instance, x: number, y0: number, z: number, rng: Random)
	local colors = { C.leaf, C.leafLight, C.grassDark }
	for i = 1, 2 do
		local d = rng:NextNumber(2.4, 3.6)
		Build.ball(parent, V3(x + rng:NextNumber(-1, 1), y0 + d * 0.4, z + rng:NextNumber(-1, 1)), d, colors[i])
	end
end

local function flower(parent: Instance, x: number, y0: number, z: number, i: number)
	tiny(Build.ball(parent, V3(x, y0 + 0.5, z), 1, FLOWER_COLORS[(i % #FLOWER_COLORS) + 1]))
end

-- A round cartoon tree: trunk and three leaf balls.
local function tree(parent: Instance, x: number, y0: number, z: number, height: number, rng: Random)
	pole(parent, x, y0, z, height, 1.6, C.trunk, MAT.Wood)
	Build.ball(parent, V3(x, y0 + height + 1.2, z), 6.4, C.leaf)
	Build.ball(
		parent,
		V3(x + rng:NextNumber(-1.8, 1.8), y0 + height + 3.4, z + rng:NextNumber(-1.8, 1.8)),
		5,
		C.leafLight
	)
	Build.ball(parent, V3(x + 2.4, y0 + height + 0.4, z - 1.8), 4, C.grassDark)
end

-- ---------------------------------------------------------------------------
-- The hill
-- ---------------------------------------------------------------------------

-- One terrace: a stone body, a grass cap with an overhanging lip, and stone strata
-- "pillars" on the four faces (skipping `skips`, where ramps meet the face).
local function terrace(parent: Instance, r: Rect, y0: number, y1: number, rng: Random, skips: { Rect })
	local cx, cz = (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
	local bodyTop = y1 - 0.7
	box(parent, cx, (y0 + bodyTop) / 2, cz, r.x1 - r.x0, bodyTop - y0, r.z1 - r.z0, C.stone, MAT.Slate)
	box(parent, cx, y1 - 0.35, cz, r.x1 - r.x0 + 0.8, 0.7, r.z1 - r.z0 + 0.8, C.grass)
	local function clear(px0: number, px1: number, pz0: number, pz1: number): boolean
		for _, skip in skips do
			if overlaps(skip, px0, px1, pz0, pz1) then
				return false
			end
		end
		return true
	end
	for _, side in { -1, 1 } do
		local fz = if side < 0 then r.z0 else r.z1
		local x = r.x0 + 2.5
		while x < r.x1 - 5 do
			local pw = rng:NextNumber(3, 5)
			if clear(x, x + pw, fz - 1, fz + 1) then
				local ph = (bodyTop - y0) * rng:NextNumber(0.6, 0.95)
				box(parent, x + pw / 2, y0 + ph / 2, fz + side * 0.4, pw, ph, 1.2, pick(ROCK_COLORS, rng), MAT.Slate)
			end
			x += pw + rng:NextNumber(1.5, 3.5)
		end
		local fx = if side < 0 then r.x0 else r.x1
		local z = r.z0 + 2.5
		while z < r.z1 - 5 do
			local pd = rng:NextNumber(3, 5)
			if clear(fx - 1, fx + 1, z, z + pd) then
				local ph = (bodyTop - y0) * rng:NextNumber(0.6, 0.95)
				box(parent, fx + side * 0.4, y0 + ph / 2, z + pd / 2, 1.2, ph, pd, pick(ROCK_COLORS, rng), MAT.Slate)
			end
			z += pd + rng:NextNumber(1.5, 3.5)
		end
	end
end

local function hill(area: Instance, rng: Random)
	local m = Build.model("Hill", area)
	local skipsA = {
		{ x0 = 68, x1 = 72, z0 = -5, z1 = 5 }, -- ramp 1
		{ x0 = 68, x1 = 72, z0 = -28, z1 = -19 }, -- stairs
		{ x0 = 79, x1 = 89, z0 = 26, z1 = 38 }, -- ramp 2 base
	}
	terrace(m, TIER_A, 0, TOP_A, rng, skipsA)
	terrace(
		m,
		TIER_B,
		TOP_A,
		TOP_B,
		rng,
		{ { x0 = 79, x1 = 89, z0 = 26, z1 = 30 }, { x0 = 90, x1 = 104, z0 = 26, z1 = 30 } }
	)
	terrace(
		m,
		TIER_C,
		TOP_B,
		TOP_C,
		rng,
		{ { x0 = 103, x1 = 113, z0 = -22, z1 = -18 }, { x0 = 92, x1 = 102, z0 = 18, z1 = 22 } }
	)
	terrace(m, TIER_D, TOP_C, TOP_D, rng, { { x0 = 90, x1 = 94, z0 = 3.5, z1 = 12.5 } })
	-- Rocky corner knobs on the lowest terrace so it is not a plain box.
	for _, corner in { { 70, -36 }, { 124, -36 }, { 70, 36 }, { 124, 36 } } do
		local sx = if corner[1] < 100 then -1 else 1
		local sz = if corner[2] < 0 then -1 else 1
		box(m, corner[1] + sx * 1.2, 1.7, corner[2] + sz * 1.2, 5, 3.4, 5, ROCK_WARM, MAT.Slate)
		box(m, corner[1] + sx * 1.2, 3.4, corner[2] + sz * 1.2, 5.6, 0.6, 5.6, C.grassDark)
	end
	-- Grassy patches on the terrace tops.
	for _, t in
		{
			{ 74, 20, 3.5 },
			{ 86, -31, 3.5 },
			{ 120, 20, 3.5 },
			{ 84, 12, 7 },
			{ 116, -22, 7 },
			{ 88, -14, 10.5 },
			{ 112, 14, 10.5 },
			{ 98, 12, 14 },
		}
	do
		tiny(Build.cylinder(m, CFrame.new(t[1], t[3] + 0.05, t[2]), 0.2, rng:NextNumber(5, 8), C.leafLight))
	end
end

local function ramps(area: Instance)
	local m = Build.model("Paths", area)
	local pathColor = C.sand
	local function slope(x: number, y0: number, z: number, width: number, rise: number, run: number, dir: Vector3)
		ramp(m, x, y0, z, width, rise, run, dir, pathColor, MAT.Cobblestone)
		-- A log edging along both sides of the slope.
		local half = width / 2
		local side = V3(-dir.Z, 0, dir.X)
		local start = V3(x, y0, z) - dir * (run / 2)
		local stop = V3(x, y0 + rise, z) + dir * (run / 2)
		for _, s in { -1, 1 } do
			beam(
				m,
				start + side * (s * half) + V3(0, 0.3, 0),
				stop + side * (s * half) + V3(0, 0.3, 0),
				0.6,
				C.woodDark,
				MAT.Wood
			)
		end
	end
	slope(66.5, 0, 0, 7, TOP_A, 7, V3(1, 0, 0)) -- ramp 1: road to terrace A
	slope(84, TOP_A, 31.5, 7, TOP_B - TOP_A, 7, V3(0, 0, -1)) -- ramp 2: A to B
	slope(108, TOP_B, -23.5, 7, TOP_C - TOP_B, 7, V3(0, 0, 1)) -- ramp 3: B to C
	slope(88.5, TOP_C, 8, 7, TOP_D - TOP_C, 7, V3(1, 0, 0)) -- ramp 4: C to plateau
	slope(97, TOP_B, 24.25, 5, 5, 7.5, V3(0, 0, 1)) -- ramp 5: B to the first outcrop
	-- Steps from the ground up to terrace A, in the north-west corner.
	for i = 1, 7 do
		slab(
			m,
			70 - (i - 0.5) * 1.07,
			0,
			-23.5,
			1.07,
			i * 0.5,
			5,
			if i % 2 == 0 then C.stone else C.stoneDark,
			MAT.Cobblestone
		)
	end
	-- Stone-paved road end, running up to ramp 1.
	for i = 0, 3 do
		tiny(box(m, 56 + i * 2, 0.1, 0, 2, 0.2, 7, if i % 2 == 0 then C.sand else C.cream, MAT.Cobblestone))
	end
end

-- ---------------------------------------------------------------------------
-- Watchtower on the plateau
-- ---------------------------------------------------------------------------

local function watchtower(area: Instance)
	local m = Build.model("Watchtower", area)
	local cx, cz, base = 108, 0, TOP_D
	local landingTop, floorTop = 21.5, 29
	local leg = 3.7
	for _, sx in { -leg, leg } do
		for _, sz in { -leg, leg } do
			slab(m, cx + sx, base, cz + sz, 1.3, floorTop - base, 1.3, C.woodDark, MAT.Wood)
			slab(m, cx + sx, base, cz + sz, 2.6, 0.8, 2.6, C.stoneDark, MAT.Cobblestone)
		end
	end
	-- Ring beams and X braces on every face.
	for _, y in { base + 1.5, landingTop - 1, floorTop - 0.8 } do
		beam(m, V3(cx - leg, y, cz - leg), V3(cx + leg, y, cz - leg), 0.7, C.wood, MAT.Wood)
		beam(m, V3(cx - leg, y, cz + leg), V3(cx + leg, y, cz + leg), 0.7, C.wood, MAT.Wood)
		beam(m, V3(cx - leg, y, cz - leg), V3(cx - leg, y, cz + leg), 0.7, C.wood, MAT.Wood)
		beam(m, V3(cx + leg, y, cz - leg), V3(cx + leg, y, cz + leg), 0.7, C.wood, MAT.Wood)
	end
	local levels = { { base + 1.5, landingTop - 1 }, { landingTop + 0.4, floorTop - 0.8 } }
	for _, lv in levels do
		for _, s in { -leg, leg } do
			beam(m, V3(cx - leg, lv[1], cz + s), V3(cx + leg, lv[2], cz + s), 0.5, C.woodDark, MAT.Wood)
			beam(m, V3(cx + leg, lv[1], cz + s), V3(cx - leg, lv[2], cz + s), 0.5, C.woodDark, MAT.Wood)
			beam(m, V3(cx + s, lv[1], cz - leg), V3(cx + s, lv[2], cz + leg), 0.5, C.woodDark, MAT.Wood)
			beam(m, V3(cx + s, lv[1], cz + leg), V3(cx + s, lv[2], cz - leg), 0.5, C.woodDark, MAT.Wood)
		end
	end
	-- Landing (halfway) and the top platform.
	slab(m, cx, landingTop - 0.6, cz, 9, 0.6, 9, C.woodLight, MAT.WoodPlanks)
	slab(m, cx, floorTop - 0.6, cz, 10.4, 0.6, 10.4, C.woodLight, MAT.WoodPlanks)
	for i = 0, 4 do
		tiny(box(m, cx, floorTop + 0.05, cz - 4 + i * 2, 10.2, 0.2, 0.25, C.woodDark))
	end
	-- Railings, open where the ladders arrive.
	local e = 5
	railing(m, cx - e, cz - e, cx - 1.8, cz - e, floorTop, C.woodLight, 3.2)
	railing(m, cx + 1.8, cz - e, cx + e, cz - e, floorTop, C.woodLight, 3.2)
	railing(m, cx - e, cz + e, cx - 1.8, cz + e, floorTop, C.woodLight, 3.2)
	railing(m, cx + 1.8, cz + e, cx + e, cz + e, floorTop, C.woodLight, 3.2)
	railing(m, cx - e, cz - e, cx - e, cz + e, floorTop, C.woodLight, 3.2)
	railing(m, cx + e, cz - e, cx + e, cz + e, floorTop, C.woodLight, 3.2)
	local l = 4.4
	railing(m, cx - l, cz - l, cx - 1.8, cz - l, landingTop, C.wood, 3.2)
	railing(m, cx + 1.8, cz - l, cx + l, cz - l, landingTop, C.wood, 3.2)
	railing(m, cx - l, cz + l, cx - 1.8, cz + l, landingTop, C.wood, 3.2)
	railing(m, cx + 1.8, cz + l, cx + l, cz + l, landingTop, C.wood, 3.2)
	railing(m, cx - l, cz - l, cx - l, cz + l, landingTop, C.wood, 3.2)
	railing(m, cx + l, cz - l, cx + l, cz + l, landingTop, C.wood, 3.2)
	-- Ladders: ground to landing on the south, landing to platform on the north.
	ladder(m, cx, base, cz + 5.7, landingTop - base + 1.3)
	ladder(m, cx, landingTop, cz - 6.1, floorTop - landingTop + 1.3)
	-- Roof: four posts, a gentle gable roof and a ridge board.
	for _, sx in { -4.6, 4.6 } do
		for _, sz in { -4.6, 4.6 } do
			slab(m, cx + sx, floorTop, cz + sz, 1, 6.2, 1, C.woodDark, MAT.Wood)
		end
	end
	box(m, cx, 35.5, cz, 11, 0.6, 11, C.woodDark, MAT.Wood)
	gable(m, cx, 35.8, cz, 11, 11, 1.7, 1.2, true, C.red, MAT.Slate)
	box(m, cx, 37.55, cz, 12.6, 0.3, 0.5, C.woodDark, MAT.Wood)
	-- Furniture and a pair of binoculars on the island-facing (west) rail.
	slab(m, cx + 1, floorTop, cz + 1.5, 3, 2.2, 2.2, C.wood, MAT.WoodPlanks)
	local map = Build.block(
		m,
		CFrame.new(cx + 1, floorTop + 2.5, cz + 1.5) * CFrame.Angles(math.rad(-12), 0, 0),
		V3(2.6, 0.2, 1.8),
		C.cream,
		MAT.Fabric
	)
	map.CanCollide = false
	for _, sz in { -2.1, 0.7 } do
		slab(m, cx + 3, floorTop, cz + sz - 1.5, 1.2, 1.2, 1.2, C.woodDark, MAT.Wood)
	end
	pole(m, cx - 4.1, floorTop, cz + 2.4, 4, 0.4, C.black, MAT.Metal)
	for _, sz in { -0.55, 0.55 } do
		limb(m, V3(cx - 4.1, floorTop + 4, cz + 2.4 + sz), V3(cx - 6.2, floorTop + 4.4, cz + 2.4 + sz), 0.9, C.red)
	end
	signBoard(
		m,
		CFrame.lookAt(V3(cx - e - 0.3, floorTop + 2.4, cz - 3), V3(cx - e - 5, floorTop + 2.4, cz - 3)),
		V3(5.4, 1.3, 0.3),
		"LOOKOUT",
		C.red,
		C.white,
		false
	)
	lantern(m, cx, 33.6, cz, true)
	box(m, cx, 34.7, cz, 0.2, 1.7, 0.2, C.black)
end

-- ---------------------------------------------------------------------------
-- Rope bridge between two outcrops
-- ---------------------------------------------------------------------------

local function bridge(area: Instance, rng: Random)
	local m = Build.model("BridgeOutcrops", area)
	local deck = 12
	-- Outcrops: stone bodies with grass caps and a few boulders.
	for _, x0 in { 92, 112 } do
		local cx = x0 + 5
		box(m, cx, (TOP_A + deck - 0.6) / 2, 31.75, 10, deck - 0.6 - TOP_A, 7.5, C.stone, MAT.Slate)
		box(m, cx, deck - 0.3, 31.75, 10.8, 0.6, 8.3, C.grass)
		for k = 0, 2 do
			local ph = (deck - TOP_A) * rng:NextNumber(0.6, 0.9)
			box(m, x0 + 1.5 + k * 3.5, TOP_A + ph / 2, 36.2, 3.2, ph, 1.2, ROCK_COLORS[k + 1], MAT.Slate)
		end
		boulder(m, x0 + (if x0 < 100 then 8.5 else 1.5), deck, 34, 2.4, rng)
	end
	-- The bridge itself: two stringers, planks, and ropes with posts.
	local z = 32
	local x0 = 102
	for _, sz in { -1.9, 1.9 } do
		box(m, 107, deck - 0.4, z + sz, 10.4, 0.5, 0.5, C.woodDark, MAT.Wood)
	end
	local shades = { C.wood, C.woodLight, C.woodDark }
	for i = 0, 10 do
		box(m, x0 + 0.5 + i * 0.9, deck - 0.2, z, 0.85, 0.4, 4.6, shades[(i % 3) + 1], MAT.WoodPlanks)
	end
	local sag = { 0, -0.4, -0.6, -0.4, 0 }
	for _, sz in { -2.2, 2.2 } do
		for k = 0, 4 do
			local px = x0 + k * 2.5
			slab(m, px, deck, z + sz, 0.6, 3.4, 0.6, C.woodDark, MAT.Wood)
			Build.ball(m, V3(px, deck + 3.6, z + sz), 0.9, C.cream)
			if k < 4 then
				local nx = px + 2.5
				tiny(
					beam(
						m,
						V3(px, deck + 3.1 + sag[k + 1], z + sz),
						V3(nx, deck + 3.1 + sag[k + 2], z + sz),
						0.3,
						C.cream,
						MAT.Fabric
					)
				)
				tiny(
					beam(
						m,
						V3(px, deck + 1.6 + sag[k + 1], z + sz),
						V3(nx, deck + 1.6 + sag[k + 2], z + sz),
						0.3,
						C.cream,
						MAT.Fabric
					)
				)
			end
		end
	end
	signBoard(
		m,
		CFrame.lookAt(V3(100.5, deck + 3, 28.4), V3(100.5, deck + 3, 20)),
		V3(5, 1.4, 0.3),
		"SKY BRIDGE",
		C.teal,
		C.white,
		false
	)
	slab(m, 100.5, deck - 0.2, 28.4, 0.3, 2.8, 0.3, C.woodDark)
end

-- ---------------------------------------------------------------------------
-- Tunnel through a rock (south), with a hidden glade beyond
-- ---------------------------------------------------------------------------

local function cave(area: Instance, rng: Random)
	local m = Build.model("Cave", area)
	local x0, x1, z0, z1 = 78, 104, 40, 54
	local cx = (x0 + x1) / 2
	local tz, th = 47, 8.6
	local half = 3.6 -- half the tunnel's width
	-- Walls and roof of the mountain, leaving a tunnel 7.2 wide and 8.6 tall.
	box(m, cx, 7, (z0 + tz - half) / 2, x1 - x0, 14, tz - half - z0, C.stone, MAT.Slate)
	box(m, cx, 7, (z1 + tz + half) / 2, x1 - x0, 14, z1 - tz - half, C.stone, MAT.Slate)
	box(m, cx, (th + 14) / 2, tz, x1 - x0, 14 - th, half * 2, C.stoneDark, MAT.Slate)
	box(m, cx, 14.3, (z0 + z1) / 2, x1 - x0 + 0.8, 0.6, z1 - z0 + 0.8, C.grass)
	-- A second, smaller rock stacked on top.
	box(m, cx, 16.2, (z0 + z1) / 2, 18, 3.4, 9, ROCK_WARM, MAT.Slate)
	box(m, cx, 18.1, (z0 + z1) / 2, 18.8, 0.6, 9.8, C.grass)
	-- Rounded ceiling corners inside the tunnel.
	local fill = 1.6
	Build.wedge(
		m,
		CFrame.new(cx, th - fill / 2, tz - half + fill / 2) * CFrame.Angles(0, PI, 0) * CFrame.Angles(0, 0, PI),
		V3(x1 - x0, fill, fill),
		C.stoneDark,
		MAT.Slate
	)
	Build.wedge(
		m,
		CFrame.new(cx, th - fill / 2, tz + half - fill / 2) * CFrame.Angles(0, 0, PI),
		V3(x1 - x0, fill, fill),
		C.stoneDark,
		MAT.Slate
	)
	-- Strata pillars on the faces.
	for _, side in { -1, 1 } do
		local fz = if side < 0 then z0 else z1
		local px = x0 + 2
		while px < x1 - 4 do
			local pw = rng:NextNumber(3, 5)
			local ph = rng:NextNumber(6, 12)
			box(m, px + pw / 2, ph / 2, fz + side * 0.2, pw, ph, 1, pick(ROCK_COLORS, rng), MAT.Slate)
			px += pw + rng:NextNumber(1, 3)
		end
	end
	for _, ex in { x0, x1 } do
		local side = if ex < 90 then -1 else 1
		-- Doorframe blocks around each mouth.
		box(m, ex + side * 0.5, th / 2, tz - half - 0.8, 1.6, th, 1.6, C.stoneDark, MAT.Cobblestone)
		box(m, ex + side * 0.5, th / 2, tz + half + 0.8, 1.6, th, 1.6, C.stoneDark, MAT.Cobblestone)
		box(m, ex + side * 0.5, th + 0.8, tz, 1.6, 1.6, half * 2 + 3.2, C.stoneDark, MAT.Cobblestone)
		for k = 0, 2 do
			Build.ball(m, V3(ex + side * 0.9, th + 0.2, tz - 3 + k * 3), 1.6, C.leaf)
		end
		for k = 0, 3 do
			boulder(m, ex + side * 2.6, 0, tz - 5.4 + k * 3.6, rng:NextNumber(2.4, 3.6), rng)
		end
	end
	-- Inside: lanterns, a plank path, crystals and a treasure chest.
	for _, lx in { 86, 98 } do
		box(m, lx, th - 0.4, tz, 0.2, 1.1, 0.2, C.black)
		lantern(m, lx, th - 1.9, tz, true)
	end
	for i = 0, 12 do
		tiny(box(m, x0 + 1 + i * 2, 0.1, tz, 1.8, 0.2, 3.4, if i % 2 == 0 then C.woodLight else C.wood, MAT.WoodPlanks))
	end
	for k = 0, 3 do
		local crystal = Build.wedge(
			m,
			CFrame.new(100 + k * 1.1, 1.6 + (k % 2) * 0.7, tz + 2.6 + (k % 2)) * CFrame.Angles(0, k, 0),
			V3(1, 3 + (k % 2), 1),
			if k % 2 == 0 then C.purple else C.glass,
			MAT.Neon
		)
		crystal.CanCollide = false
	end
	Build.block(m, CFrame.new(94, 0.9, tz - 2.2), V3(3, 1.8, 2), C.woodDark, MAT.Wood)
	Build.cylinder(m, CFrame.new(94, 1.8, tz - 2.2) * CFrame.Angles(0, 0, PI / 2), 3, 2, C.wood, MAT.Wood)
	box(m, 94, 1.5, tz - 3.25, 0.5, 0.7, 0.2, C.yellow, MAT.Neon)
	signBoard(
		m,
		CFrame.lookAt(V3(x0 - 0.5, 11.5, tz), V3(x0 - 5, 11.5, tz)),
		V3(7, 1.8, 0.4),
		"ECHO CAVE",
		C.woodDark,
		C.cream,
		false
	)
	-- The hidden glade beyond the east mouth: flowers, a pond, a little cairn.
	box(m, 116, 0.15, 47, 9, 0.3, 6, C.water, MAT.Glass).CanCollide = false
	for k = 0, 2 do
		boulder(m, 113 + k * 0.4, k * 1.0, 47 + k * 0.2, 4 - k, rng)
	end
	for k = 1, 10 do
		flower(m, rng:NextNumber(106, 130), 0, rng:NextNumber(41, 53), k)
	end
	bush(m, 108, 0, 41.5, rng)
	bush(m, 127, 0, 52, rng)
	tree(m, 124, 0, 44, 6, rng)
end

-- ---------------------------------------------------------------------------
-- Waterfall into a pool (north)
-- ---------------------------------------------------------------------------

local function waterfall(area: Instance, rng: Random)
	local m = Build.model("Waterfall", area)
	local x0, x1, z0, z1 = 96, 126, -54, -44
	local h = 17
	local cx = (x0 + x1) / 2
	box(m, cx, (h - 0.7) / 2, (z0 + z1) / 2, x1 - x0, h - 0.7, z1 - z0, C.stone, MAT.Slate)
	box(m, cx, h - 0.35, (z0 + z1) / 2, x1 - x0 + 0.8, 0.7, z1 - z0 + 0.8, C.grass)
	local px = x0 + 1.5
	while px < x1 - 3 do
		local pw = rng:NextNumber(3, 5)
		if px + pw < 97 or px > 107.5 then
			local ph = rng:NextNumber(7, 14)
			box(m, px + pw / 2, ph / 2, z1 + 0.4, pw, ph, 1.2, pick(ROCK_COLORS, rng), MAT.Slate)
		end
		px += pw + rng:NextNumber(1, 2.5)
	end
	-- The spring on top.
	box(m, 102, h + 0.05, -49, 9, 0.4, 5, C.water, MAT.Glass).CanCollide = false
	for k = 0, 3 do
		boulder(m, 97.5 + k * 3, h, -52, 2.6, rng)
	end
	-- Falling water: glassy blue strips over the rock face, staggered, with foam.
	for i = 0, 6 do
		local top = h - 0.3
		local bottom = 1.2 + (i % 3) * 0.4
		local strip = box(
			m,
			98.6 + i * 1.2,
			(top + bottom) / 2,
			z1 - 0.2 + (i % 2) * 0.3,
			1,
			top - bottom,
			0.8,
			C.water,
			MAT.Glass
		)
		strip.Transparency = 0.3
		strip.CanCollide = false
	end
	for i = 0, 5 do
		local foam = Build.ball(m, V3(99 + i * 1.5, 1.2, z1 + 0.9), 1.8 - (i % 2) * 0.4, C.white)
		foam.CanCollide = false
	end
	-- The pool.
	local pool = box(m, 103, 0.55, -40.5, 14, 1.1, 6, C.water, MAT.Glass)
	pool.Transparency = 0.35
	pool.CanCollide = false
	for i = 0, 7 do
		boulder(m, 96.5 + i * 2, 0, -37.2, rng:NextNumber(2, 3), rng)
	end
	for _, side in { 96, 110 } do
		boulder(m, side, 0, -41.5, 3, rng)
		boulder(m, side, 0, -43, 2.4, rng)
	end
	for k = 0, 2 do
		tiny(Build.cylinder(m, CFrame.new(100 + k * 3.5, 1.15, -40 + (k % 2) * 1.4), 0.2, 2, C.leaf))
	end
	-- A ledge halfway up the cliff, carrying the rare target.
	box(m, 117, 6.4, -42.4, 12, 0.7, 3.4, C.woodDark, MAT.WoodPlanks)
	for _, sx in { 112, 122 } do
		beam(m, V3(sx, 0.4, -41.5), V3(sx, 6, -43.5), 0.7, C.woodDark, MAT.Wood)
	end
end

-- ---------------------------------------------------------------------------
-- Plateau: camp, telescope, flowers
-- ---------------------------------------------------------------------------

local function camp(area: Instance)
	local m = Build.model("Camp", area)
	local y0 = TOP_D
	-- A striped A-frame tent (solid wedges), with a dark door flap and guy ropes.
	local tx, tz = 96.5, -9.5
	gable(m, tx, y0, tz, 5, 6, 3.8, 0, false, C.red, MAT.Fabric)
	for i = 0, 2 do
		tiny(box(m, tx, y0 + 3.8 - 0.15, tz - 2.2 + i * 2.2, 0.5, 0.4, 1.1, C.white, MAT.Fabric))
	end
	box(m, tx, y0 + 1.5, tz + 3.05, 2.2, 3, 0.2, C.black, MAT.Fabric).CanCollide = false
	for _, sz in { -2.6, 2.6 } do
		for _, sx in { -1, 1 } do
			local peg = V3(tx + sx * 4, y0, tz + sz)
			tiny(beam(m, peg + V3(0, 0.3, 0), V3(tx + sx * 2.1, y0 + 2.2, tz + sz * 0.9), 0.2, C.cream, MAT.Fabric))
			tiny(box(m, peg.X, y0 + 0.4, peg.Z, 0.3, 0.8, 0.3, C.woodDark))
		end
	end
	-- Fire pit with a tripod pot over it.
	local fx, fz = 101.5, -9.5
	for i = 0, 7 do
		local a = i * PI / 4
		Build.block(
			m,
			CFrame.new(fx + math.cos(a) * 1.7, y0 + 0.4, fz + math.sin(a) * 1.7) * CFrame.Angles(0, -a, 0),
			V3(0.9, 0.8, 1.3),
			C.stoneDark,
			MAT.Slate
		)
	end
	for i = 0, 2 do
		Build.cylinder(
			m,
			CFrame.new(fx, y0 + 0.5 + (i % 2) * 0.5, fz) * CFrame.Angles(0, i * PI / 3, 0) * CFrame.Angles(0, 0, PI / 2),
			2.4,
			0.6,
			C.trunk,
			MAT.Wood
		)
	end
	local lastFlame: BasePart? = nil
	for k = 0, 2 do
		local flame = Build.wedge(
			m,
			CFrame.new(fx + (k - 1) * 0.5, y0 + 1.6 + (k % 2) * 0.4, fz) * CFrame.Angles(0, PI * k / 2, 0),
			V3(0.7, 1.8 + (k % 2), 0.9),
			if k == 1 then C.yellow else C.orange,
			MAT.Neon
		)
		flame.CanCollide = false
		lastFlame = flame
	end
	if lastFlame then
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 160, 80)
		glow.Range = 22
		glow.Brightness = 1.5
		glow.Shadows = false
		glow.Parent = lastFlame
	end
	for k = 0, 2 do
		local a = k * PI * 2 / 3 + 0.5
		beam(m, V3(fx + math.cos(a) * 2.4, y0, fz + math.sin(a) * 2.4), V3(fx, y0 + 5.4, fz), 0.3, C.woodDark, MAT.Wood)
	end
	tiny(box(m, fx, y0 + 4.9, fz, 0.2, 1.6, 0.2, C.black))
	Build.cylinder(m, CFrame.new(fx, y0 + 3.7, fz), 1.2, 1.6, C.black, MAT.Metal).CanCollide = false
	-- Log seats lying on the ground, and the packs by the tent.
	for _, seat in { { fx, fz + 4, 0 }, { fx + 3.8, fz, 1 } } do
		local yaw = if seat[3] == 1 then PI / 2 else 0
		local o = CFrame.new(seat[1], y0 + 0.7, seat[2]) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, PI / 2)
		Build.cylinder(m, o, 3.6, 1.4, C.trunk, MAT.Wood)
		Build.cylinder(m, o * CFrame.new(0, 1.82, 0), 0.2, 1.2, C.woodLight, MAT.Wood).CanCollide = false
	end
	Build.block(m, CFrame.new(tx + 1.8, y0 + 0.9, tz + 4.3), V3(1.8, 1.8, 1.2), C.orange, MAT.Fabric)
	Build.block(m, CFrame.new(tx + 1.8, y0 + 1.4, tz + 3.65), V3(1.2, 0.8, 0.3), C.red, MAT.Fabric)
	crate(m, tx - 1.2, y0, tz + 4.5, 1.8, 0.3)
	-- A lantern on a post between tent and fire.
	pole(m, 99.6, y0, -5.4, 5, 0.4, C.woodDark, MAT.Wood)
	box(m, 99.6, y0 + 5, -5.4, 1.2, 0.4, 0.4, C.woodDark, MAT.Wood)
	lantern(m, 100.2, y0 + 4.2, -5.4, true)
	-- Marshmallow sticks leaning on a log.
	for k = 0, 1 do
		local stick = beam(
			m,
			V3(fx - 2.6 + k * 0.5, y0 + 0.2, fz + 2.4),
			V3(fx - 0.8 + k * 0.4, y0 + 1.7, fz + 0.4),
			0.2,
			C.wood,
			MAT.Wood
		)
		stick.CanCollide = false
	end
end

local function telescope(area: Instance)
	local m = Build.model("Telescope", area)
	local x, z, y0 = 95.5, 0, TOP_D
	slab(m, x, y0, z, 3, 0.4, 3, C.stoneDark, MAT.Cobblestone)
	local top = V3(x, y0 + 4.2, z)
	for k = 0, 2 do
		local a = k * PI * 2 / 3 + 0.4
		beam(m, V3(x + math.cos(a) * 1.3, y0 + 0.4, z + math.sin(a) * 1.3), top, 0.3, C.woodLight, MAT.Wood)
	end
	Build.ball(m, top, 1, C.yellow, MAT.Metal)
	-- A fat striped barrel pointing west and up, over the island.
	local from = top + V3(2.2, -0.6, 0)
	local to = top + V3(-4, 1.8, 0)
	local dirv = (to - from).Unit
	local len = (to - from).Magnitude
	local shades = { C.red, C.white, C.red, C.white }
	for k = 0, 3 do
		limb(m, from + dirv * (len * k / 4), from + dirv * (len * (k + 1) / 4 + 0.05), 1.3 - k * 0.1, shades[k + 1])
	end
	limb(m, to - dirv * 0.1, to + dirv * 0.5, 1.5, C.black)
	limb(m, from - dirv * 0.7, from + dirv * 0.1, 0.6, C.black)
	signBoard(
		m,
		CFrame.lookAt(V3(x + 2.5, y0 + 2.4, z + 3.4), V3(x - 8, y0 + 2.4, z + 3.4)),
		V3(3.6, 1.2, 0.3),
		"LOOK!",
		C.yellow,
		C.black,
		false
	)
	slab(m, x + 2.5, y0, z + 3.5, 0.3, 1.8, 0.3, C.woodDark)
end

-- ---------------------------------------------------------------------------
-- Ranger hut at the foot (enterable) and the road end
-- ---------------------------------------------------------------------------

local function hut(area: Instance)
	local m = Build.model("RangerHut", area)
	local x0, x1, z0, z1 = 57, 67, 24, 34
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local fl, wallH, th = 0.4, 10.5, 0.6
	slab(m, cx, 0, cz, 10.8, fl, 10.8, C.woodLight, MAT.WoodPlanks)
	local door: Gap = { a = 59.5, b = 65.5, bottom = fl, top = 9 }
	local winS: Gap = { a = 60, b = 65, bottom = 4, top = 8 }
	local winW: Gap = { a = 27, b = 31, bottom = 4, top = 8 }
	wall(m, x0, z0, x1, z0, fl, wallH, th, C.wood, MAT.WoodPlanks, { door })
	wall(m, x0, z1, x1, z1, fl, wallH, th, C.wood, MAT.WoodPlanks, { winS })
	wall(m, x0, z0, x0, z1, fl, wallH, th, C.wood, MAT.WoodPlanks, { winW })
	wall(m, x1, z0, x1, z1, fl, wallH, th, C.wood, MAT.WoodPlanks, { winW })
	frameGap(m, true, z0, door, th + 0.4, C.cream, false)
	frameGap(m, true, z1, winS, th + 0.4, C.cream, true)
	frameGap(m, false, x0, winW, th + 0.4, C.cream, true)
	frameGap(m, false, x1, winW, th + 0.4, C.cream, true)
	for _, px in { x0, x1 } do
		for _, pz in { z0, z1 } do
			slab(m, px, fl, pz, 1, wallH, 1, C.woodDark, MAT.Wood)
		end
	end
	-- Roof with a chimney.
	gable(m, cx, fl + wallH, cz, x1 - x0, z1 - z0, 4, 1.2, true, C.blue, MAT.Slate)
	box(m, cx, fl + wallH + 4.1, cz, 12.6, 0.4, 0.6, C.woodDark, MAT.Wood)
	slab(m, 65, 12.8, 31.5, 2.4, 4.6, 2.4, C.stoneDark, MAT.Brick)
	slab(m, 65, 17.4, 31.5, 3, 0.6, 3, C.stone, MAT.Cobblestone)
	Build.cylinder(m, CFrame.new(65, 9.55, 31.5), 11.9, 0.9, C.black, MAT.Metal)
	-- Porch, bench and a stack of logs.
	slab(m, cx, 0, z0 - 1.6, 10, 0.3, 3, C.woodLight, MAT.WoodPlanks)
	bench(m, CFrame.new(58.5, 0.3, z0 - 1.8) * CFrame.Angles(0, PI, 0), C.teal)
	for r = 0, 2 do
		for k = 0, 3 - r do
			Build.cylinder(
				m,
				CFrame.new(65.8 + k * 1.3 + r * 0.65, 0.9 + r * 1.1, z0 - 2.4) * CFrame.Angles(PI / 2, 0, 0),
				2.4,
				1.2,
				C.trunk,
				MAT.Wood
			)
		end
	end
	signBoard(
		m,
		CFrame.lookAt(V3(cx, 10, z0 - 0.5), V3(cx, 10, z0 - 5)),
		V3(6, 1.3, 0.3),
		"RANGER",
		C.teal,
		C.white,
		false
	)
	-- Inside: bunk bed, table with a lantern, stove, shelf, map, rug.
	for _, bz in { 27, 31 } do
		slab(m, 58.3, fl, bz, 0.5, 6.5, 0.5, C.woodDark, MAT.Wood)
	end
	for _, bz in { 27, 31 } do
		slab(m, 62.2, fl, bz, 0.5, 6.5, 0.5, C.woodDark, MAT.Wood)
	end
	for _, by in { 2, 4.8 } do
		slab(m, 60.25, by, 29, 4.4, 0.4, 5.6, C.blue, MAT.Fabric)
		slab(m, 58.8, by + 0.4, 29, 1.4, 0.5, 2, C.white, MAT.Fabric)
	end
	slab(m, 64, fl, 28, 3.2, 2.6, 2.2, C.woodLight, MAT.WoodPlanks)
	for _, stool in { { 64, 25.6 }, { 66, 26.4 } } do
		Build.cylinder(m, CFrame.new(stool[1], 1.6, stool[2]), 1.2, 1.4, C.red, MAT.Wood)
	end
	local lamp = box(m, 64, 3.5, 28, 0.9, 1, 0.9, Color3.fromRGB(255, 226, 140), MAT.Neon)
	local point = Instance.new("PointLight")
	point.Color = Color3.fromRGB(255, 214, 140)
	point.Range = 18
	point.Brightness = 1.2
	point.Shadows = false
	point.Parent = lamp
	slab(m, 65, fl, 31.5, 2.4, 3.2, 2.4, C.black, MAT.Metal)
	for _, y in { 4.5, 6.8 } do
		box(m, 66.3, y, 29.5, 1, 0.3, 4, C.woodLight, MAT.WoodPlanks)
		for j = 0, 2 do
			Build.cylinder(
				m,
				CFrame.new(66.3, y + 0.75, 28.2 + j * 1.3),
				1.2,
				0.9,
				({ C.red, C.yellow, C.lime })[j + 1],
				MAT.Glass
			)
		end
	end
	tiny(box(m, 62.5, 0.5, 29.5, 4.4, 0.2, 3, C.red, MAT.Fabric))
end

local function foot(area: Instance, rng: Random)
	local m = Build.model("Foot", area)
	signBoard(
		m,
		CFrame.lookAt(V3(58.5, 4.8, -11), V3(48, 4.8, -11)),
		V3(8, 2.2, 0.4),
		"LOOKOUT HILL",
		C.teal,
		C.white,
		true
	)
	for _, sz in { -14.2, -7.8 } do
		slab(m, 58.5, 0, sz, 0.6, 5.6, 0.6, C.woodDark, MAT.Wood)
	end
	-- Lanterns beside the road end.
	for _, sz in { -5.6, 5.6 } do
		pole(m, 60, 0, sz, 7, 0.6, C.black)
		box(m, 60, 7.6, sz, 1.4, 1.3, 1.4, Color3.fromRGB(255, 226, 140), MAT.Neon)
		box(m, 60, 8.5, sz, 2, 0.4, 2, C.black)
	end
	-- Launch pad on the east foot, with a sign.
	Build.launchPad(m, Build.at(129.5, 0, -6), 120)
	signBoard(
		m,
		CFrame.lookAt(V3(129.5, 5, -12), V3(129.5, 5, -30)),
		V3(6, 1.6, 0.3),
		"JUMP UP!",
		C.lime,
		C.black,
		true
	)
	slab(m, 129.5, 0, -12, 0.4, 4.2, 0.4, C.woodDark)
	-- Trees, bushes and boulders around the base.
	for _, t in { { 59, -25 }, { 62, 12 }, { 62, 46 }, { 127, 22 }, { 128, 46 }, { 74, -46 }, { 90, -48 }, { 66, -38 } } do
		tree(m, t[1], 0, t[2], rng:NextNumber(5, 7), rng)
	end
	for _, b in
		{ { 58, -14 }, { 60, 16 }, { 70, 42 }, { 126, -22 }, { 130, 12 }, { 85, -44 }, { 62, -40 }, { 132, 36 } }
	do
		bush(m, b[1], 0, b[2], rng)
	end
	for _, b in
		{
			{ 66, -17 },
			{ 67, 16 },
			{ 72, 40 },
			{ 126, 28 },
			{ 132, -26 },
			{ 78, -41 },
			{ 95, -40 },
			{ 130, -40 },
			{ 60, 6 },
			{ 60, -8 },
		}
	do
		boulder(m, b[1], 0, b[2], rng:NextNumber(2.6, 4.2), rng)
	end
	for i = 1, 22 do
		local fx = rng:NextNumber(57, 133)
		local fz = rng:NextNumber(-53, 53)
		local onHill = overlaps(TIER_A, fx - 1, fx + 1, fz - 1, fz + 1)
		local blocked = overlaps({ x0 = 55, x1 = 66, z0 = -6, z1 = 6 }, fx - 1, fx + 1, fz - 1, fz + 1)
			or overlaps({ x0 = 56, x1 = 69, z0 = 22, z1 = 36 }, fx - 1, fx + 1, fz - 1, fz + 1)
			or overlaps({ x0 = 75, x1 = 106, z0 = 38, z1 = 56 }, fx - 1, fx + 1, fz - 1, fz + 1)
			or overlaps({ x0 = 94, x1 = 128, z0 = -56, z1 = -35 }, fx - 1, fx + 1, fz - 1, fz + 1)
		if not onHill and not blocked then
			flower(m, fx, 0, fz, i)
		end
	end
end

local function summit(area: Instance, rng: Random)
	local m = Build.model("Summit", area)
	-- Decorations on the terrace tops: flowers, bushes, boulders (kept off the paths).
	local function free(x: number, z: number, keepOut: { Rect }): boolean
		for _, r in keepOut do
			if overlaps(r, x - 1.2, x + 1.2, z - 1.2, z + 1.2) then
				return false
			end
		end
		return true
	end
	local keepOut: { Rect } = {
		{ x0 = 60, x1 = 72, z0 = -5, z1 = 5 },
		{ x0 = 60, x1 = 72, z0 = -28, z1 = -19 },
		{ x0 = 78, x1 = 90, z0 = 26, z1 = 37 },
		{ x0 = 90, x1 = 124, z0 = 26, z1 = 37 },
		{ x0 = 102, x1 = 114, z0 = -29, z1 = -18 },
		{ x0 = 83, x1 = 94, z0 = 3, z1 = 13 },
		{ x0 = 92, x1 = 102, z0 = 19, z1 = 29 },
		{ x0 = 66, x1 = 82, z0 = -20, z1 = -8 },
		{ x0 = 66, x1 = 82, z0 = 6, z1 = 18 },
		{ x0 = 94, x1 = 108, z0 = -21, z1 = -13 },
		{ x0 = 94, x1 = 108, z0 = 5, z1 = 15 },
		{ x0 = 93, x1 = 109, z0 = -14, z1 = -3 },
		{ x0 = 98, x1 = 118, z0 = -8, z1 = 8 },
		{ x0 = 118, x1 = 126, z0 = -12, z1 = 2 },
		{ x0 = 93, x1 = 99, z0 = -3, z1 = 3 },
		{ x0 = 93, x1 = 118, z0 = 10, z1 = 14 },
	}
	local function scatter(r: Rect, inner: Rect?, y: number, count: number, kind: string)
		local tries = 0
		local placed = 0
		while placed < count and tries < count * 20 do
			tries += 1
			local x = rng:NextNumber(r.x0 + 1.5, r.x1 - 1.5)
			local z = rng:NextNumber(r.z0 + 1.5, r.z1 - 1.5)
			local inInner = inner ~= nil and overlaps(inner, x - 1.5, x + 1.5, z - 1.5, z + 1.5)
			if not inInner and free(x, z, keepOut) then
				placed += 1
				if kind == "flower" then
					flower(m, x, y, z, placed + tries)
				elseif kind == "bush" then
					bush(m, x, y, z, rng)
				else
					boulder(m, x, y, z, rng:NextNumber(2.2, 3.8), rng)
				end
			end
		end
	end
	scatter(TIER_A, TIER_B, TOP_A, 14, "flower")
	scatter(TIER_A, TIER_B, TOP_A, 4, "bush")
	scatter(TIER_A, TIER_B, TOP_A, 4, "boulder")
	scatter(TIER_B, TIER_C, TOP_B, 12, "flower")
	scatter(TIER_B, TIER_C, TOP_B, 3, "bush")
	scatter(TIER_B, TIER_C, TOP_B, 4, "boulder")
	scatter(TIER_C, TIER_D, TOP_C, 8, "flower")
	scatter(TIER_C, TIER_D, TOP_C, 2, "bush")
	scatter(TIER_C, TIER_D, TOP_C, 3, "boulder")
	scatter(TIER_D, nil, TOP_D, 8, "flower")
	scatter(TIER_D, nil, TOP_D, 2, "bush")
	scatter(TIER_D, nil, TOP_D, 3, "boulder")
	-- A few small trees on the lower terraces.
	for _, t in { { 76, -30, TOP_A }, { 76, 30, TOP_A }, { 122, -30, TOP_A }, { 80, -24, TOP_B }, { 80, 24, TOP_B } } do
		tree(m, t[1], t[3], t[2], 4.5, rng)
	end
	-- A bench with a view on the plateau's south edge.
	bench(m, CFrame.new(113, TOP_D, 12.4) * CFrame.Angles(0, PI, 0), C.orange)
	bench(m, CFrame.new(108, TOP_D, 12.4) * CFrame.Angles(0, PI, 0), C.orange)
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
	return {
		-- Common, on posts: two on the west hillside, one on terrace C, one on the plateau.
		spot(facing(73.5, TOP_A + 4.5, -14, 40, -14), "Common", nil, true),
		spot(facing(73.5, TOP_A + 4.5, 12, 40, 12), "Common", nil, true),
		spot(facing(96, TOP_C + 4.5, -18.4, 96, -40), "Common", nil, true),
		spot(facing(100, TOP_D + 4.5, 10, 92, 10), "Common", nil, true),
		-- Rare, sliding: above the rope bridge, and along the waterfall ledge.
		spot(facing(107, 21.5, 32, 107, 10), "Rare", { kind = "slide", amount = 4.5, period = 4 }, nil),
		spot(facing(117, 12.5, -39, 117, -20), "Rare", { kind = "slide", amount = 5, period = 5 }, nil),
		-- Epic: high beside the tower roof, and beyond the tunnel.
		spot(facing(97, 33, 0, 108, 0), "Epic", { kind = "bob", amount = 2, period = 3 }, nil),
		spot(facing(114, 8, 47, 70, 47), "Epic", { kind = "bob", amount = 1.5, period = 3.5 }, nil),
	}
end

function Lookout.build(parent: Instance): { Build.Spot }
	local area = Build.model("Lookout", parent)
	local rng = Random.new(4242)
	hill(area, rng)
	ramps(area)
	watchtower(area)
	bridge(area, rng)
	cave(area, rng)
	waterfall(area, rng)
	camp(area)
	telescope(area)
	hut(area)
	foot(area, rng)
	summit(area, rng)
	return targets()
end

return Lookout
