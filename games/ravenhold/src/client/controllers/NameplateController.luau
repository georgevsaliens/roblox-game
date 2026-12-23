--!strict
-- Names over champions, the paymaster and fallen knights. The server tags a
-- part (StateNames.Nameplate.TAG) and describes the words in its attributes.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StateNames = require(ReplicatedStorage:WaitForChild("Shared").config.StateNames)
local Theme = require(script.Parent.Parent.ui.Theme)

local Names = StateNames.Nameplate
local TITLE_COLOR = Color3.fromRGB(237, 216, 170)
local HINT_COLOR = Color3.fromRGB(255, 255, 255)

local NameplateController = {}

local function line(gui: BillboardGui, text: string, size: number, y: number, color: Color3)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, size + 2)
	label.Position = UDim2.fromOffset(0, y)
	label.FontFace = Theme.Fonts.body
	label.Text = text
	label.TextColor3 = color
	label.TextSize = size
	label.TextStrokeTransparency = 0.2
	label.Parent = gui
end

local function add(part: Instance)
	local title = part:GetAttribute(Names.TITLE)
	local hint = part:GetAttribute(Names.HINT)
	local height = part:GetAttribute(Names.HEIGHT)
	local range = part:GetAttribute(Names.RANGE)
	if
		not part:IsA("BasePart")
		or part:FindFirstChild("Nameplate")
		or type(title) ~= "string"
		or type(height) ~= "number"
		or type(range) ~= "number"
		or part:GetAttribute(Names.HIDDEN_FROM) == Players.LocalPlayer.UserId
	then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Nameplate"
	gui.Size = UDim2.fromOffset(260, 40)
	gui.StudsOffset = Vector3.new(0, height, 0)
	gui.MaxDistance = range
	gui.AlwaysOnTop = part:GetAttribute(Names.THROUGH_WALLS) == true
	gui.LightInfluence = 0
	line(gui, title, 18, 0, TITLE_COLOR)
	if type(hint) == "string" then
		line(gui, hint, 14, 20, HINT_COLOR)
	end
	gui.Adornee = part
	gui.Parent = part
end

function NameplateController.Init() end

function NameplateController.Start()
	CollectionService:GetInstanceAddedSignal(Names.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Names.TAG):Connect(function(part)
		local gui = part:FindFirstChild("Nameplate")
		if gui then
			gui:Destroy()
		end
	end)
	for _, part in CollectionService:GetTagged(Names.TAG) do
		add(part)
	end
end

return NameplateController
