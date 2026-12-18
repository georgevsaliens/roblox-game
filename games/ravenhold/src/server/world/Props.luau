--!strict
-- Props shared by the courtyard, the walls, the field and the war camps:
-- barrels, crates, sacks, hay, carts (empty, hay-laden or loaded for the
-- smithy), woodpiles, training dummies, archery
-- butts, braziers, banners, flags, benches, weapon racks, wells, market stalls,
-- lantern posts, tents, campfires, lumber, ladders, stakes and rocks.
-- Each is built around `cf`, a frame on the ground at the prop's centre whose
-- front (-Z) is the way it faces. Where the place has a saved model (Assets)
-- it is used, turned and sized a little at random; otherwise the prop is
-- built from textured parts. Every prop is decoration: nothing collides with
-- it, touches it or raycasts it, and only its bigger parts cast shadows.

local Build = require(script.Parent.Build)
local Kit = require(script.Parent.PropsKit)

export type Side = "ravenhold" | "invader"

local Props = {}

local T = Kit.tint
local v = Kit.v
local rng = Build.random
local vary = Build.vary
local block, drum, stick, glow = Kit.block, Kit.drum, Kit.stick, Kit.glow

local function at(cf: CFrame, x: number, y: number, z: number): CFrame
	return cf * CFrame.new(x, y, z)
end

local function spin(cf: CFrame, yaw: number): CFrame
	return cf * CFrame.Angles(0, yaw, 0)
end

local function between(lo: number, hi: number): number
	return rng:NextNumber(lo, hi)
end

---------------------------------------------------------------------------
-- Barrels, crates, sacks, buckets.

-- A barrel `h` tall standing on cf: bellied staves, four iron hoops, a lid.
local function barrelParts(parent: Instance, cf: CFrame, h: number)
	local r = h * 0.33
	local wood = vary(T.planks, 0.1)
	drum(parent, at(cf, 0, h / 2, 0), h, r * 0.9, wood, "planks", "Barrel")
	drum(parent, at(cf, 0, h / 2, 0), h * 0.62, r, wood, "planks", "BarrelBelly")
	for _, f in { 0.1, 0.9 } do
		drum(parent, at(cf, 0, h * f, 0), 0.16, r * 0.94, T.iron, "iron", "Hoop", true)
	end
	for _, f in { 0.3, 0.7 } do
		drum(parent, at(cf, 0, h * f, 0), 0.14, r * 1.02, T.iron, "iron", "Hoop", true)
	end
	drum(parent, at(cf, 0, h - 0.02, 0), 0.06, r * 0.84, vary(T.darkBeam, 0.08), "planks", "Lid", true)
end

local function barrel(parent: Instance, cf: CFrame, h: number)
	if not Kit.asset("Barrel", parent, cf, h, math.pi) then
		barrelParts(parent, spin(cf, between(0, math.pi)), h)
	end
end

-- A barrel lying on its side along cf's X.
local function lyingBarrel(parent: Instance, cf: CFrame, h: number)
	local r = h * 0.33
	barrelParts(parent, cf * CFrame.new(-h / 2, r, 0) * CFrame.Angles(0, 0, -math.pi / 2), h)
end

local function bucket(parent: Instance, cf: CFrame)
	drum(parent, at(cf, 0, 0.45, 0), 0.9, 0.45, vary(T.planks, 0.1), "planks", "Bucket")
	drum(parent, at(cf, 0, 0.7, 0), 0.1, 0.48, T.iron, "iron", "Hoop", true)
end

local function barrels(parent: Instance, cf: CFrame)
	barrel(parent, at(cf, -1.2, 0, 0.6), 3.2)
	barrel(parent, at(cf, 1.3, 0, 0.4), 3)
	if rng:NextNumber() < 0.5 then
		barrel(parent, at(cf, 0, 0, -1.5), 2.6)
	else
		lyingBarrel(parent, at(cf, 0.2, 0, -1.6) * CFrame.Angles(0, 0.2, 0), 2.8)
	end
	bucket(parent, at(cf, 2.4, 0, -1.2))
end

-- A crate `s` on a side: planked box, corner battens, braces and top rails.
local function crateParts(parent: Instance, cf: CFrame, s: number)
	local wood = vary(T.planks, 0.12)
	local frame = vary(T.beam, 0.08)
	block(parent, at(cf, 0, s / 2, 0), Vector3.one * s * 0.96, wood, "planks", "Crate")
	local e = s / 2 - 0.11
	for _, x in { -e, e } do
		for _, z in { -e, e } do
			block(parent, at(cf, x, s / 2, z), v(0.22, s, 0.22), frame, "beam", "Batten", true)
		end
		block(parent, at(cf, 0, s - 0.11, x), v(s, 0.22, 0.22), frame, "beam", "Rail", true)
	end
	for i, z in { -(s * 0.48 + 0.04), s * 0.48 + 0.04 } do
		local turn = if i == 1 then math.pi / 4 else -math.pi / 4
		block(
			parent,
			at(cf, 0, s / 2, z) * CFrame.Angles(0, 0, turn),
			v(s * 1.2, 0.24, 0.08),
			frame,
			"beam",
			"Brace",
			true
		)
	end
end

local function crate(parent: Instance, cf: CFrame, s: number)
	if not Kit.asset("Crate", parent, cf, s, 0.4) then
		crateParts(parent, cf, s)
	end
end

