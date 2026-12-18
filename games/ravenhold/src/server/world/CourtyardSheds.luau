--!strict
-- The buildings against the inner faces of the curtain wall. The bakehouse is
-- a two-storey house (CourtyardKit.house) with its bread oven in the yard.
-- The rest are timber lean-tos: the stables, the hay shed, the store, the
-- guard shelter and the woodshed. Each lean-to has oak posts on stone pads
-- with knee braces, a wall plate on the curtain wall under a lead flashing,
-- exposed rafters under an overhanging slate or oak-shingle roof with barge
-- boards, and plastered, framed side walls on a dark plinth. They collide.
-- Footprints were checked clear of every path, gameplay zone and ladder
-- corridor; the tight margins are listed in docs/notes/world-built-in-code.md.

local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)
local Plan = require(script.Parent.CourtyardPlan)
local Props = require(script.Parent.Props)

local Sheds = {}

local T = Kit.muted
local tone = Kit.tone
local v = Kit.v
local vary = Build.vary

type Spec = {
	name: string,
	-- On the wall face at the middle of the building, at ground level: X along
	-- the wall, -Z out into the courtyard.
	frame: CFrame,
	width: number,
	depth: number,
	backHeight: number,
	frontHeight: number,
	roof: "slate" | "shingle",
	bays: number,
}

-- Builds one open-fronted lean-to and returns its model.
local function shed(map: Folder, spec: Spec): Model
	local model = Build.model(spec.name, map)
	local f = spec.frame
	local w, d = spec.width, spec.depth
	local fh, bh = spec.frontHeight, spec.backHeight
	local inner = d - 0.4 -- from the wall to the line of the front posts
	local frontZ = -inner
	local function at(x: number, y: number, z: number): CFrame
		return f * CFrame.new(x, y, z)
	end

	-- Posts on stone pads, with knee braces under the plate.
	for i = 0, spec.bays do
		local x = -w / 2 + 0.4 + i * (w - 0.8) / spec.bays
		Kit.block(model, at(x, fh / 2, frontZ), v(0.7, fh, 0.7), vary(tone.oak, 0.05), "beam", "Post")
		CK.plain(Kit.block(model, at(x, 0.25, frontZ), v(1.1, 0.5, 1.1), vary(tone.stone, 0.03), "rubble", "PostPad"))
		for _, s in { -1, 1 } do
			if (i > 0 or s > 0) and (i < spec.bays or s < 0) then
				CK.timber(model, f, v(x, fh - 1.6, frontZ), v(x + s * 1.4, fh, frontZ), 0.3)
			end
		end
	end
	local yFront = fh + 0.7
	Kit.block(model, at(0, fh + 0.35, frontZ), v(w, 0.7, 0.8), vary(tone.oakDark, 0.04), "beam", "Plate")
	Kit.block(model, at(0, bh + 0.3, -0.3), v(w, 0.6, 0.6), vary(tone.oakDark, 0.04), "beam", "WallPlate")

	-- The roof line: the top of the plates, rising from the front to the wall.
	local slope = (bh + 0.6 - yFront) / inner
	local function roofY(z: number): number
		return yFront + slope * (z - frontZ)
	end
	local tail = -d - 1.4
	local count = math.max(2, math.floor(w / 2.2))
	for i = 0, count do
		local x = -w / 2 + 0.3 + i * (w - 0.6) / count
		CK.timber(model, f, v(x, roofY(0) + 0.175, 0), v(x, roofY(tail) + 0.175, tail), 0.35, vary(tone.oakDark, 0.05))
	end
	local lift = 0.6
	local r0, r1 = 0.3, tail - 0.2
	Kit.slab(
		model,
		f:PointToWorldSpace(v(0, roofY(r0) + lift, r0)),
		f:PointToWorldSpace(v(0, roofY(r1) + lift, r1)),
		f.RightVector,
		w + 0.8,
		0.5,
		vary(if spec.roof == "shingle" then tone.shingle else tone.slate, 0.03),
		"slateRoof",
		"Roof"
	)
	-- Lead flashing where the roof meets the wall, and barge boards at the ends.
	Kit.block(model, at(0, roofY(0) + lift + 0.35, -0.25), v(w + 0.8, 0.2, 0.7), tone.lead, "iron", "Flashing")
	for _, sx in { -1, 1 } do
		local bx = sx * (w / 2 + 0.35)
		CK.timber(
			model,
			f,
			v(bx, roofY(r0) + lift - 0.3, r0 - 0.3),
			v(bx, roofY(r1) + lift - 0.3, r1),
			0.26,
			vary(tone.oakGrey, 0.05)
		)
	end

	-- Plastered side walls on a dark plinth, framed with a post, brace and sill.
	for _, sx in { -1, 1 } do
		local x = sx * (w / 2 - 0.25)
		CK.plaster(model, at(x, yFront / 2, -inner / 2), v(0.5, yFront, inner), "SideWall")
		local gable = Kit.wedge(
			model,
			at(x, yFront + (bh + 0.6 - yFront) / 2, -inner / 2),
			v(0.5, bh + 0.6 - yFront, inner),
			vary(tone.plaster, 0.025),
			"plaster",
			"SideGable"
		)
		gable.MaterialVariant = ""
		Kit.block(model, at(x, 0.55, -inner / 2), v(0.7, 1.1, inner), vary(tone.grime, 0.03), "rubble", "Plinth")
		local ox = sx * (w / 2 + 0.02)
		local mid = -inner / 2
		CK.timber(model, f, v(ox, 1.1, mid), v(ox, roofY(mid), mid), 0.35)
		CK.timber(model, f, v(ox, 1.2, frontZ + 0.3), v(ox, roofY(mid) - 0.3, mid), 0.3)
		CK.timber(model, f, v(ox, 1.2, -0.2), v(ox, 1.2, frontZ + 0.3), 0.3)
		CK.timber(model, f, v(ox, yFront - 0.2, -0.2), v(ox, yFront - 0.2, frontZ + 0.3), 0.3)
	end
	Kit.block(
		model,
		at(0, 0.06, -inner / 2),
		v(w - 0.6, 0.12, inner),
		vary(tone.earthDamp, 0.04),
		"dirt",
		"Floor",
		true
	)
	return model
