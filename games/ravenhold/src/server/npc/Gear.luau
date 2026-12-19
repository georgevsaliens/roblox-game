--!strict
-- Helpers that fit part-built gear (armour, clothes, helmets, shields) onto an
-- R15 rig. Each piece is welded to one body part and is massless and
-- non-colliding, so it moves with the animation and never trips the rig.
-- Offsets are in the body part's own space: -Z is the front, +Y is up, +X is
-- the wearer's right.
--
-- Layers: shells (gambeson, mail, plate, tabard, belt) measure what is already
-- worn on a body part and sit just outside it, so dress from the inside out:
-- clothes, mail, plate, tabard, belt, then mantles, hoods, capes, quivers and
-- shields. Materials are surface names from world/Surfaces ("steel", "mail",
-- "wool", ...) or plain Enum.Materials.
--
-- Balls are always round and cylinders always circular in Roblox, so every
-- Ball here has one size and every Cylinder (its axis along local X) has
-- equal Y and Z.

local Surfaces = require(script.Parent.Parent.world.Surfaces)

export type Material = Enum.Material | string

local Gear = {}

-- Period dyes and metals (see docs/notes/art-direction.md): woad blue, madder
-- red, ochre, undyed wool, browns. Nothing is pure black: the Black Banner's
-- "black" is a dark charcoal-brown. Steel is mid-grey; Roblox's Metal adds the
-- sheen, so lighter colours read as white and darker ones as black.
Gear.COLORS = {
	ROYAL_BLUE = Color3.fromRGB(52, 64, 92), -- woad
	DEEP_BLUE = Color3.fromRGB(38, 46, 68),
	GOLD = Color3.fromRGB(160, 124, 64), -- ochre yellow, or worn gilt on metal
	STEEL = Color3.fromRGB(148, 151, 156),
	IRON = Color3.fromRGB(92, 90, 88),
	DARK_STEEL = Color3.fromRGB(72, 70, 68), -- blackened (fire-darkened) steel
	MAIL = Color3.fromRGB(118, 119, 120),
	BLACK_CLOTH = Color3.fromRGB(48, 42, 36), -- charcoal-brown
	BLOOD = Color3.fromRGB(120, 40, 34), -- madder
	LEATHER = Color3.fromRGB(98, 72, 52),
	DARK_LEATHER = Color3.fromRGB(62, 46, 36),
	LINEN = Color3.fromRGB(188, 178, 154),
	GAMBESON = Color3.fromRGB(170, 160, 140), -- undyed wool
	FUR = Color3.fromRGB(90, 74, 58),
	WOOD = Color3.fromRGB(96, 74, 54),
	WHITE = Color3.fromRGB(198, 192, 178), -- bleached linen, never pure white
	OCHRE = Color3.fromRGB(160, 120, 60),
	RUSSET = Color3.fromRGB(110, 72, 48),
}

-- Skin tones. Looks dress with SKINS[1]; Rigs.make swaps it for a random one.
Gear.SKINS = {
	Color3.fromRGB(222, 184, 154),
	Color3.fromRGB(206, 162, 126),
	Color3.fromRGB(184, 138, 102),
	Color3.fromRGB(154, 110, 78),
	Color3.fromRGB(118, 84, 60),
	Color3.fromRGB(88, 62, 46),
}

-- Hair and beards: dark browns and greys. Looks use HAIRS[1]; Rigs.make swaps it.
Gear.HAIRS = {
	Color3.fromRGB(58, 44, 34),
	Color3.fromRGB(42, 34, 28),
	Color3.fromRGB(80, 60, 42),
	Color3.fromRGB(102, 80, 60),
	Color3.fromRGB(116, 110, 102),
	Color3.fromRGB(150, 144, 134),
}

local BODY_PARTS = {
	"Head",
	"UpperTorso",
	"LowerTorso",
	"LeftUpperArm",
	"LeftLowerArm",
	"LeftHand",
	"RightUpperArm",
	"RightLowerArm",
	"RightHand",
	"LeftUpperLeg",
	"LeftLowerLeg",
	"LeftFoot",
	"RightUpperLeg",
	"RightLowerLeg",
	"RightFoot",
}

-- Each side's name prefix and which way is outward along X.
local SIDES = { { name = "Left", sign = -1 }, { name = "Right", sign = 1 } }

local X_AXIS = Vector3.xAxis
local Y_AXIS = Vector3.yAxis
local Z_AXIS = Vector3.zAxis
local BALL = Enum.PartType.Ball
local CYLINDER = Enum.PartType.Cylinder
local WEDGE = Enum.PartType.Wedge
-- Turns a cylinder's axis (its local X) upright, or to run front to back.
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local LENGTHWISE = CFrame.Angles(0, math.rad(90), 0)
local SLIT = Color3.fromRGB(28, 26, 24) -- eye slits and breaths, in shadow
local EYE = Color3.fromRGB(44, 34, 28)

local function shade(color: Color3, k: number): Color3
	return Color3.new(color.R * k, color.G * k, color.B * k)
end

local function applyMaterial(part: BasePart, material: Material)
	if typeof(material) == "string" then
		Surfaces.apply(part, material)
	else
		part.Material = material
	end
end

function Gear.body(rig: Model, name: string): BasePart
	local part = rig:FindFirstChild(name)
	assert(part and part:IsA("BasePart"), `rig has no {name}`)
	return part
end

-- Colours body parts: `colors` maps a body part name to a colour.
function Gear.paint(rig: Model, colors: { [string]: Color3 })
	for _, name in BODY_PARTS do
		local color = colors[name]
		local part = rig:FindFirstChild(name)
		if color and part and part:IsA("BasePart") then
			part.Color = color
		end
	end
end

-- A colour for the whole body from region colours: skin, shirt, sleeves, trousers, boots.
function Gear.outfit(rig: Model, skin: Color3, shirt: Color3, sleeves: Color3, trousers: Color3, boots: Color3)
	Gear.paint(rig, {
		Head = skin,
		UpperTorso = shirt,
		LowerTorso = trousers,
		LeftUpperArm = sleeves,
		RightUpperArm = sleeves,
		LeftLowerArm = sleeves,
		RightLowerArm = sleeves,
		LeftHand = skin,
		RightHand = skin,
		LeftUpperLeg = trousers,
		RightUpperLeg = trousers,
		LeftLowerLeg = trousers,
		RightLowerLeg = trousers,
		LeftFoot = boots,
		RightFoot = boots,
	})