-- A sack of grain standing up, or lying along cf's X.
local function sack(parent: Instance, cf: CFrame, lying: boolean)
	local cloth = vary(T.burlap, 0.1)
	if lying then
		Kit.cylinder(parent, at(cf, 0, 0.55, 0), v(1.6, 1.1, 1.1), cloth, "wool", "Sack", true)
		Kit.ball(parent, at(cf, 0.8, 0.55, 0), 1, cloth, "wool", "Sack", true)
		return
	end
	drum(parent, at(cf, 0, 0.6, 0), 1.2, 0.6, cloth, "wool", "Sack", true)
	Kit.ball(parent, at(cf, 0, 1.2, 0), 1.05, cloth, "wool", "Sack", true)
	drum(parent, at(cf, 0, 1.75, 0), 0.25, 0.16, T.rope, "wool", "Tie", true)
end

local function sacks(parent: Instance, cf: CFrame)
	if Kit.asset("SackPile", parent, cf, 2.2, math.pi) then
		return
	end
	sack(parent, at(cf, -0.7, 0, 0.3), false)
	sack(parent, at(cf, 0.6, 0, 0.5), false)
	sack(parent, spin(at(cf, 0, 0, -0.9), 0.3), true)
end

local function crates(parent: Instance, cf: CFrame)
	crate(parent, at(cf, -1.1, 0, 0), 2.2)
	crate(parent, spin(at(cf, 1.3, 0, 0.3), 0.3), 2)
	crate(parent, spin(at(cf, -1, 2.2, 0.1), -0.2), 1.6)
	sacks(parent, at(cf, 0.6, 0, -2))
end

---------------------------------------------------------------------------
-- Hay, carts, firewood.

local function bale(parent: Instance, cf: CFrame)
	if Kit.asset("HayBale", parent, cf, 1.8, 0.15) then
		return
	end
	local hay = vary(T.thatch, 0.06)
	block(parent, at(cf, 0, 0.9, 0), v(3.6, 1.8, 2.2), hay, "thatch", "HayBale")
	for _, x in { -0.9, 0.9 } do
		block(parent, at(cf, x, 0.9, 0), v(0.12, 1.84, 2.24), T.rope, "wool", "Twine", true)
	end
end

local function hayStack(parent: Instance, cf: CFrame)
	bale(parent, spin(at(cf, -1.9, 0, 0), 0.06))
	bale(parent, spin(at(cf, 1.9, 0, 0.1), -0.05))
	bale(parent, spin(at(cf, -0.3, 1.8, 0), 0.12))
	-- Loose straw on the ground and a pitchfork leaning on the stack.
	block(parent, at(cf, 0.4, 0.05, -1.5), v(5, 0.1, 1.4), vary(T.thatch, 0.1), "thatch", "Straw", true)
	local fork = vary(T.beam, 0.1)
	local foot, head = v(3.1, 0, -1.2), v(2.1, 4.6, -0.6)
	stick(parent, cf, foot, head, 0.16, fork, "beam", true)
	stick(parent, cf, head + v(-0.35, 0, 0), head + v(0.35, 0, 0), 0.1, T.iron, "iron")
	for _, x in { -0.3, 0, 0.3 } do
		stick(parent, cf, head + v(x, 0, 0), head + v(x * 1.1, 0.9, -0.1), 0.07, T.iron, "iron")
	end
end

-- A spoked wheel of radius r in the plane at right angles to centre's X.
local function wheel(parent: Instance, centre: CFrame, r: number)
	local apothem = r * math.cos(math.pi / 6)
	local wood = vary(T.darkBeam, 0.08)
	for k = 0, 5 do
		block(
			parent,
			centre * CFrame.Angles(k * math.pi / 3, 0, 0) * CFrame.new(0, apothem, 0),
			v(0.3, 0.32, r * 1.04),
			wood,
			"beam",
			"Felloe",
			true
		)
	end
	for k = 0, 2 do
		block(
			parent,
			centre * CFrame.Angles(k * math.pi / 3, 0, 0),
			v(0.16, apothem * 2, 0.16),
			wood,
			"beam",
			"Spoke",
			true
		)
	end
	Kit.cylinder(parent, centre, v(0.6, 0.6, 0.6), T.iron, "iron", "Hub", true)
end

-- A part-built two-wheeled hand cart, long side along Z, shafts toward the
-- front. Returns the height of the top of its bed.
local function cartParts(parent: Instance, cf: CFrame): number
	local wood = vary(T.planks, 0.08)
	local r = 1.6
	local axleY = r * math.cos(math.pi / 6) + 0.16
	block(parent, at(cf, 0, axleY + 0.4, 0), v(3.4, 0.3, 6), wood, "planks", "CartBed")
	for _, x in { -1.6, 1.6 } do
		block(parent, at(cf, x, axleY + 1, 0), v(0.2, 0.9, 6), wood, "planks", "CartSide")
		wheel(parent, at(cf, x * 1.22, axleY, 0.6), r)
	end
	for _, z in { -2.9, 2.9 } do
		block(parent, at(cf, 0, axleY + 1, z), v(3.4, 0.9, 0.2), wood, "planks", "CartEnd")
	end
	Kit.cylinder(parent, at(cf, 0, axleY, 0.6), v(4.4, 0.35, 0.35), T.darkBeam, "beam", "Axle", true)
	for _, x in { -1.2, 1.2 } do
		stick(parent, cf, v(x, axleY + 0.35, -2.8), v(x * 0.85, 0.45, -6.6), 0.26, T.beam, "beam")
	end
	return axleY + 0.55
end

-- A hand cart, from the saved model if the place has it, with two sacks.
local function cart(parent: Instance, cf: CFrame)
	if Kit.asset("HandCart", parent, cf, 3.6, 0.2) then
		return
	end
	local bed = cartParts(parent, cf)
	sack(parent, at(cf, 0.5, bed, 0.9), true)
	sack(parent, spin(at(cf, -0.6, bed, -1), 0.5), false)
end

