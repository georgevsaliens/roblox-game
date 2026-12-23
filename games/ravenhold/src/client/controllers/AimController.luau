--!strict
-- Desktop shoulder camera. Touch and gamepad keep Roblox's camera.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Aim = require(ReplicatedStorage:WaitForChild("Shared").logic.Aim)
local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Shop = require(script.Parent.ShopController)
local Summary = require(script.Parent.SummaryController)
local Modal = require(script.Parent.Parent.ui.Modal)
local Ui = require(script.Parent.Parent.ui.Ui)

local RAY_LENGTH = 1000
local TURN_RATE = 20 -- per second; closes 95% of a turn in about 0.15 s
local DEAD_ZONE = 2 -- studs; targets closer than this use automatic bow aim
-- A point on the ground is raised to chest height, so an arrow aimed at the
-- ground flies level over it instead of diving into the dirt at the reticle.
local GROUND_RAISE = 2.5

local AimController = {}

local player = Players.LocalPlayer
local active = false
local focused = true
local reticle: Frame
local yaw, pitch = 0, math.rad(-12)
local zoom = 10
local owner: Humanoid? = nil
local point: Vector3? = nil

-- Camera clearance ignores the invisible sally-port barrier and bodies.
local cameraParams = RaycastParams.new()
cameraParams.RespectCanCollide = true
cameraParams.CollisionGroup = CollisionGroups.DEBRIS

-- Solid world and other fighters: skips the knight's own body and the
-- pass-through scenery (clutter, hoardings, ground detail).
local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude
worldParams.RespectCanCollide = true

-- Invaders, whatever their parts' CanCollide, so the reticle over one aims at it.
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

-- The world point under the centre reticle.
local function mousePoint(character: Model, humanoid: Humanoid, root: BasePart): Vector3?
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local centre = camera.ViewportSize / 2
	local ray = camera:ViewportPointToRay(centre.X, centre.Y)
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
	-- Aimed at the horizon: far away the way the camera points.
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

-- Turns the knight toward the view: smoothly over `dt`, or all the way if nil.
local function face(root: BasePart, wanted: number, dt: number?)
	local look = root.CFrame.LookVector
	local current = Aim.yawToward(look.X, look.Z)
	local facing = if dt then Aim.turn(current, wanted, dt, TURN_RATE) else wanted
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, facing, 0)
end

local function updateCamera()
	local camera = workspace.CurrentCamera
	local character, humanoid, root = parts()
	local desktop = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	if not desktop or not camera or not character or not humanoid or not root or humanoid.Health <= 0 then
		if owner then
			owner.AutoRotate = true
			owner = nil
			if camera then
				camera.CameraType = Enum.CameraType.Custom
			end
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
		active = false
		reticle.Visible = false
		return
	end

	if owner ~= humanoid then
		owner = humanoid
		local look = root.CFrame.LookVector
		yaw = Aim.yawToward(look.X, look.Z)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local capture = focused
		and not GuiService.MenuIsOpen
		and not UserInputService:GetFocusedTextBox()
		and not UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt)
		and not AimController.panelOpen()
	UserInputService.MouseBehavior = if capture then Enum.MouseBehavior.LockCenter else Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = not capture
	reticle.Visible = capture
	humanoid.AutoRotate = not capture
	if capture and active then
		local delta = UserInputService:GetMouseDelta()
		yaw, pitch = Aim.orbit(yaw, pitch, delta.X, delta.Y)
	end
	active = capture

	-- Cast the entire shoulder offset from the body, including the lateral
	-- component, so backing into a wall never puts the camera beyond it.
	local pivot = root.Position + Vector3.new(0, 2.1, 0)
	local rotation = CFrame.fromOrientation(pitch, yaw, 0)
	local offset = rotation:VectorToWorldSpace(Vector3.new(2.25, 0.75, zoom))
	local hit = workspace:Spherecast(pivot, 0.45, offset, cameraParams)
	local position = pivot + (if hit then offset.Unit * math.max(0, hit.Distance - 0.05) else offset)
	camera.CFrame = CFrame.new(position) * rotation
	camera.Focus = CFrame.new(pivot)
end

local function step(dt: number)
	point = nil
	if not active then
		return
	end
	local character, humanoid, root = parts()
	if not character or not humanoid or not root then
		return
	end
	point = mousePoint(character, humanoid, root)
	if canTurn(humanoid) then
		-- Aim straight along the view even when looking down at our feet.
		face(root, yaw, dt)
	end
end

-- Whether a panel is open that the knight is using instead of fighting.
function AimController.panelOpen(): boolean
	return Shop.isOpen() or Summary.isOpen() or Modal.any()
end

-- Whether the knight aims with the mouse (keyboard and mouse is the device).
function AimController.active(): boolean
	return active
end

-- The world point under the reticle this frame, or nil when not aiming with it
-- or the reticle is over the knight (then a shot aims itself).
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

-- Turns the knight all the way to the camera yaw now, for a swing or shot.
function AimController.faceNow()
	local _, humanoid, root = parts()
	if active and humanoid and root and canTurn(humanoid) then
		face(root, yaw, nil)
	end
end

function AimController.Init()
	local gui = Ui.screen("Reticle", 1, true)
	gui.ScreenInsets = Enum.ScreenInsets.None
	reticle = Ui.box(gui, UDim2.fromOffset(5, 5), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	reticle.BackgroundTransparency = 0
	reticle.BackgroundColor3 = Color3.fromRGB(255, 245, 217)
	reticle.Visible = false
	Ui.round(reticle)
	Ui.stroke(reticle, Color3.new(0, 0, 0), 1.5, 0.2)
end

function AimController.Start()
	UserInputService.WindowFocusReleased:Connect(function()
		focused = false
	end)
	UserInputService.WindowFocused:Connect(function()
		focused = true
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if active and not processed and input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom = math.clamp(zoom - input.Position.Z * 1.5, 5, 18)
		end
	end)
	RunService:BindToRenderStep("RavenholdCamera", Enum.RenderPriority.Camera.Value, updateCamera)
	-- After the camera moves, so the ray matches what is on screen.
	RunService:BindToRenderStep("RavenholdAim", Enum.RenderPriority.Camera.Value + 2, step)
end

return AimController
