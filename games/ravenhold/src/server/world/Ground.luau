--!strict
--!native
-- The ground: one heightfield of Terrain written voxel by voxel, from the
-- castle out to the mountains on the horizon. Its top is exactly Y = 0 wherever
-- people walk (field, roads, courtyard, around the walls, the camps). Away from
-- that open ground it rolls into forested hills with a few rocky ridges and
-- terraced crags; further out a broken range of foothills, then high mountains
-- with rock faces and snow on the peaks. The river runs in its channel under
-- the bridge and bends north out of sight through a valley in the mountains.
-- Surface materials are blended with noise: worn dirt roads with muddy ruts, a
-- trampled apron at the gate, mud at the wall foot, churned patches on the
-- field, bare trodden camps, sand and gravel at the water, rock on steep slopes.
-- Gotchas (docs/notes/terrain-scripting.md): never set Terrain.Decoration or
-- GrassLength, SetMaterialColor rejects Water, and LeafyGrass grows no blades
-- (Grass is used only deep in the forest, away from floors and props).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)

local M = Enum.Material

local Ground = {}

-- The written area (multiples of 4); its edges hide behind the mountains.
local WORLD = { minX = -960, maxX = 960, minZ = -1000, maxZ = 872 }
-- Outside this box every point is more than 130 studs from the open ground, so
-- the height no longer depends on that distance and it is not worked out.
local NEAR = { minX = -840, maxX = 840, minZ = -560, maxZ = 360 }
local FAR_OPEN = 1000

local BOTTOM_Y = -16
local VOXEL = 4
local CHUNK = 128 -- studs per side of one WriteVoxelChannels call
local SHELL = 12 -- solid depth kept under a chunk's lowest column
local MAX_HEIGHT = 340
local YIELD_SECONDS = 1 / 30

local WATER_Y = -2
local RIVER_BED_Y = -10
local RIVER_CENTRE_Z = (MapLayout.RIVER.minZ + MapLayout.RIVER.maxZ) / 2
local RIVER_HALF = (MapLayout.RIVER.maxZ - MapLayout.RIVER.minZ) / 2
local RIVER_FLAT_HALF = RIVER_HALF / 2 -- the flat bed; banks slope up beyond
local RIVER_BEND_X = MapLayout.RIVER.maxX -- straight inside the river box

-- How far beyond the open ground the land stays flat before it starts to roll.
local FLAT_MARGIN = 8
local HILL_RAMP = 55
local TERRACE = 7 -- height of one ledge on the terraced crags
-- The mountain ring is centred here (between the castle and the camps).
local RING_CENTRE_Z = -120

