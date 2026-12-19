--!strict
-- The gate street. In each frame +Z faces the player at spawn. The braziers
-- stand under open timber arches between the two covered work bays.
local Assets = require(script.Parent.Assets)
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
		local drop = 0.64 + (2 - math.abs(i)) * 0.1
		Kit.block(model, f * CFrame.new(x, 8.2 - drop / 2, 2.96), v(width / 5, drop, 0.08), color, "wool", "Valance")
		Kit.block(
			model,
			f * CFrame.new(x, 8.31 - drop, 3.01),
			v(width / 5, 0.07, 0.04),
			color:Lerp(dyes[2], 0.48),
			"wool",
			"Hem"
		)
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
				Build.vary(tone.grime, 0.045),
				"rubble",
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

-- A pentice against the outside of the arcade. Its back is boarded
-- against the weather, leaving the front open for the bench and its wares.
local function workBay(model: Model, box: Plan.Box, watch: boolean)
	local half = (box.maxX - box.minX) / 2
	local depth = box.maxZ - box.minZ
	local f = CFrame.new(box.minX + half, 0, box.maxZ)
	local outer = if watch then 1 else -1
	local x = outer * (half - 0.45)
	local high = if watch then 10.7 else 11.8
	local low = if watch then 7.6 else 8.5
	local wall = -outer * half
	local edge = outer * half
	Kit.slab(
		model,
		f:PointToWorldSpace(v(wall, high, -depth / 2)),
		f:PointToWorldSpace(v(edge, low, -depth / 2)),
		f.ZVector,
		depth,
		0.35,
		if watch then tone.slate else tone.shingle,
		"slateRoof",
		"Pentice"
	)
	for _, z in { -depth + 0.45, -0.55 } do
		Kit.block(model, f * CFrame.new(x, 0.42, z), v(0.85, 0.84, 0.85), tone.grime, "ashlar", "Foot")
		CK.timber(model, f, v(x, 0.78, z), v(x, low, z), 0.49, tone.oak)
		CK.timber(model, f, v(edge, low - 0.34, z), v(wall, high - 0.34, z), 0.38, tone.oakDark)
		CK.timber(model, f, v(x, low - 2.4, z), v(0, (low + high) / 2 - 0.4, z), 0.31, tone.oakGrey)
	end
	Kit.block(model, f * CFrame.new(x, low - 0.24, -depth / 2), v(0.43, 0.48, depth), tone.oakDark, "beam", "Plate")
	Kit.block(
		model,
		f * CFrame.new(0, low / 2, -depth + 0.37),
		v(half * 2 - 0.7, low, 0.2),
		tone.board,
		"planks",
		"Back"
	)
	for _, side in { -1, 1 } do
		Kit.block(model, f * CFrame.new(side * 1.16, 1.31, -1.55), v(0.28, 2.62, 1.48), tone.oak, "beam", "Trestle")
	end
	Kit.block(model, f * CFrame.new(0, 2.7, -1.55), v(3.15, 0.24, 1.8), tone.board, "planks", "Bench")
	if watch then
		Kit.shield(
			model,
			f * CFrame.new(0, 5.56, -depth + 0.57) * CFrame.Angles(0, -math.pi / 2, 0),
			2.9,
			Kit.heraldry.ravenhold,
			1
		)
		for i = 0, 2 do
			Kit.drum(model, f * CFrame.new(-0.48, 2.95 + i * 0.26, -1.53), 0.25, 0.86, tone.board, "planks", "Blank")
		end
		Kit.stick(model, f, v(0.51, 2.91, -0.81), v(1.03, 2.91, -1.94), 0.16, tone.oakGrey, "beam", true)
		Kit.cylinder(
			model,
			f * CFrame.new(1, 3.03, -1.91) * CFrame.Angles(0, -0.4, 0),
			v(0.86, 0.47, 0.47),
			tone.oak,
			"beam",
			"Mallet"
		)
	else
		for _, side in { -1, 1 } do
			local hook = side * 1.72
			local roofY = low + (high - low) * (hook + half) / (2 * half)
			Kit.stick(model, f, v(hook, 7.2, -2.5), v(hook, roofY, -2.5), 0.08, tone.iron, "iron", true)
		end
		CK.timber(model, f, v(-1.9, 7.2, -2.5), v(1.9, 7.2, -2.5), 0.18, tone.oakGrey)
		for i = -1, 1 do
			local length = 3.1 + i * 0.38
			Kit.block(
				model,
				f * CFrame.new(i * 1.09, 7.25 - length / 2, -2.38),
				v(1.03, length, 0.1),
				dyes[i + 2],
				"wool",
				"Cloth"
			)
			Kit.block(
				model,
				f * CFrame.new(i * 1.09, 7.55 - length, -2.315),
				v(1.03, 0.1, 0.04),
				dyes[5],
				"wool",
				"Selvedge"
			)
			Kit.cylinder(
				model,
				f * CFrame.new(i * 0.85, 3.22, -1.49) * CFrame.Angles(0, math.pi / 2, 0),
				v(1.63, 0.8, 0.8),
				dyes[4 - i],
				"wool",
				"Bolt"
			)
		end
	end