end

local function stables(map: Folder)
	local f = CFrame.lookAt(v(48, 0, 64), v(48, 0, 63))
	local model = shed(map, {
		name = "Stables",
		frame = f,
		width = 24,
		depth = 8,
		backHeight = 12,
		frontHeight = 7.5,
		roof = "shingle",
		bays = 4,
	})
	local function at(x: number, y: number, z: number): CFrame
		return f * CFrame.new(x, y, z)
	end
	for _, x in { -6, 0, 6 } do
		Kit.block(model, at(x, 2.2, -3.8), v(0.3, 4.4, 6.6), vary(T.planks, 0.06), "planks", "StallBoard")
	end
	Kit.block(model, at(0, 2.6, -0.9), v(23, 1.2, 1.4), vary(T.planks, 0.06), "planks", "Manger")
	Kit.block(model, at(0, 3.3, -0.9), v(22.6, 0.4, 1.1), vary(T.thatch, 0.06), "dirt", "MangerHay", true)
	for _, p in { v(-9, 0.6, -3.2), v(3, 0.6, -2.6) } do
		Kit.wedge(model, at(p.X, p.Y, p.Z), v(2.8, 1.2, 2.4), vary(T.thatch, 0.08), "dirt", "LooseHay", true)
	end
	Kit.block(model, at(0, 4.7, -4.6), v(1.4, 0.6, 1.6), vary(T.leather, 0.06), "leather", "Saddle", true)
	Kit.block(model, at(0, 4.35, -4.6), v(1.7, 0.1, 1.9), vary(Kit.dyes[1], 0.06), "wool", "SaddleCloth", true)
	Props.build("bucket", model, at(-3, 0, -5.6), "ravenhold")
	Props.build("bale", model, at(9, 0, -4.2) * CFrame.Angles(0, 0.2, 0), "ravenhold")
	-- Hung from the rafter at x = 2.34 (rafters every 2.34 from -11.7).
	CK.lantern(model, f:PointToWorldSpace(v(2.34, 8.6, -6.8)), 8)
	-- A water trough out front (a prop: walked around, not into).
	local trough = Build.model("Trough", model)
	Kit.block(trough, at(6, 0.6, -9.5), v(3.6, 1.2, 1.4), vary(T.planks, 0.06), "planks", "Trough", true)
	local water = Kit.block(trough, at(6, 1.12, -9.5), v(3.2, 0.1, 1), T.water, "rock", "Water", true)
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	Kit.settle(trough)
	-- A hitching rail out front, west of the trough, with a halter on it.
	local rail = Build.model("HitchingRail", model)
	for _, x in { -1.4, 3.6 } do
		Kit.block(rail, at(x, 1.9, -11.8), v(0.45, 3.8, 0.45), vary(tone.oakGrey, 0.05), "beam", "RailPost")
	end
	CK.timber(rail, f, v(-1.8, 3.3, -11.8), v(4, 3.3, -11.8), 0.35, vary(tone.oakGrey, 0.05))
	Kit.rod(rail, at(0.6, 3.3, -11.8).Position, at(0.7, 1.9, -11.95).Position, 0.08, T.rope, "wool", true)
	Kit.block(rail, at(1.1, 3.05, -11.8), v(0.9, 0.5, 0.2), vary(T.leather, 0.06), "leather", "Halter", true)
	Kit.settle(rail)
