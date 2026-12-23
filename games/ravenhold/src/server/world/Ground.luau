--!strict
--!native
-- The ground: one heightfield of Terrain written voxel by voxel, from the
-- castle out to the mountains on the horizon. Its top is exactly Y = 0 on all
-- open ground (WorldPlan.openDistance): the field, the roads, the courtyard,
-- the castle and its apron, the river banks and bridge ends, and the camps.
-- Just beyond it the meadow begins to swell gently (from about 0.7 studs down
-- to 1.3 up), so no flat shelf runs round the open ground, and then the land
-- rolls into forested hills with a few rocky ridges and terraced crags; further
-- out a broken range of foothills, then high mountains with rock faces and snow
-- on the peaks. The river runs in its channel under the bridge and bends north
-- out of sight through a valley in the mountains.
-- The packed-earth roads have a continuous tread, a worn shoulder and
-- rough grass at the lip of the ditches. Grass and LeafyGrass mix in broad
-- drifts in the meadows. Damp soil skirts the foot of the walls.
-- The camps are barer toward their centres. Mud, gravel and stones
-- at the water give way to turf on the banks and rock on steep slopes.
-- The water stands at WATER_Y, low enough under the bridge deck that
-- its arches read (Bridge.luau springs them just under it); BridgeRiver reads
-- this level for the reeds and driftwood.
-- Gotchas (docs/notes/terrain-scripting.md): never set Terrain.Decoration or
-- GrassLength. SetMaterialColor rejects Water. LeafyGrass grows no blades
-- so it can sit under pads and beside the wheel tracks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Valley = require(ReplicatedStorage.Shared.logic.Valley)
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

local WATER_Y = -5
Ground.WATER_Y = WATER_Y
local RIVER_BED_Y = -13
local RIVER_CENTRE_Z = (MapLayout.RIVER.minZ + MapLayout.RIVER.maxZ) / 2
local RIVER_HALF = (MapLayout.RIVER.maxZ - MapLayout.RIVER.minZ) / 2
-- The flat bed; the banks slope up over the last 7 studs, so the water's
-- edge (about 15.3 from the centre line) meets the bridge's abutments.
local RIVER_FLAT_HALF = RIVER_HALF - 7
local RIVER_BEND_X = 310 -- clear of the cultivated banks

-- How far beyond the open ground the hills start to rise.
local FLAT_MARGIN = 8
local HILL_RAMP = 55
local TERRACE = 7 -- height of one ledge on the terraced crags
-- Meadow swells start this far from the open ground (past the fences that
-- stand 2.5 studs outside the road corridors and need flat ground) and reach
-- full size MEADOW_RAMP further out. They stay within MEADOW_LOW..MEADOW_HIGH,
-- so a hollow never reaches the water level.
local MEADOW_FLAT = 4
local MEADOW_RAMP = 20
local MEADOW_LOW, MEADOW_HIGH = -0.7, 1.3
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
-- the farms so its ends are hidden behind the mountains.
local function riverZ(x: number): number
	local beyond = math.max(math.abs(x) - RIVER_BEND_X, 0)
	return RIVER_CENTRE_Z - beyond * beyond / 1500 + math.sin(beyond / 57) * math.min(beyond / 6, 26)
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
	-- Three broken ridgelines behind the castle, with gaps out to the snow.
	local crags = math.max(
		0,
		1 - ((x - 266) / 137) ^ 2 - ((z - 32) / 144) ^ 2,
		1 - ((x + 270) / 128) ^ 2 - ((z - 32) / 153) ^ 2,
		1 - ((x + 46) / 206) ^ 2 - ((z - 244) / 103) ^ 2
	)
	if crags > 0 then
		h += smoothstep(crags * 1.45) * (64 + 54 * ridged(x, z, 118, 11.7) + 42 * fbm(x, z, 56, 4.4, 3))
	end
	return math.max(h * blend, 0)
end

-- Gentle swells: 0 within MEADOW_FLAT of the open ground, long low rises and
-- shallow hollows beyond. They carry on under the hills, so the meadow runs
-- into the forest without a seam.
local function meadowHeight(x: number, z: number, open: number): number
	if open <= MEADOW_FLAT then
		return 0
	end
	local blend = smoothstep((open - MEADOW_FLAT) / MEADOW_RAMP)
	return math.clamp(0.3 + fbm(x, z, 70, 23.9, 2) * 2.8, MEADOW_LOW, MEADOW_HIGH) * blend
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
	local foot = smoothstep((d - 500) / 260) * 54
	local nearMask = smoothstep((fbm(x, z, 320, 11.3, 2) + 0.12) / 0.3)
	local nearBand = smoothstep((d - 590) / 90) * (1 - smoothstep((d - 730) / 80))
	local near = nearBand * nearMask * (36 + 64 * ridged(x, z, 150, 12.9) ^ 1.5)
	local far = smoothstep((d - 760) / 150) * (85 + 112 * ridged(x, z, 290, 14.1) ^ 1.4 + 115 * fbm(x, z, 245, 15.7, 4))
	local detail = fbm(x, z, 55, 17.9, 3) * 27 * smoothstep((d - 560) / 200)
	local valley = 0.12 + 0.88 * smoothstep((math.abs(z - riverZ(x)) - 36) / 230)
	return math.max((foot + near + far + detail) * valley, 0)
