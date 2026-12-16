--!strict
-- Launch pads: stepping on one throws your character high into the air. Each client
-- simulates its own character, so the throw happens here rather than on the server.
--
-- Every frame it looks straight down from your character for a pad. (An earlier
-- version waited for the pad's Touched event, which fires when parts overlap: a
-- character walking onto a pad stands on top of it without overlapping, so walking
-- on often did nothing.)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SoundController = require(script.Parent.SoundController)

local TAG = "LaunchPad" -- matches Build.LAUNCH_PAD_TAG on the server
local DEFAULT_POWER = 110 -- upward speed; about 30 studs high
local COOLDOWN = 0.8
local FEET_REACH = 1.5 -- studs below where the feet should be that still count as on the pad
local PROBE_RADIUS = 1 -- the downward probe is a ball this wide, so standing near a pad's edge counts

local LaunchPadController = {}

local lastLaunch = -math.huge
local pads: { Instance } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true

local function refreshPads()
	table.clear(pads)
	for _, instance in CollectionService:GetTagged(TAG) do
		if instance:IsA("BasePart") then
			table.insert(pads, instance)
		end
	end
	params.FilterDescendantsInstances = pads
end

local function launch(pad: BasePart, root: BasePart, humanoid: Humanoid)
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

local function check()
	if #pads == 0 or os.clock() - lastLaunch < COOLDOWN then
		return
	end
	local character = Players.LocalPlayer.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
		return
	end
	-- Not on the way up (just launched, or jumping past a pad's edge).
	if root.AssemblyLinearVelocity.Y > 1 or humanoid.Sit then
		return
	end
	local feet = humanoid.HipHeight + root.Size.Y / 2
	local hit = Workspace:Spherecast(root.Position, PROBE_RADIUS, Vector3.new(0, -(feet + FEET_REACH), 0), params)
	if hit and hit.Instance:IsA("BasePart") then
		launch(hit.Instance, root, humanoid)
	end
end

function LaunchPadController.Init() end

function LaunchPadController.Start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(refreshPads)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(refreshPads)
	refreshPads()
	RunService.Heartbeat:Connect(check)
end

return LaunchPadController
