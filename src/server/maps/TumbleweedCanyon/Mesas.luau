--!strict
-- The canyon itself: striped red-orange mesas that wall the map into routes, the
-- ring of tall cliffs just outside the invisible walls, and four launch pads that
-- throw you onto mesa tops. Returns the target spots on the mesa tops.
--
-- Climbable by ramp (path colour): W1 and W2 (the rope-bridge pair), the balloon
-- mesa NE1 and the great north-west mesa M1. Reachable by launch pad: spires A, B,
-- C and D (22 high). The mine mesa lives in Mine.luau. The rest are scenery.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)

local V = Vector3.new
local M = Enum.Material

local Mesas = {}

type Climb = { cx: number, cz: number, rise: number, run: number, dx: number, dz: number }

-- Face-centre height above a mesa top for each tier, so the disc clears the floor.
local LIFT: { [string]: number } = { Common = 3.1, Rare = 2.8, Epic = 2.3, Legendary = 2.2 }

local function topSpot(
	spots: { Build.Spot },
	tier: Build.Tier,
	x: number,
	z: number,
	h: number,
	lookX: number,
	lookZ: number,
	motion: Build.Motion?
)
	local y = h + LIFT[tier]
	local post: boolean? = true
	if motion then
		post = nil
		if motion.kind == "bob" then
			y += motion.amount
		end
	end
	Kit.spot(spots, tier, x, y, z, lookX, lookZ, post, motion)
end

