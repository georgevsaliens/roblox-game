--!strict
-- The war camps' martial pieces: a counterweight catapult, the siege yard's
-- stores (ladders leaning on a trestle, bundled stakes, rope and shields),
-- cut timber, weapon racks, a timber watchtower, black-and-red war banners
-- and the commander's tall banner, the stake palisade and the torch posts at
-- the way in. Each builder takes a ground frame whose front is -Z. Nothing
-- here is solid: invaders walk out of the camps past all of it.

local Build = require(script.Parent.Build)
local CampKit = require(script.Parent.OutsideCampKit)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)

local Siege = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors
local cc = CampKit.colors
local at, point, vary = CampKit.at, CampKit.point, CampKit.vary

---------------------------------------------------------------------------
-- Banners.

-- A banner on a pole `height` tall: black cloth `width` by `length` with a
-- blood-red border, a swallowtail and a red chevron, hung from a crossbar
-- under a spearhead. Returns the frame at the top of the cloth.
local function banner(
	parent: Instance,
	cf: CFrame,
	height: number,
	width: number,
	length: number,
	thick: number
): CFrame
	local pole = vary(kc.darkTimber, 0.06)
	Kit.beam(parent, point(cf, 0, -0.6, 0), point(cf, 0, height, 0), thick, "beam", pole, "shade", true)
	Kit.block(
		parent,
		"steel",
		Vector3.new(0.28, 1.1, 0.28) * (thick / 0.36),
		at(cf, 0, height + 0.5, 0) * CFrame.Angles(0, math.pi / 4, 0),
		rgb(120, 120, 124),
		"decor"
	)
	local barY = height - 1.2
	local reach = width / 2 + 0.2
	Kit.beam(
		parent,
		point(cf, -reach, barY, -0.25),
		point(cf, reach, barY, -0.25),
		thick * 0.55,
		"beam",
		pole,
		"decor",
		true
	)
	-- The cloth hangs from the bar with a little sway; red backing shows as a
	-- border round black panels on both faces.
	local top = at(cf, 0, barY, -0.4)
		* CFrame.Angles(CampKit.range(-0.04, 0.04), CampKit.range(-0.08, 0.08), CampKit.range(-0.03, 0.03))
	Kit.block(
		parent,
		"wool",
		Vector3.new(width + 0.3, length + 0.2, 0.1),
		top * CFrame.new(0, -(length + 0.2) / 2, 0),
		cc.red,
		"decor"
	)
	for _, face in { -1, 1 } do
		Kit.block(
			parent,
			"wool",
			Vector3.new(width, length, 0.04),
			top * CFrame.new(0, -length / 2, face * 0.07),
			cc.black,
			"decor"
		)
	end
	local k = width / 3.4
	for _, side in { -1, 1 } do
		Kit.block(
			parent,
			"wool",
			Vector3.new(width * 0.42, 1.5 * k, 0.12),
			top * CFrame.new(side * width * 0.29, -length - 0.7 * k, 0) * CFrame.Angles(0, 0, side * 0.05),
			cc.black,
			"decor"
		)
		Kit.block(
			parent,
			"wool",
			Vector3.new(0.4 * k, 2.3 * k, 0.04),
			top * CFrame.new(side * 0.62 * k, -length * 0.48, -0.12) * CFrame.Angles(0, 0, side * 0.62),
			cc.red,
			"decor"
		)
	end
	return top
end

function Siege.warBanner(parent: Instance, cf: CFrame)
	banner(Build.model("WarBanner", parent), cf, CampKit.around(15, 0.08), 3.4, 6.2, 0.36)
end

