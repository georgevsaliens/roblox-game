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

Gear.COLORS = {
	ROYAL_BLUE = Color3.fromRGB(36, 56, 112),
	DEEP_BLUE = Color3.fromRGB(24, 36, 76),
	GOLD = Color3.fromRGB(190, 152, 64),
	STEEL = Color3.fromRGB(176, 178, 182),
	IRON = Color3.fromRGB(100, 100, 104),
	DARK_STEEL = Color3.fromRGB(54, 54, 58),
	MAIL = Color3.fromRGB(132, 132, 134),
	BLACK_CLOTH = Color3.fromRGB(30, 28, 29),
	BLOOD = Color3.fromRGB(104, 30, 30),
	LEATHER = Color3.fromRGB(104, 76, 54),
	DARK_LEATHER = Color3.fromRGB(64, 46, 34),
	LINEN = Color3.fromRGB(200, 188, 162),
	GAMBESON = Color3.fromRGB(166, 148, 116),
	FUR = Color3.fromRGB(98, 80, 62),
	WOOD = Color3.fromRGB(112, 82, 54),
	WHITE = Color3.fromRGB(226, 222, 212),
}

Gear.SKINS = {
	Color3.fromRGB(240, 200, 168),
	Color3.fromRGB(226, 176, 134),
	Color3.fromRGB(200, 144, 104),
	Color3.fromRGB(164, 114, 78),
	Color3.fromRGB(120, 82, 56),
	Color3.fromRGB(92, 62, 44),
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
-- Turns a cylinder's axis (its local X) upright, or to run front to back.
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local LENGTHWISE = CFrame.Angles(0, math.rad(90), 0)
local SLIT = Color3.fromRGB(12, 11, 10) -- eye slits and breaths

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

-- A padded, quilted gambeson with full sleeves and a skirt to mid-thigh (12 parts).
function Gear.gambeson(rig: Model, color: Color3)
	local torso = Gear.body(rig, "UpperTorso").Size
	local torsoPart = Gear.body(rig, "UpperTorso")
	local coat = layer(rig, "UpperTorso", 0.08, torso.Y * 1.03, 0, color, "wool")
	-- Quilting seams across the front.
	local coatOffset = torsoPart.CFrame:ToObjectSpace(coat.CFrame)
	for i = 1, 3 do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(coat.Size.X * 0.96, 0.05, 0.03),
			coatOffset * CFrame.new(0, torso.Y * (0.34 - 0.24 * i), -coat.Size.Z / 2 - 0.01),
			shade(color, 0.72),
			"wool"
		)
	end
	for _, side in SIDES do
		local upper = Gear.body(rig, side.name .. "UpperArm").Size
		local lower = Gear.body(rig, side.name .. "LowerArm").Size
		layer(rig, side.name .. "UpperArm", 0.07, upper.Y * 1.03, 0, color, "wool")
		layer(rig, side.name .. "LowerArm", 0.05, lower.Y * 0.92, lower.Y * 0.03, color, "wool")
	end
	Gear.skirt(rig, 1.15, color, "wool")
end

-- A long mail shirt: body, sleeves to the elbow and a skirt whose hem shows
-- below a tabard (7 parts).
function Gear.mail(rig: Model)
	local color = Gear.COLORS.MAIL
	local torso = Gear.body(rig, "UpperTorso").Size
	layer(rig, "UpperTorso", 0.05, torso.Y * 1.02, 0, color, "mail")
	for _, side in SIDES do
		local arm = Gear.body(rig, side.name .. "UpperArm").Size
		layer(rig, side.name .. "UpperArm", 0.05, arm.Y * 1.02, 0, color, "mail")
	end
	Gear.skirt(rig, 1.35, color, "mail")
end