end

local function hayShed(map: Folder)
	local f = CFrame.lookAt(v(64, 0, 15.5), v(63, 0, 15.5))
	local model = shed(map, {
		name = "HayShed",
		frame = f,
		width = 18,
		depth = 8,
		backHeight = 11,
		frontHeight = 7,
		roof = "slate",
		bays = 2,
	})
	-- The hay stacks inside are courtyard clutter (WorldPlan); add sacks.
	Props.build("sacks", model, f * CFrame.new(-6.5, 0, -2), "ravenhold")
end

local function store(map: Folder)
	local f = CFrame.lookAt(v(-64, 0, -13), v(-63, 0, -13))
	local model = shed(map, {
		name = "Store",
		frame = f,
		width = 16,
		depth = 7,
		backHeight = 11,
		frontHeight = 7,
		roof = "slate",
		bays = 2,
	})
	Props.build("sacks", model, f * CFrame.new(5, 0, -2.5), "ravenhold")
	Props.build("crate", model, f * CFrame.new(-6.5, 0, -2) * CFrame.Angles(0, 0.2, 0), "ravenhold")
end

-- The bakehouse: a two-storey house against the south wall, its door toward
-- the barracks path, a smoking stack over the inner hearth, and a domed bread
-- oven in the yard glowing at the mouth beside its firewood.
local function bakehouse(map: Folder)
	local f = CFrame.lookAt(v(-49, 0, 59.6), v(-49, 0, 58.6)) -- local X is world +X
	local model = CK.house(map, {
		name = "Bakehouse",
		frame = f,
		width = 26,
		depth = 8.8,
		ground = 9,
		upper = 7.5,
		jetty = 1.2,
		pitch = 50,
		bays = 5,
		leftSide = false, -- 2 studs from the west wall
		rightSide = true,
		doors = { 4.5 },
		groundWindows = { -9.5, -2.5, 10 },
		upperWindows = { -5.1, 0, 5.1 },
		chimneys = { v(-9, 2.5, 1) },
	})
	-- A lantern on a bracket beside the door.
	local lamp = Build.model("DoorLantern", model)
	CK.timber(lamp, f, v(7.6, 7.6, -4.4), v(7.6, 7.6, -5.6), 0.22, vary(tone.oak, 0.05))
	CK.lantern(lamp, f:PointToWorldSpace(v(7.6, 7.5, -5.5)), 8)
	Kit.settle(lamp)
	-- The bread oven.
	local oven = v(-58, 0, 51)
	local yard = Build.model("Oven", model)
	local stone = tone.stone
	Kit.drum(yard, CFrame.new(oven + v(0, 0.7, 0)), 1.4, 2.6, vary(tone.grime, 0.03), "rubble", "OvenBase", true)
	Kit.ball(yard, CFrame.new(oven + v(0, 1.2, 0)), 4.8, vary(stone, 0.03), "rubble", "OvenDome", true)
	Kit.drum(yard, CFrame.new(oven + v(0.6, 3.9, 0.6)), 1.4, 0.35, vary(stone, 0.03), "rubble", "OvenFlue", true)
	local soot =
		Kit.block(yard, CFrame.new(oven + v(0, 2.6, -2.05)), v(1.2, 1, 0.5), T.soot:Lerp(stone, 0.35), "rubble", "Soot")
	soot.Transparency = 0.3
	Kit.block(
		yard,
		CFrame.new(oven + v(0, 1.4, -2.35)),
		v(1.6, 1.4, 0.5),
		vary(tone.quoin, 0.03),
		"rubble",
		"OvenMouth",
		true
	)
	local mouth =
		Kit.block(yard, CFrame.new(oven + v(0, 1.25, -2.62)), v(1, 0.9, 0.1), T.soot, "rock", "OvenDark", true)
	mouth.Material = Enum.Material.Slate
	mouth.MaterialVariant = ""
	local embers = Kit.glow(yard, CFrame.new(oven + v(0, 0.95, -2.6)), v(0.7, 0.18, 0.1), Kit.emberColor, "OvenEmbers")
	Build.light(embers, 8, 0.7)
	-- A baker's peel leaning on the dome.
	Kit.stick(yard, CFrame.new(oven), v(1.6, 0, -2.3), v(2.2, 3.6, -1.2), 0.14, vary(tone.oakGrey, 0.05), "beam", true)
	Kit.block(
		yard,
		CFrame.new(oven + v(1.55, 0.35, -2.4)) * CFrame.Angles(0.15, 0, 0.16),
		v(1, 0.7, 0.08),
		vary(tone.board, 0.05),
		"planks",
		"Peel"
	)
	Kit.settle(yard)
	Props.build("woodpile", model, CFrame.new(-51, 0, 51), "ravenhold")
