--!strict
-- Builds one map at a time from code and swaps to the next between rounds. A map is
-- a folder under maps/ whose Map.luau returns a Build.MapDef (its lighting, and a
-- build function that makes the terrain and parts and says where targets and
-- spawns go). Loading a map removes the previous one completely, then applies the
-- new lighting, builds it, adds spawn pads and an invisible boundary, and sets the
-- ReplicatedStorage attribute MapName so clients can announce it.
--
-- The template Baseplate and SpawnLocation (if the place has them) are hidden and
-- switched off during play only; the saved place is never changed.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Parent.maps.Build)
local BullseyeBay = require(script.Parent.Parent.maps.BullseyeBay.Map)
local SnowglobeVillage = require(script.Parent.Parent.maps.SnowglobeVillage.Map)
local TumbleweedCanyon = require(script.Parent.Parent.maps.TumbleweedCanyon.Map)

-- Played in this order, then round again.
local MAPS: { Build.MapDef } = { BullseyeBay, SnowglobeVillage, TumbleweedCanyon }

local BOUNDARY = 200 -- invisible walls at ±BOUNDARY on X and Z

local MapService = {}

local current: Model? = nil

local function effect<T>(parent: Instance, className: string): T
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return (existing :: any) :: T
	end
	local created = Instance.new(className :: any)
	created.Parent = parent
	return (created :: any) :: T
end

local function applyLighting(settings: Build.Lighting)
	Lighting.ClockTime = settings.clockTime
	Lighting.Brightness = settings.brightness
	Lighting.ExposureCompensation = settings.exposure
	Lighting.Ambient = settings.ambient
	Lighting.OutdoorAmbient = settings.outdoorAmbient
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.25
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3

	local atmosphere = effect(Lighting, "Atmosphere") :: Atmosphere
	atmosphere.Density = settings.atmosphere.density
	atmosphere.Offset = settings.atmosphere.offset
	atmosphere.Color = settings.atmosphere.color
	atmosphere.Decay = settings.atmosphere.decay
	atmosphere.Glare = settings.atmosphere.glare
	atmosphere.Haze = settings.atmosphere.haze

	local color = effect(Lighting, "ColorCorrectionEffect") :: ColorCorrectionEffect
	color.Brightness = settings.colorCorrection.brightness
	color.Contrast = settings.colorCorrection.contrast
	color.Saturation = settings.colorCorrection.saturation
	color.TintColor = settings.colorCorrection.tint

	local bloom = effect(Lighting, "BloomEffect") :: BloomEffect
	bloom.Intensity = settings.bloom.intensity
	bloom.Size = settings.bloom.size
	bloom.Threshold = settings.bloom.threshold

	local sunRays = effect(Lighting, "SunRaysEffect") :: SunRaysEffect
	sunRays.Intensity = settings.sunRays.intensity
	sunRays.Spread = settings.sunRays.spread

	local clouds = effect(Workspace.Terrain, "Clouds") :: Clouds
	clouds.Cover = settings.clouds.cover
	clouds.Density = settings.clouds.density
	clouds.Color = settings.clouds.color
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

local function addSpawns(parent: Instance, spawns: { CFrame })
	local folder = Build.model("Spawns", parent)
	for _, cframe in spawns do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = "Spawn"
		spawn.Shape = Enum.PartType.Cylinder
		spawn.Size = Vector3.new(0.6, 7, 7)
		-- A cylinder's axis is its X: roll it upright. Players face the LookVector.
		spawn.CFrame = cframe * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90))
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

function MapService.Init()
	hideTemplatePieces()
end

function MapService.Start() end

-- How many maps there are.
function MapService.count(): number
	return #MAPS
end

-- Removes the current map and builds map number `index` (1..count()) in its place.
-- Returns every target spot on it, in a fixed order (the index is the spot's id).
-- Does not yield; players standing on the old map should be respawned afterwards.
function MapService.load(index: number): { Build.Spot }
	local def = MAPS[index]
	if current then
		current:Destroy()
		current = nil
	end
	local terrain = Workspace.Terrain
	terrain:Clear()
	applyLighting(def.lighting)

	local map = Build.model("Map")
	local built = def.build(map, terrain)
	addSpawns(map, built.spawns)
	addBoundary(map)
	map.Parent = Workspace
	current = map
	ReplicatedStorage:SetAttribute("MapName", def.name)
	print(`[map] {def.name} loaded`)
	return built.spots
end

return MapService
