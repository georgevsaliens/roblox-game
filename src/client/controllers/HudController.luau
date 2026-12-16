--!strict
-- Starter demo: shows the local player's coin count at the top of the screen.
-- UI is built in code (not in Studio's editor) so agents can read and change it.

local Players = game:GetService("Players")

local HudController = {}

local function buildHud(): TextLabel
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.Name = "CoinCounter"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 12)
	label.Size = UDim2.fromOffset(200, 44)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	label.BackgroundTransparency = 0.3
	label.TextColor3 = Color3.fromRGB(255, 210, 60)
	label.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	label.TextSize = 24
	label.Text = "Coins: 0"
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return label
end

function HudController.Init() end

function HudController.Start()
	task.spawn(function()
		local label = buildHud()
		local leaderstats = Players.LocalPlayer:WaitForChild("leaderstats")
		local coins = leaderstats:WaitForChild("Coins") :: IntValue

		local function render()
			label.Text = `Coins: {coins.Value}`
		end
		coins.Changed:Connect(render)
		render()
	end)
end

return HudController
