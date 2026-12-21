--!strict
-- A guided first game, client-only and remembered for the session. One
-- objective at a time shows on a dark card at the left; a gold beam from
-- the knight to a bobbing marker points at where to go. Steps: go out the
-- sally port, swing at invaders in wave 1, build on a wall pad, hire a
-- soldier. Between going out and the wave, the card says to wait at the bridge. Contextual tips (new weapon, damaged gate, ladders, princess in
-- danger) show once each when they apply, also for knights who joined after
-- wave 3 (who skip the steps).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local MapLayout = require(Shared.config.MapLayout)
local Weapons = require(Shared.config.Weapons)
local Tutorial = require(Shared.logic.Tutorial)
local InputWords = require(Shared.logic.InputWords)
local ShopRules = require(Shared.logic.ShopRules)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)
local Input = require(script.Parent.Parent.ui.Input)
local ShopController = require(script.Parent.ShopController)

local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Phases = StateNames.Phases

local CHECK_SECONDS = 1.6 -- how long the check mark shows before the next step
local TIP_SECONDS = 8
local TICK_SECONDS = 0.25
local CARD_WIDTH = 325
local CARD_X = 16
local MARKER_HEIGHT = 6
-- Where a new knight waits for wave 1: the castle end of the bridge.
local BRIDGE_END = Vector3.new(0, MapLayout.BRIDGE_DECK_Y + 1, MapLayout.BRIDGE.maxZ + 4)

type Objective = { title: string, body: string, target: Vector3? }

local TutorialController = {}

local player = State.player

-- Built in Init
local uiScale: UIScale
local card: Frame
local titleLabel: TextLabel
local bodyLabel: TextLabel
local check: TextLabel
local skipButton: TextButton
local targetPart: Part
local targetAttachment: Attachment
local beam: Beam
local marker: BillboardGui

-- Progress
local folder: Instance? = nil
local stepIndex = 1 -- index into Tutorial.STEPS; past the end = steps finished
local stepShown = false
local stepDoneAt: number? = nil -- os.clock() when the shown step was completed
local lastDoneWave = 0
local killsAtShow = 0
local shopOpenedDuringStep = false
local tipsShown: { [string]: boolean } = {}
local tipQueue: { Objective } = {}
local tipEndsAt = 0
local currentTip: Objective? = nil
local cardVisible = false
local rootAttachment: Attachment? = nil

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

local function stepsFinished(): boolean
	return stepIndex > #Tutorial.STEPS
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

local function anyPadBuilt(): boolean
	for _, pad in buildPads() do
		if State.string(pad, "Built", "") ~= "" then
			return true
		end
	end
	return false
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

-- The objective text for a step, worded for the current device.
local function objectiveFor(step: Tutorial.Step): Objective
	local kind = Input.kind()
	if step == "sally" then
		return {
			title = "Defend Princess Elara!",
			body = "The Black Banner is coming. Follow the gold beam out of the SALLY PORT, the small door in the wall.",
			target = point(MapLayout.SALLY_PORT_INSIDE),
		}
	elseif step == "swing" then
		return {
			title = `{InputWords.attack(kind)} to swing your sword!`,
			body = "Strike the invaders before they reach the gate.",
		}
	elseif step == "build" then
		return {
			title = "Build a defence",
			body = `Follow the beam to a gold-marked pad on the road and {InputWords.interact(kind)} to lay Caltrops. They slow and wound invaders.`,
			target = nearestEmptyFieldPad(),
		}
	end
	return {
		title = "Hire soldiers",
		body = "Open the SHOP and hire a Militia Spearman. Soldiers follow you and fight beside you.",
	}
end

-- Whether the shown step's goal is met.
local function stepComplete(step: Tutorial.Step): boolean
	if Tutorial.endsWithPhase(step, phase()) then
		return true
	end
	if step == "sally" then
		local part = rootPart()
		return part ~= nil and part.Position.Z < MapLayout.WALL.minZ
	elseif step == "swing" then
		return State.number(player, StateNames.KILLS, 0) > killsAtShow
	elseif step == "build" then
		return anyPadBuilt()
	end
	return shopOpenedDuringStep
end

local function queueTip(id: string, tip: Objective)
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

local function showCard(objective: Objective, done: boolean, isStep: boolean)
	if titleLabel.Text ~= objective.title or bodyLabel.Text ~= objective.body then
		titleLabel.Text = objective.title
		bodyLabel.Text = objective.body
		if cardVisible then
			Ui.pulse(card, 0.05)
		end
	end
	skipButton.Visible = isStep
	if done and not check.Visible then
		check.Visible = true
		Ui.pulse(check, 0.6)
	elseif not done then
		check.Visible = false
	end
	if not cardVisible then
		cardVisible = true
		card.Visible = true
		card.Position = UDim2.new(0, -CARD_WIDTH - 40, 0.3, 0)
		Ui.tween(card, Theme.Tween.slide, { Position = UDim2.new(0, CARD_X, 0.3, 0) })
	end
	setTarget(if done then nil else objective.target)
end

local function hideCard()
	setTarget(nil)
	if cardVisible then
		cardVisible = false
		local tween = Ui.tween(card, Theme.Tween.normal, { Position = UDim2.new(0, -CARD_WIDTH - 40, 0.3, 0) })
		tween.Completed:Once(function()
			if not cardVisible then
				card.Visible = false
			end
		end)
	end
end

local function finishSteps()
	stepIndex = #Tutorial.STEPS + 1
	stepShown = false
	stepDoneAt = nil
	ShopController.highlight(false)
