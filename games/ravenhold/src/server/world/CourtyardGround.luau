--!strict
-- The courtyard floor: packed earth over the whole bailey (it hides the
-- terrain's patchwork), trodden and damp patches, a darker band where the
-- ground meets the curtain wall and the buildings, worn cobbled paths with
-- frayed edges between the gate, the keep, the stairs and the doors, flagstones
-- round the well, stone gutters to iron grates, cart ruts from the gate, a few
-- puddles, loose stones at the wall feet and wisps of straw. All of it is flat,
-- a few hundredths of a stud above the ground, and none of it collides.
--
-- Heights (tops): terrain 0; the earth floor 0.05; trodden patches up to 0.07;
-- the wall and building bands 0.075; path edges 0.09; cobbles 0.12 to 0.18;
-- the flagstones round the well 0.19; gutter kerbs 0.21; the keep's plaza
-- (Keep) 0.24.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)

local Ground = {}

local T = Kit.tint
local tone = Kit.tone
local v = Kit.v
local vary = Build.vary
local between = CK.between
local YARD = MapLayout.COURTYARD
local FLOOR_TOP = 0.05

-- Paths, each from a to b (x, z) and so wide. The paths past the keep keep
-- clear of its corner buttresses (x = +-23.5 from z = 29.5) and its battered
-- foot.
local PATHS: { { a: Vector2, b: Vector2, width: number } } = {
	{ a = Vector2.new(0, -43.5), b = Vector2.new(0, 13), width = 10 }, -- gate to the dais
	{ a = Vector2.new(0, 4), b = Vector2.new(-34, -37), width = 7 }, -- to the sally port
	{ a = Vector2.new(-34, -37), b = Vector2.new(-34, -43.6), width = 6 }, -- into the sally port
	{ a = Vector2.new(0, 4), b = Vector2.new(-40, -41), width = 6 }, -- to the west stairs
	{ a = Vector2.new(0, 4), b = Vector2.new(40, -41), width = 6 }, -- to the east stairs
	{ a = Vector2.new(-14, 27.6), b = Vector2.new(-26, 27.6), width = 4 }, -- west past the keep
	{ a = Vector2.new(-26, 27.6), b = Vector2.new(-40.8, 31), width = 5 }, -- to the barracks door
	{ a = Vector2.new(-25.6, 29), b = Vector2.new(-26, 53), width = 3.6 }, -- south toward the bakehouse
	{ a = Vector2.new(-26, 53), b = Vector2.new(-44.5, 53.6), width = 2.8 }, -- to the bakehouse door
	{ a = Vector2.new(24, -23), b = Vector2.new(42, -24.5), width = 5 }, -- to the smithy
	{ a = Vector2.new(14, 27.4), b = Vector2.new(26.5, 27.4), width = 4 }, -- east past the keep
	{ a = Vector2.new(26.5, 27.4), b = Vector2.new(31, 50), width = 5 }, -- north to the stables
	{ a = Vector2.new(31, 50), b = Vector2.new(44, 53.5), width = 5 }, -- to the stables front
	{ a = Vector2.new(-17, -16), b = Vector2.new(-42, -19), width = 6 }, -- the market lane
}

-- Trodden earth: min x, min z, max x, max z, and a colour.
local TRODDEN: { { any } } = {
	{ 16, -8, 40, 16, tone.earthWorn }, -- the training yard
	{ 37, 47, 59, 55.5, tone.earthDamp }, -- before the stables
	{ 40, -31, 43, -9, tone.earthDamp:Lerp(T.soot, 0.3) }, -- before the smithy
	{ -52, -28, -40, -4, tone.earthWorn }, -- the market
	{ -62, 46, -36, 55, tone.earthWorn }, -- the bakehouse yard
	{ -61, 5, -50, 14, tone.earthWorn }, -- by the west hay
	{ -30, -2, -18, 18, tone.earthWorn }, -- round the well
}

