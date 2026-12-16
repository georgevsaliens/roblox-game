--!strict
-- Snowglobe Village: a snowy valley village under a heavy winter sky, ringed by
-- mountains. Areas (see each file's header for details):
--   Square     the middle: giant decorated pine, stalls, the six spawn points
--   Cottages   north: a lane of cottages (three enterable) and the Workshop with
--              its clock tower at the end of it
--   Pond       east: skating pond with a gazebo, ice-fishing hut, bridge over the
--              frozen creek that runs south, skating hut
--   SkiHill    west: a 38-high slope, chairlift, lodge on the plateau, ski jump
--   IceFort    south-west: walled ice fort with four towers and a keep
--   Forest     the corners: rock arch, rock lookout, treehouse, lumber camp, pines
--   Mountains  the ring outside the walls at +-200
-- Plus four launch pads, a light snowfall, and the golden target circling high
-- over the whole middle.

local Build = require(script.Parent.Parent.Build)
local Cottages = require(script.Parent.Cottages)
local Forest = require(script.Parent.Forest)
local IceFort = require(script.Parent.IceFort)
local Mountains = require(script.Parent.Mountains)
local Pond = require(script.Parent.Pond)
local SkiHill = require(script.Parent.SkiHill)
local Square = require(script.Parent.Square)
local Workshop = require(script.Parent.Workshop)

local SPAWN_RADIUS = 22
local SPAWN_ANGLES = { 30, 90, 150, 210, 270, 330 } -- degrees around the tree

-- Winter midday, soft: snow is bright, so the exposure is below zero and bloom
-- barely there. Hazier and cloudier than Bullseye Bay.
local LIGHTING: Build.Lighting = {
	clockTime = 13,
	brightness = 1.8,
	exposure = -0.4,
	ambient = Color3.fromRGB(100, 108, 128),
	outdoorAmbient = Color3.fromRGB(136, 146, 168),
	atmosphere = {
		density = 0.35,
		offset = 0.15,
		color = Color3.fromRGB(208, 222, 240),
		decay = Color3.fromRGB(120, 150, 196),
		glare = 0,
		haze = 1.5,
	},
	colorCorrection = {
		brightness = -0.02,
		contrast = 0.05,
		saturation = 0.05,
		tint = Color3.fromRGB(244, 248, 255),
	},
	bloom = { intensity = 0.15, size = 16, threshold = 2.5 },
	sunRays = { intensity = 0.01, spread = 0.6 },
	clouds = { cover = 0.75, density = 0.65, color = Color3.fromRGB(205, 210, 222) },
}

-- Snow on the whole floor (a little grey-blue so it does not blind), slate under it.
local function buildTerrain(terrain: Terrain)
	terrain:SetMaterialColor(Enum.Material.Snow, Color3.fromRGB(225, 232, 242))
	terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(110, 118, 132))
	Build.flatGround(terrain, 240, function()
		return Enum.Material.Snow
	end, Enum.Material.Slate)
end

-- A light snowfall: nine big invisible slabs high up, each with a gentle emitter.
local function addSnowfall(parent: Instance)
	local folder = Build.model("Snowfall", parent)
	for _, x in { -120, 0, 120 } do
		for _, z in { -120, 0, 120 } do
			local slab = Instance.new("Part")
			slab.Name = "SnowEmitter"
			slab.Anchored = true
			slab.CanCollide = false
			slab.CanQuery = false
			slab.CanTouch = false
			slab.CastShadow = false
			slab.Transparency = 1
			slab.Size = Vector3.new(130, 1, 130)
			slab.Position = Vector3.new(x, 78, z)
			local emitter = Instance.new("ParticleEmitter")
			emitter.Rate = 10
			emitter.Lifetime = NumberRange.new(11, 13)
			emitter.Speed = NumberRange.new(5, 7)
			emitter.Acceleration = Vector3.new(1.5, 0, 0.6)
			emitter.EmissionDirection = Enum.NormalId.Bottom
			emitter.Shape = Enum.ParticleEmitterShape.Box
			emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			emitter.SpreadAngle = Vector2.new(12, 12)
			emitter.Size = NumberSequence.new(0.45)
			emitter.Transparency = NumberSequence.new(0.15)
			emitter.Rotation = NumberRange.new(0, 360)
			emitter.RotSpeed = NumberRange.new(-50, 50)
			emitter.LightEmission = 0
			emitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
			emitter.Parent = slab
			slab.Parent = folder
		end
	end
end

-- The golden target sweeps a wide, slow-ish circle high over the whole middle of
-- the map. Everything within 100 studs of the centre is below 50 high.
local LEGENDARY: Build.Spot = {
	cframe = CFrame.new(0, 60, 0),
	tier = "Legendary",
	motion = { kind = "orbit", amount = 80, period = 16 },
}

local function build(parent: Model, terrain: Terrain): Build.Built
	buildTerrain(terrain)

	local spawns: { CFrame } = {}
	local avoid: { Vector3 } = {}
	for _, degrees in SPAWN_ANGLES do
		local angle = math.rad(degrees)
		local position = Vector3.new(math.cos(angle) * SPAWN_RADIUS, 0, math.sin(angle) * SPAWN_RADIUS)
		table.insert(spawns, CFrame.lookAt(position, Vector3.zero))
		table.insert(avoid, position)
	end

	local spots: { Build.Spot } = {}
	local pads: { Vector3 } = {}
	Square.build(parent, spots, pads)
	Cottages.build(parent, spots, pads)
	Workshop.build(parent, spots, pads)
	Pond.build(parent, spots, pads)
	SkiHill.build(parent, spots, pads)
	IceFort.build(parent, spots, pads)
	Forest.build(parent, spots, pads, avoid)
	Mountains.build(parent)
	addSnowfall(parent)
	table.insert(spots, LEGENDARY)
	return { spots = spots, spawns = spawns }
end

local map: Build.MapDef = {
	name = "Snowglobe Village",
	lighting = LIGHTING,
	build = build,
}

return map
