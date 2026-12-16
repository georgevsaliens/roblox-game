--!strict
-- The old mine, north of the street. The mine mesa (x -5..65, z -165..-115, 38
-- high) has a 12-wide, 10-tall tunnel straight through it at x 24..36, lined with
-- timber frames, with a mine-cart track running in from the town and out the
-- north side. A long ramp on the east face (x 65..120, z -144..-136) climbs to the
-- top, where a wooden headframe stands. Targets: four in the tunnel, one at the
-- north mouth, three on top.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

local Mine = {}

local X0, X1, Z0, Z1, H = -5, 65, -165, -115, 38
local TUNNEL0, TUNNEL1, TUNNEL_H = 24, 36, 10
local TIMBER = Color3.fromRGB(150, 100, 62)
local TIMBER_DARK = Color3.fromRGB(112, 74, 48)
local GOLD = Color3.fromRGB(255, 208, 70)
local ORE = Color3.fromRGB(110, 110, 124)

local function rock(parent: Instance)
	local model = Build.model("Mine mesa", parent)
	Kit.strata(model, X0, TUNNEL0, Z0, Z1, 0, H, Layout.ROCK, { nx = true, nz = true, pz = true }, 2, nil)
	Kit.strata(model, TUNNEL1, X1, Z0, Z1, 0, H, Layout.ROCK, { nz = true, pz = true }, 2, nil)
	Kit.strata(model, TUNNEL0, TUNNEL1, Z0, Z1, TUNNEL_H, H, Layout.ROCK, { nz = true, pz = true }, 2, nil)
	Kit.ramp(model, 92.5, 0, -140, 8, H, 55, -1, 0, Layout.SAND_PATH, M.Sandstone)
	local c = Kit.ctx(model, 92.5, -140)
	for _, side in { -1, 1 } do
		Kit.ghost(Kit.box(c, 0, 0, side * 4.6, 55, 0.8, 1.2, Layout.ROCK[5]))
	end
end

-- A timber support frame across the tunnel at depth z (local to the tunnel).
local function frame(c: Kit.Ctx, z: number, lit: boolean)
	for _, x in { -5.4, 5.4 } do
		Kit.box(c, x, 0, z, 1, TUNNEL_H - 0.8, 1, TIMBER, M.Wood)
	end
	Kit.box(c, 0, TUNNEL_H - 0.8, z, 12, 0.8, 1.2, TIMBER_DARK, M.Wood)
	Kit.ghost(Kit.beam(c, Vector3.new(-5.4, 7, z), Vector3.new(-3.2, TUNNEL_H - 0.8, z), 0.5, TIMBER, M.Wood))
	Kit.ghost(Kit.beam(c, Vector3.new(5.4, 7, z), Vector3.new(3.2, TUNNEL_H - 0.8, z), 0.5, TIMBER, M.Wood))
	if lit then
		Kit.lamp(c, 4.6, 7.6, z, 18)
	end
end