-- Damp ground (Mud), as discs: x, z, diameter.
local DAMP: { { number } } = {
	{ -26, 12, 8.5 }, -- round the well
	{ -20.4, 12, 3.6 }, -- under the trough
	{ 54, 54.5, 4.6 }, -- under the stable trough
	{ 61.6, 48, 4.4 }, -- round the dung heap
	{ -39.9, 16.4, 2.6 }, -- the barracks gutter's grate
	{ 12.5, -4.4, 3 }, -- the plaza drain's grate
	{ 50.8, 55.2, 2.4 }, -- the stables gutter's grate
	{ -14, -42.6, 5 }, -- shade of the north wall by the gate
	{ 14, -42.6, 5 },
	{ -44.5, 52.6, 3 }, -- the bakehouse door
	{ 26.3, 57.4, 4.2 }, -- the hen run
	{ -60.5, -12, 4 }, -- the store's eaves
}

-- Puddles: x, z, the y of their top surface, size.
local PUDDLES: { { number } } = {
	{ -4.2, -24, 0.15, 2.4 }, -- on the gate path
	{ 22, -9.5, 0.085, 1.8 }, -- at the training yard's edge
	{ 50, 51, 0.085, 2.2 }, -- before the stables
	{ -41.2, -11.5, 0.085, 1.4 }, -- by the market stalls
	{ -23.6, 9.2, 0.085, 1.6 }, -- by the well
}

-- Straw: x, z, top, count, spread. Where hay is carried and fed.
local STRAW: { { number } } = {
	{ 50, 22.5, 0.08, 5, 4 }, -- round the hay cart
	{ 54.5, 15.5, 0.08, 3, 1.4 }, -- before the hay shed
	{ 49, 52, 0.08, 4, 3 }, -- before the stables, off the path
	{ 40.5, 9.5, 0.08, 3, 1.8 }, -- by the archery butts' backstop
	{ -58.5, 13.2, 0.08, 3, 1.4 }, -- by the west hay
	{ -36, 16.5, 0.08, 3, 1.6 }, -- by the hay before the barracks
	{ 27, 53.5, 0.08, 2, 1.4 }, -- by the coop
}

-- Gutters: kerbed stone channels from a to b (x, z), each ending in a grate at b.
local GUTTERS: { { a: Vector2, b: Vector2 } } = {
	{ a = Vector2.new(12.5, 12.6), b = Vector2.new(12.5, -3.6) }, -- the plaza drain
	{ a = Vector2.new(-39.9, 27.8), b = Vector2.new(-39.9, 17.2) }, -- the barracks eaves
	{ a = Vector2.new(37, 55.2), b = Vector2.new(50, 55.2) }, -- the stables front
}

-- Bands of darker ground along the fronts of the buildings: min x, min z, max x, max z.
local BUILDING_BANDS: { { number } } = {
	{ -42.6, 16, -40.6, 46 }, -- the barracks
	{ -62, 53.6, -36, 55.6 }, -- the bakehouse
	{ 40.4, -30.4, 42.2, -9.6 }, -- the smithy's workshop
	{ 35.8, 55.4, 60.2, 56.8 }, -- the stables
	{ -57.6, -21.2, -56.2, -4.8 }, -- the store
	{ 55.6, 6.4, 57, 24.6 }, -- the hay shed
	{ 13.8, -38.2, 28.2, -37 }, -- the guard shelter
}

-- A flat slab whose top is at `top`, centred at (x, z), turned `yaw`.
local function flat(
	model: Model,
	x: number,
	z: number,
	sx: number,
	sz: number,
	top: number,
	yaw: number,
	color: Color3,
	surface: string,
	name: string
): Part
	local part =
		Kit.block(model, CFrame.new(x, top - 0.15, z) * CFrame.Angles(0, yaw, 0), v(sx, 0.3, sz), color, surface, name)
	part.MaterialVariant = if surface == "cobbles" then part.MaterialVariant else ""
	return part
end