end

-- Adds one piece of gear welded to a body part.
function Gear.piece(
	rig: Model,
	bodyName: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	material: Material,
	shape: Enum.PartType?
): Part
	local body = Gear.body(rig, bodyName)
	local part = Instance.new("Part")
	part.Name = "Gear"
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	applyMaterial(part, material)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = size.Magnitude > 1.5
	part.CFrame = body.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = part
	weld.Parent = part
	part.Parent = rig
	return part
end

-- A shell slightly bigger than a body part (plate, mail, a tunic over it).
function Gear.wrap(
	rig: Model,
	bodyName: string,
	scale: Vector3,
	color: Color3,
	material: Material,
	offset: Vector3?
): Part
	local body = Gear.body(rig, bodyName)
	return Gear.piece(rig, bodyName, body.Size * scale, CFrame.new(offset or Vector3.zero), color, material)
end

-- How far the body part and the gear already welded to it reach from the
-- part's centre along `axis` (a unit axis in the part's own space).
local function reach(rig: Model, body: BasePart, axis: Vector3): number
	local own = body.Size * axis
	local best = math.abs(own.X + own.Y + own.Z) / 2
	for _, child in rig:GetChildren() do
		if child.Name == "Gear" and child:IsA("BasePart") then
			local weld = child:FindFirstChildOfClass("WeldConstraint")
			if weld and weld.Part0 == body then
				local cf = body.CFrame:ToObjectSpace(child.CFrame)
				local s = child.Size
				local half = (
					math.abs(cf.RightVector:Dot(axis)) * s.X
					+ math.abs(cf.UpVector:Dot(axis)) * s.Y
					+ math.abs(cf.LookVector:Dot(axis)) * s.Z
				) / 2
				best = math.max(best, cf.Position:Dot(axis) + half)
			end
		end
	end
	return best
end

-- A shell around a body part over everything already worn there, `pad` studs
-- proud on every side, `height` tall with its centre `y` above the part's centre.
local function layer(
	rig: Model,
	bodyName: string,
	pad: number,
	height: number,
	y: number,
	color: Color3,
	material: Material
): Part
	local body = Gear.body(rig, bodyName)
	local half = math.max(reach(rig, body, X_AXIS), reach(rig, body, -X_AXIS)) + pad
	local front = reach(rig, body, -Z_AXIS) + pad
	local back = reach(rig, body, Z_AXIS) + pad
	return Gear.piece(
		rig,
		bodyName,
		Vector3.new(half * 2, height, front + back),
		CFrame.new(0, y, (back - front) / 2),
		color,
		material
	)
end

-- The head's working size: the visible head is about this wide, tall and deep.
local function headSize(rig: Model): number
	local s = Gear.body(rig, "Head").Size
	if s.X > s.Z * 1.5 then
		return s.Z * 1.2 -- an old 2x1x1 head part with a scaled mesh
	end
	return math.min(s.X, s.Y, s.Z)
end

-- A flat right triangle (a Wedge): its right angle at `corner`, one leg `a`
-- long along unit `u`, the other `b` long along unit `v` (perpendicular to
-- `u`), `thickness` thick. All in the body part's space.
local function triangle(
	rig: Model,
	bodyName: string,
	corner: Vector3,
	u: Vector3,
	a: number,
	v: Vector3,
	b: number,
	thickness: number,
	color: Color3,
	material: Material
): Part
	-- A Wedge's right angle is at local (-Y, +Z): its legs run along +Y and -Z.
	local z = -v
	local center = corner + u * (a / 2) + v * (b / 2)
	return Gear.piece(
		rig,
		bodyName,
		Vector3.new(thickness, a, b),
		CFrame.fromMatrix(center, u:Cross(z), u, z),
		color,
		material,
		WEDGE
	)
end

-- The built-in sphere mesh follows its host part's dimensions, unlike a
-- PartType.Ball. Keep the host at the actual extents for reach() and ScaleTo().
local function oval(rig: Model, name: string, size: Vector3, at: CFrame, color: Color3, material: Material)
	local piece = Gear.piece(rig, name, size, at, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = piece
end

local function band(
	rig: Model,
	name: string,
	width: number,
	height: number,
	y: number,
	color: Color3,
	material: Material
)
	Gear.piece(rig, name, Vector3.new(height, width, width), CFrame.new(0, y, 0) * UPRIGHT, color, material, CYLINDER)
end

-- Faces ------------------------------------------------------------------------

-- NPCs only. Each feature sits on the same oval, independent of the
-- default avatar mesh. Rigs.make swaps the exact skin and hair colours.
function Gear.face(rig: Model, skin: Color3, hair: Color3, beard: boolean?)
	local head = Gear.body(rig, "Head")
	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	local d = headSize(rig)
	head.Transparency = 1
	local smooth = Enum.Material.SmoothPlastic
	oval(rig, "Head", Vector3.new(0.87, 1.05, 0.95) * d, CFrame.new(0, 0, -0.04 * d), skin, smooth)
	for _, sign in { -1, 1 } do
		local x = sign * 0.16 * d
		local yaw = -sign * math.rad(23)
		oval(
			rig,
			"Head",
			Vector3.new(0.112, 0.064, 0.048) * d,
			CFrame.new(x, 0.015 * d, -0.481 * d) * CFrame.Angles(0, yaw, 0),
			EYE,
			smooth
		)
		oval(
			rig,
			"Head",
			Vector3.new(0.235, 0.051, 0.07) * d,
			CFrame.new(x, 0.091 * d, -0.475 * d) * CFrame.Angles(0, yaw, sign * math.rad(if beard then 10 else -4)),
			hair,
			Enum.Material.Fabric
		)
	end
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.108, 0.23, 0.14) * d,
		CFrame.new(0, -0.065 * d, -0.535 * d),
		skin,
		smooth,
		WEDGE
	)
	if beard then
		oval(
			rig,
			"Head",
			Vector3.new(0.75, 0.48, 0.65) * d,
			CFrame.new(0, -0.357 * d, -0.175 * d),
			hair,
			Enum.Material.Fabric
		)
		for _, sign in { -1, 1 } do
			oval(
				rig,
				"Head",
				Vector3.new(0.28, 0.088, 0.12) * d,
				CFrame.new(sign * 0.108 * d, -0.215 * d, -0.478 * d)
					* CFrame.Angles(0, -sign * math.rad(13), -sign * math.rad(18)),
				hair,
				Enum.Material.Fabric
			)
		end
	else
		oval(
			rig,
			"Head",
			Vector3.new(0.21, 0.044, 0.05) * d,
			CFrame.new(0, -0.217 * d, -0.469 * d),
			Gear.COLORS.BLOOD,
			smooth
		)
	end
