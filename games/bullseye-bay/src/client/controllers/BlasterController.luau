--!strict
-- The player's blaster, in first person. Hold the fire button (left mouse, right
-- trigger, or the on-screen FIRE button on phones) to shoot a laser every
-- Blaster.FIRE_INTERVAL seconds. Each shot is a ray from the middle of the screen;
-- this client draws the tracer at once and asks the server to score any target it
-- hit (ShootingService checks it). Other players' shots arrive as ShotFx.
-- The blaster itself is a toy model of parts held in front of the camera, with
-- recoil, sway when you turn and bob when you walk.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SoundController = require(script.Parent.SoundController)
local Blaster = require(ReplicatedStorage.Shared.config.Blaster)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local FIELD_OF_VIEW = 80
local HOLD_OFFSET = CFrame.new(1.05, -0.95, -2.1) -- blaster position relative to the camera
local TRACER_SECONDS = 0.09
local TRACER_WIDTH = 0.14
local RECOIL_KICK = 1
local RECOIL_RECOVERY = 14 -- per second; higher snaps back faster
local SWAY_STRENGTH = 0.9
local SWAY_RECOVERY = 10
local BOB_SPEED = 11
local BOB_SIZE = 0.06

local PALETTE = {
	body = Color3.fromRGB(40, 200, 220),
	trim = Color3.fromRGB(255, 140, 30),
	grip = Color3.fromRGB(60, 60, 75),
	glow = Color3.fromRGB(120, 255, 240),
	laser = Color3.fromRGB(90, 255, 230),
	otherLaser = Color3.fromRGB(255, 120, 200),
}

local BlasterController = {}

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local viewmodel: Model
local muzzle: Attachment
local flash: PointLight
local effects: Folder
local fireAction: InputAction
local fireButton: TextButton

local lastShot = 0
local recoil = 0
local sway = Vector2.zero
local bobClock = 0
local lastLook: Vector3? = nil

local function part(
	parent: Instance,
	shape: Enum.PartType,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Size = size
	p.CFrame = offset
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- A chunky toy blaster, pointing down -Z, built around the origin.
local function buildViewmodel(): Model
	local model = Instance.new("Model")
	model.Name = "Viewmodel"
	local sideways = CFrame.Angles(0, math.rad(90), 0) -- cylinders run along X; turn them to Z
	local body = part(model, Enum.PartType.Block, Vector3.new(0.5, 0.55, 1.6), CFrame.identity, PALETTE.body)
	model.PrimaryPart = body
	part(model, Enum.PartType.Block, Vector3.new(0.52, 0.16, 1.62), CFrame.new(0, 0.2, 0), PALETTE.trim)
	part(
		model,
		Enum.PartType.Cylinder,
		Vector3.new(0.9, 0.34, 0.34),
		CFrame.new(0, 0.05, -1.15) * sideways,
		PALETTE.body
	)
	part(
		model,
		Enum.PartType.Cylinder,
		Vector3.new(0.18, 0.42, 0.42),
		CFrame.new(0, 0.05, -1.55) * sideways,
		PALETTE.trim
	)
	part(
		model,
		Enum.PartType.Cylinder,
		Vector3.new(0.06, 0.26, 0.26),
		CFrame.new(0, 0.05, -1.65) * sideways,
		PALETTE.glow,
		Enum.Material.Neon
	)
	part(
		model,
		Enum.PartType.Block,
		Vector3.new(0.3, 0.7, 0.36),
		CFrame.new(0, -0.5, 0.35) * CFrame.Angles(math.rad(-15), 0, 0),
		PALETTE.grip
	)
	part(model, Enum.PartType.Block, Vector3.new(0.12, 0.3, 0.5), CFrame.new(0, -0.38, -0.25), PALETTE.trim)
	part(
		model,
		Enum.PartType.Ball,
		Vector3.new(0.34, 0.34, 0.34),
		CFrame.new(0, 0.38, -0.2),
		PALETTE.glow,
		Enum.Material.Neon
	)
	part(model, Enum.PartType.Block, Vector3.new(0.08, 0.14, 0.08), CFrame.new(0, 0.33, 0.6), PALETTE.grip)

	muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, 0.05, -1.75)
	muzzle.Parent = body
	flash = Instance.new("PointLight")
	flash.Color = PALETTE.laser
	flash.Range = 10
	flash.Brightness = 0
	flash.Parent = muzzle
	return model
end

