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

-- An upright round shell (a cylinder) round a limb over what is already worn
-- there, `height` tall with its centre `y` above the part's centre. Square R15
-- limbs have bevelled edges, so 0.88 of the corner distance clears them.
local function tube(
	rig: Model,
	bodyName: string,
	pad: number,
	height: number,
	y: number,
	color: Color3,
	material: Material
): Part
	local body = Gear.body(rig, bodyName)
	local half = math.max(reach(rig, body, X_AXIS), reach(rig, body, -X_AXIS))
	local front, back = reach(rig, body, -Z_AXIS), reach(rig, body, Z_AXIS)
	local depth = (front + back) / 2
	local diameter = 2 * (math.sqrt(half * half + depth * depth) * 0.88 + pad)
	return Gear.piece(
		rig,
		bodyName,
		Vector3.new(height, diameter, diameter),
		CFrame.new(0, y, (back - front) / 2) * UPRIGHT,
		color,
		material,
		CYLINDER
	)
end

-- The part-space offset of a piece welded to `body`.
local function offsetOf(body: BasePart, part: BasePart): CFrame
	return (body.CFrame:ToObjectSpace(part.CFrame))
end

-- Faces ------------------------------------------------------------------------

-- A face in place of the default decal: eyes set under the brow, brows in the
-- hair colour, a nose, and with `beard` a short beard along the jaw and a
-- moustache (5 parts, 7 with a beard). Skin parts use `skin` exactly, so
-- Rigs.make can swap the tone; hair uses `hair` (Gear.HAIRS[1] to be swapped).
function Gear.face(rig: Model, skin: Color3, hair: Color3, beard: boolean?)
	local head = Gear.body(rig, "Head")
	for _, child in head:GetChildren() do
		if child:IsA("Decal") then
			child:Destroy()
		end
	end
	local d = headSize(rig)
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"Head",
			Vector3.one * 0.1 * d,
			CFrame.new(s * 0.17 * d, 0.07 * d, -0.465 * d),
			EYE,
			Enum.Material.SmoothPlastic,
			BALL
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.24 * d, 0.05 * d, 0.07 * d),
			CFrame.new(s * 0.17 * d, 0.17 * d, -0.48 * d) * CFrame.Angles(0, 0, s * math.rad(-7)),
			hair,
			Enum.Material.Fabric
		)
	end
	-- The nose: a Wedge's upright face lies on the face, its slope runs down
	-- and out to the tip, and its flat bottom is under the nostrils.
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.13 * d, 0.25 * d, 0.13 * d),
		CFrame.new(0, -0.03 * d, -0.535 * d),
		skin,
		Enum.Material.SmoothPlastic,
		WEDGE
	)
	if beard then
		-- An upright disc a little bigger than the jaw shows only along it.
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.3 * d, 1.0 * d, 1.0 * d),
			CFrame.new(0, -0.36 * d, -0.06 * d) * UPRIGHT,
			hair,
			Enum.Material.Fabric,
			CYLINDER
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.34 * d, 0.07 * d, 0.08 * d),
			CFrame.new(0, -0.2 * d, -0.53 * d),
			hair,
			Enum.Material.Fabric
		)
	end
end

-- Clothes ----------------------------------------------------------------------

-- A skirt of four straight panels (front, back and sides) hanging `length`
-- from the top of the hips, over whatever is already worn there.
function Gear.skirt(rig: Model, length: number, color: Color3, material: Material)
	local body = Gear.body(rig, "LowerTorso")
	local t = 0.07
	local front, back = reach(rig, body, -Z_AXIS), reach(rig, body, Z_AXIS)
	local right, left = reach(rig, body, X_AXIS), reach(rig, body, -X_AXIS)
	local y = body.Size.Y / 2 - length / 2
	local width = right + left + 2 * t
	local midX = (right - left) / 2
	local midZ = (back - front) / 2
	Gear.piece(rig, "LowerTorso", Vector3.new(width, length, t), CFrame.new(midX, y, -(front + t / 2)), color, material)
	Gear.piece(rig, "LowerTorso", Vector3.new(width, length, t), CFrame.new(midX, y, back + t / 2), color, material)
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(t, length, front + back),
		CFrame.new(right + t / 2, y, midZ),
		color,
		material
	)
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(t, length, front + back),
		CFrame.new(-(left + t / 2), y, midZ),
		color,
		material
	)
end