end

-- The ground height at (x, z), given how far it is from the open ground. 0 on
-- all open ground except the river channel, which dips to the bed.
local function heightFrom(x: number, z: number, open: number): number
	local land = math.min(hillHeight(x, z, open) + meadowHeight(x, z, open) + mountainHeight(x, z), MAX_HEIGHT)
	land = Valley.height(x, z, open, land)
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
-- The young corn field in OutsideField. Windblown terrain grass
-- supplies the fine blades between the planted rows.
Ground.CORN = { minX = 124, maxX = 188, minZ = -250, maxZ = -181 }
local SALLY_JOIN = { x = -6, y = 0, z = -95 }

-- Blades grow in swathes on the shoulders and up to the stone footings.
-- Leave short turf in the wheel tracks, on the pads and under the towers.
local function turf(x: number, z: number, road: number): Enum.Material
	local growth = fbm(x, z, 39, 44.4, 2) + 0.3 * math.noise(x / 11, z / 11, 1.1)
	if road < 9 - growth * 4 or WorldPlan.distanceToBox(x, z, MapLayout.WALL) < 4 then
		return M.LeafyGrass
	end
	local field = MapLayout.FIELD
	if inside(x, z, field.minX, field.maxX, field.minZ, field.maxZ) then
		for _, pad in MapLayout.PADS do
			if pad.kind == "field" and near(x, z, pad.position, 6) then
				return M.LeafyGrass
			end
		end
	end
	-- Ditch banks stay green longer than exposed meadow.
	return if growth > (if road < 18 then -0.37 else -0.3) then M.Grass else M.LeafyGrass
end

