--!strict
-- Shows the server's Remotes.Notify messages: big centre banners, red alerts
-- near the top, small toasts near the bottom, and the golden LEVEL UP burst.
-- Feats (a kill streak, a fulfilled oath, the coming omen) take turns on one
-- plaque, after any banner; a perfect dodge flashes by the knight. Also tells a
-- knight who falls when they will be back and who could raise them.
-- Other controllers call NotifyController.toast and NotifyController.banner.
-- ("gold" messages are shown by HudController next to the gold counter.)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.config.Balance)
local CombatConfig = require(Shared.config.Combat)
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Format = require(Shared.logic.Format)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local Modal = require(script.Parent.Parent.ui.Modal)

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
local STREAK_HOLD = 1.6
local OATH_HOLD = 2.8
local OMEN_HOLD = 3.2
local STALE_SECONDS: { [string]: number } = { streak = 4, omen = 10, oath = 60 } -- not worth showing later
local PERFECT_HOLD = 0.8
local PERFECT_CHAIN = 6 -- perfect dodges this close together count up

local NotifyController = {}

local player = Players.LocalPlayer

local root: Frame
local centre: Frame -- the wave banner and "You fell!"
local bannerToken = 0
local alertToken = 0
local levelToken = 0
local toastStack: Frame
local toastOrder = 0
local bannerUntil = 0

type Feat = { kind: string, title: string, subtitle: string, size: number, count: number, amount: number, at: number }
local feats: { Feat } = {} -- waiting their turn
local featShowing: Feat? = nil
local featCanvas: CanvasGroup? = nil
local featToken = 0
local showNextFeat: () -> () -- set below; a banner calls it
local perfects = 0
local lastPerfect = 0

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
	bannerUntil = os.clock() + BANNER_HOLD
	-- The banner takes the plaque's place; an oath cut short comes back after it.
	if featCanvas and featShowing then
		featCanvas:Destroy()
		featCanvas = nil
		if featShowing.kind == Kinds.OATH then
			table.insert(feats, 1, featShowing)
		end
		featShowing = nil
		featToken += 1
		showNextFeat()
	end
	local old = centre:FindFirstChild("Banner")
	if old then
		old:Destroy()
	end

	local canvas = group(centre, UDim2.new(1, 0, 0, 150), UDim2.fromScale(0.5, BANNER_Y), Vector2.new(0.5, 0.5))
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

-- How far up Combat.STREAKS a streak is: 1 is the first tier.
local function streakTier(kills: number): number
	local tier = 1
	for i, streak in CombatConfig.STREAKS do
		if kills >= streak.kills then
			tier = i
		end
	end
	return tier
end

