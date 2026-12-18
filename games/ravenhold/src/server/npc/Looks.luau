--!strict
-- How each NPC looks: invaders of the Black Banner (black and blood red),
-- Ravenhold's troops (royal blue and gold), the archers on archer posts and
-- Princess Elara. Each look dresses a bare R15 rig with Gear pieces and a
-- weapon from WeaponModels, and gives the size to scale it to.

local Gear = require(script.Parent.Gear)
local WeaponModels = require(script.Parent.Parent.weapons.WeaponModels)

local C = Gear.COLORS

export type Look = {
	scale: number,
	dress: (rig: Model, skin: Color3) -> (),
}

local looks: { [string]: Look } = {}

-- Invaders ------------------------------------------------------------------
-- The Black Banner: black and blood red, with a saltire on their tabards.
-- Part counts are gear only (each look stays at 60 or fewer); the weapon is extra.

-- A hooded raider in a dull wool tunic and a red sash (18 parts).
looks.raider = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_LEATHER, C.LEATHER, Color3.fromRGB(64, 56, 48), C.DARK_LEATHER)
		Gear.tunic(rig, Color3.fromRGB(72, 62, 50), 1.0)
		Gear.belt(rig)
		Gear.pouch(rig)
		Gear.bracers(rig, C.DARK_LEATHER)
		Gear.boots(rig, Color3.fromRGB(86, 78, 66), "wool")
		Gear.sash(rig, C.BLOOD)
		Gear.hood(rig, C.BLACK_CLOTH)
		WeaponModels.attach(rig, "hand_axe")
	end,
}

-- Mail, a black tabard, a coif under a kettle hat, a round shield (36 parts).
looks.footman = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.BLACK_CLOTH, C.MAIL, Color3.fromRGB(50, 46, 44), C.DARK_LEATHER)
		Gear.mail(rig)
		Gear.tabard(rig, C.BLACK_CLOTH, C.BLOOD, "saltire")
		Gear.coif(rig)
		Gear.helmet(rig, C.IRON, true)
		Gear.scabbard(rig)
		Gear.boots(rig, C.DARK_LEATHER)
		Gear.shield(rig, "round", C.BLACK_CLOTH, C.BLOOD)
		WeaponModels.attach(rig, "arming_sword")
	end,
}

-- A blood-red hood over a padded coat, a quiver on the back (30 parts).
looks.archer = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.LEATHER, C.DARK_LEATHER, Color3.fromRGB(60, 52, 44), C.DARK_LEATHER)
		Gear.gambeson(rig, Color3.fromRGB(96, 82, 64))
		Gear.belt(rig)
		Gear.pouch(rig)
		Gear.bracers(rig, C.DARK_LEATHER)
		Gear.boots(rig, C.DARK_LEATHER)
		Gear.quiver(rig)
		Gear.hood(rig, C.BLOOD)
		WeaponModels.attach(rig, "longbow")
	end,
}

-- A dark red padded coat, a coif and a nasal helm (24 parts).
looks.spearman = {
	scale = 1,
	dress = function(rig, skin)
		local red = Color3.fromRGB(88, 32, 32)
		Gear.outfit(rig, skin, red, red, Color3.fromRGB(52, 46, 42), C.DARK_LEATHER)
		Gear.gambeson(rig, red)
		Gear.belt(rig)
		Gear.boots(rig, C.DARK_LEATHER)
		Gear.coif(rig)
		Gear.helmet(rig, C.IRON, false)
		WeaponModels.attach(rig, "spear")
	end,
}

