--!strict
-- The always-on HUD. Top centre: wave, phase line with countdown, the PRINCESS
-- and GATE bars, a boss bar while a boss is out and the wave's omen. Right: the
-- vote button that starts the wave early, with the gold it pays. Top left:
-- gold, level with XP bar, kills, rank, and today's oaths. Top right: how many
-- knights are here and how much bigger and tougher that makes the horde. Bottom centre: the player's own health (Roblox's bar is hidden).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Balance = require(Shared.config.Balance)
local OathConfig = require(Shared.config.Oaths)
local Omens = require(Shared.config.Omens)
local Format = require(Shared.logic.Format)
local Oaths = require(Shared.logic.Oaths)
local Renown = require(Shared.logic.Renown)
local Tutorial = require(Shared.logic.Tutorial)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)
local Input = require(script.Parent.Parent.ui.Input)
local Modal = require(script.Parent.Parent.ui.Modal)

local Shop = require(script.Parent.ShopController)
local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Phases = StateNames.Phases

local CENTER_WIDTH = 432
local BAR_WIDTH = 204
local PRINCESS_DANGER = 0.3
local GATE_COLOR = Color3.fromRGB(168, 124, 61)
local HEALTH_LOW = 0.3
local GAIN_DEDUPE_SECONDS = 0.5
local MIN_TEXT_PX = 12 -- smallest text of the newer lines on a small screen, in real pixels
local SMALL_SCALE = 0.75 -- a screen this small folds the oaths away during a wave
local BELOW_BARS_Y = 110 -- the boss bar goes here
local BELOW_BOSS_Y = 164
local OMEN_SQUEEZED = 21 -- the boon cards start at 132
local BUTTON_WIDTH = 240 -- BoonController keeps this much clear on the right

local omens: { [string]: Omens.Omen } = {}
for _, omen in Omens do
	omens[omen.id] = omen
end

local HudController = {}

local player = State.player

-- Built in Init
local root: Frame
local uiScale: UIScale
local waveLabel: TextLabel
local phaseLabel: TextLabel
local princessBar: Ui.Bar
local gateBar: Ui.Bar
local princessDanger: Frame
local princessDangerTween: Tween
local bossGroup: Frame
local bossName: TextLabel
local bossBar: Ui.Bar
local startButton: TextButton
local goldLabel: TextLabel
local goldRow: Frame
local levelBadge: TextLabel
local xpBar: Ui.Bar
local killsLabel: TextLabel
local rankLabel: TextLabel
local omenGroup: Frame
local omenName: TextLabel
local omenLine: TextLabel
local oathGroup: Frame
local oathRows: { TextLabel } = {}
local hordeLabel: TextLabel
local healthBar: Ui.Bar

-- Run state
local folder: Instance? = nil
local votedThisBreak = false
local lastGold: number? = nil
local lastGainText = ""
local lastGainAt = 0
local inDanger = false
local oathsCovered = false

local function stateNumber(name: string, default: number): number
	return if folder then State.number(folder, name, default) else default
end

local function stateString(name: string, default: string): string
	return if folder then State.string(folder, name, default) else default
end

-- A text size that stays readable when the whole HUD is scaled down.
local function legible(size: number): number
	return math.max(size, math.ceil(MIN_TEXT_PX / math.max(uiScale.Scale, 0.01)))
end

-- A small caption above a bar: glyph plus name.
local function caption(parent: Instance, text: string, x: number, y: number): TextLabel
	local label = Ui.label(parent, text, 16, Fonts.body, Colors.parchment)
	label.Size = UDim2.fromOffset(BAR_WIDTH, 22)
	label.Position = UDim2.fromOffset(x, y)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

