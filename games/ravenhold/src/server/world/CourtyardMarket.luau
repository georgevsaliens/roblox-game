--!strict
-- More of the market by the sally port: two trestle booths under awnings of
-- dyed wool, one selling bread and greens, the other pots and cloth, each with
-- a lantern; and baskets of apples and cabbages by the lane. The booths stand
-- in CourtyardPlan.BOOTH_WEST and BOOTH_LANE beside the older stalls (which
-- may be saved models with goods of their own). Nothing here collides.

local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)
local Plan = require(script.Parent.CourtyardPlan)

local Market = {}

local T = Kit.muted
local v = Kit.v
local vary = Build.vary
local between = CK.between
local rgb = Build.rgb

local BREAD = rgb(166, 116, 66)
local CABBAGE = rgb(104, 128, 72)
local ONION = rgb(172, 132, 84)
local APPLE = rgb(128, 46, 36)
local CLAY = rgb(150, 86, 60)
local TABLE_TOP = 2.625

-- Goods on one half of a booth's table, centred at local x = `x`.
local function goods(model: Model, cf: CFrame, kind: string, x: number)
	local y = TABLE_TOP
	if kind == "bread" then
		Kit.block(model, cf * CFrame.new(x, y + 0.04, -0.3), v(1.5, 0.08, 1), vary(T.planks, 0.08), "planks", "Board")
		for i = 0, 3 do
			Kit.cylinder(
				model,
				cf * CFrame.new(x - 0.5 + (i % 2) * 0.9, y + 0.23, -0.6 + math.floor(i / 2) * 0.55),
				v(0.6, 0.3, 0.3),
				vary(BREAD, 0.08),
				"leather",
				"Loaf"
			)
		end
		for _, dx in { -0.4, 0.4 } do
			Kit.ball(model, cf * CFrame.new(x + dx, y + 0.2, 0.15), 0.42, vary(BREAD, 0.1), "leather", "RoundLoaf")
		end
	elseif kind == "greens" then
		CK.basket(model, cf * CFrame.new(x - 0.4, y, -0.4), 0.38, 0.32, CABBAGE)
		for i = 0, 2 do
			Kit.ball(
				model,
				cf * CFrame.new(x + 0.4, y + 0.21, -0.7 + i * 0.45),
				0.44,
				vary(CABBAGE, 0.1),
				"leather",
				"Cabbage"
			)
		end
		for i = 0, 3 do
			Kit.ball(
				model,
				cf * CFrame.new(x - 0.5 + i * 0.3, y + 0.11, 0.2 + between(-0.05, 0.05)),
				0.22,
				vary(ONION, 0.1),
				"leather",
				"Onion"
			)
		end
	elseif kind == "pots" then
		for i, size in { 0.6, 0.45, 0.52 } do
			local px = x - 0.6 + (i - 1) * 0.6
			Kit.drum(
				model,
				cf * CFrame.new(px, y + size / 2, -0.45),
				size,
				size * 0.5,
				vary(CLAY, 0.08),
				"plaster",
				"Pot"
			)
			Kit.drum(model, cf * CFrame.new(px, y + size, -0.45), 0.06, size * 0.4, vary(CLAY, 0.1), "plaster", "Rim")
		end
		Kit.drum(model, cf * CFrame.new(x + 0.2, y + 0.3, 0.1), 0.6, 0.22, vary(CLAY, 0.08), "plaster", "Jug")
		Kit.ball(model, cf * CFrame.new(x + 0.2, y + 0.55, 0.1), 0.5, vary(CLAY, 0.08), "plaster", "JugBelly")
	else -- cloth
		for i = 0, 2 do
			Kit.cylinder(
				model,
				cf * CFrame.new(x, y + 0.18 + math.floor(i / 2) * 0.33, -0.6 + (i % 2) * 0.36),
				v(1.3, 0.35, 0.35),
				vary(Kit.dyes[i + 1], 0.05),
				"wool",
				"ClothBolt"
			)
		end
		for i = 0, 2 do
			Kit.block(
				model,
				cf * CFrame.new(x, y + 0.06 + i * 0.12, 0.2) * CFrame.Angles(0, between(-0.1, 0.1), 0),
				v(1, 0.12, 0.7),
				vary(Kit.dyes[(i + 2) % 5 + 1], 0.05),
				"wool",
				"FoldedCloth"
			)
		end
	end
end

-- A trestle booth facing its front (-Z): four posts, a plank table, a
-- two-coloured wool awning, goods on each half of the table, a basket under
-- it and a lantern hung at the front.
local function booth(map: Folder, name: string, cf: CFrame, left: string, right: string)
	local model = Build.model(name, map)
	local wood = vary(T.beam, 0.08)
	for _, x in { -1.9, 1.9 } do
		Kit.block(model, cf * CFrame.new(x, 2.88, -1), v(0.3, 5.76, 0.3), wood, "beam", "Post")
		Kit.block(model, cf * CFrame.new(x, 3.25, 1), v(0.3, 6.5, 0.3), wood, "beam", "Post")
		Kit.block(model, cf * CFrame.new(x * 0.74, 1.25, -0.3), v(0.2, 2.5, 1), wood, "beam", "Trestle")
	end
	Kit.block(model, cf * CFrame.new(0, 2.55, -0.3), v(3.6, 0.15, 1.4), vary(T.planks, 0.08), "planks", "Table")
	local dyeA, dyeB = Build.pick(Kit.dyes), Kit.dyes[5]
	for i, x in { -1.1, 1.1 } do
		local dye = if i == 1 then dyeA else dyeB
		Kit.slab(
			model,
			cf:PointToWorldSpace(v(x, 6.6, 1.15)),
			cf:PointToWorldSpace(v(x, 5.5, -1.9)),
			cf.RightVector,
			2.2,
			0.08,
			vary(dye, 0.04),
			"wool",
			"Awning"
		)
		Kit.block(model, cf * CFrame.new(x, 5.25, -1.92), v(2.2, 0.5, 0.05), vary(dye, 0.04), "wool", "Valance")
	end
	goods(model, cf, left, -0.9)
	goods(model, cf, right, 0.9)
	CK.basket(model, cf * CFrame.new(-0.9, 0, 0.4), 0.45, 0.5, if left == "bread" then BREAD else ONION)
	CK.lantern(model, cf:PointToWorldSpace(v(1.5, 5.62, -1.6)), 12)
	Kit.settle(model)
end

function Market.build(map: Folder)
	local west = Plan.BOOTH_WEST
	booth(
		map,
		"BreadBooth",
		CFrame.new((west.minX + west.maxX) / 2, 0, (west.minZ + west.maxZ) / 2) * CFrame.Angles(0, -math.pi / 2, 0),
		"bread",
		"greens"
	)
	local lane = Plan.BOOTH_LANE
	booth(map, "PotteryBooth", CFrame.new((lane.minX + lane.maxX) / 2, 0, lane.minZ + 1.9), "pots", "cloth")
	-- Baskets of apples and cabbages by the lane's end.
	local model = Build.model("Baskets", map)
	CK.basket(model, CFrame.new(-41.2, 0, -27.2), 0.5, 0.5, APPLE)
	CK.basket(model, CFrame.new(-40.4, 0, -26.2), 0.45, 0.45, CABBAGE)
	CK.basket(model, CFrame.new(-41.3, 0, -26), 0.4, 0.4)
	Kit.settle(model)
end

return Market
