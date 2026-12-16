--!strict
-- Trees, rocks, bushes and flowers in the four corner zones between areas.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).
--
-- Each corner is a patch of park and forest: small groves with clearings between
-- them, so a player can run through. One zone has a pond with lily pads (NE), one a
-- campfire with a tent (NW), one a picnic spot (SE), and one a flower meadow with two
-- giant trees and a high target hovering between their crowns (SW).
-- The layout is the same every run: everything random comes from Random.new(12345).

local Build = require(script.Parent.Parent.Build)

local C = Build.COLORS
local M = Enum.Material

type Zone = { name: string, minX: number, maxX: number, minZ: number, maxZ: number }
-- Something that takes room on the ground. `tree` entries are packed more loosely
-- than `area` entries (clearings, targets), which are kept completely free.
type Taken = { x: number, z: number, r: number, tree: boolean }

local MAX_RADIUS = 143 -- nothing may reach past 145 studs from the origin

-- SE and SW start at 68 so they stay off the sand strip that ends at |x| = 65.
local ZONES: { Zone } = {
	{ name = "NE", minX = 55, maxX = 140, minZ = -140, maxZ = -55 },
	{ name = "NW", minX = -140, maxX = -55, minZ = -140, maxZ = -55 },
	{ name = "SE", minX = 68, maxX = 140, minZ = 55, maxZ = 140 },
	{ name = "SW", minX = -140, maxX = -68, minZ = 55, maxZ = 140 },
}

local ROUND_LEAVES = {
	C.leaf,
	C.leafLight,
	Color3.fromRGB(50, 160, 80),
	Color3.fromRGB(90, 190, 60),
}
local PINE_LEAVES = {
	Color3.fromRGB(34, 110, 76),
	Color3.fromRGB(44, 130, 86),
	Color3.fromRGB(28, 96, 70),
}
local AUTUMN_LEAVES = {
	C.orange,
	C.yellow,
	Color3.fromRGB(232, 112, 44),
	Color3.fromRGB(214, 70, 40),
}
local ROCK_COLORS = { C.stone, C.stoneDark, Color3.fromRGB(150, 150, 160), Color3.fromRGB(190, 188, 180) }
local FLOWER_COLORS = { C.red, C.yellow, C.pink, C.white, C.purple, C.orange, C.blue }

local Nature = {}

----------------------------------------------------------------------------
-- Small drawing helpers (world space)
----------------------------------------------------------------------------

local function ball(parent: Instance, x: number, y: number, z: number, d: number, color: Color3, mat: Enum.Material?)
	return Build.ball(parent, Vector3.new(x, y, z), d, color, mat)
end

-- Upright cylinder standing on y.
local function post(
	parent: Instance,
	x: number,
	y: number,
	z: number,
	h: number,
	d: number,
	color: Color3,
	mat: Enum.Material?
)
	return Build.cylinder(parent, CFrame.new(x, y + h / 2, z), h, d, color, mat)
end

-- Box standing on y, turned by `yaw` radians.
local function slab(
	parent: Instance,
	x: number,
	y: number,
	z: number,
	size: Vector3,
	yaw: number,
	color: Color3,
	mat: Enum.Material?
)
	return Build.block(parent, CFrame.new(x, y + size.Y / 2, z) * CFrame.Angles(0, yaw, 0), size, color, mat)
end

-- Leaves and other soft things nobody should bump into.
local function soft<T>(part: T & BasePart): T
	part.CanCollide = false
	return part
end

-- Tiny details cast no shadow and never block anyone.
local function tiny<T>(part: T & BasePart): T
	part.CanCollide = false
	part.CastShadow = false
	return part
end

----------------------------------------------------------------------------
-- Trees
----------------------------------------------------------------------------

