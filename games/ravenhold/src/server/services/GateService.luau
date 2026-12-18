--!strict
-- The castle's main gate: two oak doors in the north gatehouse. Invaders
-- batter them (rams hardest); when the gate's health reaches zero the doors
-- burst inward and the way to the princess is open. Knights repair the gate
-- and buy iron reinforcements at a prompt just inside it. Health lives on
-- the GameState folder (GateHealth, GateMaxHealth, GateTier).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.config.Balance)
local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local PlayerDataService = require(script.Parent.PlayerDataService)
local State = require(script.Parent.Parent.State)

local DOOR_Z = MapLayout.WALL.minZ + 1.6 -- the doors sit near the outer face of the wall
local DOOR_THICKNESS = 1.4
local PLANKS_PER_LEAF = 6
local HIT_EFFECT_INTERVAL = 0.35
local DEBRIS_SECONDS = 8
-- The repair and reinforce prompts hang here, just inside the doorway.
local REPAIR_POINT = Vector3.new(0, 5, MapLayout.WALL.minZ + MapLayout.WALL_THICKNESS + 1)
local MAX_USE_DISTANCE = 20 -- the prompts reach 14 studs; allow for lag

local OAK = Color3.fromRGB(104, 72, 44)
local CHARRED = Color3.fromRGB(40, 30, 24)
local IRON = Color3.fromRGB(70, 70, 76)
local STEEL = Color3.fromRGB(150, 154, 160)

local GateService = {}

local model: Model? = nil
local planks: { { part: BasePart, color: Color3 } } = {}
local broken = false
local lastHitEffect = 0
local warned: { [number]: boolean } = {}
local repairPrompt: ProximityPrompt
local reinforcePrompt: ProximityPrompt

local function health(): number
	local value = State:GetAttribute(StateNames.GATE_HEALTH)
	return if type(value) == "number" then value else 0
end

local function maxHealth(): number
	local value = State:GetAttribute(StateNames.GATE_MAX_HEALTH)
	return if type(value) == "number" then value else Balance.GATE_HEALTH
end

local function tier(): number
	local value = State:GetAttribute(StateNames.GATE_TIER)
	return if type(value) == "number" then value else 0
end

local function phase(): string
	local value = State:GetAttribute(StateNames.PHASE)
	return if type(value) == "string" then value else ""
end