end

local function guardShelter(map: Folder)
	local f = CFrame.lookAt(v(21, 0, -44), v(21, 0, -43))
	local model = shed(map, {
		name = "GuardShelter",
		frame = f,
		width = 14,
		depth = 6,
		backHeight = 11,
		frontHeight = 7,
		roof = "slate",
		bays = 2,
	})
	-- Bench (x -6.7..-2.3), rack (x -1..4.4 with its shield), barrel (x 4.5..6.6).
	Props.build("weaponRack", model, f * CFrame.new(1.4, 0, -1.6), "ravenhold")
	Props.build("bench", model, f * CFrame.new(-4.5, 0, -2.4) * CFrame.Angles(0, math.pi / 2, 0), "ravenhold")
	Props.build("barrel", model, f * CFrame.new(5.6, 0, -4), "ravenhold")
	local colors = Kit.heraldry.ravenhold
	for _, x in { -4.5, -2.2, 5.6 } do
		Kit.shield(model, f * CFrame.new(x, 4.6, -0.12) * CFrame.Angles(0, math.pi / 2, 0), 2.3, colors, 1)
	end
end

-- A small shingled woodshed on the north wall, stacked with split logs, and
-- a chopping block with an axe in it under the eave. It stands in
-- CourtyardPlan.WOODSHED, between the sally port's east torch and the barrels.
local function woodshed(map: Folder)
	local B = Plan.WOODSHED
	local x = (B.minX + B.maxX) / 2
	local f = CFrame.lookAt(v(x, 0, B.minZ), v(x, 0, B.minZ + 1)) -- local X is world -X
	local model = shed(map, {
		name = "Woodshed",
		frame = f,
		width = B.maxX - B.minX,
		depth = 4.6,
		backHeight = 9,
		frontHeight = 6.2,
		roof = "shingle",
		bays = 1,
	})
	local wood = Build.model("Firewood", model)
	CK.logStack(wood, f * CFrame.new(0, 0, -0.3), 3.8, 4, 5)
	local block = f * CFrame.new(1.4, 0, -5)
	Kit.drum(wood, block * CFrame.new(0, 0.5, 0), 1, 0.55, vary(T.bark, 0.08), "bark", "ChoppingBlock")
	Kit.block(wood, block * CFrame.new(0, 1.1, 0.1), v(0.1, 0.35, 0.55), T.iron, "iron", "AxeHead")
	Kit.stick(wood, block, v(0, 1.2, 0.3), v(0.3, 1.9, 1.5), 0.13, vary(T.beam, 0.08), "beam", true)
	for i, z in { -0.2, 0.6 } do
		Kit.cylinder(
			wood,
			block * CFrame.new(-1.2, 0.3, z) * CFrame.Angles(0, 0.4 * i, 0),
			v(1.1, 0.6, 0.6),
			vary(T.bark, 0.12),
			"bark",
			"SplitLog"
		)
	end
	Kit.settle(wood)
end

function Sheds.build(map: Folder)
	stables(map)
	hayShed(map)
	store(map)
	task.wait()
	bakehouse(map)
	guardShelter(map)
	woodshed(map)
end

return Sheds
