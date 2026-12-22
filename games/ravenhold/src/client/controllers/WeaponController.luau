--!strict
-- The knight's own swing and shot. A click, tap or trigger pull attacks once;
-- held, the knight keeps attacking at the weapon's own pace (on touch screens
-- AbilityController has an attack button to hold). A press that comes a moment
-- too early is kept and used as soon as the weapon is ready.
--
-- Each attack asks the server (Remotes.Shoot), which decides what it hits from
-- the way the knight faces: with the mouse that is the camera yaw
-- (AimController); on touch and gamepad this turns the knight to the nearest
-- invader in reach so a swing goes where a young player means it to. A bow or
-- crossbow sends the point under the reticle, or no point on touch and gamepad,
-- where the server aims for the player; the server sends the arrow to everyone.
--
-- A swing plays a slash with a whoosh, and the finisher of a chain a lunge: the
-- server counts the chain and says how far it is (logic/Combo). Animations on
-- your own character replicate, so everyone sees the swing. When a blow lands
-- the swing hangs for an instant, longer the better the blow. Only the swing:
-- the knight and the camera never stop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Weapons = require(Shared.config.Weapons)
local CombatConfig = require(Shared.config.Combat)
local Combo = require(Shared.logic.Combo)

local AimController = require(script.Parent.AimController)
local EffectsController = require(script.Parent.EffectsController)

local SLASH = "rbxassetid://522635514"
local LUNGE = "rbxassetid://522638767"
-- A swing animation plays at this speed for a weapon with a 0.6 s cooldown,
-- faster for quicker weapons and slower for heavier ones.
local BASE_COOLDOWN = 0.6
local TURN_EXTRA_REACH = 2 -- turn toward invaders a little past the weapon's reach
local EARLY_PRESS = 0.25 -- a press this many seconds before the weapon is ready still counts

-- How long the swing hangs when a blow lands, in seconds, by Remotes.HitFeedback kind.
local HIT_STOP: { [string]: number } = { hit = 0.04, crit = 0.055, kill = 0.065, finisher = 0.09 }
local HIT_STOP_WITHIN = 0.35 -- only for blows this soon after a swing

type Weapon = Weapons.Weapon

local WeaponController = {}

local player = Players.LocalPlayer
local slash: AnimationTrack? = nil
local lunge: AnimationTrack? = nil
local bound: { [Tool]: RBXScriptConnection } = {}

local readyAt = 0 -- os.clock() when the weapon can be used again
local chainLapsesAt = 0
local pressedAt = -1
local held = false -- the mouse button or trigger that attacked is still down
local touchHeld = false -- the on-screen attack button is down
local pausedUntil = 0

-- The swing on show, for its hit stop
local swingTrack: AnimationTrack? = nil
local swingSpeed = 1
local swungAt = 0
local stoppedAt: number? = nil
local stopSeconds = 0

local function weaponFor(tool: Tool): Weapon?
	local id = tool:GetAttribute("WeaponId")
	for _, weapon in Weapons do
		if weapon.id == id then
			return weapon
		end
	end
	return nil
end

-- A weapon's pace or reach as the server set it on the Tool (boons change them).
local function toolNumber(tool: Tool, name: string, default: number): number
	local value = tool:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

-- Turns the knight to face the nearest living invader within reach, if any.
local function faceNearest(reach: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local invaders = workspace:FindFirstChild("Invaders")
	if not root or not root:IsA("BasePart") or not invaders then
		return
	end
	local origin = root.Position
	local best: Vector3? = nil
	local bestDistance = reach + TURN_EXTRA_REACH
	for _, model in invaders:GetChildren() do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local part = model:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and part and part:IsA("BasePart") then
			local offset = part.Position - origin
			local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
			if distance < bestDistance and math.abs(offset.Y) < 8 then
				best = part.Position
				bestDistance = distance
			end
		end
	end
	if best and bestDistance > 0.5 then
		root.CFrame = CFrame.lookAt(origin, Vector3.new(best.X, origin.Y, best.Z))
	end
end

local function playSwing(track: AnimationTrack?, speed: number)
	if not track then
		return
	end
	if stoppedAt and swingTrack then
		swingTrack:AdjustSpeed(swingSpeed) -- or it stays frozen half way
	end
	track:Play(0.05)
	track:AdjustSpeed(speed)
	swingTrack = track
	swingSpeed = speed
	swungAt = os.clock()
	stoppedAt = nil
end

local function swing(tool: Tool, weapon: Weapon, cooldown: number, now: number)
	if AimController.active() then
		AimController.faceNow()
	else
		faceNearest(toolNumber(tool, "Reach", weapon.reach))
	end
	local hits = player:GetAttribute(Combo.ATTRIBUTE)
	local chain = { hits = if typeof(hits) == "number" then hits else 0, lapsesAt = chainLapsesAt }
	local finisher = Combo.isFinisher(chain, now)
	chainLapsesAt = now + cooldown + CombatConfig.COMBO_WINDOW
	playSwing(if finisher then lunge else slash, math.clamp(BASE_COOLDOWN / cooldown, 0.7, 2))
	local heavy = weapon.cooldown > 0.8 or finisher
	EffectsController.sound("swing", nil, 1, if heavy then 0.8 else nil)
	Remotes.Shoot:FireServer()
end

local function shoot()
	if AimController.active() then
		AimController.faceNow()
	end
	Remotes.Shoot:FireServer(AimController.point())
end

-- Whether the button that started the attack is still held down.
local function holding(): boolean
	if touchHeld then
		return true
	end
	held = held
		and (
			UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2)
		)
	return held