-- A neon beam from `from` to `to` that fades out, plus a little spark where it lands.
local function tracer(from: Vector3, to: Vector3, color: Color3)
	local length = (to - from).Magnitude
	if length < 0.05 then
		return
	end
	local beam = part(
		effects,
		Enum.PartType.Block,
		Vector3.new(TRACER_WIDTH, TRACER_WIDTH, length),
		CFrame.lookAt((from + to) / 2, to),
		color,
		Enum.Material.Neon
	)
	local spark = part(effects, Enum.PartType.Ball, Vector3.one * 0.7, CFrame.new(to), color, Enum.Material.Neon)
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local alpha = (os.clock() - started) / TRACER_SECONDS
		if alpha >= 1 then
			connection:Disconnect()
			beam:Destroy()
			spark:Destroy()
			return
		end
		beam.Transparency = alpha
		spark.Transparency = alpha
		spark.Size = Vector3.one * (0.7 + alpha * 0.8)
	end)
end

local function aliveCharacter(): Model?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character and humanoid and humanoid.Health > 0 then
		return character
	end
	return nil
end

-- The target model whose face `instance` belongs to, if it is standing up.
local function standingTarget(instance: Instance): Model?
	local face = instance:FindFirstAncestor("Face")
	local target = if face then face.Parent else nil
	local folder = Workspace:FindFirstChild("Targets")
	if
		target
		and folder
		and target.Parent == folder
		and target:IsA("Model")
		and target:GetAttribute("Active") == true
	then
		return target
	end
	return nil
end

local function shoot()
	local character = aliveCharacter()
	if not character then
		return
	end
	local origin = camera.CFrame.Position
	local direction = camera.CFrame.LookVector * Blaster.RANGE
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, viewmodel, effects }
	params.IgnoreWater = true
	for _, other in Players:GetPlayers() do
		if other.Character then
			params:AddToFilter(other.Character)
		end
	end
	local result = Workspace:Raycast(origin, direction, params)
	local hitPoint = if result then result.Position else origin + direction
	local target = if result then standingTarget(result.Instance) else nil

	Remotes.Shoot:FireServer(origin, hitPoint, target, Workspace:GetServerTimeNow())
	tracer(muzzle.WorldPosition, hitPoint, PALETTE.laser)
	SoundController.play("FIRE", 0.6, 0.95 + math.random() * 0.1)
	recoil = math.min(recoil + RECOIL_KICK, 1.6)
	flash.Brightness = 6
end

local function buildFireButton(): TextButton
	local gui = Instance.new("ScreenGui")
	gui.Name = "BlasterButtons"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local button = Instance.new("TextButton")
	button.Name = "Fire"
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -40, 1, -170)
	button.Size = UDim2.fromOffset(96, 96)
	button.BackgroundColor3 = PALETTE.trim
	button.Text = "FIRE"
	button.TextColor3 = Color3.new(1, 1, 1)
	button.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	button.TextSize = 26
	button.AutoButtonColor = true
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.new(1, 1, 1)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button
	return button
end

local function buildInput()
	local context = Instance.new("InputContext")
	context.Name = "BlasterContext"
	context.Priority = 2000
	fireAction = Instance.new("InputAction")
	fireAction.Name = "Fire"
	fireAction.Type = Enum.InputActionType.Bool
	fireAction.Parent = context
	local mouse = Instance.new("InputBinding")
	mouse.Name = "Mouse"
	mouse.KeyCode = Enum.KeyCode.MouseLeftButton
	mouse.Parent = fireAction
	local gamepad = Instance.new("InputBinding")
	gamepad.Name = "Gamepad"
	gamepad.KeyCode = Enum.KeyCode.ButtonR2
	gamepad.Parent = fireAction
	local touch = Instance.new("InputBinding")
	touch.Name = "Touch"
	touch.UIButton = fireButton
	touch.Parent = fireAction
	context.Parent = player:WaitForChild("PlayerScripts")
end

