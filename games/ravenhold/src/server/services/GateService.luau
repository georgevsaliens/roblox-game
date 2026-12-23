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
local Surfaces = require(script.Parent.Parent.world.Surfaces)
local State = require(script.Parent.Parent.State)

local DOOR_Z = MapLayout.WALL.minZ + 1.6 -- the doors sit near the outer face of the wall
local DOOR_THICKNESS = 1.4
local PLANKS_PER_LEAF = 6
local HIT_EFFECT_INTERVAL = 0.35
local DEBRIS_SECONDS = 8
-- The repair and reinforce prompts hang here, just inside the doorway.
local REPAIR_POINT = Vector3.new(0, 5, MapLayout.WALL.minZ + MapLayout.WALL_THICKNESS + 1)
local MAX_USE_DISTANCE = 20 -- the prompts reach 14 studs; allow for lag

-- Light tints: the textured surfaces (world/Surfaces) carry the colour.
local OAK = Color3.fromRGB(190, 162, 130)
local CHARRED = Color3.fromRGB(46, 38, 32)
local IRON = Color3.fromRGB(150, 146, 140)
local STEEL = Color3.fromRGB(196, 200, 206)
local RAW_WOOD = Color3.fromRGB(232, 208, 172) -- fresh splinters
local SPLIT = Color3.fromRGB(26, 20, 16) -- split joints
local SCAR_SEED = 1215 -- the same scars every time the gate is built
local LEDGE_YS = { 2.2, 9, 13.8 } -- ledges on the courtyard face

local GateService = {}

local model: Model? = nil
local planks: { { part: BasePart, color: Color3 } } = {}
-- Hidden battle damage by stage (see buildDoors), the stage shown now, and
-- the least damage these doors have had since they were built.
local scars: { { BasePart } } = { {}, {}, {} }
local shownStage = 0
local leastDamage: number? = nil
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

-- A door part with a surface from world/Surfaces. Details (fittings and
-- battle damage) go in the Debris group so they don't block characters, since
-- the door's footprint is its planks, bands and studs; breakGate removes them
-- rather than flinging a hundred slivers.
local function makePart(
	parent: Instance,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	surface: string,
	detail: boolean?
): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	Surfaces.apply(part, surface)
	if detail then
		part.CollisionGroup = CollisionGroups.DEBRIS
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
	end
	part.Parent = parent
	return part
end

