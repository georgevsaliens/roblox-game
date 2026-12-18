--!strict
-- The ground: Terrain written voxel by voxel, so its top is exactly Y = 0
-- wherever people walk (field, roads, courtyard, around the walls). Away from
-- that open ground it rolls into low hills; the river cuts a channel with
-- sloping banks; snow-capped mountains ring the horizon.
-- Gotchas (docs/notes/terrain-scripting.md): never set Terrain.Decoration or
-- GrassLength, SetMaterialColor rejects Water, and LeafyGrass grows no blades.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)

local Ground = {}

-- The voxel-written area (multiples of 4). Mountains beyond it hide its edge.
local EXTENT = { minX = -600, maxX = 600, minZ = -560, maxZ = 360 }
local BOTTOM_Y = -16
local TOP_Y = 24
local VOXEL = 4
local CHUNK = 128 -- studs per side of one WriteVoxelChannels call

local WATER_Y = -2
local RIVER_BED_Y = -10
local RIVER_CENTRE_Z = (MapLayout.RIVER.minZ + MapLayout.RIVER.maxZ) / 2
local RIVER_HALF = (MapLayout.RIVER.maxZ - MapLayout.RIVER.minZ) / 2
local RIVER_FLAT_HALF = RIVER_HALF / 2 -- the flat bed; banks slope up beyond

-- How far beyond the open ground the land stays flat before it starts to roll.
local FLAT_MARGIN = 8
local HILL_RAMP = 45