-- The commander's banner, twice the height of the others so it marks the
-- camp from the castle walls: a big cloth with a red roundel on both faces,
-- guy ropes to pegs and stones round its foot.
function Siege.commanderBanner(parent: Instance, cf: CFrame)
	local model = Build.model("CommanderBanner", parent)
	local height = 30
	local top = banner(model, cf, height, 5.2, 10, 0.55)
	for _, face in { -1, 1 } do
		Kit.piece(
			model,
			"cylinder",
			"wool",
			Vector3.new(0.05, 2.4, 2.4),
			top * CFrame.new(0, -3.4, face * 0.11) * CFrame.Angles(0, math.pi / 2, 0),
			cc.red,
			"decor"
		)
	end
	for i = 0, 2 do
		local a = math.rad(30 + i * 120)
		local peg = point(cf, math.cos(a) * 3.8, 0, math.sin(a) * 3.8)
		Kit.beam(model, point(cf, 0, height * 0.6, 0), peg, 0.08, M.Fabric, kc.rope, "decor")
		Kit.block(
			model,
			"beam",
			Vector3.new(0.22, 0.6, 0.22),
			CFrame.new(peg + Vector3.new(0, 0.15, 0)),
			kc.timber,
			"decor"
		)
	end
	for i = 0, 4 do
		local a = i * math.pi * 2 / 5 + 0.3
		Kit.block(
			model,
			"rubble",
			Vector3.new(CampKit.range(0.7, 1), CampKit.range(0.45, 0.65), CampKit.range(0.6, 0.9)),
			at(cf, math.cos(a) * 0.75, 0.2, math.sin(a) * 0.75) * CFrame.Angles(0, -a, CampKit.range(-0.2, 0.2)),
			vary(rgb(96, 92, 86), 0.1),
			"decor"
		)
	end
end

---------------------------------------------------------------------------
-- Siege yard.

-- A counterweight catapult aiming along its front (-Z), cocked: the long arm
-- down at the back resting on the frame, the weighted box raised in front.
function Siege.catapult(parent: Instance, cf: CFrame)
	local model = Build.model("Catapult", parent)
	if Kit.asset("Catapult", model, cf, CampKit.around(12, 0.08)) then
		return
	end
	local wood = vary(kc.timber, 0.08)
	local dark = vary(kc.darkTimber, 0.08)
	for _, x in { -2.6, 2.6 } do
		Kit.beam(model, point(cf, x, 1.9, -6), point(cf, x, 1.9, 8.6), 0.8, "beam", wood, "shade")
		-- The A-frame that carries the axle.
		Kit.beam(model, point(cf, x, 2.2, -3.2), point(cf, x, 9.4, 0), 0.6, "beam", wood, "shade")
		Kit.beam(model, point(cf, x, 2.2, 3.2), point(cf, x, 9.4, 0), 0.6, "beam", wood, "shade")
		for _, z in { -4.4, 6.2 } do
			CampKit.wheel(model, at(cf, x * 1.29, 1.4, z), 1.4, dark)
		end
	end
	for _, z in { -5.6, 8.2 } do
		Kit.beam(model, point(cf, -3, 1.9, z), point(cf, 3, 1.9, z), 0.7, "beam", dark, "decor")
	end
	Kit.piece(model, "cylinder", "iron", Vector3.new(6.2, 0.5, 0.5), at(cf, 0, 9, 0), kc.iron, "decor")
	-- The arm turns on the axle, 52 degrees back from straight down.
	local down = Vector3.new(0, -math.cos(0.915), math.sin(0.915))
	local pivot = Vector3.new(0, 9, 0)
	local longEnd, shortEnd = pivot + down * 10.5, pivot - down * 3.5
	Kit.beam(model, cf * longEnd, cf * shortEnd, 0.7, "beam", dark, "shade")
	local box = at(cf, 0, shortEnd.Y - 1.9, shortEnd.Z)
	Kit.block(model, "iron", Vector3.new(0.3, 0.8, 0.3), at(cf, 0, shortEnd.Y - 0.45, shortEnd.Z), kc.iron, "decor")
	Kit.block(model, "planks", Vector3.new(2.6, 2.4, 2.2), box, dark, "shade")
	for _, y in { -0.7, 0.7 } do
		Kit.block(model, "iron", Vector3.new(2.66, 0.25, 2.26), at(box, 0, y, 0), kc.iron, "decor")
	end
	-- The sling hangs from the long end to its pouch on the ground.
	Kit.beam(model, cf * longEnd, point(cf, 0, 0.4, 5.6), 0.08, M.Fabric, kc.rope, "decor")
	Kit.block(model, "leather", Vector3.new(0.9, 0.4, 0.8), at(cf, 0, 0.2, 5.4), rgb(84, 62, 44), "decor")
	for _, s in { { 4.6, 0.7, -2 }, { 5.7, 0.7, -1.4 }, { 5.1, 1.7, -1.7 } } do
		Kit.piece(model, "ball", "rubble", Vector3.one * 1.5, at(cf, s[1], s[2], s[3]), vary(kc.rock, 0.08), "decor")
	end
