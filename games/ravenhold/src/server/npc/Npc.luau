--!strict
-- Shared behaviour for every moving NPC (invaders and troops): physics set-up,
-- walking with throttled MoveTo calls, and the walk, idle and attack
-- animations (Roblox's default R15 animations, played through the Animator).

local CollisionService = require(script.Parent.Parent.services.CollisionService)

local ANIMATIONS: { [string]: string } = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
	run = "rbxassetid://507767714",
	slash = "rbxassetid://522635514",
	lunge = "rbxassetid://522638767",
	climb = "rbxassetid://507765644",
}
local WALK_ANIMATION_SPEED = 11 -- studs per second at which the walk plays at speed 1
local RUN_ABOVE = 16 -- studs per second above which the run animation plays
local MOVE_REFRESH = 2.5 -- MoveTo gives up after 8 s; repeat well before that

export type Npc = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	tracks: { [string]: AnimationTrack },
	goal: Vector3?,
	goalAt: number,
	gait: string,
	swing: number,
}

local Npc = {}

local DISABLED_STATES = {
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.Seated,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.StrafingNoPhysics,
}

-- Sets up a rig that is already in the workspace: collision group, server
-- physics ownership and animations.
function Npc.setup(model: Model, group: string, walkSpeed: number): Npc
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	for _, state in DISABLED_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	humanoid.WalkSpeed = walkSpeed
	CollisionService.setGroup(model, group)
	if not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") :: Animator
	local tracks: { [string]: AnimationTrack } = {}
	for name, id in ANIMATIONS do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = animator:LoadAnimation(animation)
		if name == "idle" then
			track.Priority = Enum.AnimationPriority.Idle
			track.Looped = true
		elseif name == "walk" or name == "run" or name == "climb" then
			track.Priority = Enum.AnimationPriority.Movement
			track.Looped = true
		else
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = false
		end
		tracks[name] = track
	end
	tracks.idle:Play()
	return {
		model = model,
		humanoid = humanoid,
		root = root,
		tracks = tracks,
		goal = nil,
		goalAt = 0,
		gait = "idle",
		swing = 0,
	}
end

-- Walks toward a point, calling MoveTo only when the goal changes or the last
-- call is about to time out.
function Npc.moveTo(npc: Npc, goal: Vector3)
	local now = os.clock()
	if npc.goal == nil or (npc.goal - goal).Magnitude > 1.5 or now - npc.goalAt > MOVE_REFRESH then
		npc.goal = goal
		npc.goalAt = now
		npc.humanoid:MoveTo(goal)
	end
end

function Npc.stop(npc: Npc)
	if npc.goal ~= nil then
		npc.goal = nil
		npc.humanoid:MoveTo(npc.root.Position)
	end
end

-- Turns a standing NPC to face a point.
function Npc.face(npc: Npc, point: Vector3)
	local from = npc.root.Position
	local flat = Vector3.new(point.X, from.Y, point.Z)
	if (flat - from).Magnitude > 0.1 then
		npc.root.CFrame = CFrame.lookAt(from, flat)
	end
end

-- Picks the walk, run or idle animation from the NPC's speed. Call every tick.
function Npc.animate(npc: Npc)
	local velocity = npc.root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local gait = if speed < 0.8 then "idle" elseif speed > RUN_ABOVE then "run" else "walk"
	if gait ~= npc.gait then
		for _, name in { "walk", "run" } do
			if name ~= gait and npc.tracks[name].IsPlaying then
				npc.tracks[name]:Stop(0.2)
			end
		end
		if gait ~= "idle" then
			npc.tracks[gait]:Play(0.2)
		end
		npc.gait = gait
	end
	if gait == "walk" then
		npc.tracks.walk:AdjustSpeed(speed / WALK_ANIMATION_SPEED)
	elseif gait == "run" then
		npc.tracks.run:AdjustSpeed(speed / RUN_ABOVE)
	end
end

-- Plays an attack swing, alternating slash and lunge.
function Npc.swing(npc: Npc)
	npc.swing += 1
	local track = if npc.swing % 3 == 0 then npc.tracks.lunge else npc.tracks.slash
	track:Play(0.05)
end

return Npc