-- Bare-chested under a fur mantle, a fur kilt, war paint, a beard and a
-- topknot (17 parts).
looks.berserker = {
	scale = 1.08,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, skin, skin, C.DARK_LEATHER, C.FUR)
		Gear.skirt(rig, 1.2, C.FUR, "wool")
		Gear.belt(rig)
		Gear.bracers(rig, C.DARK_LEATHER)
		Gear.boots(rig, C.FUR, "wool")
		Gear.fur(rig)
		local head = Gear.body(rig, "Head").Size
		local d = math.min(head.X, head.Y, head.Z)
		-- War paint: a red band across the eyes.
		Gear.piece(
			rig,
			"Head",
			Vector3.new(head.X * 1.02, 0.22, head.Z * 1.02),
			CFrame.new(0, head.Y * 0.08, 0),
			C.BLOOD,
			Enum.Material.SmoothPlastic
		)
		local hair = Color3.fromRGB(96, 58, 34)
		Gear.piece(
			rig,
			"Head",
			Vector3.new(0.72 * d, 0.5 * d, 0.3 * d),
			CFrame.new(0, -0.42 * d, -0.42 * d),
			hair,
			Enum.Material.Fabric
		)
		Gear.piece(
			rig,
			"Head",
			Vector3.one * 0.4 * d,
			CFrame.new(0, 0.6 * d, 0.1 * d),
			hair,
			Enum.Material.Fabric,
			Enum.PartType.Ball
		)
		WeaponModels.attach(rig, "bearded_axe")
	end,
}

-- Blackened plate, a blood-red tabard, a plumed great helm, a kite shield (59 parts).
looks.black_knight = {
	scale = 1.15,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL)
		Gear.fullPlate(rig, C.DARK_STEEL)
		Gear.tabard(rig, C.BLOOD, C.BLACK_CLOTH, "saltire")
		Gear.greatHelm(rig, C.DARK_STEEL, C.BLOOD)
		Gear.scabbard(rig)
		Gear.shield(rig, "kite", C.BLACK_CLOTH, C.BLOOD)
		WeaponModels.attach(rig, "longsword")
	end,
}

-- The champion: blackened plate, a gold saltire, a red cloak, a horned great
-- helm (56 parts).
looks.grimwald = {
	scale = 1.6,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL)
		Gear.fullPlate(rig, C.DARK_STEEL)
		Gear.tabard(rig, C.BLACK_CLOTH, C.GOLD, "saltire")
		Gear.cape(rig, C.BLOOD, 4)
		Gear.greatHelm(rig, C.DARK_STEEL, nil, true)
		WeaponModels.attach(rig, "war_hammer")
	end,
}

-- The warlord: near-black plate, a long red cloak under a fur mantle, a gold
-- crown on his great helm (60 parts).
looks.vorgath = {
	scale = 1.9,
	dress = function(rig, skin)
		local black = Color3.fromRGB(34, 32, 36)
		Gear.outfit(rig, skin, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL)
		Gear.fullPlate(rig, black)
		Gear.tabard(rig, C.BLOOD, C.GOLD, "saltire")
		Gear.cape(rig, C.BLOOD, 4.4)
		Gear.fur(rig)
		Gear.greatHelm(rig, black)
		Gear.crown(rig, C.GOLD)
		WeaponModels.attach(rig, "warlord_blade")
	end,
}