local function buildTopCentre()
	local centre = Ui.box(root, UDim2.fromOffset(CENTER_WIDTH, 280), UDim2.new(0.5, 0, 0, 4), Vector2.new(0.5, 0))
	centre.Name = "TopCentre"

	waveLabel = Ui.label(centre, "WAVE 1 / 20", 32, Fonts.title, Colors.gold)
	waveLabel.Size = UDim2.new(1, 0, 0, 32)
	waveLabel.TextStrokeTransparency = 0.25

	phaseLabel = Ui.label(centre, "", 21, Fonts.body, Colors.parchment)
	phaseLabel.Size = UDim2.new(1, 0, 0, 30)
	phaseLabel.Position = UDim2.fromOffset(0, 32)
	phaseLabel.TextStrokeTransparency = 0.3

	local rightX = CENTER_WIDTH - BAR_WIDTH
	caption(centre, "PRINCESS", 0, 61)
	caption(centre, "GATE", rightX, 61)

	princessBar = Ui.bar(centre, UDim2.fromOffset(BAR_WIDTH, 22), Colors.claret, 18)
	princessBar.frame.Position = UDim2.fromOffset(0, 82)
	gateBar = Ui.bar(centre, UDim2.fromOffset(BAR_WIDTH, 22), GATE_COLOR, 18)
	gateBar.frame.Position = UDim2.fromOffset(rightX, 82)

	-- A red glow over the princess bar that pulses while she is in danger.
	princessDanger = Instance.new("Frame")
	princessDanger.Name = "Danger"
	princessDanger.Size = UDim2.fromScale(1, 1)
	princessDanger.BackgroundColor3 = Colors.crimson
	princessDanger.BackgroundTransparency = 1
	princessDanger.BorderSizePixel = 0
	princessDanger.ZIndex = 2
	Ui.corner(princessDanger, 2)
	princessDanger.Parent = princessBar.frame
	princessDangerTween = TweenService:Create(
		princessDanger,
		TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = 0.35 }
	)

	bossGroup = Ui.box(centre, UDim2.fromOffset(CENTER_WIDTH, 50), UDim2.fromOffset(0, 112))
	bossGroup.Name = "Boss"
	bossGroup.Visible = false
	bossName = Ui.label(bossGroup, "", 22, Fonts.title, Colors.crimson)
	bossName.Size = UDim2.new(1, 0, 0, 24)
	bossName.TextStrokeTransparency = 0.1
	bossBar = Ui.bar(bossGroup, UDim2.new(1, 0, 0, 22), Colors.crimson, 16)
	bossBar.frame.Position = UDim2.fromOffset(0, 26)

	omenGroup =
		Ui.box(centre, UDim2.fromOffset(CENTER_WIDTH, 90), UDim2.new(0.5, 0, 0, BELOW_BARS_Y), Vector2.new(0.5, 0))
	omenGroup.Name = "Omen"
	omenGroup.Visible = false
	Ui.list(omenGroup, Enum.FillDirection.Vertical, 0).VerticalAlignment = Enum.VerticalAlignment.Top
	omenName = Ui.label(omenGroup, "", 26, Fonts.title, Colors.goldLight)
	omenName.LayoutOrder = 1
	omenName.TextStrokeTransparency = 0.2
	omenLine = Ui.label(omenGroup, "", 18, Fonts.body, Colors.parchment)
	omenLine.LayoutOrder = 2
	omenLine.AutomaticSize = Enum.AutomaticSize.Y
	omenLine.TextStrokeTransparency = 0.3

	-- On the right under the SHOP button, out of the knight's view ahead.
	startButton = Ui.button(root, "START WAVE", 24, "gold")
	startButton.Name = "StartWave"
	startButton.AnchorPoint = Vector2.new(1, 0)
	startButton.Size = UDim2.fromOffset(300, 60)
	startButton.Position = UDim2.new(1, -14, 0.45, 52)
	startButton.Visible = false
end

