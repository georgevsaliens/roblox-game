--!strict
-- The gate street. In each frame +Z faces the player at spawn. The braziers
-- stand under open timber arches, with no new walls at walking height.
local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)
local Plan = require(script.Parent.CourtyardPlan)

local Square = {}
local v = Kit.v
local tone = Kit.tone
local dyes = Kit.dyes

-- Two pitches give the fabric a belly between the wall rail and the spar.
local function awning(model: Model, f: CFrame, width: number, dye: Color3)
	for i = -2, 2 do
		local color = if math.abs(i) == 1 then dyes[5] else dye
		local x = width * i / 5
		local a = f:PointToWorldSpace(v(x, 9.6, 0))
		local b = f:PointToWorldSpace(v(x, 8.6, 1.5))
		local c = f:PointToWorldSpace(v(x, 8.2, 3))
		Kit.slab(model, a, b, f.RightVector, width / 5, 0.09, color, "wool", "Canvas")
		Kit.slab(model, b, c, f.RightVector, width / 5, 0.09, color, "wool", "Canvas")
		Kit.block(model, f * CFrame.new(x, 7.86, 2.96), v(width / 5, 0.72, 0.08), color, "wool", "Valance")
	end
	CK.timber(model, f, v(-width / 2, 8, 2.78), v(width / 2, 8, 2.78), 0.24)
	for _, side in { -1, 1 } do
		local x = side * (width / 2 - 0.34)
		CK.timber(model, f, v(x, 6.6, 0), v(x, 8, 2.78), 0.22)
	end
	CK.lantern(model, f:PointToWorldSpace(v(1 - width / 2, 7.9, 2.78)), 9)
end

local function herbs(model: Model, f: CFrame)
	Kit.block(model, f, v(3.6, 0.66, 1), tone.board, "planks", "WindowBox")
	Kit.block(model, f * CFrame.new(0, 0.28, 0), v(3.8, 0.16, 1.1), tone.oak, "beam", "Lip")
	for i = -2, 2 do
		CK.plant(model, f:PointToWorldSpace(v(i * 0.67, 0.42, 0)), if i % 2 == 0 then 0.87 else 1.15)
	end
	for _, x in { -1.3, 1.3 } do
		CK.plant(model, f:PointToWorldSpace(v(x, 0.1, 0.5)), 0.68)
	end
end

-- Worn paving under the fire and a pair of tubs beside the entrance.
local function arcadeFloor(model: Model, f: CFrame, half: number, depth: number, watch: boolean)
	local run = (depth + 1) / 3
	for row = 1, 3 do
		for _, side in { -1, 1 } do
			Kit.block(
				model,
				f * CFrame.new(side * half / 2, 0.03, 1 - (row - 0.5) * run),
				v(half - 0.05, 0.2, run - 0.05),
				Build.vary(tone.flag, 0.045),
				"flagstone",
				"HearthStone"
			)
		end
	end
	for _, side in { -1, 1 } do
		local tub = f * CFrame.new(side * (half - 1.12), 0, 1.68)
		Kit.drum(model, tub * CFrame.new(0, 0.85, 0), 1.7, 0.91, tone.board, "planks", "Tub")
		for _, y in { 0.32, 1.51 } do
			Kit.drum(model, tub * CFrame.new(0, y, 0), 0.16, 0.96, tone.iron, "iron", "Hoop")
		end
		if side == -1 and watch then
			for i = -1, 1 do
				local foot = tub:PointToWorldSpace(v(i * 0.25, 1.6, 0))
				local tip = tub:PointToWorldSpace(v(i * 0.6, 5.7 - i * 0.3, 0))
				Kit.rod(model, foot, tip, 0.13, tone.oak, "beam", true)
				Kit.rod(model, tip, tip + (tip - foot).Unit * 0.78, 0.24, Kit.tint.steel, "steel")
			end
		else
			for i = 1, 5 do
				local a = i * math.pi * 0.4
				CK.plant(model, tub:PointToWorldSpace(v(math.cos(a) * 0.62, 1.82, math.sin(a) * 0.62)), 1.15)
			end
			CK.plant(model, tub:PointToWorldSpace(v(0, 2.32, 0)), 1.45)
		end
	end
	if watch then
		CK.bucket(model, f * CFrame.new(1.8, 0.13, -0.4))
	else
		CK.basket(model, f * CFrame.new(-1.78, 0.13, -0.28), 0.88, 1.25, dyes[5])
		CK.basket(model, f * CFrame.new(-1.22, 0, 1.27), 0.57, 0.76, dyes[1])
	end
