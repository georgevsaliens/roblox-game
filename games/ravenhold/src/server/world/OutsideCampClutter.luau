--!strict
-- The lived-in clutter of a war camp's company yards: a cauldron on a
-- tripod over a low fire, a stand of spears and shields, a rack of armour,
-- a water trough, a group of barrels, sacks and a crate, a butcher's block
-- with a carcass hung from a frame, bedrolls laid out to air, and a heap of
-- kindling. Each builder takes a ground frame whose front is -Z and stays
-- inside the footprint OutsideCampLayout gives its kind. Nothing here is
-- solid, so invaders and knights walk through it.

local Build = require(script.Parent.Build)
local CampKit = require(script.Parent.OutsideCampKit)
local Kit = require(script.Parent.OutsideKit)

local Clutter = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors
local cc = CampKit.colors
local at, point, vary = CampKit.at, CampKit.point, CampKit.vary

local POT = rgb(38, 36, 36)
local MEAT = rgb(128, 62, 52)
local FAT = rgb(184, 160, 136)

-- A cauldron hung from a tripod over a small fire in a ring of stones, a
-- bucket and a ladle beside it. The fire smokes but gives no light.
function Clutter.cookPot(parent: Instance, cf: CFrame)
	local model = Build.model("CookPot", parent)
	for i = 0, 5 do
		local a = i * math.pi / 3 + CampKit.range(-0.15, 0.15)
		Kit.block(
			model,
			"rubble",
			Vector3.new(0.7, 0.45, 0.6),
			at(cf, math.cos(a) * 1.15, 0.15, math.sin(a) * 1.15) * CFrame.Angles(0, -a, 0),
			vary(rgb(80, 78, 74), 0.12),
			"decor"
		)
	end
	local embers = Kit.block(model, M.Neon, Vector3.new(0.9, 0.16, 0.9), at(cf, 0, 0.12, 0), kc.ember, "decor")
	embers.Name = "Embers"
	Kit.fire(embers, 1.6)
	Kit.smoke(embers, 3, 0.08)
	local apex = point(cf, 0, 4.4, 0)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3 + 0.5
		Kit.beam(model, point(cf, math.cos(a) * 2, -0.1, math.sin(a) * 2), apex, 0.18, "beam", kc.darkTimber, "decor")
	end
	Kit.block(model, "iron", Vector3.new(0.07, 1.6, 0.07), at(cf, 0, 3.6, 0), kc.iron, "decor")
	Kit.drum(model, "iron", 0.9, 1.5, at(cf, 0, 2.3, 0), POT, "decor")
	Kit.piece(model, "ball", "iron", Vector3.one * 1.5, at(cf, 0, 1.95, 0), POT, "decor")
	Kit.drum(model, M.SmoothPlastic, 0.04, 1.3, at(cf, 0, 2.76, 0), rgb(96, 76, 50), "decor")
	CampKit.bucket(model, at(cf, 1.7, 0, -1.4))
	Kit.beam(model, point(cf, -1.5, 0.05, -1.3), point(cf, -0.4, 0.12, -1.9), 0.1, M.Wood, kc.cutWood, "decor")
end

-- An A-frame stand along its X with five spears leaning on its bar and two
-- round shields propped against its front (-Z).
function Clutter.armsStand(parent: Instance, cf: CFrame)
	local model = Build.model("ArmsStand", parent)
	local wood = vary(kc.timber, 0.08)
	for _, x in { -2.2, 2.2 } do
		for _, z in { -0.8, 0.8 } do
			Kit.beam(model, point(cf, x, 0, z), point(cf, x, 3.3, 0), 0.22, "beam", wood, "decor")
		end
	end
	Kit.beam(model, point(cf, -2.4, 3.2, 0), point(cf, 2.4, 3.2, 0), 0.2, "bark", vary(kc.bark[1], 0.06), "decor", true)
	for i = 0, 4 do
		local x = -1.7 + i * 0.85
		local foot = point(cf, x + CampKit.range(-0.1, 0.1), 0.05, -1.1)
		local tip = point(cf, x + CampKit.range(-0.2, 0.2), 6.2 + CampKit.range(-0.3, 0.3), 0.75)
		Kit.beam(model, foot, tip, 0.13, M.Wood, rgb(96, 76, 56), "decor", true)
		local dir = (tip - foot).Unit
		Kit.block(
			model,
			"steel",
			Vector3.new(0.08, 0.28, 0.8),
			CFrame.lookAt(tip + dir * 0.35, tip + dir * 2),
			rgb(128, 128, 132),
			"decor"
		)
	end
	for _, x in { -1, 1.15 } do
		CampKit.shield(model, at(cf, x, 0, -1.75) * CFrame.Angles(0, CampKit.range(-0.15, 0.15), 0), 0.22)
	end