local function smoothstep(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

-- Fractal noise, roughly -0.5..0.5: `octaves` layers, each twice as fine.
local function fbm(x: number, z: number, scale: number, seed: number, octaves: number): number
	local sum, amplitude, total, frequency = 0, 1, 0, 1 / scale
	for i = 1, octaves do
		sum += math.noise(x * frequency, z * frequency, seed + i * 7.31) * amplitude
		total += amplitude
		amplitude *= 0.5
		frequency *= 2.03
	end
	return sum / total
end

-- 0..1, 1 along thin crest lines (where the noise crosses zero).
local function ridged(x: number, z: number, scale: number, seed: number): number
	return 1 - math.min(math.abs(math.noise(x / scale, z / scale, seed)) * 2, 1)
end

-- The river's centre line: straight across the map, then bending north beyond
-- the river box so its ends are hidden behind the mountains.
local function riverZ(x: number): number
	local beyond = math.max(math.abs(x) - RIVER_BEND_X, 0)
	return RIVER_CENTRE_Z - beyond * beyond / 420
end

-- Forested hills: 0 up to FLAT_MARGIN from the open ground, rising over
-- HILL_RAMP. Ridges and terraced crags only appear well inside the forest.
local function hillHeight(x: number, z: number, open: number): number
	if open <= FLAT_MARGIN then
		return 0
	end
	local blend = smoothstep((open - FLAT_MARGIN) / HILL_RAMP)
	local h = (fbm(x, z, 150, 0.31, 3) + 0.5) * 18
	local ridgeAmount = smoothstep((open - 40) / 80)
	if ridgeAmount > 0 then
		local mask = smoothstep((fbm(x, z, 260, 5.1, 2) + 0.05) / 0.3)
		h += ridged(x, z, 95, 9.7) ^ 3 * 18 * mask * ridgeAmount
	end
	local crag = smoothstep((open - 70) / 60) * smoothstep((math.noise(x / 140, z / 140, 2.2) - 0.08) / 0.2)
	if crag > 0 then
		-- Flatten the height into ledges with steep risers between them.
		local k = h / TERRACE
		local base = math.floor(k)
		local stepped = (base + smoothstep(smoothstep(k - base))) * TERRACE
		h += (stepped - h) * crag
	end
	return math.max(h * blend, 0)
end

-- The mountains: a general rise from 500 studs out, a broken range of
-- foothills at about 600-750, and the high range from about 760 out. Low along
-- the river's valley.
local function mountainHeight(x: number, z: number): number
	local dz = z - RING_CENTRE_Z
	local d = math.sqrt(x * x + dz * dz)
	if d < 500 then
		return 0
	end
	local foot = smoothstep((d - 500) / 260) * 36
	local nearMask = smoothstep((fbm(x, z, 320, 11.3, 2) + 0.12) / 0.3)
	local nearBand = smoothstep((d - 590) / 90) * (1 - smoothstep((d - 730) / 80))
	local near = nearBand * nearMask * (36 + 64 * ridged(x, z, 150, 12.9) ^ 1.5)
	local far = smoothstep((d - 760) / 150) * (100 + 150 * ridged(x, z, 210, 14.1) ^ 2 + 50 * fbm(x, z, 170, 15.7, 3))
	local detail = fbm(x, z, 45, 17.9, 2) * 14 * smoothstep((d - 560) / 200)
	local valley = 0.12 + 0.88 * smoothstep((math.abs(z - riverZ(x)) - 36) / 230)
	return math.max((foot + near + far + detail) * valley, 0)
end

-- The ground height at (x, z), given how far it is from the open ground. 0 on
-- all open ground except the river channel, which dips to the bed.
local function heightFrom(x: number, z: number, open: number): number
	local land = math.min(hillHeight(x, z, open) + mountainHeight(x, z), MAX_HEIGHT)
	local dz = math.abs(z - riverZ(x))
	if dz < RIVER_HALF then
		local bank
		if dz <= RIVER_FLAT_HALF then
			bank = RIVER_BED_Y + math.noise(x / 17, z / 17, 8.8) * 1.5
		else
			bank = RIVER_BED_Y * (1 - (dz - RIVER_FLAT_HALF) / (RIVER_HALF - RIVER_FLAT_HALF))
		end
		return math.min(bank, land)
	end
	return land
end

-- Distance to the open ground and to the nearest road centre line.
local function openAt(x: number, z: number): (number, number)
	if x < NEAR.minX or x > NEAR.maxX or z < NEAR.minZ or z > NEAR.maxZ then
		return FAR_OPEN, FAR_OPEN
	end
	return WorldPlan.openDistance(x, z)
end

-- The ground height at (x, z). 0 on all open ground.
function Ground.heightAt(x: number, z: number): number
	return heightFrom(x, z, (openAt(x, z)))
end

local function inside(x: number, z: number, minX: number, maxX: number, minZ: number, maxZ: number): boolean
	return x >= minX and x <= maxX and z >= minZ and z <= maxZ
end

local function near(x: number, z: number, point: MapLayout.Point, radius: number): boolean
	local dx, dz = x - point.x, z - point.z
	return dx * dx + dz * dz < radius * radius
end

local CAMPS = { MapLayout.ENEMY_SPAWNS.west, MapLayout.ENEMY_SPAWNS.east }
local GATE_APRON = { x = MapLayout.GATE_FRONT.x, y = 0, z = MapLayout.GATE_FRONT.z - 4 }

-- The surface material of the column at (x, z): ground height h, `open` from
-- the open ground, `road` from the nearest road centre line, and slope (rise
-- per stud).
local function materialAt(x: number, z: number, h: number, open: number, road: number, slope: number): Enum.Material
	local wall = MapLayout.WALL
	if inside(x, z, wall.minX, wall.maxX, wall.minZ, wall.maxZ) then
		-- The courtyard: cobbles worn through to earth in patches, older
		-- flagstones here and there, damp earth along the foot of the walls.
		local yard = MapLayout.COURTYARD
		local wear = math.noise(x / 9, z / 9, 8.8)
		local foot = math.min(x - yard.minX, yard.maxX - x, z - yard.minZ, yard.maxZ - z)
		if foot < 3 + wear * 5 then
			return if wear > 0 then M.Mud else M.Ground
		elseif wear > 0.3 then
			return M.Ground
		elseif wear < -0.32 then
			return M.Pavement
		end
		return M.Cobblestone
	elseif inside(x, z, -21, 21, -66, wall.minZ) then
		return M.Cobblestone -- gate passage and gatehouse approach
	end
	local fine = math.noise(x / 11, z / 11, 3.3) -- small patches, -0.5..0.5
	local patch = fbm(x, z, 24, 6.1, 2) -- wobble for patch edges

	-- The river: mud and dirt on the bed, sand and gravel bars at the water,
	-- dirt fraying into grass on the bank top.
	local river = math.abs(z - riverZ(x))
	if river < RIVER_HALF + 6 and h < 2 then
		if h < -6 then
			return if fine > 0.1 then M.Mud else M.Ground
		elseif h < -0.5 then
			if fine > 0.22 then
				return M.Rock
			elseif fine < -0.25 then
				return M.Mud
			end
			return M.Sand
		elseif fine > (river - RIVER_HALF) / 8 - 0.15 then
			return if fine > 0.3 then M.Sand else M.Ground
		end
	end

	-- Worn roads: packed dirt with muddy ruts, edges fraying into the grass.
	local edge = 6 + patch * 6
	if road < edge then
		return if math.noise(x / 7, z / 7, 6.6) > 0.18 then M.Mud else M.Ground
	elseif road < edge + 3 and fine > -0.05 then
		return M.Ground
	end
	-- Trampled ground before the gate and the sally port, damp at the wall foot.
	if near(x, z, GATE_APRON, 24 + patch * 14) or near(x, z, MapLayout.SALLY_PORT_OUTSIDE, 10 + patch * 8) then
		return if fine > 0.05 then M.Mud else M.Ground
	end
	if WorldPlan.distanceToBox(x, z, wall) < 3 + patch * 4 then
		return if fine > 0 then M.Mud else M.Ground
	end
	-- The war camps: churned mud at the heart, bare trodden earth around it.
	for _, camp in CAMPS do
		local dx, dz = x - camp.x, z - camp.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < WorldPlan.CAMP_RADIUS - 5 + patch * 20 then
			if d < 30 + patch * 12 then
				return if fine > 0 then M.Mud else M.Ground
			end
			return if fine > -0.2 then M.Ground else M.LeafyGrass
		end
	end
	-- The field: churned and trampled patches, most of them near the road.
	if open == 0 then
		if WorldPlan.distanceToBox(x, z, MapLayout.FIELD) == 0 then
			local trample = fbm(x, z, 30, 21.7, 2) + (1 - math.min(road / 70, 1)) * 0.22
			if trample > 0.36 then
				return M.Mud
			elseif trample > 0.24 then
				return M.Ground
			end
		end
		return if fine > 0.38 then M.Ground else M.LeafyGrass
	end

	-- Hills and mountains.
	local rocky = math.noise(x / 23, z / 23, 8.1)
	if slope > 1.2 + rocky * 0.3 then
		return if rocky > 0.1 then M.Slate else M.Rock -- cliffs and crags
	end
	if h > 170 + fbm(x, z, 90, 31.3, 2) * 50 then
		return M.Snow
	end
	if slope > 0.6 + rocky * 0.4 then
		return if rocky > 0.15 then M.Slate else M.Rock
	end
	if h > 90 then
		return if rocky > -0.1 then M.Rock else M.Ground -- bare upper slopes
	end
	if open > 40 and math.noise(x / 60, z / 60, 41.1) > 0.33 then
		return M.Rock -- outcrops
	end
	if h < 4 and open > 12 and fine > 0.3 then
		return M.Mud -- damp hollows
	end
	if open > 15 and fbm(x, z, 33, 1.9, 2) > 0.12 then
		return M.Ground -- bare forest floor
	end
	if open > 24 and math.noise(x / 55, z / 55, 51.7) > -0.05 then
		return M.Grass
	end
	return M.LeafyGrass
end

type Grid<T> = { { { T } } }

-- Writes one chunk of columns: solid ground up to the height, water above the
-- river bed up to WATER_Y. The region spans only the heights in this chunk (and
-- SHELL below its lowest column), so flat chunks are cheap.
local function writeChunk(terrain: Terrain, x0: number, z0: number, x1: number, z1: number)
	local nx, nz = (x1 - x0) / VOXEL, (z1 - z0) / VOXEL
	-- Heights one column wider all round, for slopes at the chunk edge.
	local heights: { [number]: { [number]: number } } = {}
	local opens: { { number } } = {}
	local roads: { { number } } = {}
	local minH: number, maxH: number = math.huge, -math.huge
	for ix = 0, nx + 1 do
		local hRow: { [number]: number } = {}
		heights[ix] = hRow
		local interiorX = ix >= 1 and ix <= nx
		if interiorX then
			opens[ix], roads[ix] = {}, {}
		end
		local x = x0 + (ix - 0.5) * VOXEL
		for iz = 0, nz + 1 do
			local z = z0 + (iz - 0.5) * VOXEL
			local open, road = openAt(x, z)
			local h = heightFrom(x, z, open)
			hRow[iz] = h
			if interiorX and iz >= 1 and iz <= nz then
				opens[ix][iz], roads[ix][iz] = open, road
				if h < minH then
					minH = h
				end
				if h > maxH then
					maxH = h
				end
			end
		end
	end
	local bottomY = math.max(BOTTOM_Y, math.floor((minH - SHELL) / VOXEL) * VOXEL)
	local topY = math.max(math.ceil(maxH / VOXEL) * VOXEL, 0) -- at least 0 for the water
	local ny = (topY - bottomY) / VOXEL

	local materials: Grid<Enum.Material> = {}
	local solid: Grid<number> = {}
	local liquid: Grid<number> = {}
	for ix = 1, nx do
		local mx, sx, lx = {}, {}, {}
		materials[ix], solid[ix], liquid[ix] = mx, sx, lx
		for iy = 1, ny do
			mx[iy], sx[iy], lx[iy] = {}, {}, {}
		end
		local x = x0 + (ix - 0.5) * VOXEL
		local row, west, east = heights[ix], heights[ix - 1], heights[ix + 1]
		for iz = 1, nz do
			local z = z0 + (iz - 0.5) * VOXEL
			local h = row[iz]
			local gx = (east[iz] - west[iz]) / (2 * VOXEL)
			local gz = (row[iz + 1] - row[iz - 1]) / (2 * VOXEL)
			local slope = math.sqrt(gx * gx + gz * gz)
			local material = materialAt(x, z, h, opens[ix][iz], roads[ix][iz], slope)
			for iy = 1, ny do
				local y0 = bottomY + (iy - 1) * VOXEL
				local fill = math.clamp((h - y0) / VOXEL, 0, 1)
				local water = math.clamp((WATER_Y - y0) / VOXEL, 0, 1)
				mx[iy][iz] = if fill > 0 then material else M.Air
				sx[iy][iz] = fill
				lx[iy][iz] = math.max(water - fill, 0)
			end
		end
	end
	local region = Region3.new(Vector3.new(x0, bottomY, z0), Vector3.new(x1, topY, z1))
	terrain:WriteVoxelChannels(region, VOXEL, {
		SolidMaterial = materials,
		SolidOccupancy = solid,
		LiquidOccupancy = liquid,
	})
end

-- Natural, slightly desaturated colours: muted olive grass, warm brown earth,
-- cool grey rock.
local COLOURS = {
	[M.LeafyGrass] = Color3.fromRGB(98, 110, 64),
	[M.Grass] = Color3.fromRGB(90, 104, 60),
	[M.Ground] = Color3.fromRGB(106, 90, 70),
	[M.Mud] = Color3.fromRGB(76, 64, 52),
	[M.Cobblestone] = Color3.fromRGB(100, 96, 88),
	[M.Pavement] = Color3.fromRGB(112, 108, 100),
	[M.Sand] = Color3.fromRGB(146, 134, 110),
	[M.Rock] = Color3.fromRGB(116, 116, 114),
	[M.Slate] = Color3.fromRGB(88, 90, 94),
	[M.Snow] = Color3.fromRGB(232, 236, 240),
}

function Ground.build()
	local terrain = workspace.Terrain
	terrain:Clear()
	for material, colour in COLOURS do
		terrain:SetMaterialColor(material, colour)
	end
	-- A calm, dark green-blue river.
	terrain.WaterColor = Color3.fromRGB(38, 60, 58)
	terrain.WaterTransparency = 0.25
	terrain.WaterReflectance = 0.35
	terrain.WaterWaveSize = 0.05
	terrain.WaterWaveSpeed = 4

	local lastYield = os.clock()
	for x0 = WORLD.minX, WORLD.maxX - 1, CHUNK do
		for z0 = WORLD.minZ, WORLD.maxZ - 1, CHUNK do
			writeChunk(terrain, x0, z0, math.min(x0 + CHUNK, WORLD.maxX), math.min(z0 + CHUNK, WORLD.maxZ))
			if os.clock() - lastYield > YIELD_SECONDS then
				task.wait()
				lastYield = os.clock()
			end
		end
	end
end

return Ground