end

-- Clothes ----------------------------------------------------------------------

-- Only the visible limb is replaced. Keep the R15 joints, attachments and
-- collision geometry. Every armour tier covers the same set of limbs.
local function dressedLimb(rig: Model, name: string): Vector3
	local limb = Gear.body(rig, name)
	limb.Transparency = 1
	return limb.Size
end

-- Overlap the shoulder and elbow at the bend. A separate thumb curls
-- inward across the grip, with a leather cuff between sleeve and glove.
function Gear.sleeves(rig: Model, color: Color3, material: Material)
	local leather = Gear.COLORS.LEATHER
	local plate = material == "steel"
	for _, side in SIDES do
		local upper = side.name .. "UpperArm"
		local lower = side.name .. "LowerArm"
		local hand = side.name .. "Hand"
		local arm = dressedLimb(rig, upper)
		local forearm = dressedLimb(rig, lower)
		local palm = dressedLimb(rig, hand)
		local width = math.min(arm.X, arm.Z)
		local wrist = math.min(forearm.X, forearm.Z)
		local cap = if plate then 1.16 else 0.98
		local inset = -side.sign * width * 0.09
		oval(
			rig,
			upper,
			Vector3.new(width * cap, arm.Y * 0.87, width * cap),
			CFrame.new(inset, arm.Y * 0.19, 0),
			color,
			material
		)
		band(rig, upper, width * 0.76, arm.Y * 0.86, -arm.Y * 0.16, color, material)
		if plate then
			Gear.piece(
				rig,
				upper,
				Vector3.new(0.19, width * 1.11, width * 1.11),
				CFrame.new(inset, -arm.Y * 0.045, 0) * CFrame.Angles(0, 0, math.rad(90 - side.sign * 13)),
				shade(color, 0.84),
				material,
				CYLINDER
			)
		end
		band(rig, lower, wrist * 0.65, forearm.Y * 0.94, forearm.Y * 0.11, color, material)
		band(
			rig,
			lower,
			wrist * 0.69,
			forearm.Y * 0.31,
			-forearm.Y * 0.34,
			if plate then shade(color, 0.8) else leather,
			if plate then material else "leather"
		)
		local grip = math.clamp(math.min(palm.X, palm.Z), wrist * 0.9, wrist)
		oval(
			rig,
			hand,
			Vector3.new(grip * 0.59, palm.Y + wrist * 0.25, grip * 0.68),
			CFrame.new(0, -0.04 * wrist, 0),
			if plate then color else Gear.COLORS.DARK_LEATHER,
			if plate then material else "leather"
		)
		oval(
			rig,
			hand,
			Vector3.new(0.24, 0.32, 0.25) * grip,
			CFrame.new(-side.sign * grip * 0.215, 0, -grip * 0.2) * CFrame.Angles(math.rad(34), 0, 0),
			leather,
			"leather"
		)
	end
end

function Gear.skirt(rig: Model, length: number, color: Color3, material: Material)
	local hips = Gear.body(rig, "LowerTorso").Size
	oval(
		rig,
		"LowerTorso",
		Vector3.new(hips.X + 0.17, length * 1.19, hips.Z + 0.13),
		CFrame.new(0, hips.Y / 2 - length * 0.405, 0),
		color,
		material
	)
end

function Gear.tunic(rig: Model, color: Color3, length: number)
	local torso = Gear.body(rig, "UpperTorso").Size
	layer(rig, "UpperTorso", 0.04, torso.Y * 1.02, 0, color, "wool")
	Gear.skirt(rig, length, color, "wool")
	Gear.sleeves(rig, color, "wool")
end

-- Leave the quilted channels exposed down either side of the surcoat.
function Gear.gambeson(rig: Model, color: Color3)
	local torso = Gear.body(rig, "UpperTorso").Size
	local coat = layer(rig, "UpperTorso", 0.045, torso.Y * 1.02, 0, color, Enum.Material.Fabric)
	for _, sign in { -1, 1 } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(0.035, torso.Y, coat.Size.Z + 0.026),
			CFrame.new(sign * coat.Size.X * 0.44, 0, 0),
			shade(color, 0.73),
			Enum.Material.Fabric
		)
	end
	band(rig, "UpperTorso", torso.Z * 1.08, 0.3, torso.Y / 2 + 0.035, color, Enum.Material.Fabric)
	Gear.sleeves(rig, color, Enum.Material.Fabric)
	-- The end of the quilted shoulder overlaps a close-fitting sleeve.
	for _, side in SIDES do
		local name = side.name .. "UpperArm"
		local upper = Gear.body(rig, name).Size
		local width = math.min(upper.X, upper.Z)
		local seam = CFrame.new(-side.sign * width * 0.06, -upper.Y * 0.028, 0)
			* CFrame.Angles(0, 0, math.rad(90 - side.sign * 10))
		Gear.piece(
			rig,
			name,
			Vector3.new(0.092, width * 0.91, width * 0.91),
			seam,
			shade(color, 0.72),
			Enum.Material.Fabric,
			CYLINDER
		)
	end
	Gear.skirt(rig, 1.14, color, Enum.Material.Fabric)
end

function Gear.mail(rig: Model)
	local color = Gear.COLORS.MAIL
	local torso = Gear.body(rig, "UpperTorso").Size
	layer(rig, "UpperTorso", 0.05, torso.Y * 1.02, 0, color, "mail")
	Gear.sleeves(rig, color, "mail")
	Gear.skirt(rig, 1.3, color, "mail")
	Gear.boots(rig, Gear.COLORS.DARK_LEATHER)
