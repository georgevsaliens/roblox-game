--!strict
-- Mouse aiming. On keyboard and mouse the knight always turns (yaw only) to
-- face the point under the cursor, and swings and arrows go there. The cursor
-- stays free and the default camera still orbits and zooms; WASD stays
-- camera-relative, so the knight strafes and backpedals while facing the
-- cursor. On touch and gamepad this is off and the knight turns the way it
-- walks, as before (Humanoid.AutoRotate). Switches live with PreferredInput.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Aim = require(ReplicatedStorage:WaitForChild("Shared").logic.Aim)
local Input = require(script.Parent.Parent.ui.Input)

local RAY_LENGTH = 1000
local TURN_RATE = 20 -- per second; closes 95% of a turn in about 0.15 s
local DEAD_ZONE = 2 -- studs; a cursor this near the knight does not turn it
-- A point on the ground is raised to chest height, so an arrow aimed at the
-- ground flies level over it instead of diving into the dirt at the cursor.
local GROUND_RAISE = 2.5

local AimController = {}

local player = Players.LocalPlayer
local active = false
local point: Vector3? = nil

-- Solid world and other fighters: skips the knight's own body and the
-- pass-through scenery (clutter, hoardings, ground detail).
local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude
worldParams.RespectCanCollide = true

-- Invaders, whatever their parts' CanCollide, so the cursor over one aims at it.
local invaderParams = RaycastParams.new()
invaderParams.FilterType = Enum.RaycastFilterType.Include

local function parts(): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return character, nil, nil
	end
	return character, humanoid, root
end

-- The world point under the mouse.
local function mousePoint(character: Model, humanoid: Humanoid, root: BasePart): Vector3?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	-- GetMouseLocation is measured from the top of the window, as
	-- ViewportPointToRay expects (neither subtracts the top bar).
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local direction = ray.Direction * RAY_LENGTH

	worldParams.FilterDescendantsInstances = { character }
	local world = workspace:Raycast(ray.Origin, direction, worldParams)
	local invaders = workspace:FindFirstChild("Invaders")
	local invader: RaycastResult? = nil
	if invaders then
		invaderParams.FilterDescendantsInstances = { invaders }
		invader = workspace:Raycast(ray.Origin, direction, invaderParams)
	end

	if invader and (not world or invader.Distance <= world.Distance) then
		return invader.Position
	end
	if world then
		if world.Normal.Y > 0.7 then
			return world.Position + Vector3.new(0, GROUND_RAISE, 0)
		end
		return world.Position
	end
	-- Nothing hit (sky, or off the map): the knight's own ground plane.
	local feet = root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	local o, d = ray.Origin, ray.Direction
	local x, _, z = Aim.groundPoint(o.X, o.Y, o.Z, d.X, d.Y, d.Z, feet)
	if x and z then
		return Vector3.new(x, feet + GROUND_RAISE, z)
	end
	-- Aimed at the horizon: far away the way the mouse points.
	local flat = Vector3.new(d.X, 0, d.Z)
	if flat.Magnitude < 1e-3 then
		return nil
	end
	return root.Position + flat.Unit * RAY_LENGTH
end

local function canTurn(humanoid: Humanoid): boolean
	if humanoid.Health <= 0 or humanoid.Sit or humanoid.PlatformStand then
		return false
	end
	local state = humanoid:GetState()
	return state ~= Enum.HumanoidStateType.Climbing and state ~= Enum.HumanoidStateType.Dead
end

-- Turns the knight toward `target`: smoothly over `dt`, or all the way if nil.
local function face(root: BasePart, target: Vector3, dt: number?)
	local offset = target - root.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < DEAD_ZONE then
		return
	end
	local look = root.CFrame.LookVector
	local current = Aim.yawToward(look.X, look.Z)
	local wanted = Aim.yawToward(offset.X, offset.Z)
	local yaw = if dt then Aim.turn(current, wanted, dt, TURN_RATE) else wanted
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
end

local function step(dt: number)
	if not active then
		return
	end
	local character, humanoid, root = parts()
	if not character or not humanoid or not root then
		point = nil
		return
	end
	-- A new character (respawn) starts with AutoRotate on.
	if humanoid.AutoRotate then
		humanoid.AutoRotate = false
	end
	point = mousePoint(character, humanoid, root)
	if point and canTurn(humanoid) then
		face(root, point, dt)
	end
end

local function refresh()
	local wasActive = active
	active = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	if wasActive and not active then
		point = nil
		local _, humanoid = parts()
		if humanoid then
			humanoid.AutoRotate = true
		end
	end
end

-- Whether the knight aims with the mouse (keyboard and mouse is the device).
function AimController.active(): boolean
	return active
end

-- The world point under the mouse this frame, or nil when not aiming with it
-- or the cursor is over the knight (then a shot aims itself).
function AimController.point(): Vector3?
	local _, _, root = parts()
	local current = point
	if not active or not current or not root then
		return nil
	end
	local offset = current - root.Position
	if Vector3.new(offset.X, 0, offset.Z).Magnitude < DEAD_ZONE then
		return nil
	end
	return current
end

-- Turns the knight all the way to the cursor now, for a swing or shot.
function AimController.faceNow()
	local _, humanoid, root = parts()
	if active and point and humanoid and root and canTurn(humanoid) then
		face(root, point, nil)
	end
end

function AimController.Init() end

function AimController.Start()
	refresh()
	Input.onChanged(refresh)
	-- After the camera moves, so the ray matches what is on screen.
	RunService:BindToRenderStep("RavenholdAim", Enum.RenderPriority.Camera.Value + 2, step)
end

return AimController
