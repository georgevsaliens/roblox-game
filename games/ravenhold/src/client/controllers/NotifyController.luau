--!strict
-- Shows the server's Remotes.Notify messages: big centre banners, red alerts
-- near the top, small toasts near the bottom, and the golden LEVEL UP burst.
-- Also tells a knight who falls when they will be back.
-- Other controllers call NotifyController.toast and NotifyController.banner.
-- ("gold" messages are shown by HudController next to the gold counter.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Format = require(Shared.logic.Format)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)

local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Kinds = StateNames.Notify

local BANNER_HOLD = 2.5
-- Banner centre height (fraction of the screen): above the knight, below the top bars.
local BANNER_Y = 0.32
local ALERT_HOLD = 4
local TOAST_HOLD = 2.5
local LEVEL_HOLD = 2.2
local MAX_TOASTS = 4

local NotifyController = {}

local root: Frame
local bannerToken = 0
local alertToken = 0
local levelToken = 0
local toastStack: Frame
local toastOrder = 0

-- A full-size, transparent CanvasGroup used to fade a whole notice at once.
local function group(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2): CanvasGroup
	local canvas = Instance.new("CanvasGroup")
	canvas.BackgroundTransparency = 1
	canvas.Size = size
	canvas.Position = position
	canvas.AnchorPoint = anchor
	canvas.GroupTransparency = 1
	canvas.Parent = parent
	return canvas
end

-- Fades a notice out, then destroys it unless a newer one of its kind took over.
local function fadeAway(canvas: CanvasGroup)
	local tween = Ui.tween(canvas, Theme.Tween.fadeOut, { GroupTransparency = 1 })
	tween.Completed:Once(function()
		canvas:Destroy()
	end)
end

function NotifyController.banner(title: string, subtitle: string?)
	bannerToken += 1
	local token = bannerToken
	local old = root:FindFirstChild("Banner")
	if old then
		old:Destroy()
	end

	local canvas = group(root, UDim2.new(1, 0, 0, 150), UDim2.fromScale(0.5, BANNER_Y), Vector2.new(0.5, 0.5))
	canvas.Name = "Banner"

	-- A dark ribbon that fades out toward the screen edges.
	local ribbon = Instance.new("Frame")
	ribbon.Size = UDim2.fromScale(1, 1)
	ribbon.BackgroundColor3 = Colors.wood
	ribbon.BackgroundTransparency = 0.2
	ribbon.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = ribbon
	ribbon.Parent = canvas

	for _, y in { 0, 1 } do
		local trim = Instance.new("Frame")
		trim.Size = UDim2.new(0.7, 0, 0, 2)
		trim.AnchorPoint = Vector2.new(0.5, y)
		trim.Position = UDim2.fromScale(0.5, y)
		trim.BackgroundColor3 = Colors.gold
		trim.BorderSizePixel = 0
		local trimFade = fade:Clone()
		trimFade.Parent = trim
		trim.Parent = canvas
	end

	local titleLabel = Ui.label(canvas, title, 76, Fonts.title, Colors.gold)
	titleLabel.AnchorPoint = Vector2.new(0.5, 0)
	titleLabel.Size = UDim2.new(1, -40, 0, 84)
	titleLabel.Position = UDim2.new(0.5, 0, 0, if subtitle then 10 else 33)
	titleLabel.TextStrokeTransparency = 0.2
	if subtitle then
		local sub = Ui.label(canvas, subtitle, 30, Fonts.body, Colors.parchment)
		sub.AnchorPoint = Vector2.new(0.5, 0)
		sub.Size = UDim2.new(1, -40, 0, 36)
		sub.Position = UDim2.new(0.5, 0, 0, 98)
	end

	-- Slide down into place while fading in.
	canvas.Position = UDim2.new(0.5, 0, BANNER_Y, -40)
	Ui.tween(canvas, Theme.Tween.slide, { Position = UDim2.fromScale(0.5, BANNER_Y), GroupTransparency = 0 })
	task.delay(BANNER_HOLD, function()
		if token == bannerToken and canvas.Parent then
			fadeAway(canvas)
		end
	end)
end