-- A part-built cart heaped with loose hay under a bale, so the load sits on
-- the bed whatever the saved cart model looks like.
local function hayCart(parent: Instance, cf: CFrame)
	local bed = cartParts(parent, cf)
	local hay = vary(T.thatch, 0.08)
	block(parent, at(cf, 0, bed + 0.7, 0), v(3.1, 1.4, 5.6), hay, "thatch", "HayLoad")
	-- Two wedges rising to a ridge across the middle (a wedge is tall at its +Z).
	Kit.wedge(parent, spin(at(cf, 0, bed + 1.9, 1.4), math.pi), v(3, 1, 2.6), hay, "thatch", "HayMound", true)
	Kit.wedge(parent, at(cf, 0, bed + 1.9, -1.4), v(3, 1, 2.6), hay, "thatch", "HayMound", true)
	bale(parent, spin(at(cf, 0, bed + 1.6, 0), math.pi / 2 + between(-0.15, 0.15)))
	-- Wisps hanging over the sides.
	for _, x in { -1.75, 1.75 } do
		block(parent, at(cf, x, bed + 0.9, between(-1.5, 1.5)), v(0.1, 1.2, 2.2), hay, "thatch", "Wisp", true)
	end
end

-- A part-built cart loaded for the smithy: charcoal sacks, a crate and a
-- bundle of iron bar stock.
local function supplyCart(parent: Instance, cf: CFrame)
	local bed = cartParts(parent, cf)
	sack(parent, spin(at(cf, 0.6, bed, 1.8), 0.2), false)
	sack(parent, spin(at(cf, -0.7, bed, 1.6), -0.3), false)
	sack(parent, spin(at(cf, 0.3, bed, 0.4), 1.5), true)
	crateParts(parent, spin(at(cf, -0.6, bed, -1.6), 0.15), 1.5)
	for i = 0, 3 do
		local x = 0.55 + (i % 2) * 0.32
		local y = bed + 0.12 + math.floor(i / 2) * 0.24
		block(parent, spin(at(cf, x + 0.3, y, -1.2), 0.05), v(0.22, 0.22, 2.8), T.iron, "iron", "BarStock", true)
	end
end

local function woodpile(parent: Instance, cf: CFrame)
	local rows = { { -1.2, 0, 1.2 }, { -0.6, 0.6 }, { 0 } }
	for level, row in rows do
		for _, x in row do
			local d = between(0.95, 1.2)
			Kit.cylinder(
				parent,
				at(cf, x, d / 2 + (level - 1) * 1, between(-0.3, 0.3)) * CFrame.Angles(0, math.pi / 2, 0),
				v(between(4.2, 5), d, d),
				vary(T.bark, 0.12),
				"bark",
				"Log",
				true
			)
		end
	end
	-- The chopping block, an axe in it, and split pieces on the ground.
	drum(parent, at(cf, 3, 0.7, 1), 1.4, 0.8, vary(T.bark, 0.1), "bark", "ChoppingBlock")
	stick(parent, cf, v(3, 1.45, 1), v(3.9, 2.9, 1.5), 0.14, T.beam, "beam", true)
	block(
		parent,
		at(cf, 3.1, 1.55, 1.05) * CFrame.Angles(0.4, 0, 0),
		v(0.12, 0.6, 0.8),
		T.steel,
		"steel",
		"AxeHead",
		true
	)
	for i = 0, 1 do
		block(
			parent,
			spin(at(cf, 2.4 + i * 1.1, 0.25, -0.5 - i * 0.4), between(-1, 1)),
			v(0.5, 0.5, 1.6),
			vary(T.planks, 0.1),
			"beam",
			"Split",
			true
		)
	end
end

---------------------------------------------------------------------------
-- The training yard.

local function dummy(parent: Instance, cf: CFrame)
	local wood = vary(T.beam, 0.08)
	for _, turn in { 0, math.pi / 2 } do
		block(parent, spin(at(cf, 0, 0.2, 0), turn), v(2.4, 0.4, 0.5), wood, "beam", "Foot")
	end
	block(parent, at(cf, 0, 3, 0), v(0.4, 6, 0.4), wood, "beam", "Post")
	block(parent, at(cf, 0, 4.3, 0) * CFrame.Angles(0, 0, 0.06), v(3.8, 0.3, 0.3), wood, "beam", "Arms")
	block(parent, at(cf, 0, 3.7, 0), v(1.6, 2.4, 1.1), vary(T.burlap, 0.08), "wool", "StrawBody")
	block(parent, at(cf, 0, 4.4, 0), v(1.65, 0.2, 1.15), T.rope, "wool", "Rope", true)
	Kit.ball(parent, at(cf, 0, 5.6, 0), 1.2, vary(T.burlap, 0.1), "wool", "SackHead")
	-- A battered shield tied to one arm.
	Kit.cylinder(
		parent,
		at(cf, -1.5, 3.6, -0.35) * CFrame.Angles(0, math.pi / 2, 0.15),
		v(0.15, 1.8, 1.8),
		vary(T.planks, 0.1),
		"planks",
		"Shield",
		true
	)
end

-- An archery butt facing its front (-Z): a straw boss on a tripod.
local function target(parent: Instance, cf: CFrame)
	local wood = vary(T.beam, 0.08)
	stick(parent, cf, v(-1.6, 0, 0.6), v(-0.8, 4.2, 0.1), 0.3, wood, "beam")
	stick(parent, cf, v(1.6, 0, 0.6), v(0.8, 4.2, 0.1), 0.3, wood, "beam")
	stick(parent, cf, v(0, 0, 2.4), v(0, 4.4, 0.4), 0.3, wood, "beam")
	local face = at(cf, 0, 3, -0.2) * CFrame.Angles(0, math.pi / 2, 0)
	Kit.cylinder(parent, face, v(0.9, 3.8, 3.8), vary(T.thatch, 0.06), "thatch", "StrawBoss")
	local rings = { { 3, T.linen }, { 2, Build.rgb(46, 42, 40) }, { 1, Build.rgb(120, 40, 34) } }
	for i, ring in rings do
		local d = ring[1] :: number
		Kit.cylinder(
			parent,
			face * CFrame.new(0.46 + i * 0.01, 0, 0),
			v(0.04, d, d),
			ring[2] :: Color3,
			"wool",
			"Ring",
			true
		)
	end
	-- Two arrows stuck in it.
	for _, p in { v(0.4, 3.3, -0.6), v(-0.7, 2.6, -0.6) } do
		stick(parent, cf, p, p + v(0.2, 0.15, -2.2), 0.06, T.planks, "beam", true)
	end