-- Plate armour: a cuirass with a gorget and a fauld of three lames; layered
-- pauldrons, rerebraces, couters, vambraces with gauntlet cuffs, gauntlets,
-- cuisses, poleyns, greaves and sabatons (29 parts).
function Gear.fullPlate(rig: Model, color: Color3, material: Material?)
	local mat: Material = material or "steel"
	local torso = Gear.body(rig, "UpperTorso").Size
	layer(rig, "UpperTorso", 0.1, torso.Y * 0.96, -torso.Y * 0.01, color, mat)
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
	-- The fauld: three overlapping hoops, each a little wider than the one above.
	local hips = Gear.body(rig, "LowerTorso").Size
	for i = 0, 2 do
		layer(rig, "LowerTorso", if i == 0 then 0.12 else 0.035, 0.24, hips.Y / 2 - 0.06 - 0.19 * i, color, mat)
	end
	for _, side in SIDES do
		local s = side.sign
		local upperName = side.name .. "UpperArm"
		local upper = Gear.body(rig, upperName).Size
		layer(rig, upperName, 0.07, upper.Y * 0.62, -upper.Y * 0.18, color, mat) -- rerebrace
		-- Pauldron: a rounded cap over the shoulder and two lames below it.
		local cap = upper.X * 1.22
		Gear.piece(
			rig,
			upperName,
			Vector3.new(upper.Z * 1.3, cap, cap),
			CFrame.new(s * 0.08, upper.Y * 0.22, 0) * LENGTHWISE,
			color,
			mat,
			CYLINDER
		)
		for k = 1, 2 do
			Gear.piece(
				rig,
				upperName,
				Vector3.new(upper.X * (1.35 - 0.05 * k), 0.2, upper.Z * (1.36 - 0.03 * k)),
				CFrame.new(s * 0.07, upper.Y * 0.22 - 0.3 - 0.19 * k, 0) * CFrame.Angles(0, 0, s * math.rad(-6 * k)),
				color,
				mat
			)
		end
		local lowerName = side.name .. "LowerArm"
		local lower = Gear.body(rig, lowerName).Size
		layer(rig, lowerName, 0.07, lower.Y * 0.74, -lower.Y * 0.1, color, mat) -- vambrace
		Gear.piece(
			rig,
			lowerName,
			Vector3.new(lower.X * 1.32, 0.24, lower.Z * 1.32),
			CFrame.new(0, -lower.Y / 2 + 0.08, 0),
			color,
			mat
		) -- gauntlet cuff
		Gear.piece(
			rig,
			lowerName,
			Vector3.one * lower.X * 0.64,
			CFrame.new(0, lower.Y * 0.48, lower.Z * 0.32),
			color,
			mat,
			BALL
		) -- couter
		local hand = Gear.body(rig, side.name .. "Hand").Size
		layer(rig, side.name .. "Hand", 0.06, hand.Y * 1.1, 0, color, mat) -- gauntlet
		local thigh = Gear.body(rig, side.name .. "UpperLeg").Size
		layer(rig, side.name .. "UpperLeg", 0.07, thigh.Y * 0.8, thigh.Y * 0.02, color, mat) -- cuisse
		local shinName = side.name .. "LowerLeg"
		local shin = Gear.body(rig, shinName).Size
		layer(rig, shinName, 0.07, shin.Y * 0.78, -shin.Y * 0.08, color, mat) -- greave
		Gear.piece(
			rig,
			shinName,
			Vector3.one * shin.X * 0.66,
			CFrame.new(0, shin.Y * 0.46, -shin.Z * 0.3),
			color,
			mat,
			BALL
		) -- poleyn
		local foot = Gear.body(rig, side.name .. "Foot").Size
		layer(rig, side.name .. "Foot", 0.06, foot.Y * 1.25, foot.Y * 0.1, color, mat) -- sabaton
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

-- A tabard over the chest, back and hips in a colour, with an optional
-- heraldic charge in `emblem` (a chevron for Ravenhold, or a saltire) and a hem
-- in the same colour, and a belt over it (6 parts, 10 with an emblem).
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
	local length = 1.05
	local skirtY = hips.Y / 2 - length / 2
	for _, z in { -chestFront, chestBack } do
		Gear.piece(rig, "UpperTorso", Vector3.new(width, torso.Y, t), CFrame.new(0, 0, z), color, "wool")
	end
	for _, z in { -hipsFront, hipsBack } do
		Gear.piece(rig, "LowerTorso", Vector3.new(hips.X * 0.78, length, t), CFrame.new(0, skirtY, z), color, "wool")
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
		for _, z2 in { -(hipsFront + t / 2 + 0.015), hipsBack + t / 2 + 0.015 } do
			Gear.piece(
				rig,
				"LowerTorso",
				Vector3.new(hips.X * 0.78, 0.14, 0.03),
				CFrame.new(0, skirtY - length / 2 + 0.07, z2),
				emblem,
				"wool"
			)
		end
	end
	Gear.belt(rig)
end

-- A cloak from the shoulders: a back panel and two side panels that curve
-- forward round the body, with a rolled collar (4 parts).
function Gear.cape(rig: Model, color: Color3, length: number?)
	local torsoPart = Gear.body(rig, "UpperTorso")
	local torso = torsoPart.Size
	local back = reach(rig, torsoPart, Z_AXIS) + 0.04
	local len = length or 3.6
	local top = torso.Y / 2 - 0.04
	local centerWidth = torso.X * 0.52
	local sideWidth = torso.X * 0.24
	local hang = CFrame.Angles(math.rad(-5), 0, 0) -- the hem swings back a little
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(centerWidth, len, 0.08),
		CFrame.new(0, top, back) * hang * CFrame.new(0, -len / 2, 0.04),
		color,
		"wool"
	)
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(sideWidth, len, 0.08),
			CFrame.new(s * centerWidth / 2, top, back)
				* CFrame.Angles(0, s * math.rad(20), 0)
				* hang
				* CFrame.new(s * sideWidth / 2, -len / 2, 0.04),
			shade(color, 0.92),
			"wool"
		)
	end
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(torso.X * 1.0, 0.32, 0.32),
		CFrame.new(0, top, back),
		color,
		"wool",
		CYLINDER
	)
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