end

-- The watch looks out from a recessed, sheltered balcony. A boarded
-- door and iron straps close off the room at the back of the loft.
local function watchRoom(model: Model, f: CFrame, post: number, plate: number)
	local back = f * CFrame.new(0, 10.25, -3.9)
	CK.plain(
		Kit.block(
			model,
			back * CFrame.new(0, (plate - 10.25) / 2, 0),
			v(post * 2, plate - 10.25, 0.36),
			tone.plaster,
			"plaster",
			"Infill"
		)
	)
	Kit.block(model, back * CFrame.new(0, 3.62, 0.22), v(3.46, 7.24, 0.19), tone.board, "planks", "Door")
	Kit.block(model, back * CFrame.new(0, 7.38, 0.32), v(4.35, 0.38, 0.42), tone.oak, "beam", "Lintel")
	for _, side in { -1, 1 } do
		local x = side * 1.9
		CK.timber(model, back, v(x, 0, 0.32), v(x, 7.4, 0.32), 0.38, tone.oakDark)
		Kit.block(
			model,
			back * CFrame.new(-0.56, 3.5 + side * 2.35, 0.35),
			v(2.5, 0.19, 0.08),
			tone.iron,
			"iron",
			"Strap"
		)
		Kit.block(model, f * CFrame.new(side * post, 15.1, -5.6), v(0.23, 9.35, 3.9), tone.board, "planks", "Boarding")
	end
	Kit.block(model, f * CFrame.new(0, 11.55, 0.12), v(post * 2, 2.6, 0.18), tone.board, "planks", "Breastwork")
end