end

local function brazier(parent: Instance, cf: CFrame)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		stick(
			parent,
			cf,
			v(math.cos(a) * 1.3, 0, math.sin(a) * 1.3),
			v(math.cos(a) * 0.7, 2.8, math.sin(a) * 0.7),
			0.22,
			T.iron,
			"iron"
		)
	end
	drum(parent, at(cf, 0, 3, 0), 0.8, 1.1, T.iron, "iron", "Bowl")
	drum(parent, at(cf, 0, 3.42, 0), 0.14, 1.22, vary(T.iron, 0.1), "iron", "Rim", true)
	local coals = drum(parent, at(cf, 0, 3.42, 0), 0.1, 0.95, Kit.emberColor, "rock", "Coals", true)
	coals.Material = Enum.Material.Neon
	coals.MaterialVariant = ""
	for _, a in { 0.4, 2.2 } do
		stick(
			parent,
			cf,
			v(math.cos(a) * 0.8, 3.4, math.sin(a) * 0.8),
			v(-math.cos(a) * 0.5, 4, -math.sin(a) * 0.5),
			0.3,
			T.bark,
			"bark",
			true
		)
	end
	Build.flame(coals, 2.6, 18, 1.4)
end

---------------------------------------------------------------------------
-- Banners and flags.

-- A hanging banner: a crossbar at `top`, cloth falling `length` below it with
-- a gentle hang away from the wall, a pointed foot, edging, a lozenge and
-- tassels. It faces top's front (-Z).
function Props.banner(parent: Instance, top: CFrame, width: number, length: number, side: Side)
	local model = Build.model("Banner", parent)
	local colors = Kit.heraldry[side]
	local main, accent = vary(colors.main, 0.03), colors.accent
	stick(model, top, v(-width / 2 - 0.5, 0, 0), v(width / 2 + 0.5, 0, 0), 0.22, T.darkBeam, "beam", true)
	for _, x in { -width / 2 - 0.55, width / 2 + 0.55 } do
		Kit.ball(model, at(top, x, 0, 0), 0.4, T.gilt, "iron", "Finial", true)
		-- A tassel on a cord at each end of the bar.
		block(model, at(top, x * 0.92, -0.7, 0), v(0.06, 1.3, 0.06), accent, "wool", "Cord", true)
		drum(model, at(top, x * 0.92, -1.55, 0), 0.6, 0.14, accent, "wool", "Tassel", true)
	end
	local point = length * 0.14
	local body = length - point
	local cloth = top * CFrame.Angles(math.rad(3), 0, 0)
	block(model, cloth * CFrame.new(0, -0.15 - body / 2, 0), v(width, body, 0.14), main, "wool", "Banner")
	Kit.triangle(
		model,
		cloth * CFrame.new(0, -0.15 - body, 0) * CFrame.Angles(0, 0, math.pi),
		width,
		point,
		0.14,
		main,
		"wool",
		true
	)
	block(model, cloth * CFrame.new(0, -0.5, -0.02), v(width, 0.35, 0.16), accent, "wool", "Trim")
	for _, x in { -width / 2 + 0.14, width / 2 - 0.14 } do
		block(model, cloth * CFrame.new(x, -0.15 - body / 2, -0.02), v(0.28, body, 0.16), accent, "wool", "Trim")
	end
	local s = width * 0.42
	local emblem = cloth * CFrame.new(0, -0.15 - body * 0.48, 0) * CFrame.Angles(0, 0, math.pi / 4)
	block(model, emblem * CFrame.new(0, 0, -0.03), v(s, s, 0.16), accent, "wool", "Emblem")
	block(model, emblem * CFrame.new(0, 0, -0.05), v(s * 0.45, s * 0.45, 0.16), main, "wool", "Emblem")
	Kit.settle(model)
end

-- A flag on a pole, flying east (+X) in three wavy, drooping panels.
function Props.flag(parent: Instance, base: Vector3, height: number, flagLength: number, side: Side)
	local model = Build.model("Flag", parent)
	local colors = Kit.heraldry[side]
	local main, accent = colors.main, colors.accent
	local pole = CFrame.new(base)
	drum(model, at(pole, 0, height / 2, 0), height, 0.2, T.darkBeam, "beam", "Pole", true)
	drum(model, at(pole, 0, 0.3, 0), 0.6, 0.35, T.iron, "iron", "Collar", true)
	Kit.ball(model, at(pole, 0, height + 0.3, 0), 0.7, T.gilt, "iron", "Finial", true)
	local flagHeight = flagLength * 0.6
	local panel = flagLength / 3
	local x = 0.2
	for i = 1, 3 do
		local yaw = if i == 2 then 0.16 else -0.12
		local droop = (i - 1) * flagHeight * 0.05
		local centre = at(pole, x + panel / 2, height - flagHeight / 2 - 0.3 - droop, 0) * CFrame.Angles(0, yaw, 0)
		block(model, centre, v(panel + 0.1, flagHeight, 0.12), main, "wool", "Flag")
		block(
			model,
			centre * CFrame.new(0, -flagHeight * 0.05, 0),
			v(panel + 0.1, flagHeight * 0.22, 0.14),
			accent,
			"wool",
			"FlagStripe"
		)
		x += panel * 0.99
	end
	Kit.settle(model)
