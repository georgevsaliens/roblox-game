--!strict
-- Part-built medieval weapons, used both as knights' Tools and in NPCs' hands.
--
-- Every weapon is built around a grip part named "Handle" at the hand. In the
-- handle's space +Z points along the weapon (up the blade or haft), -X points
-- forward (the edge, the way a bow shoots) and +Y to the holder's right, so a
-- blade's flats face +-Y and its crossguard runs along X.
-- WeaponModels.GRIP is the Tool.Grip that makes a character hold it that way.
-- Materials are surface names from world/Surfaces. Each weapon is at most 16 parts.

local Surfaces = require(script.Parent.Parent.world.Surfaces)

local WeaponModels = {}

WeaponModels.GRIP = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(0, 0, 1))

local STEEL = Color3.fromRGB(184, 186, 190)
local DARK_STEEL = Color3.fromRGB(74, 74, 78)
local BLACKENED = Color3.fromRGB(44, 42, 44)
local IRON = Color3.fromRGB(100, 100, 104)
local LEATHER = Color3.fromRGB(84, 58, 40)
local DARK_LEATHER = Color3.fromRGB(52, 36, 26)
local WOOD = Color3.fromRGB(150, 116, 82)
local DARK_WOOD = Color3.fromRGB(104, 78, 54)
local YEW = Color3.fromRGB(176, 130, 82)
local GOLD = Color3.fromRGB(190, 152, 64)
local ROYAL_BLUE = Color3.fromRGB(36, 56, 112)
local BLOOD = Color3.fromRGB(104, 30, 30)
local STRING = Color3.fromRGB(210, 200, 176)
local FEATHER = Color3.fromRGB(226, 222, 212)
local HORN = Color3.fromRGB(70, 60, 50)

local CYLINDER = Enum.PartType.Cylinder
local ALONG = CFrame.Angles(0, math.rad(90), 0) -- turns a cylinder's axis (X) along Z
local ACROSS = CFrame.Angles(0, 0, math.rad(90)) -- turns a cylinder's axis along Y

type Builder = {
	model: Model,
	handle: Part,
}

local function newPart(size: Vector3, color: Color3, surface: string, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	Surfaces.apply(part, surface)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
	return part
end

-- A new weapon: the Handle is the grip, `gripLength` long, wrapped in leather.
local function start(name: string, gripLength: number, gripColor: Color3): Builder
	local model = Instance.new("Model")
	model.Name = name
	local handle = newPart(Vector3.new(0.26, 0.26, gripLength), gripColor, "leather")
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
	surface: string,
	shape: Enum.PartType?
): Part
	local part = newPart(size, color, surface, shape)
	part.CFrame = cframe
	part.Parent = b.model
	return part
end

-- A cylinder whose length runs along Z, centred at `z`.
local function rod(b: Builder, length: number, thickness: number, z: number, color: Color3, surface: string): Part
	return add(b, Vector3.new(length, thickness, thickness), CFrame.new(0, 0, z) * ALONG, color, surface, CYLINDER)
end

-- A thin bar from `a` to `b` (string, cord, struts).
local function bar(b: Builder, from: Vector3, to: Vector3, thickness: number, color: Color3, surface: string): Part
	local length = (to - from).Magnitude
	return add(b, Vector3.new(thickness, thickness, length), CFrame.lookAt((from + to) / 2, to), color, surface)
end

-- A flat diamond in the blade's plane (XZ), `width` across, centred at `z`:
-- half of it overlapping what is below makes a point.
local function point(b: Builder, width: number, thickness: number, x: number, z: number, color: Color3): Part
	local side = width / math.sqrt(2)
	return add(
		b,
		Vector3.new(side, thickness, side),
		CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(45), 0),
		color,
		"steel"
	)
end

