--!strict
-- Helpers that fit part-built gear (armour, clothes, helmets, shields) onto an
-- R15 rig. Each piece is welded to one body part and is massless and
-- non-colliding, so it moves with the animation and never trips the rig.
-- Offsets are in the body part's own space: -Z is the front, +Y is up.

local Gear = {}

Gear.COLORS = {
	ROYAL_BLUE = Color3.fromRGB(30, 54, 128),
	DEEP_BLUE = Color3.fromRGB(20, 34, 82),
	GOLD = Color3.fromRGB(206, 164, 52),
	STEEL = Color3.fromRGB(170, 174, 180),
	IRON = Color3.fromRGB(104, 106, 112),
	DARK_STEEL = Color3.fromRGB(42, 43, 48),
	MAIL = Color3.fromRGB(128, 130, 136),
	BLACK_CLOTH = Color3.fromRGB(26, 24, 26),
	BLOOD = Color3.fromRGB(118, 18, 22),
	LEATHER = Color3.fromRGB(92, 62, 40),
	DARK_LEATHER = Color3.fromRGB(58, 40, 28),
	LINEN = Color3.fromRGB(196, 182, 152),
	GAMBESON = Color3.fromRGB(168, 146, 110),
	FUR = Color3.fromRGB(104, 84, 62),
	WOOD = Color3.fromRGB(112, 78, 46),
	WHITE = Color3.fromRGB(236, 232, 222),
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
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local body = Gear.body(rig, bodyName)
	local part = Instance.new("Part")
	part.Name = "Gear"
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material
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
	material: Enum.Material,
	offset: Vector3?
): Part
	local body = Gear.body(rig, bodyName)
	return Gear.piece(rig, bodyName, body.Size * scale, CFrame.new(offset or Vector3.zero), color, material)
end

-- Plates every limb and the torso.
function Gear.fullPlate(rig: Model, color: Color3, material: Enum.Material?)
	local mat = material or Enum.Material.Metal
	Gear.wrap(rig, "UpperTorso", Vector3.new(1.1, 1.05, 1.2), color, mat)
	Gear.wrap(rig, "LowerTorso", Vector3.new(1.1, 1.1, 1.2), color, mat)
	for _, side in { "Left", "Right" } do
		Gear.wrap(rig, side .. "UpperArm", Vector3.new(1.15, 1.05, 1.15), color, mat)
		Gear.wrap(rig, side .. "LowerArm", Vector3.new(1.18, 1.05, 1.18), color, mat)
		Gear.wrap(rig, side .. "UpperLeg", Vector3.new(1.12, 1.02, 1.12), color, mat)
		Gear.wrap(rig, side .. "LowerLeg", Vector3.new(1.15, 1.02, 1.15), color, mat)
		Gear.wrap(rig, side .. "Foot", Vector3.new(1.1, 1.1, 1.1), color, mat)
		-- Pauldrons: rounded shoulder plates.
		local arm = Gear.body(rig, side .. "UpperArm")
		Gear.piece(
			rig,
			side .. "UpperArm",
			Vector3.new(arm.Size.X * 1.5, arm.Size.X * 0.9, arm.Size.Z * 1.5),
			CFrame.new(0, arm.Size.Y * 0.38, 0),
			color,
			mat,
			Enum.PartType.Ball
		)
	end
end

-- Mail shirt with mail sleeves.
function Gear.mail(rig: Model)
	Gear.wrap(rig, "UpperTorso", Vector3.new(1.08, 1.03, 1.15), Gear.COLORS.MAIL, Enum.Material.DiamondPlate)
	Gear.wrap(rig, "LowerTorso", Vector3.new(1.08, 1.05, 1.15), Gear.COLORS.MAIL, Enum.Material.DiamondPlate)
	for _, side in { "Left", "Right" } do
		Gear.wrap(rig, side .. "UpperArm", Vector3.new(1.1, 1.02, 1.1), Gear.COLORS.MAIL, Enum.Material.DiamondPlate)
	end
end

-- A tabard: a cloth panel over the chest and front that hangs past the belt,
-- with an optional emblem (a diamond in the second colour).
function Gear.tabard(rig: Model, color: Color3, emblem: Color3?)
	local torso = Gear.body(rig, "UpperTorso")
	local lower = Gear.body(rig, "LowerTorso")
	local depth = torso.Size.Z * 0.6 + 0.06
	for _, face in { -1, 1 } do
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(torso.Size.X * 0.72, torso.Size.Y * 1.02, 0.08),
			CFrame.new(0, 0, face * depth),
			color,
			Enum.Material.Fabric
		)
		Gear.piece(
			rig,
			"LowerTorso",
			Vector3.new(lower.Size.X * 0.7, lower.Size.Y + 1.1, 0.08),
			CFrame.new(0, -0.55, face * (lower.Size.Z * 0.6 + 0.06)),
			color,
			Enum.Material.Fabric
		)
	end
	if emblem then
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(0.55, 0.55, 0.06),
			CFrame.new(0, 0.05, -depth - 0.06) * CFrame.Angles(0, 0, math.rad(45)),
			emblem,
			Enum.Material.Fabric
		)
	end
	-- A leather belt.
	Gear.wrap(
		rig,
		"LowerTorso",
		Vector3.new(1.16, 0.25, 1.3),
		Gear.COLORS.DARK_LEATHER,
		Enum.Material.Leather,
		Vector3.new(0, lower.Size.Y * 0.35, 0)
	)
