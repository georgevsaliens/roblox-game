--!nocheck
-- Photographs Ravenhold from the fixed views in docs/notes/art-direction.md and
-- measures the scene, so two builds can be compared by number. Not part of the
-- game: Rojo does not sync tools/. Paste it into Studio MCP's execute_luau
-- (datamodel_type Client) during the first Prepare or Intermission of a playtest,
-- after "[WorldService] built" and about 20 s for textures to load.
--
-- It returns JSON: frame rate, triangles and draw calls for each view, plus
-- instance, part and light counts. Colours come from screenshots of the same
-- views instead (tools/compare-graphics.py): Studio will not let a script read
-- the pixels of its own capture.

local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local VIEWS = {
	{ "road", Vector3.new(0, 25, -175), Vector3.new(0, 22, -40) },
	{ "gatehouse", Vector3.new(14, 9, -82), Vector3.new(0, 16, -52) },
	{ "wallwalk", Vector3.new(-40, 27, -47), Vector3.new(40, 25, -47) },
	{ "courtyard", Vector3.new(0, 42, -44), Vector3.new(0, 8, 28) },
	{ "keep", Vector3.new(24, 16, -6), Vector3.new(0, 30, 42) },
	{ "camp", Vector3.new(-190, 55, -250), Vector3.new(-260, 0, -330) },
	{ "field", Vector3.new(90, 30, -120), Vector3.new(200, 10, -260) },
	{ "princess", Vector3.new(6, 7, 8), Vector3.new(0, 5, 22) },
}

local view = VIEWS[1]
RunService:BindToRenderStep("GraphicsProbe", Enum.RenderPriority.Last.Value, function()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 70
	camera.CFrame = CFrame.lookAt(view[2], view[3])
end)

local hidden = {}
for _, gui in game.Players.LocalPlayer.PlayerGui:GetChildren() do
	if gui:IsA("ScreenGui") and gui.Enabled then
		gui.Enabled = false
		table.insert(hidden, gui)
	end
end

local result = { views = {}, stats = {} }
for _, entry in VIEWS do
	view = entry
	task.wait(2.5)
	local frames, elapsed = 0, 0
	while elapsed < 1 do
		elapsed += RunService.RenderStepped:Wait()
		frames += 1
	end
	local info = { fps = math.floor(frames / elapsed * 10) / 10 }
	for _, name in { "SceneTriangleCount", "SceneDrawcallCount", "ShadowsTriangleCount", "ShadowsDrawcallCount" } do
		pcall(function()
			info[name] = Stats[name]
		end)
	end
	result.views[entry[1]] = info
end
RunService:UnbindFromRenderStep("GraphicsProbe")
for _, gui in hidden do
	gui.Enabled = true
end

local counts = { instances = 0, parts = 0, meshParts = 0, lights = 0, shadowLights = 0, emitters = 0 }
for _, item in workspace:GetDescendants() do
	counts.instances += 1
	if item:IsA("BasePart") then
		counts.parts += 1
		if item:IsA("MeshPart") then
			counts.meshParts += 1
		end
	elseif item:IsA("Light") then
		counts.lights += 1
		if item.Shadows then
			counts.shadowLights += 1
		end
	elseif item:IsA("ParticleEmitter") then
		counts.emitters += 1
	end
end
-- The same scene without anyone standing in it: how many invaders are out
-- depends on the moment, not on the graphics.
local people, peopleParts = 0, 0
for _, item in workspace:GetDescendants() do
	if item:IsA("Humanoid") and item.Parent then
		people += 1
		for _, part in item.Parent:GetDescendants() do
			if part:IsA("BasePart") then
				peopleParts += 1
			end
		end
	end
end
counts.people = people
counts.partsWithoutPeople = counts.parts - peopleParts
result.stats = counts
result.lighting = {
	style = tostring(Lighting.LightingStyle),
	clock = Lighting.ClockTime,
	brightness = Lighting.Brightness,
	exposure = Lighting.ExposureCompensation,
	ambient = Lighting.OutdoorAmbient:ToHex(),
	effects = #Lighting:GetChildren(),
}
pcall(function()
	result.memoryMb = math.floor(Stats:GetTotalMemoryUsageMb())
end)
return HttpService:JSONEncode(result)