-- A sword: wheel pommel, cord-wrapped grip, crossguard with turned-down
-- quillon tips, a tapering blade with a fuller and a point (12 parts).
local function sword(
	name: string,
	gripLength: number,
	bladeLength: number,
	bladeWidth: number,
	guard: Color3,
	grip: Color3,
	blade: Color3
): Model
	local b = start(name, gripLength, grip)
	local pommelZ = -gripLength / 2 - 0.17
	add(b, Vector3.new(0.17, 0.44, 0.44), CFrame.new(0, 0, pommelZ) * ACROSS, guard, "steel", CYLINDER)
	rod(b, 0.08, 0.2, pommelZ + 0.17, guard, "steel") -- the pommel's neck
	for _, z in { -gripLength / 4, gripLength / 4 } do
		rod(b, 0.05, 0.3, z, DARK_LEATHER, "leather") -- cord bands round the grip
	end
	local guardZ = gripLength / 2 + 0.1
	local guardLength = 1.0 + bladeWidth
	add(b, Vector3.new(guardLength, 0.2, 0.2), CFrame.new(0, 0, guardZ), guard, "steel")
	for _, sign in { -1, 1 } do
		add(
			b,
			Vector3.new(0.16, 0.17, 0.28),
			CFrame.new(sign * (guardLength / 2 - 0.02), 0, guardZ + 0.08) * CFrame.Angles(0, sign * math.rad(25), 0),
			guard,
			"steel"
		)
	end
	-- The blade: a full-width lower part, a narrower upper part and the point.
	local from = guardZ + 0.1
	local lower = bladeLength * 0.7
	local upper = bladeLength - lower
	add(b, Vector3.new(bladeWidth, 0.1, lower), CFrame.new(0, 0, from + lower / 2), blade, "steel")
	add(b, Vector3.new(bladeWidth * 0.8, 0.1, upper), CFrame.new(0, 0, from + lower + upper / 2), blade, "steel")
	point(b, bladeWidth * 0.8, 0.09, 0, from + bladeLength, blade)
	-- The fuller: a dark groove down the first two thirds of the blade.
	add(
		b,
		Vector3.new(bladeWidth * 0.2, 0.11, bladeLength * 0.66),
		CFrame.new(0, 0, from + bladeLength * 0.36),
		DARK_STEEL,
		"steel"
	)
	return b.model
end

-- A wooden haft from `below` the grip's centre to `above` it, with an iron butt cap.
local function haft(name: string, below: number, above: number, color: Color3): Builder
	local b = start(name, 0.9, LEATHER)
	rod(b, below + above, 0.24, (above - below) / 2, color, "beam")
	rod(b, 0.16, 0.28, -below + 0.08, IRON, "iron")
	return b
end

-- Two iron langets down the haft from a head at `top` (they hold the head on).
local function langets(b: Builder, top: number, length: number)
	for _, sign in { -1, 1 } do
		add(b, Vector3.new(0.1, 0.04, length), CFrame.new(0, sign * 0.13, top - length / 2), IRON, "iron")
	end
end

local builders: { [string]: () -> Model } = {}

builders.arming_sword = function()
	return sword("Arming Sword", 0.8, 2.4, 0.3, IRON, LEATHER, STEEL)
end

builders.longsword = function()
	return sword("Longsword", 1.2, 3.2, 0.32, STEEL, LEATHER, STEEL)
end

builders.ravenhold_blade = function()
	return sword("Ravenhold Greatsword", 1.5, 3.9, 0.4, GOLD, ROYAL_BLUE, STEEL)
end

builders.warlord_blade = function()
	return sword("Warlord's Blade", 1.8, 5.2, 0.52, BLOOD, BLACKENED, DARK_STEEL)
end

-- A flanged mace: six iron flanges round a core, a knob on top (12 parts).
builders.flanged_mace = function()
	local b = haft("Flanged Mace", 0.5, 2.4, DARK_WOOD)
	local top = 2.4
	rod(b, 0.7, 0.34, top - 0.05, IRON, "iron")
	rod(b, 0.12, 0.38, top - 0.45, IRON, "iron") -- collar
	for i = 0, 5 do
		add(
			b,
			Vector3.new(0.07, 0.34, 0.72),
			CFrame.new(0, 0, top) * CFrame.Angles(0, 0, i * math.pi / 3) * CFrame.new(0, 0.3, 0),
			DARK_STEEL,
			"iron"
		)
	end
	add(b, Vector3.one * 0.26, CFrame.new(0, 0, top + 0.42), IRON, "iron", Enum.PartType.Ball)
	return b.model
end

-- A hand axe: an iron head with a socket, a flaring bit and a short poll (7 parts).
builders.hand_axe = function()
	local b = haft("Axe", 0.4, 2.2, WOOD)
	local top = 1.95
	add(b, Vector3.new(0.38, 0.32, 0.46), CFrame.new(0, 0, top), IRON, "iron") -- socket
	add(b, Vector3.new(0.6, 0.12, 0.4), CFrame.new(-0.45, 0, top), IRON, "iron") -- cheek
	add(b, Vector3.new(0.16, 0.08, 0.78), CFrame.new(-0.82, 0, top - 0.04), STEEL, "steel") -- bit
	add(b, Vector3.new(0.18, 0.26, 0.3), CFrame.new(0.26, 0, top), DARK_STEEL, "iron") -- poll
	return b.model