function NotifyController.alert(text: string)
	alertToken += 1
	local token = alertToken
	local old = root:FindFirstChild("Alert")
	if old then
		old:Destroy()
	end

	local canvas = group(root, UDim2.fromOffset(760, 58), UDim2.new(0.5, 0, 0, 236), Vector2.new(0.5, 0))
	canvas.Name = "Alert"
	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, -4, 1, -4)
	strip.Position = UDim2.fromOffset(2, 2)
	strip.BackgroundColor3 = Colors.white
	strip.BorderSizePixel = 0
	Ui.gradient(strip, Colors.crimson, Colors.crimsonDark)
	Ui.corner(strip, 10)
	strip.Parent = canvas
	-- Inset by 2 px so the stroke is not clipped by the group.
	Ui.stroke(strip, Colors.gold, 2)

	local label = Ui.label(strip, `⚠️  {text}`, 28, Fonts.heavy, Colors.parchment)
	label.Size = UDim2.new(1, -24, 1, -8)
	label.Position = UDim2.fromOffset(12, 4)
	label.TextStrokeTransparency = 0.3
	-- Long warnings shrink to fit rather than being cut off.
	label.TextScaled = true
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 28
	fit.Parent = label

	canvas.Position = UDim2.new(0.5, 0, 0, 206)
	local tween = Ui.tween(canvas, Theme.Tween.slide, { Position = UDim2.new(0.5, 0, 0, 236), GroupTransparency = 0 })
	tween.Completed:Once(function()
		if canvas.Parent then
			Ui.shake(canvas, 8)
		end
	end)
	task.delay(ALERT_HOLD, function()
		if token == alertToken and canvas.Parent then
			fadeAway(canvas)
		end
	end)
end

