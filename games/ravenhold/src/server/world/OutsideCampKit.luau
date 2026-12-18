--!strict
-- Shared pieces for the war camps (the OutsideCamp* modules): the camps' own
-- random stream and colours, frame helpers, a panel spanning two edges, a
-- flat ground piece, and small gear that several clusters use: barrels,
-- buckets, crates, sacks, round shields, ladders, stake bundles, rope coils
-- and spoked wheels. Parts are made with OutsideKit, so they count toward
-- Build.count. Barrels are always built from parts: the saved Barrel model
-- read as a stack of black tyres in the camps.

local Build = require(script.Parent.Build)
local Kit = require(script.Parent.OutsideKit)

local CampKit = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors

-- The camps' own stream, so changing a camp never shifts the forest's
-- variety. OutsideCamp reseeds it for each camp, so the two differ.
local random = Random.new(1415)

function CampKit.reseed(seed: number)
	random = Random.new(seed)
end

CampKit.colors = {
	-- Weathered undyed canvas: four close pale linens from off-white to
	-- grey-brown (a tent picks one of these unless told otherwise), then an
	-- older darker canvas and a dark, much-mended one. The wool texture
	-- darkens them, so they sit lighter than plaster.
	canvas = {
		rgb(204, 196, 176),
		rgb(194, 186, 166),
		rgb(184, 174, 152),
		rgb(198, 192, 180),
		rgb(156, 146, 126),
		rgb(128, 118, 102),
	},
	-- The Black Banner's colours as dyed cloth fades in the field: a dark
	-- soot-brown device on madder red (never pure black or blood red).
	black = rgb(58, 50, 46),
	red = rgb(120, 40, 34),
	barrel = { rgb(122, 94, 66), rgb(110, 86, 62), rgb(134, 104, 74) },
	hoop = rgb(68, 60, 54),
	lid = rgb(150, 122, 90),
	water = rgb(38, 44, 46),
	hay = rgb(190, 160, 94),
	straw = rgb(178, 150, 92),
	mud = rgb(62, 50, 40),
	path = rgb(92, 78, 60),
	hide = { rgb(122, 92, 64), rgb(98, 74, 54), rgb(140, 112, 82) },
	gold = rgb(176, 138, 62),
	silver = rgb(150, 150, 152),
	roast = rgb(118, 66, 38),
	soot = rgb(34, 31, 30),
}
local cc = CampKit.colors

---------------------------------------------------------------------------
-- Variety and frames.

function CampKit.range(a: number, b: number): number
	return random:NextNumber(a, b)
end

function CampKit.chance(p: number): boolean
	return random:NextNumber() < p
end