local function buildTopLeft()
	local left = Ui.box(root, UDim2.fromOffset(250, 140), UDim2.fromOffset(16, 8))
	left.Name = "TopLeft"

	goldRow = Ui.box(left, UDim2.fromOffset(250, 48), UDim2.fromOffset(0, 0))
	local coin = Ui.coin(goldRow, 25)
	coin.Position = UDim2.fromOffset(0, 11)
	goldLabel = Ui.label(goldRow, "0", 30, Fonts.heavy, Colors.gold)
	goldLabel.Size = UDim2.new(1, -48, 1, 0)
	goldLabel.Position = UDim2.fromOffset(34, 0)
	goldLabel.TextXAlignment = Enum.TextXAlignment.Left
	goldLabel.TextStrokeTransparency = 0.2

	local levelRow = Ui.box(left, UDim2.fromOffset(250, 32), UDim2.fromOffset(0, 44))
	levelBadge = Ui.label(levelRow, "Lv 1", 20, Fonts.heavy, Colors.white)
	levelBadge.Size = UDim2.fromOffset(62, 30)
	levelBadge.BackgroundTransparency = 0
	levelBadge.BackgroundColor3 = Colors.royal
	Ui.corner(levelBadge, 2)
	Ui.stroke(levelBadge, Colors.gold, 1)
	xpBar = Ui.bar(levelRow, UDim2.fromOffset(170, 18), Colors.royal, 13)
	xpBar.frame.Position = UDim2.fromOffset(72, 6)

	killsLabel = Ui.label(left, "0 kills", 22, Fonts.heavy, Colors.parchment)
	killsLabel.Size = UDim2.fromOffset(110, 26)
	killsLabel.Position = UDim2.fromOffset(0, 80)
	killsLabel.TextXAlignment = Enum.TextXAlignment.Left

	rankLabel = Ui.label(left, "", 17, Fonts.body, Colors.goldLight)
	rankLabel.Size = UDim2.fromOffset(200, 26)
	rankLabel.Position = UDim2.fromOffset(114, 80)
	rankLabel.TextXAlignment = Enum.TextXAlignment.Left
	rankLabel.TextWrapped = false

	oathGroup = Ui.box(left, UDim2.fromOffset(300, 0), UDim2.fromOffset(0, 112))
	oathGroup.Name = "Oaths"
	oathGroup.AutomaticSize = Enum.AutomaticSize.Y
	oathGroup.Visible = false
	local list = Ui.list(oathGroup, Enum.FillDirection.Vertical, 0)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	list.VerticalAlignment = Enum.VerticalAlignment.Top
	for i = 0, OathConfig.PER_DAY do
		local row = Ui.label(oathGroup, if i == 0 then "TODAY'S OATHS" else "", 16, Fonts.body, Colors.gold)
		row.LayoutOrder = i
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextWrapped = false
		row.TextStrokeTransparency = 0.3
		oathRows[i] = row
	end
end

local function buildTopRight()
	hordeLabel = Ui.label(root, "", 18, Fonts.body, Colors.parchmentDark)
	hordeLabel.AnchorPoint = Vector2.new(1, 0)
	hordeLabel.Size = UDim2.fromOffset(250, 46)
	hordeLabel.Position = UDim2.new(1, -16, 0, 10)
	hordeLabel.TextXAlignment = Enum.TextXAlignment.Right
	hordeLabel.TextYAlignment = Enum.TextYAlignment.Top
end

local function buildHealth()
	local bottom = Ui.box(root, UDim2.fromOffset(400, 34), UDim2.new(0.5, 0, 1, -16), Vector2.new(0.5, 1))
	bottom.Name = "Health"
	local heart = Ui.label(bottom, "HP", 17, Fonts.body, Colors.parchment)
	heart.Size = UDim2.fromOffset(34, 34)
	healthBar = Ui.bar(bottom, UDim2.fromOffset(360, 22), Colors.green, 18)
	healthBar.frame.Position = UDim2.fromOffset(40, 6)
end

-- Shows a floating "+12" that rises from the gold counter and fades. The same
-- text twice within half a second (attribute change plus "gold" message) shows
-- once.
local function showGain(text: string)
	local now = os.clock()
	if text == lastGainText and now - lastGainAt < GAIN_DEDUPE_SECONDS then
		return
	end
	lastGainText = text
	lastGainAt = now

	local float = Ui.label(goldRow, text, 30, Fonts.heavy, Colors.goldLight)
	float.Size = UDim2.fromOffset(120, 34)
	-- TextBounds is in screen pixels; convert back to design pixels.
	local textWidth = goldLabel.TextBounds.X / math.max(uiScale.Scale, 0.01)
	float.Position = UDim2.fromOffset(48 + textWidth + 10, 8)
	float.TextXAlignment = Enum.TextXAlignment.Left
	float.TextStrokeTransparency = 0.2
	Ui.tween(float, Theme.Tween.slow, { Position = float.Position - UDim2.fromOffset(0, 30) })
	task.delay(0.4, function()
		local fade = Ui.tween(float, Theme.Tween.fadeOut, { TextTransparency = 1, TextStrokeTransparency = 1 })
		fade.Completed:Once(function()
			float:Destroy()
		end)
	end)
end