-- A round leafy tree: trunk plus three overlapping crown balls.
local function roundTree(
	parent: Instance,
	rng: Random,
	x: number,
	z: number,
	scale: number,
	palette: { Color3 },
	trunkColor: Color3
)
	local trunkH = 6 * scale
	post(parent, x, 0, z, trunkH, 1.3 * scale, trunkColor, M.Wood)
	local color = palette[rng:NextInteger(1, #palette)]
	soft(ball(parent, x, trunkH + 1.5 * scale, z, 7.8 * scale, color))
	for i = 1, 2 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local other = palette[rng:NextInteger(1, #palette)]
		soft(
			ball(
				parent,
				x + math.cos(a) * 2.3 * scale,
				trunkH + (0.2 + i * 0.5) * scale,
				z + math.sin(a) * 2.3 * scale,
				5.6 * scale,
				other
			)
		)
	end
end

-- A tall pine: a short trunk and five shrinking cylinder tiers.
local function pineTree(parent: Instance, rng: Random, x: number, z: number, scale: number)
	post(parent, x, 0, z, 3.4 * scale, 1.2 * scale, C.trunk, M.Wood)
	local first = rng:NextInteger(1, #PINE_LEAVES)
	for i = 1, 5 do
		local d = (6.6 - (i - 1) * 1.3) * scale
		local color = PINE_LEAVES[((first + i) % #PINE_LEAVES) + 1]
		soft(post(parent, x, (2 + (i - 1) * 2.1) * scale, z, 2.6 * scale, d, color))
	end
	soft(ball(parent, x, 12.4 * scale, z, 1.2 * scale, PINE_LEAVES[first]))
end

-- A big chunky hero tree. `compact` keeps the crown narrow (for the pair that
-- frames the high target).
local function heroTree(parent: Instance, rng: Random, x: number, z: number, scale: number, compact: boolean)
	local trunkH = 10 * scale
	post(parent, x, 0, z, trunkH, 3.4 * scale, C.trunk, M.Wood)
	post(parent, x, 0, z, 1.4 * scale, 4.8 * scale, C.trunk, M.Wood)
	local mainD = (if compact then 11.5 else 13.5) * scale
	local reach = (if compact then 3.0 else 4.6) * scale
	soft(ball(parent, x, trunkH + 4.2 * scale, z, mainD, C.leaf))
	for i = 0, 3 do
		local a = math.rad(i * 90 + rng:NextNumber(0, 40))
		local color = if i % 2 == 0 then C.leafLight else Color3.fromRGB(50, 160, 80)
		soft(
			ball(
				parent,
				x + math.cos(a) * reach,
				trunkH + (2.6 + (i % 2) * 1.2) * scale,
				z + math.sin(a) * reach,
				(if compact then 7.4 else 8.6) * scale,
				color
			)
		)
	end
end

-- An autumn tree: like the round one, in oranges and yellows, with a leaf pile.
local function autumnTree(parent: Instance, rng: Random, x: number, z: number, scale: number)
	roundTree(parent, rng, x, z, scale, AUTUMN_LEAVES, C.woodDark)
	for i = 1, 3 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local d = rng:NextNumber(2, 4.5) * scale
		local pile =
			post(parent, x + math.cos(a) * d, 0, z + math.sin(a) * d, 0.2, 2.6, AUTUMN_LEAVES[(i % #AUTUMN_LEAVES) + 1])
		tiny(pile)
	end
end

----------------------------------------------------------------------------
-- Small scenery
----------------------------------------------------------------------------

local function rockCluster(parent: Instance, rng: Random, x: number, z: number, count: number)
	for _ = 1, count do
		local a = rng:NextNumber(0, 2 * math.pi)
		local dist = rng:NextNumber(0, 2.4)
		local px, pz = x + math.cos(a) * dist, z + math.sin(a) * dist
		local color = ROCK_COLORS[rng:NextInteger(1, #ROCK_COLORS)]
		if rng:NextNumber(0, 1) < 0.5 then
			local d = rng:NextNumber(1.4, 3.4)
			ball(parent, px, d * 0.3, pz, d, color, M.Slate)
		else
			local size = Vector3.new(rng:NextNumber(1.6, 3.2), rng:NextNumber(1.2, 2.6), rng:NextNumber(1.6, 3.2))
			local cframe = CFrame.new(px, size.Y * 0.35, pz)
				* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, math.pi), rng:NextNumber(-0.3, 0.3))
			Build.block(parent, cframe, size, color, M.Slate)
		end
	end
	if rng:NextNumber(0, 1) < 0.5 then
		tiny(ball(parent, x, 1.5, z, 0.9, C.leafLight))
	end
end

local function bush(parent: Instance, rng: Random, x: number, z: number)
	local balls = rng:NextInteger(2, 3)
	for i = 1, balls do
		local a = rng:NextNumber(0, 2 * math.pi)
		local d = rng:NextNumber(1.8, 3.2)
		local o = if i == 1 then 0 else 1.1
		local color = ROUND_LEAVES[rng:NextInteger(1, #ROUND_LEAVES)]
		soft(ball(parent, x + math.cos(a) * o, d * 0.42, z + math.sin(a) * o, d, color))
	end
	if rng:NextNumber(0, 1) < 0.35 then
		for i = 0, 2 do
			local a = i * 2.1 + rng:NextNumber(0, 1)
			tiny(ball(parent, x + math.cos(a) * 1.3, 1.9, z + math.sin(a) * 1.3, 0.45, C.red))
		end
	end
end

local function flowerPatch(parent: Instance, rng: Random, x: number, z: number)
	tiny(post(parent, x, 0, z, 0.2, 4.4, C.grassDark))
	local first = rng:NextInteger(1, #FLOWER_COLORS)
	for i = 1, 6 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local d = rng:NextNumber(0, 1.9)
		local color = if i % 3 == 0 then FLOWER_COLORS[rng:NextInteger(1, #FLOWER_COLORS)] else FLOWER_COLORS[first]
		tiny(ball(parent, x + math.cos(a) * d, 0.6, z + math.sin(a) * d, 0.7, color))
	end
end

local function mushrooms(parent: Instance, rng: Random, x: number, z: number)
	for i = 1, rng:NextInteger(2, 3) do
		local a = rng:NextNumber(0, 2 * math.pi)
		local d = rng:NextNumber(0, 1.2)
		local px, pz = x + math.cos(a) * d, z + math.sin(a) * d
		local s = rng:NextNumber(0.8, 1.5)
		tiny(post(parent, px, 0, pz, 0.9 * s, 0.6 * s, C.cream))
		local cap = tiny(post(parent, px, 0.9 * s, pz, 0.5 * s, 1.8 * s, if i % 2 == 0 then C.red else C.orange))
		cap.Name = "Cap"
		tiny(ball(parent, px + 0.3 * s, 1.5 * s, pz, 0.35 * s, C.white))
	end
end

local function fallenLog(parent: Instance, rng: Random, x: number, z: number)
	local yaw = rng:NextNumber(0, math.pi)
	local length = rng:NextNumber(5, 7)
	local diameter = rng:NextNumber(1.2, 1.7)
	local cframe = CFrame.new(x, diameter / 2, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(90))
	Build.cylinder(parent, cframe, length, diameter, C.woodDark, M.Wood)
	for _, end_ in { -1, 1 } do
		Build.cylinder(parent, cframe * CFrame.new(0, end_ * length / 2, 0), 0.3, diameter * 0.85, C.woodLight, M.Wood)
	end
	tiny(ball(parent, x + math.cos(yaw) * 0.6, diameter * 0.95, z - math.sin(yaw) * 0.6, 1.0, C.leaf))
end

----------------------------------------------------------------------------
-- Features
----------------------------------------------------------------------------

local function pond(parent: Instance, rng: Random, x: number, z: number)
	local m = Build.model("Pond", parent)
	-- Concentric flat discs: muddy edge, shallows, deeper blue in the middle.
	local diameters = { 20, 17, 13, 8.5 }
	local tops = { 0.2, 0.24, 0.28, 0.32 }
	local colors = {
		Color3.fromRGB(150, 120, 80),
		Color3.fromRGB(120, 215, 235),
		Color3.fromRGB(60, 190, 230),
		Color3.fromRGB(30, 135, 205),
	}
	for i = 1, 4 do
		local disc = Build.cylinder(
			m,
			CFrame.new(x, tops[i] / 2, z),
			tops[i],
			diameters[i],
			colors[i],
			if i == 1 then M.Slate else M.SmoothPlastic
		)
		disc.CanCollide = false
		disc.CastShadow = false
		if i > 1 then
			disc.Transparency = 0.1
		end
	end
	for i = 0, 13 do
		if i ~= 2 and i ~= 3 and i ~= 9 then
			local a = math.rad(i * 360 / 14 + rng:NextNumber(-5, 5))
			local d = rng:NextNumber(1.6, 2.8)
			ball(
				m,
				x + math.cos(a) * 10,
				d * 0.32,
				z + math.sin(a) * 10,
				d,
				ROCK_COLORS[(i % #ROCK_COLORS) + 1],
				M.Slate
			)
		end
	end
	for i = 1, 7 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local r = rng:NextNumber(1.5, 6)
		local px, pz = x + math.cos(a) * r, z + math.sin(a) * r
		tiny(post(m, px, 0.34, pz, 0.2, 1.6, C.leaf))
		if i % 2 == 0 then
			tiny(ball(m, px, 0.8, pz, 0.7, if i % 4 == 0 then C.pink else C.white))
		end
	end
	for _ = 1, 8 do
		local a = rng:NextNumber(0, 2 * math.pi)
		local px, pz = x + math.cos(a) * 9.4, z + math.sin(a) * 9.4
		tiny(post(m, px, 0, pz, 2.3, 0.3, C.leaf))
		tiny(post(m, px, 2.3, pz, 0.9, 0.55, C.woodDark))
	end
	for i = 1, 2 do
		local px, pz = x + 3.4 * (if i == 1 then 1 else -1), z + (if i == 1 then 1 else -2.4)
		tiny(ball(m, px, 0.8, pz, 1.3, C.yellow))
		tiny(ball(m, px + 0.4, 1.5, pz, 0.8, C.yellow))
		tiny(Build.block(m, CFrame.new(px + 0.9, 1.45, pz), Vector3.new(0.5, 0.25, 0.4), C.orange))
	end
end

local function picnic(parent: Instance, x: number, z: number)
	local m = Build.model("Picnic", parent)
	local woodTop = C.woodLight
	-- Table with two benches.
	slab(m, x, 2.9, z, Vector3.new(6.4, 0.4, 3.2), 0, woodTop, M.WoodPlanks)
	for _, sx in { -2.8, 2.8 } do
		slab(m, x + sx, 0, z, Vector3.new(0.5, 2.9, 2.6), 0, C.woodDark, M.Wood)
	end
	for _, sz in { -2.4, 2.4 } do
		slab(m, x, 1.6, z + sz, Vector3.new(6.4, 0.3, 1.1), 0, C.wood, M.WoodPlanks)
		for _, sx in { -2.6, 2.6 } do
			slab(m, x + sx, 0, z + sz, Vector3.new(0.4, 1.6, 0.9), 0, C.woodDark, M.Wood)
		end
	end
	for i = 1, 3 do
		tiny(post(m, x - 2 + i * 1.3, 3.3, z + 0.4, 0.2, 1.1, C.white))
	end
	tiny(ball(m, x + 1.6, 3.9, z - 0.6, 0.8, C.red))
	tiny(ball(m, x + 2.3, 3.8, z - 0.2, 0.7, C.lime))
	post(m, x - 1.8, 3.3, z - 0.7, 0.7, 0.9, C.blue)
	-- Checkered blanket with a basket and a ball.
	local yaw = math.rad(18)
	for col = 0, 2 do
		for row = 0, 2 do
			local dx, dz = (col - 1) * 2, (row - 1) * 2
			local wx = x + 8 + dx * math.cos(yaw) - dz * math.sin(yaw)
			local wz = z + 1 + dx * math.sin(yaw) + dz * math.cos(yaw)
			local color = if (col + row) % 2 == 0 then C.red else C.white
			slab(m, wx, 0, wz, Vector3.new(2, 0.2, 2), -yaw, color, M.Fabric).CanCollide = false
		end
	end
	slab(m, x + 8.4, 0.2, z + 0.4, Vector3.new(1.8, 1.0, 1.2), -yaw, C.woodLight, M.Wood)
	slab(m, x + 8.4, 1.2, z + 0.4, Vector3.new(1.9, 0.2, 0.25), -yaw, C.woodDark, M.Wood)
	tiny(ball(m, x + 7.0, 0.7, z + 2.3, 1.0, C.yellow))
	tiny(ball(m, x + 9.5, 0.55, z + 1.9, 0.7, C.red))
end

local function campfire(parent: Instance, rng: Random, x: number, z: number)
	local m = Build.model("Campfire", parent)
	for i = 0, 9 do
		local a = math.rad(i * 36)
		local d = rng:NextNumber(1.3, 1.7)
		ball(m, x + math.cos(a) * 2.1, d * 0.3, z + math.sin(a) * 2.1, d, ROCK_COLORS[(i % #ROCK_COLORS) + 1], M.Slate)
	end
	for i = 0, 2 do
		local yaw = i * math.rad(60)
		local cframe = CFrame.new(x, 0.55, z) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(90))
		Build.cylinder(m, cframe, 3.6, 0.7, C.woodDark, M.Wood)
	end
	local flame = Build.cylinder(m, CFrame.new(x, 1.1, z), 1.2, 1.8, C.orange, M.Neon)
	flame.CanCollide = false
	flame.CastShadow = false
	local middle = Build.cylinder(m, CFrame.new(x, 2.0, z), 1.0, 1.2, C.yellow, M.Neon)
	middle.CanCollide = false
	middle.CastShadow = false
	local tip = Build.cylinder(m, CFrame.new(x, 2.8, z), 0.8, 0.6, C.red, M.Neon)
	tip.CanCollide = false
	tip.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 70)
	light.Range = 26
	light.Brightness = 1.4
	light.Shadows = false
	light.Parent = middle
	-- Log seats round the fire.
	for _, degrees in { 15, 105, 200, 290 } do
		local a = math.rad(degrees)
		local radial = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local pos = Vector3.new(x, 0.65, z) + radial * 5.3
		local cframe = CFrame.fromMatrix(pos, radial, tangent)
		Build.cylinder(m, cframe, 3.8, 1.3, C.wood, M.Wood)
		Build.cylinder(m, cframe * CFrame.new(0, 1.9, 0), 0.3, 1.1, C.woodLight, M.Wood)
	end
	-- A little two-colour tent beside it, its door facing the fire.
	local tx, tz = x + 8.5, z - 4.5
	Build.wedge(
		m,
		CFrame.new(tx - 1.15, 1.7, tz) * CFrame.Angles(0, math.rad(90), 0),
		Vector3.new(5, 3.4, 2.3),
		C.red,
		M.Fabric
	)
	Build.wedge(
		m,
		CFrame.new(tx + 1.15, 1.7, tz) * CFrame.Angles(0, math.rad(-90), 0),
		Vector3.new(5, 3.4, 2.3),
		C.white,
		M.Fabric
	)
	Build.block(m, CFrame.new(tx, 1.2, tz + 2.55), Vector3.new(1.8, 2.4, 0.2), C.black)
	Build.block(m, CFrame.new(tx, 3.45, tz), Vector3.new(0.3, 0.3, 5.2), C.woodDark, M.Wood)
end

----------------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------------

function Nature.build(parent: Instance): { Build.Spot }
	local area = Build.model("Nature", parent)
	local spots: { Build.Spot } = {}
	local rng = Random.new(12345)
	local taken: { Taken } = {}

	local function reserve(x: number, z: number, r: number, tree: boolean)
		table.insert(taken, { x = x, z = z, r = r, tree = tree })
	end

	-- Is there room for something of radius r at (x, z)?
	local function free(x: number, z: number, r: number, tree: boolean): boolean
		if math.sqrt(x * x + z * z) + r > MAX_RADIUS then
			return false
		end
		for _, t in taken do
			local dx, dz = x - t.x, z - t.z
			local need = if tree and t.tree then (r + t.r) * 0.62 + 2 else r + t.r
			if dx * dx + dz * dz < need * need then
				return false
			end
		end
		return true
	end

	local function inZone(zone: Zone, x: number, z: number): boolean
		return x >= zone.minX and x <= zone.maxX and z >= zone.minZ and z <= zone.maxZ
	end

	local function randomPoint(zone: Zone): (number, number)
		for _ = 1, 40 do
			local x = rng:NextNumber(zone.minX, zone.maxX)
			local z = rng:NextNumber(zone.minZ, zone.maxZ)
			if math.sqrt(x * x + z * z) < MAX_RADIUS - 6 then
				return x, z
			end
		end
		return (zone.minX + zone.maxX) / 2, (zone.minZ + zone.maxZ) / 2
	end

	local trees = Build.model("Trees", area)
	local scenery = Build.model("Scenery", area)

	-- 1. Fixed features and clearings first, so the trees leave room.
	local pondAt = Vector3.new(92, 0, -88)
	local campAt = Vector3.new(-92, 0, -90)
	local picnicAt = Vector3.new(96, 0, 92)
	reserve(pondAt.X, pondAt.Z, 13, false)
	reserve(campAt.X, campAt.Z, 13, false)
	reserve(picnicAt.X, picnicAt.Z, 13, false)
	pond(scenery, rng, pondAt.X, pondAt.Z)
	campfire(scenery, rng, campAt.X, campAt.Z)
	picnic(scenery, picnicAt.X, picnicAt.Z)

	-- 2. Four Common targets in clearings, each with a cleared lane towards the plaza.
	local targetAt = {
		Vector3.new(76, 0, -98),
		Vector3.new(-72, 0, -104),
		Vector3.new(82, 0, 86),
		Vector3.new(-80, 0, 92),
	}
	for _, at in targetAt do
		local toCentre = Vector3.new(-at.X, 0, -at.Z).Unit
		for step = 0, 4 do
			local p = at + toCentre * step * 6
			reserve(p.X, p.Z, if step == 0 then 9 else 5.5, false)
		end
		local spot: Build.Spot = {
			cframe = CFrame.lookAt(Vector3.new(at.X, 4.5, at.Z), Vector3.new(0, 4.5, 0)),
			tier = "Common",
			post = true,
		}
		table.insert(spots, spot)
	end

	-- 3. The two giant trees in the SW zone and the Epic target between their crowns.
	local mid = Vector3.new(-104, 0, 86)
	local toCentre = Vector3.new(-mid.X, 0, -mid.Z).Unit
	local across = Vector3.new(-toCentre.Z, 0, toCentre.X)
	for _, side in { -1, 1 } do
		local p = mid + across * side * 13
		reserve(p.X, p.Z, 9, true)
		heroTree(trees, rng, p.X, p.Z, 1.0, true)
	end
	for step = 0, 6 do
		local p = mid + toCentre * step * 6
		reserve(p.X, p.Z, 6, false)
	end
	local epic: Build.Spot = {
		cframe = CFrame.lookAt(Vector3.new(mid.X, 19, mid.Z), Vector3.new(0, 19, 0)),
		tier = "Epic",
		motion = { kind = "bob", amount = 2, period = 3 },
	}
	table.insert(spots, epic)

	-- 4. Groves: three centres per zone, trees packed near them, a few loners elsewhere.
	for _, zone in ZONES do
		local groves: { Taken } = {}
		for _ = 1, 3 do
			local x, z = randomPoint(zone)
			table.insert(groves, { x = x, z = z, r = rng:NextNumber(14, 21), tree = true })
		end
		local wanted = 21
		local placed = 0
		local heroes = 0
		for _ = 1, 3000 do
			if placed >= wanted then
				break
			end
			local x: number, z: number
			if rng:NextNumber(0, 1) < 0.82 then
				local g = groves[rng:NextInteger(1, #groves)]
				x = g.x + rng:NextNumber(-1, 1) * g.r
				z = g.z + rng:NextNumber(-1, 1) * g.r
			else
				x, z = randomPoint(zone)
			end
			if inZone(zone, x, z) then
				local roll = rng:NextNumber(0, 1)
				local kind = if roll < 0.36
					then "round"
					elseif roll < 0.66 then "pine"
					elseif roll < 0.9 then "autumn"
					else "hero"
				if kind == "hero" and heroes >= 1 then
					kind = "round"
				end
				local scale = rng:NextNumber(0.9, 1.35)
				local r = if kind == "hero" then 9.5 elseif kind == "pine" then 3.6 * scale else 4.4 * scale
				if free(x, z, r, true) then
					reserve(x, z, r, true)
					if kind == "round" then
						roundTree(trees, rng, x, z, scale, ROUND_LEAVES, C.trunk)
					elseif kind == "pine" then
						pineTree(trees, rng, x, z, scale)
					elseif kind == "autumn" then
						autumnTree(trees, rng, x, z, scale)
					else
						heroes += 1
						heroTree(trees, rng, x, z, rng:NextNumber(0.95, 1.15), false)
					end
					placed += 1
				end
			end
		end
	end

	-- 5. Small scenery: rocks, bushes, flower patches, mushrooms and fallen logs.
	local function scatter(perZone: number, r: number, place: (x: number, z: number) -> ())
		for _, zone in ZONES do
			local done = 0
			for _ = 1, perZone * 30 do
				if done >= perZone then
					break
				end
				local x, z = randomPoint(zone)
				if inZone(zone, x, z) then
					local blocked = false
					for _, t in taken do
						local need = if t.tree then 1.6 + r else t.r + r
						if (x - t.x) ^ 2 + (z - t.z) ^ 2 < need * need then
							blocked = true
							break
						end
					end
					if not blocked and math.sqrt(x * x + z * z) + r < MAX_RADIUS + 1 then
						reserve(x, z, r * 0.6, false)
						place(x, z)
						done += 1
					end
				end
			end
		end
	end
	scatter(6, 3.4, function(x, z)
		rockCluster(scenery, rng, x, z, rng:NextInteger(3, 5))
	end)
	scatter(8, 2.6, function(x, z)
		bush(scenery, rng, x, z)
	end)
	scatter(5, 3, function(x, z)
		flowerPatch(scenery, rng, x, z)
	end)
	scatter(5, 2, function(x, z)
		mushrooms(scenery, rng, x, z)
	end)
	scatter(2, 4.5, function(x, z)
		fallenLog(scenery, rng, x, z)
	end)
	-- A flower meadow beside the two giant trees.
	for i = 1, 6 do
		local p = mid + toCentre * (14 + i * 4) + across * (if i % 2 == 0 then 11 else -11)
		if free(p.X, p.Z, 3, false) then
			flowerPatch(scenery, rng, p.X, p.Z)
		end
	end

	return spots
end

return Nature
