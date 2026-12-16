--!strict
-- Bullseye Bay: a round grass island with a sandy beach in a wide sea. Six areas
-- (town square in the middle, farm north, fort west, lookout east, beach south,
-- nature in the corners), four short roads joining them, six spawn pads around the
-- plaza and a golden target circling high above everything.

local Build = require(script.Parent.Parent.Build)
local Beach = require(script.Parent.Beach)
local Farm = require(script.Parent.Farm)
local Fort = require(script.Parent.Fort)
local Lookout = require(script.Parent.Lookout)
local Nature = require(script.Parent.Nature)
local Town = require(script.Parent.Town)

local AREAS = { Town, Farm, Fort, Beach, Lookout, Nature }

local GRASS_RADIUS = 150
local SAND_RADIUS = 168
local SPAWN_RADIUS = 22
local SPAWN_ANGLES = { 30, 90, 150, 210, 270, 330 } -- degrees around the plaza centre

-- Sunny but not glaring: an earlier version (brightness 3, strong bloom) was too
-- bright to look at in places.
local LIGHTING: Build.Lighting = {
	clockTime = 14,
	brightness = 2,
	exposure = -0.2,
	ambient = Color3.fromRGB(95, 95, 112),
	outdoorAmbient = Color3.fromRGB(130, 130, 148),
	atmosphere = {
		density = 0.3,
		offset = 0.15,
		color = Color3.fromRGB(199, 226, 255),
		decay = Color3.fromRGB(110, 160, 220),
		glare = 0,
		haze = 1.2,
	},
	colorCorrection = {
		brightness = -0.02,
		contrast = 0.05,
		saturation = 0.12,
		tint = Color3.fromRGB(255, 251, 245),
	},
	bloom = { intensity = 0.2, size = 16, threshold = 2.4 },
	sunRays = { intensity = 0.02, spread = 0.6 },
	clouds = { cover = 0.55, density = 0.6, color = Color3.fromRGB(255, 255, 255) },
}

-- The terrain: the island's body is two cylinders ending at y -4 (FillCylinder
-- rounds to whole 4-stud voxels, see Build.flatGround), and its top voxel layer
-- (-4..0) is written directly: half full puts the ground at 0, a quarter full at -1.
local TOP_LAYER_EXTENT = 172 -- covers the sand ring; a multiple of 4
local SOUTH_BEACH = { minX = -65, maxX = 65, minZ = 95, maxZ = 159 }

local function topLayerVoxel(x: number, z: number): (Enum.Material, number)
	local d = math.sqrt(x * x + z * z)
	local onSouthBeach = x >= SOUTH_BEACH.minX
		and x <= SOUTH_BEACH.maxX
		and z >= SOUTH_BEACH.minZ
		and z <= SOUTH_BEACH.maxZ
	if onSouthBeach and d <= SAND_RADIUS then
		return Enum.Material.Sand, 0.5 -- ground at 0
	elseif d <= GRASS_RADIUS then
		return Enum.Material.LeafyGrass, 0.5 -- ground at 0
	elseif d <= SAND_RADIUS then
		return Enum.Material.Sand, 0.25 -- ground at -1
	end
	return Enum.Material.Water, 0.5 -- matches the sea's surface at -2
end

local function buildTerrain(terrain: Terrain)
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Build.COLORS.grass)
	terrain:SetMaterialColor(Enum.Material.Sand, Build.COLORS.sand)
	terrain.WaterColor = Color3.fromRGB(20, 140, 200)
	terrain.WaterTransparency = 0.6
	terrain.WaterReflectance = 0.3
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8

	local sea = 1200 -- wide enough that the edge of the water is past the horizon
	terrain:FillBlock(CFrame.new(0, -16, 0), Vector3.new(sea, 8, sea), Enum.Material.Sand) -- seabed
	terrain:FillBlock(CFrame.new(0, -7, 0), Vector3.new(sea, 10, sea), Enum.Material.Water) -- surface at -2
	terrain:FillCylinder(CFrame.new(0, -10, 0), 12, SAND_RADIUS, Enum.Material.Sand) -- -16..-4
	terrain:FillCylinder(CFrame.new(0, -12, 0), 16, GRASS_RADIUS, Enum.Material.LeafyGrass) -- -20..-4

	local cells = TOP_LAYER_EXTENT * 2 // 4
	local materials: { { { Enum.Material } } } = {}
	local occupancies: { { { number } } } = {}
	for i = 1, cells do
		local x = -TOP_LAYER_EXTENT + 4 * i - 2 -- voxel centre
		local materialRow: { Enum.Material } = {}
		local occupancyRow: { number } = {}
		for k = 1, cells do
			local z = -TOP_LAYER_EXTENT + 4 * k - 2
			materialRow[k], occupancyRow[k] = topLayerVoxel(x, z)
		end
		materials[i] = { materialRow }
		occupancies[i] = { occupancyRow }
	end
	local corner = Vector3.new(TOP_LAYER_EXTENT, 0, TOP_LAYER_EXTENT)
	terrain:WriteVoxels(Region3.new(-corner - Vector3.new(0, 4, 0), corner), 4, materials, occupancies)
end

-- Four paved roads from the plaza edge out to where each area begins (the areas
-- continue them inside their own footprints).
local ROAD_FROM = 31 -- starts under the plaza floor
local ROAD_TO = 55
local ROAD_WIDTH = 10
local ROAD_COLOR = Color3.fromRGB(214, 186, 140)

local function addRoads(parent: Instance)
	local roads = Build.model("Roads", parent)
	local length = ROAD_TO - ROAD_FROM
	local middle = (ROAD_FROM + ROAD_TO) / 2
	for _, yaw in { 0, 90, 180, 270 } do
		local turn = CFrame.Angles(0, math.rad(yaw), 0)
		local centre = turn * CFrame.new(0, 0.1, -middle)
		Build.block(roads, centre, Vector3.new(ROAD_WIDTH, 0.2, length), ROAD_COLOR, Enum.Material.Pavement)
		for _, side in { -1, 1 } do
			local edge = centre * CFrame.new(side * (ROAD_WIDTH / 2 - 0.3), 0.02, 0)
			Build.block(roads, edge, Vector3.new(0.6, 0.2, length), Build.COLORS.cream)
		end
	end
end

-- The golden target sweeps a wide, fast circle high over the whole middle of the
-- island, turning edge-on as it spins: hard to hit on purpose.
local LEGENDARY: Build.Spot = {
	cframe = CFrame.new(0, 58, 0),
	tier = "Legendary",
	motion = { kind = "orbit", amount = 85, period = 16 },
}

local function build(parent: Model, terrain: Terrain): Build.Built
	buildTerrain(terrain)
	local spots: { Build.Spot } = {}
	for _, area in AREAS do
		for _, spot in area.build(parent) do
			table.insert(spots, spot)
		end
	end
	table.insert(spots, LEGENDARY)
	addRoads(parent)

	-- Spawn pads on a ring in the plaza, each facing the fountain.
	local spawns: { CFrame } = {}
	for _, degrees in SPAWN_ANGLES do
		local angle = math.rad(degrees)
		local position = Vector3.new(math.cos(angle) * SPAWN_RADIUS, 0, math.sin(angle) * SPAWN_RADIUS)
		table.insert(spawns, CFrame.lookAt(position, Vector3.zero))
	end
	return { spots = spots, spawns = spawns }
end

local map: Build.MapDef = {
	name = "Bullseye Bay",
	lighting = LIGHTING,
	build = build,
}

return map
