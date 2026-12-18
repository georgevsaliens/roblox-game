--!strict
-- The Black Banner's two war camps beyond the river, built on WorldPlan's camp
-- spots (each faces the camp's spawn point): canvas tents of mixed sizes and
-- colours with guy ropes, one commander's marquee, campfires with stone rings,
-- smoke and warm light (one with a cooking pot), black-and-red war banners,
-- weapon racks, cut timber, piles of siege ladders and stakes, crates and
-- barrels, and a pointed-stake palisade with gaps and a torch-lit way in. Each
-- camp also gets a counterweight catapult aimed at the castle and a supply
-- cart. Saved models (Tent, Campfire, WeaponRack, Crate, Barrel, SackPile,
-- HandCart, Catapult) are used where the place has them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)

local OutsideCamp = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors

local BLACK = Build.colors.black
local RED = Build.colors.bloodRed
-- Weathered canvas: linen, grey-brown, dark, faded red and soot black.
local CANVAS = { rgb(158, 148, 128), rgb(126, 116, 98), rgb(96, 88, 76), rgb(112, 66, 52), rgb(78, 72, 66) }

-- Extra pieces by angle from the camp's road (degrees) and distance from the
-- spawn point, placed like WorldPlan's camp spots and checked the same way.
local CATAPULT = { angle = 24, radius = 52, footprint = 7.5 }
local CART = { angle = 47, radius = 60, footprint = 5 }
local TORCH_ANGLE, TORCH_RADIUS = 14, 67
-- Of the 8 tent spots, this one holds the commander's marquee.
local MARQUEE_TENT = 4

local function at(cf: CFrame, x: number, y: number, z: number): CFrame
	return cf * CFrame.new(x, y, z)
end

local function point(cf: CFrame, x: number, y: number, z: number): Vector3
	return cf * Vector3.new(x, y, z)
end

-- One half of a triangular end wall: `base` is the middle of its bottom edge
-- (X along it, Z through it), side -1 the left half and +1 the right.
local function gableHalf(parent: Instance, base: CFrame, side: number, width: number, height: number, color: Color3)
	Kit.piece(
		parent,
		"wedge",
		"wool",
		Vector3.new(0.18, height, width / 2),
		base * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
		color,
		"solid"
	)
end

---------------------------------------------------------------------------
-- Tents.

-- A ridge tent scaled by s, opening toward its front (-Z): two canvas
-- slopes, a closed back, one front flap tied back, poles and guy ropes.
local function ridgeTent(parent: Instance, cf: CFrame, s: number)
	local halfWidth, height, length = 3.6 * s, 5 * s, 8.5 * s
	local slant = math.sqrt(halfWidth * halfWidth + height * height)
	local angle = math.atan2(height, halfWidth)
	local canvas = Build.vary(Kit.pick(CANVAS), 0.06)
	for _, side in { -1, 1 } do
		Kit.block(
			parent,
			"wool",
			Vector3.new(slant * 1.04, 0.2, length),
			at(cf, side * halfWidth / 2, height / 2, 0) * CFrame.Angles(0, 0, -side * angle),
			Build.vary(canvas, 0.03)
		)
	end
	local back, front = at(cf, 0, 0, length / 2 - 0.1), at(cf, 0, 0, -length / 2 + 0.1)
	gableHalf(parent, back, -1, halfWidth * 2, height, canvas)
	gableHalf(parent, back, 1, halfWidth * 2, height, canvas)
	gableHalf(parent, front, -1, halfWidth * 2, height, canvas)
	-- The right front flap, thrown back against the slope.
	Kit.block(
		parent,
		"wool",
		Vector3.new(slant * 0.7, 0.15, 1.8 * s),
		at(cf, halfWidth * 0.62, height * 0.4, -length / 2 - 0.45 * s) * CFrame.Angles(0, -0.45, -angle * 0.9),
		Build.vary(canvas, 0.04),
		"decor"
	)
	local pole = Build.vary(kc.darkTimber, 0.08)
	local ridgeY = height + 0.12
	Kit.beam(
		parent,
		point(cf, 0, ridgeY, -length / 2 - 0.5),
		point(cf, 0, ridgeY, length / 2 + 0.5),
		0.22,
		"beam",
		pole,
		"decor",
		true
	)
	for _, z in { -length / 2 - 0.35, length / 2 + 0.35 } do
		Kit.beam(parent, point(cf, 0, -0.2, z), point(cf, 0, height + 0.6, z), 0.22, "beam", pole, "decor", true)
		for _, side in { -1, 1 } do
			local out = if z < 0 then -1 else 1
			Kit.beam(
				parent,
				point(cf, 0, height + 0.3, z),
				point(cf, side * halfWidth * 0.7, 0, z + out * 3 * s),
				0.07,
				M.Fabric,
				kc.rope,
				"decor"
			)
		end
	end
	-- A small red pennant on the front pole.
	Kit.block(
		parent,
		"wool",
		Vector3.new(1.4, 0.5, 0.06),
		at(cf, 0.75, height + 0.3, -length / 2 - 0.35) * CFrame.Angles(0, 0.15, -0.08),
		RED,
		"decor"
	)
