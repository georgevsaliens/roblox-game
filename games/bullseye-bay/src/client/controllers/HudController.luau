--!strict
-- Everything on screen except the blaster: the crosshair and hitmarker, the round
-- number, clock and your match total at the top with how many of the map's targets
-- you have hit, the big 3-2-1-GO countdown, "+10" popups where a target was hit, the
-- standings between rounds (and the final standings after round 3), the next map's
-- name when it loads, and a one-line controls hint.
-- Reads ReplicatedStorage attributes (RoundPhase, PhaseEndsAt, RoundNumber from
-- RoundService; MapName from MapService; TargetCount from TargetService) and your
-- score from leaderstats; listens to TargetHit and RoundOver.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SoundController = require(script.Parent.SoundController)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Round = require(ReplicatedStorage.Shared.logic.Round)
local Targets = require(ReplicatedStorage.Shared.config.Targets)

local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromRGB(25, 30, 60)
local GOLD = Color3.fromRGB(255, 205, 40)
local PANEL = Color3.fromRGB(35, 45, 110)
local HURRY = Color3.fromRGB(255, 80, 80)
local HURRY_SECONDS = 10
local POPUP_SECONDS = 0.9
local MEDALS = { Color3.fromRGB(255, 205, 40), Color3.fromRGB(200, 210, 225), Color3.fromRGB(215, 140, 80) }

local HudController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local clockLabel: TextLabel
local phaseLabel: TextLabel
local scoreLabel: TextLabel
local targetsLabel: TextLabel
local bigLabel: TextLabel
local bigScale: UIScale
local hitmarker: Frame
local results: Frame
local resultsTitle: TextLabel
local resultsRows: { TextLabel } = {}
local resultsYou: TextLabel
local resultsNext: TextLabel
local hintLabel: TextLabel

local lastRanking: { Round.Entry }? = nil
local lastRound = 0 -- the round lastRanking is from
local lastClockText = ""
local lastCountdownNumber = 0
local hitmarkerShownAt = -math.huge
local targetsHit = 0 -- different targets you have hit this round

local function label(parent: Instance, size: UDim2, position: UDim2, textSize: number, color: Color3?): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = size
	text.Position = position
	text.FontFace = FONT
	text.TextSize = textSize
	text.TextColor3 = color or WHITE
	text.Text = ""
	text.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = INK
	stroke.Thickness = math.max(1.5, textSize / 14)
	stroke.Parent = text
	return text
end