end

-- The siege yard's stores: three ladders leaning on a trestle (their feet
-- toward the front, -Z), two bundles of sharpened stakes, shields leaning on
-- them and coils of rope.
function Siege.siegeStores(parent: Instance, cf: CFrame)
	local model = Build.model("SiegeStores", parent)
	local wood = vary(kc.timber, 0.06)
	local barY = 5
	for _, x in { -4.1, 4.1 } do
		for _, z in { -1.3, 1.3 } do
			Kit.beam(model, point(cf, x, -0.2, z), point(cf, x, barY + 0.1, 0), 0.32, "beam", wood, "shade")
		end
	end
	Kit.beam(
		model,
		point(cf, -4.4, barY, 0),
		point(cf, 4.4, barY, 0),
		0.35,
		"beam",
		vary(kc.darkTimber, 0.06),
		"shade",
		true
	)
	-- Each ladder's foot is set back so the underside of its rails rests on
	-- top of the bar.
	for _, x in { -2.6, 0, 2.6 } do
		local lean = math.rad(CampKit.range(48, 56))
		local rest = barY + 0.45
		local foot = point(cf, x + CampKit.range(-0.15, 0.15), 0.15, -(rest - 0.15) / math.tan(lean))
		local dir = cf:VectorToWorldSpace(Vector3.new(0, math.sin(lean), math.cos(lean)))
		local centre = foot + dir * 6
		CampKit.ladder(model, CFrame.lookAt(centre, centre + dir), 12)
	end
	for _, x in { 6, 7.5 } do
		CampKit.stakeBundle(model, at(cf, x, 0, CampKit.range(-0.3, 0.3)) * CFrame.Angles(0, math.pi / 2, 0), 6)
	end
	for _, z in { -1.8, 0.2, 2.1 } do
		CampKit.shield(model, at(cf, 8.9, 0, z) * CFrame.Angles(0, -math.pi / 2, 0), 0.35)
	end
	CampKit.ropeCoil(model, at(cf, 5.2, 0, -4.6))
	CampKit.ropeCoil(model, at(cf, 6.9, 0, -5.1))
	CampKit.ropeCoil(model, at(cf, 6.1, 0.38, -4.85) * CFrame.Angles(0.06, 0, 0.05))
end

-- Cut timber stacked three, two, one, a chopping block with an axe in it and
-- split wood about.
function Siege.lumber(parent: Instance, cf: CFrame)
	local model = Build.model("Lumber", parent)
	for level = 0, 2 do
		for i = 0, 2 - level do
			Kit.piece(
				model,
				"cylinder",
				"bark",
				Vector3.new(8 + CampKit.range(-0.6, 0.6), 1.3, 1.3),
				at(cf, CampKit.range(-0.3, 0.3), 0.6 + level * 1.12, -1.3 + level * 0.65 + i * 1.3),
				vary(CampKit.pick(kc.bark), 0.06),
				if level == 0 then "shade" else "decor"
			)
		end
	end
	local block = at(cf, 5.6, 0, 1.2)
	Kit.drum(model, "bark", 1.3, 1.7, at(block, 0, 0.55, 0), vary(kc.bark[1], 0.06), "decor")
	Kit.drum(model, "beam", 0.06, 1.5, at(block, 0, 1.22, 0), kc.cutWood, "decor")
	Kit.beam(model, point(block, 0.1, 1.15, 0), point(block, 0.9, 2.9, 0.5), 0.14, M.Wood, rgb(110, 86, 60), "decor")
	Kit.block(
		model,
		"iron",
		Vector3.new(0.12, 0.55, 0.85),
		at(block, 0.1, 1.3, 0.05) * CFrame.Angles(0, 0.55, 0),
		kc.iron,
		"decor"
	)
	for i = 0, 2 do
		Kit.block(
			model,
			"beam",
			Vector3.new(0.5, 0.45, 1.5),
			at(block, -1.4 + i * 0.7, 0.2, 1.4 - i * 0.5) * CFrame.Angles(0, i * 1.1, 0),
			kc.cutWood,
			"decor"
		)
	end