local function smoothstep(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

-- The ground height at (x, z), given how far it is from the open ground
-- (WorldPlan.openDistance). 0 on all open ground.
local function heightFrom(x: number, z: number, open: number): number
	local land = 0
	if open > FLAT_MARGIN then
		local blend = smoothstep((open - FLAT_MARGIN) / HILL_RAMP)
		local rolling = (math.noise(x / 120, z / 120, 0.31) + 0.5) * 11 + math.noise(x / 41, z / 41, 4.7) * 4
		local fromCentre = math.sqrt(x * x + (z + 120) ^ 2)
		local rise = math.clamp((fromCentre - 420) / 180, 0, 1) * 10
		land = math.min(blend * math.max(rolling + rise, 0), TOP_Y - 2)
	end
	local dz = math.abs(z - RIVER_CENTRE_Z)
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

-- The ground height at (x, z). 0 on all open ground.
function Ground.heightAt(x: number, z: number): number
	return heightFrom(x, z, (WorldPlan.openDistance(x, z)))
end

local function inside(x: number, z: number, minX: number, maxX: number, minZ: number, maxZ: number): boolean
	return x >= minX and x <= maxX and z >= minZ and z <= maxZ
end

-- The surface material of the column at (x, z) with ground height h, `open`
-- from the open ground and `road` from the nearest road centre line.
local function materialAt(x: number, z: number, h: number, open: number, road: number): Enum.Material
	local wall = MapLayout.WALL
	if inside(x, z, wall.minX, wall.maxX, wall.minZ, wall.maxZ) or inside(x, z, -21, 21, -66, wall.minZ) then
		return Enum.Material.Cobblestone -- courtyard, gate passage and gatehouse approach
	end
	if math.abs(z - RIVER_CENTRE_Z) < RIVER_HALF then
		if h < -5 then
			return Enum.Material.Mud
		elseif h < -0.5 then
			return Enum.Material.Sand
		end
		return Enum.Material.Ground
	end
	local wobble = math.noise(x / 19, z / 19, 3.3) * 2
	if road < 6.5 + wobble then
		return Enum.Material.Ground
	elseif road < 9 + wobble and math.noise(x / 9, z / 9, 6.1) > 0 then
		return Enum.Material.Mud
	end
	if h > 15 then
		return Enum.Material.Rock
	end
	if open > 15 and math.noise(x / 33, z / 33, 1.9) > 0.22 then
		return Enum.Material.Ground -- bare forest floor
	end
	return Enum.Material.LeafyGrass
end

type Grid<T> = { { { T } } }

-- Writes one chunk of columns: solid ground up to the height, water above the
-- river bed up to WATER_Y.
local function writeChunk(terrain: Terrain, x0: number, z0: number, x1: number, z1: number)
	local nx, ny, nz = (x1 - x0) / VOXEL, (TOP_Y - BOTTOM_Y) / VOXEL, (z1 - z0) / VOXEL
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
		for iz = 1, nz do
			local z = z0 + (iz - 0.5) * VOXEL
			local open, road = WorldPlan.openDistance(x, z)
			local h = heightFrom(x, z, open)
			local material = materialAt(x, z, h, open, road)
			for iy = 1, ny do
				local y0 = BOTTOM_Y + (iy - 1) * VOXEL
				local fill = math.clamp((h - y0) / VOXEL, 0, 1)
				local water = math.clamp((WATER_Y - y0) / VOXEL, 0, 1)
				mx[iy][iz] = if fill > 0 then material else Enum.Material.Air
				sx[iy][iz] = fill
				lx[iy][iz] = math.max(water - fill, 0)
			end
		end
	end
	local region = Region3.new(Vector3.new(x0, BOTTOM_Y, z0), Vector3.new(x1, TOP_Y, z1))
	terrain:WriteVoxelChannels(region, VOXEL, {
		SolidMaterial = materials,
		SolidOccupancy = solid,
		LiquidOccupancy = liquid,
	})
end

-- Mountains: big terrain domes of rock and slate in a ring beyond the forest,
-- the tallest capped with snow.
local function buildMountains(terrain: Terrain)
	local random = Random.new(77)
	local function mountain(x: number, z: number)
		local radius = random:NextNumber(100, 165)
		local centreY = -radius * random:NextNumber(0.3, 0.42)
		local material = if random:NextNumber() < 0.6 then Enum.Material.Rock else Enum.Material.Slate
		terrain:FillBall(Vector3.new(x, centreY, z), radius, material)
		local peak = centreY + radius
		if peak > 80 then
			terrain:FillBall(Vector3.new(x, peak - radius * 0.22, z), radius * 0.3, Enum.Material.Snow)
		end
	end
	for x = -780, 780, 150 do
		mountain(x + random:NextNumber(-40, 40), -680 + random:NextNumber(-40, 30))
		mountain(x + random:NextNumber(-40, 40), 470 + random:NextNumber(-20, 40))
		task.wait()
	end
	for z = -560, 380, 160 do
		mountain(-720 + random:NextNumber(-30, 30), z + random:NextNumber(-40, 40))
		mountain(720 + random:NextNumber(-30, 30), z + random:NextNumber(-40, 40))
		task.wait()
	end
end

function Ground.build()
	local terrain = workspace.Terrain
	terrain:Clear()
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(104, 122, 62))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(104, 88, 66))
	terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(80, 64, 50))
	terrain:SetMaterialColor(Enum.Material.Cobblestone, Color3.fromRGB(122, 118, 110))
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(150, 134, 104))
	terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(112, 108, 102))
	terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(94, 96, 98))
	terrain.WaterColor = Color3.fromRGB(52, 74, 66)
	terrain.WaterTransparency = 0.4
	terrain.WaterReflectance = 0.5
	terrain.WaterWaveSize = 0.08
	terrain.WaterWaveSpeed = 6

	local written = 0
	for x0 = EXTENT.minX, EXTENT.maxX - 1, CHUNK do
		for z0 = EXTENT.minZ, EXTENT.maxZ - 1, CHUNK do
			writeChunk(terrain, x0, z0, math.min(x0 + CHUNK, EXTENT.maxX), math.min(z0 + CHUNK, EXTENT.maxZ))
			written += 1
			if written % 4 == 0 then
				task.wait()
			end
		end
	end
	buildMountains(terrain)
end

return Ground
