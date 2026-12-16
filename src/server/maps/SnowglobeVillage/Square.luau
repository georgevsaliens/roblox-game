--!strict
-- The village square in the middle of the map. Footprint: x, z -48..48 (plus the
-- paths that leave it east, west and south; the north path is in Cottages.luau).
--
-- A round cobbled plaza (radius 38) with the huge decorated pine in the middle and
-- the six spawn points on a ring at radius 22. Four market stalls stand in the
-- diagonal corners facing the tree; lamps, benches, snowmen, candy canes and a
-- heap of presents fill the rest. Targets: the stall roof, behind a stall, a west
-- post, the giant present, a sliding Rare by the east lane and an Epic hanging
-- above the tree's shoulder.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local Square = {}

local PLAZA_RADIUS = 38
local TREE_TIERS = {
	{ y = 4, h = 8, d = 26 },
	{ y = 11, h = 8, d = 21 },
	{ y = 18, h = 8, d = 16 },
	{ y = 25, h = 7, d = 11 },
	{ y = 31, h = 6, d = 6 },
}
local BAUBLES = { Kit.RED, Color3.fromRGB(240, 200, 70), Color3.fromRGB(80, 140, 220), C.white, C.pink }

local function plaza(parent: Instance)
	local c = Kit.ctx(parent, 0, 0)
	Kit.ghost(Kit.cyl(c, 0, 0, 0, 0.2, PLAZA_RADIUS * 2, Kit.COBBLE, M.Cobblestone))
	Kit.ghost(Kit.cyl(c, 0, 0, 0, 0.23, 62, Color3.fromRGB(184, 190, 204), M.Cobblestone))
	Kit.ghost(Kit.cyl(c, 0, 0, 0, 0.26, 48, Kit.COBBLE, M.Cobblestone))
	Kit.ghost(Kit.cyl(c, 0, 0, 0, 0.29, 30, Kit.SNOW_SHADE, M.Cobblestone))
	-- Paths out of the square: east to the pond, west to the ski hill, south to the fort.
	Kit.ghost(Kit.box(c, 64, 0, 0, 54, 0.15, 10, Kit.PATH))
	Kit.ghost(Kit.box(c, -66, 0, 0, 58, 0.15, 10, Kit.PATH))
	Kit.ghost(Kit.box(c, 0, 0, 62, 10, 0.15, 48, Kit.PATH))
	Kit.ghost(Kit.box(c, -30, 0, 96, 66, 0.15, 10, Kit.PATH))
end