-- Builds the two doors: oak planks with iron strap hinges and studs on the
-- outer face, ledges and braces on the courtyard face, more bands as the
-- tier rises (steel at tier 2, with edge straps and kick plates once
-- reinforced), and hidden battle damage that refreshLook reveals.
local function buildDoors()
	if model then
		model:Destroy()
	end
	table.clear(planks)
	for _, list in scars do
		table.clear(list)
	end
	shownStage = 0
	leastDamage = nil
	local doors = Instance.new("Model")
	doors.Name = "Gate"
	local width = MapLayout.GATE_WIDTH
	local height = MapLayout.GATE_HEIGHT
	local leafWidth = width / 2
	local plankWidth = leafWidth / PLANKS_PER_LEAF
	local bandColor = if tier() >= 2 then STEEL else IRON
	local bandSurface = if tier() >= 2 then "steel" else "iron"
	local bands = 3 + tier()
	local front = DOOR_Z - DOOR_THICKNESS / 2 -- the face the invaders batter
	local back = DOOR_Z + DOOR_THICKNESS / 2 -- the courtyard face
	local rng = Random.new(SCAR_SEED)

	-- Battle damage, hidden until refreshLook shows it: stage 1 once these
	-- doors have lost a quarter of the gate's health, stage 2 half, stage 3
	-- three quarters.
	local function scar(stage: number, size: Vector3, cframe: CFrame, color: Color3, surface: string)
		local part = makePart(doors, size, cframe, color, surface, true)
		part.Name = `Battered{stage}`
		part.Transparency = 1
		table.insert(scars[stage], part)
	end

	for _, side in { -1, 1 } do
		local leafCenterX = side * leafWidth / 2
		local leftX = leafCenterX - leafWidth / 2
		for i = 1, PLANKS_PER_LEAF do
			local x = leftX + plankWidth * (i - 0.5)
			local shade = 0.9 + 0.2 * math.random()
			local color = Color3.new(OAK.R * shade, OAK.G * shade, OAK.B * shade)
			local plank = makePart(
				doors,
				Vector3.new(plankWidth - 0.06, height, DOOR_THICKNESS),
				CFrame.new(x, height / 2, DOOR_Z),
				color,
				"planks"
			)
			local entry: { part: BasePart, color: Color3 } = { part = plank, color = color }
			table.insert(planks, entry)
		end

		-- Strap hinges: a band with studs, a lozenge boss at the meeting
		-- edge and a hinge knuckle on the courtyard face at the outer edge.
		local bandYs: { number } = {}
		for b = 1, bands do
			local y = height * b / (bands + 1)
			table.insert(bandYs, y)
			makePart(
				doors,
				Vector3.new(leafWidth - 0.3, 0.7, DOOR_THICKNESS + 0.25),
				CFrame.new(leafCenterX, y, DOOR_Z),
				bandColor,
				bandSurface
			)
			for s = 1, 4 do
				local stud = makePart(
					doors,
					Vector3.new(0.45, 0.45, 0.45),
					CFrame.new(leftX + leafWidth * s / 5, y, front - 0.15),
					bandColor,
					bandSurface
				)
				stud.Shape = Enum.PartType.Ball
				stud.CastShadow = false
			end
			makePart(
				doors,
				Vector3.new(0.9, 0.9, 0.14),
				CFrame.new(side * 0.75, y, front - 0.08) * CFrame.Angles(0, 0, math.pi / 4),
				bandColor,
				bandSurface,
				true
			)
			makePart(
				doors,
				Vector3.new(1.1, 0.42, 0.42),
				CFrame.new(side * (leafWidth - 0.25), y, back + 0.2) * CFrame.Angles(0, 0, math.pi / 2),
				bandColor,
				bandSurface,
				true
			).Shape =
				Enum.PartType.Cylinder
		end
		-- Nail heads in a row across every plank between the bands.
		for b = 1, #bandYs - 1 do
			local y = (bandYs[b] + bandYs[b + 1]) / 2
			for i = 1, PLANKS_PER_LEAF do
				makePart(
					doors,
					Vector3.new(0.2, 0.2, 0.1),
					CFrame.new(leftX + plankWidth * (i - 0.5), y, front - 0.04),
					bandColor,
					bandSurface,
					true
				)
			end
		end
		if tier() >= 1 then
			-- Reinforced: an edge strap down the meeting edge and a kick plate.
			makePart(
				doors,
				Vector3.new(0.7, height - 0.4, 0.12),
				CFrame.new(side * 0.45, height / 2, front - 0.05),
				bandColor,
				bandSurface,
				true
			)
			makePart(
				doors,
				Vector3.new(leafWidth - 0.3, 1.3, 0.1),
				CFrame.new(leafCenterX, 0.7, front - 0.04),
				bandColor,
				bandSurface,
				true
			)
		end

		-- The courtyard face: three ledges with braces rising from the hinge
		-- side, and the heavy iron ring.
		local ledgeYs = LEDGE_YS
		local ledgeColor = Color3.fromRGB(92, 74, 56)
		for _, y in ledgeYs do
			makePart(
				doors,
				Vector3.new(leafWidth - 0.8, 1, 0.3),
				CFrame.new(leafCenterX, y, back + 0.15),
				ledgeColor,
				"beam",
				true
			)
			for _, x in { 0.9, leafWidth - 0.9 } do
				local bolt = makePart(
					doors,
					Vector3.new(0.34, 0.34, 0.18),
					CFrame.new(side * x, y, back + 0.31),
					IRON,
					"iron",
					true
				)
				bolt.Shape = Enum.PartType.Ball
			end
		end
		for l = 1, #ledgeYs - 1 do
			local from = Vector3.new(side * (leafWidth - 0.9), ledgeYs[l] + 0.5, back + 0.13)
			local to = Vector3.new(side * 0.9, ledgeYs[l + 1] - 0.5, back + 0.13)
			local d = to - from
			makePart(
				doors,
				Vector3.new(0.8, d.Magnitude, 0.26),
				CFrame.new((from + to) / 2) * CFrame.Angles(0, 0, math.atan2(-d.X, d.Y)),
				ledgeColor,
				"beam",
				true
			)
		end
		local ring = makePart(
			doors,
			Vector3.new(0.2, 1.2, 1.2),
			CFrame.new(side * 1.6, height * 0.45, DOOR_Z + DOOR_THICKNESS / 2 + 0.2) * CFrame.Angles(0, math.rad(90), 0),
			IRON,
			"iron"
		)
		ring.Shape = Enum.PartType.Cylinder

		-- Stage 1: pale splintered gouges on the outer face.
		for _ = 1, 5 do
			scar(
				1,
				Vector3.new(rng:NextNumber(0.4, 0.8), rng:NextNumber(0.8, 1.8), 0.06),
				CFrame.new(leafCenterX + rng:NextNumber(-3.6, 3.6), rng:NextNumber(1.5, 14), front - 0.02)
					* CFrame.Angles(0, 0, rng:NextNumber(-0.4, 0.4)),
				RAW_WOOD,
				"planks"
			)
		end
		-- Stage 2: split joints on both faces, and arrows stuck in the front.
		for _ = 1, 4 do
			local x = leftX + plankWidth * rng:NextInteger(1, PLANKS_PER_LEAF - 1)
			local length = rng:NextNumber(2, 4)
			scar(
				2,
				Vector3.new(0.14, length, 0.05),
				CFrame.new(x, rng:NextNumber(1 + length / 2, height - 1 - length / 2), front - 0.018),
				SPLIT,
				"planks"
			)
		end
		for _ = 1, 3 do
			local x = leftX + plankWidth * rng:NextInteger(1, PLANKS_PER_LEAF - 1)
			scar(
				2,
				Vector3.new(0.14, rng:NextNumber(1.5, 3), 0.05),
				CFrame.new(x, rng:NextNumber(3, 13), back + 0.018),
				SPLIT,
				"planks"
			)
		end
		for _ = 1, 3 do
			local shaft = CFrame.new(leafCenterX + rng:NextNumber(-3.5, 3.5), rng:NextNumber(4, 14), front)
				* CFrame.Angles(rng:NextNumber(-0.35, 0.1), rng:NextNumber(-0.3, 0.3), 0)
			scar(2, Vector3.new(0.09, 0.09, 1.5), shaft * CFrame.new(0, 0, -0.7), Color3.fromRGB(150, 120, 90), "beam")
			scar(
				2,
				Vector3.new(0.03, 0.22, 0.4),
				shaft * CFrame.new(0, 0, -1.25),
				Color3.fromRGB(210, 200, 182),
				"wool"
			)
		end
		-- Stage 3: scorching low on the front, a broken plank, splinters inside.
		for _ = 1, 2 do
			scar(
				3,
				Vector3.new(rng:NextNumber(2, 3.5), rng:NextNumber(2, 4), 0.06),
				CFrame.new(leafCenterX + rng:NextNumber(-2.5, 2.5), rng:NextNumber(1.2, 3), front - 0.005),
				Color3.fromRGB(22, 18, 15),
				"planks"
			)
		end
		scar(
			3,
			Vector3.new(plankWidth * 0.6, rng:NextNumber(1.4, 2.2), 0.06),
			CFrame.new(
				leftX + plankWidth * (rng:NextInteger(1, PLANKS_PER_LEAF) - 0.5),
				rng:NextNumber(4, 10),
				front - 0.025
			),
			Color3.fromRGB(14, 12, 10),
			"planks"
		)
		for _ = 1, 3 do
			scar(
				3,
				Vector3.new(rng:NextNumber(0.4, 0.8), rng:NextNumber(0.8, 1.6), 0.06),
				CFrame.new(leafCenterX + rng:NextNumber(-3.6, 3.6), rng:NextNumber(3, 13), back + 0.02),
				RAW_WOOD,
				"planks"
			)
		end
	end
	doors.Parent = workspace
	model = doors
end

local function refreshLook()
	local damage = 1 - math.clamp(health() / maxHealth(), 0, 1)
	for _, plank in planks do
		plank.part.Color = plank.color:Lerp(CHARRED, damage * 0.75)
	end
	-- Battle damage appears in stages (see buildDoors), counted from the
	-- doors' best state since they were built, so new or rebuilt doors start
	-- clean and mended doors lose their scars.
	leastDamage = math.min(leastDamage or damage, damage)
	local stage = math.clamp(math.floor((damage - (leastDamage :: number)) * 4 + 1e-6), 0, #scars)
	if stage ~= shownStage then
		shownStage = stage
		for n, list in scars do
			for _, part in list do
				part.Transparency = if n <= stage then 0 else 1
			end
		end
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
			if part:IsA("BasePart") and part.CollisionGroup == CollisionGroups.DEBRIS then
				-- Fittings and scars vanish in the burst, so only the planks,
				-- bands, studs and rings become loose bodies.
				part:Destroy()
			elseif part:IsA("BasePart") then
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
	for _, list in scars do
		table.clear(list)
	end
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
