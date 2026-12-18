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
local Surfaces = require(script.Parent.Parent.world.Surfaces)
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

local ROPE = Color3.fromRGB(176, 156, 118)
local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- turns a cylinder's axis (local X) to point up
local ALONG = CFrame.Angles(0, math.pi / 2, 0) -- turns a cylinder's axis to run front to back

-- One anchored, non-colliding piece of a defence model. `material` is a surface
-- name from world/Surfaces or a plain Enum.Material.
local function part(
	parent: Instance,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: string | Enum.Material,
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
	if typeof(material) == "string" then
		Surfaces.apply(p, material)
	else
		p.Material = material
	end
	p.CastShadow = size.Magnitude > 2
	p.Parent = parent
	return p
end

-- A timber beam from `a` to `b` (points in `frame`'s space).
local function beam(
	parent: Instance,
	frame: CFrame,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	material: string
): Part
	return part(
		parent,
		Vector3.new(thickness, thickness, (b - a).Magnitude),
		frame * CFrame.lookAt((a + b) / 2, b),
		color,
		material
	)
end

-- Two bands meeting in a point (a heraldic chevron) on a face whose front is
-- -Z of `face`, with its apex `apex` above the face's centre.
local function chevron(parent: Instance, face: CFrame, apex: number, length: number, width: number, color: Color3)
	for i, sign in { -1, 1 } do
		local center = Vector3.new(
			sign * math.cos(math.rad(40)) * length / 2,
			apex - math.sin(math.rad(40)) * length / 2,
			-0.006 * i
		)
		part(
			parent,
			Vector3.new(width, length, 0.04),
			face * CFrame.new(center) * CFrame.Angles(0, 0, sign * math.rad(50)),
			color,
			"wool"
		)
	end
end

-- A banner hanging from the crossbar of a pole: blue, with a gold hem from
-- level 2, and a gold chevron and finial at level 3 (4 to 7 parts).
local function banner(parent: Instance, base: CFrame, level: number)
	local height = 6
	part(
		parent,
		Vector3.new(height, 0.22, 0.22),
		base * CFrame.new(0, height / 2, 0) * UPRIGHT,
		DARK_WOOD,
		"beam",
		Enum.PartType.Cylinder
	)
	part(parent, Vector3.new(1.9, 0.14, 0.14), base * CFrame.new(0, height - 0.3, -0.14), DARK_WOOD, "beam")
	local flag = base * CFrame.new(0, height - 0.3 - 1.25, -0.24)
	part(parent, Vector3.new(1.6, 2.4, 0.06), flag, C.ROYAL_BLUE, "wool")
	part(
		parent,
		Vector3.one * 0.3,
		base * CFrame.new(0, height + 0.12, 0),
		if level >= 3 then C.GOLD else IRON,
		"steel",
		Enum.PartType.Ball
	)
	if level >= 2 then
		part(parent, Vector3.new(1.6, 0.18, 0.04), flag * CFrame.new(0, -1.11, -0.05), C.GOLD, "wool")
	end
	if level >= 3 then
		chevron(parent, flag * CFrame.new(0, 0, -0.05), 0.5, 0.9, 0.16, C.GOLD)
	end
end

-- A timber tower: four posts on the wall walk with braces, a plank deck at
-- head height that knights walk under, a plank breastwork with a painted
-- pavise and a ladder. Level 2 adds cross braces, side walls and an arrow
-- barrel; level 3 a slate roof and a brazier. The archer stands on the deck.
local function buildArcherPost(pad: PadState, model: Model, frame: CFrame)
	local level = pad.level
	local deck = 6 -- centre of the deck planks
	local floor = deck + 0.15
	local roofed = level >= 3
	local postTop = if roofed then deck + 4.4 else deck + 1.35
	local c = 2.35 -- the posts' distance from the middle
	for _, x in { -c, c } do
		for _, z in { -c, c } do
			part(model, Vector3.new(0.45, postTop, 0.45), frame * CFrame.new(x, postTop / 2, z), WOOD, "beam")
		end
	end
	part(model, Vector3.new(5.4, 0.3, 5.4), frame * CFrame.new(0, deck, 0), WOOD, "planks")
	for _, z in { -c, c } do
		part(model, Vector3.new(5.4, 0.4, 0.35), frame * CFrame.new(0, deck - 0.35, z), DARK_WOOD, "beam")
	end
	-- Braces on the sides, crossed from level 2, and one across the front.
	for _, x in { -c, c } do
		beam(model, frame, Vector3.new(x, 0.5, -c), Vector3.new(x, deck - 0.55, c), 0.3, DARK_WOOD, "beam")
		if level >= 2 then
			beam(model, frame, Vector3.new(x, 0.5, c), Vector3.new(x, deck - 0.55, -c), 0.3, DARK_WOOD, "beam")
		end
	end
	if level >= 2 then
		beam(model, frame, Vector3.new(-c, 0.5, -c), Vector3.new(c, deck - 0.55, -c), 0.3, DARK_WOOD, "beam")
	end
	-- The breastwork in front, with a pavise painted in Ravenhold's colours.
	part(model, Vector3.new(4.3, 1.2, 0.2), frame * CFrame.new(0, floor + 0.6, -c), WOOD, "planks")
	local pavise = frame * CFrame.new(0, floor + 0.95, -c - 0.2)
	part(model, Vector3.new(1.5, 1.9, 0.18), pavise, C.ROYAL_BLUE, "planks")
	part(model, Vector3.new(0.32, 1.9, 0.04), pavise * CFrame.new(0, 0, -0.1), C.GOLD, "wool")
	-- Side rails, or plank walls from level 2.
	for _, x in { -c, c } do
		if level >= 2 then
			part(model, Vector3.new(0.2, 1.2, 4.3), frame * CFrame.new(x, floor + 0.6, 0), WOOD, "planks")
		else
			part(model, Vector3.new(0.2, 0.2, 4.3), frame * CFrame.new(x, floor + 1.1, 0), DARK_WOOD, "beam")
		end
	end
	-- A ladder up the back.
	for _, x in { 0.75, 1.55 } do
		part(
			model,
			Vector3.new(0.16, floor + 0.5, 0.16),
			frame * CFrame.new(x, (floor + 0.5) / 2, c + 0.3),
			DARK_WOOD,
			"beam"
		)
	end
	for i = 1, 5 do
		part(model, Vector3.new(0.8, 0.1, 0.1), frame * CFrame.new(1.15, 1.1 * i - 0.1, c + 0.3), DARK_WOOD, "beam")
	end
	if level >= 2 then
		-- A barrel of arrows in the back corner.
		part(
			model,
			Vector3.new(0.9, 0.7, 0.7),
			frame * CFrame.new(1.7, floor + 0.45, 1.6) * UPRIGHT,
			WOOD,
			"planks",
			Enum.PartType.Cylinder
		)
		part(
			model,
			Vector3.new(0.35, 0.5, 0.5),
			frame * CFrame.new(1.7, floor + 1.05, 1.6) * UPRIGHT,
			C.WHITE,
			Enum.Material.Fabric,
			Enum.PartType.Cylinder
		)
	end
	if roofed then
		-- A gabled slate roof on two plates, the ridge running side to side.
		local eave = postTop - 0.1
		local rise, run = 1.6, c + 0.55
		local slope = math.sqrt(rise * rise + run * run)
		local pitch = math.atan2(rise, run)
		for _, z in { -c, c } do
			part(model, Vector3.new(5.4, 0.4, 0.4), frame * CFrame.new(0, postTop, z), DARK_WOOD, "beam")
		end
		for _, sign in { -1, 1 } do
			part(
				model,
				Vector3.new(6.0, 0.2, slope + 0.1),
				frame * CFrame.new(0, eave + rise / 2, sign * run / 2) * CFrame.Angles(sign * pitch, 0, 0),
				Color3.fromRGB(120, 118, 116),
				"slateRoof"
			)
			part(
				model,
				Vector3.new(0.3, rise, 0.3),
				frame * CFrame.new(sign * c, eave + rise / 2, 0),
				DARK_WOOD,
				"beam"
			)
		end
		part(model, Vector3.new(6.2, 0.3, 0.3), frame * CFrame.new(0, eave + rise, 0), DARK_WOOD, "beam")
		banner(model, frame * CFrame.new(2.6, eave + rise, 0), level)
		-- A brazier on the deck for fire arrows.
		local brazier = part(
			model,
			Vector3.new(0.6, 1.0, 1.0),
			frame * CFrame.new(-1.7, floor + 0.9, 1.6) * UPRIGHT,
			IRON,
			"iron",
			Enum.PartType.Cylinder
		)
		part(model, Vector3.new(0.15, 0.6, 0.15), frame * CFrame.new(-1.7, floor + 0.3, 1.6), IRON, "iron")
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 6
		fire.Parent = brazier
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 150, 70)
		light.Range = 12
		light.Brightness = 1.5
		light.Parent = brazier
	else
		banner(model, frame * CFrame.new(-1.9, floor, 1.9), level)
	end
	-- The archer himself, standing on the deck behind the breastwork.
	if Rigs.isReady() then
		local rig = Rigs.make("post_archer")
		local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local height = humanoid.HipHeight + root.Size.Y / 2
		rig:PivotTo(frame * CFrame.new(0, floor + height, 0.4))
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

-- A torsion ballista on a turntable: a plank deck, a post on four raking legs
-- and an iron turntable; on top the Turret (it turns to aim, pivoting on its
-- stock) with a banded front frame, rope skeins, swept-back arms, a drawn
-- string, a loaded bolt and a winch. Level 2 adds a rack of spare bolts,
-- level 3 a mantlet in front. Fittings turn steel at level 2 and gilt at 3.
local function buildBallista(pad: PadState, model: Model, frame: CFrame)
	local level = pad.level
	part(model, Vector3.new(5, 0.4, 5), frame * CFrame.new(0, 0.2, 0), DARK_WOOD, "planks")
	part(
		model,
		Vector3.new(1.9, 1.0, 1.0),
		frame * CFrame.new(0, 1.35, 0) * UPRIGHT,
		WOOD,
		"beam",
		Enum.PartType.Cylinder
	)
	for i = 0, 3 do
		local angle = i * math.pi / 2 + math.pi / 4
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		beam(
			model,
			frame,
			out * 1.7 + Vector3.new(0, 0.4, 0),
			out * 0.4 + Vector3.new(0, 1.9, 0),
			0.3,
			DARK_WOOD,
			"beam"
		)
	end
	part(
		model,
		Vector3.new(0.2, 1.6, 1.6),
		frame * CFrame.new(0, 2.4, 0) * UPRIGHT,
		IRON,
		"iron",
		Enum.PartType.Cylinder
	)
	local turret = Instance.new("Model")
	turret.Name = "Turret"
	local head = frame * CFrame.new(0, 2.9, 0)
	local metal = if level >= 3 then C.GOLD elseif level >= 2 then Color3.fromRGB(150, 154, 160) else IRON
	local stock = part(turret, Vector3.new(0.9, 0.6, 6), head, WOOD, "beam")
	part(turret, Vector3.new(0.9, 0.3, 1.1), head * CFrame.new(0, -0.42, 0.3), DARK_WOOD, "beam") -- yoke
	for _, z in { -1.0, 1.2 } do
		part(turret, Vector3.new(0.96, 0.66, 0.15), head * CFrame.new(0, 0, z), metal, "iron")
	end
	-- The front frame, banded in iron, with a rope skein either side.
	part(turret, Vector3.new(1.4, 1.1, 0.9), head * CFrame.new(0, 0.1, -2.6), DARK_WOOD, "beam")
	for _, y in { -0.3, 0.5 } do
		part(turret, Vector3.new(1.46, 0.12, 0.96), head * CFrame.new(0, y, -2.6), metal, "iron")
	end
	local claw = Vector3.new(0, 0.42, 0.6)
	part(turret, Vector3.new(0.3, 0.2, 0.4), head * CFrame.new(claw), IRON, "iron")
	for _, side in { -1, 1 } do
		part(
			turret,
			Vector3.new(1.3, 0.42, 0.42),
			head * CFrame.new(side * 0.95, 0.1, -2.6) * UPRIGHT,
			ROPE,
			"wool",
			Enum.PartType.Cylinder
		)
		-- An arm from the skein, swept back, with an iron cap and the string to the claw.
		local armLength = 2.2
		local hinge = head * CFrame.new(side * 1.15, 0.1, -2.55) * CFrame.Angles(0, side * math.rad(-18), 0)
		part(
			turret,
			Vector3.new(armLength, 0.32, 0.32),
			hinge * CFrame.new(side * armLength / 2, 0, 0),
			DARK_WOOD,
			"beam"
		)
		local tip = hinge * CFrame.new(side * armLength, 0, 0)
		part(turret, Vector3.new(0.25, 0.38, 0.38), tip, metal, "iron")
		local tipLocal = head:PointToObjectSpace(tip.Position)
		beam(turret, head, tipLocal, claw, 0.06, ROPE, "wool")
	end
	-- The bolt on the stock: a shaft, an iron head and vanes.
	part(
		turret,
		Vector3.new(4.0, 0.16, 0.16),
		head * CFrame.new(0, 0.4, -1.4) * ALONG,
		WOOD,
		"beam",
		Enum.PartType.Cylinder
	)
	part(
		turret,
		Vector3.new(0.24, 0.24, 0.5),
		head * CFrame.new(0, 0.4, -3.55) * CFrame.Angles(0, 0, math.rad(45)),
		IRON,
		"iron"
	)
	part(turret, Vector3.new(0.04, 0.3, 0.5), head * CFrame.new(0, 0.55, 0.4), C.WHITE, Enum.Material.Fabric)
	-- The winch at the back, with two cranks.
	part(
		turret,
		Vector3.new(1.4, 0.45, 0.45),
		head * CFrame.new(0, 0.05, 2.6),
		DARK_WOOD,
		"beam",
		Enum.PartType.Cylinder
	)
	for _, side in { -1, 1 } do
		part(turret, Vector3.new(0.12, 0.6, 0.12), head * CFrame.new(side * 0.75, 0.25, 2.6), IRON, "iron")
	end
	turret.PrimaryPart = stock
	turret.Parent = model
	pad.turret = turret
	pad.shooter = stock
	if level >= 2 then
		-- Spare bolts on a rack at the back.
		for _, x in { -0.9, 0.9 } do
			part(model, Vector3.new(0.3, 0.6, 0.9), frame * CFrame.new(x, 0.7, 2.1), DARK_WOOD, "beam")
		end
		for i = -1, 1 do
			part(
				model,
				Vector3.new(2.2, 0.16, 0.16),
				frame * CFrame.new(0, 1.08, 2.1 + 0.22 * i),
				WOOD,
				"beam",
				Enum.PartType.Cylinder
			)
		end
	end
	if level >= 3 then
		-- A mantlet of planks in front, banded in iron.
		part(model, Vector3.new(4.2, 1.3, 0.3), frame * CFrame.new(0, 1.05, -2.3), WOOD, "planks")
		part(model, Vector3.new(4.3, 0.12, 0.34), frame * CFrame.new(0, 1.4, -2.3), IRON, "iron")
	end
	-- In the back corner, turned so the flag stays over the deck.
	banner(model, frame * CFrame.new(2.5, 0.4, 2.5) * CFrame.Angles(0, math.rad(45), 0), level)
end

-- A cauldron of oil hung by chains from an iron tripod over a log fire in a ring
-- of stones, with firewood stacked behind. The pot grows with each level;
-- level 2 adds a chute that pours toward the gate, level 3 iron straps on it.
local function buildOil(pad: PadState, model: Model, frame: CFrame)
	local level = pad.level
	local stone = Color3.fromRGB(128, 124, 118)
	for i = 0, 5 do
		part(
			model,
			Vector3.new(0.6, 0.4, 0.5),
			frame * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0.2, -1.1),
			stone,
			"rubble"
		)
	end
	for i = 0, 2 do
		part(
			model,
			Vector3.new(1.6, 0.3, 0.3),
			frame * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, i * math.rad(60), 0),
			Color3.fromRGB(90, 70, 52),
			"bark",
			Enum.PartType.Cylinder
		)
	end
	local embers = part(
		model,
		Vector3.new(1.0, 0.2, 1.0),
		frame * CFrame.new(0, 0.3, 0),
		Color3.fromRGB(255, 120, 40),
		Enum.Material.Neon
	)
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 8
	fire.Parent = embers
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 60)
	light.Range = 14
	light.Brightness = 1.6
	light.Parent = embers
	-- The tripod: one leg behind, two in front either side of the chute.
	local apex = Vector3.new(0, 7, 0)
	for i = 0, 2 do
		local angle = math.pi / 2 + i * math.pi * 2 / 3
		beam(model, frame, Vector3.new(math.cos(angle) * 2.8, 0, math.sin(angle) * 2.8), apex, 0.22, IRON, "iron")
	end
	part(model, Vector3.new(0.4, 0.3, 0.4), frame * CFrame.new(apex), IRON, "iron")
	-- The pot: a straight-sided body on a round bottom, oil at the top. It is
	-- sized to clear the tripod's legs.
	local size = 1.8 + 0.25 * level
	local potY = 2.6
	local potTop = potY + 0.375 * size
	local pot = part(
		model,
		Vector3.new(0.55 * size, size, size),
		frame * CFrame.new(0, potY + 0.1 * size, 0) * UPRIGHT,
		Color3.fromRGB(40, 40, 44),
		"iron",
		Enum.PartType.Cylinder
	)
	part(
		model,
		Vector3.one * 0.96 * size,
		frame * CFrame.new(0, potY - 0.15 * size, 0),
		Color3.fromRGB(40, 40, 44),
		"iron",
		Enum.PartType.Ball
	)
	part(
		model,
		Vector3.new(0.04, 0.92 * size, 0.92 * size),
		frame * CFrame.new(0, potTop + 0.01, 0) * UPRIGHT,
		Color3.fromRGB(70, 46, 16),
		Enum.Material.Glass,
		Enum.PartType.Cylinder
	)
	-- Lugs either side, chained to a ring under the apex.
	local ring = Vector3.new(0, potTop + 0.9, 0)
	for _, side in { -1, 1 } do
		local lug = Vector3.new(side * (size / 2 + 0.08), potTop - 0.15, 0)
		part(model, Vector3.new(0.18, 0.25, 0.3), frame * CFrame.new(lug), IRON, "iron")
		beam(model, frame, lug + Vector3.new(0, 0.12, 0), ring, 0.08, IRON, "iron")
	end
	beam(model, frame, ring, apex, 0.1, IRON, "iron")
	-- Firewood stacked behind.
	for _, spot in { Vector3.new(-1.3, 0.18, 2.0), Vector3.new(-1.3, 0.18, 2.4), Vector3.new(-1.3, 0.48, 2.2) } do
		part(
			model,
			Vector3.new(1.6, 0.35, 0.35),
			frame * CFrame.new(spot),
			Color3.fromRGB(90, 70, 52),
			"bark",
			Enum.PartType.Cylinder
		)
	end
	if level >= 2 then
		-- A plank chute from under the pot's lip down toward the gate.
		local chute = frame * CFrame.new(0, 2.2, -1.9) * CFrame.Angles(math.rad(-15), 0, 0)
		part(model, Vector3.new(0.9, 0.12, 2.0), chute, WOOD, "planks")
		for _, side in { -1, 1 } do
			part(model, Vector3.new(0.1, 0.35, 2.0), chute * CFrame.new(side * 0.45, 0.12, 0), DARK_WOOD, "planks")
		end
		if level >= 3 then
			for _, z in { -0.5, 0.5 } do
				part(model, Vector3.new(1.04, 0.06, 0.14), chute * CFrame.new(0, 0.3, z), IRON, "iron")
			end
		end
	end
	local steam = Instance.new("Smoke")
	steam.Color = Color3.fromRGB(220, 220, 220)
	steam.Opacity = 0.15
	steam.RiseVelocity = 4
	steam.Size = 2
	steam.Parent = pot
	banner(model, frame * CFrame.new(2.3, 0.3, 2.1), level)
	pad.shooter = pot