local function tree(parent: Instance)
	local c = Kit.ctx(parent, 0, 0)
	Kit.cyl(c, 0, 0, 0, 12, 5, C.trunk, M.Wood)
	for i, t in TREE_TIERS do
		local tier = Kit.ghost(Kit.cyl(c, 0, t.y, 0, t.h, t.d, if i % 2 == 1 then Kit.PINE else Kit.PINE_LIGHT))
		tier.Name = `Tier{i}`
		Kit.ghost(Kit.cyl(c, 0, t.y + t.h, 0, 0.5, t.d * 0.8, Kit.SNOW))
		-- Baubles around the tier's rim.
		local count = 8 + (5 - i) * 2
		for k = 1, count do
			local a = (k / count) * math.pi * 2 + i
			local r = t.d / 2 + 0.1
			local y = t.y + 1.2 + (k % 2) * 3
			Kit.ghost(Kit.ball(c, math.cos(a) * r, y, math.sin(a) * r, 1.4, BAUBLES[((k + i) % #BAUBLES) + 1]))
		end
	end
	local star = Kit.ghost(Kit.ball(c, 0, 40, 0, 2.6, Kit.WARM, M.Neon))
	Kit.light(star, 40, 0.8, Color3.fromRGB(255, 226, 160))
	for i = 0, 3 do
		Kit.ghost(Kit.box(Kit.sub(c, 0, 40, 0, i * 45), 0, -0.2, 0, 0.5, 0.4, 5.2, Kit.WARM, M.Neon))
	end
	-- Presents under the branches, and a ring of candy canes outside them.
	for i = 0, 7 do
		local a = math.rad(i * 45 + 20)
		local r = 8.5 + (i % 2) * 2
		local size = 2 + (i % 3) * 0.6
		Kit.gift(
			parent,
			math.cos(a) * r,
			math.sin(a) * r,
			size,
			Kit.PALETTE[(i % #Kit.PALETTE) + 1],
			BAUBLES[(i % #BAUBLES) + 1],
			i * 40
		)
	end
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		Kit.candyCane(parent, math.cos(a) * 16.5, math.sin(a) * 16.5, 6)
	end
end

-- A market stall facing the tree: counter, back wall with a sign, striped awning.
local function stall(parent: Instance, x: number, z: number, a: Color3, b: Color3, text: string): Kit.Ctx
	local model = Build.model("Stall", parent)
	local c = Kit.face(model, x, z, 0, 0)
	Kit.box(c, 0, 0, 0, 9.4, 0.3, 6.4, C.woodLight, M.WoodPlanks)
	Kit.box(c, 0, 0.3, -1.2, 8, 3.1, 1.4, C.woodDark, M.Wood)
	Kit.box(c, 0, 3.4, -1.2, 8.6, 0.4, 2.2, C.woodLight, M.WoodPlanks)
	Kit.box(c, 0, 0.3, 2.7, 9, 7.2, 0.5, C.wood, M.WoodPlanks)
	for _, sx in { -4.4, 4.4 } do
		Kit.cyl(c, sx, 0.3, -2.4, 7.2, 0.6, C.woodDark, M.Wood)
		Kit.cyl(c, sx, 0.3, 2.7, 7.2, 0.6, C.woodDark, M.Wood)
		Kit.box(c, sx, 0.3, 0.2, 0.3, 4.4, 4.6, C.wood, M.WoodPlanks)
	end
	local strips = 6
	for i = 1, strips do
		local sx = -4.7 + (i - 0.5) * (9.4 / strips)
		local color = if i % 2 == 1 then a else b
		Kit.wedge(c, sx, 7.5, 0.3, V(9.4 / strips, 1.8, 7), color, M.Fabric)
		Kit.ghost(Kit.box(c, sx, 6.7, -3.2, 9.4 / strips, 0.8, 0.2, color, M.Fabric))
	end
	Kit.ghost(Kit.box(c, 0, 8.8, 2.9, 9.4, 0.5, 1.6, Kit.SNOW))
	Kit.sign(c, 0, 4.2, 2.35, 5.6, 1.3, text, C.cream, Kit.RED)
	Kit.bulb(c, -2.5, 6.4, -1.4, 0.8, true)
	Kit.bulb(c, 2.5, 6.4, -1.4, 0.8, false)
	for i = 1, 5 do
		Kit.ghost(
			Kit.box(c, -3 + i * 1.0, 3.8, -1.2, 0.8, 0.8 + (i % 2) * 0.5, 0.8, Kit.PALETTE[(i % #Kit.PALETTE) + 1])
		)
	end
	return c
end

function Square.build(parent: Instance, spots: { Build.Spot }, _pads: { Vector3 })
	local area = Build.model("Square", parent)
	plaza(area)
	tree(area)

	local stalls = {
		stall(area, 27, 27, Kit.RED, C.white, "COCOA"),
		stall(area, -27, 27, C.teal, C.white, "SCARVES"),
		stall(area, -27, -27, C.orange, C.cream, "CANDY"),
		stall(area, 27, -27, C.blue, C.white, "TOYS"),
	}

	for i = 0, 11 do
		local deg = 15 + i * 30
		if deg % 90 ~= 45 then
			local a = math.rad(deg)
			Kit.lamp(area, math.cos(a) * 33, math.sin(a) * 33)
		end
	end
	for _, deg in { 60, 120, 240, 300 } do
		local a = math.rad(deg)
		Kit.bench(area, math.cos(a) * 29, math.sin(a) * 29, 0, 0)
	end
	Kit.snowman(area, 31, 8, 20, 8, 1.1, Kit.RED)
	Kit.snowman(area, -31, -8, -20, -8, 1.0, C.teal)
	Kit.snowman(area, 8, -31, 8, -20, 1.2, C.orange)
	-- The giant present, the one with a target on top.
	Kit.gift(area, 16, -28, 6, Kit.PALETTE[1], C.white, 15)
	for _, p in { { -44, 14 }, { 44, -14 }, { -14, 46 }, { 14, -46 } } do
		Kit.drift(area, p[1], p[2], 9, 5, 8)
	end
	Kit.fence(area, 40, 8, 40, 16)
	Kit.fence(area, -40, -8, -40, -16)

	-- Targets.
	Kit.spotLocal(spots, stalls[1], "Common", 0, 12.4, 2.6, true)
	Kit.spotLocal(spots, stalls[3], "Common", 0, 3.5, 8.5, true, nil, 180)
	Kit.spot(spots, "Common", -34, 3.5, -14, 0, -14, true)
	Kit.spot(spots, "Common", 16, 9.3, -28, 0, 0, true)
	Kit.spot(spots, "Rare", 30, 5.5, -18, 0, -18, nil, Kit.slide(6, 4))
	Kit.spot(spots, "Epic", 6, 46, 0, 40, 0, nil, Kit.bob(2, 3.5))
end

return Square
