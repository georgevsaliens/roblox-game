--!strict
-- Part-built medieval weapons, used both as knights' Tools and in NPCs' hands.
--
-- Every weapon is built around a grip part named "Handle" at the hand. In the
-- handle's space +Z points along the weapon (up the blade or haft), -X points
-- forward (the edge, the way a bow shoots) and +Y to the holder's right.
-- WeaponModels.GRIP is the Tool.Grip that makes a character hold it that way.

local WeaponModels = {}

WeaponModels.GRIP = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(0, 0, 1))

local STEEL = Color3.fromRGB(176, 180, 186)
local DARK_STEEL = Color3.fromRGB(58, 60, 66)
local IRON = Color3.fromRGB(104, 106, 112)
local LEATHER = Color3.fromRGB(78, 50, 32)
local WOOD = Color3.fromRGB(112, 78, 46)
local DARK_WOOD = Color3.fromRGB(70, 46, 28)
local GOLD = Color3.fromRGB(206, 164, 52)
local ROYAL_BLUE = Color3.fromRGB(30, 54, 128)
local BLOOD = Color3.fromRGB(110, 16, 20)
local STRING = Color3.fromRGB(222, 214, 190)
local FEATHER = Color3.fromRGB(236, 232, 224)

type Builder = {
	model: Model,
	handle: Part,
}