end

-- The commander's marquee: canvas walls, a black ridge roof with gable ends,
-- a red valance, a dark doorway with a flap tied back, guy ropes, a pennant,
-- and a trestle table with stools before the door (front, -Z).
local function marquee(parent: Instance, cf: CFrame)
	local model = Build.model("Marquee", parent)
	local width, length, wall, rise = 9, 12, 4, 3.5
	local linen = Build.vary(CANVAS[1], 0.04)
	local roof = rgb(46, 42, 42)
	Kit.block(model, "wool", Vector3.new(width, wall, length), at(cf, 0, wall / 2, 0), linen)
	-- The roof runs from the ridge down through the top of each wall and
	-- overhangs it by 0.6, so its gables are exactly the walls' width.
	local angle = math.atan2(rise, width / 2)
	local reach = width / 2 + 0.6
	local eave = wall + rise - reach * math.tan(angle)
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"wool",
			Vector3.new(reach / math.cos(angle) + 0.1, 0.2, length + 1.2),
			at(cf, side * reach / 2, (wall + rise + eave) / 2 + 0.1, 0) * CFrame.Angles(0, 0, -side * angle),
			Build.vary(roof, 0.04)
		)
	end
	for _, z in { -length / 2, length / 2 } do
		gableHalf(model, at(cf, 0, wall, z), -1, width, rise, roof)
		gableHalf(model, at(cf, 0, wall, z), 1, width, rise, roof)
	end
	-- The red valance round the top of the walls.
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"wool",
			Vector3.new(0.12, 0.7, length),
			at(cf, side * (width / 2 + 0.06), wall - 0.35, 0),
			RED,
			"decor"
		)
		Kit.block(
			model,
			"wool",
			Vector3.new(width, 0.7, 0.12),
			at(cf, 0, wall - 0.35, side * (length / 2 + 0.06)),
			RED,
			"decor"
		)
	end
	-- The doorway and a flap tied back beside it.
	Kit.block(model, M.Fabric, Vector3.new(2.4, 3.2, 0.1), at(cf, 0, 1.6, -length / 2 - 0.05), rgb(26, 22, 20), "decor")
	Kit.block(
		model,
		"wool",
		Vector3.new(1.3, 3.2, 0.12),
		at(cf, 1.85, 1.6, -length / 2 - 0.35) * CFrame.Angles(0, 0.6, 0),
		linen,
		"decor"
	)
	local pole = Build.vary(kc.darkTimber, 0.08)
	Kit.beam(
		model,
		point(cf, 0, wall + rise + 0.25, -length / 2 - 0.6),
		point(cf, 0, wall + rise + 0.25, length / 2 + 0.6),
		0.26,
		"beam",
		pole,
		"decor",
		true
	)
	-- A pennant pole above the front gable, flying a long red streamer.
	local poleTop = wall + rise + 4
	Kit.beam(
		model,
		point(cf, 0, wall + rise, -length / 2 - 0.3),
		point(cf, 0, poleTop, -length / 2 - 0.3),
		0.2,
		"beam",
		pole,
		"decor",
		true
	)
	Kit.block(
		model,
		"wool",
		Vector3.new(3, 0.6, 0.06),
		at(cf, 1.6, poleTop - 0.45, -length / 2 - 0.3) * CFrame.Angles(0, 0.12, -0.06),
		RED,
		"decor"
	)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.beam(
				model,
				point(cf, sx * reach, eave, sz * (length / 2 + 0.6)),
				point(cf, sx * (reach + 2), 0, sz * (length / 2 + 2.6)),
				0.07,
				M.Fabric,
				kc.rope,
				"decor"
			)
		end
	end
	-- A trestle table with a map and two stools before the door.
	local desk = at(cf, 0, 0, -length / 2 - 3.6)
	Kit.block(model, "planks", Vector3.new(4, 0.22, 2), at(desk, 0, 2.6, 0), Build.vary(kc.timber, 0.06), "decor")
	for _, tx in { -1.5, 1.5 } do
		Kit.block(model, "beam", Vector3.new(0.25, 2.5, 1.6), at(desk, tx, 1.25, 0), kc.darkTimber, "decor")
	end
	Kit.block(
		model,
		M.Fabric,
		Vector3.new(1.6, 0.04, 1.1),
		at(desk, 0.3, 2.73, 0.1) * CFrame.Angles(0, 0.2, 0),
		rgb(196, 180, 146),
		"decor"
	)
	for _, tx in { -1, 1.2 } do
		Kit.drum(model, "bark", 1.6, 1, at(desk, tx, 0.75, -1.9), Build.vary(kc.bark[1], 0.06), "decor")
	end
