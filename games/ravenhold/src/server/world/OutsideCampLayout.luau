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
-- WorldPlan before building it. Tents stand in rows along two side lanes,
-- the commander's marquee at the back with officers' tents and the loot;
-- the kitchen and smithy behind, the siege yard and watchtower by the gate
-- on one side, the horse line, carts and latrine on the other.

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

Layout.ITEMS = {
	-- The right lane: two rows of tents facing each other across it.
	tent(37, -8.6, 180, 1),
	tent(47.6, -9, 176, 1.1, { patched = true }),
	tent(57.4, -8.4, 184, 0.9),
	tent(37.6, 8.8, 0, 1.05, { sag = true }),
	tent(48.4, 9.4, 4, 1.2),
	item("laundry", 58.4, 9, { yaw = 90 }),
	-- The left lane.
	tent(-37.4, -8.8, 180, 1.05),
	tent(-48, -8.6, 184, 0.95, { sag = true }),
	tent(-58, -8.2, 178, 0.9, { patched = true }),
	tent(-38, 8.8, 0, 1.1, { patched = true }),
	tent(-49, 9, -4, 1),
	item("hideRack", -58.6, 8.6, { yaw = -90 }),

	-- The back: the commander's marquee facing the muster ground, officers'
	-- tents either side, the commander's tall banner and the loot.
	item("marquee", 0, 51, { yaw = 0 }),
	tent(-14.5, 50.5, 0, 0.95, { canvas = 3 }),
	tent(14.5, 50.5, 0, 0.95, { canvas = 5 }),
	item("commanderBanner", 11.5, 37.5, { yaw = 0 }),
	item("loot", -12.5, 39.5, { yaw = -15 }),
	item("warBanner", 18.5, 33, { face = "in" }),
	item("warBanner", -18.5, 33, { face = "in" }),

	-- The kitchen (back right): a spit roast over the main fire, tents
	-- round it, firewood, barrels and stores.
	item("campfire", 30, 31, { yaw = 200, cook = "spit", hero = true, column = true }),
	tent(42.6, 27, 90, 1),
	tent(27, 45, 0, 1, { patched = true }),
	tent(40.4, 41.4, 45, 0.95, { sag = true }),
	item("firewood", 20.4, 27.6, { yaw = 30 }),
	item("barrels", 34, 19.5, { yaw = 10, count = 4 }),
	item("crates", 55, 22, { yaw = -70 }),

	-- The smithy (back left), its cauldron fire, a tent and a tarped cart of
	-- charcoal and iron.
	item("smithy", -41, 33, { face = "in" }),
	item("campfire", -25, 28.5, { yaw = 150, cook = "cauldron", column = true }),
	tent(-25, 45.5, 0, 1.05, { sag = true }),
	item("barrels", -34, 42.2, { yaw = -20, count = 3 }),
	item("cart", -53, 24, { yaw = 22, load = "tarp" }),

	-- The horse line, carts by the gate, a fire and the latrine (front left).
	item("horseLine", -41, -35, { face = "in" }),
	item("campfire", -28, -26, { yaw = 40, cook = "pot", column = true }),
	item("latrine", -54, -20, { face = "in" }),
	item("cart", -22, -49, { yaw = 12, load = "barrels" }),
	item("barrels", -30, -46.5, { yaw = 20, count = 3 }),
	item("crates", -40.5, -19.2, { yaw = 15 }),
	item("weaponRack", -24, -36, { face = "in" }),

	-- The siege yard and watchtower (front right), by the way in.
	item("catapult", 21.5, -47, { face = "gate" }),
	item("watchtower", 42, -42, { face = "out" }),
	item("siegeStores", 46, -24, { yaw = 0 }),
	item("lumber", 31, -25, { yaw = 70 }),
	item("weaponRack", 24, -33, { face = "in" }),
	item("barrels", 32.5, -35.5, { yaw = -10, count = 5 }),

	-- War banners either side of the road where it enters.
	item("warBanner", 16, -36, { yaw = 0 }),
	item("warBanner", -16, -36, { yaw = 0 }),
} :: { Item }

-- Trodden footpaths (camp-local polylines) from the muster ground to each
-- cluster and along the lanes.
Layout.PATHS = {
	{ points = { { 31, 0 }, { 46, 0.5 }, { 62, 0 } }, width = 4.5 },
	{ points = { { -31, 0 }, { -46, -0.5 }, { -62, 0 } }, width = 4.5 },
	{ points = { { 0, 31 }, { 0.5, 39 } }, width = 4 },
	{ points = { { 21, 21 }, { 26, 26 } }, width = 3.5 },
	{ points = { { -22, 21 }, { -33, 29 } }, width = 3.5 },
	{ points = { { 24, -19 }, { 38, -26 } }, width = 3.5 },
	{ points = { { -23, -21 }, { -33, -30 } }, width = 3.5 },
} :: { Line }

-- Wet, churned mud: by the way in, on the muster ground, where the horses
-- stand, by the fires, the quench barrel and the latrine.
Layout.MUD = {
	{ x = 0, z = -62, r = 6 },
	{ x = 1, z = -47, r = 5 },
	{ x = 6, z = -20, r = 6 },
	{ x = -9, z = 8, r = 5 },
	{ x = 13, z = 14, r = 4 },
	{ x = -36, z = -29, r = 5 },
	{ x = -43, z = -27, r = 3.5 },
	{ x = 29, z = 24, r = 3 },
	{ x = -22, z = 22, r = 3 },
	{ x = -36, z = 30, r = 2.5 },
	{ x = -50, z = -17, r = 2.5 },
} :: { Patch }

-- Wheel ruts (a pair of tracks 4.4 apart) along the way in and to the carts.
Layout.RUTS = {
	{ points = { { 0, -76 }, { 0, -60 }, { 0.6, -44 }, { 0, -31 } }, width = 4.4 },
	{ points = { { 0, -63 }, { -8, -58.5 }, { -15, -54 }, { -20.5, -50.5 } }, width = 4.4 },
	{ points = { { -31, 18 }, { -42, 20 }, { -51, 22.5 } }, width = 4.4 },
} :: { Line }

-- Loose straw scattered round the horse line, the kitchen, the carts, the
-- lanes and the muster ground (count wisps within r).
Layout.STRAW = {
	{ x = -38, z = -31, r = 6, count = 14 },
	{ x = 29, z = 27, r = 5, count = 6 },
	{ x = -20, z = -45, r = 4, count = 6 },
	{ x = 0, z = 0, r = 22, count = 10 },
	{ x = 45, z = 0, r = 9, count = 7 },
	{ x = -45, z = 0, r = 9, count = 7 },
	{ x = 36, z = -30, r = 6, count = 5 },
	{ x = 0, z = 38, r = 4, count = 4 },
	{ x = -50, z = 22, r = 4, count = 4 },
} :: { Patch }

return Layout
