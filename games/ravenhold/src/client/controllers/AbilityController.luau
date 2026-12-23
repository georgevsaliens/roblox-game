--!strict
-- Dodging, Raven's Fury and the kill streak, as the knight uses and sees them.
--
-- Dodge (Q, L2 or the DODGE button) rolls the way the knight is moving, or
-- facing when still. The roll starts here at once and is asked of the server,
-- which decides whether blows miss. It is a push along the ground, so walls and
-- the gate stop it; only bodies are let through, so a surrounded knight can
-- roll out of a crowd. The tumble is posed on the joints of the R15 body, which
-- the fitted costume follows; the server marks each roll on the character
-- (AbilityService), so this shows the other knights' rolls too.
--
-- Raven's Fury (R, D-pad up or the FURY button) spends a full Valour meter.
--
-- With a mouse or gamepad the meters sit bottom right. On a touch screen round
-- buttons beside the jump button show the same, with one to hold for attacking.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CollisionGroups = require(Shared.config.CollisionGroups)
local CombatConfig = require(Shared.config.Combat)
local Combo = require(Shared.logic.Combo)
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)

local Input = require(script.Parent.Parent.ui.Input)
local State = require(script.Parent.Parent.ui.State)
local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)

local AimController = require(script.Parent.AimController)
local EffectsController = require(script.Parent.EffectsController)
local WeaponController = require(script.Parent.WeaponController)

local Colors = Theme.Colors
local Fonts = Theme.Fonts

local KEYS = {
	dodge = { codes = { Enum.KeyCode.Q, Enum.KeyCode.ButtonL2 }, keyboard = "Q", gamepad = "L2" },
	fury = { codes = { Enum.KeyCode.R, Enum.KeyCode.DPadUp }, keyboard = "R", gamepad = "D-PAD UP" },
}

local PUSH = 4000 -- how hard a roll pushes, in studs per second squared
local SLOWDOWN = 0.55 -- share of its speed a roll has lost by its end
local BACKWARD = math.rad(100) -- rolling this far from the facing, a knight goes over backward
-- How the body curls up, as turns of its joints about the X axis.
local TUCK: { [string]: number } = {
	Waist = math.rad(-35),
	Neck = math.rad(-30),
	LeftHip = math.rad(100),
	RightHip = math.rad(100),
	LeftKnee = math.rad(-110),
	RightKnee = math.rad(-110),
}

local FURY_REMINDER = 1.4 -- seconds between pulses while Fury waits to be used
local STREAK_SHOWN_FROM = 3 -- kills
-- Streak colours, from no tier to the highest.
local TIER_COLORS = {
	Colors.parchment,
	Colors.goldLight,
	Color3.fromRGB(255, 190, 80),
	Color3.fromRGB(255, 140, 60),
	Color3.fromRGB(255, 90, 70),
}

type Roll = {
	root: BasePart,
	animator: Animator?,
	direction: Vector3, -- along the ground
	started: number,
	joints: { [string]: Motor6D | AnimationConstraint },
	push: LinearVelocity?, -- the local knight's only
	groups: { [BasePart]: string }?, -- collision groups to give back
}

local AbilityController = {}

local player = Players.LocalPlayer
local rolls: { [Model]: Roll } = {}
local dodgeReadyAt = 0 -- workspace:GetServerTimeNow()
local furyAskedAt = 0
local remindedAt = 0

-- Built in Init
local context: InputContext
local meters: Frame
local dodgeFill: Frame
local dodgeLabel: TextLabel
local furyFill: Frame
local furyLabel: TextLabel
local touchGui: ScreenGui
local attackButton: TextButton
local dodgeButton: TextButton
local furyButton: TextButton
local streakPanel: Frame
local streakCount: TextLabel
local streakName: TextLabel
local streakFill: Frame
local folder: Instance? = nil

-- The roll ---------------------------------------------------------------------

local function endRoll(character: Model, roll: Roll)
	rolls[character] = nil
	for _, joint in roll.joints do
		joint.Transform = CFrame.identity
	end
	if roll.push then
		local attachment = roll.push.Attachment0
		roll.push:Destroy()
		if attachment then
			attachment:Destroy()
		end
	end
	for part, group in roll.groups or {} do
		part.CollisionGroup = group
	end
end