local function makePart(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

-- Builds the two doors, with iron bands and studs that grow with the tier.
local function buildDoors()
	if model then
		model:Destroy()
	end
	table.clear(planks)
	local doors = Instance.new("Model")
	doors.Name = "Gate"
	local width = MapLayout.GATE_WIDTH
	local height = MapLayout.GATE_HEIGHT
	local leafWidth = width / 2
	local plankWidth = leafWidth / PLANKS_PER_LEAF
	local bandColor = if tier() >= 2 then STEEL else IRON
	local bands = 3 + tier()
	for _, side in { -1, 1 } do
		local leafCenterX = side * leafWidth / 2
		for i = 1, PLANKS_PER_LEAF do
			local x = leafCenterX - leafWidth / 2 + plankWidth * (i - 0.5)
			local shade = 0.9 + 0.2 * math.random()
			local color = Color3.new(OAK.R * shade, OAK.G * shade, OAK.B * shade)
			local plank = makePart(
				doors,
				Vector3.new(plankWidth - 0.06, height, DOOR_THICKNESS),
				CFrame.new(x, height / 2, DOOR_Z),
				color,
				Enum.Material.WoodPlanks
			)
			local entry: { part: BasePart, color: Color3 } = { part = plank, color = color }
			table.insert(planks, entry)
		end
		for b = 1, bands do
			local y = height * b / (bands + 1)
			makePart(
				doors,
				Vector3.new(leafWidth - 0.3, 0.7, DOOR_THICKNESS + 0.25),
				CFrame.new(leafCenterX, y, DOOR_Z),
				bandColor,
				Enum.Material.Metal
			)
			for s = 1, 4 do
				local stud = makePart(
					doors,
					Vector3.new(0.45, 0.45, 0.45),
					CFrame.new(leafCenterX - leafWidth / 2 + leafWidth * s / 5, y, DOOR_Z - DOOR_THICKNESS / 2 - 0.15),
					bandColor,
					Enum.Material.Metal
				)
				stud.Shape = Enum.PartType.Ball
				stud.CastShadow = false
			end
		end
		-- A heavy iron ring on the inside of each leaf.
		local ring = makePart(
			doors,
			Vector3.new(0.2, 1.2, 1.2),
			CFrame.new(side * 1.6, height * 0.45, DOOR_Z + DOOR_THICKNESS / 2 + 0.2) * CFrame.Angles(0, math.rad(90), 0),
			IRON,
			Enum.Material.Metal
		)
		ring.Shape = Enum.PartType.Cylinder
	end
	doors.Parent = workspace
	model = doors
end

local function refreshLook()
	local damage = 1 - math.clamp(health() / maxHealth(), 0, 1)
	for _, plank in planks do
		plank.part.Color = plank.color:Lerp(CHARRED, damage * 0.75)
	end
end

local function refreshPrompts()
	local isWave = phase() == StateNames.Phases.WAVE
	if broken then
		repairPrompt.ActionText = "Rebuild Gate"
		repairPrompt.ObjectText = `{Balance.GATE_REPAIR_PRICE * 2} gold`
		repairPrompt.Enabled = not isWave
	else
		repairPrompt.ActionText = "Repair Gate"
		repairPrompt.ObjectText = `{Balance.GATE_REPAIR_PRICE} gold`
		repairPrompt.Enabled = health() < maxHealth()
	end
	local nextTier = tier() + 1
	local price = Balance.GATE_REINFORCE_PRICES[nextTier]
	reinforcePrompt.Enabled = price ~= nil and not broken
	if price then
		reinforcePrompt.ActionText = if nextTier == 1 then "Reinforce Gate (iron)" else "Reinforce Gate (steel)"
		reinforcePrompt.ObjectText = `{price} gold`
	end
end

local function setHealth(value: number)
	State:SetAttribute(StateNames.GATE_HEALTH, math.clamp(math.floor(value + 0.5), 0, maxHealth()))
	refreshLook()
	refreshPrompts()
end

local function breakGate()
	broken = true
	local doors = model
	model = nil
	if doors then
		for _, part in doors:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = false
				part.CollisionGroup = CollisionGroups.DEBRIS
				local push = Vector3.new((math.random() - 0.5) * 30, 10 + math.random() * 15, 25 + math.random() * 25)
				part:ApplyImpulse(push * part.AssemblyMass)
			end
		end
		task.delay(DEBRIS_SECONDS, function()
			doors:Destroy()
		end)
	end
	table.clear(planks)
	local center = MapLayout.GATE_CENTER
	Remotes.Effect:FireAllClients("gatebreak", Vector3.new(center.x, center.y, center.z))
	Remotes.Notify:FireAllClients(StateNames.Notify.ALERT, "The gate has fallen! Defend the Princess!")
	refreshPrompts()
end

function GateService.isBroken(): boolean
	return broken
end

-- Invaders strike the gate.
function GateService.damage(amount: number)
	if broken or amount <= 0 then
		return
	end
	local now = os.clock()
	if now - lastHitEffect > HIT_EFFECT_INTERVAL then
		lastHitEffect = now
		local front = MapLayout.GATE_FRONT
		Remotes.Effect:FireAllClients("gatehit", Vector3.new(front.x, 6, DOOR_Z - 1))
	end
	setHealth(health() - amount)
	local fraction = health() / maxHealth()
	for _, threshold in { 0.5, 0.25 } do
		if fraction <= threshold and not warned[threshold] then
			warned[threshold] = true
			Remotes.Notify:FireAllClients(
				StateNames.Notify.ALERT,
				if threshold == 0.5 then "The gate is weakening!" else "The gate is about to break!"
			)
		end
	end
	if health() <= 0 then
		breakGate()
	end
end

-- A new siege: fresh doors, full health, no reinforcements.
function GateService.reset()
	broken = false
	table.clear(warned)
	State:SetAttribute(StateNames.GATE_TIER, 0)
	State:SetAttribute(StateNames.GATE_MAX_HEALTH, Balance.GATE_HEALTH)
	buildDoors()
	setHealth(Balance.GATE_HEALTH)
end

-- Between waves the gate warnings can sound again.
-- Free mending between waves, as a fraction of max health. A broken gate
-- stays broken: rebuilding it costs gold.
function GateService.mend(fraction: number)
	if not GateService.isBroken() then
		setHealth(health() + maxHealth() * fraction)
	end
end

function GateService.newWave()
	table.clear(warned)
end

local function toast(player: Player, text: string)
	Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, text)
