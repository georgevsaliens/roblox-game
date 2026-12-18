--!strict
-- The light over the siege: a clear, slightly hazy afternoon at wave 1 that
-- warms into golden hour and dusk by wave 20. GameService tweens
-- Lighting.ClockTime from 13.5 to 18.3; this sets the look and follows the
-- clock, blending every setting between a DAY and a DUSK key so the air, the
-- sunlight and the grade warm together as the sun sinks.
-- Lighting.Technology cannot be set from scripts (RobloxScriptSecurity): set it
-- to Future in Studio's Lighting properties. The settings also suit ShadowMap.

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
	rays: number,
}

-- Early afternoon: neutral, cool-grey haze, shadows that read but are not black.
local DAY: Key = {
	brightness = 3,
	exposure = 0,
	ambient = Color3.fromRGB(44, 42, 44),
	outdoorAmbient = Color3.fromRGB(112, 112, 118),
	sunTint = Color3.fromRGB(255, 246, 234),
	airColour = Color3.fromRGB(198, 202, 208),
	airDecay = Color3.fromRGB(104, 112, 128),
	density = 0.3,
	haze = 1,
	glare = 0.2,
	grade = Color3.fromRGB(255, 250, 244),
	contrast = 0.1,
	saturation = -0.06,
	rays = 0.05,
}

-- Sunset: low amber sun, warm glowing haze, a touch more exposure as it dims.
local DUSK: Key = {
	brightness = 2.4,
	exposure = 0.25,
	ambient = Color3.fromRGB(46, 40, 40),
	outdoorAmbient = Color3.fromRGB(118, 100, 92),
	sunTint = Color3.fromRGB(255, 196, 146),
	airColour = Color3.fromRGB(222, 186, 150),
	airDecay = Color3.fromRGB(128, 100, 96),
	density = 0.34,
	haze = 1.8,
	glare = 0.6,
	grade = Color3.fromRGB(255, 236, 214),
	contrast = 0.12,
	saturation = -0.02,
	rays = 0.1,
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
local function follow(atmosphere: Atmosphere, grade: ColorCorrectionEffect, rays: SunRaysEffect)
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
	rays.Intensity = lerp(DAY.rays, DUSK.rays, t)
end

function Sky.build()
	Lighting.ClockTime = 13.5 -- GameService's first-wave clock
	-- A northern latitude keeps the sun low all day, so shadows run long.
	Lighting.GeographicLatitude = 52
	Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.18

	-- Keep any skybox textures the place has; a new Sky has Roblox's default.
	local sky = effect(Lighting, "Sky") :: Sky
	sky.CelestialBodiesShown = true
	sky.SunAngularSize = 11
	sky.MoonAngularSize = 8
	sky.StarCount = 3000

	local atmosphere = effect(Lighting, "Atmosphere") :: Atmosphere
	atmosphere.Offset = 0.25

	local bloom = effect(Lighting, "BloomEffect") :: BloomEffect
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 1.5 -- only flames, lit windows and sun glare bloom

	local rays = effect(Lighting, "SunRaysEffect") :: SunRaysEffect
	rays.Spread = 0.6

	local grade = effect(Lighting, "ColorCorrectionEffect") :: ColorCorrectionEffect
	grade.Brightness = 0

	-- Only the far hills and mountains soften; the fight stays sharp.
	local depth = effect(Lighting, "DepthOfFieldEffect") :: DepthOfFieldEffect
	depth.NearIntensity = 0
	depth.FocusDistance = 120
	depth.InFocusRadius = 260
	depth.FarIntensity = 0.1

	-- Broken white-grey cumulus. Terrain:Clear() leaves the Terrain's children.
	local clouds = effect(workspace.Terrain, "Clouds") :: Clouds
	clouds.Enabled = true
	clouds.Cover = 0.58
	clouds.Density = 0.6
	clouds.Color = Color3.fromRGB(232, 230, 228)

	follow(atmosphere, grade, rays)
	-- Server-set Lighting replicates, so every client sees the same light.
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
		follow(atmosphere, grade, rays)
	end)

	-- Wind from the west: smoke and clouds drift east, the way every flag flies.
	workspace.GlobalWind = Vector3.new(7, 0, 1.5)
end

return Sky