-- Starts showing a roll, and for the local knight (`moves`) makes it.
local function startRoll(character: Model, direction: Vector3, moves: boolean)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid then
		return
	end
	local old = rolls[character]
	if old then
		endRoll(character, old)
	end
	local roll: Roll = {
		root = root,
		animator = humanoid:FindFirstChildOfClass("Animator"),
		direction = direction,
		started = os.clock(),
		joints = {},
		push = nil,
		groups = nil,
	}
	local groups: { [BasePart]: string } = {}
	for _, item in character:GetDescendants() do
		if item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			if item.Name == "Root" or TUCK[item.Name] then
				roll.joints[item.Name] = item
			end
		elseif moves and item:IsA("BasePart") then
			groups[item] = item.CollisionGroup
			item.CollisionGroup = CollisionGroups.DEBRIS
		end
	end
	if moves then
		roll.groups = groups
		local attachment = Instance.new("Attachment")
		attachment.Name = "RollAttachment"
		attachment.Parent = root
		-- Only along the ground, so gravity and slopes still work, and with a
		-- limit, so whatever is solid still stops the knight.
		local push = Instance.new("LinearVelocity")
		push.Name = "Roll"
		push.Attachment0 = attachment
		push.RelativeTo = Enum.ActuatorRelativeTo.World
		push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		push.PrimaryTangentAxis = Vector3.xAxis
		push.SecondaryTangentAxis = Vector3.zAxis
		push.ForceLimitsEnabled = true
		push.ForceLimitMode = Enum.ForceLimitMode.Magnitude
		push.MaxForce = root.AssemblyMass * PUSH
		push.PlaneVelocity = Vector2.new(direction.X, direction.Z) * CombatConfig.DODGE_SPEED
		push.Parent = root
		roll.push = push
	end
	rolls[character] = roll
end

-- Curls the body up and turns it once head over heels toward the roll.
local function poseRoll(roll: Roll, progress: number)
	if roll.animator and roll.animator.EvaluationThrottled then
		return
	end
	local curl = math.clamp(math.min(progress / 0.15, (1 - progress) / 0.2), 0, 1)
	local toward = roll.root.CFrame:VectorToObjectSpace(roll.direction)
	local yaw = math.atan2(-toward.X, -toward.Z)
	local turn = -2 * math.pi * progress
	if math.abs(yaw) > BACKWARD then
		yaw -= math.sign(yaw) * math.pi
		turn = -turn
	end
	for name, joint in roll.joints do
		local pose = if name == "Root"
			then CFrame.new(0, -0.55 * roll.root.Size.Y * curl, 0) * CFrame.Angles(0, yaw * curl, 0) * CFrame.Angles(
				turn,
				0,
				0
			)
			else CFrame.Angles(TUCK[name], 0, 0)
		joint.Transform = joint.Transform:Lerp(pose, curl)
	end
end

-- After the animations are applied and before the physics step.
local function stepRolls()
	local now = os.clock()
	for character, roll in rolls do
		local progress = (now - roll.started) / CombatConfig.DODGE_SECONDS
		if progress >= 1 or not character:IsDescendantOf(workspace) then
			endRoll(character, roll)
		else
			if roll.push then
				local speed = CombatConfig.DODGE_SPEED * (1 - SLOWDOWN * progress * progress)
				roll.push.PlaneVelocity = Vector2.new(roll.direction.X, roll.direction.Z) * speed
			end
			poseRoll(roll, progress)
		end
	end
end

-- The local knight, if they are alive, on their feet and not using a panel.
local function ready(): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return nil, nil, nil
	end
	if
		humanoid.Health <= 0
		or humanoid.Sit
		or humanoid.PlatformStand
		or root.Anchored
		or AimController.panelOpen()
		or UserInputService:GetFocusedTextBox()
	then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- Rolls toward `wanted`, or where the knight is moving, or facing.
local function dodge(wanted: Vector3?)
	local character, humanoid, root = ready()
	local now = workspace:GetServerTimeNow()
	if not character or not humanoid or not root or now < dodgeReadyAt then
		return
	end
	local direction = root.CFrame.LookVector
	for _, choice in { humanoid.MoveDirection, wanted or Vector3.zero } do
		if Vector3.new(choice.X, 0, choice.Z).Magnitude > 0.1 then
			direction = choice
		end
	end
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	flat = flat.Unit
	-- The server's own time replaces this as soon as it answers.
	dodgeReadyAt = now + CombatConfig.DODGE_COOLDOWN
	Remotes.Dodge:FireServer(flat)
	WeaponController.pause(CombatConfig.DODGE_SECONDS)
	startRoll(character, flat, true)
	EffectsController.sound("swing", nil, 0.8, 0.65)
