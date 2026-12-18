--!strict
-- Build pads and the defences on them (config/Defenses).
--
-- Each pad is a glowing slab in workspace.BuildPads with attributes PadId,
-- PadKind, Built (defence id or "") and Level. Walking up to an empty pad
-- shows one prompt per defence it can hold (E, and F for a second choice);
-- on a built pad the prompt upgrades it. The knight who builds a defence is
-- paid for its kills. Archer posts and ballistas shoot the nearest invader,
-- boiling oil scalds everyone at the gate, caltrops hurt and slow.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Defenses = require(ReplicatedStorage.Shared.config.Defenses)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local CombatService = require(script.Parent.CombatService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local Gear = require(script.Parent.Parent.npc.Gear)
local Rigs = require(script.Parent.Parent.npc.Rigs)
local State = require(script.Parent.Parent.State)

local TICK = 0.1
local CALTROP_TICK = 0.5
local ARROW_SPEED = 130
local BALLISTA_SPEED = 170
local BALLISTA_SPLASH = 6 -- a bolt also hits invaders this close to where it lands
local PAD_SIZE = 6
local KEYS = {
	{ keyboard = Enum.KeyCode.E, gamepad = Enum.KeyCode.ButtonX },
	{ keyboard = Enum.KeyCode.F, gamepad = Enum.KeyCode.ButtonB },
}
local GOLD = Color3.fromRGB(230, 186, 70)
local WOOD = Color3.fromRGB(104, 72, 44)
local DARK_WOOD = Color3.fromRGB(70, 48, 30)
local IRON = Color3.fromRGB(66, 66, 72)
local C = Gear.COLORS

type PadState = {
	id: string,
	kind: string,
	part: Part,
	position: Vector3, -- top of the pad
	facing: Vector3, -- outward, toward the invaders
	built: Defenses.Defense?,
	level: number,
	owner: Player?,
	model: Model?,
	shooter: BasePart?, -- where shots leave from
	turret: Model?, -- the part of the model that turns to aim
	nextShot: number,
	prompts: { ProximityPrompt },
	marker: Instance?,
}

local DefenseService = {}

local pads: { PadState } = {}
local folder: Folder

local function v(point: MapLayout.Point): Vector3
	return Vector3.new(point.x, point.y, point.z)
end

local function currentWave(): number
	local wave = State:GetAttribute(StateNames.WAVE)
	return math.max(1, if type(wave) == "number" then wave else 0)
end

local function defensesFor(kind: string): { Defenses.Defense }
	local list: { Defenses.Defense } = {}
	for _, defense in Defenses do
		if defense.padKind == kind then
			table.insert(list, defense)
		end
	end
	return list
end

local function part(
	parent: Instance,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.CastShadow = size.Magnitude > 2
	p.Parent = parent
	return p
end

-- A flag on a pole, coloured by level (blue, then blue and gold, then gold).
local function banner(parent: Instance, base: CFrame, level: number)
	part(parent, Vector3.new(0.25, 6, 0.25), base * CFrame.new(0, 3, 0), DARK_WOOD, Enum.Material.Wood)
	local flagColor = if level >= 3 then GOLD else C.ROYAL_BLUE
	part(parent, Vector3.new(0.1, 1.6, 2.4), base * CFrame.new(0, 5.1, 1.25), flagColor, Enum.Material.Fabric)
	if level >= 2 then
		part(
			parent,
			Vector3.new(0.12, 0.3, 2.4),
			base * CFrame.new(0, 4.4, 1.25),
			if level >= 3 then C.ROYAL_BLUE else GOLD,
			Enum.Material.Fabric
		)
	end
end

local function buildArcherPost(pad: PadState, model: Model, frame: CFrame)
	part(model, Vector3.new(5.4, 0.4, 5.4), frame * CFrame.new(0, 0.2, 0), WOOD, Enum.Material.WoodPlanks)
	-- A pavise (a tall wooden shield) in front, painted in Ravenhold's colours.
	local pavise = frame * CFrame.new(0, 2.2, -1.9)
	part(model, Vector3.new(3.4, 4, 0.35), pavise, C.ROYAL_BLUE, Enum.Material.Wood)
	part(model, Vector3.new(0.5, 4.05, 0.4), pavise, GOLD, Enum.Material.Wood)
	if pad.level >= 2 then
		part(
			model,
			Vector3.new(2.6, 3, 0.35),
			frame * CFrame.new(-2.3, 1.7, -1.2) * CFrame.Angles(0, math.rad(35), 0),
			C.ROYAL_BLUE,
			Enum.Material.Wood
		)
		part(
			model,
			Vector3.new(2.6, 3, 0.35),
			frame * CFrame.new(2.3, 1.7, -1.2) * CFrame.Angles(0, math.rad(-35), 0),
			C.ROYAL_BLUE,
			Enum.Material.Wood
		)
	end
	banner(model, frame * CFrame.new(2.2, 0.4, 1.8), pad.level)
	if pad.level >= 3 then
		local brazier = part(
			model,
			Vector3.new(1.2, 1.2, 1.2),
			frame * CFrame.new(-2.1, 1.2, 1.8),
			IRON,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		brazier.CFrame = frame * CFrame.new(-2.1, 1.2, 1.8) * CFrame.Angles(0, 0, math.rad(90))
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 6
		fire.Parent = brazier
	end
	-- The archer himself, standing behind the pavise.
	if Rigs.isReady() then
		local rig = Rigs.make("post_archer")
		local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local height = humanoid.HipHeight + root.Size.Y / 2
		rig:PivotTo(frame * CFrame.new(0, 0.4 + height, 0.4))
		root.Anchored = true
		for _, descendant in rig:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.CanCollide = false
				descendant.CanQuery = false
			end
		end
		rig.Parent = model
		pad.turret = rig
		pad.shooter = root
	end
end

local function buildBallista(pad: PadState, model: Model, frame: CFrame)
	part(model, Vector3.new(5, 0.5, 5), frame * CFrame.new(0, 0.25, 0), DARK_WOOD, Enum.Material.WoodPlanks)
	part(model, Vector3.new(0.8, 2.2, 0.8), frame * CFrame.new(0, 1.5, 0), WOOD, Enum.Material.Wood)
	local turret = Instance.new("Model")
	turret.Name = "Turret"
	local head = frame * CFrame.new(0, 2.9, 0)
	local metal = if pad.level >= 3 then GOLD elseif pad.level >= 2 then Color3.fromRGB(150, 154, 160) else IRON
	local stock = part(turret, Vector3.new(0.9, 0.6, 6), head, WOOD, Enum.Material.Wood)
	part(turret, Vector3.new(1.0, 0.7, 1.0), head * CFrame.new(0, 0, -2.6), metal, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		part(
			turret,
			Vector3.new(3.4, 0.35, 0.35),
			head * CFrame.new(side * 1.8, 0, -2.2) * CFrame.Angles(0, side * math.rad(-18), 0),
			DARK_WOOD,
			Enum.Material.Wood
		)
	end
	part(
		turret,
		Vector3.new(6.2, 0.06, 0.06),
		head * CFrame.new(0, 0.1, -1.4),
		Color3.fromRGB(220, 212, 190),
		Enum.Material.Fabric
	)
	part(turret, Vector3.new(0.2, 0.2, 5), head * CFrame.new(0, 0.42, -0.8), IRON, Enum.Material.Metal)
	turret.PrimaryPart = stock
	turret.Parent = model
	pad.turret = turret
	pad.shooter = stock
	banner(model, frame * CFrame.new(2.2, 0.5, 2), pad.level)
end

local function buildOil(pad: PadState, model: Model, frame: CFrame)
	-- A cauldron on an iron tripod over a fire, at the lip of the wall above the gate.
	for i = 0, 2 do
		local angle = i * math.pi * 2 / 3
		part(
			model,
			Vector3.new(0.25, 3.4, 0.25),
			frame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 1.6, -1.3) * CFrame.Angles(math.rad(-15), 0, 0),
			IRON,
			Enum.Material.Metal
		)
	end
	local size = 2.4 + 0.3 * pad.level
	local pot = part(
		model,
		Vector3.new(size * 0.8, size, size),
		frame * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(34, 34, 38),
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	part(
		model,
		Vector3.new(0.2, size * 0.92, size * 0.92),
		frame * CFrame.new(0, 2.6 + size * 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(70, 46, 16),
		Enum.Material.Glass,
		Enum.PartType.Cylinder
	)
	local embers = part(
		model,
		Vector3.new(1.4, 0.4, 1.4),
		frame * CFrame.new(0, 0.6, 0),
		Color3.fromRGB(255, 120, 40),
		Enum.Material.Neon
	)
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 8
	fire.Parent = embers
	local steam = Instance.new("Smoke")
	steam.Color = Color3.fromRGB(220, 220, 220)
	steam.Opacity = 0.15
	steam.RiseVelocity = 4
	steam.Size = 2
	steam.Parent = pot
	banner(model, frame * CFrame.new(2.4, 0.2, 1.6), pad.level)
	pad.shooter = pot
end

local function buildCaltrops(pad: PadState, model: Model, frame: CFrame)
	local level = pad.built and pad.built.levels[pad.level]
	local radius = if level then level.radius * 0.7 else 6
	local count = 12 + 6 * pad.level
	local rng = Random.new(#pad.id * 97 + pad.level)
	for _ = 1, count do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(rng:NextNumber()) * radius
		local spot = frame * CFrame.new(math.cos(angle) * distance, 0.25, math.sin(angle) * distance)
		for k = 0, 2 do
			part(
				model,
				Vector3.new(0.12, 0.7, 0.12),
				spot * CFrame.Angles(0, k * math.rad(120) + angle, 0) * CFrame.Angles(math.rad(55), 0, 0),
				IRON,
				Enum.Material.CorrodedMetal
			)
		end
	end
	-- A few stakes at the edge so knights can see where the field is spiked.
	for i = 0, 3 do
		local angle = i * math.pi / 2 + math.pi / 4
		part(
			model,
			Vector3.new(0.3, 2.2, 0.3),
			frame
				* CFrame.new(math.cos(angle) * radius, 1.1, math.sin(angle) * radius)
				* CFrame.Angles(math.rad(20), 0, 0),
			WOOD,
			Enum.Material.Wood
		)
	end
	pad.shooter = pad.part
end

-- An empty pad glows and says BUILD with its cheapest price when something can
-- be built on it now, or names the wave it opens at; a built pad shows no marker.
local function refreshMarker(pad: PadState, cheapest: number?)
	local canBuild = cheapest ~= nil
	local marker = pad.marker
	if marker and marker:IsA("BillboardGui") then
		marker.Enabled = pad.built == nil
		local label = marker:FindFirstChildOfClass("TextLabel")
		if label then
			local soonest = math.huge
			for _, defense in defensesFor(pad.kind) do
				soonest = math.min(soonest, defense.unlockWave)
			end
			label.Text = if cheapest then `⚒ BUILD · {cheapest}g` else `🔒 WAVE {soonest}`
			label.TextColor3 = if canBuild then GOLD else Color3.fromRGB(190, 180, 160)
		end
	end
	for _, child in pad.part:GetChildren() do
		if child:IsA("BasePart") and child.Name == "Glow" then
			child.Transparency = if pad.built == nil and canBuild then 0.15 else 1
		end
	end
end

local function rebuildModel(pad: PadState)
	if pad.model then
		pad.model:Destroy()
		pad.model = nil
	end
	pad.turret = nil
	pad.shooter = nil
	local defense = pad.built
	if not defense then
		return
	end
	local model = Instance.new("Model")
	model.Name = defense.name
	local frame = CFrame.lookAt(pad.position, pad.position + pad.facing)
	if defense.id == "archer_post" then
		buildArcherPost(pad, model, frame)
	elseif defense.id == "ballista" then
		buildBallista(pad, model, frame)
	elseif defense.id == "boiling_oil" then
		buildOil(pad, model, frame)
	else
		buildCaltrops(pad, model, frame)
	end
	model.Parent = folder
	pad.model = model
end

local function refreshPrompts(pad: PadState)
	for _, prompt in pad.prompts do
		prompt:Destroy()
	end
	table.clear(pad.prompts)
	local options: { { defense: Defenses.Defense, level: number } } = {}
	if pad.built then
		local nextLevel = pad.level + 1
		if pad.built.levels[nextLevel] then
			table.insert(options, { defense = pad.built, level = nextLevel })
		end
	else
		for _, defense in defensesFor(pad.kind) do
			if defense.unlockWave <= currentWave() then
				table.insert(options, { defense = defense, level = 1 })
			end
		end
	end
	for i, option in options do
		local keys = KEYS[i]
		if not keys then
			break
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = if option.level == 1
			then `Build {option.defense.name}`
			else `Upgrade {option.defense.name} to Lv {option.level}`
		prompt.ObjectText = `{option.defense.levels[option.level].price} gold`
		prompt.KeyboardKeyCode = keys.keyboard
		prompt.GamepadKeyCode = keys.gamepad
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, (i - 1) * 72)
		prompt:SetAttribute("Defense", option.defense.id)
		prompt.Triggered:Connect(function(player)
			DefenseService.build(player, pad, option.defense, option.level)
		end)
		prompt.Parent = pad.part:FindFirstChild("PromptPoint")
		table.insert(pad.prompts, prompt)
	end
	local cheapest: number? = nil
	if not pad.built then
		for _, option in options do
			local price = option.defense.levels[option.level].price
			cheapest = math.min(cheapest or price, price)
		end
	end
	refreshMarker(pad, cheapest)
end

-- Builds or upgrades a defence on a pad for a knight.
function DefenseService.build(player: Player, pad: PadState, defense: Defenses.Defense, level: number)
	local stats = defense.levels[level]
	local valid = stats ~= nil
		and defense.padKind == pad.kind
		and defense.unlockWave <= currentWave()
		and (
			(level == 1 and pad.built == nil)
			or (pad.built ~= nil and pad.built.id == defense.id and pad.level + 1 == level)
		)
	if not valid then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or (root.Position - pad.position).Magnitude > 16 then
		return
	end
	if not PlayerDataService.trySpend(player, stats.price) then
		Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, `Not enough gold ({stats.price} needed)`)
		return
	end
	pad.built = defense
	pad.level = level
	if level == 1 then
		pad.owner = player
	end
	pad.nextShot = 0
	pad.part:SetAttribute("Built", defense.id)
	pad.part:SetAttribute("Level", level)
	rebuildModel(pad)
	refreshPrompts(pad)
	Remotes.Effect:FireAllClients("build", pad.position)
	Remotes.Notify:FireClient(
		player,
		StateNames.Notify.TOAST,
		if level == 1 then `{defense.name} built!` else `{defense.name} upgraded to level {level}!`
	)
end

local function aimTurret(pad: PadState, target: Vector3)
	local turret = pad.turret
	if not turret then
		return
	end
	local pivot = turret:GetPivot()
	local flat = Vector3.new(target.X, pivot.Position.Y, target.Z)
	if (flat - pivot.Position).Magnitude > 0.5 then
		turret:PivotTo(CFrame.lookAt(pivot.Position, flat))
	end
end

local function fire(pad: PadState, now: number)
	local defense = pad.built
	if not defense then
		return
	end
	local stats = defense.levels[pad.level]
	if now < pad.nextShot then
		return
	end
	local id = defense.id
	if id == "caltrops" then
		pad.nextShot = now + CALTROP_TICK
		for _, enemy in CombatService.within(CombatService.enemies(), pad.position, stats.radius) do
			if enemy.root.Position.Y < 8 then
				enemy.slowUntil = now + CALTROP_TICK + 0.2
				enemy.slow = stats.slow
				CombatService.damageEnemy(enemy, stats.damage * CALTROP_TICK, 0, nil, pad.owner, 1, nil, nil)
			end
		end
		return
	end
	if id == "boiling_oil" then
		local front = v(MapLayout.GATE_FRONT)
		local victims = CombatService.within(CombatService.enemies(), front, stats.radius)
		if #victims == 0 then
			return
		end
		pad.nextShot = now + stats.cooldown
		Remotes.Effect:FireAllClients("oil", front)
		task.delay(0.6, function()
			for _, enemy in CombatService.within(CombatService.enemies(), front, stats.radius) do
				CombatService.damageEnemy(enemy, stats.damage, 0.5, nil, pad.owner, 1, nil, nil)
			end
		end)
		return
	end
	-- Archer posts and ballistas: shoot the nearest invader in range.
	local from = if pad.shooter
		then pad.shooter.Position + Vector3.new(0, 1.2, 0)
		else pad.position + Vector3.new(0, 4, 0)
	local target = CombatService.nearest(CombatService.enemies(), from, stats.range)
	if not target then
		return
	end
	pad.nextShot = now + stats.cooldown
	local to = target.root.Position
	aimTurret(pad, to)
	local isBallista = id == "ballista"
	local speed = if isBallista then BALLISTA_SPEED else ARROW_SPEED
	local duration = (to - from).Magnitude / speed
	Remotes.Projectile:FireAllClients(if isBallista then "ballista" else "arrow", from, to, duration)
	task.delay(duration, function()
		CombatService.damageEnemy(
			target,
			stats.damage,
			if isBallista then 0.5 else 0,
			nil,
			pad.owner,
			1,
			from,
			if isBallista then 20 else 0
		)
		if isBallista and stats.pierce > 1 then
			local others = CombatService.within(CombatService.enemies(), to, BALLISTA_SPLASH)
			local hits = 1
			for _, other in others do
				if other ~= target and hits < stats.pierce then
					hits += 1
					CombatService.damageEnemy(other, stats.damage * 0.7, 0.5, nil, pad.owner, 1, from, 14)
				end
			end
		end
	end)
end

local function makePad(info: MapLayout.Pad): PadState
	local position = v(info.position)
	local outward = if math.abs(position.X) >= MapLayout.WALL.maxX - MapLayout.WALL_THICKNESS
		then Vector3.new(math.sign(position.X), 0, 0)
		else Vector3.new(0, 0, -1)
	local slab = Instance.new("Part")
	slab.Name = info.id
	slab.Anchored = true
	slab.CanCollide = false
	slab.CanTouch = false
	slab.Size = Vector3.new(PAD_SIZE, 0.3, PAD_SIZE)
	slab.CFrame = CFrame.lookAt(position + Vector3.new(0, 0.15, 0), position + Vector3.new(0, 0.15, 0) + outward)
	slab.Color = Color3.fromRGB(60, 56, 52)
	slab.Material = Enum.Material.Slate
	slab:SetAttribute("PadId", info.id)
	slab:SetAttribute("PadKind", info.kind)
	slab:SetAttribute("Built", "")
	slab:SetAttribute("Level", 0)
	-- A glowing gold border marks an empty pad.
	for i = 0, 3 do
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.CanTouch = false
		glow.CastShadow = false
		glow.Material = Enum.Material.Neon
		glow.Color = GOLD
		glow.Size = Vector3.new(PAD_SIZE, 0.12, 0.3)
		glow.CFrame = slab.CFrame * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0.2, PAD_SIZE / 2 - 0.15)
		glow.Parent = slab
	end
	local promptPoint = Instance.new("Attachment")
	promptPoint.Name = "PromptPoint"
	promptPoint.Position = Vector3.new(0, 3, 0)
	promptPoint.Parent = slab
	local marker = Instance.new("BillboardGui")
	marker.Name = "Marker"
	-- Sized in pixels so it stays small up close, and hidden far away so the
	-- pads across the castle do not clutter the screen.
	marker.Size = UDim2.fromOffset(150, 34)
	marker.StudsOffset = Vector3.new(0, 5.5, 0)
	marker.MaxDistance = 55
	marker.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "⚒ BUILD"
	label.TextColor3 = GOLD
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.FontFace = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold)
	label.Parent = marker
	marker.Parent = slab
	slab.Parent = folder
	return {
		id = info.id,
		kind = info.kind,
		part = slab,
		position = position,
		facing = outward,
		built = nil,
		level = 0,
		owner = nil,
		model = nil,
		shooter = nil,
		turret = nil,
		nextShot = 0,
		prompts = {},
		marker = marker,
	}
end

-- Clears every pad (a new siege).
function DefenseService.reset()
	for _, pad in pads do
		pad.built = nil
		pad.level = 0
		pad.owner = nil
		pad.part:SetAttribute("Built", "")
		pad.part:SetAttribute("Level", 0)
		rebuildModel(pad)
		refreshPrompts(pad)
	end
end

function DefenseService.Init()
	folder = Instance.new("Folder")
	folder.Name = "BuildPads"
	folder.Parent = workspace
	for _, info in MapLayout.PADS do
		local pad = makePad(info)
		table.insert(pads, pad)
		refreshPrompts(pad)
	end
	State:GetAttributeChangedSignal(StateNames.WAVE):Connect(function()
		for _, pad in pads do
			refreshPrompts(pad)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for _, pad in pads do
			if pad.owner == player then
				pad.owner = nil
			end
		end
	end)
end

function DefenseService.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local now = os.clock()
		for _, pad in pads do
			if pad.built then
				local ok, err = pcall(fire, pad, now)
				if not ok then
					warn(`[DefenseService] {pad.id}: {err}`)
				end
			end
		end
	end)
end

return DefenseService