end

-- A wooden cross on a post with a mail shirt and a padded jack hung on it,
-- a helmet on top and a shield at its foot.
function Clutter.armourRack(parent: Instance, cf: CFrame)
	local model = Build.model("ArmourRack", parent)
	local wood = vary(kc.darkTimber, 0.08)
	Kit.block(model, "beam", Vector3.new(1.6, 0.2, 1.6), at(cf, 0, 0.1, 0.2), wood, "decor")
	Kit.block(model, "beam", Vector3.new(0.28, 4.6, 0.28), at(cf, 0, 2.3, 0.2), wood, "decor")
	Kit.block(model, "beam", Vector3.new(2.6, 0.24, 0.24), at(cf, 0, 4, 0.2), wood, "decor")
	-- The padded jack under the mail, a little wider at the shoulders.
	Kit.block(model, "wool", Vector3.new(2.3, 2.6, 0.6), at(cf, 0, 2.75, 0.25), vary(rgb(150, 132, 104), 0.06), "decor")
	Kit.block(model, "mail", Vector3.new(2.1, 2.2, 0.72), at(cf, 0, 2.95, 0.2), rgb(110, 110, 114), "decor")
	Kit.block(model, "leather", Vector3.new(2.15, 0.22, 0.76), at(cf, 0, 2.2, 0.2), rgb(80, 58, 42), "decor")
	Kit.piece(model, "ball", "steel", Vector3.one * 0.95, at(cf, 0, 4.75, 0.2), rgb(112, 112, 116), "decor")
	Kit.block(model, "steel", Vector3.new(1.05, 0.1, 1.05), at(cf, 0, 4.5, 0.2), rgb(104, 104, 108), "decor")
	CampKit.shield(model, at(cf, 0.5, 0, -1.25) * CFrame.Angles(0, 0.2, 0), 0.3)
end

-- A long plank water trough on two trestles, a bucket at its end.
function Clutter.trough(parent: Instance, cf: CFrame)
	local model = Build.model("Trough", parent)
	local wood = vary(kc.timber, 0.08)
	Kit.block(model, "planks", Vector3.new(6.4, 0.9, 1.4), at(cf, 0, 1.25, 0), wood, "shade")
	local water = Kit.block(model, M.SmoothPlastic, Vector3.new(6.1, 0.05, 1.1), at(cf, 0, 1.68, 0), cc.water, "decor")
	water.Reflectance = 0.18
	for _, x in { -2.4, 2.4 } do
		Kit.block(model, "beam", Vector3.new(0.3, 0.8, 1.6), at(cf, x, 0.4, 0), kc.darkTimber, "decor")
	end
	CampKit.bucket(model, at(cf, 3.1, 0, -0.85))
	CampKit.flat(model, M.Mud, cc.mud, at(cf, 0, 0, -0.6) * CFrame.Angles(0, 0.05, 0), 6.8, 1.6, 0.11)
end

-- Two barrels, a crate and a pile of sacks standing together.
function Clutter.stores(parent: Instance, cf: CFrame)
	local model = Build.model("Stores", parent)
	CampKit.barrel(model, at(cf, -1.5, 0, 0.7) * CFrame.Angles(0, CampKit.range(0, 6), 0), CampKit.around(2.6, 0.06))
	CampKit.barrel(model, at(cf, 0.5, 0, 1) * CFrame.Angles(0, CampKit.range(0, 6), 0), CampKit.around(2.5, 0.06))
	CampKit.crate(model, at(cf, -1.4, 0, -1.1) * CFrame.Angles(0, 0.3, 0), 1.6)
	CampKit.sacks(model, at(cf, 1.1, 0, -0.9) * CFrame.Angles(0, -0.5, 0))
end