-- A plain wool tunic: body and a skirt to `length` below the hips (5 parts).
function Gear.tunic(rig: Model, color: Color3, length: number)
	local torso = Gear.body(rig, "UpperTorso").Size
	layer(rig, "UpperTorso", 0.06, torso.Y * 1.03, 0, color, "wool")
	Gear.skirt(rig, length, color, "wool")
end

-- A padded gambeson quilted in vertical channels, with a standing collar,
-- full sleeves and a skirt to mid-thigh (18 parts).
function Gear.gambeson(rig: Model, color: Color3)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local seam = shade(color, 0.74)
	local coat = layer(rig, "UpperTorso", 0.09, torso.Y * 1.03, 0, color, "wool")
	local coatFront = offsetOf(torsoPart, coat).Position.Z - coat.Size.Z / 2
	-- Quilting: stitched channels down the front.
	for i = -2, 2 do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(0.045, torso.Y * 0.92, 0.03),
			CFrame.new(i * coat.Size.X * 0.18, -torso.Y * 0.02, coatFront - 0.01),
			seam,
			"wool"
		)
	end
	-- A standing collar round the neck.
	local neck = math.min(torso.X, torso.Z) * 0.95
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.26, neck, neck),
		CFrame.new(0, torso.Y / 2 + 0.06, 0) * UPRIGHT,
		color,
		"wool",
		CYLINDER
	)
	for _, side in SIDES do
		local upper = Gear.body(rig, side.name .. "UpperArm").Size
		local lower = Gear.body(rig, side.name .. "LowerArm").Size
		tube(rig, side.name .. "UpperArm", 0.06, upper.Y * 1.02, 0, color, "wool")
		tube(rig, side.name .. "LowerArm", 0.05, lower.Y * 0.9, lower.Y * 0.04, shade(color, 0.95), "wool")
	end
	Gear.skirt(rig, 1.2, color, "wool")
	local hipsPart = Gear.body(rig, "LowerTorso")
	local front = reach(rig, hipsPart, -Z_AXIS)
	for i = -1, 1 do
		Gear.piece(
			rig,
			"LowerTorso",
			Vector3.new(0.045, 1.1, 0.03),
			CFrame.new(i * hipsPart.Size.X * 0.3, hipsPart.Size.Y / 2 - 0.6, -(front + 0.01)),
			seam,
			"wool"
		)
	end
end

-- A long mail hauberk: body, full sleeves, a standing collar and a skirt whose
-- hem shows at the sides of a tabard (10 parts).
function Gear.mail(rig: Model)
	local color = Gear.COLORS.MAIL
	local torso = Gear.body(rig, "UpperTorso").Size
	layer(rig, "UpperTorso", 0.05, torso.Y * 1.02, 0, color, "mail")
	local neck = math.min(torso.X, torso.Z) * 0.92
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.22, neck, neck),
		CFrame.new(0, torso.Y / 2 + 0.05, 0) * UPRIGHT,
		color,
		"mail",
		CYLINDER
	)
	for _, side in SIDES do
		local upper = Gear.body(rig, side.name .. "UpperArm").Size
		local lower = Gear.body(rig, side.name .. "LowerArm").Size
		tube(rig, side.name .. "UpperArm", 0.04, upper.Y * 1.02, 0, color, "mail")
		tube(rig, side.name .. "LowerArm", 0.03, lower.Y * 0.86, lower.Y * 0.06, color, "mail")
	end
	Gear.skirt(rig, 1.35, color, "mail")
end

