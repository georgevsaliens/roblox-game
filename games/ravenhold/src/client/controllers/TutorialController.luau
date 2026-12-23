--!strict
-- A guided first game, client-only and remembered for the session. One lesson
-- at a time shows on a dark card at the left; a gold beam from the knight to a
-- bobbing marker points at where to go. logic/Tutorial decides which lesson
-- shows and when; this senses what is going on and what the knight has done,
-- words the lesson for their device and draws it. Contextual tips (new weapon,
-- damaged gate, ladders, princess in danger) show once each when they apply,
-- also for knights who need no lessons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local MapLayout = require(Shared.config.MapLayout)
local Weapons = require(Shared.config.Weapons)
local Armor = require(Shared.config.Armor)
local CombatConfig = require(Shared.config.Combat)
local Tutorial = require(Shared.logic.Tutorial)
local InputWords = require(Shared.logic.InputWords)
local ShopRules = require(Shared.logic.ShopRules)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)
local Input = require(script.Parent.Parent.ui.Input)
local Modal = require(script.Parent.Parent.ui.Modal)
local HudController = require(script.Parent.HudController)
local ShopController = require(script.Parent.ShopController)

local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Phases = StateNames.Phases

-- What to press for each action, by device: the one place these are written.
type Words = { KeyboardAndMouse: string, Touch: string, Gamepad: string }
local SWING: Words = { KeyboardAndMouse = "Hold click", Touch = "Hold ATTACK", Gamepad = "Hold R2" }
local DODGE: Words = { KeyboardAndMouse = "Press Q", Touch = "Tap DODGE", Gamepad = "Press L2" }
local FURY: Words = { KeyboardAndMouse = "Press R", Touch = "Tap FURY", Gamepad = "Press D-pad up" }
local EARLY: Words = { KeyboardAndMouse = "Press V", Touch = "Tap the START button", Gamepad = "Press D-pad up" }

local TIP_SECONDS = 8
local TICK_SECONDS = 0.25
local CARD_WIDTH = 325
local CARD_X = 16
local MIN_TEXT_PX = 12 -- smallest text on a small screen, in real pixels
local MARKER_HEIGHT = 6
local FOE_NEAR = 35 -- studs at which an invader is near enough to talk of swinging
local WINDUP_NEAR = 14 -- and at which its raised weapon is meant for this knight
local DANGER_SECONDS = 1 -- a wind-up counts as danger this long
local SWING_KILLS = 3 -- this many kills show a knight can swing
-- Where a new knight waits for wave 1: the castle end of the bridge. Once the
-- wave is on they go on over it, to where the roads from the camps meet.
local BRIDGE_END = Vector3.new(0, MapLayout.BRIDGE_DECK_Y + 1, MapLayout.BRIDGE.maxZ + 4)
local BRIDGE_FAR = Vector3.new(0, MapLayout.BRIDGE_DECK_Y + 1, MapLayout.BRIDGE.minZ - 6)

type Objective = { title: string, body: string, target: Vector3? }
-- An urgent tip takes the card from a lesson; another waits for a free card.
type Tip = { objective: Objective, urgent: boolean, stillTrue: (() -> boolean)? }

local TutorialController = {}

local player = State.player

-- Built in Init
local uiScale: UIScale
local card: Frame
local content: Frame
local titleLabel: TextLabel
local bodyLabel: TextLabel
local check: TextLabel
local skipButton: TextButton
local skipPadding: UIPadding
local targetPart: Part
local targetAttachment: Attachment
local beam: Beam
local marker: BillboardGui

-- Progress
local folder: Instance? = nil
local lessons = Tutorial.new(0)
local dangerUntil = 0
local lastValour = 0
local lastPhase = ""
local lastSecondsLeft = 0
local shopGlows = false
local tipsShown: { [string]: boolean } = {}
local tipQueue: { Tip } = {}
local tipEndsAt = 0
local currentTip: Tip? = nil
local cardVisible = false
local rootAttachment: Attachment? = nil

local function word(words: Words): string
	local kind = Input.kind()
	return if kind == "Touch" then words.Touch elseif kind == "Gamepad" then words.Gamepad else words.KeyboardAndMouse
end

local function point(p: MapLayout.Point, lift: number?): Vector3
	return Vector3.new(p.x, p.y + (lift or 0), p.z)
end

local function stateNumber(name: string, default: number): number
	return if folder then State.number(folder, name, default) else default
end

