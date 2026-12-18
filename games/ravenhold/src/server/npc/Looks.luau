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

looks.raider = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_LEATHER, C.LEATHER, Color3.fromRGB(64, 56, 48), C.DARK_LEATHER)
		Gear.hood(rig, C.BLACK_CLOTH)
		Gear.sash(rig, C.BLOOD)
		WeaponModels.attach(rig, "hand_axe")
	end,
}

looks.footman = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.BLACK_CLOTH, C.MAIL, Color3.fromRGB(50, 46, 44), C.DARK_LEATHER)
		Gear.mail(rig)
		Gear.tabard(rig, C.BLACK_CLOTH, C.BLOOD)
		Gear.helmet(rig, C.IRON, true)
		Gear.shield(rig, "round", C.BLACK_CLOTH, C.BLOOD)
		WeaponModels.attach(rig, "arming_sword")
	end,
}

looks.archer = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.LEATHER, C.DARK_LEATHER, Color3.fromRGB(60, 52, 44), C.DARK_LEATHER)
		Gear.hood(rig, C.BLOOD)
		Gear.quiver(rig)
		WeaponModels.attach(rig, "longbow")
	end,
}

looks.spearman = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.BLOOD, Color3.fromRGB(90, 20, 24), Color3.fromRGB(52, 46, 42), C.DARK_LEATHER)
		Gear.wrap(rig, "UpperTorso", Vector3.new(1.1, 1.04, 1.18), Color3.fromRGB(70, 22, 24), Enum.Material.Fabric)
		Gear.helmet(rig, C.IRON, false)
		WeaponModels.attach(rig, "spear")
	end,
}

looks.berserker = {
	scale = 1.08,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, skin, skin, C.DARK_LEATHER, C.FUR)
		Gear.fur(rig)
		Gear.wrap(rig, "LowerTorso", Vector3.new(1.12, 1.1, 1.18), C.FUR, Enum.Material.Fabric)
		-- War paint: a red band across the eyes.
		local head = Gear.body(rig, "Head")
		Gear.piece(
			rig,
			"Head",
			Vector3.new(head.Size.X * 1.02, 0.22, head.Size.Z * 1.02),
			CFrame.new(0, head.Size.Y * 0.08, 0),
			C.BLOOD,
			Enum.Material.SmoothPlastic
		)
		WeaponModels.attach(rig, "bearded_axe")
	end,
}

looks.black_knight = {
	scale = 1.15,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL)
		Gear.fullPlate(rig, C.DARK_STEEL)
		Gear.tabard(rig, C.BLOOD, C.BLACK_CLOTH)
		Gear.greatHelm(rig, C.DARK_STEEL, C.BLOOD)
		Gear.shield(rig, "kite", C.BLACK_CLOTH, C.BLOOD)
		WeaponModels.attach(rig, "longsword")
	end,
}

looks.grimwald = {
	scale = 1.6,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL)
		Gear.fullPlate(rig, C.DARK_STEEL)
		Gear.tabard(rig, C.BLACK_CLOTH, C.GOLD)
		Gear.cape(rig, C.BLOOD, 4)
		Gear.greatHelm(rig, C.DARK_STEEL, nil, true)
		WeaponModels.attach(rig, "war_hammer")
	end,
}

looks.vorgath = {
	scale = 1.9,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL, C.DARK_STEEL)
		Gear.fullPlate(rig, Color3.fromRGB(30, 28, 32))
		Gear.tabard(rig, C.BLOOD, C.GOLD)
		Gear.cape(rig, C.BLOOD, 4.4)
		Gear.greatHelm(rig, Color3.fromRGB(30, 28, 32), C.BLOOD)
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
			material: Enum.Material,
			shape: Enum.PartType?
		)
			Gear.piece(rig, "HumanoidRootPart", size, offset, color, material, shape)
		end
		-- Wheels and axles.
		for _, z in { -3.2, 3.2 } do
			for _, x in { -2.6, 2.6 } do
				piece(
					Vector3.new(0.5, 2.2, 2.2),
					CFrame.new(x, floor + 1.1, z),
					wood,
					Enum.Material.Wood,
					Enum.PartType.Cylinder
				)
			end
			piece(
				Vector3.new(5.6, 0.4, 0.4),
				CFrame.new(0, floor + 1.1, z),
				Color3.fromRGB(60, 60, 64),
				Enum.Material.Metal
			)
		end
		-- Base frame and uprights.
		for _, x in { -2.3, 2.3 } do
			piece(Vector3.new(0.6, 0.6, 9), CFrame.new(x, floor + 2, 0), wood, Enum.Material.Wood)
			for _, z in { -4, 0, 4 } do
				piece(Vector3.new(0.5, 4.2, 0.5), CFrame.new(x, floor + 4.1, z), wood, Enum.Material.Wood)
			end
		end
		-- The pitched roof, covered in hides against fire and arrows.
		for _, side in { -1, 1 } do
			piece(
				Vector3.new(3.6, 0.3, 9.6),
				CFrame.new(side * 1.45, floor + 6.9, 0) * CFrame.Angles(0, 0, side * math.rad(-38)),
				hide,
				Enum.Material.Leather
			)
		end
		piece(Vector3.new(0.5, 0.5, 9.8), CFrame.new(0, floor + 8, 0), wood, Enum.Material.Wood)
		-- The ram log on chains, with an iron head facing the gate (-Z).
		piece(
			Vector3.new(11, 1.3, 1.3),
			CFrame.new(0, floor + 3.6, -1) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(96, 68, 40),
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
		piece(
			Vector3.new(1.2, 1.6, 1.6),
			CFrame.new(0, floor + 3.6, -7) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(54, 54, 58),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		for _, z in { -3, 2 } do
			piece(
				Vector3.new(0.15, 3.5, 0.15),
				CFrame.new(0, floor + 5.9, z),
				Color3.fromRGB(70, 70, 74),
				Enum.Material.Metal
			)
		end
		-- A black banner on the roof.
		piece(Vector3.new(0.15, 3, 0.15), CFrame.new(0, floor + 9.5, 3.8), wood, Enum.Material.Wood)
		piece(Vector3.new(0.08, 1.4, 2), CFrame.new(0, floor + 10.2, 4.8), C.BLACK_CLOTH, Enum.Material.Fabric)
	end,
}

-- Ravenhold's troops ----------------------------------------------------------

looks.militia = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.GAMBESON, C.GAMBESON, Color3.fromRGB(86, 74, 60), C.DARK_LEATHER)
		Gear.wrap(rig, "UpperTorso", Vector3.new(1.1, 1.04, 1.18), C.GAMBESON, Enum.Material.Fabric)
		Gear.tabard(rig, C.ROYAL_BLUE, nil)
		Gear.helmet(rig, C.IRON, true)
		WeaponModels.attach(rig, "spear")
	end,
}