end

local function gallery(map: Folder, box: Plan.Box, watch: boolean)
	local model = Build.model(if watch then "WatchGallery" else "WeaversHall", map)
	local half = (box.maxX - box.minX) / 2
	local depth = box.maxZ - box.minZ - 3
	local f = CFrame.new(box.minX + half, 0, box.maxZ - 3)
	local plate = if watch then 20 else 17.8
	local post = half - 0.55
	arcadeFloor(model, f, half, depth, watch)
	for _, z in { -depth + 0.55, 0 } do
		for _, s in { -1, 1 } do
			local x = s * post
			Kit.block(model, f * CFrame.new(x, 0.72, z), v(1.1, 1.44, 1.1), tone.grime, "rubble", "Pier")
			Kit.block(model, f * CFrame.new(x, 1.5, z), v(1.2, 0.28, 1.2), tone.flag, "flagstone", "Cap")
			CK.timber(model, f, v(x, 1.6, z), v(x, 9.6, z), 0.64)
			CK.timber(model, f, v(x, 6.9, z), v(s * 0.85, 9.45, z), 0.48)
			CK.timber(model, f, v(x, 7, z), v(x, 9.5, z + (if z == 0 then -2.5 else 2.5)), 0.4)
		end
		CK.timber(model, f, v(-half, 9.5, z), v(half, 9.5, z), 0.64)
	end
	Kit.block(
		model,
		f * CFrame.new(0, 10, -depth / 2 + 0.3),
		v(half * 2, 0.56, depth + 0.6),
		tone.board,
		"planks",
		"Loft"
	)
	for _, s in { -1, 1 } do
		local x = s * post
		CK.timber(model, f, v(x, 9.5, 0.6), v(x, 9.5, -depth), 0.58)
		for _, z in { 0.32, -depth + 0.32 } do
			CK.timber(model, f, v(x, 10, z), v(x, plate, z), 0.56)
		end
		for _, y in { 13, plate - 0.25 } do
			CK.timber(model, f, v(x, y, 0.6), v(x, y, -depth), 0.5)
		end
		CK.timber(model, f, v(x, 10.2, -depth + 0.4), v(x, plate - 0.3, -depth / 2), 0.4)
		CK.timber(model, f, v(x, 10.2, 0.4), v(x, plate - 0.3, -depth / 2), 0.4)
	end
	for _, y in { 13, plate - 0.25 } do
		for _, z in { 0.32, -depth + 0.32 } do
			CK.timber(model, f, v(-half, y, z), v(half, y, z), 0.54)
		end
	end
	if watch then
		for _, z in { 0.32, -depth + 0.32 } do
			for i = -3, 3 do
				CK.timber(model, f, v(i, 10.2, z), v(i, 13, z), 0.24)
			end
			for _, s in { -1, 1 } do
				CK.timber(model, f, v(s * post, plate - 3, z), v(s, plate - 0.3, z), 0.38)
			end
		end
		for _, s in { -1, 1 } do
			Kit.block(
				model,
				f * CFrame.new(s * post, 11.5, -depth / 2 + 0.3),
				v(0.18, 2.6, depth - 0.6),
				tone.board,
				"planks",
				"Boarding"
			)
		end
		CK.lantern(model, f:PointToWorldSpace(v(0, plate - 0.5, 0.32)), 10)
		local colors = Kit.heraldry.ravenhold
		Kit.shield(model, f * CFrame.new(0, 11.85, 0.5) * CFrame.Angles(0, -math.pi / 2, 0), 3.2, colors, 1)
	else
		CK.plaster(
			model,
			f * CFrame.new(0, (plate + 10.2) / 2, -depth / 2 + 0.3),
			v(2 * post, plate - 10.2, depth + 0.54)
		)
		CK.leadedWindow(model, f * CFrame.Angles(0, math.pi, 0), 0, 14.9, -0.62, 2.6, 3)
		herbs(model, f * CFrame.new(0, 12.7, 1))
	end
	local roof: CK.Roof = {
		width = depth + 0.6,
		z0 = -half,
		z1 = half,
		plate = plate,
		pitch = if watch then 50 else 56,
		tails = false,
		eave = 0.5,
		gable = 0.5,
	}
	local frame = f * CFrame.new(0, 0, -depth / 2 + 0.3) * CFrame.Angles(0, -math.pi / 2, 0)
	CK.roof(model, frame, roof)
	for _, s in { -1, 1 } do
		CK.gable(model, frame, s * roof.width / 2, s, roof)
	end
	awning(model, f, 2 * post + 0.6, if watch then dyes[3] else dyes[1])
	Kit.settle(model)