end

-- Attacks if the player wants to and the weapon in hand is ready.
local function step()
	local now = os.clock()
	if AimController.panelOpen() then
		held = false
		touchHeld = false
		pressedAt = -1
		return
	end
	if not holding() and now - pressedAt > EARLY_PRESS then
		return
	end
	if now < readyAt or now < pausedUntil then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = character and character:FindFirstChildOfClass("Tool")
	local weapon = if tool then weaponFor(tool) else nil
	if not tool or not weapon or not humanoid or humanoid.Health <= 0 then
		return
	end
	pressedAt = -1
	local cooldown = toolNumber(tool, "Cooldown", weapon.cooldown)
	readyAt = now + cooldown
	if weapon.kind == "ranged" then
		shoot()
	else
		swing(tool, weapon, cooldown, now)
	end
end

local function press()
	pressedAt = math.max(os.clock(), pausedUntil)
	step()
end

-- Presses (true) or lets go of (false) the on-screen attack button.
function WeaponController.hold(down: boolean)
	touchHeld = down
	if down then
		press()
	end
end

-- No attacks for this long (a rolling knight). A held or early press waits.
function WeaponController.pause(seconds: number)
	pausedUntil = os.clock() + seconds
end

-- Shows a finisher's lunge without an attack, for Raven's Fury.
function WeaponController.flourish()
	playSwing(lunge, 1.2)
end

-- Lets the swing hang for a moment as the blow lands. Several blows of one
-- swing share one stop, as long as the best of them asks for.
local function hitStop(_position: unknown, _amount: unknown, kind: unknown)
	local seconds = if typeof(kind) == "string" then HIT_STOP[kind] else nil
	local track = swingTrack
	local now = os.clock()
	if not seconds or not track or not track.IsPlaying or now - swungAt > HIT_STOP_WITHIN then
		return
	end
	if stoppedAt then
		stopSeconds = math.max(stopSeconds, seconds)
		return
	end
	stoppedAt = now
	stopSeconds = seconds
	local thisSwing = swungAt
	track:AdjustSpeed(0)
	task.spawn(function()
		while os.clock() - now < stopSeconds and swungAt == thisSwing do
			task.wait()
		end
		if swungAt == thisSwing then
			track:AdjustSpeed(swingSpeed)
		end
	end)
end

local function bind(child: Instance)
	if not child:IsA("Tool") or bound[child] or not weaponFor(child) then
		return
	end
	bound[child] = child.Activated:Connect(function()
		held = true
		press()
	end)
	child.Destroying:Once(function()
		local connection = bound[child]
		if connection then
			connection:Disconnect()
		end
		bound[child] = nil
	end)
end

local function load(animator: Animator, id: string): AnimationTrack
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action
	return track
end

local function onCharacter(character: Model)
	slash = nil
	lunge = nil
	swingTrack = nil
	readyAt = 0
	chainLapsesAt = 0
	pausedUntil = 0
	for _, child in character:GetChildren() do
		bind(child)
	end
	character.ChildAdded:Connect(bind)
	local backpack = player:WaitForChild("Backpack", 10)
	if backpack then
		for _, child in backpack:GetChildren() do
			bind(child)
		end
		backpack.ChildAdded:Connect(bind)
	end

	local humanoid = character:WaitForChild("Humanoid", 10)
	local animator = if humanoid then humanoid:WaitForChild("Animator", 10) else nil
	if animator and animator:IsA("Animator") then
		slash = load(animator, SLASH)
		lunge = load(animator, LUNGE)
	end
end

function WeaponController.Init() end

function WeaponController.Start()
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	Remotes.HitFeedback.OnClientEvent:Connect(hitStop)
	RunService.Heartbeat:Connect(step)
end

return WeaponController