end

---------------------------------------------------------------------------
-- Fires, banners and gear.

-- A campfire: a ring of stones round a teepee of charred logs, flames,
-- thin smoke and warm light, two logs to sit on and a stack of firewood.
-- `cooking` adds a tripod with a pot over the fire.
local function campfire(parent: Instance, cf: CFrame, hero: boolean, cooking: boolean)
	local model = Build.model("Campfire", parent)
	if not Kit.asset("Campfire", model, cf, Kit.around(1.6, 0.1)) then
		for i = 0, 7 do
			local a = i * math.pi / 4 + Kit.range(-0.12, 0.12)
			Kit.block(
				model,
				"rubble",
				Vector3.new(Kit.range(0.9, 1.2), Kit.range(0.55, 0.8), Kit.range(0.8, 1)),
				at(cf, math.cos(a) * 1.9, 0.2, math.sin(a) * 1.9) * CFrame.Angles(0, -a, Kit.range(-0.15, 0.15)),
				Build.vary(rgb(80, 78, 74), 0.12),
				"decor"
			)
		end
		Kit.drum(model, M.Slate, 0.16, 3.2, at(cf, 0, 0.05, 0), rgb(46, 44, 42), "decor")
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.4
			Kit.beam(
				model,
				point(cf, math.cos(a) * 1.3, 0.12, math.sin(a) * 1.3),
				point(cf, 0, 1.25, 0),
				0.38,
				"bark",
				rgb(52, 42, 36),
				"decor",
				true
			)
		end
	end
	local embers = Kit.block(
		model,
		M.Neon,
		Vector3.new(1.3, 0.2, 1.3),
		at(cf, 0, 0.22, 0) * CFrame.Angles(0, 0.7, 0),
		kc.ember,
		"decor"
	)
	embers.Name = "Embers"
	Kit.fire(embers, 4.5)
	Kit.smoke(embers, 6, 0.08)
	Kit.light(embers, 18, 1.6, hero)
	for _, a in { 0.5 + Kit.range(-0.2, 0.2), 2.7 + Kit.range(-0.2, 0.2) } do
		local r, half = 3.7, 1.9
		local cx, cz, tx, tz = math.cos(a) * r, math.sin(a) * r, -math.sin(a) * half, math.cos(a) * half
		Kit.beam(
			model,
			point(cf, cx - tx, 0.5, cz - tz),
			point(cf, cx + tx, 0.5, cz + tz),
			1.05,
			"bark",
			Build.vary(Kit.pick(kc.bark), 0.06),
			"decor",
			true
		)
	end
	-- Firewood stacked behind the fire, away from the seats.
	for _, w in { { -0.31, 0.3 }, { 0.31, 0.3 }, { 0, 0.82 } } do
		local wood = at(cf, 0, w[2], 4.4 + w[1])
		Kit.piece(model, "cylinder", "bark", Vector3.new(2.8, 0.6, 0.6), wood, Build.vary(kc.bark[2], 0.08), "decor")
	end
	if cooking then
		local apex = point(cf, 0, 4.4, 0)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3 + 0.3
			Kit.beam(
				model,
				point(cf, math.cos(a) * 2.1, -0.1, math.sin(a) * 2.1),
				apex,
				0.18,
				"beam",
				kc.darkTimber,
				"decor"
			)
		end
		Kit.block(model, "iron", Vector3.new(0.08, 1.9, 0.08), at(cf, 0, 3.45, 0), kc.iron, "decor")
		Kit.drum(model, "iron", 0.9, 1.2, at(cf, 0, 2.05, 0), rgb(40, 38, 38), "decor")
	end
