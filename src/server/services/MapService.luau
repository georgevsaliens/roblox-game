--!strict
-- Builds the whole island from code when the server starts: sunny cartoon lighting,
-- terrain (grass island, sand beach, sea), the six map areas, spawn pads and an
-- invisible boundary out at sea. Collects every area's target spots for TargetService.
--
-- The template Baseplate and SpawnLocation (if the place has them) are hidden and
-- switched off during play only; the saved place is never changed.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Parent.map.Build)
local Beach = require(script.Parent.Parent.map.Beach)
local Farm = require(script.Parent.Parent.map.Farm)
local Fort = require(script.Parent.Parent.map.Fort)
local Lookout = require(script.Parent.Parent.map.Lookout)
local Nature = require(script.Parent.Parent.map.Nature)
local Town = require(script.Parent.Parent.map.Town)

local AREAS = { Town, Farm, Fort, Beach, Lookout, Nature }

local GRASS_RADIUS = 150
local SAND_RADIUS = 168
local BOUNDARY = 200 -- invisible walls at ±BOUNDARY on X and Z
local SPAWN_RADIUS = 22
local SPAWN_ANGLES = { 30, 90, 150, 210, 270, 330 } -- degrees around the plaza centre

local MapService = {}

local spots: { Build.Spot } = {}

local function effect<T>(className: string): T
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		return (existing :: any) :: T
	end
	local created = Instance.new(className :: any)
	created.Parent = Lighting
	return (created :: any) :: T
end

local function setUpLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(100, 100, 120)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 170)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3

	local atmosphere = effect("Atmosphere") :: Atmosphere
	atmosphere.Density = 0.27
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(199, 226, 255)
	atmosphere.Decay = Color3.fromRGB(110, 160, 220)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1

	local color = effect("ColorCorrectionEffect") :: ColorCorrectionEffect
	color.Saturation = 0.22
	color.Contrast = 0.08
	color.Brightness = 0.02
	color.TintColor = Color3.fromRGB(255, 250, 242)

	local bloom = effect("BloomEffect") :: BloomEffect
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 1.8

	local sunRays = effect("SunRaysEffect") :: SunRaysEffect
	sunRays.Intensity = 0.05
	sunRays.Spread = 0.8
end

local function setUpTerrain()
	local terrain = Workspace.Terrain
	terrain:SetMaterialColor(Enum.Material.Grass, Build.COLORS.grass)
	terrain:SetMaterialColor(Enum.Material.Sand, Build.COLORS.sand)
	terrain.WaterColor = Color3.fromRGB(20, 140, 200)
	terrain.WaterTransparency = 0.6
	terrain.WaterReflectance = 0.3
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	terrain.GrassLength = 0.25 -- short animated grass, so it does not hide the ground in first person

	-- Terrain's surface ends up `lift` studs above the top of a fill (measured in
	-- a playtest: filling to y -2 gives a surface at y 0), so every fill below aims
	-- that much lower than the surface it wants.
	local lift = 2
	local sea = 1200 -- wide enough that the edge of the water is past the horizon
	terrain:FillBlock(CFrame.new(0, -16 - lift, 0), Vector3.new(sea, 8, sea), Enum.Material.Sand) -- seabed at -12
	terrain:FillBlock(CFrame.new(0, -7 - lift, 0), Vector3.new(sea, 10, sea), Enum.Material.Water) -- surface at -2
	terrain:FillCylinder(CFrame.new(0, -7 - lift, 0), 12, SAND_RADIUS, Enum.Material.Sand) -- beach ring at -1
	terrain:FillCylinder(CFrame.new(0, -8 - lift, 0), 16, GRASS_RADIUS, Enum.Material.Grass) -- island at 0
	terrain:FillBlock(CFrame.new(0, -8 - lift, 127), Vector3.new(130, 16, 64), Enum.Material.Sand) -- south beach at 0

	if not terrain:FindFirstChildOfClass("Clouds") then
		local clouds = Instance.new("Clouds")
		clouds.Cover = 0.55
		clouds.Density = 0.6
		clouds.Color = Color3.fromRGB(255, 255, 255)
		clouds.Parent = terrain
	end
end

local function hideTemplatePieces()
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Transparency = 1
		baseplate.CanCollide = false
		baseplate.CanQuery = false
		baseplate.CanTouch = false
		for _, child in baseplate:GetChildren() do
			if child:IsA("Texture") or child:IsA("Decal") then
				child.Transparency = 1
			end
		end
	end
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") and child.Name == "SpawnLocation" then
			child.Enabled = false
			child.Transparency = 1
			child.CanCollide = false
			child.CanQuery = false
		end
	end
end

local function addSpawns(parent: Instance)
	local folder = Build.model("Spawns", parent)
	for _, degrees in SPAWN_ANGLES do
		local angle = math.rad(degrees)
		local x, z = math.cos(angle) * SPAWN_RADIUS, math.sin(angle) * SPAWN_RADIUS
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Shape = Enum.PartType.Cylinder
		spawn.Size = Vector3.new(0.6, 7, 7)
		-- Face the plaza centre, so every player starts looking into town.
		spawn.CFrame = CFrame.lookAt(Vector3.new(x, 0.3, z), Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		spawn.Anchored = true
		spawn.Neutral = true
		spawn.Duration = 0 -- no force field bubble in front of the camera
		spawn.Color = Build.COLORS.teal
		spawn.Material = Enum.Material.SmoothPlastic
		spawn.TopSurface = Enum.SurfaceType.Smooth
		spawn.Parent = folder
	end
end

local function addBoundary(parent: Instance)
	local folder = Build.model("Boundary", parent)
	local height = 300
	local thickness = 4
	local length = BOUNDARY * 2 + thickness * 2
	for _, side in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
		local size = if side.X ~= 0
			then Vector3.new(thickness, height, length)
			else Vector3.new(length, height, thickness)
		local wall = Build.block(folder, CFrame.new(side * (BOUNDARY + thickness / 2)), size, Build.COLORS.white)
		wall.Transparency = 1
		wall.CanQuery = false
		wall.CastShadow = false
	end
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

-- The golden target circles high above the town for the whole round.
local LEGENDARY_SPOTS: { Build.Spot } = {
	{
		cframe = CFrame.new(0, 48, 0),
		tier = "Legendary",
		motion = { kind = "orbit", amount = 55, period = 26 },
	},
}

function MapService.Init()
	setUpLighting()
	setUpTerrain()
	hideTemplatePieces()

	local map = Build.model("Map")
	for _, area in AREAS do
		for _, spot in area.build(map) do
			table.insert(spots, spot)
		end
	end
	for _, spot in LEGENDARY_SPOTS do
		table.insert(spots, spot)
	end
	addRoads(map)
	addSpawns(map)
	addBoundary(map)
	map.Parent = Workspace
end

function MapService.Start() end

-- Every target spot on the map, in a fixed order (the index is the spot's id).
function MapService.getSpots(): { Build.Spot }
	return spots
end

return MapService
