--!strict
-- The knight's own swing and shot. When the local player uses a melee weapon,
-- this plays a slash (every third swing a lunge) on their character with a
-- whoosh. Animations on your own character replicate, so everyone sees the
-- swing. The server decides what the swing hits, on the same Tool.Activated,
-- from the way the knight faces: with the mouse that is the camera yaw
-- (AimController); on touch and gamepad this turns the knight to the nearest
-- invader in reach so a swing goes where a young player means it to.
-- A bow or crossbow asks the server to shoot (Remotes.Shoot) at the point
-- under the reticle, or with no point on touch and gamepad, where the server
-- aims for the player; the server sends the arrow to everyone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Weapons = require(Shared.config.Weapons)

local AimController = require(script.Parent.AimController)
local EffectsController = require(script.Parent.EffectsController)

local SLASH = "rbxassetid://522635514"
local LUNGE = "rbxassetid://522638767"
-- A swing animation plays at this speed for a weapon with a 0.6 s cooldown,
-- faster for quicker weapons and slower for heavier ones.
local BASE_COOLDOWN = 0.6
local TURN_EXTRA_REACH = 2 -- turn toward invaders a little past the weapon's reach

type Weapon = Weapons.Weapon

local WeaponController = {}

local player = Players.LocalPlayer
local slash: AnimationTrack? = nil
local lunge: AnimationTrack? = nil
local lastSwing = 0
local swings = 0
local bound: { [Tool]: RBXScriptConnection } = {}

local function weaponFor(tool: Tool): Weapon?
	local id = tool:GetAttribute("WeaponId")
	for _, weapon in Weapons do
		if weapon.id == id then
			return weapon
		end
	end
	return nil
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

local function swing(weapon: Weapon)
	local now = os.clock()
	-- The same allowance the server gives, so a swing shown is a swing made.
	if now - lastSwing < weapon.cooldown * 0.9 then
		return
	end
	lastSwing = now
	swings += 1
	if AimController.active() then
		AimController.faceNow()
	else
		faceNearest(weapon.reach)
	end
	local track = if swings % 3 == 0 then lunge else slash
	if track then
		track:Play(0.05)
		track:AdjustSpeed(math.clamp(BASE_COOLDOWN / weapon.cooldown, 0.7, 1.6))
	end
	EffectsController.sound("swing", nil, 1, if weapon.cooldown > 0.8 then 0.8 else nil)
end

local function shoot(weapon: Weapon)
	local now = os.clock()
	if now - lastSwing < weapon.cooldown * 0.9 then
		return
	end
	lastSwing = now
	if AimController.active() then
		AimController.faceNow()
	end
	Remotes.Shoot:FireServer(AimController.point())
end

local function bind(child: Instance)
	if not child:IsA("Tool") or bound[child] then
		return
	end
	local weapon = weaponFor(child)
	if not weapon then
		return
	end
	bound[child] = child.Activated:Connect(function()
		if weapon.kind == "ranged" then
			shoot(weapon)
		else
			swing(weapon)
		end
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
end

return WeaponController
