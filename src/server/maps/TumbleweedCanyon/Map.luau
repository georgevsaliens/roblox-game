--!strict
-- Tumbleweed Canyon: a sunny red-rock desert canyon with a small frontier town in
-- the middle. Areas: the main street and square (centre), the old mine (north), the
-- rope bridge between two mesas (west) and a hot-air balloon (north-east), the
-- oasis and the fossil dig site (south), the railway (south-east), striped mesas
-- walling the routes, and a ring of tall cliffs past the invisible walls. Six spawns
-- stand on the street square; the golden target circles high over the whole map.

local Build = require(script.Parent.Parent.Build)
local Desert = require(script.Parent.Desert)
local DigSite = require(script.Parent.DigSite)
local Heights = require(script.Parent.Heights)
local Layout = require(script.Parent.Layout)
local MainStreet = require(script.Parent.MainStreet)
local Mesas = require(script.Parent.Mesas)
local Mine = require(script.Parent.Mine)
local Oasis = require(script.Parent.Oasis)
local Railway = require(script.Parent.Railway)

local AREAS = { MainStreet, Mesas, Mine, Heights, Oasis, DigSite, Railway, Desert }

-- Warm late afternoon, soft: low sun, gentle bloom, a little dust in the air.
local LIGHTING: Build.Lighting = {
	clockTime = 16.5,
	brightness = 2,
	exposure = -0.3,
	ambient = Color3.fromRGB(110, 96, 100),
	outdoorAmbient = Color3.fromRGB(140, 124, 124),
	atmosphere = {
		density = 0.32,
		offset = 0.12,
		color = Color3.fromRGB(236, 200, 160),
		decay = Color3.fromRGB(200, 130, 90),
		glare = 0,
		haze = 1.3,
	},
	colorCorrection = {
		brightness = -0.02,
		contrast = 0.05,
		saturation = 0.1,
		tint = Color3.fromRGB(255, 245, 232),
	},
	bloom = { intensity = 0.18, size = 16, threshold = 2.5 },
	sunRays = { intensity = 0.02, spread = 0.6 },
	clouds = { cover = 0.35, density = 0.5, color = Color3.fromRGB(255, 240, 228) },
}

local SPAWN_POINTS = {
	Vector3.new(-16, 0, -10),
	Vector3.new(0, 0, -10),
	Vector3.new(16, 0, -10),
	Vector3.new(-16, 0, 10),
	Vector3.new(0, 0, 10),
	Vector3.new(16, 0, 10),
}

-- The golden target sweeps a wide, fast circle high over the middle of the map.
-- Every mesa inside its 80-stud circle is below 40 high.
local LEGENDARY: Build.Spot = {
	cframe = CFrame.new(0, 65, 0),
	tier = "Legendary",
	motion = { kind = "orbit", amount = 85, period = 16 },
}

-- Which terrain material covers the 4 x 4-stud column centred at (x, z).
local function pick(x: number, z: number): Enum.Material
	local pool = Layout.POOL
	local d = math.sqrt((x - pool.x) ^ 2 + (z - pool.z) ^ 2)
	if d <= pool.radius then
		return Enum.Material.Water
	elseif d <= pool.radius + 4 then
		return Enum.Material.Mud
	elseif d <= pool.radius + 14 then
		return Enum.Material.LeafyGrass
	end
	if math.abs(z) <= 10 and math.abs(x) <= 94 then
		return Enum.Material.Ground -- the street
	end
	local n = math.noise(x / 38, z / 38, 3.7)
	if n > 0.22 then
		return Enum.Material.Sandstone
	elseif n < -0.3 then
		return Enum.Material.Ground
	end
	return Enum.Material.Sand
end

local function buildTerrain(terrain: Terrain)
	terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(222, 184, 132))
	terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(204, 144, 100))
	terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(176, 128, 88))
	terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(128, 100, 72))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(150, 172, 84))
	terrain:SetMaterialColor(Enum.Material.Water, Color3.fromRGB(70, 170, 170))
	terrain.WaterColor = Color3.fromRGB(60, 170, 175)
	terrain.WaterTransparency = 0.55
	terrain.WaterReflectance = 0.25
	terrain.WaterWaveSize = 0.08
	terrain.WaterWaveSpeed = 6
	Build.flatGround(terrain, 240, pick, Enum.Material.Sandstone)
end

local function build(parent: Model, terrain: Terrain): Build.Built
	buildTerrain(terrain)
	local spots: { Build.Spot } = {}
	for _, area in AREAS do
		for _, spot in area.build(parent) do
			table.insert(spots, spot)
		end
	end
	table.insert(spots, LEGENDARY)

	-- Spawns on the square, each facing the well in the middle.
	local spawns: { CFrame } = {}
	for _, position in SPAWN_POINTS do
		table.insert(spawns, CFrame.lookAt(position, Vector3.new(0, 0, 0)))
	end
	return { spots = spots, spawns = spawns }
end

local map: Build.MapDef = {
	name = "Tumbleweed Canyon",
	lighting = LIGHTING,
	build = build,
}

return map