-- Loose boulders around a rectangle's foot.
local function boulders(parent: Instance, x0: number, x1: number, z0: number, z1: number, count: number)
	local rng = Kit.rng
	local c = Kit.ctx(Build.model("Boulders", parent), 0, 0)
	for _ = 1, count do
		local onX = rng:NextNumber() < 0.5
		local x, z
		if onX then
			x = rng:NextNumber(x0, x1)
			z = if rng:NextNumber() < 0.5 then z0 - rng:NextNumber(1, 3) else z1 + rng:NextNumber(1, 3)
		else
			z = rng:NextNumber(z0, z1)
			x = if rng:NextNumber() < 0.5 then x0 - rng:NextNumber(1, 3) else x1 + rng:NextNumber(1, 3)
		end
		local s = rng:NextNumber(2.5, 6)
		local rock = Kit.tilt(
			c,
			x,
			s * 0.3,
			z,
			s,
			s * rng:NextNumber(0.6, 1),
			s * rng:NextNumber(0.8, 1.2),
			rng:NextNumber(-15, 15),
			rng:NextNumber(0, 90),
			rng:NextNumber(-15, 15),
			Layout.ROCK[rng:NextInteger(1, #Layout.ROCK)],
			nil
		)
		rock.CanCollide = false
	end
end

local function climb(parent: Instance, r: Climb)
	Kit.ramp(parent, r.cx, 0, r.cz, 8, r.rise, r.run, r.dx, r.dz, Layout.SAND_PATH, M.Sandstone)
	-- Low rock curbs along both edges keep the path readable.
	for _, side in { -1, 1 } do
		local ox, oz = -r.dz * side * 4.6, r.dx * side * 4.6
		local c = Kit.ctx(parent, r.cx + ox, r.cz + oz, 0)
		local length = r.run
		local alongX = r.dx ~= 0
		Kit.ghost(
			Kit.box(c, 0, 0, 0, if alongX then length else 1.2, 0.8, if alongX then 1.2 else length, Layout.ROCK[5])
		)
	end
end

local function mesa(
	parent: Instance,
	name: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	h: number,
	free: Kit.Free,
	jitter: number,
	rocks: number
)
	local model = Build.model(name, parent)
	Kit.strata(model, x0, x1, z0, z1, 0, h, Layout.ROCK, free, jitter, nil)
	if rocks > 0 then
		boulders(model, x0, x1, z0, z1, rocks)
	end
end

-- Big scenery mesas that are not climbable. {name, x0, x1, z0, z1, height}
local SCENERY = {
	{ "Mesa NE", 135, 195, -190, -130, 60 },
	{ "Mesa East", 168, 196, -25, 55, 48 },
	{ "Mesa SE", 145, 195, 135, 195, 56 },
	{ "Mesa SW", -185, -100, 135, 190, 50 },
	{ "Mesa West", -196, -172, -25, 25, 42 },
	{ "Mesa South", -40, 40, 175, 196, 40 },
	{ "Mesa North", -70, -20, -192, -150, 44 },
	{ "Butte East", 112, 128, -40, -20, 20 },
	{ "Butte Mid", -38, -22, 72, 88, 18 },
	{ "Butte Rail", 142, 158, 62, 78, 28 },
	{ "Butte Oasis", -138, -122, 97, 113, 24 },
	{ "Butte Lane", 86, 104, -54, -38, 16 },
}

-- Rocks standing alone on the plain, for cover and for a little scenery.
local function standingStones(parent: Instance)
	local model = Build.model("Stones", parent)
	local rng = Kit.rng
	local c = Kit.ctx(model, 0, 0)
	local placed = 0
	local tries = 0
	while placed < 70 and tries < 800 do
		tries += 1
		local x, z = rng:NextNumber(-190, 190), rng:NextNumber(-190, 190)
		if Layout.isFree(x, z, 6) then
			placed += 1
			local h = rng:NextNumber(3, 9)
			local w = rng:NextNumber(3, 7)
			local yaw = rng:NextNumber(0, 90)
			Kit.tilt(
				c,
				x,
				h / 2 - 0.3,
				z,
				w,
				h,
				w * rng:NextNumber(0.7, 1.1),
				0,
				yaw,
				0,
				Layout.ROCK[rng:NextInteger(1, 7)]
			)
			if rng:NextNumber() < 0.6 then
				local w2 = w * 0.6
				Kit.tilt(c, x + 1, h + 0.8, z, w2, 2, w2, 0, yaw + 20, 0, Layout.PALE_ROCK[rng:NextInteger(1, 4)])
			end
		end
	end
end

-- Hoodoos: tall rock pillars with a wider cap, scattered over the open plain.
local function hoodoos(parent: Instance)
	local model = Build.model("Hoodoos", parent)
	local rng = Kit.rng
	local c = Kit.ctx(model, 0, 0)
	local placed, tries = 0, 0
	while placed < 26 and tries < 600 do
		tries += 1
		local x, z = rng:NextNumber(-188, 188), rng:NextNumber(-188, 188)
		if Layout.isFree(x, z, 8) then
			placed += 1
			local base = rng:NextNumber(4, 6)
			local h1, h2 = rng:NextNumber(6, 10), rng:NextNumber(3, 6)
			local yaw = rng:NextNumber(0, 90)
			local pal = Layout.ROCK
			Kit.tilt(c, x, h1 / 2, z, base, h1, base * 0.9, 0, yaw, 0, pal[rng:NextInteger(1, 7)], nil)
			Kit.tilt(c, x, h1 + h2 / 2, z, base * 0.65, h2, base * 0.6, 0, yaw + 15, 0, pal[rng:NextInteger(1, 7)], nil)
			Kit.tilt(
				c,
				x,
				h1 + h2 + 1.1,
				z,
				base * 1.4,
				2.2,
				base * 1.3,
				0,
				yaw + 30,
				0,
				Layout.PALE_ROCK[rng:NextInteger(1, 4)],
				nil
			)
		end
	end
end

-- The ring of cliffs just outside the invisible walls, so the edge of the world is
-- rock, not void. Each side is a row of tall striped blocks of different heights.
local function ring(parent: Instance)
	local model = Build.model("Cliffs", parent)
	local rng = Kit.rng
	for side = 0, 3 do
		local span = if side < 2 then 244 else 204
		local t = -span
		local base = rng:NextNumber(55, 100)
		while t < span - 1 do
			local width = math.min(rng:NextNumber(24, 44), span - t)
			local h = math.clamp(base + rng:NextNumber(-30, 30), 42, 118)
			base = h
			local depth0 = 202 + rng:NextNumber(0, 8)
			local a0, a1 = t - 2, t + width + 2
			local d1 = 240
			if side == 0 then -- north: z negative
				Kit.strata(model, a0, a1, -d1, -depth0, 0, h, Layout.ROCK, { pz = true }, 7, nil)
			elseif side == 1 then -- south
				Kit.strata(model, a0, a1, depth0, d1, 0, h, Layout.ROCK, { nz = true }, 7, nil)
			elseif side == 2 then -- west
				Kit.strata(model, -d1, -depth0, a0, a1, 0, h, Layout.ROCK, { px = true }, 7, nil)
			else -- east
				Kit.strata(model, depth0, d1, a0, a1, 0, h, Layout.ROCK, { nx = true }, 7, nil)
			end
			t += width
		end
	end
	-- A few tall spires standing out from the walls.
	local spires = {
		{ -120, -206 },
		{ 60, -208 },
		{ 206, 90 },
		{ 208, -70 },
		{ -208, 70 },
		{ 100, 210 },
		{ -60, 208 },
		{ -210, -90 },
	}
	for _, s in spires do
		local h = rng:NextNumber(60, 100)
		local w = rng:NextNumber(10, 16)
		Kit.strata(model, s[1] - w / 2, s[1] + w / 2, s[2] - w / 2, s[2] + w / 2, 0, h, Layout.ROCK, {}, 0, nil)
	end
end

local function launchPads(parent: Instance)
	local model = Build.model("Launch pads", parent)
	for _, p in Layout.PADS do
		Build.launchPad(model, CFrame.lookAt(V(p.x, 0, p.z), p.face), p.power)
	end
end

function Mesas.build(parent: Model): { Build.Spot }
	local area = Build.model("Mesas", parent)
	local spots: { Build.Spot } = {}

	for _, def in SCENERY do
		mesa(
			area,
			def[1] :: string,
			def[2] :: number,
			def[3] :: number,
			def[4] :: number,
			def[5] :: number,
			def[6] :: number,
			{
				nx = true,
				px = true,
				nz = true,
				pz = true,
			},
			3,
			6
		)
	end

	-- Climbable mesas (their ramp side stays flush).
	mesa(area, "Bridge mesa W1", -165, -125, -70, -30, 30, { nx = true, nz = true, pz = true }, 2.5, 8)
	climb(area, { cx = -102.5, cz = -50, rise = 30, run = 45, dx = -1, dz = 0 })
	mesa(area, "Bridge mesa W2", -165, -125, 30, 70, 30, { nx = true, nz = true, pz = true }, 2.5, 8)
	climb(area, { cx = -102.5, cz = 50, rise = 30, run = 45, dx = -1, dz = 0 })
	mesa(area, "Balloon mesa", 105, 155, -110, -70, 32, { px = true, nz = true, pz = true }, 2.5, 8)
	climb(area, { cx = 82.5, cz = -90, rise = 32, run = 45, dx = 1, dz = 0 })
	mesa(area, "Great mesa", -180, -80, -160, -110, 34, { nx = true, nz = true, pz = true }, 3, 10)
	climb(area, { cx = -52, cz = -135, rise = 34, run = 56, dx = -1, dz = 0 })

	-- Launch-pad mesas (22 high, flat tops).
	local all: Kit.Free = { nx = true, px = true, nz = true, pz = true }
	mesa(area, "Spire A", -50, -30, -88, -68, 22, all, 1.5, 0)
	mesa(area, "Table B", 95, 115, 54, 74, 22, all, 1.5, 0)
	mesa(area, "Butte C", -115, -95, -34, -14, 22, all, 1.5, 0)
	mesa(area, "Table D", 50, 70, 140, 160, 22, all, 1.5, 0)

	standingStones(area)
	hoodoos(area)
	ring(area)
	launchPads(area)

	-- Pad mesas: far side from the pad, away from where you land.
	topSpot(spots, "Common", -44, -83, 22, -44, -50)
	topSpot(spots, "Rare", -35, -82, 22, -35, -50, Kit.slide(4, 4.5))
	topSpot(spots, "Common", 100, 70, 22, 100, 40)
	topSpot(spots, "Epic", 108, 68, 22, 108, 40, Kit.bob(1.5, 3))
	topSpot(spots, "Common", -109, -28, 22, -109, 0)
	topSpot(spots, "Common", 55, 155, 22, 55, 120)
	topSpot(spots, "Rare", 63, 154, 22, 63, 120, Kit.slide(3.5, 4))
	-- Bridge mesas.
	topSpot(spots, "Common", -156, -60, 30, -120, -60)
	topSpot(spots, "Epic", -150, -42, 30, -120, -42, Kit.bob(2, 3.2))
	topSpot(spots, "Common", -156, 60, 30, -120, 60)
	topSpot(spots, "Rare", -152, 42, 30, -120, 42, Kit.slide(5, 4.5))
	-- Balloon mesa and great mesa.
	topSpot(spots, "Common", 118, -102, 32, 80, -102)
	topSpot(spots, "Rare", 124, -78, 32, 80, -78, Kit.slide(4, 4))
	topSpot(spots, "Common", -100, -122, 34, -100, -80)
	topSpot(spots, "Epic", -130, -140, 34, -130, -100, Kit.bob(2, 3.5))
	topSpot(spots, "Common", -165, -120, 34, -165, -80)
	return spots
end

return Mesas