end

-- Plate armour over mail. The cuirass has a breastplate in two halves that meet
-- in a central ridge, a gorget and a fauld over a mail skirt. The arms have
-- overlapping pauldrons, vambraces and gauntlets over fitted sleeves.
function Gear.fullPlate(rig: Model, color: Color3, material: Material?)
	local mat: Material = material or "steel"
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local hips = Gear.body(rig, "LowerTorso").Size
	-- The mail skirt first, so the fauld goes over it.
	layer(rig, "LowerTorso", 0.03, 0.95, hips.Y / 2 - 0.475, Gear.COLORS.MAIL, "mail")
	-- The backplate and sides, then the breastplate halves angled into a ridge.
	local base = layer(rig, "UpperTorso", 0.1, torso.Y * 0.96, -torso.Y * 0.01, color, mat)
	local baseAt = torsoPart.CFrame:PointToObjectSpace(base.Position)
	local half = base.Size.X / 2
	local angle = math.rad(13)
	local t = 0.1
	local ridgeZ = baseAt.Z - base.Size.Z / 2 - half * math.tan(angle) + t
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(half / math.cos(angle), base.Size.Y * 0.97, t),
			CFrame.new(0, baseAt.Y, ridgeZ) * CFrame.Angles(0, -s * angle, 0) * CFrame.new(s * half / 2, 0, t / 2),
			color,
			mat
		)
	end
	local neck = math.min(torso.X, torso.Z) * 1.1
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.3, neck, neck),
		CFrame.new(0, torso.Y / 2 + 0.02, 0) * UPRIGHT,
		color,
		mat,
		CYLINDER
	)
	layer(rig, "LowerTorso", 0.04, 0.3, hips.Y / 2 - 0.15, shade(color, 0.94), mat) -- fauld
	Gear.sleeves(rig, color, mat)
	Gear.boots(rig, color, mat)
end

-- A leather belt with an iron buckle at the top of the hips (2 parts).
function Gear.belt(rig: Model, color: Color3?)
	local body = Gear.body(rig, "LowerTorso")
	-- Fit at the waist, not around the flared hem below it.
	local front = math.min(reach(rig, body, -Z_AXIS), body.Size.Z / 2 + 0.18)
	local back = math.min(reach(rig, body, Z_AXIS), body.Size.Z / 2 + 0.21)
	local half = math.max(reach(rig, body, X_AXIS), reach(rig, body, -X_AXIS))
	local y = body.Size.Y / 2 - 0.12
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(half * 2 + 0.06, 0.2, front + back + 0.06),
		CFrame.new(0, y, (back - front) / 2),
		color or Gear.COLORS.LEATHER,
		Enum.Material.Leather
	)
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(0.26, 0.24, 0.06),
		CFrame.new(0, y, -(front + 0.06)),
		Gear.COLORS.IRON,
		"iron"
	)
end

-- A folded flap and stud over the pouch at the foot of the baldric.
function Gear.pouch(rig: Model)
	local body = Gear.body(rig, "LowerTorso")
	local back = math.min(reach(rig, body, Z_AXIS), body.Size.Z / 2 + 0.24)
	local bag = CFrame.new(-body.Size.X * 0.31, body.Size.Y / 2 - 0.32, back + 0.027)
		* CFrame.Angles(math.rad(-8), math.rad(-8), 0)
	oval(rig, "LowerTorso", Vector3.new(0.55, 0.57, 0.285), bag, Gear.COLORS.DARK_LEATHER, Enum.Material.Leather)
	oval(
		rig,
		"LowerTorso",
		Vector3.new(0.515, 0.335, 0.176),
		bag * CFrame.new(0, 0.09, 0.085),
		Gear.COLORS.LEATHER,
		Enum.Material.Leather
	)
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.one * 0.087,
		bag * CFrame.new(0, 0.025, 0.17),
		Gear.COLORS.GOLD,
		"steel",
		BALL
	)
end

-- A leather scabbard with an iron locket and chape, slung from the left hip (3 parts).
function Gear.scabbard(rig: Model)
	local body = Gear.body(rig, "LowerTorso")
	local left = reach(rig, body, -X_AXIS)
	local length = 2.1
	local top = CFrame.new(-(left + 0.1), body.Size.Y / 2 - 0.12, 0.12) * CFrame.Angles(math.rad(-25), 0, math.rad(-5))
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(0.16, length, 0.3),
		top * CFrame.new(0, -length / 2, 0),
		Gear.COLORS.DARK_LEATHER,
		"leather"
	)
	for _, y in { -0.15, -length + 0.12 } do
		Gear.piece(rig, "LowerTorso", Vector3.new(0.2, 0.22, 0.34), top * CFrame.new(0, y, 0), Gear.COLORS.IRON, "iron")
	end
end