-- Plate armour over mail. The cuirass has a breastplate in two halves that meet
-- in a central ridge, a gorget and a fauld over a mail skirt. The arms have
-- round rerebraces and vambraces, pauldrons of a domed cap and two lames,
-- couters, flared gauntlet cuffs and gauntlets; the legs round cuisses and
-- greaves, poleyns and sabatons (30 parts).
function Gear.fullPlate(rig: Model, color: Color3, material: Material?)
	local mat: Material = material or "steel"
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local hips = Gear.body(rig, "LowerTorso").Size
	-- The mail skirt first, so the fauld goes over it.
	layer(rig, "LowerTorso", 0.03, 0.95, hips.Y / 2 - 0.475, Gear.COLORS.MAIL, "mail")
	-- The backplate and sides, then the breastplate halves angled into a ridge.
	local base = layer(rig, "UpperTorso", 0.1, torso.Y * 0.96, -torso.Y * 0.01, color, mat)
	local baseAt = offsetOf(torsoPart, base).Position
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
	for _, side in SIDES do
		local s = side.sign
		local upperName = side.name .. "UpperArm"
		local upper = Gear.body(rig, upperName).Size
		local rerebrace = tube(rig, upperName, 0.05, upper.Y * 0.62, -upper.Y * 0.18, color, mat)
		local armWidth = rerebrace.Size.Y
		-- Pauldron: a cap whose round top shows from the front, and two lames
		-- below it, each angled out over the one beneath.
		local cap = armWidth * 1.08
		Gear.piece(
			rig,
			upperName,
			Vector3.new(upper.Z * 1.35, cap, cap),
			CFrame.new(s * 0.08, upper.Y * 0.24, 0) * LENGTHWISE,
			color,
			mat,
			CYLINDER
		)
		for k = 1, 2 do
			Gear.piece(
				rig,
				upperName,
				Vector3.new(armWidth * (1.08 - 0.05 * k), 0.18, upper.Z * (1.4 - 0.04 * k)),
				CFrame.new(s * 0.1, upper.Y * 0.24 - 0.24 - 0.17 * k, 0) * CFrame.Angles(0, 0, s * math.rad(-8 * k)),
				shade(color, 1 - 0.03 * k),
				mat
			)
		end
		local lowerName = side.name .. "LowerArm"
		local lower = Gear.body(rig, lowerName).Size
		local vambrace = tube(rig, lowerName, 0.05, lower.Y * 0.72, -lower.Y * 0.1, color, mat)
		tube(rig, lowerName, 0.07, 0.26, -lower.Y / 2 + 0.1, color, mat) -- flared cuff
		Gear.piece(
			rig,
			lowerName,
			Vector3.one * lower.X * 0.66,
			CFrame.new(0, lower.Y * 0.48, vambrace.Size.Y * 0.3),
			color,
			mat,
			BALL
		) -- couter
		local hand = Gear.body(rig, side.name .. "Hand").Size
		layer(rig, side.name .. "Hand", 0.05, hand.Y * 1.1, 0, shade(color, 0.92), mat) -- gauntlet
		local thigh = Gear.body(rig, side.name .. "UpperLeg").Size
		tube(rig, side.name .. "UpperLeg", 0.05, thigh.Y * 0.78, thigh.Y * 0.04, color, mat) -- cuisse
		local shinName = side.name .. "LowerLeg"
		local shin = Gear.body(rig, shinName).Size
		local greave = tube(rig, shinName, 0.05, shin.Y * 0.76, -shin.Y * 0.09, color, mat)
		Gear.piece(
			rig,
			shinName,
			Vector3.one * shin.X * 0.68,
			CFrame.new(0, shin.Y * 0.45, -greave.Size.Y * 0.3),
			color,
			mat,
			BALL
		) -- poleyn
		local foot = Gear.body(rig, side.name .. "Foot").Size
		layer(rig, side.name .. "Foot", 0.05, foot.Y * 1.25, foot.Y * 0.1, shade(color, 0.92), mat) -- sabaton
	end
end

-- A leather belt with an iron buckle at the top of the hips (2 parts).
function Gear.belt(rig: Model, color: Color3?)
	local body = Gear.body(rig, "LowerTorso")
	local front, back = reach(rig, body, -Z_AXIS), reach(rig, body, Z_AXIS)
	local half = math.max(reach(rig, body, X_AXIS), reach(rig, body, -X_AXIS))
	local y = body.Size.Y / 2 - 0.12
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(half * 2 + 0.06, 0.2, front + back + 0.06),
		CFrame.new(0, y, (back - front) / 2),
		color or Gear.COLORS.DARK_LEATHER,
		"leather"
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