local function floor(model: Model)
	local w, d = YARD.maxX - YARD.minX, YARD.maxZ - YARD.minZ
	Kit.block(
		model,
		CFrame.new((YARD.minX + YARD.maxX) / 2, FLOOR_TOP - 0.5, (YARD.minZ + YARD.maxZ) / 2),
		v(w, 1, d),
		tone.earth,
		"dirt",
		"Earth"
	)
	for i, t in TRODDEN do
		local x0, z0, x1, z1 = t[1] :: number, t[2] :: number, t[3] :: number, t[4] :: number
		flat(
			model,
			(x0 + x1) / 2,
			(z0 + z1) / 2,
			x1 - x0,
			z1 - z0,
			0.055 + i * 0.002,
			between(-0.03, 0.03),
			vary(t[5] :: Color3, 0.03),
			"dirt",
			"Trodden"
		)
		-- Two smaller, rounder patches on its edges, so it has no hard corners.
		for _ = 1, 2 do
			local dx, dz = between(-0.5, 0.5) * (x1 - x0), between(-0.5, 0.5) * (z1 - z0)
			local size = math.min(x1 - x0, z1 - z0) * between(0.4, 0.7)
			local disc = Build.cylinder(model, {
				name = "Trodden",
				size = v(0.3, size, size),
				cframe = Build.upright(v((x0 + x1) / 2 + dx, 0.054 + i * 0.002 - 0.15, (z0 + z1) / 2 + dz)),
				color = vary(t[5] :: Color3, 0.03),
				material = Enum.Material.Ground,
			})
			disc.Name = "Trodden"
		end
	end
	for i, spot in DAMP do
		local disc = Build.cylinder(model, {
			name = "Damp",
			size = v(0.3, spot[3], spot[3]),
			cframe = Build.upright(v(spot[1], 0.072 + i * 0.0005 - 0.15, spot[2])),
			color = vary(tone.earthDamp, 0.03),
			material = Enum.Material.Mud,
		})
		disc.Name = "Damp"
	end
end

-- Darker, damper earth along the foot of the curtain wall, in uneven lengths,
-- and along the fronts of the buildings.
local function edges(model: Model)
	local function band(from: Vector3, to: Vector3, inward: Vector3)
		local length = (to - from).Magnitude
		local along = (to - from).Unit
		local at = 0
		while at < length - 0.5 do
			local piece = math.min(between(9, 14), length - at)
			local width = between(1.8, 3.2)
			local mid = from + along * (at + piece / 2) + inward * (width / 2 - 0.2)
			local yaw = math.atan2(-along.X, -along.Z) + between(-0.025, 0.025)
			flat(
				model,
				mid.X,
				mid.Z,
				0.01 + width,
				piece + 0.8,
				0.075,
				yaw,
				vary(tone.earthDamp, 0.03),
				"dirt",
				"WallFoot"
			)
			at += piece
		end
	end
	band(v(YARD.minX, 0, YARD.minZ), v(YARD.maxX, 0, YARD.minZ), v(0, 0, 1))
	band(v(YARD.minX, 0, YARD.maxZ), v(YARD.maxX, 0, YARD.maxZ), v(0, 0, -1))
	band(v(YARD.minX, 0, YARD.minZ), v(YARD.minX, 0, YARD.maxZ), v(1, 0, 0))
	band(v(YARD.maxX, 0, YARD.minZ), v(YARD.maxX, 0, YARD.maxZ), v(-1, 0, 0))
	for _, b in BUILDING_BANDS do
		flat(
			model,
			(b[1] + b[3]) / 2,
			(b[2] + b[4]) / 2,
			b[3] - b[1],
			b[4] - b[2],
			0.076,
			0,
			vary(tone.earthDamp, 0.03),
			"dirt",
			"BuildingFoot"
		)
	end
	-- Loose stones at the wall feet: every few studs, now and then.
	local function stones(from: Vector3, to: Vector3, inward: Vector3)
		local length = (to - from).Magnitude
		local along = (to - from).Unit
		local at = between(0, 4)
		while at < length do
			if Build.random:NextNumber() < 0.55 then
				local s = between(0.35, 0.85)
				local p = from + along * at + inward * between(0.3, 2.2)
				Kit.block(
					model,
					CFrame.new(p.X, s * 0.25, p.Z)
						* CFrame.Angles(between(-0.4, 0.4), between(0, 3), between(-0.4, 0.4)),
					v(s * between(1, 1.5), s * 0.7, s),
					vary(tone.stone, 0.06),
					"rubble",
					"Stone"
				)
			end
			at += between(3, 7)
		end
	end
	stones(v(YARD.minX, 0, YARD.minZ), v(-37, 0, YARD.minZ), v(0, 0, 1))
	stones(v(-30, 0, YARD.minZ), v(-11, 0, YARD.minZ), v(0, 0, 1))
	stones(v(11, 0, YARD.minZ), v(YARD.maxX, 0, YARD.minZ), v(0, 0, 1))
	stones(v(YARD.minX, 0, YARD.maxZ), v(YARD.maxX, 0, YARD.maxZ), v(0, 0, -1))
	stones(v(YARD.minX, 0, -36), v(YARD.minX, 0, YARD.maxZ), v(1, 0, 0))
	stones(v(YARD.maxX, 0, -36), v(YARD.maxX, 0, YARD.maxZ), v(-1, 0, 0))