-- A closed great helm: a round shell with a flat face plate, eye slits, a
-- cross of reinforcing bands and breaths, and an optional plume or horns
-- (9 parts, 11 with a plume, 13 with horns).
function Gear.greatHelm(rig: Model, color: Color3, plume: Color3?, horns: boolean?)
	local d = headSize(rig)
	local band = shade(color, 0.8)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(1.12 * d, 1.22 * d, 1.22 * d),
		CFrame.new(0, 0.02 * d, 0) * UPRIGHT,
		color,
		"steel",
		CYLINDER
	)
	Gear.piece(rig, "Head", Vector3.new(0.92 * d, 1.1 * d, 0.3 * d), CFrame.new(0, 0.02 * d, -0.5 * d), color, "steel")
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.08, 1.16 * d, 1.16 * d),
		CFrame.new(0, 0.6 * d, 0) * UPRIGHT,
		band,
		"steel",
		CYLINDER
	)
	for _, s in { -1, 1 } do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.34 * d, 0.06, 0.04),
			CFrame.new(s * 0.22 * d, 0.14 * d, -0.655 * d),
			SLIT,
			Enum.Material.SmoothPlastic
		)
	end
	Gear.piece(rig, "Head", Vector3.new(0.11, 1.06 * d, 0.05), CFrame.new(0, 0.02 * d, -0.665 * d), band, "iron")
	Gear.piece(rig, "Head", Vector3.new(0.92 * d, 0.1, 0.06), CFrame.new(0, 0.26 * d, -0.67 * d), band, "iron")
	for i = 0, 1 do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.06, 0.06, 0.04),
			CFrame.new(0.26 * d, (-0.18 - 0.12 * i) * d, -0.655 * d),
			SLIT,
			Enum.Material.SmoothPlastic
		)
	end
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
		for _, s in { -1, 1 } do
			local root = CFrame.new(s * 0.58 * d, 0.36 * d, 0) * CFrame.Angles(0, 0, s * math.rad(-60))
			Gear.piece(
				rig,
				"Head",
				Vector3.new(0.28, 0.8, 0.28),
				root * CFrame.new(0, 0.4, 0),
				Gear.COLORS.LINEN,
				Enum.Material.Marble
			)
			Gear.piece(
				rig,
				"Head",
				Vector3.new(0.2, 0.7, 0.2),
				root * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, s * math.rad(45)) * CFrame.new(0, 0.33, 0),
				Gear.COLORS.LINEN,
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

-- A loose cloth hood with a tail, and a short cape over the shoulders (3 parts).
function Gear.hood(rig: Model, color: Color3)
	local d = headSize(rig)
	local torso = Gear.body(rig, "UpperTorso").Size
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
		Vector3.new(0.24, 0.9, 0.16),
		CFrame.new(0, 0.05 * d - 0.45, 0.62 * d),
		shade(color, 0.9),
		"wool"
	)
	layer(rig, "UpperTorso", 0.07, 0.55, torso.Y / 2 - 0.25, color, "wool")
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

-- A crown with five points, sitting on whatever is on the head (6 parts).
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
	for i = 0, 4 do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.14, 0.34, 0.1),
			CFrame.new(0, top + 0.12, 0) * CFrame.Angles(0, i * math.pi * 2 / 5, 0) * CFrame.new(0, 0, -radius + 0.04),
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
-- "round" (planks, an iron rim and boss, a saltire) or "kite" (a chevron and a
-- small boss). 6 parts.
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
		local width = 1.6
		Gear.piece(rig, "LeftLowerArm", Vector3.new(0.14, 1.7, width), CFrame.new(out, -0.3, 0), color, "planks")
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.12, width, width),
			CFrame.new(out, 0.55, 0),
			color,
			"planks",
			CYLINDER
		)
		local side = width / math.sqrt(2)
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.12, side, side),
			CFrame.new(out, -1.15, 0) * CFrame.Angles(math.rad(45), 0, 0),
			color,
			"planks"
		)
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
		Gear.piece(rig, "LeftLowerArm", Vector3.one * 0.4, CFrame.new(out - 0.07, -0.25, 0), iron, "iron", BALL)
	end
end

return Gear