-- A tabard over the chest and back, joined over the shoulders, with a skirt
-- that hangs to the knee: folds at the back and front panels split by a riding
-- vent, flaring a little and wrapping round the legs. An optional heraldic
-- charge in `emblem` (a chevron for Ravenhold, or a saltire), and a belt over
-- it.
function Gear.tabard(rig: Model, color: Color3, emblem: Color3?, charge: ("chevron" | "saltire")?)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local t = 0.06
	local width = torso.X * 0.8
	if color == Gear.COLORS.ROYAL_BLUE then
		color = shade(color, 1.21) -- let woad read in the shadow of the helmet
	end
	local chestFront = reach(rig, torsoPart, -Z_AXIS) + t / 2 + 0.01
	local chestBack = reach(rig, torsoPart, Z_AXIS) + t / 2 + 0.01
	local hipsPart = Gear.body(rig, "LowerTorso")
	local hips = hipsPart.Size
	local hipsFront = reach(rig, hipsPart, -Z_AXIS) + t / 2 + 0.01
	local hipsBack = reach(rig, hipsPart, Z_AXIS) + t / 2 + 0.01
	local length = 1.42
	local top = hips.Y / 2
	for _, z in { -chestFront, chestBack } do
		Gear.piece(rig, "UpperTorso", Vector3.new(width, torso.Y, t), CFrame.new(0, 0, z), color, Enum.Material.Fabric)
	end
	-- A folded yoke across the shoulders, under the collar.
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(width, t, chestFront + chestBack + t),
		CFrame.new(0, torso.Y / 2 + t / 2 - 0.01, (chestBack - chestFront) / 2),
		color,
		Enum.Material.Fabric
	)
	-- The skirt. A panel's hinge is at the belt; it hangs `length` below it.
	local panel = hips.X * 0.4
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"LowerTorso",
			Vector3.new(panel, length, t),
			CFrame.new(s * (panel / 2 + 0.015), top, -hipsFront)
				* CFrame.Angles(math.rad(4), s * math.rad(-7), 0)
				* CFrame.new(0, -length / 2, 0),
			color,
			Enum.Material.Fabric
		)
	end
	-- Two rear folds turn in at the hips and flare away from the legs.
	for _, sign in { -1, 1 } do
		local fold = CFrame.new(0, top, hipsBack + 0.048)
			* CFrame.Angles(math.rad(-7), sign * math.rad(7), 0)
			* CFrame.new(sign * panel / 2, -length / 2, 0)
		Gear.piece(
			rig,
			"LowerTorso",
			Vector3.new(panel, length, t),
			fold,
			shade(color, if sign == 1 then 0.92 else 1),
			Enum.Material.Fabric
		)
		if emblem and charge ~= "saltire" then
			Gear.piece(
				rig,
				"LowerTorso",
				Vector3.new(panel, 0.085, 0.024),
				fold * CFrame.new(0, -length / 2 + 0.122, t / 2),
				emblem,
				Enum.Material.Fabric
			)
		end
	end
	if emblem then
		local z = -(chestFront + t / 2 + 0.02)
		if charge == "saltire" then
			for i, sign in { -1, 1 } do
				Gear.piece(
					rig,
					"UpperTorso",
					Vector3.new(0.18, torso.Y * 0.95, 0.04),
					CFrame.new(0, 0, z - 0.006 * i) * CFrame.Angles(0, 0, sign * math.rad(40)),
					emblem,
					Enum.Material.Fabric
				)
			end
		else
			-- A chevron: two bands meeting in a point on the chest.
			local arm = torso.X * 0.42
			local apex = torso.Y * 0.18
			for i, sign in { -1, 1 } do
				local center = Vector3.new(
					sign * math.cos(math.rad(40)) * arm / 2,
					apex - math.sin(math.rad(40)) * arm / 2,
					z - 0.006 * i
				)
				Gear.piece(
					rig,
					"UpperTorso",
					Vector3.new(0.17, arm, 0.04),
					CFrame.new(center) * CFrame.Angles(0, 0, sign * math.rad(50)),
					emblem,
					Enum.Material.Fabric
				)
			end
		end
	end
	Gear.belt(rig)
end

-- A cloak from the shoulders. The back hangs in three pleats, each strip angled
-- against its neighbour so the folds catch the light, and two side panels
-- curve forward round the body (5 parts).
function Gear.cape(rig: Model, color: Color3, length: number?)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local back = reach(rig, torsoPart, Z_AXIS) + 0.04
	local len = length or 3.6
	local top = torso.Y / 2 - 0.04
	local strip = torso.X * 0.2
	local hang = CFrame.Angles(math.rad(-5), 0, 0) -- the hem swings back a little
	for i = -1, 1 do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(strip * 1.08, len, 0.08),
			CFrame.new(i * strip, top, back + (if i == 0 then 0.07 else 0))
				* CFrame.Angles(0, i * math.rad(16), 0)
				* hang
				* CFrame.new(0, -len / 2, 0.04),
			if i == 0 then color else shade(color, 0.88),
			"wool"
		)
	end
	local sideWidth = torso.X * 0.24
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(sideWidth, len * 0.97, 0.08),
			CFrame.new(s * strip * 1.5, top, back)
				* CFrame.Angles(0, s * math.rad(24), 0)
				* hang
				* CFrame.new(s * sideWidth / 2, -len * 0.485, 0.04),
			shade(color, 0.94),
			"wool"
		)
	end
end

-- A fur mantle sloping down over each shoulder.
function Gear.fur(rig: Model)
	local torso = Gear.body(rig, "UpperTorso").Size
	for _, sign in { -1, 1 } do
		oval(
			rig,
			"UpperTorso",
			Vector3.new(torso.X * 0.89, 0.71, torso.Z * 1.67),
			CFrame.new(sign * torso.X * 0.364, torso.Y / 2 - 0.086, 0) * CFrame.Angles(0, 0, -sign * math.rad(17)),
			Gear.COLORS.FUR,
			"wool"
		)
	end
end

-- Lay the strap against the surcoat. A brass slide and its tongue sit on
-- the rear strap, just below the shoulder.
function Gear.sash(rig: Model, color: Color3, material: Material?)
	local torso = Gear.body(rig, "UpperTorso")
	local front, back = reach(rig, torso, -Z_AXIS), reach(rig, torso, Z_AXIS)
	local angle = math.atan2(torso.Size.X * 0.65, torso.Size.Y)
	local length = torso.Size.Y / math.cos(angle)
	local leather = material == "leather"
	local strap = CFrame.new(0, 0, (back - front) / 2) * CFrame.Angles(0, 0, -angle)
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(if leather then 0.205 else 0.32, length, front + back + 0.08),
		strap,
		color,
		if leather then Enum.Material.Leather else Enum.Material.Fabric
	)
	if leather then
		Gear.pouch(rig)
		local slide = strap * CFrame.new(0, length * 0.22, (front + back) / 2 + 0.055)
		Gear.piece(rig, "UpperTorso", Vector3.new(0.29, 0.27, 0.05), slide, Gear.COLORS.GOLD, "steel")
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(0.19, 0.155, 0.045),
			slide * CFrame.new(0, 0, 0.023),
			color,
			Enum.Material.Leather
		)
	end
end