-- Draws a feat on the plaque. The better the streak, the bigger it is.
local function showFeat(feat: Feat)
	featToken += 1
	local token = featToken
	if featCanvas then
		featCanvas:Destroy()
	end
	featShowing = feat

	local isStreak = feat.kind == Kinds.STREAK
	local ink = if isStreak and feat.size >= 3 then Colors.goldLight else Colors.gold
	local titleSize = if isStreak then 34 + feat.size * 9 else 34
	local height = titleSize + 46
	local canvas = group(root, UDim2.fromOffset(820, height), UDim2.fromScale(0.5, BANNER_Y), Vector2.new(0.5, 0.5))
	canvas.Name = "Feat"
	featCanvas = canvas

	-- A streak is bare lettering over the fight; the others lie on a soft ribbon.
	if not isStreak then
		local ribbon = Instance.new("Frame")
		ribbon.Size = UDim2.fromScale(1, 1)
		ribbon.BackgroundColor3 = if feat.kind == Kinds.OATH then Colors.royalDark else Colors.crimsonDark
		ribbon.BackgroundTransparency = 0.2
		ribbon.BorderSizePixel = 0
		local fade = Instance.new("UIGradient")
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0),
			NumberSequenceKeypoint.new(0.8, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ribbon
		ribbon.Parent = canvas
	end

	local title = Ui.label(canvas, feat.title, titleSize, Fonts.title, ink)
	title.Size = UDim2.new(1, 0, 0, titleSize + 4)
	title.Position = UDim2.fromOffset(0, 3)
	title.TextWrapped = false
	title.TextStrokeTransparency = 0.1
	local sub = Ui.label(canvas, feat.subtitle, 24, Fonts.heavy, Colors.parchment)
	sub.Size = UDim2.new(1, -120, 0, 32)
	sub.Position = UDim2.fromOffset(60, titleSize + 8)
	sub.TextStrokeTransparency = 0.2
	sub.TextScaled = true -- a long omen shrinks to fit
	local fit = Instance.new("UITextSizeConstraint")
	fit.MaxTextSize = 24
	fit.Parent = sub

	Ui.tween(canvas, Theme.Tween.fast, { GroupTransparency = 0 })
	Ui.pulse(canvas, if isStreak then 0.12 * feat.size else 0.1)
	local hold = if isStreak then STREAK_HOLD elseif feat.kind == Kinds.OATH then OATH_HOLD else OMEN_HOLD
	task.delay(hold, function()
		if token == featToken then
			fadeAway(canvas)
			featCanvas = nil
			featShowing = nil
			showNextFeat()
		end
	end)
end

-- Shows the next feat, once no banner or open panel is in its place.
function showNextFeat()
	if featShowing or #feats == 0 then
		return
	end
	local now = os.clock()
	local wait = if Modal.any() then 0.5 else bannerUntil - now
	if wait > 0 then
		featToken += 1
		local token = featToken
		task.delay(wait, function()
			if token == featToken then
				showNextFeat()
			end
		end)
		return
	end
	local feat = table.remove(feats, 1) :: Feat
	if now - feat.at > STALE_SECONDS[feat.kind] then
		showNextFeat()
	else
		showFeat(feat)
	end
end

-- Adds a feat, or folds it into one of its kind that is still waiting. A new
-- streak tier replaces the last one at once, even on screen.
local function addFeat(feat: Feat)
	local showing = featShowing
	if feat.kind == Kinds.STREAK and showing and showing.kind == Kinds.STREAK then
		showFeat(feat)
		return
	end
	for i, waiting in feats do
		if waiting.kind == feat.kind then
			if feat.kind == Kinds.OATH then
				waiting.count += 1
				waiting.amount += feat.amount
				waiting.title = `{waiting.count} OATHS FULFILLED`
				waiting.subtitle = `+{waiting.amount} Renown`
			else
				feats[i] = feat
			end
			return
		end
	end
	table.insert(feats, feat)
	showNextFeat()
end

function NotifyController.streak(name: string, kills: number)
	addFeat({
		kind = Kinds.STREAK,
		title = name,
		subtitle = `{kills} kills in a row`,
		size = streakTier(kills),
		count = 1,
		amount = 0,
		at = os.clock(),
	})
end

function NotifyController.oath(text: string, renown: number)
	addFeat({
		kind = Kinds.OATH,
		title = "OATH FULFILLED",
		subtitle = `{text}  ·  +{renown} Renown`,
		size = 1,
		count = 1,
		amount = renown,
		at = os.clock(),
	})
end

function NotifyController.omen(name: string, line: string)
	addFeat({
		kind = Kinds.OMEN,
		title = name,
		subtitle = line,
		size = 1,
		count = 1,
		amount = 0,
		at = os.clock(),
	})
end

-- A quick flash just above the knight; several in a row count up in place.
function NotifyController.perfect()
	local now = os.clock()
	perfects = if now - lastPerfect <= PERFECT_CHAIN then perfects + 1 else 1
	lastPerfect = now
	local old = root:FindFirstChild("Perfect")
	if old then
		old:Destroy()
	end
	local canvas = group(root, UDim2.fromOffset(420, 54), UDim2.fromScale(0.5, 0.45), Vector2.new(0.5, 0.5))
	canvas.Name = "Perfect"
	local text = if perfects > 1 then `PERFECT DODGE  x{perfects}` else "PERFECT DODGE"
	local label = Ui.label(canvas, text, 32, Fonts.heavy, Colors.white)
	label.Size = UDim2.fromScale(1, 1)
	label.TextStrokeColor3 = Colors.royalDark
	label.TextStrokeTransparency = 0
	canvas.GroupTransparency = 0
	Ui.pulse(canvas, 0.3)
	Ui.tween(canvas, Theme.Tween.slow, { Position = UDim2.fromScale(0.5, 0.41) })
	task.delay(PERFECT_HOLD, function()
		if canvas.Parent then
			fadeAway(canvas)
		end
	end)
end

-- "You fell!" with a countdown to the respawn and the knight who could come,
-- until the new character does.
local function showFallen()
	local old = centre:FindFirstChild("Fallen")
	if old then
		old:Destroy()
	end
	local canvas = group(centre, UDim2.new(1, 0, 0, 150), UDim2.fromScale(0.5, 0.55), Vector2.new(0.5, 0.5))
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
		local guess = workspace:GetServerTimeNow() + Balance.RESPAWN_SECONDS -- until the server has said
		while canvas.Parent and canvas.Name == "Fallen" do
			local respawnAt = player:GetAttribute(StateNames.RESPAWN_AT)
			local rescuer = player:GetAttribute(StateNames.RESCUER)
			local left = (if typeof(respawnAt) == "number" then respawnAt else guess) - workspace:GetServerTimeNow()
			local countdown = `Back in the fight in {math.max(1, math.ceil(left))}…`
			sub.Text = if typeof(rescuer) == "string" and rescuer ~= ""
				then `Sir {rescuer} can raise you!  {countdown}`
				else `{countdown}  Stay close to your soldiers!`
			task.wait(0.2)
		end
	end)
end

local function watchCharacter(character: Model)
	local fallen = centre:FindFirstChild("Fallen")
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

	centre = Ui.box(root, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	centre.Name = "Centre"
	centre.ZIndex = 2 -- a banner covers an alert, not the other way round
end

-- The boon cards stand where the wave banner and "You fell!" do, and nobody can
-- read either through the other: those two are hidden while the cards are up.
function NotifyController.hideCentre(hidden: boolean)
	centre.Visible = not hidden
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
		elseif kind == Kinds.PERFECT then
			NotifyController.perfect()
		elseif kind == Kinds.STREAK then
			local name, kills = Format.splitBanner(text)
			NotifyController.streak(name, tonumber(kills) or 0)
		elseif kind == Kinds.OATH then
			local goal, renown = Format.splitBanner(text)
			NotifyController.oath(goal, tonumber(renown) or 0)
		elseif kind == Kinds.OMEN then
			local name, line = Format.splitBanner(text)
			NotifyController.omen(name, line or "")
		end
	end)

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end
end

return NotifyController