local function showFireButton()
	fireButton.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function onRender(dt: number)
	camera = Workspace.CurrentCamera
	local character = aliveCharacter()
	if not character then
		viewmodel.Parent = nil
		return
	end
	viewmodel.Parent = camera

	-- Read the button each frame (not on change) so a held button after respawning still fires.
	local now = os.clock()
	if fireAction:GetState() == true and now - lastShot >= Blaster.FIRE_INTERVAL then
		lastShot = now
		shoot()
	end

	-- Sway: the blaster lags a little behind fast turns.
	local look = camera.CFrame.LookVector
	if lastLook then
		local localDelta = camera.CFrame:VectorToObjectSpace(look - lastLook)
		sway += Vector2.new(-localDelta.X, -localDelta.Y) * SWAY_STRENGTH
	end
	lastLook = look
	local decay = math.exp(-SWAY_RECOVERY * dt)
	sway *= decay
	sway = Vector2.new(math.clamp(sway.X, -0.3, 0.3), math.clamp(sway.Y, -0.3, 0.3))

	-- Bob while walking on the ground.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local walking = humanoid ~= nil
		and humanoid.MoveDirection.Magnitude > 0.1
		and humanoid.FloorMaterial ~= Enum.Material.Air
	if walking then
		bobClock += dt * BOB_SPEED
	end
	local bobX = if walking then math.cos(bobClock) * BOB_SIZE else 0
	local bobY = if walking then math.abs(math.sin(bobClock)) * BOB_SIZE else 0

	recoil *= math.exp(-RECOIL_RECOVERY * dt)
	flash.Brightness *= math.exp(-30 * dt)

	viewmodel:PivotTo(
		camera.CFrame
			* HOLD_OFFSET
			* CFrame.new(sway.X + bobX, sway.Y + bobY, recoil * 0.25)
			* CFrame.Angles(recoil * 0.12 + sway.Y, sway.X, 0)
	)
end

-- Other players: a small copy of the blaster welded to their right hand, drawn
-- only on this client, so you can see who is shooting.
local function holdBlaster(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not (humanoid and humanoid:IsA("Humanoid")) then
		return
	end
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local hand = character:WaitForChild(if r15 then "RightHand" else "Right Arm", 10)
	if not (hand and hand:IsA("BasePart")) or character.Parent == nil then
		return
	end
	local grip = if hand.Name == "RightHand" then CFrame.new(0, -0.2, -0.5) else CFrame.new(0, -1, -0.6)
	local model = Instance.new("Model")
	model.Name = "HeldBlaster"
	local sideways = CFrame.Angles(0, math.rad(90), 0)
	local function piece(
		shape: Enum.PartType,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?
	): Part
		local p = part(model, shape, size, hand.CFrame * grip * offset, color, material)
		p.Anchored = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = p
		weld.Parent = p
		return p
	end
	piece(Enum.PartType.Block, Vector3.new(0.35, 0.4, 1.1), CFrame.identity, PALETTE.body)
	piece(Enum.PartType.Block, Vector3.new(0.37, 0.12, 1.12), CFrame.new(0, 0.15, 0), PALETTE.trim)
	piece(Enum.PartType.Cylinder, Vector3.new(0.6, 0.24, 0.24), CFrame.new(0, 0.03, -0.8) * sideways, PALETTE.body)
	local tip =
		piece(Enum.PartType.Cylinder, Vector3.new(0.12, 0.3, 0.3), CFrame.new(0, 0.03, -1.1) * sideways, PALETTE.trim)
	local tipMuzzle = Instance.new("Attachment")
	tipMuzzle.Name = "Muzzle"
	tipMuzzle.Parent = tip
	tipMuzzle.WorldPosition = (hand.CFrame * grip * CFrame.new(0, 0.03, -1.2)).Position
	model.Parent = character
end

local function watchOtherPlayer(other: Player)
	if other == player then
		return
	end
	other.CharacterAdded:Connect(holdBlaster)
	if other.Character then
		task.spawn(holdBlaster, other.Character)
	end
end

-- Where another player's laser starts: their held blaster's tip, else just in front of their face.
local function otherMuzzle(shooter: Player, origin: Vector3, hitPoint: Vector3): Vector3
	local held = if shooter.Character then shooter.Character:FindFirstChild("HeldBlaster") else nil
	local tipMuzzle = if held then held:FindFirstChild("Muzzle", true) else nil
	if tipMuzzle and tipMuzzle:IsA("Attachment") then
		return tipMuzzle.WorldPosition
	end
	return origin + (hitPoint - origin).Unit * 1.5
end

function BlasterController.Init()
	effects = Instance.new("Folder")
	effects.Name = "BlasterEffects"
	effects.Parent = Workspace
	viewmodel = buildViewmodel()
	fireButton = buildFireButton()
	buildInput()
end

function BlasterController.Start()
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	camera.FieldOfView = FIELD_OF_VIEW
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

	showFireButton()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showFireButton)
	RunService.RenderStepped:Connect(onRender)

	Remotes.ShotFx.OnClientEvent:Connect(function(shooter: Player, origin: Vector3, hitPoint: Vector3)
		if shooter == player then
			return
		end
		tracer(otherMuzzle(shooter, origin, hitPoint), hitPoint, PALETTE.otherLaser)
	end)
	Players.PlayerAdded:Connect(watchOtherPlayer)
	for _, other in Players:GetPlayers() do
		watchOtherPlayer(other)
	end
end

return BlasterController