end

local function bannerPole(parent: Instance, cf: CFrame, side: Side)
	block(parent, at(cf, 0, 0.4, 0), v(1.5, 0.8, 1.5), vary(T.rubble, 0.08), "rubble", "Footing")
	drum(parent, at(cf, 0, 5.4, 0), 10, 0.2, T.darkBeam, "beam", "Pole")
	Kit.ball(parent, at(cf, 0, 10.6, 0), 0.6, T.gilt, "iron", "Finial", true)
	Props.banner(parent, at(cf, 0, 9.6, -0.3), 2.8, 5.4, side)
end

---------------------------------------------------------------------------
-- Furniture.

local function weaponRack(parent: Instance, cf: CFrame, side: Side)
	if Kit.asset("WeaponRack", parent, cf, 5, 0.1) then
		return
	end
	local wood = vary(T.beam, 0.08)
	for _, x in { -2.2, 2.2 } do
		block(parent, at(cf, x, 2.1, 0), v(0.35, 4.2, 0.35), wood, "beam", "Upright")
	end
	block(parent, at(cf, 0, 3.7, 0), v(4.8, 0.3, 0.4), wood, "beam", "Rail")
	block(parent, at(cf, 0, 0.8, 0.3), v(4.8, 0.3, 0.5), wood, "beam", "Rail")
	-- Three spears, a sword and a shield in the side's colours.
	for i = 0, 2 do
		local x = -1.6 + i * 0.9
		local tip = v(x, 5, -0.15)
		stick(parent, cf, v(x, 0.3, 0.45), tip, 0.14, vary(T.planks, 0.08), "beam", true)
		block(
			parent,
			at(cf, x, 5.45, -0.18) * CFrame.Angles(math.rad(-7), 0, 0),
			v(0.12, 0.9, 0.28),
			T.steel,
			"steel",
			"SpearTip",
			true
		)
	end
	local sword = at(cf, 1.3, 0, 0.15) * CFrame.Angles(math.rad(-6), 0, 0)
	block(parent, sword * CFrame.new(0, 1.9, 0), v(0.3, 2.8, 0.06), T.steel, "steel", "Blade", true)
	block(parent, sword * CFrame.new(0, 3.35, 0), v(1, 0.14, 0.16), T.iron, "iron", "Guard", true)
	block(parent, sword * CFrame.new(0, 3.75, 0), v(0.16, 0.7, 0.16), T.leather, "leather", "Grip", true)
	Kit.ball(parent, sword * CFrame.new(0, 4.15, 0), 0.26, T.iron, "iron", "Pommel", true)
	local colors = Kit.heraldry[side]
	local shield = at(cf, 3, 1.2, -0.4) * CFrame.Angles(math.rad(12), math.pi / 2, 0) -- leaning back on the upright
	Kit.cylinder(parent, shield, v(0.18, 2.3, 2.3), colors.main, "planks", "Shield", true)
	Kit.ball(parent, shield * CFrame.new(0.12, 0, 0), 0.6, colors.accent, "iron", "Boss", true)
end

local function bench(parent: Instance, cf: CFrame)
	local wood = vary(T.planks, 0.08)
	block(parent, at(cf, 0, 1.45, 0), v(1.1, 0.25, 4.4), wood, "planks", "Seat")
	for _, z in { -1.6, 1.6 } do
		block(parent, at(cf, 0, 0.67, z), v(1, 1.35, 0.25), vary(T.beam, 0.08), "beam", "Leg", true)
	end
	block(parent, at(cf, 0, 0.5, 0), v(0.2, 0.2, 3.2), T.beam, "beam", "Stretcher", true)
	drum(parent, at(cf, 0.15, 1.9, 0.9), 0.65, 0.24, vary(T.planks, 0.1), "planks", "Tankard", true)
end

local function wellParts(parent: Instance, cf: CFrame)
	for i = 0, 7 do
		local a = i * math.pi / 4
		block(
			parent,
			at(cf, math.cos(a) * 2.6, 1.3, math.sin(a) * 2.6) * CFrame.Angles(0, -a, 0),
			v(1.2, 2.6, 2.3),
			vary(T.rubble, 0.08),
			"rubble",
			"WellStone"
		)
	end
	local water = drum(parent, at(cf, 0, 0.9, 0), 0.2, 2.2, T.water, "rock", "Water", true)
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	local wood = vary(T.beam, 0.06)
	for _, x in { -2.7, 2.7 } do
		-- From the stone ring (top 2.6) up to the roof ridge (underside about 7.65).
		block(parent, at(cf, x, 5.1, 0), v(0.45, 5, 0.45), wood, "beam", "Post")
	end
	Kit.cylinder(parent, at(cf, 0, 5.4, 0), v(5.8, 0.55, 0.55), vary(T.bark, 0.08), "bark", "Windlass", true)
	block(parent, at(cf, 3.2, 5.1, 0), v(0.2, 0.9, 0.2), T.iron, "iron", "Crank", true)
	for _, side in { -1, 1 } do
		block(
			parent,
			at(cf, 0, 7, side * 1.15) * CFrame.Angles(side * math.rad(35), 0, 0),
			v(6.6, 0.3, 2.9),
			vary(T.slate, 0.06),
			"slateRoof",
			"WellRoof"
		)
	end
	stick(parent, cf, v(0.6, 3.6, 0), v(0.6, 5.2, 0), 0.06, T.rope, "wool")
	bucket(parent, at(cf, 0.6, 2.7, 0))
end