-- The surface material of the column at (x, z): ground height h, `open` and
-- `road` from openAt, and slope (rise per stud). Columns are 4 studs wide, so
-- every pattern here is several columns across: anything finer reads as speckle.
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
	elseif inside(x, z, -10, 10, -64, wall.minZ) then
		return M.Cobblestone -- gate passage and gatehouse approach
	end
	local fine = math.noise(x / 13, z / 13, 3.3) -- patches a few columns wide, -0.5..0.5
	local patch = fbm(x, z, 28, 6.1, 2) -- wobble for patch edges
	local damp = math.noise(x / 26, z / 26, 6.6) -- where water stands after rain

	-- The river: mud and earth on the bed; at the waterline mud, wet gravel
	-- (Sand, tinted like earth) and stones; up the bank, earth and mud thin
	-- out into turf, with no hard edge.
	local river = math.abs(z - riverZ(x))
	if river < RIVER_HALF + 8 and h < 1.5 then
		if h < WATER_Y - 1.5 then
			return if fine > 0.1 then M.Mud else M.Ground
		elseif h < WATER_Y + 1 then
			if fine > 0.3 then
				return M.Rock
			elseif fine > 0.05 and patch > -0.1 then
				return M.Sand
			end
			return M.Mud
		end
		-- 1 at the water's edge, 0 at the top of the bank's apron.
		local wet = math.clamp((RIVER_HALF + 8 - river) / 10, 0, 1)
		if fine + patch * 0.6 > 0.5 - wet * 0.8 then
			if wet > 0.45 and fine > 0.38 then
				return M.Rock
			end
			return if damp > 0 or wet > 0.7 then M.Mud else M.Ground
		end
	end

	-- Keep one material across the wheel tracks. A second texture in even
	-- one voxel makes a four-stud square of light sand or black mud.
	if Valley.onPath(x, z) or road < 7.5 + patch * 3.5 + fine then
		return M.Ground
	end
	-- The cart road flares to the gate. Boots from the sally port have
	-- worn a narrower shortcut into its west shoulder.
	if z <= wall.minZ and z >= SALLY_JOIN.z - 5 then
		local apron = 7.5 + 8 * smoothstep(1 - (MapLayout.GATE_FRONT.z - z) / 25)
		if
			math.abs(x) < apron + patch * 4
			or WorldPlan.distanceToSegment(x, z, MapLayout.SALLY_PORT_OUTSIDE, SALLY_JOIN) < 3.8 + patch * 2
			or near(x, z, MapLayout.SALLY_PORT_OUTSIDE, 7 + patch * 2)
		then
			return M.Ground
		end
	end
	if WorldPlan.distanceToBox(x, z, wall) < 4 + patch * 5 then
		return if damp > 0.22 then M.Mud else M.Ground
	end
	-- The war camps: trampled patches of three earth tones (earth, dark mud,
	-- pale dust) with turf between them, the turf giving out toward the middle
	-- and taking over toward the edge.
	for _, camp in CAMPS do
		local dx, dz = x - camp.x, z - camp.z
		local d = math.sqrt(dx * dx + dz * dz)
		local reach = WorldPlan.CAMP_RADIUS - 2 + patch * 22
		if d < reach then
			local trodden = 1 - d / reach -- 1 at the spawn point, 0 at the edge
			local cell = math.noise(x / 17, z / 17, 12.3)
			if cell - trodden * 0.8 + 0.2 > 0.1 then
				return M.LeafyGrass
			end
			local tone = math.noise(x / 11, z / 11, 19.7)
			if damp > 0.22 or tone < -0.22 then
				return M.Mud
			elseif tone > 0.16 then
				return M.Sand
			end
			return M.Ground
		end
	end
	local corn = Ground.CORN
	if inside(x, z, corn.minX, corn.maxX, corn.minZ, corn.maxZ) and road > 17 then
		return M.Grass
	end
	if open <= FLAT_MARGIN then
		return turf(x, z, road)
	end

	-- Broad seams of slate run through the bluffs. Keep the snowline
	-- continuous on the high ridges, with exposed rock on the steep faces.
	if h > 152 then
		local snowline = 174 + math.noise(x / 155, z / 155, 31.3) * 25
		if h > snowline + math.max(0, slope - 0.85) * 34 then
			return M.Snow
		end
	end
	local seam = math.noise(x / 86, z / 86, 8.1)
	if h > 88 + seam * 31 or slope > 0.75 + seam * 0.3 then
		return if seam > 0.18 then M.Slate else M.Rock
	end
	if open > 40 and math.noise(x / 60, z / 60, 41.1) > 0.33 then
		return M.Rock -- outcrops
	end
	if open > 15 and fbm(x, z, 33, 1.9, 2) > 0.14 then
		return M.Ground -- bare forest floor
	end
	return turf(x, z, road)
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
				-- Smooth terrain puts the surface half a cell above the
				-- occupancy boundary. A half-filled top cell meets Y=0.
				local fill = math.clamp((h - y0) / VOXEL - 0.5, 0, 1)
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

-- Natural, muted colours: two close olive greens so the Grass and LeafyGrass
-- drifts read as one meadow. Mud and earth meet at the river and the wall.
-- Reserve pale sand for the waterline and the camps.
local COLOURS = {
	[M.LeafyGrass] = Color3.fromRGB(87, 94, 74),
	[M.Grass] = Color3.fromRGB(79, 89, 67),
	[M.Ground] = Color3.fromRGB(119, 106, 86),
	[M.Mud] = Color3.fromRGB(104, 93, 77),
	[M.Cobblestone] = Color3.fromRGB(100, 96, 88),
	[M.Pavement] = Color3.fromRGB(112, 108, 100),
	[M.Sand] = Color3.fromRGB(91, 83, 72),
	[M.Rock] = Color3.fromRGB(103, 102, 98),
	[M.Slate] = Color3.fromRGB(97, 98, 96),
	[M.Snow] = Color3.fromRGB(211, 218, 222),
}

-- Terrain grass blades lose much more fill light in evening shade than
-- the soil. Change the tint only when a channel actually steps.
local lastStep = 0
function Ground.meadow(dusk: number)
	local step = math.round(dusk * 32)
	if step == lastStep then
		return
	end
	lastStep = step
	for _, material in { M.Grass, M.LeafyGrass } do
		local source = COLOURS[material]
		workspace.Terrain:SetMaterialColor(material, source:Lerp(Color3.fromRGB(117, 126, 97), step / 32))
	end
end

function Ground.build()
	local terrain = workspace.Terrain
	terrain:Clear()
	for material, colour in COLOURS do
		terrain:SetMaterialColor(material, colour)
	end
	-- A calm, dark green-grey river.
	terrain.WaterColor = Color3.fromRGB(44, 62, 60)
	terrain.WaterTransparency = 0.3
	terrain.WaterReflectance = 0.3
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
