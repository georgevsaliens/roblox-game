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
-- stands a company: an outer row of tents facing in across a curved lane at
-- radius 48, and on the inner side a few tents and the company's yard. The
-- two companies differ: the right one (a cauldron on its fire) keeps its yard
-- at the back by the kitchen, with its arms, armour and grindstone; the left
-- one (a pot on its fire) keeps its yard at the front by the horse lines,
-- with its butcher's block and a second cauldron, its tents pitched less
-- squarely and a cart parked in its lane. The commander's pavilion, banners
-- and officers' tents fill the back, the kitchen and the smithy either side
-- of it. By the way in, the siege workshop yard (catapult, carpenters'
-- lean-to, stores, timber, watchtower) is on the right and the horse lines
-- with carts and a trough on the left. A few pieces stand in only one camp
-- (`camp`), so the east camp is not quite the west one mirrored.

export type Item = {
	kind: string,
	x: number,
	z: number,
	yaw: number?,
	face: string?,
	-- Degrees added to a face = "in" / "out" turn, to pitch a tent askew.
	turn: number?,
	-- "west" or "east": built in that camp only.
	camp: string?,
	w: number,
	d: number,
	ox: number?,
	oz: number?,
	-- Tents: scale, canvas colour (1-6, else a pale one), patches, a sagging ridge.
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

-- A soldier's ridge tent at scale 1: half its width at the eaves, its ridge
-- height, its length and how far out its guy ropes are pegged beyond the
-- poles. OutsideCampTents builds from these.
Layout.TENT = { halfWidth = 3.9, height = 7.6, length = 9.5, guy = 1.2 }

-- Footprint (width along the piece's X, depth along its Z) and its centre
-- offset, by kind.
local SHAPES: { [string]: { w: number, d: number, ox: number?, oz: number? } } = {
	marquee = { w = 19.6, d = 27.8, oz = -2.1 },
	campfire = { w = 10, d = 11, oz = 0.5 },
	firewood = { w = 3.8, d = 3.6, oz = -0.6 },
	warBanner = { w = 4.2, d = 2.6 },
	commanderBanner = { w = 8, d = 8 },
	workshop = { w = 12.1, d = 8.4, ox = 1.03, oz = -0.6 },
	watchtower = { w = 8, d = 9.8, oz = 0.9 },
	catapult = { w = 10.6, d = 15.6, ox = 1.45, oz = 1.15 },
	siegeStores = { w = 13.6, d = 10.4, ox = 2.4, oz = -1.2 },
	lumber = { w = 11.3, d = 5.4, ox = 1.1, oz = 0.7 },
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
	-- OutsideCampClutter.
	cookPot = { w = 4.8, d = 4.8 },
	armsStand = { w = 5, d = 3.2, oz = -0.4 },
	armourRack = { w = 3.6, d = 2.6, oz = -0.3 },
	grindstone = { w = 2.4, d = 2.2 },
	trough = { w = 7.4, d = 2.8, oz = -0.3 },
	stores = { w = 5.8, d = 4.6, oz = 0.1 },
	butcher = { w = 5.2, d = 4, oz = -0.2 },
	bedrolls = { w = 3.6, d = 3.4, oz = 0.3 },
	kindling = { w = 3, d = 2.6 },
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

-- A ridge tent `s` times Layout.TENT, its door at its front; the footprint
-- takes in the poles, the pegged guy ropes and the thrown-back flap.
local function tent(x: number, z: number, yaw: number, s: number, extra: { [string]: any }?): Item
	local t = item("tent", x, z, extra)
	local size = Layout.TENT
	t.yaw, t.s = yaw, s
	t.w = 2 * size.halfWidth * 1.1 * s + 0.3
	t.d = (size.length + 2 * size.guy) * s + 1.6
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

-- Radii of the inner tents, the lane and the outer row.
local INNER, LANE, OUTER = 39, 48, 57.5

-- Tents of one company: { "inner" | "outer", degrees, scale, extra? }, with
-- an optional radius change and turn in the extra.
local function tents(items: { Item }, specs: { { any } })
	for _, spec in specs do
		local extra = spec[4] or {}
		local r = (if spec[1] == "inner" then INNER else OUTER) + (extra.dr or 0)
		local face = if spec[1] == "inner" then "out" else "in"
		extra.dr = nil
		table.insert(items, tentAt(r, spec[2], face, spec[3], extra))
	end
end

local items: { Item } = {}

-- The right company: tidy rows, its yard at the back.
tents(items, {
	{ "inner", 86.5, 1 },
	{ "inner", 101.5, 0.95, { patched = true } },
	{ "outer", 84, 1 },
	{ "outer", 96, 1.05, { canvas = 5 } },
	{ "outer", 108, 0.95, { sag = true } },
	{ "outer", 132, 1, { patched = true } },
	{ "outer", 144, 0.95 },
})
-- The left company: pitched less squarely, its yard at the front.
tents(items, {
	{ "inner", -120, 0.95, { turn = 5, dr = 0.6 } },
	{ "inner", -136, 1, { patched = true, turn = -4 } },
	{ "outer", -82, 0.95, { turn = -3 } },
	{ "outer", -94, 1, { sag = true, dr = -0.6 } },
	{ "outer", -107, 1.05, { canvas = 6, turn = 4 } },
	{ "outer", -126, 0.95, { dr = 0.4 } },
	{ "outer", -139, 1, { patched = true, sag = true, turn = -3 } },
})

for _, extra in
	{
		-- The right company's yard: the fire with a cauldron, firewood, a
		-- grindstone, a stand of spears and shields and a rack of armour;
		-- washing (hides in the east camp) in the gap in the outer row, and
		-- bedrolls and stores in the lane.
		at("campfire", INNER, 121, { face = "in", cook = "cauldron", column = true }),
		at("firewood", 44, 132, { face = "in" }),
		at("grindstone", 34, 111, { face = "in" }),
		at("armsStand", 36, 137, { face = "in" }),
		at("armourRack", 43.5, 140, { face = "in" }),
		at("laundry", OUTER, 120, { face = "in", camp = "west" }),
		at("hideRack", OUTER, 120, { face = "in", camp = "east" }),
		at("bedrolls", 47.5, 91, { face = "in", turn = 90 }),
		at("bedrolls", 47.5, 138, { face = "in", turn = 95 }),
		at("stores", LANE, 126, { face = "in" }),
		at("warBanner", LANE, 79, { face = "in" }),

		-- The left company's yard: the fire with a pot, a second cauldron on a
		-- tripod, the butcher's block, kindling and firewood, hides (washing in
		-- the east camp) in the outer row's gap, and bedrolls, stores and a
		-- cart parked along the lane.
		at("campfire", INNER, -100, { face = "in", cook = "pot", column = true }),
		at("cookPot", 44, -111, { face = "in" }),
		at("butcher", 38, -84, { face = "in" }),
		at("kindling", 44, -90.5, { face = "in" }),
		at("firewood", 44, -84, { face = "in" }),
		at("hideRack", OUTER, -116.5, { face = "in", camp = "west" }),
		at("laundry", OUTER, -116.5, { face = "in", camp = "east" }),
		at("bedrolls", 47.5, -102, { face = "in", turn = -80 }),
		at("stores", LANE, -89, { face = "in" }),
		at("cart", LANE, -128, { face = "in", turn = 90, load = "tarp" }),
		at("warBanner", LANE, -80, { face = "in" }),

		-- The back: the commander's pavilion facing the muster ground, his tall
		-- banner and the loot before it, officers' tents either side.
		item("marquee", 0, 53, { yaw = 0 }),
		item("commanderBanner", -7, 35.5, { yaw = 0 }),
		tent(-15, 52.5, 0, 1.1, { canvas = 2 }),
		tent(15, 52.5, 0, 1.1, { canvas = 4 }),
		item("loot", 12, 35, { yaw = 15 }),

		-- The kitchen (back right): the spit roast over the main fire, and
		-- barrels.
		at("campfire", 44, 150, { face = "in", cook = "spit", hero = true, column = true }),
		at("barrels", 57, 154, { face = "in", count = 2 }),

		-- The smithy (back left), and sacks of charcoal by it.
		at("smithy", 44, -150, { face = "in" }),
		at("stores", 55, -153, { face = "in", camp = "west" }),
		at("barrels", 55, -153, { face = "in", count = 2, camp = "east" }),

		-- The siege workshop yard (front right): the catapult aimed at the castle,
		-- the carpenters' lean-to, stores, cut timber and the watchtower.
		at("catapult", 44, 38, { face = "gate" }),
		at("workshop", 55, 66, { face = "in" }),
		at("siegeStores", 57, 52, { face = "in" }),
		at("lumber", 38, 63, { face = "in" }),
		at("watchtower", 59, 24, { face = "out" }),
		at("weaponRack", 34, 74, { face = "in" }),

		-- The horse lines (front left): two rails, a trough, carts of hay and
		-- barrels.
		at("horseLine", 46, -39, { face = "in" }),
		at("horseLine", 46, -65, { face = "in" }),
		at("trough", 36.5, -38.5, { face = "in" }),
		at("cart", 59, -52, { face = "in", load = "tarp" }),
		at("cart", 58, -27, { face = "in", load = "barrels", camp = "west" }),
		at("stores", 58, -28, { face = "in", camp = "east" }),
		at("crates", 34.5, -52, { face = "in" }),
		at("latrine", 61.5, -71, { face = "in" }),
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
	{ points = radial(112, 31, LANE), width = 3.5 },
	{ points = radial(-113, 31, 41), width = 3.5 },
	{ points = radial(120, LANE, 63), width = 3 },
	{ points = radial(-116.5, LANE, 63), width = 3 },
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
		{ 33, 121, 2.5 },
		{ 33, -100, 2.5 },
		{ 37, -84, 2 },
		{ 58.5, -71, 2.5 },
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
local trampled: { Patch } = { { x = 0, z = 0, r = 26 }, { x = 0, z = 41, r = 9 } }
for _, spot in
	{
		{ 42, 92, 8 },
		{ 50, 112, 9 },
		{ 40, 128, 9 },
		{ 40, -96, 9 },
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
		{ 41, 130, 5, 4 },
		{ 40, -88, 5, 4 },
		{ 46, 44, 6, 5 },
	}
do
	local x, z = polar(spot[1], spot[2])
	table.insert(straw, { x = x, z = z, r = spot[3], count = spot[4] })
end
Layout.STRAW = straw

return Layout