end

-- A weapon rack (the place's model, or posts and a rail with spears) with
-- two round shields leaning on its front.
function Siege.weaponRack(parent: Instance, cf: CFrame)
	local model = Build.model("WeaponRack", parent)
	if not Kit.asset("WeaponRack", model, cf, CampKit.around(4.5, 0.1)) then
		local wood = vary(kc.timber, 0.08)
		for _, x in { -2.3, 2.3 } do
			Kit.block(model, "beam", Vector3.new(0.4, 3.6, 0.4), at(cf, x, 1.6, 0), wood, "shade")
		end
		Kit.block(model, "beam", Vector3.new(5.2, 0.3, 0.35), at(cf, 0, 3.2, 0), wood, "decor")
		Kit.block(model, "beam", Vector3.new(5.2, 0.3, 0.6), at(cf, 0, 0.3, -0.5), wood, "decor")
		for i = 0, 3 do
			local x = -1.6 + i * 1.05
			local foot = point(cf, x + CampKit.range(-0.15, 0.15), 0.1, -0.9)
			local tip = point(cf, x + CampKit.range(-0.2, 0.2), 5.6 + CampKit.range(-0.4, 0.5), 0.3)
			Kit.beam(model, foot, tip, 0.14, M.Wood, rgb(96, 76, 56), "decor", true)
			local dir = (tip - foot).Unit
			Kit.block(
				model,
				"steel",
				Vector3.new(0.08, 0.3, 0.9),
				CFrame.lookAt(tip + dir * 0.4, tip + dir * 2),
				rgb(128, 128, 132),
				"decor"
			)
		end
	end
	for _, x in { -1.2, 1.3 } do
		CampKit.shield(model, at(cf, x, 0, -1.3), 0.25)
	end
end

---------------------------------------------------------------------------
-- The watchtower.

local FLOOR = 15

-- How far each leg stands from the tower's axis at height y (they splay).
local function spread(y: number): number
	return 3.5 - 0.9 * (y + 0.4) / (FLOOR + 0.4)
end

local function gableHalf(parent: Instance, base: CFrame, side: number, width: number, height: number, color: Color3)
	Kit.piece(
		parent,
		"wedge",
		"planks",
		Vector3.new(0.18, height, width / 2),
		base * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
		color,
		"shade"
	)
end

-- A timber watchtower (decoration only: walked through, not climbed): four
-- splayed legs with cross braces, a planked platform with a breastwork, a
-- pitched roof on corner posts, a ladder inside up to a hatch, a lantern
-- under the roof, a shield on its front (-Z) and a pennant on the gable.
function Siege.watchtower(parent: Instance, cf: CFrame)
	local model = Build.model("Watchtower", parent)
	local wood, dark = vary(kc.timber, 0.06), vary(kc.darkTimber, 0.06)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.beam(
				model,
				point(cf, sx * 3.5, -0.4, sz * 3.5),
				point(cf, sx * 2.6, FLOOR, sz * 2.6),
				0.7,
				"beam",
				wood,
				"shade"
			)
		end
	end
	local lo, hi, mid = spread(1), spread(13), spread(7.5)
	for k = 0, 3 do
		local face = cf * CFrame.Angles(0, k * math.pi / 2, 0)
		Kit.beam(model, point(face, lo + 0.4, 1, -lo), point(face, hi + 0.4, 13, hi), 0.3, "beam", dark, "shade")
		Kit.beam(model, point(face, lo + 0.46, 1, lo), point(face, hi + 0.46, 13, -hi), 0.3, "beam", dark, "shade")
		Kit.beam(
			model,
			point(face, mid + 0.45, 7.5, -mid - 0.3),
			point(face, mid + 0.45, 7.5, mid + 0.3),
			0.35,
			"beam",
			wood,
			"shade"
		)
		local board = 1.5 - (k % 2) * 0.04
		Kit.block(
			model,
			"planks",
			Vector3.new(0.2, board, 6.8),
			at(face, 3.42, FLOOR + 0.35 + board / 2, 0),
			vary(kc.timber, 0.08),
			"shade"
		)
		Kit.beam(
			model,
			point(face, 3.1, FLOOR + 3, -3.1),
			point(face, 3.1, FLOOR + 3, 3.1),
			0.25,
			"beam",
			dark,
			"decor"
		)
	end
	Kit.block(model, "planks", Vector3.new(6.8, 0.35, 6.8), at(cf, 0, FLOOR + 0.175, 0), vary(kc.timber, 0.06), "shade")
	for _, z in { -2, 2 } do
		Kit.beam(model, point(cf, -3.2, FLOOR - 0.25, z), point(cf, 3.2, FLOOR - 0.25, z), 0.4, "beam", dark, "decor")
	end
	-- The roof: corner posts up to the underside of two planked slopes.
	local eaveY, ridgeY, reach = FLOOR + 6.2, FLOOR + 8.6, 4.2
	local postTop = ridgeY - (ridgeY - eaveY) * 3.1 / reach - 0.15
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.beam(
				model,
				point(cf, sx * 3.1, FLOOR + 0.35, sz * 3.1),
				point(cf, sx * 3.1, postTop, sz * 3.1),
				0.4,
				"beam",
				wood,
				"shade"
			)
		end
	end
	local roof = vary(kc.darkTimber, 0.05)
	for _, side in { -1, 1 } do
		CampKit.panel(
			model,
			point(cf, 0, ridgeY, -4),
			point(cf, 0, ridgeY, 4),
			point(cf, side * reach, eaveY, -4),
			point(cf, side * reach, eaveY, 4),
			0.25,
			"planks",
			roof,
			"shade",
			(cf:VectorToWorldSpace(Vector3.new(side, 1, 0)))
		)
	end
	for _, z in { -3.9, 3.9 } do
		gableHalf(model, at(cf, 0, eaveY, z), -1, reach * 2, ridgeY - eaveY, roof)
		gableHalf(model, at(cf, 0, eaveY, z), 1, reach * 2, ridgeY - eaveY, roof)
	end
	-- The ladder rises inside the legs to a hatch in the floor.
	local foot, top = point(cf, 1.2, 0.1, 1.6), point(cf, 1.2, FLOOR, 0.4)
	local dir = (top - foot).Unit
	local length = (top - foot).Magnitude
	CampKit.ladder(model, CFrame.lookAt((foot + top) / 2, (foot + top) / 2 + dir, cf.LookVector), length)
	Kit.block(model, M.Fabric, Vector3.new(1.7, 0.02, 1.4), at(cf, 1.2, FLOOR + 0.36, 0.6), rgb(22, 20, 18), "decor")
	-- A lantern hung under the roof, a shield on the breastwork, a pennant.
	Kit.lantern(model, at(cf, -2.3, FLOOR + 4.4, -2.3), 18)
	local roofUnder = ridgeY - (ridgeY - eaveY) * 2.3 / reach - 0.12
	Kit.block(
		model,
		M.Fabric,
		Vector3.new(0.06, roofUnder - (FLOOR + 5.2), 0.06),
		at(cf, -2.3, (roofUnder + FLOOR + 5.2) / 2, -2.3),
		kc.rope,
		"decor"
	)
	local shield = at(cf, 0, FLOOR + 1.1, -3.6) * CFrame.Angles(0, math.pi / 2, 0)
	Kit.piece(model, "cylinder", "planks", Vector3.new(0.15, 1.8, 1.8), shield, cc.black, "decor")
	Kit.piece(model, "cylinder", "iron", Vector3.new(0.3, 0.5, 0.5), shield * CFrame.new(0.1, 0, 0), kc.iron, "decor")
	Kit.beam(
		model,
		point(cf, 0, ridgeY - 0.5, -4.15),
		point(cf, 0, ridgeY + 5.5, -4.15),
		0.22,
		"beam",
		dark,
		"decor",
		true
	)
	local flag = at(cf, 1.85, ridgeY + 4.8, -4.15) * CFrame.Angles(0, 0.1, -0.05)
	Kit.block(model, "wool", Vector3.new(3.4, 1.1, 0.06), flag, cc.black, "decor")
	Kit.block(model, "wool", Vector3.new(3.4, 0.25, 0.08), flag, cc.red, "decor")
	for _, y in { -0.32, 0.32 } do
		Kit.block(
			model,
			"wool",
			Vector3.new(1.2, 0.42, 0.06),
			flag * CFrame.new(2.2, y, 0) * CFrame.Angles(0, 0, y * 0.3),
			cc.black,
			"decor"
		)
	end
end

---------------------------------------------------------------------------
-- The palisade and the way in.

-- A run of pointed stakes along the frame's X, leaning outward (+Z, away from
-- the camp), lashed to a rail on the inside.
function Siege.palisade(parent: Instance, cf: CFrame)
	for i = 0, 6 do
		local x = -4.8 + i * 1.6 + CampKit.range(-0.15, 0.15)
		Kit.stake(
			parent,
			point(cf, x, -0.6, -0.4),
			point(cf, x + CampKit.range(-0.2, 0.2), 5 + CampKit.range(-0.5, 0.9), 1.4 + CampKit.range(-0.2, 0.2)),
			0.6,
			vary(kc.timber, 0.12),
			"shade"
		)
	end
	Kit.beam(parent, point(cf, -5.4, 1.3, -0.05), point(cf, 5.4, 1.3, -0.05), 0.35, "beam", kc.darkTimber, "decor")
