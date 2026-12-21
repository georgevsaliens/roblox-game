--!strict
-- Part-built medieval weapons, used both as knights' Tools and in NPCs' hands.
--
-- Every weapon is built around a grip part named "Handle" at the hand. In the
-- handle's space +Z points along the weapon (up the blade or haft), -X points
-- forward (the edge, the way a bow shoots) and +Y to the holder's right, so a
-- blade's flats face +-Y and its crossguard runs along X.
-- WeaponModels.GRIP is the Tool.Grip that makes a character hold it that way.
-- Materials are surface names from world/Surfaces. Each weapon is at most 20 parts.

local Surfaces = require(script.Parent.Parent.world.Surfaces)

local WeaponModels = {}

WeaponModels.GRIP = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 1, 0), Vector3.new(0, 0, 1))

-- Mid-grey steel (Roblox's Metal adds the sheen), a brighter ground edge, and
-- woods and leathers in weathered browns. Nothing pure black or white.
local STEEL = Color3.fromRGB(148, 151, 156)
local EDGE = Color3.fromRGB(174, 176, 180)
local DARK_STEEL = Color3.fromRGB(96, 98, 102)
local BLACKENED = Color3.fromRGB(64, 60, 58)
local IRON = Color3.fromRGB(92, 90, 88)
local LEATHER = Color3.fromRGB(84, 60, 42)
local DARK_LEATHER = Color3.fromRGB(56, 40, 30)
local WOOD = Color3.fromRGB(118, 92, 66) -- ash
local DARK_WOOD = Color3.fromRGB(84, 64, 46)
local YEW = Color3.fromRGB(140, 100, 64)
local GOLD = Color3.fromRGB(160, 124, 64)
local ROYAL_BLUE = Color3.fromRGB(52, 64, 92)
local BLOOD = Color3.fromRGB(120, 40, 34)
local STRING = Color3.fromRGB(176, 166, 142)
local FEATHER = Color3.fromRGB(170, 162, 146)
local HORN = Color3.fromRGB(70, 60, 50)

local CYLINDER = Enum.PartType.Cylinder
local WEDGE = Enum.PartType.Wedge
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
-- A second block turned 45 degrees round it makes the grip eight-sided.
local function start(name: string, gripLength: number, gripColor: Color3): Builder
	local model = Instance.new("Model")
	model.Name = name
	local handle = newPart(Vector3.new(0.168, 0.168, gripLength), gripColor, "leather")
	handle.Name = "Handle"
	handle.CFrame = CFrame.new()
	handle.Parent = model
	model.PrimaryPart = handle
	local octagon = newPart(Vector3.new(0.168, 0.168, gripLength), gripColor, "leather")
	octagon.CFrame = CFrame.Angles(0, 0, math.rad(45))
	octagon.Parent = model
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

-- A flat right triangle (a Wedge): its right angle at `corner`, one leg `a`
-- long along unit `u`, the other `bLeg` long along unit `v`, `thickness` thick.
-- Two of them back to back make a point, a beard or a spike.
local function triangle(
	b: Builder,
	corner: Vector3,
	u: Vector3,
	a: number,
	v: Vector3,
	bLeg: number,
	thickness: number,
	color: Color3,
	surface: string
): Part
	-- A Wedge's right angle is at local (-Y, +Z): its legs run along +Y and -Z.
	local z = -v
	local center = corner + u * (a / 2) + v * (bLeg / 2)
	return add(b, Vector3.new(thickness, a, bLeg), CFrame.fromMatrix(center, u:Cross(z), u, z), color, surface, WEDGE)
end

-- A symmetric point in the blade's plane (XZ): base `width` wide at `z`,
-- `length` long, centred on `x`.
local function point(b: Builder, width: number, length: number, thickness: number, x: number, z: number, color: Color3)
	for _, sign in { -1, 1 } do
		triangle(
			b,
			Vector3.new(x, 0, z),
			Vector3.zAxis,
			length,
			Vector3.xAxis * sign,
			width / 2,
			thickness,
			color,
			"steel"
		)
	end
end

-- A sword: a wheel pommel, an eight-sided leather grip with ferrules, a
-- crossguard with its arms swept toward the blade, and a blade that tapers
-- from `bladeWidth` to half that, with a fuller, bright ground edges and a
-- point. The blade (with its point) is about 7 times as long as it is wide
-- (19 parts).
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
	for _, z in { -gripLength / 2 + 0.05, gripLength / 2 - 0.05 } do
		rod(b, 0.064, 0.208, z, guard, "steel") -- ferrules
	end
	local pommelZ = -gripLength / 2 - 0.18
	local pommel = 0.165 + bladeWidth * 0.361
	add(b, Vector3.new(0.15, pommel, pommel), CFrame.new(0, 0, pommelZ) * ACROSS, guard, "steel", CYLINDER)
	add(
		b,
		Vector3.new(0.22, pommel * 0.45, pommel * 0.45),
		CFrame.new(0, 0, pommelZ) * ACROSS,
		if guard == GOLD then DARK_STEEL else GOLD,
		"steel",
		CYLINDER
	)
	-- A round central boss with swept quillons and peened terminals.
	local guardZ = gripLength / 2 + 0.08
	local arm = 0.288 + bladeWidth * 0.664
	add(b, Vector3.new(0.184, bladeWidth, bladeWidth), CFrame.new(0, 0, guardZ) * ACROSS, guard, "steel", CYLINDER)
	for _, sign in { -1, 1 } do
		local sweep = CFrame.new(sign * bladeWidth * 0.36, 0, guardZ) * CFrame.Angles(0, -sign * math.rad(13), 0)
		add(b, Vector3.new(arm, 0.124, 0.102), sweep * CFrame.new(sign * arm / 2, 0, 0), guard, "steel")
		add(b, Vector3.one * 0.16, sweep * CFrame.new(sign * arm, 0, 0), guard, "steel", Enum.PartType.Ball)
	end
	-- A continuous core between two sloping bevels. The old pair of
	-- overlapping flats occupied the same plane near the tip.
	local from = guardZ + 0.1
	local half = bladeWidth / 2
	local tipHalf = half * 0.5
	local lean = math.atan((half - tipHalf) / bladeLength)
	local core = tipHalf * 0.78
	add(b, Vector3.new(core * 2, 0.08, bladeLength), CFrame.new(0, 0, from + bladeLength / 2), blade, "steel")
	for _, sign in { -1, 1 } do
		local edge = half * 0.24
		local root = CFrame.new(0, 0, from) * CFrame.Angles(0, -sign * lean, 0)
		add(
			b,
			Vector3.new(half - core - edge + 0.014, 0.067, bladeLength),
			root * CFrame.new(sign * (half - edge + core) / 2, 0, bladeLength / 2),
			blade,
			"steel"
		)
		add(
			b,
			Vector3.new(edge, 0.04, bladeLength),
			root * CFrame.new(sign * (half - edge / 2), 0, bladeLength / 2),
			EDGE,
			"steel"
		)
	end
	point(b, tipHalf * 2, tipHalf * 3.6, 0.06, 0, from + bladeLength - 0.01, blade)
	-- The fuller: a dark groove down the first two thirds of the blade.
	add(
		b,
		Vector3.new(bladeWidth * 0.18, 0.09, bladeLength * 0.64),
		CFrame.new(0, 0, from + 0.06 + bladeLength * 0.32),
		DARK_STEEL,
		"steel"
	)
	return b.model
end

-- A wooden haft from `below` the grip's centre to `above` it, with an iron butt cap.
local function haft(name: string, below: number, above: number, color: Color3): Builder
	local b = start(name, 0.9, LEATHER)
	rod(b, below + above, 0.22, (above - below) / 2, color, "beam")
	rod(b, 0.18, 0.27, -below + 0.09, IRON, "iron")
	return b
end

-- Two iron langets down the haft from a head at `top` (they hold the head on).
local function langets(b: Builder, top: number, length: number)
	for _, sign in { -1, 1 } do
		add(b, Vector3.new(0.09, 0.04, length), CFrame.new(0, sign * 0.12, top - length / 2), IRON, "iron")
	end
end

-- An axe head on the haft at `top`: a socket round the haft, a narrow neck
-- forward to the bit, the bit dropping into a beard that sweeps back to the
-- haft, a bright edge and a short poll behind. `reachForward` is how far the
-- bit stands out from the socket and `bit` the edge's length (6 parts).
local function axeHead(b: Builder, top: number, reachForward: number, bit: number)
	local neck = 0.3
	rod(b, 0.51, 0.34, top, DARK_STEEL, "steel") -- socket
	add(b, Vector3.new(reachForward, 0.12, neck), CFrame.new(-reachForward / 2 - 0.12, 0, top + 0.05), IRON, "steel")
	local frontX = -reachForward - 0.12
	local bitTop = top + 0.05 + neck / 2 + 0.06
	add(b, Vector3.new(0.22, 0.1, bit), CFrame.new(frontX + 0.11, 0, bitTop - bit / 2), IRON, "steel") -- bit
	-- The beard: from the bottom of the neck down to the foot of the bit.
	local neckBottom = top + 0.05 - neck / 2
	triangle(
		b,
		Vector3.new(frontX + 0.2, 0, neckBottom),
		-Vector3.zAxis,
		neckBottom - (bitTop - bit) + 0.01,
		Vector3.xAxis,
		reachForward - 0.08,
		0.1,
		IRON,
		"steel"
	)
	add(b, Vector3.new(0.07, 0.07, bit + 0.04), CFrame.new(frontX - 0.02, 0, bitTop - bit / 2), EDGE, "steel") -- edge
	add(b, Vector3.new(0.2, 0.24, 0.3), CFrame.new(0.26, 0, top), DARK_STEEL, "steel") -- poll
end

local builders: { [string]: () -> Model } = {}

builders.arming_sword = function()
	return sword("Arming Sword", 0.71, 2.3, 0.315, IRON, LEATHER, STEEL)
end

builders.longsword = function()
	return sword("Longsword", 1.02, 2.6, 0.37, STEEL, LEATHER, STEEL)
end

builders.ravenhold_blade = function()
	return sword("Ravenhold Greatsword", 1.28, 3.1, 0.456, GOLD, ROYAL_BLUE, STEEL)
end

builders.warlord_blade = function()
	return sword("Warlord's Blade", 1.46, 3.54, 0.54, BLOOD, BLACKENED, DARK_STEEL)
end

-- A flanged mace: six iron flanges round a core, each deepest at the top and
-- tapering down into the collar, and a knob on top (13 parts).
builders.flanged_mace = function()
	local b = haft("Flanged Mace", 0.5, 2.4, DARK_WOOD)
	local top = 2.4
	rod(b, 0.7, 0.3, top - 0.05, IRON, "steel")
	rod(b, 0.12, 0.34, top - 0.45, IRON, "steel") -- collar
	for i = 0, 5 do
		local angle = i * math.pi / 3
		local out = Vector3.new(math.cos(angle), math.sin(angle), 0)
		triangle(
			b,
			out * 0.1 + Vector3.new(0, 0, top + 0.32),
			-Vector3.zAxis,
			0.72,
			out,
			0.3,
			0.07,
			DARK_STEEL,
			"steel"
		)
	end
	add(b, Vector3.one * 0.24, CFrame.new(0, 0, top + 0.4), IRON, "steel", Enum.PartType.Ball)
	return b.model
end

-- A hand axe: a short bearded head on a straight haft (10 parts).
builders.hand_axe = function()
	local b = haft("Axe", 0.4, 2.2, WOOD)
	axeHead(b, 1.95, 0.42, 0.62)
	return b.model
end

-- A bearded axe: the edge drops in a long beard below the head, held on with
-- langets (12 parts).
builders.bearded_axe = function()
	local b = haft("Bearded Axe", 0.6, 3.4, DARK_WOOD)
	local top = 3.05
	axeHead(b, top, 0.62, 1.15)
	langets(b, top - 0.25, 0.6)
	return b.model
end

-- A halberd: a broad axe blade whose edge runs out into horns top and bottom,
-- a hooked back fluke, a long four-sided top spike with a point, a socket and
-- langets (16 parts).
builders.halberd = function()
	local b = haft("Halberd", 2.2, 5.0, WOOD)
	local top = 4.6
	rod(b, 0.9, 0.3, top - 0.1, IRON, "iron") -- socket
	langets(b, top - 0.5, 0.9)
	-- The blade, from the socket forward (-X).
	local depth = 0.75
	local height = 0.95
	local frontX = -0.15 - depth
	add(b, Vector3.new(depth, 0.09, height), CFrame.new(-0.15 - depth / 2, 0, top + 0.05), STEEL, "steel")
	local up, down = top + 0.05 + height / 2, top + 0.05 - height / 2
	-- Upper horn: the top edge rises toward the front. Lower horn: it drops.
	triangle(b, Vector3.new(frontX, 0, up - 0.01), Vector3.zAxis, 0.28, Vector3.xAxis, depth, 0.09, STEEL, "steel")
	triangle(
		b,
		Vector3.new(frontX, 0, down + 0.01),
		-Vector3.zAxis,
		0.38,
		Vector3.xAxis,
		depth * 0.8,
		0.09,
		STEEL,
		"steel"
	)
	add(b, Vector3.new(0.06, 0.06, height + 0.6), CFrame.new(frontX - 0.01, 0, top + 0.0), EDGE, "steel") -- edge
	-- The fluke: a hook behind, pointing back and down.
	add(b, Vector3.new(0.3, 0.08, 0.22), CFrame.new(0.28, 0, top + 0.25), DARK_STEEL, "iron")
	triangle(b, Vector3.new(0.42, 0, top + 0.36), -Vector3.zAxis, 0.5, -Vector3.xAxis, 0.24, 0.08, DARK_STEEL, "iron")
	-- The spike: square in section, turned 45 degrees, with a point.
	local spikeBase = top + 0.35
	local spike = 1.05
	add(
		b,
		Vector3.new(0.14, 0.14, spike),
		CFrame.new(0, 0, spikeBase + spike / 2) * CFrame.Angles(0, 0, math.rad(45)),
		STEEL,
		"steel"
	)
	point(b, 0.2, 0.4, 0.1, 0, spikeBase + spike - 0.01, STEEL)
	return b.model
end

-- A war hammer: a round striking face, a curved back beak, a top spike (14 parts).
builders.war_hammer = function()
	local b = haft("War Hammer", 0.7, 3.6, DARK_WOOD)
	local top = 3.4
	add(b, Vector3.new(0.46, 0.4, 0.6), CFrame.new(0, 0, top), IRON, "iron") -- socket block
	add(b, Vector3.new(0.4, 0.5, 0.5), CFrame.new(-0.42, 0, top), IRON, "iron", CYLINDER) -- head
	add(b, Vector3.new(0.08, 0.56, 0.56), CFrame.new(-0.64, 0, top), DARK_STEEL, "iron", CYLINDER) -- face
	-- The beak: two wedges back to back, tapering back and drooping.
	for _, sign in { -1, 1 } do
		triangle(
			b,
			Vector3.new(0.22, 0, top),
			Vector3.new(math.cos(math.rad(-12)), 0, math.sin(math.rad(-12))),
			0.85,
			Vector3.new(-math.sin(math.rad(-12)), 0, math.cos(math.rad(-12))) * sign,
			0.17,
			0.14,
			DARK_STEEL,
			"iron"
		)
	end
	add(
		b,
		Vector3.new(0.13, 0.13, 0.45),
		CFrame.new(0, 0, top + 0.48) * CFrame.Angles(0, 0, math.rad(45)),
		DARK_STEEL,
		"iron"
	)
	point(b, 0.18, 0.3, 0.1, 0, top + 0.7, DARK_STEEL)
	langets(b, top - 0.3, 0.8)
	return b.model
end

-- A spear: an iron socket and ring, and a leaf-shaped head (widest a third of
-- the way up) with a raised midrib (11 parts).
builders.spear = function()
	local b = haft("Spear", 2.4, 5.6, WOOD)
	local top = 5.6
	rod(b, 0.5, 0.26, top - 0.1, IRON, "iron") -- socket
	rod(b, 0.078, 0.3, top - 0.33, STEEL, "steel") -- ring
	local widest = top + 0.42
	for _, sign in { -1, 1 } do
		-- The lower leaf flares out from the socket; the upper leaf tapers to the tip.
		triangle(
			b,
			Vector3.new(0, 0, widest + 0.01),
			-Vector3.zAxis,
			0.3,
			Vector3.xAxis * sign,
			0.22,
			0.05,
			STEEL,
			"steel"
		)
	end
	point(b, 0.44, 0.85, 0.05, 0, widest, STEEL)
	add(b, Vector3.new(0.06, 0.08, 1.05), CFrame.new(0, 0, top + 0.6), DARK_STEEL, "steel") -- midrib
	return b.model
end

-- A recurve bow: each limb bends back toward the string and then flicks
-- forward again at the tip, where horn nocks hold the string. The string runs
-- straight between the points where it meets the limbs (13 parts).
builders.longbow = function()
	local b = start("Longbow", 0.7, LEATHER)
	-- Points along each limb: (distance up the bow, distance behind the grip, thickness).
	local points =
		{ { 0.35, 0, 0.2 }, { 1.1, 0.16, 0.17 }, { 1.95, 0.36, 0.14 }, { 2.55, 0.42, 0.12 }, { 2.95, 0.26, 0.1 } }
	local stringX = 0.42
	local contact = 2.55
	for _, sign in { 1, -1 } do
		for i = 2, #points do
			local p0, p1 = points[i - 1], points[i]
			local from = Vector3.new(p0[2], 0, sign * p0[1])
			local to = Vector3.new(p1[2], 0, sign * p1[1])
			local thick = p1[3]
			add(
				b,
				Vector3.new(thick * 0.8, thick, (to - from).Magnitude + 0.04),
				CFrame.lookAt((from + to) / 2, to),
				YEW,
				"beam"
			)
		end
		local tip = points[#points]
		add(b, Vector3.new(0.1, 0.1, 0.16), CFrame.new(tip[2], 0, sign * (tip[1] + 0.05)), HORN, "leather")
	end
	add(b, Vector3.new(0.025, 0.025, contact * 2), CFrame.new(stringX + 0.02, 0, 0), STRING, "wool")
	return b.model
end

-- An arbalest: a wooden stock with a deep butt, a steel prod curving forward in
-- two segments a side, its lashing, a cocked string on the nut, a loaded bolt,
-- a long trigger lever under the stock and an iron stirrup at the front (20 parts).
builders.crossbow = function()
	local b = start("Arbalest", 0.5, LEATHER)
	-- The stock runs forward (-X) from the grip; the prod crosses it at the front.
	add(b, Vector3.new(2.1, 0.22, 0.26), CFrame.new(-1.25, 0, 0.3), DARK_WOOD, "beam")
	add(
		b,
		Vector3.new(0.6, 0.26, 0.42),
		CFrame.new(0.15, 0, 0.22) * CFrame.Angles(0, math.rad(-8), 0),
		DARK_WOOD,
		"beam"
	) -- butt
	local prodX, prodZ = -2.1, 0.38
	add(b, Vector3.new(0.16, 0.5, 0.13), CFrame.new(prodX, 0, prodZ), DARK_STEEL, "steel")
	add(b, Vector3.new(0.22, 0.3, 0.2), CFrame.new(prodX + 0.04, 0, prodZ), DARK_LEATHER, "leather") -- lashing
	local tips = {}
	for _, sign in { -1, 1 } do
		local inner = CFrame.new(prodX, sign * 0.25, prodZ) * CFrame.Angles(0, 0, sign * math.rad(-12))
		add(b, Vector3.new(0.13, 0.5, 0.11), inner * CFrame.new(0, sign * 0.25, 0), DARK_STEEL, "steel")
		local outer = inner * CFrame.new(0, sign * 0.5, 0) * CFrame.Angles(0, 0, sign * math.rad(-20))
		add(b, Vector3.new(0.1, 0.4, 0.09), outer * CFrame.new(0, sign * 0.2, 0), DARK_STEEL, "steel")
		table.insert(tips, (outer * CFrame.new(0.03, sign * 0.4, 0)).Position)
	end
	-- The string, drawn back to the nut.
	local nut = Vector3.new(-0.75, 0, 0.45)
	for _, tip in tips do
		bar(b, tip, nut, 0.025, STRING, "wool")
	end
	add(b, Vector3.new(0.16, 0.2, 0.16), CFrame.new(nut.X + 0.05, 0, 0.47), IRON, "iron", CYLINDER) -- nut
	-- The bolt in its groove, with an iron head and a vane.
	add(b, Vector3.new(1.3, 0.05, 0.05), CFrame.new(-1.45, 0, 0.46), WOOD, "beam")
	add(b, Vector3.new(0.16, 0.08, 0.08), CFrame.new(-2.16, 0, 0.46), IRON, "iron")
	add(b, Vector3.new(0.24, 0.015, 0.1), CFrame.new(-0.9, 0, 0.52), FEATHER, "wool")
	add(b, Vector3.new(0.07, 0.09, 0.5), CFrame.new(-0.5, 0, -0.05) * CFrame.Angles(0, math.rad(-12), 0), IRON, "iron") -- trigger lever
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