function CampKit.pick<T>(list: { T }): T
	return list[random:NextInteger(1, #list)]
end

-- `value` give or take `fraction` of it.
function CampKit.around(value: number, fraction: number): number
	return value * random:NextNumber(1 - fraction, 1 + fraction)
end

-- A colour nudged a little lighter or darker and warmer or cooler.
function CampKit.vary(color: Color3, amount: number?): Color3
	local a = amount or 0.06
	local scale = 1 + random:NextNumber(-a, a)
	local warm = random:NextNumber(-a, a) * 0.3
	return Color3.new(
		math.clamp(color.R * scale * (1 + warm), 0, 1),
		math.clamp(color.G * scale, 0, 1),
		math.clamp(color.B * scale * (1 - warm), 0, 1)
	)
end

function CampKit.at(cf: CFrame, x: number, y: number, z: number): CFrame
	return cf * CFrame.new(x, y, z)
end

function CampKit.point(cf: CFrame, x: number, y: number, z: number): Vector3
	return cf * Vector3.new(x, y, z)
end

local at, point, vary = CampKit.at, CampKit.point, CampKit.vary

-- A block filling the four-sided shape between edge a0-a1 and edge b0-b1
-- (both running the same way), `thick` thick. Its face toward `outward` is
-- lifted `lift` off the plane of the edges. For a slightly twisted shape it
-- spans the average plane.
function CampKit.panel(
	parent: Instance,
	a0: Vector3,
	a1: Vector3,
	b0: Vector3,
	b1: Vector3,
	thick: number,
	look: Kit.Look,
	color: Color3,
	mode: Kit.Mode?,
	outward: Vector3,
	lift: number?
): BasePart
	local ca, cb = (a0 + a1) / 2, (b0 + b1) / 2
	local across = cb - ca
	local along = ((a1 - a0) + (b1 - b0)) / 2
	local x = across.Unit
	local z = (along - x * along:Dot(x)).Unit
	local y = z:Cross(x)
	if y:Dot(outward) < 0 then
		y, z = -y, -z
	end
	return Kit.block(
		parent,
		look,
		Vector3.new(across.Magnitude, thick, along.Magnitude),
		CFrame.fromMatrix((ca + cb) / 2 + y * (lift or 0), x, y, z),
		color,
		mode
	)
end

-- A thin piece lying on the ground, centred on `cf` (a ground frame), its
-- top `top` studs above the ground. Ground pieces pick different tops so
-- overlapping ones never flicker. Walked through, no shadow, no raycasts.
function CampKit.flat(
	parent: Instance,
	look: Kit.Look,
	color: Color3,
	cf: CFrame,
	width: number,
	length: number,
	top: number
): BasePart
	local thick = top + 0.04
	return Kit.block(parent, look, Vector3.new(width, thick, length), at(cf, 0, top - thick / 2, 0), color, "decor")
end

---------------------------------------------------------------------------
-- Barrels, buckets, crates and sacks.

-- An upright barrel `height` tall standing on cf: narrow ends, a wide belly,
-- four iron hoops (two hide the step to the belly), and a lid of paler wood,
-- or, if `open`, dark water at the brim.
function CampKit.barrel(parent: Instance, cf: CFrame, height: number, open: boolean?)
	local model = Build.model("Barrel", parent)
	local d = height * 0.68
	local wood = vary(CampKit.pick(cc.barrel), 0.08)
	Kit.drum(model, "planks", height, d * 0.88, at(cf, 0, height / 2, 0), wood, "shade")
	Kit.drum(model, "planks", height * 0.6, d, at(cf, 0, height / 2, 0), vary(wood, 0.03), "shade")
	for _, f in { 0.06, 0.94 } do
		Kit.drum(model, "iron", 0.13, d * 0.88 + 0.06, at(cf, 0, height * f, 0), cc.hoop, "decor")
	end
	for _, f in { 0.2, 0.8 } do
		Kit.drum(model, "iron", 0.15, d + 0.06, at(cf, 0, height * f, 0), cc.hoop, "decor")
	end
	if open then
		local water = Kit.drum(model, M.SmoothPlastic, 0.04, d * 0.78, at(cf, 0, height + 0.01, 0), cc.water, "decor")
		water.Reflectance = 0.18
	else
		Kit.drum(model, "planks", 0.06, d * 0.8, at(cf, 0, height + 0.02, 0), vary(cc.lid, 0.06), "decor")
	end
end

-- A wooden bucket with an iron hoop and a rope handle.
function CampKit.bucket(parent: Instance, cf: CFrame)
	local wood = vary(CampKit.pick(cc.barrel), 0.08)
	Kit.drum(parent, "planks", 0.9, 0.85, at(cf, 0, 0.45, 0), wood, "decor")
	Kit.drum(parent, "iron", 0.1, 0.9, at(cf, 0, 0.7, 0), cc.hoop, "decor")
	Kit.drum(parent, M.SmoothPlastic, 0.03, 0.7, at(cf, 0, 0.91, 0), cc.water, "decor")
	Kit.beam(parent, point(cf, -0.42, 0.9, 0), point(cf, 0.42, 0.9, 0.1), 0.06, M.Fabric, kc.rope, "decor")
end

-- Where the barrels of a group stand, centred on the group, at least 2.2
-- apart so 3-studs barrels never pass through each other.
local BARREL_SPOTS = {
	{ -1.1, -1.15 },
	{ 1.2, -0.9 },
	{ -0.05, 0.9 },
	{ -2.35, 0.8 },
	{ 2.35, 1.1 },
}

-- `count` (2 to 5) upright barrels standing together; the first may be open,
-- and some groups have a bucket.
function CampKit.barrels(parent: Instance, cf: CFrame, count: number)
	local model = Build.model("Barrels", parent)
	for i = 1, math.clamp(count, 2, #BARREL_SPOTS) do
		local spot = BARREL_SPOTS[i]
		local base = at(cf, spot[1], 0, spot[2]) * CFrame.Angles(0, CampKit.range(0, math.pi * 2), 0)
		CampKit.barrel(model, base, CampKit.around(2.9, 0.07), i == 1 and CampKit.chance(0.3))
	end
	if CampKit.chance(0.5) then
		CampKit.bucket(model, at(cf, 0.3, 0, -2.2))
	end
end

-- A crate: the place's Crate model, or planks with dark edge battens.
function CampKit.crate(parent: Instance, cf: CFrame, size: number)
	if Kit.asset("Crate", parent, cf, size) then
		return
	end
	Kit.block(parent, "planks", Vector3.one * size, at(cf, 0, size / 2, 0), vary(kc.timber, 0.1), "shade")
	for _, y in { 0.1, size - 0.1 } do
		Kit.block(parent, "beam", Vector3.new(size + 0.08, 0.2, size + 0.08), at(cf, 0, y, 0), kc.darkTimber, "decor")
	end
end

-- Grain sacks: the place's SackPile model, or three sacks.
function CampKit.sacks(parent: Instance, cf: CFrame)
	if Kit.asset("SackPile", parent, cf, CampKit.around(1.9, 0.1)) then
		return
	end
	for i, offset in { Vector3.new(0, 0.5, 0), Vector3.new(1.2, 0.45, 0.5), Vector3.new(0.5, 1.3, 0.2) } do
		Kit.block(
			parent,
			"wool",
			Vector3.new(1.5, 1, 1.1),
			at(cf, offset.X, offset.Y, offset.Z) * CFrame.Angles(0, i * 0.9, 0.08 * i),
			vary(rgb(150, 128, 94), 0.08),
			"decor"
		)
	end
end

-- Four crates, one stacked, and a pile of sacks in front (-Z).
function CampKit.crates(parent: Instance, cf: CFrame)
	local model = Build.model("Crates", parent)
	CampKit.crate(model, cf, 2.2)
	CampKit.crate(model, at(cf, 2.4, 0, 0.3) * CFrame.Angles(0, 0.2, 0), 2)
	CampKit.crate(model, at(cf, 0.15, 2.2, 0.1) * CFrame.Angles(0, -0.15, 0), 1.8)
	CampKit.crate(model, at(cf, -2.3, 0, 1.2) * CFrame.Angles(0, 0.6, 0), 2.1)
	CampKit.sacks(model, at(cf, 0.6, 0, -2.4))
end

---------------------------------------------------------------------------
-- War gear.

-- A round shield, painted black or blood red, its rim resting on the ground
-- at cf and its face toward -Z, leaning back by `lean` radians.
function CampKit.shield(parent: Instance, cf: CFrame, lean: number)
	local size = 2.2
	-- The cylinder's axis (its X) ends up pointing out of the face, toward -Z.
	local face = cf * CFrame.Angles(lean, 0, 0) * CFrame.new(0, size / 2, 0) * CFrame.Angles(0, math.pi / 2, 0)
	Kit.piece(
		parent,
		"cylinder",
		"planks",
		Vector3.new(0.15, size, size),
		face,
		if CampKit.chance(0.5) then cc.black else cc.red,
		"decor"
	)
	Kit.piece(
		parent,
		"cylinder",
		"iron",
		Vector3.new(0.14, size + 0.08, size + 0.08),
		face * CFrame.new(0.02, 0, 0),
		kc.iron,
		"decor"
	)
	Kit.piece(parent, "cylinder", "iron", Vector3.new(0.3, 0.55, 0.55), face * CFrame.new(0.1, 0, 0), kc.iron, "decor")
end

-- A ladder lying in cf's XZ plane along its Z, rungs across its X.
function CampKit.ladder(parent: Instance, cf: CFrame, length: number)
	local wood = vary(kc.timber, 0.08)
	for _, x in { -0.95, 0.95 } do
		Kit.block(parent, "beam", Vector3.new(0.32, 0.32, length), at(cf, x, 0, 0), wood, "decor")
	end
	local rungs = math.max(2, math.floor(length / 2))
	for i = 0, rungs - 1 do
		local z = -length / 2 + 1 + i * (length - 2) / (rungs - 1)
		Kit.block(parent, "beam", Vector3.new(1.9, 0.22, 0.26), at(cf, 0, 0, z), vary(kc.cutWood, 0.08), "decor")
	end
end

-- Seven sharpened stakes bundled along cf's X, lying on the ground, tied with
-- two bands of rope.
function CampKit.stakeBundle(parent: Instance, cf: CFrame, length: number)
	local thick = 0.42
	local axis = at(cf, 0, thick * 1.5, 0)
	local offsets = { Vector3.zero }
	for i = 0, 5 do
		local a = i * math.pi / 3
		table.insert(offsets, Vector3.new(0, math.sin(a) * thick, math.cos(a) * thick))
	end
	for i, offset in offsets do
		local shift = if i % 2 == 0 then 0.35 else -0.2
		Kit.stake(
			parent,
			axis * (offset + Vector3.new(-length / 2 + shift, 0, 0)),
			axis * (offset + Vector3.new(length / 2 + shift, 0, 0)),
			thick,
			vary(kc.timber, 0.1),
			"decor"
		)
	end
	for _, x in { -length * 0.28, length * 0.22 } do
		Kit.piece(
			parent,
			"cylinder",
			M.Fabric,
			Vector3.new(0.3, thick * 3.3, thick * 3.3),
			axis * CFrame.new(x, 0, 0),
			kc.rope,
			"decor"
		)
	end
end

-- A coil of rope lying on the ground.
function CampKit.ropeCoil(parent: Instance, cf: CFrame)
	Kit.drum(parent, M.Fabric, 0.36, 1.6, at(cf, 0, 0.18, 0), vary(kc.rope, 0.06), "decor")
	Kit.drum(parent, M.Fabric, 0.2, 1.15, at(cf, 0.06, 0.42, 0.04), vary(kc.rope, 0.08), "decor")
end

-- A spoked wheel `radius` round centred on cf, its axle along cf's X: an
-- eight-sided rim of felloes, six spokes and a hub.
function CampKit.wheel(parent: Instance, cf: CFrame, radius: number, color: Color3)
	local rim = 0.32
	local apothem = radius - rim / 2
	local felloe = 2 * apothem * math.tan(math.pi / 8) + 0.12
	for k = 0, 7 do
		Kit.block(
			parent,
			"beam",
			Vector3.new(0.3, rim, felloe),
			cf * CFrame.Angles(k * math.pi / 4, 0, 0) * CFrame.new(0, apothem, 0),
			color,
			"shade"
		)
	end
	for k = 0, 2 do
		Kit.block(
			parent,
			"beam",
			Vector3.new(0.18, 2 * (radius - rim), 0.18),
			cf * CFrame.Angles(k * math.pi / 3, 0, 0),
			color,
			"decor"
		)
	end
	Kit.piece(parent, "cylinder", "beam", Vector3.new(0.55, 0.8, 0.8), cf, kc.darkTimber, "decor")
end

return CampKit
