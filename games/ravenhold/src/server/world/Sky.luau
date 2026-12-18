--!strict
-- Late-afternoon light on the eve of a siege: a low golden sun, warm haze over
-- the forest, soft bloom and sun rays. Other code moves ClockTime as the waves
-- go on; this only sets the starting look.
-- Lighting.Technology cannot be set from scripts (RobloxScriptSecurity): set it
-- to Future in Studio's Lighting properties for the best torch light.

local Lighting = game:GetService("Lighting")

local Sky = {}

-- The effect of this class under Lighting, reusing one the place already has.
local function effect<T>(className: string): T
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		return (existing :: any) :: T
	end
	local created = Instance.new(className :: any)
	created.Parent = Lighting
	return (created :: any) :: T
end

function Sky.build()
	Lighting.ClockTime = 16.4
	Lighting.GeographicLatitude = 41
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(78, 70, 66)
	Lighting.OutdoorAmbient = Color3.fromRGB(138, 120, 104)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 226, 186)
	Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.ExposureCompensation = 0.1

	local atmosphere = effect("Atmosphere") :: Atmosphere
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(214, 184, 150)
	atmosphere.Decay = Color3.fromRGB(120, 96, 84)
	atmosphere.Glare = 0.35
	atmosphere.Haze = 1.6

	local bloom = effect("BloomEffect") :: BloomEffect
	bloom.Intensity = 0.7
	bloom.Size = 28
	bloom.Threshold = 1.4

	local rays = effect("SunRaysEffect") :: SunRaysEffect
	rays.Intensity = 0.1
	rays.Spread = 0.75

	local grade = effect("ColorCorrectionEffect") :: ColorCorrectionEffect
	grade.Brightness = 0.02
	grade.Contrast = 0.12
	grade.Saturation = 0.06
	grade.TintColor = Color3.fromRGB(255, 241, 224)

	local depth = effect("DepthOfFieldEffect") :: DepthOfFieldEffect
	depth.FarIntensity = 0.12
	depth.FocusDistance = 60
	depth.InFocusRadius = 140
	depth.NearIntensity = 0

	-- Wind from the west: smoke drifts east, the way every flag is built to fly.
	workspace.GlobalWind = Vector3.new(7, 0, 1.5)
end

return Sky