local function well(parent: Instance, cf: CFrame)
	if not Kit.asset("Well", parent, cf, 7.5, 0.3) then
		wellParts(parent, cf)
	end
end

-- A market stall facing its front (-Z): a counter of goods under a striped
-- awning in muted dyes.
local function stall(parent: Instance, cf: CFrame)
	if Kit.asset("MarketStall", parent, cf, 8, 0.05) then
		return
	end
	local wood = vary(T.beam, 0.08)
	for _, x in { -2.8, 2.8 } do
		block(parent, at(cf, x, 3.1, -1.5), v(0.35, 6.2, 0.35), wood, "beam", "Post")
		block(parent, at(cf, x, 3.6, 1.5), v(0.35, 7.2, 0.35), wood, "beam", "Post")
	end
	block(parent, at(cf, 0, 2.75, -0.5), v(5.8, 0.25, 2.2), vary(T.planks, 0.08), "planks", "Counter")
	block(parent, at(cf, 0, 1.35, -1.55), v(5.8, 2.6, 0.15), vary(T.planks, 0.08), "planks", "CounterFront")
	local dyeA, dyeB = Build.pick(Kit.dyes), Kit.dyes[5]
	block(parent, at(cf, 0, 4.6, 1.5), v(5.6, 3.6, 0.1), vary(dyeA, 0.05), "wool", "BackCloth", true)
	-- The awning: four strips sloping from the back down over the front.
	local back, front = v(0, 7.3, 1.7), v(0, 6, -2.7)
	for i = 0, 3 do
		local x = -2.25 + i * 1.5
		local dye = if i % 2 == 0 then dyeA else dyeB
		Kit.slab(
			parent,
			cf:PointToWorldSpace(back + v(x, 0, 0)),
			cf:PointToWorldSpace(front + v(x, 0, 0)),
			cf.RightVector,
			1.5,
			0.08,
			dye,
			"wool",
			"Awning"
		)
		block(parent, at(cf, x, 5.7, -2.72), v(1.5, 0.6, 0.06), dye, "wool", "Valance", true)
	end
	-- Goods: baskets of produce and bolts of cloth.
	for i, x in { -2, -0.8 } do
		drum(parent, at(cf, x, 3.1, -0.6), 0.5, 0.5, vary(T.thatch, 0.1), "thatch", "Basket", true)
		local fruit = if i == 1 then Build.rgb(120, 46, 36) else Build.rgb(118, 124, 62)
		Kit.ball(parent, at(cf, x, 3.4, -0.6), 0.75, fruit, "leather", "Produce", true)
	end
	for i = 0, 1 do
		Kit.cylinder(
			parent,
			at(cf, 1.4, 3.05 + i * 0.5, -0.5 + i * 0.1),
			v(2, 0.5, 0.5),
			vary(Kit.dyes[3 + i], 0.05),
			"wool",
			"ClothBolt",
			true
		)
	end
end

-- A lantern on a post: a stone footing, an iron-hung lantern on a bracket.
local function lanternPost(parent: Instance, cf: CFrame)
	local wood = vary(T.beam, 0.08)
	block(parent, at(cf, 0, 0.4, 0), v(1.2, 0.8, 1.2), vary(T.rubble, 0.08), "rubble", "Footing")
	block(parent, at(cf, 0, 4.6, 0), v(0.45, 9.2, 0.45), wood, "beam", "Post")
	stick(parent, cf, v(0, 8.8, 0), v(0, 8.8, -1.9), 0.3, wood, "beam")
	stick(parent, cf, v(0, 7.6, -0.1), v(0, 8.7, -1.1), 0.22, wood, "beam")
	block(parent, at(cf, 0, 8.25, -1.6), v(0.06, 0.8, 0.06), T.iron, "iron", "Hook", true)
	block(parent, at(cf, 0, 7.75, -1.6), v(0.8, 0.2, 0.8), T.iron, "iron", "LanternCap", true)
	local pane = glow(parent, at(cf, 0, 7.3, -1.6), v(0.55, 0.7, 0.55), Kit.glowColor, "LanternGlow")
	block(parent, at(cf, 0, 6.88, -1.6), v(0.7, 0.14, 0.7), T.iron, "iron", "LanternBase", true)
	Build.light(pane, 16, 1.1, Build.colors.windowGlow)
end

---------------------------------------------------------------------------
-- War camps.

