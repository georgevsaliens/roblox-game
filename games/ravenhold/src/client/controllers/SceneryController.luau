--!strict
-- Only the observer needs these movements. Keep the pole and fire fixtures
-- fixed on the server and never replicate a stream of transforms.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Pennant = require(ReplicatedStorage.Shared.logic.Pennant)

local SceneryController = {}

local function wave(flag: Model, root: Vector3, width: number, t: number)
	local phase = root.X * 0.17 + root.Z * 0.09
	local edge = root
	for i = 1, Pennant.PANELS do
		local panel = flag:FindFirstChild("Cloth" .. i)
		local stripe = flag:FindFirstChild("Braid" .. i)
		if panel and panel:IsA("BasePart") and stripe and stripe:IsA("BasePart") then
			local yaw = Pennant.bearing(i, t, phase)
			local frame = CFrame.new(edge) * CFrame.Angles(0, -yaw, 0)
			local centre = frame * CFrame.new(width / 2, 0, 0)
			panel.CFrame = centre
			stripe.CFrame = centre * CFrame.new(0, -panel.Size.Y * 0.25, 0)
			edge += frame.RightVector * width
		end
	end
end

function SceneryController.Init() end

function SceneryController.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		local camera = workspace.CurrentCamera
		if elapsed < 1 / 30 or not camera then
			return
		end
		elapsed = 0
		local now = os.clock()
		local eye = camera.CFrame.Position
		for _, flag in CollectionService:GetTagged("RavenholdFlag") do
			local root, width = flag:GetAttribute("Hoist"), flag:GetAttribute("PanelWidth")
			if
				flag:IsA("Model")
				and typeof(root) == "Vector3"
				and typeof(width) == "number"
				and (root - eye).Magnitude < 240
			then
				wave(flag, root, width, now)
			end
		end
		local dusk = math.clamp((Lighting.ClockTime - 16.5) / 1.6, 0, 1)
		for _, light in CollectionService:GetTagged("RavenholdTorch") do
			local head = light.Parent
			local full = light:GetAttribute("FullLight")
			if typeof(full) == "number" and light:IsA("PointLight") and head and head:IsA("BasePart") then
				local p = head.Position
				local flutter = if (p - eye).Magnitude < 65 then math.noise(p.X, p.Z, now * 6) else 0
				local brightness = full * (0.38 + 0.62 * dusk) * (1 + 0.22 * flutter)
				if math.abs(light.Brightness - brightness) > 0.003 then
					light.Brightness = brightness
				end
			end
		end
	end)
end

return SceneryController