-- A quiver of arrows on the back with its strap across the chest.
function Gear.quiver(rig: Model)
	Gear.sash(rig, Gear.COLORS.DARK_LEATHER, "leather")
	local torsoPart = Gear.body(rig, "UpperTorso")
	local back = reach(rig, torsoPart, Z_AXIS) + 0.28
	local tilt = math.rad(70)
	local axis = Vector3.new(math.cos(tilt), math.sin(tilt), 0)
	local center = Vector3.new(0.3, 0.1, back)
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(2.0, 0.5, 0.5),
		CFrame.new(center) * CFrame.Angles(0, 0, tilt),
		Gear.COLORS.LEATHER,
		"leather",
		CYLINDER
	)
	local mouth = center + axis * 1.0
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.1, 0.58, 0.58),
		CFrame.new(mouth) * CFrame.Angles(0, 0, tilt),
		Gear.COLORS.DARK_LEATHER,
		"leather",
		CYLINDER
	)
	-- Fletchings sticking out of the mouth.
	for i, offset in { Vector3.new(-0.1, 0, 0), Vector3.new(0.08, 0, 0.07), Vector3.new(0.02, 0, -0.08) } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(0.04, 0.36, 0.16),
			CFrame.new(mouth + axis * (0.22 + 0.03 * i) + offset) * CFrame.Angles(0, 0, tilt - math.rad(90)),
			if i == 2 then Gear.COLORS.BLOOD else Gear.COLORS.WHITE,
			Enum.Material.Fabric
		)
	end
end

-- A fitted thigh, tall boot, reinforced knee or turned cuff, and a toe
-- projecting forward from the ankle. Keep the sole on the original plane.
function Gear.boots(rig: Model, color: Color3, material: Material?)
	local mat: Material = material or "leather"
	local plate = mat == "steel"
	for _, side in SIDES do
		local thigh = side.name .. "UpperLeg"
		local shin = side.name .. "LowerLeg"
		local foot = side.name .. "Foot"
		local leg = dressedLimb(rig, thigh)
		local calf = dressedLimb(rig, shin)
		local shoe = dressedLimb(rig, foot)
		local width = math.min(calf.X, calf.Z)
		band(
			rig,
			thigh,
			math.min(leg.X, leg.Z) * 0.86,
			leg.Y * 1.12,
			0,
			if plate then color else Gear.COLORS.BLACK_CLOTH,
			if plate then mat else Enum.Material.Fabric
		)
		band(rig, shin, width * 0.71, calf.Y * 1.12, -calf.Y * 0.02, color, mat)
		if plate then
			oval(
				rig,
				shin,
				Vector3.new(0.8, 0.61, 0.53) * width,
				CFrame.new(0, calf.Y * 0.45, -width * 0.27),
				color,
				mat
			)
		else
			band(rig, shin, width * 0.81, calf.Y * 0.18, calf.Y * 0.3, shade(color, 1.3), mat)
		end
		oval(
			rig,
			foot,
			Vector3.new(shoe.X * 0.78, shoe.Y + width * 0.21, shoe.Z * 1.18),
			CFrame.new(0, width * 0.105, -shoe.Z * 0.18),
			color,
			mat
		)
	end
end

-- Helmets and hoods --------------------------------------------------------------

-- A raised skull over a dark padded lining. The shallow dished brim
-- meets a thin rolled steel edge. The nasal version leaves the ears free.
function Gear.helmet(rig: Model, color: Color3, brim: boolean)
	local d = headSize(rig)
	local steel = color:Lerp(Gear.COLORS.STEEL, 0.38)
	oval(rig, "Head", Vector3.new(1.16, 0.94, 1.19) * d, CFrame.new(0, 0.31 * d, 0.046 * d), steel, "steel")
	band(rig, "Head", d * 1.18, d * 0.128, d * 0.281, color, "steel")
	if brim then
		oval(rig, "Head", Vector3.new(1.68, 0.205, 1.68) * d, CFrame.new(0, 0.21 * d, 0), steel, "steel")
		band(rig, "Head", d * 1.705, 0.047 * d, 0.19 * d, shade(steel, 1.28), "steel")
		oval(
			rig,
			"Head",
			Vector3.new(1.23, 1.15, 0.98) * d,
			CFrame.new(0, -0.08 * d, 0.21 * d),
			Gear.COLORS.IRON,
			"mail"
		)
	else
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.102, 0.48, 0.078) * d,
			CFrame.new(0, 0.056 * d, -0.611 * d) * CFrame.Angles(math.rad(14), 0, 0),
			steel,
			"steel"
		)
	end
end

-- A bascinet: a tall rounded skull with a mail aventail, and with `visor` a
-- pointed visor with an eye slit and breaths (3 parts, 7 with the visor).
function Gear.bascinet(rig: Model, color: Color3, visor: boolean)
	local d = headSize(rig)
	oval(rig, "Head", Vector3.new(1.18, 1.47, 1.22) * d, CFrame.new(0, 0.155 * d, 0), color, "steel")
	band(rig, "Head", 1.21 * d, 0.115 * d, 0.175 * d, shade(color, 0.82), "steel")
	band(rig, "Head", 1.22 * d, 0.52 * d, -0.32 * d, Gear.COLORS.MAIL, "mail")
	if visor then
		Gear.piece(rig, "Head", Vector3.new(0.92 * d, 0.62 * d, 0.2 * d), CFrame.new(0, 0, -0.62 * d), color, "steel")
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.12, 0.6 * d, 0.12),
			CFrame.new(0, 0, -0.72 * d) * CFrame.Angles(0, math.rad(45), 0),
			color,
			"steel"
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.7 * d, 0.06, 0.04),
			CFrame.new(0, 0.12 * d, -0.73 * d),
			SLIT,
			Enum.Material.SmoothPlastic
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.28 * d, 0.05, 0.04),
			CFrame.new(0.2 * d, -0.14 * d, -0.73 * d),
			SLIT,
			Enum.Material.SmoothPlastic
		)
	end
end