end

-- Anti-cavalry stakes along the frame's X: a log with crossed, pointed stakes.
function Siege.cheval(parent: Instance, cf: CFrame)
	Kit.beam(parent, point(cf, -4, 1.3, 0), point(cf, 4, 1.3, 0), 0.9, "bark", vary(kc.bark[1], 0.08), "shade", true)
	for i = 0, 3 do
		local x = -3 + i * 2
		local wood = vary(kc.timber, 0.1)
		Kit.stake(parent, point(cf, x, -0.1, -1.9), point(cf, x + 0.3, 3.1, 1.9), 0.32, wood, "decor")
		Kit.stake(parent, point(cf, x + 0.3, -0.1, 1.9), point(cf, x, 3.1, -1.9), 0.32, wood, "decor")
	end
end

-- A gap where the palisade is not finished: its stakes lie ready.
function Siege.unfinished(parent: Instance, cf: CFrame)
	for i = 0, 2 do
		local z = -0.6 + i * 0.75
		Kit.stake(
			parent,
			point(cf, -3, 0.3, z),
			point(cf, 3 + i * 0.3, 0.3, z + 0.2),
			0.6,
			vary(kc.timber, 0.1),
			"decor"
		)
	end
end

-- A tall post with an iron fire basket, at (x, z) in the world.
function Siege.torchPost(parent: Instance, x: number, z: number)
	local y = Ground.heightAt(x, z)
	Kit.beam(parent, Vector3.new(x, y - 0.5, z), Vector3.new(x, y + 6.2, z), 0.4, "beam", kc.darkTimber, "shade", true)
	Kit.block(
		parent,
		"iron",
		Vector3.new(0.9, 0.7, 0.9),
		CFrame.new(x, y + 6.45, z) * CFrame.Angles(0, math.pi / 4, 0),
		kc.iron,
		"decor"
	)
	local embers = Kit.block(parent, M.Neon, Vector3.new(0.6, 0.25, 0.6), CFrame.new(x, y + 6.85, z), kc.ember, "decor")
	Kit.fire(embers, 2.5)
	Kit.light(embers, 16, 1.3)
end

return Siege