-- A butcher's block (a broad stump with a cleaver in it), a carcass hung
-- from a frame behind it (+Z) and a bucket.
function Clutter.butcher(parent: Instance, cf: CFrame)
	local model = Build.model("Butcher", parent)
	local block = at(cf, 0.9, 0, -0.6)
	Kit.drum(model, "bark", 1.2, 1.7, at(block, 0, 0.6, 0), vary(kc.bark[1], 0.06), "decor")
	Kit.drum(model, M.Wood, 0.04, 1.5, at(block, 0, 1.21, 0), rgb(120, 84, 66), "decor")
	Kit.block(
		model,
		"steel",
		Vector3.new(0.08, 0.5, 0.8),
		at(block, 0.1, 1.4, 0) * CFrame.Angles(0, 0.5, 0.15),
		rgb(128, 128, 132),
		"decor"
	)
	Kit.beam(model, point(block, 0.1, 1.5, 0.35), point(block, 0.2, 1.7, 1), 0.14, M.Wood, rgb(110, 86, 60), "decor")
	-- The frame: two posts and a bar, a carcass hung by its hind legs.
	local wood = vary(kc.darkTimber, 0.08)
	for _, x in { -2.3, -0.1 } do
		Kit.beam(model, point(cf, x, -0.3, 1.2), point(cf, x, 5, 1.2), 0.3, "bark", wood, "decor", true)
	end
	Kit.beam(model, point(cf, -2.5, 4.8, 1.2), point(cf, 0.1, 4.8, 1.2), 0.24, "bark", wood, "decor", true)
	Kit.beam(model, point(cf, -1.2, 4.8, 1.2), point(cf, -1.2, 4.1, 1.2), 0.06, M.Fabric, kc.rope, "decor")
	Kit.piece(
		model,
		"cylinder",
		"leather",
		Vector3.new(2.4, 1.1, 1),
		at(cf, -1.2, 2.85, 1.2) * CFrame.Angles(0, 0, math.pi / 2),
		MEAT,
		"decor"
	)
	Kit.block(model, "leather", Vector3.new(0.8, 1.6, 0.1), at(cf, -1.2, 2.9, 0.68), FAT, "decor")
	for _, x in { -1.45, -0.95 } do
		Kit.beam(model, point(cf, x, 4.1, 1.2), point(cf, x * 1.05, 3.6, 1.2), 0.22, "leather", MEAT, "decor", true)
	end
	CampKit.bucket(model, at(cf, 2.1, 0, 0.8))
	CampKit.flat(model, M.Mud, rgb(58, 40, 34), at(cf, -1, 0, 0.6), 2.4, 1.8, 0.12)
end

-- Two bedrolls and a blanket laid out to air, and a pack beside them.
function Clutter.bedrolls(parent: Instance, cf: CFrame)
	local model = Build.model("Bedrolls", parent)
	for i, z in { -0.9, 0.2 } do
		Kit.piece(
			model,
			"cylinder",
			"wool",
			Vector3.new(2.4, 0.6, 0.6),
			at(cf, -0.4 + i * 0.3, 0.3, z) * CFrame.Angles(0, CampKit.range(-0.2, 0.2), 0),
			vary(CampKit.pick({ rgb(92, 70, 52), rgb(70, 64, 58), rgb(110, 60, 46), rgb(120, 108, 90) }), 0.06),
			"decor"
		)
	end
	Kit.block(
		model,
		"wool",
		Vector3.new(2.6, 0.06, 1.4),
		at(cf, -0.2, 0.04, 1.1) * CFrame.Angles(0, CampKit.range(-0.15, 0.15), 0),
		vary(rgb(104, 92, 76), 0.08),
		"decor"
	)
	Kit.block(
		model,
		"leather",
		Vector3.new(0.8, 1, 0.6),
		at(cf, 1.3, 0.5, -0.6) * CFrame.Angles(0.15, 0.4, 0),
		rgb(84, 60, 42),
		"decor"
	)
end

-- A heap of brushwood and kindling with a few split sticks thrown on it.
function Clutter.kindling(parent: Instance, cf: CFrame)
	local model = Build.model("Kindling", parent)
	Kit.block(
		model,
		"thatch",
		Vector3.new(2.2, 0.5, 1.6),
		at(cf, 0, 0.18, 0) * CFrame.Angles(0, 0.3, 0.06),
		vary(rgb(96, 80, 60), 0.08),
		"decor"
	)
	for i = 0, 5 do
		local a = i * 1.05 + CampKit.range(-0.3, 0.3)
		local c = point(cf, CampKit.range(-0.5, 0.5), 0.45 + CampKit.range(0, 0.25), CampKit.range(-0.4, 0.4))
		local half = cf:VectorToWorldSpace(Vector3.new(math.cos(a), CampKit.range(-0.1, 0.1), math.sin(a)))
			* CampKit.range(0.6, 0.9)
		Kit.beam(model, c - half, c + half, 0.12, "bark", vary(CampKit.pick(kc.bark), 0.08), "decor", true)
	end
end

return Clutter