end

-- A war banner on a pole: black cloth with a blood-red border, a swallowtail
-- and a red chevron, hung from a crossbar under a spearhead.
local function warBanner(parent: Instance, cf: CFrame)
	local model = Build.model("WarBanner", parent)
	local height = Kit.around(15, 0.08)
	local pole = Build.vary(kc.darkTimber, 0.06)
	Kit.beam(model, point(cf, 0, -0.6, 0), point(cf, 0, height, 0), 0.36, "beam", pole, "solid", true)
	Kit.block(
		model,
		"steel",
		Vector3.new(0.28, 1.1, 0.28),
		at(cf, 0, height + 0.5, 0) * CFrame.Angles(0, math.pi / 4, 0),
		rgb(120, 120, 124),
		"decor"
	)
	local barY = height - 1.2
	Kit.beam(model, point(cf, -1.9, barY, -0.25), point(cf, 1.9, barY, -0.25), 0.2, "beam", pole, "decor", true)
	-- The cloth hangs from the bar with a little sway; red backing shows as a
	-- border round black panels on both faces.
	local top = at(cf, 0, barY, -0.4)
		* CFrame.Angles(Kit.range(-0.04, 0.04), Kit.range(-0.08, 0.08), Kit.range(-0.03, 0.03))
	local width, length = 3.4, 6.2
	Kit.block(
		model,
		"wool",
		Vector3.new(width + 0.3, length + 0.2, 0.1),
		top * CFrame.new(0, -(length + 0.2) / 2, 0),
		RED,
		"decor"
	)
	for _, face in { -1, 1 } do
		Kit.block(
			model,
			"wool",
			Vector3.new(width, length, 0.04),
			top * CFrame.new(0, -length / 2, face * 0.07),
			BLACK,
			"decor"
		)
	end
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"wool",
			Vector3.new(width * 0.42, 1.5, 0.12),
			top * CFrame.new(side * width * 0.29, -length - 0.7, 0) * CFrame.Angles(0, 0, side * 0.05),
			BLACK,
			"decor"
		)
		Kit.block(
			model,
			"wool",
			Vector3.new(0.4, 2.3, 0.04),
			top * CFrame.new(side * 0.62, -length * 0.48, -0.12) * CFrame.Angles(0, 0, side * 0.62),
			RED,
			"decor"
		)
	end
end