-- A leather pouch hanging from the belt on the right hip (1 part).
function Gear.pouch(rig: Model, color: Color3?)
	local body = Gear.body(rig, "LowerTorso")
	local right = reach(rig, body, X_AXIS)
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(0.22, 0.42, 0.44),
		CFrame.new(right + 0.11, body.Size.Y / 2 - 0.36, -0.08),
		color or Gear.COLORS.LEATHER,
		"leather"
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
-- that hangs to the knee: a back panel and two front panels split by a riding
-- vent, flaring a little and wrapping round the legs. An optional heraldic
-- charge in `emblem` (a chevron for Ravenhold, or a saltire), and a belt over
-- it (9 parts, 11 with an emblem).
function Gear.tabard(rig: Model, color: Color3, emblem: Color3?, charge: ("chevron" | "saltire")?)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local t = 0.06
	local width = torso.X * 0.8
	local chestFront = reach(rig, torsoPart, -Z_AXIS) + t / 2 + 0.01
	local chestBack = reach(rig, torsoPart, Z_AXIS) + t / 2 + 0.01
	local hipsPart = Gear.body(rig, "LowerTorso")
	local hips = hipsPart.Size
	local hipsFront = reach(rig, hipsPart, -Z_AXIS) + t / 2 + 0.01
	local hipsBack = reach(rig, hipsPart, Z_AXIS) + t / 2 + 0.01
	local length = 1.6
	local top = hips.Y / 2
	for _, z in { -chestFront, chestBack } do
		Gear.piece(rig, "UpperTorso", Vector3.new(width, torso.Y, t), CFrame.new(0, 0, z), color, "wool")
	end
	-- Over the shoulders, front to back.
	local strap = width * 0.3
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(strap, t, chestFront + chestBack + t),
			CFrame.new(s * (width - strap) / 2, torso.Y / 2 + t / 2 - 0.01, (chestBack - chestFront) / 2),
			color,
			"wool"
		)
	end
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
			"wool"
		)
	end
	Gear.piece(
		rig,
		"LowerTorso",
		Vector3.new(hips.X * 0.8, length, t),
		CFrame.new(0, top, hipsBack) * CFrame.Angles(math.rad(-4), 0, 0) * CFrame.new(0, -length / 2, 0),
		shade(color, 0.94),
		"wool"
	)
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
					"wool"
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
					"wool"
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

-- A fur mantle over the shoulders (2 parts).
function Gear.fur(rig: Model)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local mantle = layer(rig, "UpperTorso", 0.14, 0.5, torso.Y / 2 - 0.12, Gear.COLORS.FUR, "wool")
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(mantle.Size.X * 0.94, 0.55, 0.55),
		CFrame.new(0, torso.Y / 2 + 0.06, torsoPart.CFrame:PointToObjectSpace(mantle.Position).Z + 0.12),
		shade(Gear.COLORS.FUR, 0.85),
		"wool",
		CYLINDER
	)
end

-- A cloth sash or strap worn diagonally from the right shoulder (1 part).
function Gear.sash(rig: Model, color: Color3, material: Material?)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local front, back = reach(rig, torsoPart, -Z_AXIS), reach(rig, torsoPart, Z_AXIS)
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.3, torsoPart.Size.Y * 1.3, front + back + 0.06),
		CFrame.new(0, 0, (back - front) / 2) * CFrame.Angles(0, 0, math.rad(38)),
		color,
		material or "wool"
	)
end

-- A quiver of arrows on the back with its strap across the chest (6 parts).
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

-- Leather bracers on both forearms (2 parts).
function Gear.bracers(rig: Model, color: Color3)
	for _, side in SIDES do
		local arm = Gear.body(rig, side.name .. "LowerArm").Size
		layer(rig, side.name .. "LowerArm", 0.05, arm.Y * 0.6, -arm.Y * 0.12, color, "leather")
	end
end

-- Boots (or cloth leg wraps) to below the knee with a turned-down cuff (4 parts).
function Gear.boots(rig: Model, color: Color3, material: Material?)
	local mat: Material = material or "leather"
	for _, side in SIDES do
		local name = side.name .. "LowerLeg"
		local shin = Gear.body(rig, name).Size
		layer(rig, name, 0.05, shin.Y * 0.62, -shin.Y * 0.19, color, mat)
		layer(rig, name, 0.04, 0.16, shin.Y * 0.12, shade(color, 0.85), mat)
	end
end

-- Helmets and hoods --------------------------------------------------------------

-- A kettle hat (wide brim, 4 parts) or a nasal helm (no brim, 4 parts).
function Gear.helmet(rig: Model, color: Color3, brim: boolean)
	local d = headSize(rig)
	if brim then
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.45 * d, 1.16 * d, 1.16 * d),
			CFrame.new(0, 0.35 * d, 0) * UPRIGHT,
			color,
			"steel",
			CYLINDER
		)
		Gear.piece(rig, "Head", Vector3.one * d, CFrame.new(0, 0.3 * d, 0), color, "steel", BALL)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.07, 1.9 * d, 1.9 * d),
			CFrame.new(0, 0.15 * d, 0) * UPRIGHT,
			color,
			"steel",
			CYLINDER
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.07, 0.12, 0.5 * d),
			CFrame.new(0, 0.79 * d, 0),
			shade(color, 0.85),
			"iron"
		)
	else
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.4 * d, 1.14 * d, 1.14 * d),
			CFrame.new(0, 0.32 * d, 0) * UPRIGHT,
			color,
			"steel",
			CYLINDER
		)
		Gear.piece(rig, "Head", Vector3.one * d, CFrame.new(0, 0.4 * d, 0), color, "steel", BALL)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.1, 1.18 * d, 1.18 * d),
			CFrame.new(0, 0.17 * d, 0) * UPRIGHT,
			shade(color, 0.8),
			"iron",
			CYLINDER
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.13, 0.42 * d, 0.06),
			CFrame.new(0, -0.02 * d, -0.6 * d),
			shade(color, 0.8),
			"iron"
		)
	end