end

-- One path in short, slightly uneven lengths: a worn earth margin, cobbles
-- on top, patches worn through to earth, and stray setts fraying its edges.
local function path(model: Model, from: Vector2, to: Vector2, width: number, index: number)
	local a, b = v(from.X, 0, from.Y), v(to.X, 0, to.Y)
	local along = (b - a).Unit
	local side = along:Cross(Vector3.yAxis)
	local length = (b - a).Magnitude
	local yaw = math.atan2(-along.X, -along.Z)
	local pieces = math.max(1, math.ceil(length / 11))
	local step = length / pieces
	local top = 0.12 + index * 0.0045
	for i = 0, pieces - 1 do
		local s0 = math.max(0, i * step - 0.6)
		local s1 = math.min(length, (i + 1) * step + 0.6)
		local shift = side * between(-0.3, 0.3)
		local mid = a + along * ((s0 + s1) / 2) + shift
		local wiggle = between(-0.5, 0.5)
		local lift = (i % 2) * 0.0015
		local turn = yaw + between(-0.01, 0.01)
		flat(
			model,
			mid.X,
			mid.Z,
			width + 2.2 + wiggle,
			s1 - s0,
			0.09 + index * 0.0005 + lift,
			turn,
			vary(tone.earthWorn, 0.03),
			"dirt",
			"PathEdge"
		)
		flat(model, mid.X, mid.Z, width + wiggle, s1 - s0, top + lift, turn, vary(T.cobbles, 0.035), "cobbles", "Path")
		-- Worn through to the earth in places.
		if i % 2 == 1 then
			local p = mid + side * between(-0.25, 0.25) * width + along * between(-2, 2)
			flat(
				model,
				p.X,
				p.Z,
				width * between(0.25, 0.45),
				between(1.5, 3),
				top + lift + 0.003,
				yaw + between(-0.5, 0.5),
				vary(tone.earthWorn, 0.03),
				"dirt",
				"WornThrough"
			)
		end
		-- Stray setts past the edge on either side.
		for _, s in { -1, 1 } do
			local p = mid + side * s * (width / 2 + between(0, 0.5)) + along * between(-3.5, 3.5)
			flat(
				model,
				p.X,
				p.Z,
				between(0.9, 1.8),
				between(0.9, 2),
				top + lift - 0.003,
				yaw + between(-0.6, 0.6),
				vary(T.cobbles, 0.04),
				"cobbles",
				"Fray"
			)
		end
	end
end