-- A closed great helm: a flat-topped drum with a face of two plates meeting
-- in a ridge down the middle, an eye slit in each, breaths on the right and a
-- reinforcing band round the crown, with an optional plume or horns
-- (7 parts, 10 with a plume, 11 with horns).
function Gear.greatHelm(rig: Model, color: Color3, plume: Color3?, horns: boolean?)
	local d = headSize(rig)
	local rim = shade(color, 0.82)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(1.12 * d, 1.22 * d, 1.22 * d),
		CFrame.new(0, 0.02 * d, 0) * UPRIGHT,
		color,
		"steel",
		CYLINDER
	)
	local angle = math.rad(14)
	local half = 0.48 * d
	local depth = 0.28 * d
	local ridgeZ = -0.6 * d - half * math.tan(angle) + 0.05 * d
	for _, s in { -1, 1 } do
		local plate = CFrame.new(0, 0.02 * d, ridgeZ) * CFrame.Angles(0, -s * angle, 0)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(half / math.cos(angle), 1.08 * d, depth),
			plate * CFrame.new(s * half / 2, 0, depth / 2),
			color,
			"steel"
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.3 * d, 0.06, 0.03),
			plate * CFrame.new(s * half * 0.52, 0.13 * d, -0.012),
			SLIT,
			Enum.Material.SmoothPlastic
		)
		if s == 1 then
			Gear.piece(
				rig,
				"Head",
				Vector3.new(0.16 * d, 0.24 * d, 0.03),
				plate * CFrame.new(half * 0.5, -0.24 * d, -0.012),
				SLIT,
				Enum.Material.DiamondPlate
			)
		end
	end
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.08, 1.25 * d, 1.25 * d),
		CFrame.new(0, 0.5 * d, 0) * UPRIGHT,
		rim,
		"steel",
		CYLINDER
	)
	if plume then
		-- A plume of dyed feathers sweeping back from an iron holder on the crown.
		local base = Vector3.new(0, 0.64 * d, 0.05)
		Gear.piece(rig, "Head", Vector3.one * 0.22, CFrame.new(base), rim, "iron", BALL)
		oval(
			rig,
			"Head",
			Vector3.new(0.26, 1.12, 0.36),
			CFrame.new(base + Vector3.new(0, 0.39, 0.29)) * CFrame.Angles(math.rad(45), 0, 0),
			plume,
			Enum.Material.Fabric
		)
		oval(
			rig,
			"Head",
			Vector3.new(0.21, 1.08, 0.29),
			CFrame.new(base + Vector3.new(0, 0.53, 0.9)) * CFrame.Angles(math.rad(114), 0, 0),
			shade(plume, 0.82),
			Enum.Material.Fabric
		)
	end
	if horns then
		local horn = Color3.fromRGB(176, 164, 140)
		for _, s in { -1, 1 } do
			local root = CFrame.new(s * 0.58 * d, 0.36 * d, 0) * CFrame.Angles(0, 0, s * math.rad(-60))
			Gear.piece(
				rig,
				"Head",
				Vector3.new(0.28, 0.8, 0.28),
				root * CFrame.new(0, 0.4, 0),
				horn,
				Enum.Material.Marble
			)
			Gear.piece(
				rig,
				"Head",
				Vector3.new(0.2, 0.7, 0.2),
				root * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, s * math.rad(45)) * CFrame.new(0, 0.33, 0),
				shade(horn, 0.8),
				Enum.Material.Marble
			)
		end
	end
end

-- A mail coif round the head and a mail tippet over the shoulders (2 parts).
-- Wear a helmet over it: it frames the face below the helmet's rim.
function Gear.coif(rig: Model)
	local d = headSize(rig)
	local torso = Gear.body(rig, "UpperTorso").Size
	oval(rig, "Head", Vector3.new(1.21, 1.32, 1.17) * d, CFrame.new(0, 0, 0.135 * d), Gear.COLORS.MAIL, "mail")
	oval(
		rig,
		"UpperTorso",
		Vector3.new(torso.X * 1.13, 0.61, torso.Z * 1.52),
		CFrame.new(0, torso.Y / 2 - 0.1, 0),
		Gear.COLORS.MAIL,
		"mail"
	)
end

-- A deep cowl drawn forward over the brow and gathered around the neck.
function Gear.hood(rig: Model, color: Color3)
	local d = headSize(rig)
	local torso = Gear.body(rig, "UpperTorso").Size
	oval(
		rig,
		"Head",
		Vector3.new(1.18, 1.46, 1.18) * d,
		CFrame.new(0, 0.074 * d, 0.123 * d),
		color,
		Enum.Material.Fabric
	)
	oval(
		rig,
		"Head",
		Vector3.new(1.12, 0.86, 1.13) * d,
		CFrame.new(0, 0.399 * d, -0.084 * d) * CFrame.Angles(math.rad(12), 0, 0),
		color,
		Enum.Material.Fabric
	)
	for _, sign in { -1, 1 } do
		oval(
			rig,
			"Head",
			Vector3.new(0.235, 1.03, 0.61) * d,
			CFrame.new(sign * 0.424 * d, -0.03 * d, -0.191 * d) * CFrame.Angles(0, 0, -sign * math.rad(8)),
			shade(color, 0.84),
			Enum.Material.Fabric
		)
	end
	oval(
		rig,
		"UpperTorso",
		Vector3.new(torso.X * 1.19, 0.72, torso.Z * 1.62),
		CFrame.new(0, torso.Y / 2 - 0.11, 0),
		color,
		Enum.Material.Fabric
	)
end

-- Long layered hair framing the face, for the princess (5 parts).
function Gear.hair(rig: Model, color: Color3)
	local d = headSize(rig)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.98 * d, 1.22 * d, 1.22 * d),
		CFrame.new(0, 0.12 * d, 0.1 * d) * LENGTHWISE,
		color,
		Enum.Material.Fabric,
		CYLINDER
	)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.96 * d, 1.45 * d, 0.22 * d),
		CFrame.new(0, -0.5 * d, 0.5 * d),
		color,
		Enum.Material.Fabric
	)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.82 * d, 0.9 * d, 0.2 * d),
		CFrame.new(0, -1.55 * d, 0.53 * d),
		shade(color, 0.9),
		Enum.Material.Fabric
	)
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.16 * d, 0.75 * d, 0.3 * d),
			CFrame.new(s * 0.52 * d, -0.12 * d, -0.1 * d),
			color,
			Enum.Material.Fabric
		)
	end
end

-- A crown with four points, sitting on whatever is on the head (5 parts).
function Gear.crown(rig: Model, color: Color3)
	local head = Gear.body(rig, "Head")
	local top = reach(rig, head, Y_AXIS)
	local radius = reach(rig, head, X_AXIS) + 0.04
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.26, radius * 2, radius * 2),
		CFrame.new(0, top - 0.1, 0) * UPRIGHT,
		color,
		"steel",
		CYLINDER
	)
	for i = 0, 3 do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.14, 0.34, 0.1),
			CFrame.new(0, top + 0.12, 0)
				* CFrame.Angles(0, (i + 0.5) * math.pi / 2, 0)
				* CFrame.new(0, 0, -radius + 0.04),
			color,
			"steel"
		)
	end
