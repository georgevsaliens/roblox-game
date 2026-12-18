--!strict
-- The everyday life of a war camp: cooking fires (a spit roast, a cauldron,
-- a pot), stacked firewood, a smithy under a lean-to, a horse line, a latrine
-- screen, a laundry line, a hide-drying rack, a pile of plunder and carts
-- under tarps. Each builder takes a ground frame whose front is -Z; nothing
-- here is solid, so invaders and knights walk through it.

local Build = require(script.Parent.Build)
local CampKit = require(script.Parent.OutsideCampKit)
local Kit = require(script.Parent.OutsideKit)

local Life = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors
local cc = CampKit.colors
local at, point, vary = CampKit.at, CampKit.point, CampKit.vary

---------------------------------------------------------------------------
-- Fires.

export type FireOptions = { cook: string?, hero: boolean?, column: boolean? }

-- A campfire: a ring of stones round charred logs (the place's Campfire
-- model if it has one), glowing embers, flames, smoke and warm light, logs
-- to sit on and firewood stacked behind (+Z). `cook` is "spit" (a roast on
-- forked uprights), "cauldron" (a pot on a tripod) or "pot" (a kettle at the
-- edge). `hero` gives its light shadows; `column` sends a tall, faint column
-- of smoke up that reads from the castle walls.
function Life.campfire(parent: Instance, cf: CFrame, options: FireOptions)
	local model = Build.model("Campfire", parent)
	if not Kit.asset("Campfire", model, cf, CampKit.around(1.6, 0.1)) then
		for i = 0, 7 do
			local a = i * math.pi / 4 + CampKit.range(-0.12, 0.12)
			Kit.block(
				model,
				"rubble",
				Vector3.new(CampKit.range(0.9, 1.2), CampKit.range(0.55, 0.8), CampKit.range(0.8, 1)),
				at(cf, math.cos(a) * 1.9, 0.2, math.sin(a) * 1.9) * CFrame.Angles(0, -a, CampKit.range(-0.15, 0.15)),
				vary(rgb(80, 78, 74), 0.12),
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
	Kit.light(embers, 18, 1.6, options.hero == true)
	if options.column then
		local smoke = Instance.new("Smoke")
		smoke.Size = 9
		smoke.Opacity = 0.13
		smoke.RiseVelocity = 16
		smoke.Color = kc.smoke
		smoke.Parent = embers
	else
		Kit.smoke(embers, 5, 0.07)
	end
	-- Two logs to sit on, either side.
	for _, a in { 0.5 + CampKit.range(-0.2, 0.2), 2.7 + CampKit.range(-0.2, 0.2) } do
		local r, half = 3.7, 1.9
		local cx, cz, tx, tz = math.cos(a) * r, math.sin(a) * r, -math.sin(a) * half, math.cos(a) * half
		Kit.beam(
			model,
			point(cf, cx - tx, 0.5, cz - tz),
			point(cf, cx + tx, 0.5, cz + tz),
			1.05,
			"bark",
			vary(CampKit.pick(kc.bark), 0.06),
			"shade",
			true
		)
	end
	-- Two three-legged stools on the near side.
	for _, a in { 4 + CampKit.range(-0.15, 0.15), 5.35 + CampKit.range(-0.15, 0.15) } do
		local stool = at(cf, math.cos(a) * 3.5, 0, math.sin(a) * 3.5) * CFrame.Angles(0, CampKit.range(0, 2), 0)
		local wood = vary(kc.timber, 0.08)
		Kit.drum(model, "planks", 0.22, 1.2, at(stool, 0, 1.45, 0), wood, "decor")
		for k = 0, 2 do
			local b = k * math.pi * 2 / 3
			Kit.beam(
				model,
				point(stool, math.cos(b) * 0.3, 1.4, math.sin(b) * 0.3),
				point(stool, math.cos(b) * 0.6, 0, math.sin(b) * 0.6),
				0.14,
				"beam",
				wood,
				"decor"
			)
		end
	end
	-- Firewood stacked behind the fire, away from the seats.
	for _, w in { { -0.31, 0.3 }, { 0.31, 0.3 }, { 0, 0.82 } } do
		local wood = at(cf, 0, w[2], 4.4 + w[1])
		Kit.piece(model, "cylinder", "bark", Vector3.new(2.8, 0.6, 0.6), wood, vary(kc.bark[2], 0.08), "decor")
	end
	if options.cook == "spit" then
		-- Forked uprights either side, an iron spit with a crank, and a roast.
		for _, side in { -1, 1 } do
			local x = side * 2.75
			Kit.beam(model, point(cf, x, -0.3, 0), point(cf, x, 2.2, 0), 0.28, "beam", kc.darkTimber, "decor")
			for _, lean in { -1, 1 } do
				Kit.beam(
					model,
					point(cf, x, 2.1, 0),
					point(cf, x, 2.75, lean * 0.32),
					0.16,
					"beam",
					kc.darkTimber,
					"decor"
				)
			end
		end
		Kit.beam(model, point(cf, -3.25, 2.4, 0), point(cf, 3.25, 2.4, 0), 0.12, "iron", kc.iron, "decor", true)
		Kit.beam(model, point(cf, 3.25, 2.4, 0), point(cf, 3.25, 1.75, 0.15), 0.1, "iron", kc.iron, "decor")
		local roast = at(cf, 0, 2.4, 0)
		Kit.piece(model, "cylinder", "leather", Vector3.new(2.2, 1.05, 1.05), roast, cc.roast, "decor")
		Kit.piece(
			model,
			"ball",
			"leather",
			Vector3.one * 0.8,
			roast * CFrame.new(-1.3, 0.05, 0),
			vary(cc.roast, 0.05),
			"decor"
		)
		for _, leg in { { -0.7, -0.3 }, { -0.7, 0.3 }, { 0.75, -0.3 }, { 0.75, 0.3 } } do
			Kit.beam(
				model,
				roast * Vector3.new(leg[1], -0.3, leg[2]),
				roast * Vector3.new(leg[1] + (if leg[1] < 0 then -0.35 else 0.35), -0.75, leg[2] * 1.3),
				0.22,
				"leather",
				vary(cc.roast, 0.05),
				"decor",
				true
			)
		end
	elseif options.cook == "cauldron" then
		local apex = point(cf, 0, 4.6, 0)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3 + 0.3
			Kit.beam(
				model,
				point(cf, math.cos(a) * 2.2, -0.1, math.sin(a) * 2.2),
				apex,
				0.2,
				"beam",
				kc.darkTimber,
				"decor"
			)
		end
		Kit.block(model, "iron", Vector3.new(0.08, 1.7, 0.08), at(cf, 0, 3.7, 0), kc.iron, "decor")
		local pot = rgb(38, 36, 36)
		Kit.drum(model, "iron", 1, 1.7, at(cf, 0, 2.3, 0), pot, "decor")
		Kit.piece(model, "ball", "iron", Vector3.one * 1.7, at(cf, 0, 1.95, 0), pot, "decor")
		Kit.drum(model, "iron", 0.12, 1.86, at(cf, 0, 2.8, 0), kc.iron, "decor")
		Kit.drum(model, M.SmoothPlastic, 0.04, 1.5, at(cf, 0, 2.81, 0), rgb(92, 70, 44), "decor")
		Kit.beam(model, point(cf, 0.3, 2.6, 0.1), point(cf, 1.3, 3.6, 0.5), 0.1, M.Wood, kc.cutWood, "decor")
	elseif options.cook == "pot" then
		local kettle = at(cf, 1.7, 0, -1.1)
		Kit.block(model, "rubble", Vector3.new(1.1, 0.35, 1.1), at(kettle, 0, 0.17, 0), rgb(70, 68, 64), "decor")
		Kit.drum(model, "iron", 0.7, 0.8, at(kettle, 0, 0.7, 0), rgb(40, 38, 38), "decor")
		Kit.beam(model, point(kettle, -0.38, 1.05, 0), point(kettle, 0.38, 1.05, 0), 0.06, "iron", kc.iron, "decor")
	end
end

-- Split logs stacked between two pairs of stakes, three courses high.
function Life.firewood(parent: Instance, cf: CFrame)
	local model = Build.model("Firewood", parent)
	for course = 0, 2 do
		local count = 5 - course
		for i = 0, count - 1 do
			local x = (i - (count - 1) / 2) * 0.62
			Kit.piece(
				model,
				"cylinder",
				"bark",
				Vector3.new(CampKit.range(1.8, 2.1), 0.58, 0.58),
				at(cf, x, 0.3 + course * 0.52, CampKit.range(-0.12, 0.12)) * CFrame.Angles(0, math.pi / 2, 0),
				vary(CampKit.pick(kc.bark), 0.08),
				"decor"
			)
		end
	end
	for _, side in { -1, 1 } do
		for _, z in { -0.6, 0.6 } do
			Kit.beam(
				model,
				point(cf, side * 1.75, -0.2, z),
				point(cf, side * 1.8, 1.9, z),
				0.16,
				"beam",
				kc.timber,
				"decor"
			)
		end
	end
	-- A chopping block with an axe in it.
	local block = at(cf, 0.8, 0, -1.8)
	Kit.drum(model, "bark", 0.9, 1.1, at(block, 0, 0.45, 0), vary(kc.bark[1], 0.06), "decor")
	Kit.beam(model, point(block, 0.05, 0.85, 0), point(block, 0.5, 2.1, 0.4), 0.12, M.Wood, rgb(110, 86, 60), "decor")
	Kit.block(
		model,
		"iron",
		Vector3.new(0.1, 0.45, 0.7),
		at(block, 0.05, 0.98, 0.05) * CFrame.Angles(0, 0.7, 0),
		kc.iron,
		"decor"
	)
end

---------------------------------------------------------------------------
-- The smithy.

local function anvil(parent: Instance, cf: CFrame)
	if Kit.asset("Anvil", parent, cf, 3) then
		return
	end
	Kit.drum(parent, "bark", 2, 1.2, at(cf, 0, 1, 0), vary(kc.bark[1], 0.05), "shade")
	Kit.block(parent, "iron", Vector3.new(0.8, 0.5, 1), at(cf, 0, 2.25, 0), kc.iron, "decor")
	Kit.block(parent, "steel", Vector3.new(1, 0.7, 2.1), at(cf, 0, 2.85, -0.15), rgb(90, 90, 94), "decor")
	Kit.piece(
		parent,
		"wedge",
		"steel",
		Vector3.new(1, 0.7, 1),
		at(cf, 0, 2.85, -1.7) * CFrame.Angles(0, math.pi, 0),
		rgb(90, 90, 94),
		"decor"
	)
	Kit.beam(parent, point(cf, 0.3, 3.25, -0.4), point(cf, 0.3, 3.3, 0.6), 0.2, M.Wood, rgb(110, 86, 60), "decor")
	Kit.block(parent, "iron", Vector3.new(0.4, 0.4, 0.7), at(cf, 0.3, 3.3, 0.75), kc.iron, "decor")
end

-- A grindstone turning in a low timber frame, its crank to the right (+X).
function Life.grindstone(parent: Instance, cf: CFrame)
	local dark = vary(kc.darkTimber, 0.06)
	Kit.block(parent, "beam", Vector3.new(2.2, 0.3, 1.2), at(cf, 0, 0.15, 0), dark, "decor")
	for _, x in { -0.55, 0.55 } do
		Kit.block(parent, "beam", Vector3.new(0.25, 2, 0.25), at(cf, x, 1.2, 0), dark, "decor")
	end
	Kit.piece(parent, "cylinder", M.Sandstone, Vector3.new(0.45, 2, 2), at(cf, 0, 1.6, 0), rgb(148, 140, 126), "decor")
	Kit.piece(parent, "cylinder", "iron", Vector3.new(1.6, 0.18, 0.18), at(cf, 0, 1.6, 0), kc.iron, "decor")
	Kit.block(parent, "iron", Vector3.new(0.12, 0.7, 0.12), at(cf, 0.9, 1.35, 0), kc.iron, "decor")
end

-- A smithy under a lean-to roof open to the front: a stone forge with
-- glowing coals and a chimney, bellows, an anvil, a quench barrel, a
-- grindstone, tools hung on the back wall, iron stock and charcoal.
function Life.smithy(parent: Instance, cf: CFrame)
	local model = Build.model("Smithy", parent)
	local dark = vary(kc.darkTimber, 0.06)
	for _, sx in { -1, 1 } do
		Kit.beam(model, point(cf, sx * 4.5, -0.3, 3.4), point(cf, sx * 4.5, 6.95, 3.4), 0.45, "beam", dark, "shade")
		Kit.beam(model, point(cf, sx * 4.5, -0.3, -3.4), point(cf, sx * 4.5, 5.35, -3.4), 0.45, "beam", dark, "shade")
	end
	Kit.beam(model, point(cf, -4.9, 6.75, 3.4), point(cf, 4.9, 6.75, 3.4), 0.4, "beam", dark, "shade")
	Kit.beam(model, point(cf, -4.9, 5.15, -3.4), point(cf, 4.9, 5.15, -3.4), 0.4, "beam", dark, "shade")
	-- The roof rests on the two top beams and overhangs front and back.
	CampKit.panel(
		model,
		point(cf, -5.2, 7.22, 4),
		point(cf, 5.2, 7.22, 4),
		point(cf, -5.2, 5.29, -4.2),
		point(cf, 5.2, 5.29, -4.2),
		0.25,
		"planks",
		vary(kc.darkTimber, 0.05),
		"shade",
		cf.UpVector
	)
	Kit.block(model, "planks", Vector3.new(9.4, 5.6, 0.2), at(cf, 0, 2.8, 3.75), vary(kc.timber, 0.06), "shade")
	-- Soot-blackened ground round the forge.
	CampKit.flat(model, M.Ground, cc.soot, at(cf, -1.4, 0, 1.2) * CFrame.Angles(0, 0.3, 0), 5, 3.6, 0.12)

	-- The forge: a stone hearth, its coal bed, a chimney through the roof.
	local stone = vary(rgb(96, 92, 86), 0.06)
	Kit.block(model, "rubble", Vector3.new(3.2, 2.4, 2.4), at(cf, -2.4, 1.2, 2.2), stone, "shade")
	Kit.block(model, "rubble", Vector3.new(1.6, 6.2, 1.4), at(cf, -2.4, 5.5, 2.75), vary(stone, 0.05), "shade")
	local cap =
		Kit.block(model, "rubble", Vector3.new(2, 0.3, 1.8), at(cf, -2.4, 8.75, 2.75), vary(stone, 0.05), "decor")
	Kit.smoke(cap, 2.5, 0.12)
	local coals = Kit.block(model, M.Neon, Vector3.new(2.2, 0.12, 1.3), at(cf, -2.4, 2.43, 1.45), kc.ember, "decor")
	coals.Name = "ForgeCoals"
	Kit.fire(coals, 1.2)
	Kit.light(coals, 14, 1.5)
	-- Bellows on a stand beside the hearth, their nozzle in its side.
	Kit.block(model, "planks", Vector3.new(0.8, 1.4, 1.2), at(cf, 0.1, 0.7, 2.3), vary(kc.timber, 0.08), "decor")
	Kit.piece(
		model,
		"wedge",
		"leather",
		Vector3.new(0.9, 0.6, 1.8),
		at(cf, 0.1, 1.7, 2.3) * CFrame.Angles(0, math.pi / 2, 0),
		rgb(80, 58, 42),
		"decor"
	)
	Kit.beam(model, point(cf, -0.75, 1.55, 2.3), point(cf, -1.15, 1.55, 2.3), 0.16, "iron", kc.iron, "decor", true)
	Kit.beam(model, point(cf, 0.9, 2.0, 2.3), point(cf, 1.5, 2.9, 2.3), 0.12, M.Wood, kc.cutWood, "decor")

	anvil(model, at(cf, 1.6, 0, -0.6) * CFrame.Angles(0, 0.3, 0))
	CampKit.barrel(model, at(cf, 3.5, 0, 1.9), 2.6, true)
	Life.grindstone(model, at(cf, 3.3, 0, -2.6))
	-- Tongs and a hammer hung on the back wall; iron bars and charcoal.
	for i, x in { 1.6, 2.1 } do
		Kit.block(
			model,
			"iron",
			Vector3.new(0.08, 1.8, 0.06),
			at(cf, x, 3.4, 3.6) * CFrame.Angles(0, 0, (i - 1.5) * 0.25),
			kc.iron,
			"decor"
		)
	end
	Kit.block(model, M.Wood, Vector3.new(0.14, 1.6, 0.1), at(cf, 3.2, 3.3, 3.6), rgb(110, 86, 60), "decor")
	Kit.block(model, "iron", Vector3.new(0.6, 0.3, 0.3), at(cf, 3.2, 4.1, 3.55), kc.iron, "decor")
	for i = 0, 2 do
		Kit.block(
			model,
			"iron",
			Vector3.new(2.4, 0.16, 0.16),
			at(cf, -0.4 + i * 0.05, 0.08 + (if i == 2 then 0.16 else 0), -2.4 + i * 0.22) * CFrame.Angles(0, 0.1 * i, 0),
			rgb(52, 48, 46),
			"decor"
		)
	end
	Kit.drum(model, "thatch", 1, 1.2, at(cf, -3.6, 0.5, -1.8), rgb(110, 88, 60), "decor")
	Kit.drum(model, M.Slate, 0.16, 1.1, at(cf, -3.6, 1.04, -1.8), rgb(30, 28, 28), "decor")
end

---------------------------------------------------------------------------
-- Horses, latrine, laundry, hides and plunder.

local function hayBale(parent: Instance, cf: CFrame)
	if Kit.asset("HayBale", parent, cf, 1.8) then
		return
	end
	Kit.block(parent, "thatch", Vector3.new(3.6, 1.8, 2.2), at(cf, 0, 0.9, 0), vary(cc.hay, 0.06), "shade")
	for _, x in { -0.9, 0.9 } do
		Kit.block(parent, M.Fabric, Vector3.new(0.1, 1.84, 2.24), at(cf, x, 0.9, 0), kc.rope, "decor")
	end
end

-- A horse line along its X: a log rail on posts with tether ropes and two
-- saddles over it, a hay trough and buckets on the horses' side (-Z), loose
-- hay, a water tub at the end and hay bales stacked behind (+Z).
function Life.horseLine(parent: Instance, cf: CFrame)
	local model = Build.model("HorseLine", parent)
	for _, x in { -7, 0, 7 } do
		Kit.beam(model, point(cf, x, -0.4, 0), point(cf, x, 3.8, 0), 0.5, "bark", vary(kc.bark[1], 0.06), "shade", true)
	end
	Kit.beam(model, point(cf, -7.4, 3.3, 0), point(cf, 7.4, 3.3, 0), 0.35, "beam", vary(kc.timber, 0.06), "shade", true)
	for _, x in { -5.2, -2.1, 2.3, 5 } do
		Kit.beam(model, point(cf, x, 3.25, 0), point(cf, x + 0.1, 1.9, -0.25), 0.08, M.Fabric, kc.rope, "decor")
	end
	-- Saddles over the rail, each on a blanket hanging down both sides.
	for _, x in { -3.6, 3.9 } do
		local blanket = vary(CampKit.pick({ cc.red, rgb(96, 84, 70), rgb(70, 64, 58) }), 0.06)
		for _, side in { -1, 1 } do
			local tilt = 0.42
			Kit.block(
				model,
				"wool",
				Vector3.new(1.4, 1.4, 0.06),
				at(cf, x, 3.5 - 0.7 * math.cos(tilt), side * (0.2 + 0.7 * math.sin(tilt)))
					* CFrame.Angles(-side * tilt, 0, 0),
				blanket,
				"decor"
			)
		end
		Kit.block(model, "leather", Vector3.new(1, 0.45, 1.1), at(cf, x, 3.72, 0), rgb(84, 60, 42), "decor")
	end
	-- The trough, filled with hay, on two trestles.
	Kit.block(model, "planks", Vector3.new(10, 0.7, 1.1), at(cf, 0, 1.0, -1.4), vary(kc.timber, 0.08), "shade")
	Kit.block(model, "thatch", Vector3.new(9.6, 0.12, 0.8), at(cf, 0, 1.38, -1.4), vary(cc.hay, 0.06), "decor")
	for _, x in { -4.3, 4.3 } do
		Kit.block(model, "beam", Vector3.new(0.3, 0.65, 1), at(cf, x, 0.32, -1.4), kc.darkTimber, "decor")
	end
	for _, spot in { { -6, -2.6 }, { 1.2, -2.8 }, { 5.6, -2.5 } } do
		CampKit.bucket(model, at(cf, spot[1], 0, spot[2]))
	end
	for _, heap in { { -3.8, -3.4, 0.4 }, { 3, -3.8, -0.3 } } do
		Kit.block(
			model,
			"thatch",
			Vector3.new(2.4, 0.4, 1.6),
			at(cf, heap[1], 0.12, heap[2]) * CFrame.Angles(0, heap[3], 0.05),
			vary(cc.hay, 0.08),
			"decor"
		)
	end
	-- A water tub (a sawn-off barrel) at the end.
	local tub = at(cf, -8.8, 0, -0.6)
	Kit.drum(model, "planks", 1.1, 2.4, at(tub, 0, 0.55, 0), vary(CampKit.pick(cc.barrel), 0.08), "shade")
	Kit.drum(model, "iron", 0.12, 2.46, at(tub, 0, 0.85, 0), cc.hoop, "decor")
	local water = Kit.drum(model, M.SmoothPlastic, 0.04, 2.2, at(tub, 0, 1.11, 0), cc.water, "decor")
	water.Reflectance = 0.18
	-- Hay bales behind the rail, one stacked.
	hayBale(model, at(cf, 2.6, 0, 1.9))
	hayBale(model, at(cf, 6.4, 0, 1.9) * CFrame.Angles(0, 0.06, 0))
	hayBale(model, at(cf, 4.5, 1.8, 1.9) * CFrame.Angles(0, -0.1, 0))
end

-- A reed screen round three sides of a pit with a log seat, open to the
-- front, and a heap of earth with a shovel stuck in it.
function Life.latrine(parent: Instance, cf: CFrame)
	local model = Build.model("Latrine", parent)
	local reed = vary(rgb(150, 128, 86), 0.06)
	Kit.block(
		model,
		"thatch",
		Vector3.new(4.8, 4.2, 0.25),
		at(cf, 0, 2, 1.9) * CFrame.Angles(0.03, 0, 0),
		reed,
		"shade"
	)
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"thatch",
			Vector3.new(0.25, 4, 3.6),
			at(cf, side * 2.4, 1.95, 0.1) * CFrame.Angles(0, 0, side * 0.03),
			vary(reed, 0.04),
			"shade"
		)
		for _, z in { -1.7, 1.9 } do
			Kit.beam(
				model,
				point(cf, side * 2.45, -0.3, z),
				point(cf, side * 2.5, 4.4, z),
				0.3,
				"bark",
				kc.bark[2],
				"decor",
				true
			)
		end
	end
	CampKit.flat(model, M.Mud, rgb(40, 34, 28), at(cf, 0, 0, 0.9), 3.2, 1.2, 0.1)
	Kit.beam(model, point(cf, -1.9, 1.3, 0.9), point(cf, 1.9, 1.3, 0.9), 0.5, "bark", kc.bark[1], "decor", true)
	for _, x in { -1.6, 1.6 } do
		Kit.beam(model, point(cf, x, -0.2, 0.9), point(cf, x, 1.15, 0.9), 0.25, "bark", kc.bark[3], "decor")
	end
	Kit.block(
		model,
		"dirt",
		Vector3.new(1.8, 0.8, 1.4),
		at(cf, 3.4, 0.2, -0.6) * CFrame.Angles(0.1, 0.5, -0.12),
		vary(kc.dirt, 0.06),
		"decor"
	)
	Kit.beam(model, point(cf, 3.4, 0.5, -0.6), point(cf, 3.65, 3.3, -0.35), 0.12, M.Wood, rgb(110, 86, 60), "decor")
	Kit.block(
		model,
		"iron",
		Vector3.new(0.5, 0.6, 0.06),
		at(cf, 3.38, 0.45, -0.62) * CFrame.Angles(0, 0.4, 0),
		kc.iron,
		"decor"
	)