local function gallery(map: Folder, box: Plan.Box, watch: boolean)
	local model = Build.model(if watch then "WatchGallery" else "WeaversHall", map)
	local half = (box.maxX - box.minX) / 2
	local depth = box.maxZ - box.minZ - 3
	local f = CFrame.new(box.minX + half, 0, box.maxZ - 3)
	local plate = if watch then 20 else 17.8
	local post = half - 0.55
	arcadeFloor(model, f, half, depth, watch)
	workBay(model, if watch then Plan.WATCH_STORE else Plan.CLOTH_STORE, watch)
	-- Stone piers carry the arcade up to the spring of the oak braces.
	local spring = if watch then 6.2 else 4.6
	for _, z in { -depth + 0.55, 0 } do
		for _, s in { -1, 1 } do
			-- Widen the foot outwards to keep the passage through the arcade.
			local x = s * (post + 0.24)
			Kit.block(model, f * CFrame.new(x, 0.46, z), v(1.57, 0.92, 1.1), tone.grime, "rubble", "Plinth")
			Kit.block(
				model,
				f * CFrame.new(x, (spring + 0.9) / 2, z),
				v(1.31, spring - 0.9, 1.03),
				tone.stone,
				"ashlar",
				"Pier"
			)
			Kit.block(model, f * CFrame.new(x, spring, z), v(1.54, 0.35, 1.2), tone.grime, "flagstone", "Cap")
			CK.timber(model, f, v(x, spring, z), v(x, 9.6, z), 0.84)
			Kit.block(model, f * CFrame.new(x, spring + 0.47, z), v(0.9, 0.22, 0.9), tone.iron, "iron", "Collar")
			CK.timber(model, f, v(x, 6.9, z), v(s * 0.85, 9.45, z), 0.64)
			CK.timber(model, f, v(x, 7, z), v(x, 9.5, z + (if z == 0 then -2.5 else 2.5)), 0.4)
		end
		CK.timber(model, f, v(-half, 9.5, z), v(half, 9.5, z), 0.8)
	end
	-- Exposed joist ends and a projecting sill cast a shadow below the jetty.
	for i = -2, 2 do
		local x = i * post / 2
		Kit.block(
			model,
			f * CFrame.new(x, 9.69, -depth / 2 + 0.56),
			v(0.48, 0.55, depth + 1.12),
			tone.oakDark,
			"beam",
			"Joist"
		)
	end
	Kit.block(model, f * CFrame.new(0, 10.23, 0.56), v(half * 2 + 0.28, 0.54, 0.74), tone.oak, "beam", "Jetty")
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
		watchRoom(model, f, post, plate)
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
		-- Braced spandrels, a rain hood and strap hinges on the shutters.
		for _, side in { -1, 1 } do
			local x = side * post
			CK.timber(model, f, v(x, 10.46, 0.62), v(side * 1.2, 13, 0.62), 0.31, tone.oak)
			CK.timber(model, f, v(side * 1.42, 12.6, 1.33), v(side * 1.42, 11.64, 0.62), 0.18, tone.oakGrey)
			for _, y in { 13.89, 15.91 } do
				Kit.block(model, f * CFrame.new(side * 2.15, y, 0.83), v(1.09, 0.13, 0.07), tone.iron, "iron", "Strap")
			end
		end
		Kit.slab(
			model,
			f:PointToWorldSpace(v(0, 17.44, 0.5)),
			f:PointToWorldSpace(v(0, 16.79, 1.74)),
			f.RightVector,
			6.14,
			0.19,
			tone.slate,
			"slateRoof",
			"WindowHood"
		)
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
	Kit.block(model, f * CFrame.new(0, 1.03, 1.76), v(width - 1.9, 1.74, 0.18), tone.board, "planks", "Boarding")
	Kit.block(model, f * CFrame.new(0, 0.32, 1.92), v(width - 1.35, 0.29, 0.24), tone.oakDark, "beam", "FootRail")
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
		-- One length has been unrolled over the counter.
		Kit.block(model, f * CFrame.new(-1.25, 2.85, 1.68), v(1.59, 0.07, 1.14), dyes[4], "wool", "Runner")
		Kit.block(model, f * CFrame.new(-1.25, 1.95, 2.23), v(1.59, 1.82, 0.07), dyes[4], "wool", "Runner")
		for _, y in { 1.18, 1.34 } do
			Kit.block(model, f * CFrame.new(-1.25, y, 2.27), v(1.59, 0.065, 0.035), dyes[5], "wool", "Border")
		end
		CK.basket(model, f * CFrame.new(2, 0, -1), 0.8, 1.2, dyes[5])
	end
	Kit.settle(model)
end

-- Deliveries wait by the lamps, out of the traffic through the arches.
local function deliveries(map: Folder)
	local model = Build.model("Deliveries", map)
	local b = Plan.WOOL_BALES
	local bale = CFrame.new((b.minX + b.maxX) / 2, 0.06, (b.minZ + b.maxZ) / 2) * CFrame.Angles(0, 0.1, 0)
	for i = 0, 1 do
		local bundle = bale * CFrame.new(0, 0.64 + i * 1.29, 0) * CFrame.Angles(0, -i * 0.21, 0)
		Kit.block(model, bundle, v(2.25, 1.28, 2.54), if i == 0 then dyes[4] else dyes[5], "wool", "WoolBale")
		for _, side in { -1, 1 } do
			Kit.block(model, bundle * CFrame.new(0.65 * side, 0, 0), v(0.09, 1.33, 2.6), tone.oak, "wool", "Twine")
		end
	end
	local store = Plan.PROVISIONS
	local base = CFrame.new((store.minX + store.maxX) / 2, 0.06, (store.minZ + store.maxZ) / 2)
	local barrel = base * CFrame.new(-0.71, 0, -0.56)
	if not Assets.place("Barrel", model, barrel, 2.54) then
		Kit.drum(model, barrel * CFrame.new(0, 1.27, 0), 2.54, 0.89, tone.board, "planks", "Barrel")
		for _, y in { 0.42, 2.13 } do
			Kit.drum(model, barrel * CFrame.new(0, y, 0), 0.16, 0.93, tone.iron, "iron", "Hoop")
		end
	end
	local crate = base * CFrame.new(0.98, 0, 0.78) * CFrame.Angles(0, -0.14, 0)
	if not Assets.place("Crate", model, crate, 1.48) then
		Kit.block(model, crate * CFrame.new(0, 0.74, 0), Vector3.one * 1.48, tone.board, "planks", "Crate")
	end
	Kit.settle(model)
end

function Square.build(map: Folder)
	deliveries(map)
	gallery(map, Plan.WEAVERS, false)
	gallery(map, Plan.WATCH, true)
	stall(map, Plan.DYER, false)
	stall(map, Plan.SHIELDS, true)
end

return Square