-- The battering ram: a roofed timber frame on four wheels with an iron-capped
-- log, pushed by unseen men inside. The rig itself is invisible.
looks.ram = {
	scale = 1,
	dress = function(rig: Model, _skin: Color3)
		for _, descendant in rig:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Decal") then
				(descendant :: any).Transparency = 1
			end
		end
		local root = Gear.body(rig, "HumanoidRootPart")
		local floor = -root.Size.Y / 2 - 2 -- about ground level below the root
		local wood = Color3.fromRGB(86, 60, 36)
		local hide = Color3.fromRGB(96, 70, 50)
		local function piece(
			size: Vector3,
			offset: CFrame,
			color: Color3,
			material: Gear.Material,
			shape: Enum.PartType?
		)
			Gear.piece(rig, "HumanoidRootPart", size, offset, color, material, shape)
		end
		-- Wheels and axles.
		for _, z in { -3.2, 3.2 } do
			for _, x in { -2.6, 2.6 } do
				piece(Vector3.new(0.5, 2.2, 2.2), CFrame.new(x, floor + 1.1, z), wood, "beam", Enum.PartType.Cylinder)
			end
			piece(Vector3.new(5.6, 0.4, 0.4), CFrame.new(0, floor + 1.1, z), Color3.fromRGB(60, 60, 64), "iron")
		end
		-- Base frame and uprights.
		for _, x in { -2.3, 2.3 } do
			piece(Vector3.new(0.6, 0.6, 9), CFrame.new(x, floor + 2, 0), wood, "beam")
			for _, z in { -4, 0, 4 } do
				piece(Vector3.new(0.5, 4.2, 0.5), CFrame.new(x, floor + 4.1, z), wood, "beam")
			end
		end
		-- The pitched roof, covered in hides against fire and arrows.
		for _, side in { -1, 1 } do
			piece(
				Vector3.new(3.6, 0.3, 9.6),
				CFrame.new(side * 1.45, floor + 6.9, 0) * CFrame.Angles(0, 0, side * math.rad(-38)),
				hide,
				"leather"
			)
		end
		piece(Vector3.new(0.5, 0.5, 9.8), CFrame.new(0, floor + 8, 0), wood, "beam")
		-- The ram log on chains, with an iron head facing the gate (-Z).
		piece(
			Vector3.new(11, 1.3, 1.3),
			CFrame.new(0, floor + 3.6, -1) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(96, 68, 40),
			"beam",
			Enum.PartType.Cylinder
		)
		piece(
			Vector3.new(1.2, 1.6, 1.6),
			CFrame.new(0, floor + 3.6, -7) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(54, 54, 58),
			"iron",
			Enum.PartType.Cylinder
		)
		for _, z in { -3, 2 } do
			piece(Vector3.new(0.15, 3.5, 0.15), CFrame.new(0, floor + 5.9, z), Color3.fromRGB(70, 70, 74), "iron")
		end
		-- A black banner on the roof.
		piece(Vector3.new(0.15, 3, 0.15), CFrame.new(0, floor + 9.5, 3.8), wood, "beam")
		piece(Vector3.new(0.08, 1.4, 2), CFrame.new(0, floor + 10.2, 4.8), C.BLACK_CLOTH, "wool")
	end,
}

-- Ravenhold's troops ----------------------------------------------------------
-- Royal blue and gold, with a gold chevron on their tabards.

-- A padded coat, a plain blue tabard and a kettle hat (26 parts).
looks.militia = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.GAMBESON, C.GAMBESON, Color3.fromRGB(86, 74, 60), C.DARK_LEATHER)
		Gear.gambeson(rig, C.GAMBESON)
		Gear.tabard(rig, C.ROYAL_BLUE, nil)
		Gear.boots(rig, C.DARK_LEATHER)
		Gear.helmet(rig, C.IRON, true)
		WeaponModels.attach(rig, "spear")
	end,
}

-- Mail, a blue tabard with the gold chevron, a coif and nasal helm, a round
-- shield (36 parts).
looks.man_at_arms = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.ROYAL_BLUE, C.MAIL, Color3.fromRGB(70, 62, 54), C.DARK_LEATHER)
		Gear.mail(rig)
		Gear.tabard(rig, C.ROYAL_BLUE, C.GOLD)
		Gear.coif(rig)
		Gear.helmet(rig, C.STEEL, false)
		Gear.scabbard(rig)
		Gear.boots(rig, C.DARK_LEATHER)
		Gear.shield(rig, "round", C.ROYAL_BLUE, C.GOLD)
		WeaponModels.attach(rig, "arming_sword")
	end,
}

-- A padded coat, the chevron tabard, a steel kettle hat and a bolt pouch (31 parts).
looks.crossbowman = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.GAMBESON, C.GAMBESON, Color3.fromRGB(70, 62, 54), C.DARK_LEATHER)
		Gear.gambeson(rig, C.GAMBESON)
		Gear.tabard(rig, C.ROYAL_BLUE, C.GOLD)
		Gear.pouch(rig, C.DARK_LEATHER)
		Gear.boots(rig, C.DARK_LEATHER)
		Gear.helmet(rig, C.STEEL, true)
		WeaponModels.attach(rig, "crossbow")
	end,
}