end

-- Washing hung on a sagging line between two posts along its X.
function Life.laundry(parent: Instance, cf: CFrame)
	local model = Build.model("Laundry", parent)
	for _, x in { -3.6, 3.6 } do
		Kit.beam(model, point(cf, x, -0.3, 0), point(cf, x * 1.02, 4.6, 0.1), 0.3, "bark", kc.bark[2], "decor", true)
	end
	local function lineY(x: number): number
		return 3.9 + 0.4 * math.abs(x) / 3.6
	end
	Kit.beam(model, point(cf, -3.6, 4.3, 0), point(cf, 0, 3.9, 0), 0.06, M.Fabric, kc.rope, "decor")
	Kit.beam(model, point(cf, 0, 3.9, 0), point(cf, 3.6, 4.3, 0), 0.06, M.Fabric, kc.rope, "decor")
	local clothes = {
		{ x = -2.5, w = 1.3, h = 1.6, color = cc.canvas[1] },
		{ x = -1, w = 1, h = 1.4, color = rgb(104, 96, 84) },
		{ x = 0.5, w = 1.2, h = 2, color = cc.black },
		{ x = 2.3, w = 1.8, h = 1.4, color = cc.canvas[6] },
	}
	for _, cloth in clothes do
		Kit.block(
			model,
			"wool",
			Vector3.new(cloth.w, cloth.h, 0.06),
			at(cf, cloth.x, lineY(cloth.x) - cloth.h / 2, 0)
				* CFrame.Angles(CampKit.range(-0.08, 0.08), CampKit.range(-0.2, 0.2), CampKit.range(-0.05, 0.05)),
			vary(cloth.color, 0.05),
			"decor"
		)
	end
	-- A red cross-band on the black tabard.
	Kit.block(model, "wool", Vector3.new(0.3, 1.8, 0.07), at(cf, 0.5, lineY(0.5) - 1, -0.01), cc.red, "decor")
