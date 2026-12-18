--!strict
-- The light over the siege: a mild, slightly hazy temperate day. GameService
-- tweens Lighting.ClockTime from 13.5 at wave 1 to 18.3 at wave 20; this sets
-- the look and follows the clock, blending every setting between a DAY and a
-- DUSK key, so the last waves are a soft, readable evening rather than an
-- orange glow.
-- The look comes from daylight, not effects: pale grey-blue haze that softens
-- the far mountains, soft shadows, gentle ambient light, a faint bloom that
-- only fires and the sun's glare reach, and a grade that takes a little
-- saturation out and adds a touch of warmth. No sun rays and no depth of field,
-- so the fight stays sharp.
-- LightingStyle is Realistic (Lighting.Technology is retired and scripts
-- cannot set it; see docs/notes/script-capability-limits.md).

local Lighting = game:GetService("Lighting")

local Sky = {}

type Key = {
	brightness: number,
	exposure: number,
	ambient: Color3,
	outdoorAmbient: Color3,
	sunTint: Color3,
	airColour: Color3,
	airDecay: Color3,
	density: number,
	haze: number,
	glare: number,
	grade: Color3,
	contrast: number,
	saturation: number,
}

-- Early afternoon: neutral daylight, a pale grey-blue sky, shadows that read
-- but are never black. EnvironmentDiffuseScale adds the sky's own light, so the
-- ambient colours stay low.
local DAY: Key = {
	brightness = 2.6,
	exposure = 0,
	ambient = Color3.fromRGB(40, 42, 46),
	outdoorAmbient = Color3.fromRGB(96, 100, 108),
	sunTint = Color3.fromRGB(255, 249, 240),
	airColour = Color3.fromRGB(196, 204, 212),
	airDecay = Color3.fromRGB(150, 156, 164),
	density = 0.32,
	haze = 1.8,
	glare = 0,
	grade = Color3.fromRGB(255, 251, 244),
	contrast = 0.04,
	saturation = -0.12,
}

-- Evening: a lower, warmer sun and a soft warm-grey haze, lifted a little so
-- the field stays readable as the light fades.
local DUSK: Key = {
	brightness = 2,
	exposure = 0.3,
	ambient = Color3.fromRGB(44, 44, 50),
	outdoorAmbient = Color3.fromRGB(104, 102, 108),
	sunTint = Color3.fromRGB(255, 222, 188),
	airColour = Color3.fromRGB(206, 196, 186),
	airDecay = Color3.fromRGB(132, 132, 144),
	density = 0.35,
	haze = 2.2,
	glare = 0.2,
	grade = Color3.fromRGB(255, 246, 234),
	contrast = 0.05,
	saturation = -0.1,
}

-- The look is DAY until this clock and DUSK from the last wave's clock on.
local WARM_FROM = 14.5
local WARM_TO = 18.3

-- The effect of this class under `parent`, reusing one already there.
local function effect<T>(parent: Instance, className: string): T
	local existing = parent:FindFirstChildOfClass(className)
	if existing then
		return (existing :: any) :: T
	end
	local created = Instance.new(className :: any)
	created.Parent = parent
	return (created :: any) :: T
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Sets everything that follows the time of day.
local function follow(atmosphere: Atmosphere, grade: ColorCorrectionEffect)
	local c = math.clamp((Lighting.ClockTime - WARM_FROM) / (WARM_TO - WARM_FROM), 0, 1)
	local t = c * c * (3 - 2 * c)
	Lighting.Brightness = lerp(DAY.brightness, DUSK.brightness, t)
	Lighting.ExposureCompensation = lerp(DAY.exposure, DUSK.exposure, t)
	Lighting.Ambient = DAY.ambient:Lerp(DUSK.ambient, t)
	Lighting.OutdoorAmbient = DAY.outdoorAmbient:Lerp(DUSK.outdoorAmbient, t)
	Lighting.ColorShift_Top = DAY.sunTint:Lerp(DUSK.sunTint, t)
	atmosphere.Color = DAY.airColour:Lerp(DUSK.airColour, t)
	atmosphere.Decay = DAY.airDecay:Lerp(DUSK.airDecay, t)
	atmosphere.Density = lerp(DAY.density, DUSK.density, t)
	atmosphere.Haze = lerp(DAY.haze, DUSK.haze, t)
	atmosphere.Glare = lerp(DAY.glare, DUSK.glare, t)
	grade.TintColor = DAY.grade:Lerp(DUSK.grade, t)
	grade.Contrast = lerp(DAY.contrast, DUSK.contrast, t)
	grade.Saturation = lerp(DAY.saturation, DUSK.saturation, t)
end

function Sky.build()
	Lighting.LightingStyle = Enum.LightingStyle.Realistic
	Lighting.PrioritizeLightingQuality = true
	Lighting.ClockTime = 13.5 -- GameService's first-wave clock
	-- A northern latitude keeps the sun lower, so shadows model the walls.
	Lighting.GeographicLatitude = 52
	Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4

	-- Keep any skybox textures the place has; a new Sky has Roblox's default.
	-- A small sun disc: a large one reads as a cartoon sun through the haze.
	local sky = effect(Lighting, "Sky") :: Sky
	sky.CelestialBodiesShown = true
	sky.SunAngularSize = 8
	sky.MoonAngularSize = 8
	sky.StarCount = 3000

	-- Offset low enough that the far mountains fade into the haze.
	local atmosphere = effect(Lighting, "Atmosphere") :: Atmosphere
	atmosphere.Offset = 0.15

	-- Faint, tight bloom that only the brightest highlights reach.
	local bloom = effect(Lighting, "BloomEffect") :: BloomEffect
	bloom.Enabled = true
	bloom.Intensity = 0.12
	bloom.Size = 14
	bloom.Threshold = 2.2

	local rays = effect(Lighting, "SunRaysEffect") :: SunRaysEffect
	rays.Enabled = false
	rays.Intensity = 0

	local grade = effect(Lighting, "ColorCorrectionEffect") :: ColorCorrectionEffect
	grade.Enabled = true
	grade.Brightness = 0

	-- Players need to see the whole field, so no blur at any distance.
	local depth = effect(Lighting, "DepthOfFieldEffect") :: DepthOfFieldEffect
	depth.Enabled = false

	-- Broken white-grey cumulus. Terrain:Clear() leaves the Terrain's children.
	local clouds = effect(workspace.Terrain, "Clouds") :: Clouds
	clouds.Enabled = true
	clouds.Cover = 0.55
	clouds.Density = 0.55
	clouds.Color = Color3.fromRGB(228, 228, 228)

	follow(atmosphere, grade)
	-- Server-set Lighting replicates, so every client sees the same light.
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
		follow(atmosphere, grade)
	end)

	-- Wind from the west: smoke and clouds drift east, the way every flag flies.
	workspace.GlobalWind = Vector3.new(7, 0, 1.5)
end

return Sky