end

-- Open-sided trestles at the mouth of the market and the training rail.
local function stall(map: Folder, box: Plan.Box, shields: boolean)
	local model = Build.model(if shields then "ShieldMerchant" else "Dyer", map)
	local width = box.maxX - box.minX
	local f = CFrame.new(box.minX + width / 2, 0, box.maxZ - 3)
	local x = width / 2 - 0.34
	for _, side in { -1, 1 } do
		CK.timber(model, f, v(x * side, 0, 0), v(x * side, 9.9, 0), 0.42)
		CK.timber(model, f, v(x * side, 6.5, 0), v((x - 2) * side, 9.5, 0), 0.3)
		for _, z in { 0.6, 1.8 } do
			CK.timber(model, f, v((x - 0.6) * side, 0, z), v((x - 0.6) * side, 2.7, z), 0.32)
		end
	end
	CK.timber(model, f, v(-width / 2, 9.5, 0), v(width / 2, 9.5, 0), 0.45)
	CK.timber(model, f, v(-x, 5.9, 0), v(x, 5.9, 0), 0.25)
	Kit.block(model, f * CFrame.new(0, 2.7, 1.2), v(width - 0.55, 0.24, 2), tone.board, "planks", "Counter")
	Kit.block(model, f * CFrame.new(0, 2.2, 1.95), v(width - 1.3, 0.8, 0.15), tone.oak, "beam", "Apron")
	awning(model, f, width, if shields then dyes[2] else dyes[4])
	if shields then
		for i = -1, 1 do
			Kit.shield(
				model,
				f * CFrame.new(i * 2.7, 5.1, 0.21) * CFrame.Angles(0, -math.pi / 2, 0),
				2.5,
				Kit.heraldry.ravenhold,
				1
			)
		end
		for i = 0, 3 do
			Kit.cylinder(
				model,
				f * CFrame.new(-2, 2.93 + i * 0.22, 1.2) * CFrame.Angles(0, 0, math.pi / 2),
				v(0.22, 1.8, 1.8),
				tone.board,
				"planks",
				"ShieldBlank"
			)
		end
		herbs(model, f * CFrame.new(2, 0.36, 2.12))
	else
		for i = -2, 2 do
			CK.washing(model, f * CFrame.new(i * 1.28, 5.94, 0.1), 1.22, 2.5 + i * 0.21, dyes[i + 3])
			Kit.cylinder(
				model,
				f * CFrame.new(i * 1.25, 3.15, 1.2) * CFrame.Angles(0, math.pi / 2, 0),
				v(1.7, 0.68, 0.68),
				dyes[3 - i],
				"wool",
				"ClothBolt"
			)
		end
		CK.basket(model, f * CFrame.new(2, 0, -1), 0.8, 1.2, dyes[5])
	end
	Kit.settle(model)
end

function Square.build(map: Folder)
	gallery(map, Plan.WEAVERS, false)
	gallery(map, Plan.WATCH, true)
	stall(map, Plan.DYER, false)
	stall(map, Plan.SHIELDS, true)
end

return Square
