--!strict
-- Launch pads: stepping on one throws your character high into the air. Each client
-- simulates its own character, so the throw happens here rather than on the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SoundController = require(script.Parent.SoundController)

local TAG = "LaunchPad" -- matches Build.LAUNCH_PAD_TAG on the server
local DEFAULT_POWER = 110 -- upward speed; about 30 studs high
local COOLDOWN = 0.8

local LaunchPadController = {}

local lastLaunch = 0
local connections: { [Instance]: RBXScriptConnection } = {}

local function launch(pad: BasePart, hit: BasePart)
	local character = Players.LocalPlayer.Character
	if not (character and hit:IsDescendantOf(character)) then
		return
	end
	if os.clock() - lastLaunch < COOLDOWN then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
		return
	end
	lastLaunch = os.clock()
	local power = pad:GetAttribute("LaunchPower")
	local speed = if type(power) == "number" then power else DEFAULT_POWER
	local function push()
		if root.Parent == nil or humanoid.Health <= 0 then
			return
		end
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, speed, velocity.Z)
	end
	-- Leave the ground state first: while "running", the humanoid holds the character
	-- to the floor and ate over half the launch in a playtest. Push again after the
	-- next physics step, once the jump state has applied its own (smaller) velocity.
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	push()
	RunService.Heartbeat:Once(push)
	SoundController.play("LAUNCH", 1, 0.8)
end

local function watch(instance: Instance)
	if instance:IsA("BasePart") and not connections[instance] then
		connections[instance] = instance.Touched:Connect(function(hit)
			launch(instance, hit)
		end)
	end
end

local function unwatch(instance: Instance)
	local connection = connections[instance]
	if connection then
		connection:Disconnect()
		connections[instance] = nil
	end
end

function LaunchPadController.Init() end

function LaunchPadController.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(unwatch)
	for _, pad in CollectionService:GetTagged(TAG) do
		watch(pad)
	end
end

return LaunchPadController