looks.man_at_arms = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.ROYAL_BLUE, C.MAIL, Color3.fromRGB(70, 62, 54), C.DARK_LEATHER)
		Gear.mail(rig)
		Gear.tabard(rig, C.ROYAL_BLUE, C.GOLD)
		Gear.helmet(rig, C.STEEL, false)
		Gear.shield(rig, "round", C.ROYAL_BLUE, C.GOLD)
		WeaponModels.attach(rig, "arming_sword")
	end,
}

looks.crossbowman = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.GAMBESON, C.GAMBESON, Color3.fromRGB(70, 62, 54), C.DARK_LEATHER)
		Gear.tabard(rig, C.ROYAL_BLUE, C.GOLD)
		Gear.helmet(rig, C.STEEL, true)
		WeaponModels.attach(rig, "crossbow")
	end,
}

looks.royal_knight = {
	scale = 1.08,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.STEEL, C.STEEL, C.STEEL, C.STEEL)
		Gear.fullPlate(rig, C.STEEL)
		Gear.tabard(rig, C.ROYAL_BLUE, C.GOLD)
		Gear.greatHelm(rig, C.STEEL, C.ROYAL_BLUE)
		Gear.shield(rig, "kite", C.ROYAL_BLUE, C.GOLD)
		WeaponModels.attach(rig, "longsword")
	end,
}

looks.post_archer = {
	scale = 1,
	dress = function(rig, skin)
		Gear.outfit(rig, skin, C.GAMBESON, C.LEATHER, Color3.fromRGB(70, 62, 54), C.DARK_LEATHER)
		Gear.hood(rig, C.ROYAL_BLUE)
		Gear.quiver(rig)
		WeaponModels.attach(rig, "longbow")
	end,
}

-- Princess Elara ---------------------------------------------------------------

looks.princess = {
	scale = 1,
	dress = function(rig, skin)
		local gown = Color3.fromRGB(38, 70, 160)
		local light = Color3.fromRGB(226, 232, 248)
		Gear.outfit(rig, skin, gown, light, gown, gown)
		Gear.hair(rig, Color3.fromRGB(196, 146, 72))
		Gear.crown(rig, C.GOLD)
		Gear.wrap(rig, "UpperTorso", Vector3.new(1.06, 1.02, 1.12), gown, Enum.Material.Fabric)
		local torso = Gear.body(rig, "UpperTorso")
		Gear.piece(
			rig,
			"UpperTorso",
			Vector3.new(0.18, torso.Size.Y * 0.9, 0.06),
			CFrame.new(0, 0, -torso.Size.Z * 0.57),
			C.GOLD,
			Enum.Material.Fabric
		)
		-- A bell skirt from the waist to the floor, in rings that widen downward.
		for _, name in { "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" } do
			Gear.body(rig, name).Transparency = 1
		end
		local lower = Gear.body(rig, "LowerTorso")
		local rings = 6
		for i = 1, rings do
			local t = i / rings
			local diameter = lower.Size.X * (1.05 + 1.35 * t)
			Gear.piece(
				rig,
				"LowerTorso",
				Vector3.new(0.62, diameter, diameter),
				CFrame.new(0, -0.35 - 0.55 * (i - 1), 0) * CFrame.Angles(0, 0, math.rad(90)),
				if i == rings then C.GOLD else gown,
				Enum.Material.Fabric,
				Enum.PartType.Cylinder
			)
		end
		Gear.cape(rig, Color3.fromRGB(240, 240, 250), 3.8)
	end,
}

local Looks = {}

function Looks.get(id: string): Look?
	return looks[id]
end

return Looks