end

local function fighting(): boolean
	return folder ~= nil and State.string(folder, StateNames.PHASE, "") == StateNames.Phases.WAVE
end

local function fury()
	local character = ready()
	local now = os.clock()
	-- The server allows it only in a wave; D-pad up starts the wave in a break.
	if not character or not fighting() or now - furyAskedAt < 0.5 then
		return
	end
	if State.number(player, StateNames.VALOUR, 0) < CombatConfig.VALOUR_MAX then
		return
	end
	furyAskedAt = now
	Remotes.Fury:FireServer()
	WeaponController.flourish()
end

-- Shows the rolls of another knight's characters.
local joined: { [Player]: RBXScriptConnection } = {}
local rolling: { [Player]: RBXScriptConnection } = {} -- of their current character

local function watchPlayer(other: Player)
	if other == player then
		return
	end
	local function onCharacter(character: Model)
		if rolling[other] then
			rolling[other]:Disconnect()
		end
		rolling[other] = character:GetAttributeChangedSignal("RollAt"):Connect(function()
			local direction = character:GetAttribute("RollDirection")
			if typeof(direction) == "Vector3" and direction.Magnitude > 0.5 then
				startRoll(character, direction, false)
			end
		end)
	end
	joined[other] = other.CharacterAdded:Connect(onCharacter)
	if other.Character then
		onCharacter(other.Character)
	end
end

local function unwatchPlayer(other: Player)
	for _, connections in { joined, rolling } do
		if connections[other] then
			connections[other]:Disconnect()
			connections[other] = nil
		end
	end
end

-- The meters and buttons ---------------------------------------------------------

-- A dark bar with a fill and centred words.
local function meter(parent: Instance, size: UDim2, position: UDim2, textSize: number): (Frame, TextLabel)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(1, 1)
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = Colors.woodEdge
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	Ui.corner(frame, 2)
	Ui.stroke(frame, Colors.goldDark, 1)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Colors.royal
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	Ui.corner(fill, 2)
	Ui.gradient(fill, Colors.white, Color3.fromRGB(170, 170, 170))
	fill.Parent = frame
	local label = Ui.label(frame, "", textSize, Fonts.heavy, Colors.parchment)
	label.Size = UDim2.fromScale(1, 1)
	label.TextStrokeTransparency = 0.2
	label.ZIndex = 3
	frame.Parent = parent
	return fill, label
end

local function roundButton(text: string, textSize: number): TextButton
	local button = Ui.button(touchGui, text, textSize, "wood")
	button.AnchorPoint = Vector2.new(1, 1)
	button.BackgroundTransparency = 0.2
	local corner = button:FindFirstChildOfClass("UICorner")
	if corner then
		corner.CornerRadius = UDim.new(0.5, 0)
	end
	return button
end

local function buildStreak(root: Frame)
	streakPanel = Ui.box(root, UDim2.fromOffset(330, 104), UDim2.new(1, -16, 0, 60), Vector2.new(1, 0))
	streakPanel.Name = "Streak"
	streakPanel.Visible = false
	streakCount = Ui.label(streakPanel, "", 44, Fonts.heavy, Colors.parchment)
	streakCount.Size = UDim2.new(1, 0, 0, 52)
	streakCount.TextXAlignment = Enum.TextXAlignment.Right
	streakCount.TextStrokeTransparency = 0.2
	streakName = Ui.label(streakPanel, "", 20, Fonts.heavy, Colors.parchment)
	streakName.Size = UDim2.new(1, 0, 0, 24)
	streakName.Position = UDim2.fromOffset(0, 52)
	streakName.TextXAlignment = Enum.TextXAlignment.Right
	streakName.TextWrapped = false
	streakName.TextStrokeTransparency = 0.2
	local track = Ui.box(streakPanel, UDim2.fromOffset(130, 6), UDim2.new(1, 0, 0, 82), Vector2.new(1, 0))
	track.BackgroundTransparency = 0.3
	track.BackgroundColor3 = Colors.woodEdge
	track.BorderSizePixel = 0
	streakFill = Ui.box(track, UDim2.fromScale(1, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0))
	streakFill.BackgroundTransparency = 0
	streakFill.BorderSizePixel = 0