end

-- A bascinet: a tall rounded skull with a mail aventail, and with `visor` a
-- pointed visor with an eye slit and breaths (3 parts, 7 with the visor).
function Gear.bascinet(rig: Model, color: Color3, visor: boolean)
	local d = headSize(rig)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.5 * d, 1.14 * d, 1.14 * d),
		CFrame.new(0, 0.3 * d, 0) * UPRIGHT,
		color,
		"steel",
		CYLINDER
	)
	Gear.piece(rig, "Head", Vector3.one * 1.02 * d, CFrame.new(0, 0.45 * d, 0), color, "steel", BALL)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.5 * d, 1.22 * d, 1.22 * d),
		CFrame.new(0, -0.32 * d, 0) * UPRIGHT,
		Gear.COLORS.MAIL,
		"mail",
		CYLINDER
	)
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
-- (7 parts, 9 with a plume, 11 with horns).
function Gear.greatHelm(rig: Model, color: Color3, plume: Color3?, horns: boolean?)
	local d = headSize(rig)
	local band = shade(color, 0.82)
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
		band,
		"steel",
		CYLINDER
	)
	if plume then
		-- A plume of dyed feathers sweeping back from an iron holder on the crown.
		local base = Vector3.new(0, 0.64 * d, 0.05)
		local lean = math.rad(35)
		local length = 1.2
		local axis = Vector3.new(0, math.cos(lean), math.sin(lean))
		Gear.piece(rig, "Head", Vector3.one * 0.22, CFrame.new(base), band, "iron", BALL)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(length, 0.34, 0.34),
			CFrame.new(base + axis * length / 2) * CFrame.Angles(lean, 0, 0) * UPRIGHT,
			plume,
			Enum.Material.Fabric,
			CYLINDER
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
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.9 * d, 1.1 * d, 1.1 * d),
		CFrame.new(0, 0.05 * d, 0.1 * d) * LENGTHWISE,
		Gear.COLORS.MAIL,
		"mail",
		CYLINDER
	)
	layer(rig, "UpperTorso", 0.05, 0.32, torso.Y / 2 - 0.15, Gear.COLORS.MAIL, "mail")
end

-- A loose wool hood: the cowl round the head, a liripipe tail down the back,
-- and a shoulder cape that comes to a point on the chest (6 parts).
function Gear.hood(rig: Model, color: Color3)
	local d = headSize(rig)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.95 * d, 1.3 * d, 1.3 * d),
		CFrame.new(0, 0.15 * d, 0.12 * d) * LENGTHWISE,
		color,
		"wool",
		CYLINDER
	)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.22, 1.1, 0.14),
		CFrame.new(0, 0.3 * d, 0.7 * d) * CFrame.Angles(math.rad(-12), 0, 0) * CFrame.new(0, -0.55, 0),
		shade(color, 0.9),
		"wool"
	)
	local cape = layer(rig, "UpperTorso", 0.07, 0.55, torso.Y / 2 - 0.25, color, "wool")
	local at = offsetOf(torsoPart, cape).Position
	local bottom = at.Y - cape.Size.Y / 2 + 0.04
	local frontZ = at.Z - cape.Size.Z / 2 - 0.02
	for _, s in { -1, 1 } do
		triangle(
			rig,
			"UpperTorso",
			Vector3.new(0, bottom, frontZ),
			-Y_AXIS,
			0.45,
			X_AXIS * s,
			cape.Size.X / 2,
			0.07,
			shade(color, 0.96),
			"wool"
		)
	end
	-- The back of the shoulder cape, hanging a little lower.
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(cape.Size.X * 0.9, 0.4, 0.07),
		CFrame.new(0, bottom - 0.16, at.Z + cape.Size.Z / 2 + 0.01) * CFrame.Angles(math.rad(-6), 0, 0),
		shade(color, 0.92),
		"wool"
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