end

-- Two hides laced into a frame along its X, and a third pegged out on the
-- ground in front of it (-Z).
function Life.hideRack(parent: Instance, cf: CFrame)
	local model = Build.model("HideRack", parent)
	for _, x in { -2, 2 } do
		Kit.beam(model, point(cf, x, -0.3, 0), point(cf, x, 4.2, 0), 0.3, "bark", kc.bark[1], "decor", true)
	end
	for _, y in { 0.8, 3.9 } do
		Kit.beam(model, point(cf, -2.3, y, 0), point(cf, 2.3, y, 0), 0.25, "bark", kc.bark[3], "decor", true)
	end
	for i, x in { -0.95, 0.95 } do
		Kit.block(
			model,
			"leather",
			Vector3.new(1.5, 2.6, 0.06),
			at(cf, x, 2.35, (i - 1.5) * 0.04) * CFrame.Angles(0, 0, (i - 1.5) * 0.12),
			vary(CampKit.pick(cc.hide), 0.06),
			"decor"
		)
	end
	Kit.block(
		model,
		"leather",
		Vector3.new(2.2, 0.05, 1.8),
		at(cf, 0.4, 0.04, -2.2) * CFrame.Angles(0, 0.4, 0),
		vary(CampKit.pick(cc.hide), 0.06),
		"decor"
	)