-- A kerbed channel from a to b with an iron grate over a pit at b.
local function gutter(model: Model, from: Vector2, to: Vector2)
	local a, b = v(from.X, 0, from.Y), v(to.X, 0, to.Y)
	local along = (b - a).Unit
	local side = along:Cross(Vector3.yAxis)
	local length = (b - a).Magnitude
	local yaw = math.atan2(-along.X, -along.Z)
	local pieces = math.max(1, math.round(length / 2.2))
	local step = length / pieces
	for i = 0, pieces - 1 do
		local mid = a + along * ((i + 0.5) * step)
		for _, s in { -1, 1 } do
			local p = mid + side * s * (0.6 + between(-0.03, 0.03))
			flat(
				model,
				p.X,
				p.Z,
				0.45,
				step - 0.06,
				0.21,
				yaw + between(-0.02, 0.02),
				vary(tone.flag, 0.05),
				"flagstone",
				"Kerb"
			)
		end
	end
	local mid = (a + b) / 2
	flat(
		model,
		mid.X,
		mid.Z,
		0.78,
		length,
		0.195,
		yaw,
		vary(tone.earthDamp, 0.03):Lerp(T.soot, 0.4),
		"rubble",
		"GutterBed"
	)
	local water = flat(model, mid.X, mid.Z, 0.5, length * 0.8, 0.2, yaw, T.water, "rock", "Water")
	water.Material = Enum.Material.Glass
	water.Reflectance = 0.15
	water.Transparency = 0.25
	-- The grate: a dark pit under an iron frame and bars.
	local g = CFrame.new(b + along * 0.8) * CFrame.Angles(0, yaw, 0)
	local pit = Kit.block(model, g * CFrame.new(0, 0.12, 0), v(1.5, 0.2, 1.5), T.soot, "rock", "GratePit")
	pit.Material = Enum.Material.Slate
	pit.MaterialVariant = ""
	for _, s in { -1, 1 } do
		Kit.block(model, g * CFrame.new(s * 0.75, 0.19, 0), v(0.16, 0.16, 1.66), tone.iron, "iron", "GrateFrame")
		Kit.block(model, g * CFrame.new(0, 0.19, s * 0.75), v(1.66, 0.16, 0.16), tone.iron, "iron", "GrateFrame")
	end
	for i = -2, 2 do
		Kit.block(model, g * CFrame.new(i * 0.25, 0.2, 0), v(0.08, 0.12, 1.4), tone.iron, "iron", "GrateBar")
	end
end

-- Flagstones round the well: two squares a quarter-turn apart make an octagon.
local function wellApron(model: Model)
	for i, yaw in { 0, math.pi / 4 } do
		flat(model, -26, 12, 9.4, 9.4, 0.185 + i * 0.002, yaw, vary(tone.flag, 0.03), "flagstone", "WellApron")
	end
end

-- Two worn ruts up the gate path, a cart's width apart, in a few lengths.
local function ruts(model: Model)
	local rut = vary(CK.mud, 0.04)
	for _, x in { -2.3, 2.3 } do
		local z = -43
		while z < -7 do
			local length = math.min(between(7, 10), -7 - z)
			Kit.block(
				model,
				CFrame.new(x + between(-0.12, 0.12), 0.12, z + length / 2) * CFrame.Angles(0, between(-0.012, 0.012), 0),
				v(between(0.5, 0.65), 0.03, length + 0.3),
				rut,
				"dirt",
				"Rut"
			)
			z += length
		end
	end
end

function Ground.build(map: Folder)
	local model = Build.model("Ground", map)
	floor(model)
	edges(model)
	task.wait()
	for i, p in PATHS do
		path(model, p.a, p.b, p.width, i - 1)
	end
	wellApron(model)
	for _, g in GUTTERS do
		gutter(model, g.a, g.b)
	end
	ruts(model)
	for _, p in PUDDLES do
		CK.puddle(model, p[1], p[2], p[3], p[4])
	end
	for _, s in STRAW do
		for _ = 1, s[4] do
			CK.straw(model, s[1] + between(-s[5], s[5]), s[2] + between(-s[5], s[5]), s[3])
		end
	end
	-- Flagstones before the keep, under the dais.
	for i, z in { 13, 21.5 } do
		local cf = CFrame.new(0, 0.24 - 0.37 + (i - 1) * 0.002, z + 4.25)
		Kit.block(model, cf, v(26, 0.74, 8.7), vary(tone.flag, 0.03), "flagstone", "Plaza")
	end
	Kit.settle(model)
	-- Only the bigger flat parts cast shadows by Kit.settle's rule; nothing
	-- on the ground needs to.
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = false
		end
	end
end

return Ground