end

-- A cape from the shoulders down the back.
function Gear.cape(rig: Model, color: Color3, length: number?)
	local torso = Gear.body(rig, "UpperTorso")
	local capeLength = length or 3.6
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(torso.Size.X * 1.05, capeLength, 0.1),
		CFrame.new(0, torso.Size.Y / 2 - capeLength / 2 + 0.1, torso.Size.Z / 2 + 0.12)
			* CFrame.Angles(math.rad(-6), 0, 0),
		color,
		Enum.Material.Fabric
	)
end

-- A conical kettle hat (wide brim) or a nasal helm (no brim).
function Gear.helmet(rig: Model, color: Color3, brim: boolean)
	local head = Gear.body(rig, "Head")
	local s = head.Size
	Gear.piece(
		rig,
		"Head",
		Vector3.new(s.X * 1.15, s.Y * 0.8, s.Z * 1.15),
		CFrame.new(0, s.Y * 0.28, 0),
		color,
		Enum.Material.Metal,
		Enum.PartType.Ball
	)
	Gear.wrap(rig, "Head", Vector3.new(1.12, 0.3, 1.12), color, Enum.Material.Metal, Vector3.new(0, s.Y * 0.18, 0))
	if brim then
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.08, s.X * 1.85, s.Z * 1.85),
			CFrame.new(0, s.Y * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)),
			color,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
	else
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.14, s.Y * 0.5, 0.1),
			CFrame.new(0, 0, -s.Z * 0.56),
			color,
			Enum.Material.Metal
		)
	end
end

-- A closed great helm with an eye slit, and an optional plume or horns.
function Gear.greatHelm(rig: Model, color: Color3, plume: Color3?, horns: boolean?)
	local head = Gear.body(rig, "Head")
	local s = head.Size
	Gear.wrap(rig, "Head", Vector3.new(1.18, 1.12, 1.18), color, Enum.Material.Metal, Vector3.new(0, 0.03, 0))
	Gear.piece(
		rig,
		"Head",
		Vector3.new(s.X * 0.95, 0.1, 0.06),
		CFrame.new(0, s.Y * 0.1, -s.Z * 0.6),
		Color3.new(0, 0, 0),
		Enum.Material.SmoothPlastic
	)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.08, s.Y * 0.9, 0.08),
		CFrame.new(0, -0.05, -s.Z * 0.6),
		color,
		Enum.Material.Metal
	)
	if plume then
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.3, 0.9, 1.4),
			CFrame.new(0, s.Y * 0.75, 0.15) * CFrame.Angles(math.rad(15), 0, 0),
			plume,
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
	end
	if horns then
		for _, side in { -1, 1 } do
			Gear.piece(
				rig,
				"Head",
				Vector3.new(0.3, 1.3, 0.3),
				CFrame.new(side * s.X * 0.75, s.Y * 0.45, 0) * CFrame.Angles(0, 0, side * math.rad(-35)),
				Gear.COLORS.LINEN,
				Enum.Material.Marble
			)
		end
	end
end

-- A cloth hood over the head and shoulders.
function Gear.hood(rig: Model, color: Color3)
	local head = Gear.body(rig, "Head")
	local s = head.Size
	Gear.piece(
		rig,
		"Head",
		Vector3.new(s.X * 1.18, s.Y * 0.55, s.Z * 1.2),
		CFrame.new(0, s.Y * 0.3, 0.02),
		color,
		Enum.Material.Fabric
	)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(s.X * 1.18, s.Y * 1.05, s.Z * 0.3),
		CFrame.new(0, 0, s.Z * 0.5),
		color,
		Enum.Material.Fabric
	)
	for _, side in { -1, 1 } do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(s.X * 0.12, s.Y * 1.0, s.Z * 1.1),
			CFrame.new(side * s.X * 0.56, -0.02, 0.04),
			color,
			Enum.Material.Fabric
		)
	end
	local torso = Gear.body(rig, "UpperTorso")
	Gear.wrap(
		rig,
		"UpperTorso",
		Vector3.new(1.12, 0.3, 1.2),
		color,
		Enum.Material.Fabric,
		Vector3.new(0, torso.Size.Y * 0.38, 0)
	)