end

-- Caltrops scattered over the road, each four iron points so one always
-- stands up (tetrahedral: the three lower legs point 19.5 degrees below level),
-- and four stakes marking the spiked ground. 4 parts per caltrop, at most 76.
local function buildCaltrops(pad: PadState, model: Model, frame: CFrame)
	local level = pad.built and pad.built.levels[pad.level]
	local radius = if level then level.radius * 0.7 else 6
	local count = 9 + 3 * pad.level
	local rng = Random.new(#pad.id * 97 + pad.level)
	local leg = 0.7
	local drop = math.asin(1 / 3)
	for _ = 1, count do
		local angle = rng:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(rng:NextNumber()) * radius
		local center = frame
			* CFrame.new(math.cos(angle) * distance, leg * math.sin(drop), math.sin(angle) * distance)
			* CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
		part(model, Vector3.new(0.09, leg, 0.09), center * CFrame.new(0, leg / 2, 0), IRON, "iron")
		for k = 0, 2 do
			local around = k * math.pi * 2 / 3
			local dir =
				Vector3.new(math.cos(drop) * math.cos(around), -math.sin(drop), math.cos(drop) * math.sin(around))
			part(model, Vector3.new(0.09, 0.09, leg), center * CFrame.lookAt(dir * leg / 2, dir * leg), IRON, "iron")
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
			"beam"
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
	slab.Color = Color3.fromRGB(112, 106, 98)
	Surfaces.apply(slab, "flagstone")
	-- A kerb of rough stone, flush with the flags, frames the pad.
	for i = 0, 3 do
		local edge = Instance.new("Part")
		edge.Name = "Edge"
		edge.Anchored = true
		edge.CanCollide = false
		edge.CanQuery = false
		edge.CanTouch = false
		edge.Color = Color3.fromRGB(96, 90, 84)
		Surfaces.apply(edge, "rubble")
		edge.Size = Vector3.new(if i % 2 == 0 then PAD_SIZE else PAD_SIZE - 1, 0.32, 0.5)
		edge.CFrame = slab.CFrame * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0.01, PAD_SIZE / 2 - 0.25)
		edge.Parent = slab
	end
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