local function weaponRack(parent: Instance, cf: CFrame)
	local model = Build.model("WeaponRack", parent)
	if not Kit.asset("WeaponRack", model, cf, Kit.around(4.5, 0.1), true) then
		local wood = Build.vary(kc.timber, 0.08)
		for _, x in { -2.3, 2.3 } do
			Kit.block(model, "beam", Vector3.new(0.4, 3.6, 0.4), at(cf, x, 1.6, 0), wood)
		end
		Kit.block(model, "beam", Vector3.new(5.2, 0.3, 0.35), at(cf, 0, 3.2, 0), wood, "decor")
		Kit.block(model, "beam", Vector3.new(5.2, 0.3, 0.6), at(cf, 0, 0.3, -0.5), wood, "decor")
		-- Spears leaning on the top rail.
		for i = 0, 3 do
			local x = -1.6 + i * 1.05
			local foot = point(cf, x + Kit.range(-0.15, 0.15), 0.1, -0.9)
			local tip = point(cf, x + Kit.range(-0.2, 0.2), 5.6 + Kit.range(-0.4, 0.5), 0.3)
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
	-- Round shields, painted black and red, leaning on it.
	for i, x in { -1.2, 1.3 } do
		local shield = at(cf, x, 1.05, -1.3) * CFrame.Angles(0.25, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
		Kit.piece(
			model,
			"cylinder",
			"planks",
			Vector3.new(0.15, 2.2, 2.2),
			shield,
			if i == 1 then BLACK else RED,
			"decor"
		)
		Kit.piece(model, "cylinder", "iron", Vector3.new(0.25, 0.55, 0.55), shield, kc.iron, "decor")
	end
end

-- Cut timber stacked three, two, one, a chopping block with an axe in it and
-- split wood about.
local function lumber(parent: Instance, cf: CFrame)
	local model = Build.model("Lumber", parent)
	for level = 0, 2 do
		for i = 0, 2 - level do
			Kit.piece(
				model,
				"cylinder",
				"bark",
				Vector3.new(8 + Kit.range(-0.6, 0.6), 1.3, 1.3),
				at(cf, Kit.range(-0.3, 0.3), 0.6 + level * 1.12, -1.3 + level * 0.65 + i * 1.3),
				Build.vary(Kit.pick(kc.bark), 0.06),
				if level == 0 then "solid" else "decor"
			)
		end
	end
	local block = at(cf, 5.6, 0, 1.2)
	Kit.drum(model, "bark", 1.3, 1.7, at(block, 0, 0.55, 0), Build.vary(kc.bark[1], 0.06), "decor")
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

local function siegeLadder(parent: Instance, cf: CFrame, length: number)
	local wood = Build.vary(kc.timber, 0.08)
	for _, x in { -0.95, 0.95 } do
		Kit.block(parent, "beam", Vector3.new(0.32, 0.32, length), at(cf, x, 0, 0), wood, "decor")
	end
	local rungs = 6
	for i = 0, rungs - 1 do
		local z = -length / 2 + 1 + i * (length - 2) / (rungs - 1)
		Kit.block(parent, "beam", Vector3.new(1.9, 0.22, 0.26), at(cf, 0, 0, z), Build.vary(kc.cutWood, 0.08), "decor")
	end
end

-- Siege ladders stacked for the assault, and a bundle of sharpened stakes.
local function ladders(parent: Instance, cf: CFrame)
	local model = Build.model("SiegeLadders", parent)
	siegeLadder(model, at(cf, -1.2, 0.18, 0), 12)
	siegeLadder(model, at(cf, 1, 0.18, 0.4) * CFrame.Angles(0, 0.06, 0), 12)
	siegeLadder(model, at(cf, -0.1, 0.52, 0.2) * CFrame.Angles(0, -0.1, 0), 12)
	for i = 0, 3 do
		local x = 3.4 + i * 0.6
		Kit.stake(
			model,
			point(cf, x, 0.3, -3),
			point(cf, x + 0.1, 0.3, 3 + (i % 2) * 0.4),
			0.55,
			Build.vary(kc.timber, 0.1),
			"decor"
		)
	end
end

local function crate(parent: Instance, cf: CFrame, size: number)
	if Kit.asset("Crate", parent, cf, size, true) then
		return
	end
	Kit.block(parent, "planks", Vector3.one * size, at(cf, 0, size / 2, 0), Build.vary(kc.timber, 0.1))
	for _, y in { 0.1, size - 0.1 } do
		Kit.block(parent, "beam", Vector3.new(size + 0.08, 0.2, size + 0.08), at(cf, 0, y, 0), kc.darkTimber, "decor")
	end
end

local function barrel(parent: Instance, cf: CFrame, height: number)
	if Kit.asset("Barrel", parent, cf, height, true) then
		return
	end
	local d = height * 0.66
	Kit.drum(parent, "planks", height, d, at(cf, 0, height / 2, 0), Build.vary(kc.timber, 0.1))
	for _, y in { 0.2, 0.8 } do
		Kit.drum(parent, "iron", 0.16, d + 0.06, at(cf, 0, height * y, 0), kc.iron, "decor")
	end
end

local function sacks(parent: Instance, cf: CFrame)
	if Kit.asset("SackPile", parent, cf, Kit.around(1.9, 0.1)) then
		return
	end
	for i, offset in { Vector3.new(0, 0.5, 0), Vector3.new(1.2, 0.45, 0.5), Vector3.new(0.5, 1.3, 0.2) } do
		Kit.block(
			parent,
			"wool",
			Vector3.new(1.5, 1, 1.1),
			at(cf, offset.X, offset.Y, offset.Z) * CFrame.Angles(0, i * 0.9, 0.08 * i),
			Build.vary(rgb(150, 128, 94), 0.08),
			"decor"
		)
	end
end

local function crates(parent: Instance, cf: CFrame)
	local model = Build.model("Crates", parent)
	crate(model, cf, 2.2)
	crate(model, at(cf, 2.4, 0, 0.3) * CFrame.Angles(0, 0.2, 0), 2)
	crate(model, at(cf, 0.15, 2.2, 0.1) * CFrame.Angles(0, -0.15, 0), 1.8)
	crate(model, at(cf, -2.3, 0, 1.2) * CFrame.Angles(0, 0.6, 0), 2.1)
	sacks(model, at(cf, 0.6, 0, -2.4))
end

local function barrels(parent: Instance, cf: CFrame)
	local model = Build.model("Barrels", parent)
	for _, b in { { 0, 0 }, { 2.3, 0.3 }, { 1.1, 2.2 }, { -1.4, 1.9 }, { 3.5, 2.5 } } do
		barrel(model, at(cf, b[1], 0, b[2]) * CFrame.Angles(0, Kit.yaw(), 0), Kit.around(3, 0.1))
	end
end

---------------------------------------------------------------------------
-- The palisade and the camp's edges.

-- A run of pointed stakes along the frame's X, leaning outward (+Z, away from
-- the camp), lashed to a rail on the inside.
local function palisade(parent: Instance, cf: CFrame)
	for i = 0, 6 do
		local x = -4.8 + i * 1.6 + Kit.range(-0.15, 0.15)
		Kit.stake(
			parent,
			point(cf, x, -0.6, -0.4),
			point(cf, x + Kit.range(-0.2, 0.2), 5 + Kit.range(-0.5, 0.9), 1.4 + Kit.range(-0.2, 0.2)),
			0.6,
			Build.vary(kc.timber, 0.12),
			"solid"
		)
	end
	Kit.beam(parent, point(cf, -5.4, 1.3, -0.05), point(cf, 5.4, 1.3, -0.05), 0.35, "beam", kc.darkTimber, "decor")