end

-- Whether a knight is standing at the gate (prompts are triggered by clients).
local function nearGate(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and (root.Position - REPAIR_POINT).Magnitude <= MAX_USE_DISTANCE
end

local function onRepair(player: Player)
	if not nearGate(player) then
		return
	end
	if broken then
		if phase() == StateNames.Phases.WAVE then
			toast(player, "The gate can only be rebuilt between waves")
			return
		end
		if not PlayerDataService.trySpend(player, Balance.GATE_REPAIR_PRICE * 2) then
			toast(player, `Not enough gold ({Balance.GATE_REPAIR_PRICE * 2} needed)`)
			return
		end
		broken = false
		buildDoors()
		setHealth(maxHealth() * 0.5)
		toast(player, "The gate is rebuilt!")
		return
	end
	if health() >= maxHealth() then
		toast(player, "The gate is already at full strength")
		return
	end
	if not PlayerDataService.trySpend(player, Balance.GATE_REPAIR_PRICE) then
		toast(player, `Not enough gold ({Balance.GATE_REPAIR_PRICE} needed)`)
		return
	end
	setHealth(health() + maxHealth() * Balance.GATE_REPAIR_FRACTION)
	Remotes.Effect:FireAllClients("repair", Vector3.new(0, 5, DOOR_Z + 2))
	toast(player, "Gate repaired!")
end

local function onReinforce(player: Player)
	local nextTier = tier() + 1
	local price = Balance.GATE_REINFORCE_PRICES[nextTier]
	if broken or not price or not nearGate(player) then
		return
	end
	if not PlayerDataService.trySpend(player, price) then
		toast(player, `Not enough gold ({price} needed)`)
		return
	end
	local oldMax = maxHealth()
	local newMax = Balance.GATE_HEALTH * (1 + Balance.GATE_REINFORCE_BONUS * nextTier)
	State:SetAttribute(StateNames.GATE_TIER, nextTier)
	State:SetAttribute(StateNames.GATE_MAX_HEALTH, newMax)
	local current = health() + (newMax - oldMax)
	buildDoors()
	setHealth(current)
	Remotes.Effect:FireAllClients("repair", Vector3.new(0, 5, DOOR_Z + 2))
	Remotes.Notify:FireAllClients(StateNames.Notify.TOAST, `{player.DisplayName} reinforced the gate!`)
end

local function makePrompt(parent: Instance, key: Enum.KeyCode, gamepadKey: Enum.KeyCode, order: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.KeyboardKeyCode = key
	prompt.GamepadKeyCode = gamepadKey
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, order * 70)
	prompt.Parent = parent
	return prompt
end

function GateService.Init()
	-- The prompts hang just inside the doorway, where knights stand to repair.
	local anchor = Instance.new("Part")
	anchor.Name = "GateRepairPoint"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(REPAIR_POINT)
	anchor.Parent = workspace
	repairPrompt = makePrompt(anchor, Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0)
	reinforcePrompt = makePrompt(anchor, Enum.KeyCode.F, Enum.KeyCode.ButtonB, 1)
	repairPrompt.Triggered:Connect(onRepair)
	reinforcePrompt.Triggered:Connect(onReinforce)
	State:GetAttributeChangedSignal(StateNames.PHASE):Connect(refreshPrompts)
	GateService.reset()
end

function GateService.Start() end

return GateService