local function rounded(frame: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
end

local function buildCrosshair()
	local holder = Instance.new("Frame")
	holder.Name = "Crosshair"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(40, 40)
	holder.BackgroundTransparency = 1
	holder.Parent = gui
	local function bar(size: UDim2, position: UDim2)
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = size
		b.Position = position
		b.BackgroundColor3 = WHITE
		b.BorderSizePixel = 0
		b.Parent = holder
		local stroke = Instance.new("UIStroke")
		stroke.Color = INK
		stroke.Thickness = 1.5
		stroke.Parent = b
	end
	bar(UDim2.fromOffset(4, 4), UDim2.fromScale(0.5, 0.5))
	bar(UDim2.fromOffset(3, 9), UDim2.new(0.5, 0, 0.5, -12))
	bar(UDim2.fromOffset(3, 9), UDim2.new(0.5, 0, 0.5, 12))
	bar(UDim2.fromOffset(9, 3), UDim2.new(0.5, -12, 0.5, 0))
	bar(UDim2.fromOffset(9, 3), UDim2.new(0.5, 12, 0.5, 0))

	-- Hitmarker: an X of four short diagonal bars, shown briefly on a confirmed hit.
	hitmarker = Instance.new("Frame")
	hitmarker.Name = "Hitmarker"
	hitmarker.AnchorPoint = Vector2.new(0.5, 0.5)
	hitmarker.Position = UDim2.fromScale(0.5, 0.5)
	hitmarker.Size = UDim2.fromOffset(44, 44)
	hitmarker.BackgroundTransparency = 1
	hitmarker.Visible = false
	hitmarker.Parent = gui
	for i = 0, 3 do
		local angle = 45 + i * 90
		local radians = math.rad(angle)
		local b = Instance.new("Frame")
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(12, 3)
		b.Position = UDim2.new(0.5, math.cos(radians) * 14, 0.5, math.sin(radians) * 14)
		b.Rotation = angle
		b.BackgroundColor3 = WHITE
		b.BorderSizePixel = 0
		b.Parent = hitmarker
	end
end

local function buildTopBar()
	local pill = Instance.new("Frame")
	pill.Name = "TopBar"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.new(0.5, 0, 0, 10)
	pill.Size = UDim2.fromOffset(300, 64)
	pill.BackgroundColor3 = PANEL
	pill.BackgroundTransparency = 0.15
	pill.Parent = gui
	rounded(pill, 32)
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = pill

	phaseLabel = label(pill, UDim2.new(0.5, 0, 0, 18), UDim2.fromOffset(18, 6), 15, Color3.fromRGB(170, 220, 255))
	phaseLabel.TextXAlignment = Enum.TextXAlignment.Left
	clockLabel = label(pill, UDim2.new(0.5, 0, 0, 34), UDim2.fromOffset(18, 22), 32)
	clockLabel.TextXAlignment = Enum.TextXAlignment.Left

	local scoreCaption = label(pill, UDim2.new(0.5, -18, 0, 18), UDim2.new(0.5, 0, 0, 6), 15, GOLD)
	scoreCaption.TextXAlignment = Enum.TextXAlignment.Right
	scoreCaption.Text = "SCORE"
	scoreLabel = label(pill, UDim2.new(0.5, -18, 0, 34), UDim2.new(0.5, 0, 0, 22), 32, GOLD)
	scoreLabel.TextXAlignment = Enum.TextXAlignment.Right
	scoreLabel.Text = "0"

	targetsLabel = label(gui, UDim2.fromOffset(300, 24), UDim2.new(0.5, 0, 0, 80), 20)
	targetsLabel.AnchorPoint = Vector2.new(0.5, 0)
	targetsLabel.Visible = false
end

local function buildBigText()
	bigLabel = label(gui, UDim2.fromOffset(600, 120), UDim2.fromScale(0.5, 0.36), 96)
	bigLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	bigScale = Instance.new("UIScale")
	bigScale.Parent = bigLabel
end

local function buildResults()
	results = Instance.new("Frame")
	results.Name = "Results"
	results.AnchorPoint = Vector2.new(0.5, 0)
	results.Position = UDim2.new(0.5, 0, 0, 96)
	results.Size = UDim2.fromOffset(420, 250)
	results.BackgroundColor3 = PANEL
	results.BackgroundTransparency = 0.1
	results.Visible = false
	results.Parent = gui
	rounded(results, 20)
	local stroke = Instance.new("UIStroke")
	stroke.Color = WHITE
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = results

	resultsTitle = label(results, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 12), 32, GOLD)
	for i = 1, 3 do
		local row = label(results, UDim2.new(1, -48, 0, 30), UDim2.fromOffset(24, 56 + (i - 1) * 34), 24, MEDALS[i])
		row.TextXAlignment = Enum.TextXAlignment.Left
		resultsRows[i] = row
	end
	resultsYou = label(results, UDim2.new(1, -48, 0, 26), UDim2.fromOffset(24, 164), 20)
	resultsNext = label(results, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 206), 20, Color3.fromRGB(170, 220, 255))
end

local function buildHint()
	hintLabel = label(gui, UDim2.new(1, 0, 0, 28), UDim2.new(0, 0, 1, -44), 22)
end

local function refreshHint()
	local preferred = UserInputService.PreferredInput
	if preferred == Enum.PreferredInput.Touch then
		hintLabel.Text = "Hold FIRE to blast targets!"
	elseif preferred == Enum.PreferredInput.Gamepad then
		hintLabel.Text = "Hold RT to blast targets!  Bullseyes score double."
	else
		hintLabel.Text = "Click to blast targets!  Bullseyes score double.  Green pads launch you!"
	end
end

-- Fades a label's text and its outline together (a UIStroke does not follow
-- TextTransparency on its own).
local function fade(text: TextLabel, info: TweenInfo, transparency: number)
	TweenService:Create(text, info, { TextTransparency = transparency }):Play()
	local stroke = text:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke, info, { Transparency = transparency }):Play()
	end
end