end

-- A fine gold circlet across the brow with one jewel (2 parts).
function Gear.circlet(rig: Model, color: Color3, jewel: Color3)
	local d = headSize(rig)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.07, 1.08 * d, 1.08 * d),
		CFrame.new(0, 0.3 * d, 0) * UPRIGHT,
		color,
		"steel",
		CYLINDER
	)
	Gear.piece(rig, "Head", Vector3.one * 0.16, CFrame.new(0, 0.3 * d, -0.55 * d), jewel, Enum.Material.Glass, BALL)
end

-- A long gown from the waist to the floor: an outer skirt of eight flared
-- panels with a hem in `trim`, over an underskirt in `under` that shows in the
-- folds. Hides the legs (24 parts).
function Gear.gown(rig: Model, color: Color3, under: Color3, trim: Color3)
	for _, name in { "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" } do
		Gear.body(rig, name).Transparency = 1
	end
	local hips = Gear.body(rig, "LowerTorso")
	local foot = Gear.body(rig, "LeftFoot")
	local floor = hips.CFrame:PointToObjectSpace(foot.Position).Y - foot.Size.Y / 2
	local top = hips.Size.Y / 2
	local height = top - floor - 0.05
	local diagonal = 1 / math.sqrt(2)
	for layerIndex = 1, 2 do
		local outer = layerIndex == 1
		local flare = math.rad(if outer then 13 else 8)
		local inset = if outer then 0 else 0.05
		local rx = hips.Size.X / 2 + 0.1 - inset
		local rz = hips.Size.Z / 2 + 0.12 - inset
		local cut = 0.32
		local length = height / math.cos(flare)
		local spread = length * math.sin(flare) * math.tan(math.rad(22.5)) -- each edge widens this much toward the hem
		-- The waistline is an octagon (a rectangle with cut corners): each edge's
		-- centre, outward direction and width.
		local edges = {
			{ 0, -rz, 0, -1, 2 * (rx - cut) },
			{ 0, rz, 0, 1, 2 * (rx - cut) },
			{ rx, 0, 1, 0, 2 * (rz - cut) },
			{ -rx, 0, -1, 0, 2 * (rz - cut) },
		}
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(
					edges,
					{ sx * (rx - cut / 2), sz * (rz - cut / 2), sx * diagonal, sz * diagonal, cut * math.sqrt(2) }
				)
			end
		end
		for _, edge in edges do
			local yaw = math.atan2(-edge[3], -edge[4]) -- turns the panel's -Z outward
			local width = edge[5] + spread
			local hinge = CFrame.new(edge[1], top, edge[2]) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(flare, 0, 0)
			Gear.piece(
				rig,
				"LowerTorso",
				Vector3.new(width, length, 0.06),
				hinge * CFrame.new(0, -length / 2, 0),
				if outer then color else under,
				"wool"
			)
			if outer then
				Gear.piece(
					rig,
					"LowerTorso",
					Vector3.new(width, 0.2, 0.04),
					hinge * CFrame.new(0, -length + 0.1, -0.05),
					trim,
					"wool"
				)
			end
		end
	end
end

-- Shields ------------------------------------------------------------------------

-- A shield on the left forearm, painted `color` with a charge in `trim`:
-- "round" (planks, an iron rim and boss, a saltire) or "kite" (a round top
-- tapering to a point, with a chevron). 6 parts.
function Gear.shield(rig: Model, kind: "round" | "kite", color: Color3, trim: Color3)
	local arm = Gear.body(rig, "LeftLowerArm")
	local out = -(reach(rig, arm, -X_AXIS) + 0.14)
	local iron = Gear.COLORS.IRON
	if kind == "round" then
		local diameter = 2.6
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.16, diameter, diameter),
			CFrame.new(out, 0, 0),
			color,
			"planks",
			CYLINDER
		)
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.12, diameter + 0.16, diameter + 0.16),
			CFrame.new(out + 0.03, 0, 0),
			iron,
			"iron",
			CYLINDER
		)
		for _, sign in { -1, 1 } do
			Gear.piece(
				rig,
				"LeftLowerArm",
				Vector3.new(0.03, diameter * 0.92, 0.22),
				CFrame.new(out - 0.09 - 0.004 * sign, 0, 0) * CFrame.Angles(sign * math.rad(45), 0, 0),
				trim,
				"wool"
			)
		end
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.04, 0.95, 0.95),
			CFrame.new(out - 0.1, 0, 0),
			iron,
			"iron",
			CYLINDER
		)
		Gear.piece(rig, "LeftLowerArm", Vector3.one * 0.62, CFrame.new(out - 0.08, 0, 0), iron, "iron", BALL)
	else
		-- A kite: a round top, straight sides, then tapering to a point.
		local width = 1.6
		local thick = 0.14
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(thick - 0.02, width, width),
			CFrame.new(out, 0.6, 0),
			color,
			"planks",
			CYLINDER
		)
		Gear.piece(rig, "LeftLowerArm", Vector3.new(thick, 0.8, width), CFrame.new(out, 0.2, 0), color, "planks")
		for _, sign in { -1, 1 } do
			triangle(
				rig,
				"LeftLowerArm",
				Vector3.new(out, -0.19, 0),
				-Y_AXIS,
				1.65,
				Z_AXIS * sign,
				width / 2,
				thick,
				color,
				"planks"
			)
		end
		-- A chevron: two bands meeting in a point near the top.
		local length = 1.0
		for i, sign in { -1, 1 } do
			local center = Vector3.new(
				out - 0.085 - 0.004 * i,
				0.35 - math.sin(math.rad(40)) * length / 2,
				sign * math.cos(math.rad(40)) * length / 2
			)
			Gear.piece(
				rig,
				"LeftLowerArm",
				Vector3.new(0.03, length, 0.2),
				CFrame.new(center) * CFrame.Angles(-sign * math.rad(50), 0, 0),
				trim,
				"wool"
			)
		end
	end
end

return Gear