end

-- A bearded axe: the edge drops in a long "beard" below the head (10 parts).
builders.bearded_axe = function()
	local b = haft("Bearded Axe", 0.6, 3.4, DARK_WOOD)
	local top = 3.0
	add(b, Vector3.new(0.4, 0.32, 0.55), CFrame.new(0, 0, top), IRON, "iron") -- socket
	add(b, Vector3.new(0.55, 0.13, 0.5), CFrame.new(-0.42, 0, top + 0.02), IRON, "iron") -- cheek
	add(
		b,
		Vector3.new(0.45, 0.12, 0.42),
		CFrame.new(-0.68, 0, top - 0.42) * CFrame.Angles(0, math.rad(-30), 0),
		IRON,
		"iron"
	) -- the beard's curve
	add(b, Vector3.new(0.16, 0.08, 1.4), CFrame.new(-0.95, 0, top - 0.35), STEEL, "steel") -- edge
	add(b, Vector3.new(0.24, 0.24, 0.34), CFrame.new(0.26, 0, top), DARK_STEEL, "iron") -- poll
	langets(b, top - 0.25, 0.6)
	return b.model
end

-- A halberd: axe blade, back fluke, a long top spike, socket and langets (11 parts).
builders.halberd = function()
	local b = haft("Halberd", 2.2, 5.2, WOOD)
	local top = 4.6
	rod(b, 0.9, 0.32, top - 0.1, IRON, "iron") -- socket
	add(b, Vector3.new(0.85, 0.1, 1.15), CFrame.new(-0.55, 0, top + 0.05), STEEL, "steel") -- blade
	add(b, Vector3.new(0.14, 0.08, 1.35), CFrame.new(-1.02, 0, top + 0.1), STEEL, "steel") -- edge
	add(
		b,
		Vector3.new(0.6, 0.1, 0.18),
		CFrame.new(0.42, 0, top + 0.2) * CFrame.Angles(0, math.rad(-25), 0),
		DARK_STEEL,
		"iron"
	) -- fluke
	add(
		b,
		Vector3.new(0.13, 0.13, 1.1),
		CFrame.new(0, 0, top + 0.95) * CFrame.Angles(0, 0, math.rad(45)),
		STEEL,
		"steel"
	) -- spike
	add(
		b,
		Vector3.new(0.12, 0.12, 0.12),
		CFrame.new(0, 0, top + 1.55) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		STEEL,
		"steel"
	) -- tip
	langets(b, top - 0.5, 0.9)
	return b.model
end

-- A war hammer: a round striking face, a back beak, a top spike (9 parts).
builders.war_hammer = function()
	local b = haft("War Hammer", 0.7, 3.6, DARK_WOOD)
	local top = 3.4
	add(b, Vector3.new(0.5, 0.42, 0.62), CFrame.new(0, 0, top), IRON, "iron") -- socket block
	add(b, Vector3.new(0.5, 0.56, 0.56), CFrame.new(-0.45, 0, top), IRON, "iron", CYLINDER) -- striking face
	add(
		b,
		Vector3.new(0.72, 0.18, 0.2),
		CFrame.new(0.55, 0, top - 0.06) * CFrame.Angles(0, math.rad(12), 0),
		DARK_STEEL,
		"iron"
	) -- beak
	add(
		b,
		Vector3.new(0.14, 0.14, 0.6),
		CFrame.new(0, 0, top + 0.55) * CFrame.Angles(0, 0, math.rad(45)),
		DARK_STEEL,
		"iron"
	) -- top spike
	langets(b, top - 0.3, 0.8)
	return b.model
end

-- A spear: an iron socket and a leaf-shaped head with a raised midrib (9 parts).
builders.spear = function()
	local b = haft("Spear", 2.4, 5.6, WOOD)
	local top = 5.6
	rod(b, 0.5, 0.28, top - 0.1, IRON, "iron") -- socket
	rod(b, 0.06, 0.32, top - 0.33, IRON, "iron") -- ring
	-- The leaf: three diamonds narrowing to the tip.
	point(b, 0.44, 0.06, 0, top + 0.38, STEEL)
	point(b, 0.32, 0.055, 0, top + 0.62, STEEL)
	point(b, 0.18, 0.05, 0, top + 0.84, STEEL)
	add(b, Vector3.new(0.06, 0.09, 0.8), CFrame.new(0, 0, top + 0.5), DARK_STEEL, "steel") -- midrib
	return b.model