local function pop(text: string, color: Color3, textSize: number?)
	bigLabel.Text = text
	bigLabel.TextColor3 = color
	bigLabel.TextSize = textSize or 96
	fade(bigLabel, TweenInfo.new(0), 0)
	bigScale.Scale = 1.6
	TweenService:Create(bigScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

local function fadeBig(delaySeconds: number)
	local shown = bigLabel.Text
	task.delay(delaySeconds, function()
		if bigLabel.Text == shown then
			fade(bigLabel, TweenInfo.new(0.3), 1)
		end
	end)
end

local function showResults()
	results.Visible = true
	local ranking = lastRanking
	if not ranking then
		resultsTitle.Text = "GET READY!"
		resultsRows[1].Text = "3 rounds, 3 maps: your points add up!"
		resultsRows[2].Text = "Each target counts once: explore!"
		resultsRows[3].Text = "The gold one in the sky is worth 75!"
		for _, row in resultsRows do
			row.TextColor3 = WHITE
			row.TextSize = 20
		end
		resultsYou.Text = ""
		return
	end
	local final = Round.isFinal(lastRound)
	resultsTitle.Text = if final
		then "FINAL RESULTS"
		else string.format("ROUND %d OF %d", lastRound, Round.ROUNDS_PER_MATCH)
	local you = 0
	for i, entry in ranking do
		if entry.userId == player.UserId then
			you = i
		end
	end
	for i, row in resultsRows do
		local entry = ranking[i]
		row.TextColor3 = MEDALS[i]
		row.TextSize = 24
		row.Text = if entry then string.format("%d.  %s  —  %d", i, entry.name, entry.score) else ""
	end
	local yours = if you > 0 then ranking[you] else nil
	local total = if yours then yours.score else 0
	local versus = #ranking > 1 and you > 0
	if final then
		local tiedTop = versus and ranking[1].score == ranking[2].score and total == ranking[1].score
		resultsYou.Text = if tiedTop
			then string.format("Tied for first with %d points!", total)
			elseif versus and you == 1 then string.format("You won with %d points!", total)
			elseif versus then string.format("You placed #%d with %d points", you, total)
			else string.format("Your total: %d points!", total)
	else
		local line = string.format("This round +%d  ·  Total %d", if yours then yours.round else 0, total)
		resultsYou.Text = if versus then string.format("%s  ·  #%d", line, you) else line
	end
end

local function numberAttribute(name: string): number
	local value = ReplicatedStorage:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function refreshTargets()
	targetsLabel.Text = string.format("TARGETS  %d / %d", targetsHit, numberAttribute("TargetCount"))
end

local function currentRound(): number
	return math.max(1, numberAttribute("RoundNumber"))
end

local function currentPhase(): string
	local value = ReplicatedStorage:GetAttribute("RoundPhase")
	return if type(value) == "string" then value else "Intermission"
end

-- `joining` is true for the first call, so joining mid-round shows no "GO!".
local function onPhaseChanged(joining: boolean?)
	local phase = currentPhase()
	results.Visible = false
	hintLabel.Visible = phase ~= "Playing"
	targetsLabel.Visible = phase ~= "Intermission"
	if phase == "Intermission" then
		showResults()
		if lastRanking and not joining then
			pop(if Round.isFinal(lastRound) then "MATCH OVER!" else "TIME'S UP!", GOLD)
			fadeBig(1.4)
			SoundController.play("ROUND_END", 0.8)
		end
	elseif phase == "Countdown" then
		lastCountdownNumber = 0
		targetsHit = 0
		refreshTargets()
	elseif phase == "Playing" and not joining then
		pop("GO!", Color3.fromRGB(120, 255, 120))
		fadeBig(0.7)
		SoundController.play("COUNTDOWN", 1, 1.5)
	end
end

local function onRender()
	local phase = currentPhase()
	local remaining = numberAttribute("PhaseEndsAt") - Workspace:GetServerTimeNow()
	local clockText = Round.formatClock(remaining)
	if clockText ~= lastClockText then
		lastClockText = clockText
		clockLabel.Text = clockText
		local hurry = phase == "Playing" and remaining <= HURRY_SECONDS
		clockLabel.TextColor3 = if hurry then HURRY else WHITE
		if hurry then
			clockLabel.TextSize = 38
			TweenService:Create(clockLabel, TweenInfo.new(0.25), { TextSize = 32 }):Play()
		end
	end
	local round = currentRound()
	local seconds = math.max(0, math.ceil(remaining))
	if phase == "Intermission" then
		phaseLabel.Text = if round == 1 then "NEW MATCH IN" else string.format("ROUND %d IN", round)
	else
		phaseLabel.Text = string.format("ROUND %d/%d", round, Round.ROUNDS_PER_MATCH)
	end
	if phase == "Intermission" then
		resultsNext.Text = if round == 1 then `New match in {seconds}` else `Next round in {seconds}`
	elseif phase == "Countdown" then
		local n = math.ceil(remaining)
		if n >= 1 and n ~= lastCountdownNumber then
			lastCountdownNumber = n
			pop(tostring(n), WHITE)
			SoundController.play("COUNTDOWN", 1)
		end
	end
	if os.clock() - hitmarkerShownAt > 0.15 then
		hitmarker.Visible = false
	end
end

-- "+20" floating up from where a target was hit.
local function popup(position: Vector3, text: string, color: Color3, big: boolean)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = Workspace.Terrain
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(if big then 260 else 140, if big then 70 else 50)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Adornee = attachment
	billboard.Parent = attachment
	local text3d = label(billboard, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), if big then 40 else 34, color)
	text3d.Text = text
	local scale = Instance.new("UIScale")
	scale.Scale = 0.4
	scale.Parent = text3d
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	TweenService:Create(billboard, TweenInfo.new(POPUP_SECONDS), { StudsOffsetWorldSpace = Vector3.new(0, 4, 0) })
		:Play()
	fade(text3d, TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, POPUP_SECONDS - 0.3), 1)
	task.delay(POPUP_SECONDS, function()
		attachment:Destroy()
	end)