end

-- Plunder heaped by the commander's tent: an open chest of coin, a closed
-- one, sacks, shields, helmets, plate, goblets, a candlestick, a rolled
-- carpet, swords and a mail shirt.
function Life.loot(parent: Instance, cf: CFrame)
	local model = Build.model("Loot", parent)
	local wood = vary(kc.darkTimber, 0.06)
	local chest = at(cf, -1.6, 0, 0.6) * CFrame.Angles(0, 0.2, 0)
	Kit.block(model, "planks", Vector3.new(2.2, 1.2, 1.4), at(chest, 0, 0.6, 0), wood, "shade")
	for _, x in { -0.7, 0.7 } do
		Kit.block(model, "iron", Vector3.new(0.12, 1.24, 1.44), at(chest, x, 0.6, 0), kc.iron, "decor")
	end
	-- The lid, opened back past upright on its hinge along the back edge.
	local open = math.rad(100)
	Kit.block(
		model,
		"planks",
		Vector3.new(2.2, 0.25, 1.4),
		at(
			chest,
			0,
			1.2 + 0.125 * math.cos(open) + 0.7 * math.sin(open),
			0.7 + 0.125 * math.sin(open) - 0.7 * math.cos(open)
		) * CFrame.Angles(open, 0, 0),
		wood,
		"decor"
	)
	Kit.block(model, "steel", Vector3.new(2, 0.1, 1.2), at(chest, 0, 1.16, 0), cc.gold, "decor")
	for i = 0, 2 do
		Kit.block(
			model,
			"steel",
			Vector3.new(0.3, 0.06, 0.3),
			at(chest, -0.5 + i * 0.45, 1.24, -0.2 + i * 0.15) * CFrame.Angles(0.1 * i, i, 0.15),
			cc.gold,
			"decor"
		)
	end
	-- The closed chest has an arched lid.
	local small = at(cf, 1.3, 0, 1.4) * CFrame.Angles(0, -0.3, 0)
	Kit.block(model, "planks", Vector3.new(1.8, 0.9, 1.1), at(small, 0, 0.45, 0), vary(wood, 0.05), "shade")
	Kit.piece(model, "cylinder", "planks", Vector3.new(1.8, 1.1, 1.1), at(small, 0, 0.9, 0), vary(wood, 0.05), "decor")
	Kit.piece(model, "cylinder", "iron", Vector3.new(0.12, 1.16, 1.16), at(small, 0, 0.9, 0), kc.iron, "decor")
	CampKit.sacks(model, at(cf, 0.2, 0, -1.6) * CFrame.Angles(0, 0.8, 0))
	-- Shields dumped flat, helmets, plate and goblets.
	for i = 0, 1 do
		Kit.drum(
			model,
			"planks",
			0.15,
			2,
			at(cf, 2.3 + i * 0.1, 0.1 + i * 0.16, -0.6 + i * 0.1) * CFrame.Angles(0.05 * i, 0, 0.08),
			if i == 0 then cc.red else cc.black,
			"decor"
		)
	end
	for _, helm in { { -2.6, -1.2 }, { 1.4, -2.5 } } do
		Kit.piece(
			model,
			"ball",
			"steel",
			Vector3.one * 0.9,
			at(cf, helm[1], 0.15, helm[2]),
			rgb(112, 112, 116),
			"decor"
		)
	end
	for i, spot in { { 2.5, -0.5 }, { -2.5, 0.4 } } do
		Kit.drum(
			model,
			"steel",
			0.05,
			0.9,
			at(cf, spot[1], 0.4 + i * 0.1, spot[2]) * CFrame.Angles(0.7, 0, 0.2),
			cc.silver,
			"decor"
		)
	end
	for _, spot in { { -0.4, 1.9 }, { -0.8, 1.7 }, { 2.4, 0.6 } } do
		Kit.drum(model, "steel", 0.5, 0.28, at(cf, spot[1], 0.25, spot[2]), cc.gold, "decor")
	end
	Kit.drum(model, "steel", 1.4, 0.18, at(cf, 0.3, 0.7, 2), cc.gold, "decor")
	Kit.drum(model, "steel", 0.08, 0.6, at(cf, 0.3, 0.04, 2), cc.gold, "decor")
	-- A rolled carpet, two swords across the heap and a mail shirt.
	Kit.piece(
		model,
		"cylinder",
		"wool",
		Vector3.new(3.2, 0.7, 0.7),
		at(cf, -0.6, 0.35, -2.4) * CFrame.Angles(0, 0.3, 0),
		rgb(104, 40, 34),
		"decor"
	)
	for i = 0, 1 do
		local sword = at(cf, -0.4 + i * 0.8, 0.95 - i * 0.3, -0.9) * CFrame.Angles(0.1, 0.5 + i * 1.6, 0.15)
		Kit.block(model, "steel", Vector3.new(0.14, 0.04, 2.4), sword, rgb(140, 140, 146), "decor")
		Kit.block(model, "iron", Vector3.new(0.7, 0.1, 0.12), sword * CFrame.new(0, 0, 0.85), kc.iron, "decor")
	end
	Kit.block(
		model,
		"mail",
		Vector3.new(1.6, 0.35, 1.2),
		at(cf, -2.3, 0.15, 0.3) * CFrame.Angles(0.05, 0.6, 0.1),
		rgb(110, 110, 114),
		"decor"
	)