end

-- Anti-cavalry stakes along the frame's X: a log with crossed, pointed stakes.
local function cheval(parent: Instance, cf: CFrame)
	Kit.beam(
		parent,
		point(cf, -4, 1.3, 0),
		point(cf, 4, 1.3, 0),
		0.9,
		"bark",
		Build.vary(kc.bark[1], 0.08),
		"solid",
		true
	)
	for i = 0, 3 do
		local x = -3 + i * 2
		local wood = Build.vary(kc.timber, 0.1)
		Kit.stake(parent, point(cf, x, -0.1, -1.9), point(cf, x + 0.3, 3.1, 1.9), 0.32, wood, "decor")
		Kit.stake(parent, point(cf, x + 0.3, -0.1, 1.9), point(cf, x, 3.1, -1.9), 0.32, wood, "decor")
	end
end

-- A gap where the palisade is not finished: its stakes lie ready.
local function unfinished(parent: Instance, cf: CFrame)
	for i = 0, 2 do
		local z = -0.6 + i * 0.75
		Kit.stake(
			parent,
			point(cf, -3, 0.3, z),
			point(cf, 3 + i * 0.3, 0.3, z + 0.2),
			0.6,
			Build.vary(kc.timber, 0.1),
			"decor"
		)
	end
end

local function torchPost(parent: Instance, x: number, z: number)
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

---------------------------------------------------------------------------
-- Siege engine and cart.