end

-- Places the touch buttons around Roblox's jump button, which is 70 pixels wide
-- on small screens and 120 on large ones: hold ATTACK left of it, DODGE above
-- it, FURY above ATTACK. All clear of the hotbar and of the SHOP button.
local function layoutTouch()
	local size = touchGui.AbsoluteSize
	local small = math.min(size.X, size.Y) <= 500
	local function place(button: TextButton, across: number, right: number, bottom: number)
		button.Size = UDim2.fromOffset(across, across)
		button.Position = UDim2.new(1, -right, 1, -bottom)
	end
	place(attackButton, if small then 64 else 96, if small then 140 else 186, if small then 75 else 90)
	place(dodgeButton, if small then 52 else 80, if small then 82 else 70, if small then 98 else 222)
	place(furyButton, if small then 52 else 80, if small then 146 else 194, if small then 147 else 194)
end

local function refreshValour()
	local valour = State.number(player, StateNames.VALOUR, 0)
	local share = math.clamp(valour / CombatConfig.VALOUR_MAX, 0, 1)
	local full = share >= 1
	Ui.tween(furyFill, Theme.Tween.bar, { Size = UDim2.fromScale(share, 1) })
	furyFill.BackgroundColor3 = if full then Colors.gold else Colors.royal
	local key = if Input.kind() == "Gamepad" then KEYS.fury.gamepad else KEYS.fury.keyboard
	furyLabel.Text = if full then `[{key}]  RAVEN'S FURY!` else "RAVEN'S FURY"
	furyButton.Text = if full then "FURY!" else `FURY\n{math.floor(share * 100)}%`
	Ui.styleButton(furyButton, if full then "gold" else "dim")
	if full and remindedAt == 0 then
		EffectsController.sound("hammer", nil, 0.8, 1.4)
	end
	-- The heartbeat pulses it from now on, until it is used.
	remindedAt = if full then math.max(remindedAt, 1) else 0
end