end

-- A longbow of yew: each limb in three tapering segments curving back toward
-- the string, horn nocks at the tips (10 parts).
builders.longbow = function()
	local b = start("Longbow", 0.7, LEATHER)
	local segments = { { 0.6, 0.06, 0.18 }, { 1.4, 0.2, 0.15 }, { 2.15, 0.42, 0.12 } }
	local tipZ, tipX = 2.15 * 1.35, 0.42
	for _, sign in { 1, -1 } do
		local lastZ, lastX = 0.35, 0
		for _, seg in segments do
			local z, x, thick = seg[1] * 1.35, seg[2], seg[3]
			local length = math.sqrt((z - lastZ) ^ 2 + (x - lastX) ^ 2)
			local mid = Vector3.new((x + lastX) / 2, 0, sign * (z + lastZ) / 2)
			local angle = math.atan2(x - lastX, z - lastZ)
			add(
				b,
				Vector3.new(thick * 0.85, thick, length + 0.05),
				CFrame.new(mid) * CFrame.Angles(0, sign * angle, 0),
				YEW,
				"beam"
			)
			lastZ, lastX = z, x
		end
		add(b, Vector3.new(0.12, 0.12, 0.16), CFrame.new(tipX, 0, sign * (tipZ + 0.04)), HORN, "leather")
	end
	add(b, Vector3.new(0.03, 0.03, tipZ * 2), CFrame.new(tipX, 0, 0), STRING, "wool")
	return b.model
end

-- An arbalest: a wooden stock with a butt, a curved steel prod, a cocked string,
-- a loaded bolt, a trigger and an iron stirrup at the front (16 parts).
builders.crossbow = function()
	local b = start("Arbalest", 0.5, LEATHER)
	-- The stock runs forward (-X) from the grip; the prod crosses it at the front.
	add(b, Vector3.new(2.1, 0.24, 0.28), CFrame.new(-1.25, 0, 0.3), DARK_WOOD, "beam")
	add(b, Vector3.new(0.5, 0.3, 0.46), CFrame.new(0.05, 0, 0.24), DARK_WOOD, "beam") -- butt
	local prodX, prodZ = -2.1, 0.36
	add(b, Vector3.new(0.18, 0.8, 0.14), CFrame.new(prodX, 0, prodZ), DARK_STEEL, "steel")
	local tips = {}
	for _, sign in { -1, 1 } do
		local arm = CFrame.new(prodX, sign * 0.4, prodZ)
			* CFrame.Angles(0, 0, sign * math.rad(-15))
			* CFrame.new(0.0, sign * 0.4, 0)
		add(b, Vector3.new(0.15, 0.8, 0.12), arm, DARK_STEEL, "steel")
		table.insert(tips, (arm * CFrame.new(0.02, sign * 0.4, 0)).Position)
	end
	-- The string, drawn back to the nut.
	local nut = Vector3.new(-0.75, 0, 0.47)
	for _, tip in tips do
		bar(b, tip, nut, 0.03, STRING, "wool")
	end
	add(b, Vector3.new(0.22, 0.22, 0.14), CFrame.new(nut.X + 0.05, 0, 0.47), IRON, "iron") -- nut
	-- The bolt in its groove, with an iron head and vanes.
	add(b, Vector3.new(1.3, 0.06, 0.06), CFrame.new(-1.45, 0, 0.47), WOOD, "beam")
	add(b, Vector3.new(0.18, 0.1, 0.1), CFrame.new(-2.17, 0, 0.47), IRON, "iron")
	add(b, Vector3.new(0.24, 0.02, 0.12), CFrame.new(-0.9, 0, 0.53), FEATHER, "wool")
	add(b, Vector3.new(0.08, 0.1, 0.45), CFrame.new(-0.55, 0, 0.0), IRON, "iron") -- trigger lever
	-- The stirrup: a U of iron in front of the prod for the foot.
	for _, sign in { -1, 1 } do
		add(b, Vector3.new(0.4, 0.05, 0.05), CFrame.new(prodX - 0.25, sign * 0.18, prodZ), IRON, "iron")
	end
	add(b, Vector3.new(0.05, 0.41, 0.05), CFrame.new(prodX - 0.45, 0, prodZ), IRON, "iron")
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