-- A counterweight catapult aiming along its front (-Z), cocked: the long arm
-- down at the back resting on the frame, the weighted box raised in front.
local function catapult(parent: Instance, cf: CFrame)
	local model = Build.model("Catapult", parent)
	if Kit.asset("Catapult", model, cf, Kit.around(12, 0.08), true) then
		return
	end
	local wood = Build.vary(kc.timber, 0.08)
	local dark = Build.vary(kc.darkTimber, 0.08)
	for _, x in { -2.6, 2.6 } do
		Kit.beam(model, point(cf, x, 1.9, -6), point(cf, x, 1.9, 8.6), 0.8, "beam", wood)
		-- The A-frame that carries the axle.
		Kit.beam(model, point(cf, x, 2.2, -3.2), point(cf, x, 9.4, 0), 0.6, "beam", wood)
		Kit.beam(model, point(cf, x, 2.2, 3.2), point(cf, x, 9.4, 0), 0.6, "beam", wood)
		for _, z in { -4.4, 6.2 } do
			Kit.piece(model, "cylinder", "planks", Vector3.new(0.5, 2.8, 2.8), at(cf, x * 1.29, 1.4, z), dark)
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
	Kit.beam(model, cf * longEnd, cf * shortEnd, 0.7, "beam", dark)
	local box = at(cf, 0, shortEnd.Y - 1.9, shortEnd.Z)
	Kit.block(model, "iron", Vector3.new(0.3, 0.8, 0.3), at(cf, 0, shortEnd.Y - 0.45, shortEnd.Z), kc.iron, "decor")
	Kit.block(model, "planks", Vector3.new(2.6, 2.4, 2.2), box, dark)
	for _, y in { -0.7, 0.7 } do
		Kit.block(model, "iron", Vector3.new(2.66, 0.25, 2.26), at(box, 0, y, 0), kc.iron, "decor")
	end
	-- The sling hangs from the long end to its pouch on the ground.
	Kit.beam(model, cf * longEnd, point(cf, 0, 0.4, 5.6), 0.08, M.Fabric, kc.rope, "decor")
	Kit.block(model, "leather", Vector3.new(0.9, 0.4, 0.8), at(cf, 0, 0.2, 5.4), rgb(84, 62, 44), "decor")
	for _, s in { { 4.6, 0.7, -2 }, { 5.7, 0.7, -1.4 }, { 5.1, 1.7, -1.7 } } do
		Kit.piece(
			model,
			"ball",
			"rubble",
			Vector3.one * 1.5,
			at(cf, s[1], s[2], s[3]),
			Build.vary(kc.rock, 0.08),
			"decor"
		)
	end
end

-- A supply cart: a planked bed on two wheels, shafts on the ground, loaded
-- with barrels and sacks.
local function supplyCart(parent: Instance, cf: CFrame)
	local model = Build.model("SupplyCart", parent)
	if Kit.asset("HandCart", model, cf, Kit.around(3.6, 0.08), true) then
		barrel(model, at(cf, 3.4, 0, 1), 3)
		return
	end
	local wood = Build.vary(kc.timber, 0.08)
	local dark = Build.vary(kc.darkTimber, 0.08)
	local bed = at(cf, 0, 2.3, 0)
	Kit.block(model, "planks", Vector3.new(3.6, 0.3, 6), bed, wood)
	for _, x in { -1, 1 } do
		Kit.block(model, "planks", Vector3.new(0.25, 1.1, 6), at(bed, x * 1.8, 0.7, 0), wood, "decor")
		local wheel = at(cf, x * 2.2, 1.9, 0.6)
		Kit.piece(model, "cylinder", "planks", Vector3.new(0.35, 3.8, 3.8), wheel, dark)
		Kit.piece(model, "cylinder", "iron", Vector3.new(0.3, 3.9, 3.9), wheel, kc.iron, "decor")
		Kit.beam(model, point(bed, x * 1.1, -0.1, -2.9), point(cf, x * 0.9, 0.25, -7.4), 0.3, "beam", wood, "decor")
	end
	Kit.piece(model, "cylinder", "beam", Vector3.new(4.8, 0.35, 0.35), at(cf, 0, 1.9, 0.6), dark, "decor")
	Kit.drum(model, "planks", 2.2, 1.6, at(bed, -0.8, 1.25, 1.6), Build.vary(kc.timber, 0.1), "decor")
	Kit.drum(model, "planks", 2.2, 1.6, at(bed, 0.85, 1.25, 1.2), Build.vary(kc.timber, 0.1), "decor")
	sacks(model, at(bed, -0.6, 0.15, -1.4))
	-- A canvas thrown over part of the load.
	Kit.block(
		model,
		"wool",
		Vector3.new(3.4, 0.12, 2.4),
		at(bed, 0.2, 1.3, -1.2) * CFrame.Angles(0.12, 0.1, 0.18),
		Build.vary(CANVAS[2], 0.05),
		"decor"
	)