-- An A-frame tent opening toward its front (-Z): weathered canvas on a ridge
-- pole, a closed back, one flap thrown open, guy ropes and pegs.
local function tent(parent: Instance, cf: CFrame, side: Side)
	if Kit.asset("Tent", parent, cf, 6, 0.15) then
		return
	end
	local hw, h, len = 3.8, 5.2, 9
	local slant = math.sqrt(hw * hw + h * h)
	local angle = math.atan2(h, hw)
	local canvas = vary(T.canvas, 0.1)
	for _, s in { -1, 1 } do
		block(
			parent,
			at(cf, s * hw / 2, h / 2, 0) * CFrame.Angles(0, 0, -s * angle),
			v(slant, 0.18, len),
			canvas,
			"wool",
			"TentPanel"
		)
	end
	Kit.triangle(parent, at(cf, 0, 0, len / 2), hw * 2, h, 0.18, canvas, "wool")
	local pole = T.darkBeam
	stick(parent, cf, v(0, h, -len / 2 - 0.5), v(0, h, len / 2 + 0.5), 0.25, pole, "beam", true)
	for _, z in { -len / 2 - 0.3, len / 2 + 0.3 } do
		stick(parent, cf, v(0, 0, z), v(0, h + 0.7, z), 0.25, pole, "beam", true)
	end
	block(
		parent,
		at(cf, -hw * 0.7, h * 0.45, -len / 2 - 0.9) * CFrame.Angles(0, 0.7, -angle * 0.6),
		v(slant * 0.8, 0.15, 2.2),
		canvas,
		"wool",
		"TentFlap"
	)
	block(
		parent,
		at(cf, hw * 0.5, h * 0.6, -len / 2 + 0.05),
		v(0.9, 1.6, 0.1),
		Kit.heraldry[side].accent,
		"wool",
		"TentMark",
		true
	)
	Kit.cylinder(
		parent,
		at(cf, -1, 0.4, 0.5) * CFrame.Angles(0, math.pi / 2, 0),
		v(len * 0.6, 0.8, 0.8),
		vary(T.burlap, 0.1),
		"wool",
		"Bedroll",
		true
	)
	-- Guy ropes from the pole ends and the canvas to pegs in the ground.
	local ropes = {
		{ v(0, h + 0.5, -len / 2 - 0.4), v(0, 0, -len / 2 - 3) },
		{ v(0, h + 0.5, len / 2 + 0.4), v(0, 0, len / 2 + 3) },
		{ v(-hw * 0.5, h * 0.5, -len * 0.3), v(-hw - 2.2, 0, -len * 0.3) },
		{ v(-hw * 0.5, h * 0.5, len * 0.3), v(-hw - 2.2, 0, len * 0.3) },
		{ v(hw * 0.5, h * 0.5, -len * 0.3), v(hw + 2.2, 0, -len * 0.3) },
		{ v(hw * 0.5, h * 0.5, len * 0.3), v(hw + 2.2, 0, len * 0.3) },
	}
	for _, rope in ropes do
		stick(parent, cf, rope[1], rope[2] + v(0, 0.4, 0), 0.07, T.rope, "wool")
		block(parent, at(cf, rope[2].X, 0.2, rope[2].Z), v(0.15, 0.6, 0.15), T.beam, "beam", "Peg", true)
	end
end

local function campfire(parent: Instance, cf: CFrame)
	local fire: BasePart
	if Kit.asset("Campfire", parent, cf, 1.6, math.pi) then
		fire = block(parent, at(cf, 0, 0.5, 0), v(1, 1, 1), T.soot, "rock", "FireCore", true)
		fire.Transparency = 1
	else
		for i = 0, 6 do
			local a = i * math.pi * 2 / 7 + between(-0.15, 0.15)
			local s = between(0.7, 1.05)
			block(
				parent,
				at(cf, math.cos(a) * 1.9, s * 0.3, math.sin(a) * 1.9)
					* CFrame.Angles(between(-0.3, 0.3), a, between(-0.3, 0.3)),
				v(s * 1.1, s * 0.75, s),
				vary(T.rock, 0.1),
				"rock",
				"FireStone"
			)
		end
		drum(parent, at(cf, 0, 0.05, 0), 0.1, 1.7, T.soot, "dirt", "Ash", true)
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.4
			stick(
				parent,
				cf,
				v(math.cos(a) * 1.3, 0.15, math.sin(a) * 1.3),
				v(0, 1.3, 0),
				0.38,
				vary(T.bark, 0.1),
				"bark",
				true
			)
		end
		fire = glow(parent, at(cf, 0, 0.18, 0), v(1.6, 0.16, 1.6), Kit.emberColor, "Embers")
		-- A spit on forked posts with a pot hanging from it.
		for _, x in { -1.9, 1.9 } do
			stick(parent, cf, v(x, 0, 0), v(x, 2.6, 0), 0.18, T.beam, "beam", true)
		end
		stick(parent, cf, v(-2.1, 2.5, 0), v(2.1, 2.5, 0), 0.12, T.iron, "iron")
		drum(parent, at(cf, 0, 1.75, 0), 0.8, 0.5, T.iron, "iron", "Pot", true)
	end
	Build.flame(fire, 3.5, 24, 1.8)
	Build.smoke(fire, 5, 0.12)
	Kit.cylinder(
		parent,
		at(cf, 0, 0.55, 3.5) * CFrame.Angles(0, 0.2, 0),
		v(4, 1.1, 1.1),
		vary(T.bark, 0.1),
		"bark",
		"SeatLog"
	)
end

local function lumber(parent: Instance, cf: CFrame)
	for _, z in { -2.8, 2.8 } do
		block(parent, at(cf, 0, 0.25, z), v(6, 0.5, 0.6), vary(T.darkBeam, 0.08), "beam", "Bearer")
	end
	for level = 0, 2 do
		for i = 0, 3 - level do
			block(
				parent,
				at(cf, -1.95 + level * 0.65 + i * 1.3, 0.5 + 0.6 + level * 1.2, between(-0.3, 0.3)),
				v(1.2, 1.2, between(8.4, 9.4)),
				vary(T.beam, 0.12),
				"beam",
				"Timber"
			)
		end
	end
end

local function ladder(parent: Instance, cf: CFrame)
	local wood = vary(T.beam, 0.1)
	for _, x in { -0.9, 0.9 } do
		block(parent, at(cf, x, 0, 0), v(0.3, 0.3, 10), wood, "beam", "LadderRail")
	end
	for i = 0, 4 do
		block(parent, at(cf, 0, 0, -4 + i * 2), v(1.8, 0.2, 0.25), vary(T.planks, 0.1), "beam", "LadderRung", true)
	end
end

local function ladders(parent: Instance, cf: CFrame)
	ladder(parent, at(cf, -1.2, 0.2, 0))
	ladder(parent, spin(at(cf, 1.1, 0.2, 0.4), 0.08))
	ladder(parent, spin(at(cf, 0, 0.55, 0.2), -0.12))
end