local function phase(): string
	return if folder then State.string(folder, StateNames.PHASE, Phases.INTERMISSION) else Phases.INTERMISSION
end

local function capitalise(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function rootPart(): BasePart?
	local character = player.Character
	local part = character and character:FindFirstChild("HumanoidRootPart")
	return if part and part:IsA("BasePart") then part else nil
end

local function buildPads(): { BasePart }
	local pads: { BasePart } = {}
	local padFolder = workspace:FindFirstChild("BuildPads")
	if padFolder then
		for _, pad in padFolder:GetChildren() do
			if pad:IsA("BasePart") then
				table.insert(pads, pad)
			end
		end
	end
	return pads
end

-- The empty road pad nearest the knight (or nearest the spawn while dead).
local function nearestEmptyFieldPad(): Vector3?
	local from = rootPart()
	local origin = if from then from.Position else point(MapLayout.PLAYER_SPAWN)
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, pad in buildPads() do
		if State.string(pad, "PadKind", "") == "field" and State.string(pad, "Built", "") == "" then
			local distance = (pad.Position - origin).Magnitude
			if distance < bestDistance then
				bestDistance = distance
				best = pad.Position
			end
		end
	end
	return best
end

-- The best thing in the shop a knight could buy now: the dearest weapon they
-- lack, else the next armour.
local function affordable(wave: number, gold: number): (string?, number)
	local unlocked = math.max(wave, 1)
	local owned = `,{State.string(player, StateNames.OWNED_WEAPONS, "")},`
	local name: string? = nil
	local price = 0
	for _, weapon in Weapons do
		if
			weapon.unlockWave <= unlocked
			and weapon.price > price
			and weapon.price <= gold
			and not string.find(owned, `,{weapon.id},`, 1, true)
		then
			name = weapon.name
			price = weapon.price
		end
	end
	if not name then
		local nextTier = State.number(player, StateNames.ARMOR_TIER, 0) + 1
		for _, armor in Armor do
			if armor.tier == nextTier and armor.unlockWave <= unlocked and armor.price <= gold then
				return armor.name, armor.price
			end
		end
	end
	return name, price
end

local function openShop(): string
	local key = InputWords.shopKey(Input.kind())
	return if key == "" then "Open the SHOP" else `Open the SHOP ({key})`
end

-- The text for a lesson, worded for the current device.
local function objectiveFor(step: Tutorial.Step): Objective
	local wave = stateNumber(StateNames.WAVE, 0)
	if step == "sally" then
		return {
			title = "Defend Princess Elara!",
			body = "Follow the gold beam out to the fight.",
			target = point(MapLayout.SALLY_PORT_INSIDE),
		}
	elseif step == "build" then
		return {
			title = "Lay a trap",
			body = `Follow the beam to the gold pad and {InputWords.interact(Input.kind())}. Spikes slow the horde.`,
			target = nearestEmptyFieldPad(),
		}
	elseif step == "meet" then
		-- A respawn can put a knight back inside. Never point through the gate.
		local root = rootPart()
		if root and root.Position.Z >= MapLayout.WALL.minZ then
			return objectiveFor("sally")
		elseif phase() == Phases.WAVE then
			return { title = "Here they come!", body = "Meet them at the far end of the bridge.", target = BRIDGE_FAR }
		end
		return { title = "Hold the bridge", body = "They come this way. Get ready!", target = BRIDGE_END }
	elseif step == "swing" then
		return {
			title = `{word(SWING)} to keep swinging!`,
			body = "Every third hit in a row is a big FINISHER.",
		}
	elseif step == "dodge" then
		return {
			title = `{word(DODGE)} to dodge!`,
			body = "Roll as a foe swings, or off marked ground. Then hit back harder!",
		}
	elseif step == "fury" then
		return {
			title = "Raven's Fury is ready!",
			body = `{word(FURY)} to blast every foe around you.`,
		}
	elseif step == "arm" then
		local name, price = affordable(wave, State.number(player, StateNames.GOLD, 0))
		return {
			title = "Arm yourself",
			body = if name
				then `{openShop()}: you can afford the {name} ({price} gold).`
				else `{openShop()} and buy something stronger.`,
		}
	elseif step == "hire" then
		return {
			title = "Hire a soldier",
			body = `{openShop()}, then SOLDIERS. They fight beside you.`,
		}
	end
	return {
		title = "Ready? Start early!",
		body = `{word(EARLY)} to call the wave now for extra gold.`,
	}
end

local function queueTip(id: string, tip: Tip)
	if tipsShown[id] then
		return
	end
	tipsShown[id] = true
	table.insert(tipQueue, tip)
end

-- Points the beam and marker at a world position, or hides them.
local function setTarget(target: Vector3?)
	local attachment = rootAttachment
	if target and attachment and attachment.Parent then
		targetPart.Position = target
		beam.Attachment0 = attachment
		beam.Enabled = true
		marker.Enabled = true
	elseif target then
		targetPart.Position = target
		beam.Enabled = false
		marker.Enabled = true
	else
		beam.Enabled = false
		marker.Enabled = false
	end
end

-- Where the card rests, and where it hides. BoonController keeps clear of it.
local function cardPlace(hidden: boolean): UDim2
	return UDim2.new(0, if hidden then -CARD_WIDTH - 40 else CARD_X, 0.3, 0)
end

local function showCard(objective: Objective, done: boolean, step: Tutorial.Step?)
	-- A done lesson keeps the words it was done with.
	if not (done and cardVisible) and (titleLabel.Text ~= objective.title or bodyLabel.Text ~= objective.body) then
		titleLabel.Text = objective.title
		bodyLabel.Text = objective.body
		if cardVisible then
			Ui.pulse(card, 0.05)
		end
	end
	skipButton.Visible = step ~= nil and not done
	if done and not check.Visible then
		check.Visible = true
		Ui.pulse(check, 0.6)
	elseif not done then
		check.Visible = false
	end
	if not cardVisible then
		cardVisible = true
		card.Visible = true
		card.Position = cardPlace(true)
		Ui.tween(card, Theme.Tween.slide, { Position = cardPlace(false) })
	end
	HudController.coverOaths(true)
	setTarget(if done then nil else objective.target)
end

local function hideCard()
	setTarget(nil)
	if cardVisible then
		cardVisible = false
		HudController.coverOaths(false)
		local tween = Ui.tween(card, Theme.Tween.normal, { Position = cardPlace(true) })
		tween.Completed:Once(function()
			if not cardVisible then
				card.Visible = false
			end
		end)
	end
end

-- Checks the contextual tips that depend on run state.
local function checkTips()
	local currentPhase = phase()
	local gate = stateNumber(StateNames.GATE_HEALTH, 1)
	local gateMax = stateNumber(StateNames.GATE_MAX_HEALTH, 1)
	if currentPhase == Phases.PREPARE and gateMax > 0 and gate / gateMax < 0.5 then
		queueTip("gate", {
			urgent = true,
			objective = {
				title = "The gate is damaged!",
				body = `{capitalise(InputWords.interact(Input.kind()))} at the gate to repair it.`,
				target = point(MapLayout.GATE_INSIDE, 3),
			},
		})
	end
	local princess = stateNumber(StateNames.PRINCESS_HEALTH, 1)
	local princessMax = stateNumber(StateNames.PRINCESS_MAX_HEALTH, 1)
	if currentPhase == Phases.WAVE and princessMax > 0 and princess / princessMax < 0.5 then
		queueTip("princess", {
			urgent = true,
			objective = {
				title = "Protect the Princess!",
				body = "Invaders are attacking Princess Elara. Hurry back and fight them off!",
				target = point(MapLayout.PRINCESS, 3),
			},
		})
	end
end

-- Looks at the invaders around the knight: whether one is near, and whether one
-- close by is winding up a blow.
local function senseFoes(wave: number): boolean
	local root = rootPart()
	local invaders = workspace:FindFirstChild("Invaders")
	if not root or not invaders then
		return false
	end
	local near = false
	local serverNow = workspace:GetServerTimeNow()
	for _, invader in invaders:GetChildren() do
		local body = invader:FindFirstChild("HumanoidRootPart")
		if body and body:IsA("BasePart") then
			local distance = (body.Position - root.Position).Magnitude
			near = near or distance <= FOE_NEAR
			if wave >= 2 and distance <= WINDUP_NEAR and State.number(invader, "Windup", 0) > serverNow then
				dangerUntil = os.clock() + DANGER_SECONDS
			end
		end
	end
	return near
end

-- Tells the lessons what the knight has done, as far as the replicated state shows.
local function noticeDeeds(now: number, currentPhase: string, foeNear: boolean)
	local root = rootPart()
	local fighting = currentPhase == Phases.WAVE and foeNear
	if fighting or (root and root.Position.Z < MapLayout.WALL.minZ) then
		Tutorial.did(lessons, "sally", now)
	end
	if fighting then
		Tutorial.did(lessons, "meet", now)
	end
	if State.number(player, StateNames.KILLS, 0) >= SWING_KILLS then
		Tutorial.did(lessons, "swing", now)
	end
	if State.number(player, StateNames.DODGE_READY_AT, 0) > workspace:GetServerTimeNow() then
		Tutorial.did(lessons, "dodge", now)
	end
	local valour = State.number(player, StateNames.VALOUR, 0)
	if lastValour >= CombatConfig.VALOUR_MAX and valour < lastValour and currentPhase == Phases.WAVE then
		Tutorial.did(lessons, "fury", now)
	end
	lastValour = valour
	if
		State.number(player, StateNames.ARMOR_TIER, 0) > 0
		or string.find(State.string(player, StateNames.OWNED_WEAPONS, ""), ",", 1, true)
	then
		Tutorial.did(lessons, "arm", now)
	end
	-- The break ended with time left: every knight asked for it.
	if lastPhase == Phases.PREPARE and currentPhase == Phases.WAVE and lastSecondsLeft > 2 then
		Tutorial.did(lessons, "early", now)
	end
	lastPhase = currentPhase
end

-- One update: move the lessons on, pick what the card shows, aim the beam.
local function tick()
	local now = os.clock()
	local currentPhase = phase()
	local wave = stateNumber(StateNames.WAVE, 0)
	local gold = State.number(player, StateNames.GOLD, 0)
	local foeNear = senseFoes(wave)
	local panelOpen = Modal.any()

	checkTips()
	if Tutorial.isVeteran(State.number(player, StateNames.BEST_WAVE, 0), wave) then
		Tutorial.finish(lessons)
	end
	noticeDeeds(now, currentPhase, foeNear)
	lastSecondsLeft = math.max(0, stateNumber(StateNames.PHASE_ENDS_AT, 0) - workspace:GetServerTimeNow())
	local step, done = Tutorial.update(lessons, {
		phase = currentPhase,
		wave = wave,
		secondsLeft = lastSecondsLeft,
		panelOpen = panelOpen,
		foeNear = foeNear,
		danger = now < dangerUntil,
		valourFull = State.number(player, StateNames.VALOUR, 0) >= CombatConfig.VALOUR_MAX,
		gold = gold,
		padFree = nearestEmptyFieldPad() ~= nil,
		canArm = affordable(wave, gold) ~= nil,
	}, now)
	local glow = (step == "arm" or step == "hire") and not done
	if glow ~= shopGlows then
		shopGlows = glow
		ShopController.highlight(glow)
	end

	-- Tips take the card for a few seconds, then the lesson comes back.
	if currentTip and now >= tipEndsAt then
		currentTip = nil
	end
	if not currentTip and not panelOpen then
		for i, tip in tipQueue do
			if tip.urgent or not step then
				table.remove(tipQueue, i)
				if tip.stillTrue == nil or tip.stillTrue() then
					currentTip = tip
					tipEndsAt = now + TIP_SECONDS
				end
				break
			end
		end
	end

	local tip = currentTip
	if tip and not panelOpen then
		showCard(tip.objective, false, nil)
	elseif step and not panelOpen then
		showCard(objectiveFor(step), done, step)
	else
		hideCard()
	end
end

-- Puts an attachment in the knight's HumanoidRootPart for the beam to start at.
local function onCharacter(character: Model)
	local part = character:WaitForChild("HumanoidRootPart", 10)
	if not part or not part:IsA("BasePart") or character ~= player.Character then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "TutorialBeamStart"
	attachment.Parent = part
	rootAttachment = attachment
end

local function buildCard(root: Frame)
	card = Instance.new("Frame")
	card.Name = "TutorialCard"
	card.Size = UDim2.fromOffset(CARD_WIDTH, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Position = cardPlace(true)
	card.BackgroundColor3 = Colors.white
	card.BackgroundTransparency = 0.19
	card.BorderSizePixel = 0
	card.Visible = false
	Ui.gradient(card, Colors.wood, Colors.woodEdge)
	Ui.corner(card, 3)
	Ui.stroke(card, Colors.goldDark, 1)
	card.Parent = root

	-- The text stacks in an inner frame so the check mark can sit outside the
	-- list layout, in the card's top-right corner.
	content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	Ui.padding(content, 16, 12)
	local layout = Ui.list(content, Enum.FillDirection.Vertical, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	content.Parent = card

	titleLabel = Ui.label(content, "", 26, Fonts.title, Colors.goldLight)
	titleLabel.LayoutOrder = 2
	titleLabel.Size = UDim2.new(1, -30, 0, 0)
	titleLabel.AutomaticSize = Enum.AutomaticSize.Y
	titleLabel.TextStrokeTransparency = 1
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left

	bodyLabel = Ui.label(content, "", 19, Fonts.body, Colors.parchment)
	bodyLabel.LayoutOrder = 3
	bodyLabel.Size = UDim2.fromScale(1, 0)
	bodyLabel.AutomaticSize = Enum.AutomaticSize.Y
	bodyLabel.TextStrokeTransparency = 1
	bodyLabel.TextXAlignment = Enum.TextXAlignment.Left

	skipButton = Instance.new("TextButton")
	skipButton.LayoutOrder = 4
	skipButton.BackgroundTransparency = 1
	skipButton.FontFace = Fonts.body
	skipButton.TextColor3 = Colors.gold
	skipPadding = Instance.new("UIPadding")
	skipPadding.Parent = skipButton

	check = Ui.label(card, "✓", 34, Fonts.heavy, Colors.white)
	check.Name = "Check"
	check.Size = UDim2.fromOffset(48, 48)
	check.AnchorPoint = Vector2.new(0.5, 0.5)
	check.Position = UDim2.new(1, -8, 0, 8)
	check.BackgroundTransparency = 0
	check.BackgroundColor3 = Colors.green
	check.TextStrokeTransparency = 0.4
	check.Visible = false
	check.ZIndex = 2
	Ui.round(check)
	Ui.stroke(check, Colors.goldLight, 3)
end

local function buildPointer()
	targetPart = Instance.new("Part")
	targetPart.Name = "TutorialTarget"
	targetPart.Anchored = true
	targetPart.CanCollide = false
	targetPart.CanQuery = false
	targetPart.CanTouch = false
	targetPart.Transparency = 1
	targetPart.Size = Vector3.new(1, 1, 1)
	targetPart.Position = Vector3.new(0, -500, 0)

	targetAttachment = Instance.new("Attachment")
	targetAttachment.Parent = targetPart

	beam = Instance.new("Beam")
	beam.Attachment1 = targetAttachment
	beam.Color = ColorSequence.new(Colors.goldLight, Colors.gold)
	beam.Transparency = NumberSequence.new(0.7, 0.28)
	beam.LightEmission = 0.16
	beam.LightInfluence = 0
	beam.FaceCamera = true
	beam.Width0 = 0.07
	beam.Width1 = 0.18
	beam.Enabled = false
	beam.Parent = targetPart

	marker = Instance.new("BillboardGui")
	marker.Name = "Marker"
	marker.AlwaysOnTop = true
	marker.Size = UDim2.fromOffset(90, 90)
	marker.StudsOffset = Vector3.new(0, MARKER_HEIGHT, 0)
	marker.LightInfluence = 0
	marker.Enabled = false
	marker.Adornee = targetPart
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(44, 44)
	ring.BackgroundColor3 = Colors.wood
	ring.BackgroundTransparency = 0.2
	Ui.round(ring)
	Ui.stroke(ring, Colors.goldLight, 2)
	ring.Parent = marker
	local arrow = Ui.label(ring, "▼", 26, Fonts.heavy, Colors.goldLight)
	arrow.Size = UDim2.fromScale(1, 1)
	arrow.TextStrokeTransparency = 0.3
	marker.Parent = targetPart

	-- Bob the marker up and down forever.
	TweenService:Create(
		marker,
		TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ StudsOffset = Vector3.new(0, MARKER_HEIGHT + 1.5, 0) }
	):Play()

	targetPart.Parent = workspace
end

function TutorialController.Init()
	local _, root, screenScale = Ui.screen("Tutorial", 6, false)
	uiScale = screenScale
	buildCard(root)
	buildPointer()
end

-- Text stays readable on a small screen; on touch the Skip button is a corner of
-- the card rather than a line of its own, which would be too tall. Its word then
-- stands beside the title, clear of the text below.
local function layoutCard()
	local scale = math.max(uiScale.Scale, 0.01)
	local small = math.ceil(MIN_TEXT_PX / scale)
	local touch = Input.isTouch()
	local corner = Ui.touchHeight(uiScale, 24)
	bodyLabel.TextSize = math.max(19, small)
	titleLabel.TextSize = math.max(26, small + 3)
	titleLabel.Size = UDim2.new(1, if touch then 16 - corner else -30, 0, 0)
	skipButton.TextSize = math.max(16, small)
	skipButton.Text = if Input.kind() == "KeyboardAndMouse"
		then "Hold Alt for cursor  ·  Skip tutorial"
		else (if touch then "Skip" else "Skip tutorial")
	skipButton.TextXAlignment = if touch then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right
	skipButton.TextYAlignment = if touch then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	skipPadding.PaddingTop = UDim.new(0, if touch then 14 else 0)
	skipButton.AnchorPoint = if touch then Vector2.new(1, 0) else Vector2.zero
	skipButton.Position = UDim2.fromScale(if touch then 1 else 0, 0)
	skipButton.Size = if touch then UDim2.fromOffset(corner, corner) else UDim2.new(1, 0, 0, 24)
	skipButton.Parent = if touch then card else content
end

function TutorialController.Start()
	skipButton.Activated:Connect(function()
		Tutorial.finish(lessons)
	end)
	Input.onChanged(layoutCard)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(layoutCard)
	layoutCard()

	Remotes.Notify.OnClientEvent:Connect(function(kind: unknown, text: unknown)
		if typeof(text) ~= "string" then
			return
		end
		if kind == StateNames.Notify.ALERT and string.find(text, "Ladder", 1, true) then
			queueTip("ladder", {
				urgent = true,
				objective = {
					title = "Ladders! Guard the side walls",
					body = "Invaders are climbing the side walls. Go up and knock them down!",
				},
			})
		elseif kind == StateNames.Notify.TOAST and string.find(text, " built!", 1, true) then
			-- DefenseService says this only to the knight who built.
			Tutorial.did(lessons, "build", os.clock())
		end
	end)
	Remotes.HitFeedback.OnClientEvent:Connect(function(_, _, kind: unknown)
		if kind == "finisher" then
			Tutorial.did(lessons, "swing", os.clock())
		end
	end)
	Remotes.Telegraph.OnClientEvent:Connect(function(position: unknown, radius: unknown, seconds: unknown)
		local root = rootPart()
		if
			root
			and typeof(position) == "Vector3"
			and typeof(radius) == "number"
			and typeof(seconds) == "number"
			and (position - root.Position).Magnitude <= radius + WINDUP_NEAR
		then
			dangerUntil = math.max(dangerUntil, os.clock() + math.max(seconds, DANGER_SECONDS))
		end
	end)

	player.CharacterAdded:Connect(function(character)
		task.spawn(onCharacter, character)
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	task.spawn(function()
		local gameState = State.waitForFolder()
		folder = gameState
		lessons = Tutorial.new(State.number(gameState, StateNames.WAVE, 0))

		-- The knight hired a soldier: there is one more while their shop is open.
		local troops = State.number(gameState, StateNames.MELEE_TROOPS, 0)
		State.watch(gameState, { StateNames.MELEE_TROOPS }, function()
			local before = troops
			troops = State.number(gameState, StateNames.MELEE_TROOPS, 0)
			if troops > before and ShopController.isOpen() then
				Tutorial.did(lessons, "hire", os.clock())
			end
		end)

		-- A weapon that unlocks this wave gets a tip.
		State.watch(gameState, { StateNames.WAVE }, function()
			local wave = math.floor(State.number(gameState, StateNames.WAVE, 0))
			local catalogue = {}
			local prices: { [string]: number } = {}
			for _, weapon in Weapons do
				table.insert(catalogue, { name = weapon.name, unlockWave = weapon.unlockWave })
				prices[weapon.name] = weapon.price
			end
			local names = ShopRules.unlockedAt(catalogue, wave)
			if #names > 0 then
				local offers: { string } = {}
				for _, name in names do
					table.insert(offers, `{name} ({prices[name]} gold)`)
				end
				queueTip(`weapon{wave}`, {
					urgent = false,
					objective = {
						title = "New weapon!",
						body = `In the SHOP now: {table.concat(offers, " and ")}. Save your gold for it!`,
					},
					stillTrue = function()
						local owned = `,{State.string(player, StateNames.OWNED_WEAPONS, "")},`
						for _, weapon in Weapons do
							if table.find(names, weapon.name) and not string.find(owned, `,{weapon.id},`, 1, true) then
								return true
							end
						end
						return false
					end,
				})
			end
		end)

		while true do
			tick()
			task.wait(TICK_SECONDS)
		end
	end)
end

return TutorialController