local function refreshPhaseLine()
	local phase = stateString(StateNames.PHASE, Phases.INTERMISSION)
	local secondsLeft = math.max(0, stateNumber(StateNames.PHASE_ENDS_AT, 0) - workspace:GetServerTimeNow())
	local text: string
	if phase == Phases.INTERMISSION then
		text = `A new siege begins in {Format.clock(secondsLeft)}`
	elseif phase == Phases.PREPARE then
		text = `Prepare your defences — {Format.clock(secondsLeft)}`
	elseif phase == Phases.WAVE then
		local left = math.max(0, math.floor(stateNumber(StateNames.ENEMIES_LEFT, 0)))
		text = if left == 1 then "Battle! 1 invader left" else `Battle! {left} invaders left`
	elseif phase == Phases.VICTORY then
		text = "Victory! Ravenhold stands!"
	else
		text = "Defeat… The Princess has fallen"
	end
	phaseLabel.Text = text
	phaseLabel.TextColor3 = if phase == Phases.DEFEAT then Colors.crimson else Colors.parchment
end

local function refreshStartButton()
	local phase = stateString(StateNames.PHASE, Phases.INTERMISSION)
	local show = phase == Phases.PREPARE
	if show and not startButton.Visible then
		Ui.pulse(startButton, 0.2)
	end
	startButton.Visible = show
	if not show then
		return
	end
	local votes = math.floor(stateNumber(StateNames.SKIP_VOTES, 0))
	local knights = math.max(1, math.floor(stateNumber(StateNames.KNIGHTS, 1)))
	if votedThisBreak then
		startButton.Text = `Waiting for others…\n({votes}/{knights})`
		startButton.TextSize = legible(18)
		Ui.styleButton(startButton, "dim")
	else
		local secondsLeft = math.max(0, stateNumber(StateNames.PHASE_ENDS_AT, 0) - workspace:GetServerTimeNow())
		local gold = math.floor(secondsLeft * Balance.EARLY_START_GOLD)
		local kind = Input.kind()
		local key = if kind == "KeyboardAndMouse"
			then "[V]  "
			elseif kind == "Gamepad" and not GuiService.SelectedObject then "[D-pad up]  "
			else ""
		local count = if knights > 1 then `  ({votes}/{knights})` else ""
		startButton.Text = `{key}START NOW\n+{gold} gold{count}`
		startButton.TextSize = legible(19)
		Ui.styleButton(startButton, "wood")
	end
	startButton.Size = UDim2.fromOffset(BUTTON_WIDTH, Ui.touchHeight(uiScale, 58))
end

-- The omen: name and advice while there is time to plan, only the name in the
-- fight, below the boss bar when there is one.
local function refreshOmen()
	local omen = omens[stateString(StateNames.OMEN, "")]
	local phase = stateString(StateNames.PHASE, Phases.INTERMISSION)
	local planning = phase == Phases.PREPARE
	omenGroup.Visible = omen ~= nil and (planning or phase == Phases.WAVE)
	if not omen then
		return
	end
	-- The boon cards start just below the bars: only a thin line fits above them.
	local squeezed = Modal.any()
	omenName.Text = omen.name
	omenName.TextSize = if squeezed then 20 elseif planning then math.max(26, legible(18)) else legible(18)
	omenName.Size = UDim2.new(1, 0, 0, if squeezed then OMEN_SQUEEZED else omenName.TextSize + 4)
	omenLine.Text = omen.line
	omenLine.TextSize = legible(18)
	omenLine.Size = UDim2.fromScale(1, 0)
	omenLine.Visible = planning and not squeezed
	omenGroup.Position = UDim2.new(0.5, 0, 0, if bossGroup.Visible then BELOW_BOSS_Y else BELOW_BARS_Y)
end

-- Rank and oaths wait until a knight has cleared a few waves, in this siege or
-- an earlier one: a newcomer has enough to take in.
local function settledIn(): boolean
	return State.number(player, StateNames.BEST_WAVE, 0) >= Tutorial.VETERAN_WAVES
end

-- Today's oaths with progress. Hidden while the tutorial card lies over them,
-- and during a wave on a small screen, where the fight needs the room.
local function refreshOaths()
	local count = 0
	for _, oath in Oaths.decode(State.string(player, StateNames.OATHS, "")) do
		local goal = oath.goal
		if count < OathConfig.PER_DAY then
			count += 1
			local done = oath.progress >= goal.amount
			local row = oathRows[count]
			row.Text = if done then `✓ {goal.text}` else `{goal.text}  {oath.progress}/{goal.amount}`
			row.TextColor3 = if done then Colors.goldLight else Colors.parchment
		end
	end
	local size = legible(16)
	for i = 0, OathConfig.PER_DAY do
		local row = oathRows[i]
		row.Visible = i <= count
		row.TextSize = size
		row.Size = UDim2.new(1, 0, 0, size + 5)
	end
	local folded = uiScale.Scale < SMALL_SCALE and stateString(StateNames.PHASE, "") == Phases.WAVE
	oathGroup.Visible = count > 0 and settledIn() and not oathsCovered and not folded
