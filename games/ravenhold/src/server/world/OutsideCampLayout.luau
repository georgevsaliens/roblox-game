--!strict
-- Where everything in a war camp stands, as plain numbers (no Instances), so
-- it can be read and checked outside Roblox.
--
-- Coordinates are camp-local studs: the origin is the camp's spawn point,
-- -Z runs out along the camp's road (toward the castle) and +X is to the
-- right looking down the road. The east camp is the mirror image (X and yaw
-- flipped), so both camps show the castle the same face. Yaw is in degrees
-- about Y: 0 turns a piece's front (-Z) down the road, 90 to the left (-X).
-- `face = "in"` turns its front to the spawn point instead, "out" away from
-- it, and "gate" (the catapult) toward the castle gate.
--
-- The muster ground (WorldPlan.SPAWN_CLEAR_RADIUS round the spawn point) and
-- the road corridor stay empty: OutsideCamp checks every piece's footprint
-- (w by d, centred `ox`, `oz` off its origin in its own frame) against
-- WorldPlan before building it.
--
-- The camp is laid out in rings round the muster ground. Angles here are
-- degrees from the road (0, -Z) toward +X. Either side (80 to 150 degrees)
-- stands a company: an inner row of tents facing out and an outer row facing
-- in across a curved lane at radius 47, a radial lane through each row, the
-- company's cooking fire in the inner gap and its banner at the lane's head.
-- The commander's pavilion, banner and officers' tents fill the back, the
-- kitchen and the smithy either side of it. By the way in, the siege
-- workshop yard (catapult, carpenters' lean-to, stores, timber, watchtower)
-- is on the right and the horse lines with carts on the left.

export type Item = {
	kind: string,
	x: number,
	z: number,
	yaw: number?,
	face: string?,
	w: number,
	d: number,
	ox: number?,
	oz: number?,
	-- Tents: scale, canvas colour (1-5, else random), patches, a sagging ridge.
	s: number?,
	canvas: number?,
	patched: boolean?,
	sag: boolean?,
	-- Fires: what cooks on it, the one shadow-casting light, a tall smoke column.
	cook: string?,
	hero: boolean?,
	column: boolean?,
	-- Barrel groups: how many. Carts: "barrels" or "tarp".
	count: number?,
	load: string?,
}

export type Line = { points: { { number } }, width: number }
export type Patch = { x: number, z: number, r: number, count: number? }

local Layout = {}

-- Footprint (width along the piece's X, depth along its Z) and its centre
-- offset, by kind.
local SHAPES: { [string]: { w: number, d: number, ox: number?, oz: number? } } = {
	marquee = { w = 14.4, d = 20.8, oz = -1.7 },
	campfire = { w = 10, d = 11, oz = 0.5 },
	firewood = { w = 3.8, d = 3.6, oz = -0.6 },
	warBanner = { w = 4.2, d = 1.4 },
	commanderBanner = { w = 8, d = 8 },
	workshop = { w = 10, d = 8.4, oz = -0.6 },
	watchtower = { w = 8, d = 9.8, oz = 0.9 },
	catapult = { w = 10.6, d = 15.6, ox = 1.45, oz = 1.15 },
	siegeStores = { w = 13.6, d = 10.4, ox = 2.4, oz = -1.2 },
	lumber = { w = 11, d = 5.4, ox = 1.2, oz = 0.7 },
	weaponRack = { w = 5.6, d = 3.4, oz = -0.6 },
	barrels = { w = 7.8, d = 5.4 },
	crates = { w = 7.8, d = 6.2, oz = -0.32 },
	horseLine = { w = 18.6, d = 9.2, ox = -0.85, oz = -1.45 },
	smithy = { w = 10.6, d = 8.6 },
	latrine = { w = 7.4, d = 4.2, ox = 0.95, oz = 0.1 },
	laundry = { w = 8, d = 1.6 },
	hideRack = { w = 4.8, d = 4.6, oz = -1.3 },
	loot = { w = 6.9, d = 6, oz = -0.4 },
	cart = { w = 5, d = 10.8, oz = -2.3 },
}

local function item(kind: string, x: number, z: number, extra: { [string]: any }?): Item
	local shape = SHAPES[kind]
	local out: { [string]: any } = { kind = kind, x = x, z = z }
	if shape then
		out.w, out.d, out.ox, out.oz = shape.w, shape.d, shape.ox, shape.oz
	end
	for key, value in extra or {} do
		out[key] = value
	end
	return (out :: any) :: Item
end

-- A ridge tent `s` times the usual size (7.2 wide, 8.5 deep), its door at
-- its front; the footprint takes in the poles and the pegged guy ropes.
local function tent(x: number, z: number, yaw: number, s: number, extra: { [string]: any }?): Item
	local t = item("tent", x, z, extra)
	t.yaw, t.s = yaw, s
	t.w, t.d = 7.92 * s + 0.3, 11.7 * s + 0.9
	return t
end

-- Camp-local (x, z) at `r` studs out, `deg` degrees from the road.
local function polar(r: number, deg: number): (number, number)
	local a = math.rad(deg)
	return r * math.sin(a), -r * math.cos(a)
end

local function at(kind: string, r: number, deg: number, extra: { [string]: any }?): Item
	local x, z = polar(r, deg)
	return item(kind, x, z, extra)
end

local function tentAt(r: number, deg: number, face: string, s: number, extra: { [string]: any }?): Item
	local x, z = polar(r, deg)
	local t = tent(x, z, 0, s, extra)
	t.face = face
	return t
end

-- Radii of the company rows and the lane between them.
local INNER, LANE, OUTER = 38, 47, 56.5

-- One company on side `side` (1 right, -1 left): angles mirror, and each
-- side has its own tents' sizes, canvas and wear so the two differ.
local function company(items: { Item }, side: number, cook: string, tents: { { any } })
	for _, spec in tents do
		local r = if spec[1] == "inner" then INNER else OUTER
		local face = if spec[1] == "inner" then "out" else "in"
		table.insert(items, tentAt(r, side * spec[2], face, spec[3], spec[4]))
	end
	table.insert(items, at("campfire", INNER, side * 115, { face = "in", cook = cook, column = side == -1 }))
	table.insert(items, at("warBanner", LANE, side * 80, { face = "in" }))
	table.insert(items, at("barrels", LANE + 1, side * 121, { face = "in", count = 3 }))
end

local items: { Item } = {}

company(items, 1, "cauldron", {
	{ "inner", 86, 0.85 },
	{ "inner", 99, 0.9, { patched = true } },
	{ "inner", 132, 0.9, { sag = true } },
	{ "outer", 85, 0.95 },
	{ "outer", 97, 1, { canvas = 2 } },
	{ "outer", 109, 0.95, { sag = true } },
	{ "outer", 133, 0.95, { patched = true } },
	{ "outer", 145, 0.9 },
})
company(items, -1, "pot", {
	{ "inner", 86, 0.85, { patched = true } },
	{ "inner", 99, 0.9 },
	{ "inner", 132, 0.9 },
	{ "outer", 85, 0.9, { sag = true } },
	{ "outer", 97, 0.95 },
	{ "outer", 109, 1, { patched = true, canvas = 3 } },
	{ "outer", 133, 0.9 },
	{ "outer", 145, 0.95, { sag = true } },
})

for _, extra in
	{
		-- The back: the commander's pavilion facing the muster ground, its tall
		-- banner by the door, officers' tents either side and the loot.
		item("marquee", 0, 52, { yaw = 0 }),
		item("commanderBanner", 11, 35.5, { yaw = 0 }),
		tent(-15, 52.5, 0, 0.95, { canvas = 3 }),
		tent(15, 52.5, 0, 0.95, { canvas = 5 }),
		item("loot", -11.5, 36, { yaw = -15 }),

		-- The kitchen (back right): the spit roast over the main fire.
		at("campfire", 44, 150, { face = "in", cook = "spit", hero = true, column = true }),

		-- The smithy (back left).
		at("smithy", 44, -150, { face = "in" }),

		-- The siege workshop yard (front right): the catapult aimed at the castle,
		-- the carpenters' lean-to, stores, cut timber and the watchtower.
		at("catapult", 44, 38, { face = "gate" }),
		at("workshop", 55, 66, { face = "in" }),
		at("siegeStores", 57, 54, { face = "in" }),
		at("lumber", 38, 63, { face = "in" }),
		at("watchtower", 59, 24, { face = "out" }),
		at("weaponRack", 35.5, 74, { face = "in" }),

		-- The horse lines (front left): two rails, carts of hay and barrels.
		at("horseLine", 46, -39, { face = "in" }),
		at("horseLine", 46, -65, { face = "in" }),
		at("cart", 59, -52, { face = "in", load = "tarp" }),
		at("cart", 58, -27, { face = "in", load = "barrels" }),
		at("crates", 34.5, -52, { face = "in" }),
		at("latrine", 61, -76, { face = "in" }),

		-- The laundry and hides in the outer rows' gaps.
		at("laundry", OUTER, 121, { face = "in" }),
		at("hideRack", OUTER, -121, { face = "in" }),
	}
do
	table.insert(items, extra)
end

Layout.ITEMS = items

-- Points every `step` degrees along an arc at radius r from a to b degrees.
local function arc(r: number, a: number, b: number, step: number): { { number } }
	local points = {}
	local n = math.max(1, math.ceil(math.abs(b - a) / step))
	for i = 0, n do
		local x, z = polar(r, a + (b - a) * i / n)
		table.insert(points, { x, z })
	end
	return points
end

local function radial(deg: number, r0: number, r1: number): { { number } }
	local x0, z0 = polar(r0, deg)
	local x1, z1 = polar(r1, deg)
	return { { x0, z0 }, { x1, z1 } }
end

-- Trodden lanes (camp-local polylines): each company's curved lane and the
-- radial lanes through its rows, and paths to the pavilion, the kitchen,
-- the smithy, the yard and the horse lines.
Layout.PATHS = {
	{ points = arc(LANE, 78, 150, 8), width = 5 },
	{ points = arc(LANE, -78, -150, 8), width = 5 },
	{ points = radial(115, 31, LANE), width = 3.5 },
	{ points = radial(-115, 31, LANE), width = 3.5 },
	{ points = radial(121, LANE, 63), width = 3 },
	{ points = radial(-121, LANE, 63), width = 3 },
	{ points = { { 0, 31 }, { 0.5, 40 } }, width = 4 },
	{ points = radial(150, 31, 38), width = 3.5 },
	{ points = radial(-150, 31, 38), width = 3.5 },
	{ points = arc(33, 25, 72, 9), width = 4 },
	{ points = arc(35, -24, -75, 9), width = 4 },
} :: { Line }

-- Wet, churned mud: by the way in, under the horse lines, by the fires and
-- the kitchen, the smithy's quench barrel and the latrine.
local mud: { Patch } = { { x = 0, z = -62, r = 6 }, { x = 1, z = -47, r = 5 }, { x = 6, z = -20, r = 6 } }
for _, spot in
	{
		{ 42, -39, 5 },
		{ 42, -65, 5 },
		{ 49, -52, 3.5 },
		{ 37, 150, 3 },
		{ 37, -150, 3 },
		{ 33, 115, 2.5 },
		{ 33, -115, 2.5 },
		{ 58, -76, 2.5 },
		{ 40, 40, 3 },
	}
do
	local x, z = polar(spot[1], spot[2])
	table.insert(mud, { x = x, z = z, r = spot[3] })
end
Layout.MUD = mud

-- Wheel ruts (a pair of tracks 4.4 apart) along the way in and to the carts.
local rutA = { polar(52, -27) }
local rutB = { polar(52, -54) }
Layout.RUTS = {
	{ points = { { 0, -76 }, { 0, -60 }, { 0.6, -44 }, { 0, -31 } }, width = 4.4 },
	{ points = { { 0, -63 }, { -8, -58.5 }, { -14, -48 }, { rutA[1], rutA[2] } }, width = 4.4 },
	{ points = { { -14, -48 }, { -30, -52 }, { rutB[1], rutB[2] } }, width = 4.4 },
} :: { Line }

-- Trampled earth, in several tones, over most of the ground the soldiers
-- use: the muster ground, each company's rows, the back and the yard.
local trampled: { Patch } = { { x = 0, z = 0, r = 26 }, { x = 0, z = 44, r = 9 } }
for _, spot in
	{
		{ 42, 92, 8 },
		{ 50, 112, 9 },
		{ 44, 138, 8 },
		{ 42, -92, 8 },
		{ 50, -112, 9 },
		{ 44, -138, 8 },
		{ 46, 44, 10 },
		{ 52, 62, 7 },
		{ 46, -52, 10 },
		{ 40, 160, 6 },
		{ 40, -160, 6 },
	}
do
	local x, z = polar(spot[1], spot[2])
	table.insert(trampled, { x = x, z = z, r = spot[3] })
end
Layout.TRAMPLED = trampled

-- The last tufts of grass, where few feet go: against the stockade and in
-- the corners behind the rows (count tufts within r).
local grass: { Patch } = {}
for deg = 26, 334, 22 do
	local x, z = polar(63, deg)
	table.insert(grass, { x = x, z = z, r = 4, count = 5 })
end
Layout.GRASS = grass

-- Loose straw round the horse lines, the kitchen, the carts, the lanes and
-- the muster ground (count wisps within r).
local straw: { Patch } = { { x = 0, z = 0, r = 22, count = 10 } }
for _, spot in
	{
		{ 44, -39, 6, 12 },
		{ 44, -65, 6, 12 },
		{ 56, -52, 4, 6 },
		{ 44, 150, 5, 6 },
		{ LANE, 105, 8, 6 },
		{ LANE, -105, 8, 6 },
		{ 46, 44, 6, 5 },
	}
do
	local x, z = polar(spot[1], spot[2])
	table.insert(straw, { x = x, z = z, r = spot[3], count = spot[4] })
end
Layout.STRAW = straw

return Layout
