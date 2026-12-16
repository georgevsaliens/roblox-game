--!strict
-- Makes every coin in Workspace.Coins spin and bob, on this client only; the server
-- never moves the coins. Touches are detected by each player's own client against the
-- coin as drawn here, which is why CoinService checks reach on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CoinMotion = require(ReplicatedStorage.Shared.logic.CoinMotion)

local CoinSpinController = {}

function CoinSpinController.Init() end

function CoinSpinController.Start()
	task.spawn(function()
		local folder = Workspace:WaitForChild("Coins")
		RunService.PreRender:Connect(function()
			local t = os.clock()
			local lift = Vector3.new(0, CoinMotion.bobAt(t), 0)
			local turn = CFrame.Angles(0, CoinMotion.angleAt(t), 0)
			for _, coin in folder:GetChildren() do
				-- CoinService stores each coin's resting position as an attribute.
				local rest = coin:GetAttribute("RestPosition")
				if coin:IsA("BasePart") and typeof(rest) == "Vector3" then
					coin.CFrame = CFrame.new(rest + lift) * turn
				end
			end
		end)
	end)
end

return CoinSpinController