end

---------------------------------------------------------------------------

-- True if a piece of this footprint at (x, z) is inside the camp's flat
-- circle, outside its spawn circle and off every road.
local function campClear(centre: MapLayout.Point, x: number, z: number, footprint: number): boolean
	local dx, dz = x - centre.x, z - centre.z
	local d = math.sqrt(dx * dx + dz * dz)
	return d > WorldPlan.SPAWN_CLEAR_RADIUS + footprint
		and d < WorldPlan.CAMP_RADIUS - footprint
		and WorldPlan.distanceToRoads(x, z) > WorldPlan.ROAD_HALF_WIDTH + footprint
end

function OutsideCamp.build(map: Instance, name: "west" | "east")
	local model = Build.model(if name == "west" then "CampWest" else "CampEast", map)
	local centre = if name == "west" then MapLayout.ENEMY_SPAWNS.west else MapLayout.ENEMY_SPAWNS.east
	local route = if name == "west" then MapLayout.ROUTES.west else MapLayout.ROUTES.east
	local road = math.atan2(route[2].z - centre.z, route[2].x - centre.x)
	local function spotAt(angleDegrees: number, radius: number): (number, number)
		local a = road + math.rad(angleDegrees)
		return centre.x + math.cos(a) * radius, centre.z + math.sin(a) * radius
	end

	local tents, fires = 0, 0
	local palisadeModel = Build.model("Palisade", model)
	for _, spot in WorldPlan.campProps(name) do
		local cf = CFrame.new(spot.x, Ground.heightAt(spot.x, spot.z), spot.z) * CFrame.Angles(0, spot.yaw, 0)
		if spot.kind == "tent" then
			tents += 1
			if tents == MARQUEE_TENT then
				marquee(model, cf)
			else
				local tent = Build.model("Tent", model)
				if not Kit.asset("Tent", tent, cf, Kit.around(7.5, 0.15), true) then
					ridgeTent(tent, cf, Kit.range(0.85, 1.15))
				end
			end
		elseif spot.kind == "campfire" then
			fires += 1
			campfire(model, cf, fires <= 2, fires == 1)
		elseif spot.kind == "banner" then
			warBanner(model, cf)
		elseif spot.kind == "weaponRack" then
			weaponRack(model, cf)
		elseif spot.kind == "lumber" then
			lumber(model, cf)
		elseif spot.kind == "ladders" then
			ladders(model, cf)
		elseif spot.kind == "crates" then
			crates(model, cf)
		elseif spot.kind == "barrels" then
			barrels(model, cf)
		elseif spot.kind == "stakes" then
			local roll = Kit.random:NextNumber()
			if roll < 0.1 then
				unfinished(palisadeModel, cf)
			elseif roll < 0.2 then
				cheval(palisadeModel, cf)
			else
				palisade(palisadeModel, cf)
			end
		end
	end

	-- The catapult faces the castle; the cart stands along the ring.
	local x, z = spotAt(CATAPULT.angle, CATAPULT.radius)
	if campClear(centre, x, z, CATAPULT.footprint) then
		local yaw = Kit.faceYaw(x, z, MapLayout.GATE_FRONT.x, MapLayout.GATE_FRONT.z)
		catapult(model, CFrame.new(x, Ground.heightAt(x, z), z) * CFrame.Angles(0, yaw, 0))
	end
	x, z = spotAt(CART.angle, CART.radius)
	if campClear(centre, x, z, CART.footprint) then
		local yaw = Kit.faceYaw(x, z, centre.x, centre.z) + math.pi / 2
		supplyCart(model, CFrame.new(x, Ground.heightAt(x, z), z) * CFrame.Angles(0, yaw, 0))
	end
	-- Torches either side of the way in through the palisade.
	for _, side in { -1, 1 } do
		local tx, tz = spotAt(side * TORCH_ANGLE, TORCH_RADIUS)
		torchPost(model, tx, tz)
	end
end

return OutsideCamp