end

---------------------------------------------------------------------------
-- Carts.

-- A two-wheeled cart, its shafts resting on the ground at its front (-Z).
-- `load` "barrels": barrels and sacks, half under a canvas; "tarp": a load
-- of crates under a canvas tarp roped down.
function Life.cart(parent: Instance, cf: CFrame, load: string)
	local model = Build.model("Cart", parent)
	local wood = vary(kc.timber, 0.08)
	local dark = vary(kc.darkTimber, 0.08)
	local bed = at(cf, 0, 2.3, 0)
	Kit.block(model, "planks", Vector3.new(3.6, 0.3, 6), bed, wood, "shade")
	for _, x in { -1, 1 } do
		Kit.block(model, "planks", Vector3.new(0.25, 1.1, 6), at(bed, x * 1.8, 0.7, 0), wood, "shade")
		CampKit.wheel(model, at(cf, x * 2.2, 1.9, 0.6), 1.9, dark)
		Kit.beam(model, point(bed, x * 1.1, -0.1, -2.9), point(cf, x * 0.9, 0.25, -7.4), 0.3, "beam", wood, "decor")
	end
	Kit.block(model, "planks", Vector3.new(3.35, 1.1, 0.22), at(bed, 0, 0.7, 2.9), wood, "decor")
	Kit.piece(model, "cylinder", "beam", Vector3.new(4.4, 0.35, 0.35), at(cf, 0, 1.9, 0.6), dark, "decor")
	Kit.beam(model, point(cf, -0.9, 0.3, -7.1), point(cf, 0.9, 0.3, -7.1), 0.22, "beam", dark, "decor")
	local canvas = vary(CampKit.pick(cc.canvas), 0.05)
	if load == "tarp" then
		Kit.block(model, "planks", Vector3.new(3.1, 1.4, 4.6), at(bed, 0, 0.85, 0.3), vary(kc.timber, 0.1), "decor")
		Kit.block(
			model,
			"wool",
			Vector3.new(3.8, 0.12, 5),
			at(bed, 0, 1.62, 0.3) * CFrame.Angles(0.02, 0, 0.02),
			canvas,
			"decor"
		)
		for _, x in { -1, 1 } do
			Kit.block(
				model,
				"wool",
				Vector3.new(0.1, 1.3, 5),
				at(bed, x * 1.92, 1.05, 0.3) * CFrame.Angles(0, 0, x * 0.08),
				vary(canvas, 0.03),
				"decor"
			)
		end
		Kit.block(
			model,
			"wool",
			Vector3.new(3.8, 1.2, 0.1),
			at(bed, 0, 1.08, -2.0) * CFrame.Angles(-0.1, 0, 0),
			vary(canvas, 0.03),
			"decor"
		)
		for _, z in { -0.9, 1.5 } do
			Kit.block(model, M.Fabric, Vector3.new(3.95, 0.08, 0.1), at(bed, 0, 1.7, z), kc.rope, "decor")
		end
	else
		CampKit.barrel(model, at(bed, -0.8, 0.15, 1.6), 2.1)
		CampKit.barrel(model, at(bed, 0.85, 0.15, 1.2), 2.1)
		CampKit.sacks(model, at(bed, -0.6, 0.15, -1.4))
		Kit.block(
			model,
			"wool",
			Vector3.new(3.4, 0.12, 2.4),
			at(bed, 0.2, 1.3, -1.2) * CFrame.Angles(0.12, 0.1, 0.18),
			canvas,
			"decor"
		)
	end
end

return Life