end

-- Checks the contextual tips that depend on run state.
local function checkTips()
	local currentPhase = phase()
	local gate = stateNumber(StateNames.GATE_HEALTH, 1)
	local gateMax = stateNumber(StateNames.GATE_MAX_HEALTH, 1)
	if currentPhase == Phases.PREPARE and gateMax > 0 and gate / gateMax < 0.5 then
		queueTip("gate", {
			title = "The gate is damaged!",
			body = `{capitalise(InputWords.interact(Input.kind()))} at the gate to repair it.`,
			target = point(MapLayout.GATE_INSIDE, 3),
		})
	end
	local princess = stateNumber(StateNames.PRINCESS_HEALTH, 1)
	local princessMax = stateNumber(StateNames.PRINCESS_MAX_HEALTH, 1)
	if currentPhase == Phases.WAVE and princessMax > 0 and princess / princessMax < 0.5 then
		queueTip("princess", {
			title = "Protect the Princess!",
			body = "Invaders are attacking Princess Elara. Hurry back and fight them off!",
			target = point(MapLayout.PRINCESS, 3),
		})
	end
end

-- One update: advance the steps, pick what the card shows, aim the beam.
local function tick()
	local now = os.clock()
	local currentPhase = phase()
	local wave = stateNumber(StateNames.WAVE, 0)

	checkTips()

	-- Main steps
	local stepObjective: Objective? = nil
	if not stepsFinished() then
		local step = Tutorial.STEPS[stepIndex]
		if stepDoneAt then
			if now - stepDoneAt >= CHECK_SECONDS then
				ShopController.highlight(false)
				stepIndex += 1
				stepShown = false
				stepDoneAt = nil
				lastDoneWave = wave
			else
				stepObjective = objectiveFor(step)
			end
		elseif stepShown then
			if stepComplete(step) then
				stepDoneAt = now
			end
			stepObjective = objectiveFor(step)
		elseif Tutorial.canShow(step, currentPhase, wave, lastDoneWave) then
			stepShown = true
			killsAtShow = State.number(player, StateNames.KILLS, 0)
			shopOpenedDuringStep = false
			ShopController.highlight(step == "hire")
			stepObjective = objectiveFor(step)
		end
	end

	-- Between going out and wave 1, keep the card up and point at the bridge.
	if not stepObjective and not stepsFinished() and Tutorial.STEPS[stepIndex] == "swing" then
		local wait: Objective = {
			title = "Wait at the bridge",
			body = "The invaders cross the bridge when the wave starts. Stand on this side and get ready!",
			target = BRIDGE_END,
		}
		-- A respawn or an early spawn outside the walls can advance the
		-- lesson before the player is actually out. Never point through the gate.
		local root = rootPart()
		stepObjective = if root and root.Position.Z >= MapLayout.WALL.minZ then objectiveFor("sally") else wait
	end

	-- Tips take the card for a few seconds, then the step comes back.
	if currentTip and now >= tipEndsAt then
		currentTip = nil
	end
	if not currentTip and #tipQueue > 0 then
		currentTip = table.remove(tipQueue, 1)
		tipEndsAt = now + TIP_SECONDS
	end

	local tip = currentTip
	if tip then
		showCard(tip, false, false)
	elseif stepObjective then
		showCard(stepObjective, stepDoneAt ~= nil, true)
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
	card.Position = UDim2.new(0, -CARD_WIDTH - 40, 0.3, 0)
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
	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	Ui.padding(content, 16, 12)
	local layout = Ui.list(content, Enum.FillDirection.Vertical, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	content.Parent = card

	local heading = Ui.label(content, "OBJECTIVE", 16, Fonts.heavy, Colors.gold)
	heading.LayoutOrder = 1
	heading.TextStrokeTransparency = 1
	heading.TextXAlignment = Enum.TextXAlignment.Left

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
	skipButton.Text = "Skip tutorial"
	skipButton.TextSize = 16
	skipButton.FontFace = Fonts.body
	skipButton.TextColor3 = Colors.gold
	skipButton.TextXAlignment = Enum.TextXAlignment.Right
	skipButton.Size = UDim2.new(1, 0, 0, 24)
	skipButton.Parent = content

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

function TutorialController.Start()
	skipButton.Activated:Connect(finishSteps)
	local function sizeSkip()
		skipButton.Text = if Input.kind() == "KeyboardAndMouse"
			then "Hold Alt for cursor  ·  Skip tutorial"
			else "Skip tutorial"
		skipButton.Size = UDim2.new(1, 0, 0, Ui.touchHeight(uiScale, 24))
	end
	Input.onChanged(sizeSkip)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(sizeSkip)
	sizeSkip()

	ShopController.onOpened(function()
		if stepShown and Tutorial.STEPS[stepIndex] == "hire" then
			shopOpenedDuringStep = true
		end
	end)

	Remotes.Notify.OnClientEvent:Connect(function(kind: unknown, text: unknown)
		if kind == StateNames.Notify.ALERT and typeof(text) == "string" and string.find(text, "Ladder", 1, true) then
			queueTip("ladder", {
				title = "Ladders! Guard the side walls",
				body = "Invaders are climbing the side walls. Go up and knock them down!",
			})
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
		if Tutorial.skipsSteps(State.number(gameState, StateNames.WAVE, 0)) then
			finishSteps()
		end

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
					title = "New weapon!",
					body = `In the SHOP now: {table.concat(offers, " and ")}. Save your gold for it!`,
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