local function newPart(size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return part
end

local function start(name: string, gripLength: number, gripColor: Color3): Builder
	local model = Instance.new("Model")
	model.Name = name
	local handle = newPart(Vector3.new(0.26, 0.26, gripLength), gripColor, Enum.Material.Fabric)
	handle.Name = "Handle"
	handle.CFrame = CFrame.new()
	handle.Parent = model
	model.PrimaryPart = handle
	return { model = model, handle = handle }
end

-- Adds a piece at `cframe` in the handle's space.
local function add(
	b: Builder,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local part = newPart(size, color, material, shape)
	part.CFrame = cframe
	part.Parent = b.model
	return part
end

-- A cylinder whose length runs along the handle's Z axis.
local function rod(
	b: Builder,
	length: number,
	thickness: number,
	z: number,
	color: Color3,
	material: Enum.Material
): Part
	return add(
		b,
		Vector3.new(length, thickness, thickness),
		CFrame.new(0, 0, z) * CFrame.Angles(0, math.rad(90), 0),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

local function ball(b: Builder, diameter: number, position: Vector3, color: Color3, material: Enum.Material): Part
	return add(b, Vector3.one * diameter, CFrame.new(position), color, material, Enum.PartType.Ball)
end

-- A straight blade from `from` to `from + length` along Z, edge facing -X.
local function blade(b: Builder, from: number, length: number, width: number, color: Color3)
	local steel =
		add(b, Vector3.new(width, 0.1, length), CFrame.new(0, 0, from + length / 2), color, Enum.Material.Metal)
	steel.Reflectance = 0.15
	-- The tapering point: a wedge turned so it narrows along Z.
	local tip = add(
		b,
		Vector3.new(0.1, width * 0.9, width * 0.9),
		CFrame.new(0, 0, from + length + width * 0.45)
			* CFrame.Angles(0, math.rad(90), 0)
			* CFrame.Angles(math.rad(45), 0, 0),
		color,
		Enum.Material.Metal
	)
	tip.Reflectance = 0.15
	-- The fuller: a dark groove down the middle of the blade.
	add(
		b,
		Vector3.new(width * 0.18, 0.11, length * 0.75),
		CFrame.new(0, 0, from + length * 0.4),
		DARK_STEEL,
		Enum.Material.Metal
	)
end

local function sword(
	name: string,
	gripLength: number,
	bladeLength: number,
	bladeWidth: number,
	guard: Color3,
	grip: Color3
): Model
	local b = start(name, gripLength, grip)
	ball(b, 0.42, Vector3.new(0, 0, -gripLength / 2 - 0.15), guard, Enum.Material.Metal)
	add(
		b,
		Vector3.new(0.26, 1.5 + bladeWidth, 0.22),
		CFrame.new(0, 0, gripLength / 2 + 0.11),
		guard,
		Enum.Material.Metal
	)
	blade(b, gripLength / 2 + 0.22, bladeLength, bladeWidth, STEEL)
	return b.model
end

local function haft(name: string, below: number, above: number, color: Color3): Builder
	local b = start(name, 0.9, LEATHER)
	rod(b, below + above, 0.24, (above - below) / 2, color, Enum.Material.Wood)
	return b
end

local builders: { [string]: () -> Model } = {}

builders.arming_sword = function()
	return sword("Arming Sword", 1.0, 3.0, 0.34, IRON, LEATHER)
end

builders.longsword = function()
	return sword("Longsword", 1.5, 3.9, 0.36, STEEL, LEATHER)
end

builders.ravenhold_blade = function()
	local model = sword("Ravenhold Greatsword", 1.8, 4.8, 0.48, GOLD, ROYAL_BLUE)
	return model
end

builders.warlord_blade = function()
	return sword("Warlord's Blade", 1.8, 5.2, 0.52, BLOOD, Color3.fromRGB(20, 18, 20))
end

builders.flanged_mace = function()
	local b = haft("Flanged Mace", 0.5, 2.4, DARK_WOOD)
	local top = 2.4
	ball(b, 0.62, Vector3.new(0, 0, top), IRON, Enum.Material.Metal)
	for i = 0, 5 do
		local angle = i * math.pi / 3
		add(
			b,
			Vector3.new(0.08, 0.36, 0.8),
			CFrame.new(0, 0, top) * CFrame.Angles(0, 0, angle) * CFrame.new(0, 0.32, 0),
			IRON,
			Enum.Material.Metal
		)
	end
	return b.model
end

builders.hand_axe = function()
	local b = haft("Axe", 0.4, 2.2, WOOD)
	add(b, Vector3.new(0.9, 0.12, 0.5), CFrame.new(-0.45, 0, 1.95), IRON, Enum.Material.Metal)
	add(b, Vector3.new(0.12, 0.12, 0.8), CFrame.new(-0.9, 0, 1.95), STEEL, Enum.Material.Metal)
	return b.model
end

builders.bearded_axe = function()
	local b = haft("Bearded Axe", 0.6, 3.4, DARK_WOOD)
	local top = 3.0
	add(b, Vector3.new(0.7, 0.14, 0.55), CFrame.new(-0.4, 0, top), IRON, Enum.Material.Metal)
	-- The "beard": the blade drops below the head, a long cutting edge.
	add(b, Vector3.new(0.5, 0.12, 1.4), CFrame.new(-0.95, 0, top - 0.35), STEEL, Enum.Material.Metal).Reflectance = 0.15
	add(b, Vector3.new(0.3, 0.16, 0.4), CFrame.new(0.25, 0, top), IRON, Enum.Material.Metal)
	return b.model
end

builders.halberd = function()
	local b = haft("Halberd", 2.2, 5.2, WOOD)
	local top = 4.6
	add(b, Vector3.new(1.1, 0.12, 1.1), CFrame.new(-0.6, 0, top), STEEL, Enum.Material.Metal).Reflectance = 0.15
	add(
		b,
		Vector3.new(0.6, 0.12, 0.2),
		CFrame.new(0.4, 0, top + 0.2) * CFrame.Angles(0, math.rad(-25), 0),
		IRON,
		Enum.Material.Metal
	)
	add(
		b,
		Vector3.new(0.14, 0.14, 1.3),
		CFrame.new(0, 0, top + 1.1) * CFrame.Angles(0, 0, math.rad(45)),
		STEEL,
		Enum.Material.Metal
	)
	return b.model
end

builders.war_hammer = function()
	local b = haft("War Hammer", 0.7, 3.6, DARK_WOOD)
	local top = 3.4
	add(b, Vector3.new(1.4, 0.62, 0.62), CFrame.new(-0.3, 0, top), IRON, Enum.Material.Metal)
	add(
		b,
		Vector3.new(0.7, 0.18, 0.18),
		CFrame.new(0.65, 0, top) * CFrame.Angles(0, 0, math.rad(45)),
		DARK_STEEL,
		Enum.Material.Metal
	)
	add(b, Vector3.new(0.3, 0.3, 0.6), CFrame.new(0, 0, top + 0.5), IRON, Enum.Material.Metal)
	return b.model
end

builders.spear = function()
	local b = haft("Spear", 2.4, 5.6, WOOD)
	local top = 5.6
	local head = add(
		b,
		Vector3.new(0.1, 0.55, 0.55),
		CFrame.new(0, 0, top + 0.35) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(45), 0, 0),
		STEEL,
		Enum.Material.Metal
	)
	head.Size = Vector3.new(0.08, 0.7, 0.7)
	rod(b, 0.4, 0.3, top - 0.1, IRON, Enum.Material.Metal)
	return b.model
end

builders.longbow = function()
	local b = start("Longbow", 0.7, LEATHER)
	-- Two limbs, each in three segments that curve back toward the string.
	local segments = { { 0.6, 0.06 }, { 1.4, 0.2 }, { 2.15, 0.42 } }
	for _, sign in { 1, -1 } do
		local lastZ, lastX = 0.35, 0
		for _, seg in segments do
			local z, x = seg[1] * 1.35, seg[2]
			local length = math.sqrt((z - lastZ) ^ 2 + (x - lastX) ^ 2)
			local mid = Vector3.new((x + lastX) / 2, 0, sign * (z + lastZ) / 2)
			local angle = math.atan2(x - lastX, z - lastZ)
			add(
				b,
				Vector3.new(0.16, 0.2, length + 0.05),
				CFrame.new(mid) * CFrame.Angles(0, sign * angle, 0),
				WOOD,
				Enum.Material.Wood
			)
			lastZ, lastX = z, x
		end
	end
	local tipZ, tipX = 2.15 * 1.35, 0.42
	add(b, Vector3.new(0.03, 0.03, tipZ * 2), CFrame.new(tipX, 0, 0), STRING, Enum.Material.Fabric)
	return b.model
end

builders.crossbow = function()
	local b = start("Arbalest", 0.5, LEATHER)
	-- The stock runs forward (-X) from the grip; the steel prod crosses it at the front.
	add(b, Vector3.new(2.6, 0.26, 0.3), CFrame.new(-1.0, 0, 0.3), DARK_WOOD, Enum.Material.Wood)
	add(b, Vector3.new(0.18, 2.4, 0.16), CFrame.new(-2.1, 0, 0.35), DARK_STEEL, Enum.Material.Metal)
	add(b, Vector3.new(0.9, 2.2, 0.03), CFrame.new(-1.65, 0, 0.42), STRING, Enum.Material.Fabric).Transparency = 0.2
	add(b, Vector3.new(1.4, 0.06, 0.06), CFrame.new(-1.4, 0, 0.5), FEATHER, Enum.Material.Wood)
	add(b, Vector3.new(0.3, 0.3, 0.3), CFrame.new(-0.3, 0, 0.5), IRON, Enum.Material.Metal)
	return b.model
end

-- Builds the weapon model for an id (a weapon in config/Weapons or one of the
-- NPC-only ids: hand_axe, spear, warlord_blade).
function WeaponModels.build(id: string): Model
	local builder = builders[id] or builders.arming_sword
	return builder()
end

-- Turns a weapon model into a Tool: every piece is welded to the Handle.
function WeaponModels.tool(id: string, name: string, tip: string): Tool
	local model = WeaponModels.build(id)
	local tool = Instance.new("Tool")
	tool.Name = name
	tool.ToolTip = tip
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = WeaponModels.GRIP
	tool:SetAttribute("WeaponId", id)
	local handle = model:FindFirstChild("Handle") :: BasePart
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			if child ~= handle then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = child
				weld.Parent = child
			end
			child.Parent = tool
		end
	end
	model:Destroy()
	return tool
end

-- Welds a weapon model into a rig's right hand, held the way a Tool would be.
function WeaponModels.attach(rig: Model, id: string): Model?
	local hand = rig:FindFirstChild("RightHand")
	if not hand or not hand:IsA("BasePart") then
		return nil
	end
	local gripAttachment = hand:FindFirstChild("RightGripAttachment")
	local gripFrame = if gripAttachment and gripAttachment:IsA("Attachment")
		then gripAttachment.CFrame
		else CFrame.new(0, -hand.Size.Y / 2, 0) * CFrame.Angles(math.rad(-90), 0, 0)
	local model = WeaponModels.build(id)
	model:PivotTo(hand.CFrame * gripFrame * WeaponModels.GRIP:Inverse())
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = child
			weld.Parent = child
		end
	end
	model.Name = "Weapon"
	model.Parent = rig
	return model
end

return WeaponModels