-- Bright steel plate, the chevron tabard with a gold hem, a great helm with a
-- blue plume, a kite shield (59 parts).
looks.royal_knight = {
	scale = 1.08,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.STEEL, C.STEEL, C.STEEL, C.STEEL)
		Gear.fullPlate(rig, C.STEEL)
		Gear.tabard(rig, C.ROYAL_BLUE, C.GOLD)
		Gear.greatHelm(rig, C.STEEL, C.ROYAL_BLUE)
		Gear.scabbard(rig)
		Gear.shield(rig, "kite", C.ROYAL_BLUE, C.GOLD)
		WeaponModels.attach(rig, "longsword")
	end,
}

-- A blue hood over a padded coat, bracers and a quiver (25 parts).
looks.post_archer = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.GAMBESON, C.LEATHER, Color3.fromRGB(70, 62, 54), C.DARK_LEATHER)
		Gear.gambeson(rig, C.GAMBESON)
		Gear.belt(rig)
		Gear.bracers(rig, C.DARK_LEATHER)
		Gear.quiver(rig)
		Gear.hood(rig, C.ROYAL_BLUE)
		WeaponModels.attach(rig, "longbow")
	end,
}

-- Princess Elara ---------------------------------------------------------------

-- A long blue gown with a gold hem over a cream underskirt, bell sleeves, a gold
-- girdle, an ivory cloak, long hair and a fine circlet (43 parts).
looks.princess = {
	scale = 1,
	dress = function(rig, skin)
		local gown = Color3.fromRGB(52, 70, 128)
		local cream = Color3.fromRGB(214, 204, 180)
		Gear.outfit(rig, skin, gown, gown, gown, gown)
		local torso = Gear.body(rig, "UpperTorso").Size
		local bodice = Gear.wrap(rig, "UpperTorso", Vector3.new(1.04, 1.02, 1.08), gown, "wool")
		-- A gold band along the neckline.
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(torso.X * 0.7, 0.1, 0.04),
			CFrame.new(0, torso.Y * 0.42, -bodice.Size.Z / 2 - 0.02),
			C.GOLD,
			"wool"
		)
		-- Bell sleeves that open below the elbow.
		for _, side in { "Left", "Right" } do
			local arm = Gear.body(rig, side .. "LowerArm").Size
			Gear.wrap(
				rig,
				side .. "LowerArm",
				Vector3.new(1.08, 0.9, 1.08),
				gown,
				"wool",
				Vector3.new(0, arm.Y * 0.05, 0)
			)
			Gear.piece(
				rig,
				side .. "LowerArm",
				Vector3.new(arm.X * 1.45, 0.5, arm.Z * 1.5),
				CFrame.new(0, -arm.Y / 2 + 0.05, 0.12),
				gown,
				"wool"
			)
		end
		Gear.gown(rig, gown, cream, C.GOLD)
		-- A gold girdle at the waist with a long end hanging down the front of the
		-- skirt (Gear.gown's outer panels start 0.12 out from the hips and flare 13°).
		local hips = Gear.body(rig, "LowerTorso").Size
		local top = hips.Y / 2
		Gear.piece(
			rig,
			"LowerTorso",
			Vector3.new(hips.X + 0.36, 0.18, hips.Z + 0.4),
			CFrame.new(0, top - 0.06, 0),
			C.GOLD,
			"steel"
		)
		Gear.piece(
			rig,
			"LowerTorso",
			Vector3.new(0.12, 1.3, 0.04),
			CFrame.new(0.12, top - 0.1, -(hips.Z / 2 + 0.18))
				* CFrame.Angles(math.rad(13), 0, 0)
				* CFrame.new(0, -0.65, -0.02),
			C.GOLD,
			"wool"
		)
		Gear.cape(rig, cream, 3.8)
		Gear.hair(rig, Color3.fromRGB(150, 104, 56))
		Gear.circlet(rig, C.GOLD, Color3.fromRGB(70, 96, 170))
	end,
}

local Looks = {}

function Looks.get(id: string): Look?
	return looks[id]
end

return Looks