end

local function refreshRank()
	local rank = math.floor(State.number(player, StateNames.RANK, 0))
	rankLabel.Text = if rank >= 1 and settledIn() then `{Renown.title(rank)} · {rank}` else ""
	rankLabel.TextSize = legible(17)
end

local function refreshWave()
	local wave = math.max(1, math.floor(stateNumber(StateNames.WAVE, 0)))
	local maxWave = math.floor(stateNumber(StateNames.MAX_WAVE, Balance.MAX_WAVE))
	local text = `WAVE {wave} / {maxWave}`
	if waveLabel.Text ~= text then
		waveLabel.Text = text
		Ui.pulse(waveLabel, 0.12)
	end
end

local function refreshCastle()
	local princess = stateNumber(StateNames.PRINCESS_HEALTH, Balance.PRINCESS_HEALTH)
	local princessMax = stateNumber(StateNames.PRINCESS_MAX_HEALTH, Balance.PRINCESS_HEALTH)
	princessBar.set(princess, princessMax)
	local danger = princessMax > 0 and princess / princessMax < PRINCESS_DANGER and princess > 0
	if danger ~= inDanger then
		inDanger = danger
		if danger then
			princessDangerTween:Play()
		else
			princessDangerTween:Cancel()
			princessDanger.BackgroundTransparency = 1
		end
	end
	gateBar.set(
		stateNumber(StateNames.GATE_HEALTH, Balance.GATE_HEALTH),
		stateNumber(StateNames.GATE_MAX_HEALTH, Balance.GATE_HEALTH)
	)
end

local function refreshBoss()
	local name = stateString(StateNames.BOSS_NAME, "")
	local wasVisible = bossGroup.Visible
	bossGroup.Visible = name ~= ""
	if name ~= "" then
		bossName.Text = `☠️ {name}`
		bossBar.set(stateNumber(StateNames.BOSS_HEALTH, 0), stateNumber(StateNames.BOSS_MAX_HEALTH, 1))
		if not wasVisible then
			Ui.pulse(bossGroup, 0.15)
		end
	end
	if bossGroup.Visible ~= wasVisible then
		refreshOmen()
	end
end

local function refreshHorde()
	local knights = math.max(1, math.floor(stateNumber(StateNames.KNIGHTS, 1)))
	local size = stateNumber(StateNames.HORDE_SIZE, 1)
	local toughness = stateNumber(StateNames.HORDE_TOUGHNESS, 1)
	local who = if knights == 1 then "1 knight" else `{knights} knights`
	hordeLabel.Text = `{who}\nHorde {Format.multiplier(size, 1)} · Tougher {Format.multiplier(toughness, 2)}`
end

local function refreshPlayer()
	local gold = State.number(player, StateNames.GOLD, 0)
	goldLabel.Text = Format.thousands(gold)
	if lastGold ~= nil and gold > lastGold then
		Ui.pulse(goldLabel, 0.2)
		showGain(`+{Format.thousands(gold - lastGold)}`)
	end
	lastGold = gold

	local level = math.floor(State.number(player, StateNames.LEVEL, 1))
	local levelText = `Lv {level}`
	if levelBadge.Text ~= levelText then
		levelBadge.Text = levelText
		Ui.pulse(levelBadge, 0.25)
	end
	xpBar.set(State.number(player, StateNames.XP, 0), State.number(player, StateNames.XP_TO_NEXT, 1))

	local kills = math.floor(State.number(player, StateNames.KILLS, 0))
	killsLabel.Text = if kills == 1 then "1 kill" else `{Format.thousands(kills)} kills`
end

-- Follows the current character's Humanoid; the previous one's connections are
-- dropped on respawn.
local healthConnections: { RBXScriptConnection } = {}

local function watchCharacter(character: Model)
	for _, connection in healthConnections do
		connection:Disconnect()
	end
	table.clear(healthConnections)

	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or character ~= player.Character then
		return
	end
	local function update()
		local max = humanoid.MaxHealth
		healthBar.set(humanoid.Health, max)
		local low = max > 0 and humanoid.Health / max < HEALTH_LOW
		healthBar.setColor(if low then Colors.crimson else Colors.green)
	end
	table.insert(healthConnections, humanoid.HealthChanged:Connect(update))
	table.insert(healthConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update))
	update()