local function refreshStreak()
	local kills = math.floor(State.number(player, StateNames.STREAK, 0))
	local show = kills >= STREAK_SHOWN_FROM
	streakPanel.Visible = show
	if not show then
		return
	end
	local tier = Combo.streakTier(kills)
	local color = TIER_COLORS[math.min(tier + 1, #TIER_COLORS)]
	streakCount.Text = `{kills} KILLS`
	streakCount.TextSize = 34 + 4 * tier
	streakCount.TextColor3 = color
	streakName.Text = if tier > 0
		then `{CombatConfig.STREAKS[tier].name}  +{math.floor(CombatConfig.STREAKS[tier].gold * 100 + 0.5)}% gold`
		else "STREAK"
	streakName.TextColor3 = color
	streakFill.BackgroundColor3 = color
	Ui.pulse(streakCount, 0.1 + 0.04 * tier)
end

local dodgeWasReady = true

local function stepMeters()
	local now = workspace:GetServerTimeNow()
	local left = math.max(0, dodgeReadyAt - now)
	local isReady = left <= 0
	dodgeFill.Size = UDim2.fromScale(1 - math.clamp(left / CombatConfig.DODGE_COOLDOWN, 0, 1), 1)
	if isReady ~= dodgeWasReady then
		dodgeWasReady = isReady
		dodgeFill.BackgroundColor3 = if isReady then Colors.green else Colors.iron
		Ui.styleButton(dodgeButton, if isReady then "wood" else "dim")
		if isReady then
			Ui.pulse(dodgeButton, 0.1)
		end
	end
	if streakPanel.Visible then
		local streakLeft = State.number(player, StateNames.STREAK_ENDS_AT, 0) - now
		streakFill.Size = UDim2.fromScale(math.clamp(streakLeft / CombatConfig.STREAK_SECONDS, 0, 1), 1)
	end
	local clock = os.clock()
	if remindedAt > 0 and clock - remindedAt > FURY_REMINDER and fighting() then
		remindedAt = clock
		Ui.pulse(furyButton, 0.14)
		Ui.pulse(furyLabel, 0.12)
	end
	touchGui.Enabled = Input.isTouch() and not AimController.panelOpen()
	-- START WAVE sits where DODGE does, and only during the break.
	dodgeButton.Visible = not folder or State.string(folder, StateNames.PHASE, "") ~= StateNames.Phases.PREPARE
end

local function refreshDevice()
	meters.Visible = not Input.isTouch()
	local key = if Input.kind() == "Gamepad" then KEYS.dodge.gamepad else KEYS.dodge.keyboard
	dodgeLabel.Text = `[{key}]  DODGE`
	refreshValour()
end

-- Calls `callback` the moment a button is touched or clicked, not on letting go.
local function onDown(button: TextButton, callback: (input: InputObject) -> ())
	button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			callback(input)
		end
	end)
end

function AbilityController.Init()
	local gui, root = Ui.screen("Abilities", 6, false)
	context = Instance.new("InputContext")
	context.Name = "AbilityInput"
	context.Parent = gui
	meters = Ui.box(root, UDim2.fromOffset(250, 60), UDim2.new(1, -16, 1, -16), Vector2.new(1, 1))
	meters.Name = "Meters"
	dodgeFill, dodgeLabel = meter(meters, UDim2.fromOffset(140, 20), UDim2.new(1, 0, 1, -34), 14)
	dodgeFill.BackgroundColor3 = Colors.green
	furyFill, furyLabel = meter(meters, UDim2.fromOffset(250, 26), UDim2.fromScale(1, 1), 17)
	buildStreak(root)

	touchGui = Instance.new("ScreenGui")
	touchGui.Name = "AbilityButtons"
	touchGui.ResetOnSpawn = false
	touchGui.DisplayOrder = 6
	touchGui.Enabled = false
	attackButton = roundButton("ATTACK", 14)
	dodgeButton = roundButton("DODGE", 13)
	furyButton = roundButton("FURY", 13)
	touchGui.Parent = player:WaitForChild("PlayerGui")
	layoutTouch()
end

local function bindKeys(name: string, codes: { Enum.KeyCode }, callback: () -> ())
	local action = Instance.new("InputAction")
	action.Name = name
	for _, code in codes do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = code
		binding.Parent = action
	end
	action.Pressed:Connect(callback)
	action.Parent = context
end

-- The playtest robot dodges by firing a BindableEvent under the player.
local function listenToBot()
	local function listen(child: Instance)
		if child.Name == "BotDodge" and child:IsA("BindableEvent") then
			child.Event:Connect(function(direction: unknown)
				dodge(if typeof(direction) == "Vector3" then direction else nil)
			end)
		end
	end
	player.ChildAdded:Connect(listen)
	for _, child in player:GetChildren() do
		listen(child)
	end
end

function AbilityController.Start()
	local function plainDodge()
		dodge()
	end
	bindKeys("Dodge", KEYS.dodge.codes, plainDodge)
	bindKeys("Fury", KEYS.fury.codes, fury)
	onDown(dodgeButton, plainDodge)
	onDown(furyButton, fury)
	local attackInput: InputObject? = nil
	onDown(attackButton, function(input)
		attackInput = input
		WeaponController.hold(true)
	end)
	-- Wherever that finger is lifted, also off the button.
	UserInputService.InputEnded:Connect(function(input)
		if input == attackInput then
			attackInput = nil
			WeaponController.hold(false)
		end
	end)
	if RunService:IsStudio() then
		listenToBot()
	end

	State.watch(player, { StateNames.VALOUR }, refreshValour)
	State.watch(player, { StateNames.STREAK }, refreshStreak)
	State.watch(player, { StateNames.DODGE_READY_AT }, function()
		dodgeReadyAt = State.number(player, StateNames.DODGE_READY_AT, 0)
	end)
	Input.onChanged(refreshDevice)
	refreshDevice()
	refreshStreak()
	touchGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutTouch)
	task.spawn(function()
		folder = State.waitForFolder()
	end)

	Players.PlayerAdded:Connect(watchPlayer)
	for _, other in Players:GetPlayers() do
		watchPlayer(other)
	end
	Players.PlayerRemoving:Connect(unwatchPlayer)
	RunService.PreSimulation:Connect(stepRolls)
	RunService.Heartbeat:Connect(stepMeters)
end

return AbilityController