local function cart(c: Kit.Ctx, x: number, z: number, loaded: boolean)
	local m = Kit.sub(c, x, 0, z, 0)
	Kit.box(m, 0, 1, 0, 2.8, 0.4, 4.4, Props.IRON, M.Metal)
	Kit.box(m, 1.5, 1, 0, 0.4, 2.6, 4.4, Color3.fromRGB(130, 90, 70), M.Metal)
	Kit.box(m, -1.5, 1, 0, 0.4, 2.6, 4.4, Color3.fromRGB(130, 90, 70), M.Metal)
	Kit.box(m, 0, 1, 2.2, 3.4, 2.6, 0.4, Color3.fromRGB(130, 90, 70), M.Metal)
	Kit.box(m, 0, 1, -2.2, 3.4, 2.6, 0.4, Color3.fromRGB(130, 90, 70), M.Metal)
	for _, wx in { -1.2, 1.2 } do
		for _, wz in { -1.4, 1.4 } do
			Kit.ghost(Kit.cylX(m, wx, 0.7, wz, 0.3, 1.4, Props.IRON, M.Metal))
		end
	end
	if loaded then
		for i = 0, 4 do
			local colour = if i % 2 == 0 then ORE else GOLD
			Kit.ghost(Kit.ball(m, -0.8 + (i % 3) * 0.8, 3.6, -1.2 + (i // 3) * 1.8, 1.4, colour, M.SmoothPlastic))
		end
	end
end

local function tunnel(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Tunnel", parent), 30, 0, 0)
	-- Frames every 7 studs through the mesa; every other one holds a lamp.
	local lit = true
	for z = -162, -118, 7 do
		frame(c, z, lit)
		lit = not lit
	end
	-- Track from the town (z -92) through the mine and out the back (z -184).
	for z = -184, -92, 2.6 do
		Kit.ghost(Kit.box(c, 0, 0, z, 4.4, 0.35, 0.8, TIMBER_DARK, M.Wood))
	end
	for _, x in { -1.4, 1.4 } do
		Kit.ghost(Kit.box(c, x, 0.35, -138, 0.4, 0.4, 92, Props.IRON, M.Metal))
	end
	Kit.box(c, 0, 0, -186, 5, 1.6, 0.8, TIMBER_DARK, M.Wood) -- buffer stop
	Kit.box(c, 0, 0, -90.5, 5, 1.6, 0.8, TIMBER_DARK, M.Wood)
	cart(c, 0, -151, true)
	cart(c, 0, -121, false)
	cart(c, 0, -100, true)
	-- Gold flecks in the walls, and a lantern crate with barrels near the front.
	local rng = Kit.rng
	for _ = 1, 18 do
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		Kit.ghost(
			Kit.tilt(
				c,
				side * 5.95,
				rng:NextNumber(1.5, 8.5),
				rng:NextNumber(-163, -117),
				0.3,
				rng:NextNumber(0.5, 1.1),
				rng:NextNumber(0.5, 1.1),
				0,
				0,
				rng:NextNumber(-20, 20),
				GOLD,
				M.SmoothPlastic
			)
		)
	end
	Props.barrel(c, -4.5, -127)
	Props.barrel(c, -4.5, -129.8)
	Props.crate(c, 4.5, -128, 2.6)
	Props.crate(c, 4.8, -160, 2.4, 0, 25)
	-- Targets inside.
	Kit.spotAt(c, spots, "Common", -3.2, 3.6, -132, -3.2, -100, true, nil)
	Kit.spotAt(c, spots, "Epic", 0, 5.2, -139, 0, -100, nil, Kit.bob(1.5, 3))
	Kit.spotAt(c, spots, "Common", 3.2, 3.6, -146, 3.2, -100, true, nil)
	Kit.spotAt(c, spots, "Rare", 0, 5.6, -157, 0, -100, nil, Kit.slide(3, 4))
end

local function mouths(parent: Instance)
	local c = Kit.ctx(Build.model("Mine mouths", parent), 30, 0, 0)
	for _, side in { { -114, 1 }, { -166, -1 } } do
		local z = side[1]
		local dir = side[2]
		for _, x in { -6.6, 6.6 } do
			Kit.box(c, x, 0, z + dir * 0.4, 1.6, TUNNEL_H + 1.2, 1.4, TIMBER, M.Wood)
		end
		Kit.box(c, 0, TUNNEL_H, z + dir * 0.5, 16, 1.6, 1.8, TIMBER_DARK, M.Wood)
		Kit.lamp(c, -7.8, 8.4, z + dir * 1.4, 20)
	end
	-- The south mouth carries the sign.
	local sign = Kit.ctx(parent, 30, -111.8, 0)
	Kit.sign(sign, 0, 14.6, 0, 12, 3.4, "OLD MINE", Color3.fromRGB(70, 56, 44), Color3.fromRGB(255, 214, 100))
	Kit.ghost(Kit.box(sign, -5.5, 12, -0.5, 0.5, 2, 0.5, TIMBER_DARK, M.Wood))
	Kit.ghost(Kit.box(sign, 5.5, 12, -0.5, 0.5, 2, 0.5, TIMBER_DARK, M.Wood))
end

local function yard(parent: Instance)
	local c = Kit.ctx(Build.model("Mine yard", parent), 0, 0)
	local rng = Kit.rng
	-- Ore heaps beside the track, south of the mine.
	for i = 0, 11 do
		local colour = if i % 3 == 0 then GOLD else ORE
		local s = rng:NextNumber(1.6, 3)
		Kit.tilt(
			c,
			12 + rng:NextNumber(-3, 3),
			s / 2,
			-108 + rng:NextNumber(-3, 3),
			s,
			s,
			s,
			rng:NextNumber(0, 40),
			rng:NextNumber(0, 90),
			0,
			colour,
			nil
		)
	end
	-- A little ore chute and a tool shed.
	local shed = Kit.ctx(parent, 44, -108, 0)
	Kit.box(shed, 0, 0, 0, 10, 8, 8, Color3.fromRGB(176, 130, 90), M.Wood)
	Kit.box(shed, 0, 8, 0, 11, 0.8, 9, Color3.fromRGB(120, 80, 60), M.Wood)
	Kit.ghost(Kit.box(shed, 0, 0, 4.05, 3.4, 6, 0.3, TIMBER_DARK, M.Wood))
	Kit.ghost(Kit.box(shed, 3.4, 3.2, 4.05, 2.6, 2.4, 0.3, C.glass, M.Glass))
	for _, p in { { 52, -104 }, { 54, -106 }, { 6, -103 }, { 4, -105 } } do
		Props.barrel(c, p[1], p[2])
	end
	Props.crate(c, 56, -106, 2.6)
	-- Back of the mesa: scrap, a wagon wheel, dry bushes and one more target.
	Props.crate(c, 20, -177, 2.6)
	Props.barrel(c, 18, -178)
	Props.dryBush(c, 40, -176)
	Props.dryBush(c, 12, -184)
end

-- The headframe on top: a tall timber tower with a wheel, over a shaft cap.
local function headframe(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Headframe", parent), 40, -140)
	for _, sx in { -4, 4 } do
		for _, sz in { -2.5, 2.5 } do
			Kit.ghost(
				Kit.beam(
					c,
					Vector3.new(sx * 1.6, H, sz * 1.6),
					Vector3.new(sx * 0.4, H + 16, sz * 0.4),
					0.9,
					TIMBER,
					M.Wood
				)
			)
		end
	end
	Kit.ghost(Kit.box(c, 0, H + 15.6, 0, 3.2, 0.8, 2.4, TIMBER_DARK, M.Wood))
	Kit.ghost(Kit.cylZ(c, 0, H + 14, 0, 0.8, 5, TIMBER_DARK, M.Wood))
	Kit.ghost(Kit.cylZ(c, 0, H + 14, 0, 1.0, 1.2, Props.IRON, M.Metal))
	Kit.cyl(c, 0, H, 0, 0.8, 7, TIMBER_DARK, M.Wood) -- shaft cap
	Props.crate(c, 7, 6, 2.6, H)
	Props.barrel(c, 9.5, 5, H)
	Kit.lamp(c, 0, H + 17, 0, 24)
	-- Targets on top, spread so the climb is worth it from the ramp.
	Kit.spot(spots, "Common", 55, H + 3.1, -128, 55, -100, true, nil)
end

function Mine.build(parent: Model): { Build.Spot }
	local area = Build.model("Mine", parent)
	local spots: { Build.Spot } = {}
	rock(area)
	tunnel(area, spots)
	mouths(area)
	yard(area)
	headframe(area, spots)
	-- North mouth: one last target on the pile outside.
	Kit.spot(spots, "Common", 22, 4.6, -172, 22, -100, true, nil)
	return spots
end

return Mine