function NotifyController.toast(text: string)
	toastOrder += 1

	-- Keep the stack short: drop the oldest toasts first.
	local toasts: { CanvasGroup } = {}
	for _, child in toastStack:GetChildren() do
		if child:IsA("CanvasGroup") then
			table.insert(toasts, child)
		end
	end
	table.sort(toasts, function(a: CanvasGroup, b: CanvasGroup): boolean
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #toasts - (MAX_TOASTS - 1) do
		toasts[i]:Destroy()
	end

	local canvas = Instance.new("CanvasGroup")
	canvas.BackgroundTransparency = 1
	canvas.AutomaticSize = Enum.AutomaticSize.X
	canvas.Size = UDim2.fromOffset(0, 46)
	canvas.GroupTransparency = 1
	canvas.LayoutOrder = toastOrder

	local pill = Instance.new("Frame")
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.Size = UDim2.fromOffset(0, 42)
	pill.Position = UDim2.fromOffset(2, 2)
	pill.BackgroundColor3 = Colors.white
	pill.BackgroundTransparency = 0.05
	pill.BorderSizePixel = 0
	Ui.gradient(pill, Colors.woodLight, Colors.wood)
	Ui.round(pill)
	Ui.stroke(pill, Colors.gold, 2, 0.2)
	Ui.padding(pill, 22, 0)
	pill.Parent = canvas

	local label = Ui.label(pill, text, 24, Fonts.body, Colors.parchment)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.TextWrapped = false
	label.Size = UDim2.fromScale(0, 1)

	-- The extra 4 px on the right keeps the pill's stroke inside the group.
	local spacer = Instance.new("UIPadding")
	spacer.PaddingRight = UDim.new(0, 4)
	spacer.Parent = canvas

	canvas.Parent = toastStack
	Ui.tween(canvas, Theme.Tween.normal, { GroupTransparency = 0 })
	Ui.pulse(canvas, 0.1)
	task.delay(TOAST_HOLD, function()
		if canvas.Parent then
			fadeAway(canvas)
		end
	end)
end

function NotifyController.levelUp(level: string)
	levelToken += 1
	local token = levelToken
	local old = root:FindFirstChild("LevelUp")
	if old then
		old:Destroy()
	end

	local holder = Ui.box(root, UDim2.fromOffset(420, 130), UDim2.fromScale(0.5, 0.68), Vector2.new(0.5, 0.5))
	holder.Name = "LevelUp"

	-- A gold ring bursting outward behind the text.
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(60, 60)
	ring.BackgroundTransparency = 1
	Ui.round(ring)
	local ringStroke = Ui.stroke(ring, Colors.goldLight, 6)
	ring.Parent = holder
	Ui.tween(ring, Theme.Tween.slow, { Size = UDim2.fromOffset(460, 460) })
	Ui.tween(ringStroke, Theme.Tween.slow, { Transparency = 1, Thickness = 1 })

	local canvas = group(holder, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local title = Ui.label(canvas, "LEVEL UP!", 64, Fonts.title, Colors.goldLight)
	title.Size = UDim2.new(1, 0, 0, 72)
	title.Position = UDim2.fromOffset(0, 8)
	title.TextStrokeTransparency = 0.1
	local sub = Ui.label(canvas, `Level {level}`, 34, Fonts.heavy, Colors.parchment)
	sub.Size = UDim2.new(1, 0, 0, 40)
	sub.Position = UDim2.fromOffset(0, 80)

	Ui.tween(canvas, Theme.Tween.normal, { GroupTransparency = 0 })
	Ui.pulse(canvas, 0.35)
	task.delay(LEVEL_HOLD, function()
		if token == levelToken and holder.Parent then
			local tween = Ui.tween(canvas, Theme.Tween.fadeOut, { GroupTransparency = 1 })
			tween.Completed:Once(function()
				holder:Destroy()
			end)
		end
	end)
end

-- "You fell!" with a countdown to the respawn, until the new character comes.
local function showFallen()
	local old = root:FindFirstChild("Fallen")
	if old then
		old:Destroy()
	end
	local canvas = group(root, UDim2.new(1, 0, 0, 150), UDim2.fromScale(0.5, 0.55), Vector2.new(0.5, 0.5))
	canvas.Name = "Fallen"
	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Colors.crimsonDark
	shade.BackgroundTransparency = 0.25
	shade.BorderSizePixel = 0
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = shade
	shade.Parent = canvas
	local title = Ui.label(canvas, "You fell!", 64, Fonts.title, Colors.parchment)
	title.AnchorPoint = Vector2.new(0.5, 0)
	title.Size = UDim2.new(1, -40, 0, 72)
	title.Position = UDim2.new(0.5, 0, 0, 12)
	local sub = Ui.label(canvas, "", 28, Fonts.body, Colors.parchment)
	sub.AnchorPoint = Vector2.new(0.5, 0)
	sub.Size = UDim2.new(1, -40, 0, 36)
	sub.Position = UDim2.new(0.5, 0, 0, 92)
	Ui.tween(canvas, Theme.Tween.slide, { GroupTransparency = 0 })
	task.spawn(function()
		for left = Balance.RESPAWN_SECONDS, 1, -1 do
			if canvas.Parent == nil then
				return
			end
			sub.Text = `Back in the fight in {left}…  Stay close to your soldiers!`
			task.wait(1)
		end
	end)
end

local function watchCharacter(character: Model)
	local fallen = root:FindFirstChild("Fallen")
	if fallen and fallen:IsA("CanvasGroup") then
		fallen.Name = "FallenLeaving"
		fadeAway(fallen)
	end
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Once(showFallen)
	end
end

function NotifyController.Init()
	local _, screenRoot = Ui.screen("Notify", 20, false)
	root = screenRoot

	-- Toasts stack upward from just above the health bar.
	toastStack = Ui.box(root, UDim2.fromOffset(700, 220), UDim2.new(0.5, 0, 1, -78), Vector2.new(0.5, 1))
	toastStack.Name = "Toasts"
	local layout = Ui.list(toastStack, Enum.FillDirection.Vertical, 6)
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
end

function NotifyController.Start()
	Remotes.Notify.OnClientEvent:Connect(function(kind: unknown, text: unknown)
		if typeof(kind) ~= "string" or typeof(text) ~= "string" then
			return
		end
		if kind == Kinds.BANNER then
			local title, subtitle = Format.splitBanner(text)
			NotifyController.banner(title, subtitle)
		elseif kind == Kinds.ALERT then
			NotifyController.alert(text)
		elseif kind == Kinds.TOAST then
			NotifyController.toast(text)
		elseif kind == Kinds.LEVEL_UP then
			NotifyController.levelUp(text)
		end
	end)

	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return NotifyController