end

local function onTargetHit(
	points: number,
	bullseye: boolean,
	position: Vector3,
	tier: string,
	_target: Instance?,
	hitCount: number
)
	targetsHit = hitCount
	refreshTargets()
	local color = WHITE
	if Targets.isTier(tier) then
		local rgb = Targets.TIERS[tier :: Targets.Tier].rgb
		color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	end
	if bullseye then
		popup(position, "BULLSEYE! +" .. points, GOLD, true)
	else
		popup(position, "+" .. points, color, false)
	end
	hitmarker.Visible = true
	hitmarkerShownAt = os.clock()
	for _, bar in hitmarker:GetChildren() do
		if bar:IsA("Frame") then
			bar.BackgroundColor3 = if bullseye then GOLD else WHITE
		end
	end
	SoundController.play("HIT", 0.8, if bullseye then 1.35 else 1)
end

local function watchScore()
	local leaderstats = player:WaitForChild("leaderstats")
	local score = leaderstats:WaitForChild("Score") :: IntValue
	local function refresh()
		scoreLabel.Text = tostring(score.Value)
	end
	score.Changed:Connect(refresh)
	refresh()
end

function HudController.Init()
	gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")
	buildCrosshair()
	buildTopBar()
	buildBigText()
	buildResults()
	buildHint()
end

function HudController.Start()
	refreshHint()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHint)
	ReplicatedStorage:GetAttributeChangedSignal("RoundPhase"):Connect(function()
		onPhaseChanged(false)
	end)
	onPhaseChanged(true)
	-- A new map loaded (between rounds): the results make way for its name.
	ReplicatedStorage:GetAttributeChangedSignal("MapName"):Connect(function()
		local name = ReplicatedStorage:GetAttribute("MapName")
		if type(name) == "string" then
			results.Visible = false
			pop(string.upper(name), Color3.fromRGB(170, 220, 255), 64)
			fadeBig(2.5)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal("TargetCount"):Connect(refreshTargets)
	refreshTargets()
	RunService.RenderStepped:Connect(onRender)
	Remotes.TargetHit.OnClientEvent:Connect(onTargetHit)
	Remotes.RoundOver.OnClientEvent:Connect(function(ranking: { Round.Entry }, round: number)
		lastRanking = ranking
		lastRound = round
		if currentPhase() == "Intermission" then
			showResults()
		end
	end)
	task.spawn(watchScore)
end

return HudController