end

-- The tutorial card lies where the oaths are; it calls this as it comes and goes.
function HudController.coverOaths(covered: boolean)
	if covered ~= oathsCovered then
		oathsCovered = covered
		refreshOaths()
	end
end

function HudController.Init()
	local _, screenRoot, screenScale = Ui.screen("Hud", 5, false)
	root = screenRoot
	uiScale = screenScale
	buildTopCentre()
	buildTopLeft()
	buildTopRight()
	buildHealth()
end

function HudController.Start()
	-- Roblox's own health bar would duplicate ours.
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)

	Input.onChanged(refreshStartButton)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(function()
		refreshStartButton()
		refreshOmen()
		refreshOaths()
		refreshRank()
	end)
	local function vote()
		if votedThisBreak or not startButton.Visible then
			return
		end
		votedThisBreak = true
		Remotes.VoteSkip:FireServer()
		Ui.pulse(startButton, 0.1)
		refreshStartButton()
	end
	startButton.Activated:Connect(vote)
	local input = game:GetService("UserInputService")
	input.InputBegan:Connect(function(key, processed)
		-- With something selected the D-pad is moving through a menu.
		local wanted = key.KeyCode == Enum.KeyCode.V
			or (key.KeyCode == Enum.KeyCode.DPadUp and not GuiService.SelectedObject)
		if wanted and not processed and not Shop.isOpen() then
			vote()
		end
	end)

	-- Player state
	State.watch(player, {
		StateNames.GOLD,
		StateNames.LEVEL,
		StateNames.XP,
		StateNames.XP_TO_NEXT,
		StateNames.KILLS,
	}, refreshPlayer)
	refreshPlayer()
	State.watch(player, { StateNames.OATHS, StateNames.BEST_WAVE }, refreshOaths)
	refreshOaths()
	State.watch(player, { StateNames.RANK, StateNames.BEST_WAVE }, refreshRank)
	refreshRank()

	Remotes.Notify.OnClientEvent:Connect(function(kind: unknown, text: unknown)
		if kind == StateNames.Notify.GOLD and typeof(text) == "string" then
			Ui.pulse(goldLabel, 0.2)
			showGain(text)
		end
	end)

	player.CharacterAdded:Connect(function(character)
		task.spawn(watchCharacter, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end

	-- Run state: wait for the server's GameState folder.
	task.spawn(function()
		local gameState = State.waitForFolder()
		folder = gameState

		State.watch(gameState, { StateNames.PHASE }, function()
			-- A new break: the knight may vote again.
			if stateString(StateNames.PHASE, "") ~= Phases.PREPARE then
				votedThisBreak = false
			end
			refreshPhaseLine()
			refreshStartButton()
			refreshOmen()
			refreshOaths()
		end)
		State.watch(gameState, { StateNames.OMEN }, refreshOmen)
		State.watch(gameState, { StateNames.WAVE, StateNames.MAX_WAVE }, refreshWave)
		State.watch(gameState, {
			StateNames.PRINCESS_HEALTH,
			StateNames.PRINCESS_MAX_HEALTH,
			StateNames.GATE_HEALTH,
			StateNames.GATE_MAX_HEALTH,
		}, refreshCastle)
		State.watch(
			gameState,
			{ StateNames.BOSS_NAME, StateNames.BOSS_HEALTH, StateNames.BOSS_MAX_HEALTH },
			refreshBoss
		)
		State.watch(gameState, { StateNames.SKIP_VOTES, StateNames.KNIGHTS }, refreshStartButton)
		State.watch(gameState, { StateNames.KNIGHTS, StateNames.HORDE_SIZE, StateNames.HORDE_TOUGHNESS }, refreshHorde)
		State.watch(gameState, { StateNames.ENEMIES_LEFT, StateNames.PHASE_ENDS_AT }, refreshPhaseLine)

		refreshWave()
		refreshCastle()
		refreshBoss()
		refreshHorde()
		refreshOmen()
		refreshOaths()

		-- The countdown ticks on its own between attribute changes.
		while true do
			refreshPhaseLine()
			refreshStartButton()
			refreshOmen() -- the boon draft comes and goes without a signal
			task.wait(0.25)
		end
	end)
end

return HudController