end

-- Long hair, for the princess.
function Gear.hair(rig: Model, color: Color3)
	local head = Gear.body(rig, "Head")
	local s = head.Size
	Gear.piece(
		rig,
		"Head",
		Vector3.new(s.X * 1.1, s.Y * 0.45, s.Z * 1.12),
		CFrame.new(0, s.Y * 0.35, 0.03),
		color,
		Enum.Material.Fabric
	)
	Gear.piece(
		rig,
		"Head",
		Vector3.new(s.X * 1.08, s.Y * 2.1, s.Z * 0.35),
		CFrame.new(0, -s.Y * 0.45, s.Z * 0.48),
		color,
		Enum.Material.Fabric
	)
	for _, side in { -1, 1 } do
		Gear.piece(
			rig,
			"Head",
			Vector3.new(s.X * 0.15, s.Y * 1.5, s.Z * 0.8),
			CFrame.new(side * s.X * 0.55, -s.Y * 0.2, 0.15),
			color,
			Enum.Material.Fabric
		)
	end
end

-- A shield on the left forearm: "round" or "kite", with a coloured boss or band.
function Gear.shield(rig: Model, kind: "round" | "kite", color: Color3, trim: Color3)
	local arm = Gear.body(rig, "LeftLowerArm")
	local out = -(arm.Size.X / 2 + 0.15)
	if kind == "round" then
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.2, 2.6, 2.6),
			CFrame.new(out, 0, 0),
			color,
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.24, 2.75, 2.75),
			CFrame.new(out + 0.03, 0, 0),
			trim,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		).Transparency =
			0
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.6, 0.6, 0.6),
			CFrame.new(out - 0.15, 0, 0),
			Gear.COLORS.IRON,
			Enum.Material.Metal,
			Enum.PartType.Ball
		)
	else
		Gear.piece(rig, "LeftLowerArm", Vector3.new(0.2, 3.2, 2.0), CFrame.new(out, -0.4, 0), color, Enum.Material.Wood)
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.2, 1.4, 1.4),
			CFrame.new(out, -2.0, 0) * CFrame.Angles(math.rad(45), 0, 0),
			color,
			Enum.Material.Wood
		)
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.24, 3.4, 0.35),
			CFrame.new(out - 0.02, -0.5, 0),
			trim,
			Enum.Material.Metal
		)
		Gear.piece(
			rig,
			"LeftLowerArm",
			Vector3.new(0.24, 0.35, 2.0),
			CFrame.new(out - 0.02, 0.2, 0),
			trim,
			Enum.Material.Metal
		)
	end
end

-- A quiver of arrows on the back.
function Gear.quiver(rig: Model)
	local torso = Gear.body(rig, "UpperTorso")
	local back = torso.Size.Z / 2 + 0.3
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(2.2, 0.6, 0.6),
		CFrame.new(0.3, 0.1, back) * CFrame.Angles(0, 0, math.rad(70)),
		Gear.COLORS.LEATHER,
		Enum.Material.Leather,
		Enum.PartType.Cylinder
	)
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.5, 0.5, 0.5),
		CFrame.new(0.7, 1.15, back),
		Gear.COLORS.WHITE,
		Enum.Material.Fabric,
		Enum.PartType.Ball
	)
end

-- A belt sash in a colour, worn diagonally (raiders' red).
function Gear.sash(rig: Model, color: Color3)
	local torso = Gear.body(rig, "UpperTorso")
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(0.35, torso.Size.Y * 1.25, torso.Size.Z * 1.12),
		CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(38)),
		color,
		Enum.Material.Fabric
	)
end

-- A fur mantle over the shoulders.
function Gear.fur(rig: Model)
	local torso = Gear.body(rig, "UpperTorso")
	Gear.piece(
		rig,
		"UpperTorso",
		Vector3.new(torso.Size.X * 1.35, torso.Size.Y * 0.45, torso.Size.Z * 1.5),
		CFrame.new(0, torso.Size.Y * 0.42, 0.05),
		Gear.COLORS.FUR,
		Enum.Material.Fabric,
		Enum.PartType.Ball
	)
end

-- A gold crown.
function Gear.crown(rig: Model, color: Color3)
	local head = Gear.body(rig, "Head")
	local s = head.Size
	Gear.piece(
		rig,
		"Head",
		Vector3.new(0.3, s.X * 1.08, s.Z * 1.08),
		CFrame.new(0, s.Y * 0.58, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		Enum.Material.Foil,
		Enum.PartType.Cylinder
	)
	for i = 0, 5 do
		local angle = i * math.pi / 3
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.12, 0.32, 0.12),
			CFrame.new(0, s.Y * 0.78, 0) * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -s.Z * 0.5),
			color,
			Enum.Material.Foil
		)
	end
end

return Gear