-- A run of sharpened palisade stakes leaning outward (+Z, away from a camp),
-- each cut to a chisel point, lashed to a rail.
local function stakes(parent: Instance, cf: CFrame)
	block(parent, at(cf, 0, 1.6, 0.4), v(8.4, 0.4, 0.4), vary(T.bark, 0.08), "bark", "StakeRail")
	for i = 0, 4 do
		local x = -3.4 + i * 1.7
		local foot = cf:PointToWorldSpace(v(x, -0.5, -0.4))
		local top = cf:PointToWorldSpace(v(x, 4.8 + (i % 2) * 0.9 + between(-0.3, 0.3), 1.4))
		Kit.rod(parent, foot, top, 0.55, vary(T.bark, 0.1), "bark", true)
		local up = (top - foot).Unit
		Kit.wedge(
			parent,
			CFrame.fromMatrix(top + up * 0.4, cf.RightVector, up),
			v(0.5, 0.8, 0.5),
			vary(T.planks, 0.1),
			"beam",
			"StakeTip",
			true
		)
	end
end

-- Anti-cavalry stakes for the field: a log with crossed, sharpened stakes.
local function cheval(parent: Instance, cf: CFrame)
	Kit.cylinder(
		parent,
		at(cf, 0, 1.4, 0) * CFrame.Angles(0, math.pi / 2, 0),
		v(8, 0.9, 0.9),
		vary(T.bark, 0.08),
		"bark",
		"ChevalLog"
	)
	for i = 0, 3 do
		local z = -3 + i * 2
		stick(parent, cf, v(-1.9, 0, z), v(1.9, 3.1, z), 0.3, vary(T.beam, 0.1), "beam", true)
		stick(parent, cf, v(1.9, 0, z), v(-1.9, 3.1, z), 0.3, vary(T.beam, 0.1), "beam", true)
	end
end

-- A weathered stone or boulder about `size` studs across: a saved boulder
-- model, or two to four rough blocks leaning on each other.
function Props.rock(parent: Instance, cf: CFrame, size: number)
	local model = Build.model("Rock", parent)
	local name = if size >= 3 then "Boulder" else "RockSmall"
	if not Kit.asset(name, model, cf, size * 0.75, math.pi) then
		local grey = vary(T.rock, 0.12)
		block(
			model,
			cf * CFrame.new(0, size * 0.28, 0) * CFrame.Angles(0.25, 0.5, 0.18),
			v(size * 1.3, size * 0.8, size * 1.05),
			grey,
			"rock",
			"Rock"
		)
		Kit.wedge(
			model,
			cf * CFrame.new(size * 0.55, size * 0.15, size * 0.25) * CFrame.Angles(-0.15, 1.1, 0.3),
			v(size * 0.8, size * 0.6, size * 0.7),
			vary(grey, 0.06),
			"rock",
			"Rock"
		)
		block(
			model,
			cf * CFrame.new(-size * 0.6, size * 0.1, -size * 0.35) * CFrame.Angles(0.4, 2.2, -0.2),
			v(size * 0.5, size * 0.35, size * 0.45),
			vary(grey, 0.08),
			"rock",
			"Rock"
		)
		if size >= 3 then
			Kit.wedge(
				model,
				cf * CFrame.new(-size * 0.2, size * 0.55, size * 0.3) * CFrame.Angles(0.1, -0.6, 0.15),
				v(size * 0.7, size * 0.45, size * 0.6),
				vary(grey, 0.06),
				"rock",
				"Rock"
			)
		end
	end
	Kit.settle(model)
end

local BUILDERS: { [string]: (Instance, CFrame, Side) -> () } = {
	barrels = function(p, cf, _)
		barrels(p, cf)
	end,
	barrel = function(p, cf, _)
		barrel(p, cf, 3.2)
	end,
	crates = function(p, cf, _)
		crates(p, cf)
	end,
	crate = function(p, cf, _)
		crate(p, cf, 2.2)
	end,
	sacks = function(p, cf, _)
		sacks(p, cf)
	end,
	bucket = function(p, cf, _)
		bucket(p, cf)
	end,
	bale = function(p, cf, _)
		bale(p, cf)
	end,
	hayStack = function(p, cf, _)
		hayStack(p, cf)
	end,
	cart = function(p, cf, _)
		cart(p, cf)
	end,
	hayCart = function(p, cf, _)
		hayCart(p, cf)
	end,
	supplyCart = function(p, cf, _)
		supplyCart(p, cf)
	end,
	woodpile = function(p, cf, _)
		woodpile(p, cf)
	end,
	dummy = function(p, cf, _)
		dummy(p, cf)
	end,
	target = function(p, cf, _)
		target(p, cf)
	end,
	brazier = function(p, cf, _)
		brazier(p, cf)
	end,
	bannerPole = bannerPole,
	banner = bannerPole,
	weaponRack = weaponRack,
	bench = function(p, cf, _)
		bench(p, cf)
	end,
	well = function(p, cf, _)
		well(p, cf)
	end,
	stall = function(p, cf, _)
		stall(p, cf)
	end,
	lanternPost = function(p, cf, _)
		lanternPost(p, cf)
	end,
	tent = tent,
	campfire = function(p, cf, _)
		campfire(p, cf)
	end,
	lumber = function(p, cf, _)
		lumber(p, cf)
	end,
	ladders = function(p, cf, _)
		ladders(p, cf)
	end,
	stakes = function(p, cf, side)
		if side == "invader" then
			stakes(p, cf)
		else
			cheval(p, cf)
		end
	end,
	stone = function(p, cf, _)
		Props.rock(p, cf, 1.6)
	end,
}

-- Builds one prop of this kind (a WorldPlan spot kind) at cf, in a Model.
function Props.build(kind: string, parent: Instance, cf: CFrame, side: Side)
	local builder = BUILDERS[kind]
	assert(builder, `no prop called {kind}`)
	local model = Build.model(kind, parent)
	builder(model, cf, side)
	Kit.settle(model)
end

return Props
