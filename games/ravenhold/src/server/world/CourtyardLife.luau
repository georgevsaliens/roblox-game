--!strict
-- The everyday life of the bailey, in clusters at the wall feet and on the
-- edges of the parade ground: a water butt and tool rack, firewood under a
-- pent board, a store of barrels, a mason's repair pile and scaffolding with a
-- hoist, a chicken coop and run, a dung heap, the smithy's loaded cart with
-- its iron and crates, a trough by the well, a washing line before the
-- barracks, a walled herb garden beside the keep, a hay cart before the hay
-- shed, and rails round the training yard. Each cluster stands inside its
-- box in CourtyardPlan and nothing here collides (every cluster is settled
-- as props).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)
local Plan = require(script.Parent.CourtyardPlan)
local Props = require(script.Parent.Props)

local Life = {}

local T = Kit.muted
local v = Kit.v
local vary = Build.vary
local between = CK.between
local YARD = MapLayout.COURTYARD
local FRESH_STONE = Build.rgb(214, 206, 190) -- newly cut, not yet weathered

-- A frame on the foot of a wall at `along` (x on the north and south walls, z
-- on the east and west), facing into the courtyard: local -Z points away from
-- the wall. Local +X is world -X on the north wall, +X on the south, -Z on the
-- east and +Z on the west.
local function wallFrame(wall: "north" | "south" | "east" | "west", along: number): CFrame
	if wall == "north" then
		return CFrame.lookAt(v(along, 0, YARD.minZ), v(along, 0, YARD.minZ + 1))
	elseif wall == "south" then
		return CFrame.lookAt(v(along, 0, YARD.maxZ), v(along, 0, YARD.maxZ - 1))
	elseif wall == "east" then
		return CFrame.lookAt(v(YARD.maxX, 0, along), v(YARD.maxX - 1, 0, along))
	end
	return CFrame.lookAt(v(YARD.minX, 0, along), v(YARD.minX + 1, 0, along))
end

local function middle(box: Plan.Box): (number, number)
	return (box.minX + box.maxX) / 2, (box.minZ + box.maxZ) / 2
end

---------------------------------------------------------------------------
-- Against the walls.

-- A water butt, a bucket and a rack of tools leaning on the north wall.
local function northStore(map: Folder)
	local model = Build.model("NorthStore", map)
	local x = middle(Plan.NORTH_STORE)
	local f = wallFrame("north", x)
	Props.build("barrel", model, f * CFrame.new(-1.2, 0, -1.6), "ravenhold")
	CK.bucket(model, f * CFrame.new(-0.9, 0, -2.9))
	local wood = vary(T.beam, 0.08)
	for _, px in { 0.4, 2 } do
		Kit.stick(model, f, v(px, 0, -0.7), v(px, 4.4, -0.25), 0.25, wood, "beam")
	end
	Kit.stick(model, f, v(0.2, 3.6, -0.42), v(2.2, 3.6, -0.42), 0.2, wood, "beam")
	-- Spade, pick, rake and pitchfork, feet out, handles on the rail.
	for i, px in { 0.6, 1, 1.45, 1.85 } do
		local foot = f:PointToWorldSpace(v(px, 0.05, -1.35))
		local top = f:PointToWorldSpace(v(px + 0.05, 4.3, -0.55))
		Kit.rod(model, foot, top, 0.14, vary(T.beam, 0.1), "beam", true)
		local along = CFrame.lookAt(foot, top)
		local length = (top - foot).Magnitude
		if i == 1 then
			Kit.block(model, along * CFrame.new(0, 0, -0.45), v(0.7, 0.08, 0.9), T.iron, "iron", "Spade")
		elseif i == 2 then
			Kit.block(model, along * CFrame.new(0, 0, -length + 0.1), v(1.6, 0.16, 0.16), T.iron, "iron", "Pick")
		elseif i == 3 then
			Kit.block(model, along * CFrame.new(0, 0, -length + 0.1), v(1.1, 0.12, 0.14), T.iron, "iron", "Rake")
		else
			for _, tx in { -0.15, 0, 0.15 } do
				Kit.block(model, along * CFrame.new(tx, 0, -length - 0.3), v(0.06, 0.06, 0.7), T.iron, "iron", "Tine")
			end
		end
	end
	Kit.settle(model)
end

-- Firewood against the west wall under a pent board on brackets.
local function westWood(map: Folder)
	local model = Build.model("WestWood", map)
	local _, z = middle(Plan.WEST_WOOD)
	local f = wallFrame("west", z)
	CK.logStack(model, f * CFrame.new(0, 0, -0.4), 2.5, 3, 4)
	for _, x in { -1.3, 1.3 } do
		Kit.stick(model, f, v(x, 2.9, -0.1), v(x, 3.55, -3.1), 0.25, vary(T.darkBeam, 0.06), "beam")
	end
	Kit.slab(
		model,
		f:PointToWorldSpace(v(0, 4.2, -0.05)),
		f:PointToWorldSpace(v(0, 3.65, -3.4)),
		f.RightVector,
		3.2,
		0.15,
		vary(T.planks, 0.08),
		"planks",
		"PentBoard"
	)
	Kit.settle(model)
end

-- Barrels, a crate and a bucket against the east wall by the armory.
local function eastStore(map: Folder)
	local model = Build.model("EastStore", map)
	Props.build("barrel", model, CFrame.new(62.6, 0, -8), "ravenhold")
	Props.build("barrel", model, CFrame.new(62.5, 0, -5.7), "ravenhold")
	Props.build("crate", model, CFrame.new(59.9, 0, -7.2) * CFrame.Angles(0, 0.2, 0), "ravenhold")
	CK.bucket(model, CFrame.new(60.3, 0, -5))
	Kit.settle(model)
end

-- Scaffolding on the east wall where the masons are repointing it: two rows
-- of poles, three lifts of boards, a ladder, a gin pole and jib hoisting a
-- cut stone, and the repair pile of fresh stone on a pallet beside it.
local POLES = { -5.8, -1.9, 1.9, 5.8 }
local ROWS = { -0.45, -3.9 }
local LIFTS = { 7, 13.5, 20 }

local function scaffold(map: Folder)
	local model = Build.model("Scaffold", map)
	local _, z = middle(Plan.SCAFFOLD)
	local f = wallFrame("east", z) -- local x = z - world z, local z = world x - 64
	local function at(x: number, y: number, lz: number): Vector3
		local p: Vector3 = f:PointToWorldSpace(v(x, y, lz))
		return p
	end
	for _, x in POLES do
		for _, lz in ROWS do
			Kit.rod(model, at(x, 0, lz), at(x, 21.5, lz), 0.32, vary(T.bark, 0.1), "bark", true)
		end
	end
	for _, y in LIFTS do
		for _, lz in ROWS do
			Kit.rod(model, at(-6, y, lz), at(6, y, lz), 0.26, vary(T.bark, 0.1), "bark", true)
		end
		for _, x in POLES do
			Kit.rod(model, at(x, y + 0.26, -0.15), at(x, y + 0.26, -4.25), 0.24, vary(T.bark, 0.1), "bark", true)
		end
		for _, lz in { -1.25, -3.05 } do
			Kit.block(
				model,
				f * CFrame.new(between(-0.1, 0.1), y + 0.45, lz),
				v(11.8, 0.14, 1.7),
				vary(T.planks, 0.1),
				"planks",
				"Board"
			)
		end
		Kit.rod(model, at(-6, y + 1.2, -3.95), at(6, y + 1.2, -3.95), 0.2, vary(T.bark, 0.1), "bark", true)
	end
	-- Braces on the outer row.
	local brace = vary(T.bark, 0.1)
	Kit.rod(model, at(-5.8, 0.3, -4), at(-1.9, 6.8, -4), 0.22, brace, "bark", true)
	Kit.rod(model, at(1.9, 7.3, -4), at(5.8, 13.3, -4), 0.22, brace, "bark", true)
	Kit.rod(model, at(-5.8, 13.8, -4), at(-1.9, 19.8, -4), 0.22, brace, "bark", true)
	-- A ladder up to the first lift.
	local foot, top = v(0, 0, -4.7), v(0, 8.2, -4.05)
	for _, x in { 3.4, 4.1 } do
		Kit.rod(model, at(x, foot.Y, foot.Z), at(x, top.Y, top.Z), 0.16, vary(T.beam, 0.08), "beam")
	end
	for i = 1, 7 do
		local p = foot:Lerp(top, i / 8)
		Kit.rod(model, at(3.4, p.Y, p.Z), at(4.1, p.Y, p.Z), 0.1, vary(T.beam, 0.08), "beam", true)
	end
	-- The hoist: a gin pole on the top lift, a jib out over the yard, a
	-- pulley, and a rope down to a slung stone.
	local wood = vary(T.beam, 0.06)
	Kit.rod(model, at(0, 20.4, -2.2), at(0, 26.2, -2.4), 0.3, wood, "beam", true)
	Kit.rod(model, at(0, 25.8, -2.35), at(0, 25.3, -4.7), 0.28, wood, "beam")
	Kit.rod(model, at(0, 23.4, -2.3), at(0, 25.5, -3.7), 0.2, wood, "beam")
	Kit.cylinder(model, CFrame.new(at(0, 25, -4.55)) * f.Rotation, v(0.25, 0.6, 0.6), wood, "beam", "Pulley")
	Kit.rod(model, at(0, 24.7, -4.75), at(0, 10.4, -4.75), 0.08, T.rope, "wool", true)
	for _, x in { -0.7, 0.7 } do
		Kit.rod(model, at(0, 10.4, -4.75), at(x, 9.85, -4.75), 0.06, T.rope, "wool", true)
	end
	Kit.block(model, f * CFrame.new(0, 9.4, -4.75), v(1.5, 0.9, 1), vary(FRESH_STONE, 0.04), "ashlar", "HoistStone")
	-- Work on the lifts: a mortar tub and cut stones, a bucket, a lantern.
	local deck2 = LIFTS[2] + 0.52
	Kit.drum(model, f * CFrame.new(-3, deck2 + 0.35, -2.2), 0.7, 0.55, vary(T.planks, 0.08), "planks", "MortarTub")
	Kit.drum(model, f * CFrame.new(-3, deck2 + 0.66, -2.2), 0.06, 0.48, vary(T.plaster, 0.04), "plaster", "Mortar")
	for i, x in { 2.6, 3.9 } do
		Kit.block(
			model,
			f * CFrame.new(x, deck2 + 0.35, -2) * CFrame.Angles(0, between(-0.2, 0.2), 0),
			v(1.2, 0.7, 0.8),
			vary(FRESH_STONE, 0.05),
			"ashlar",
			"CutStone"
		)
		if i == 1 then
			Kit.block(
				model,
				f * CFrame.new(x, deck2 + 1.05, -2.1),
				v(1.1, 0.7, 0.75),
				vary(FRESH_STONE, 0.05),
				"ashlar"
			)
		end
	end
	CK.bucket(model, f * CFrame.new(-4.4, LIFTS[1] + 0.52, -2.4))
	CK.lantern(model, at(4.8, LIFTS[3] - 0.13, -3.9), 14)

	-- The repair pile: fresh ashlar on a pallet, rubble picked out of the
	-- wall, and a mallet.
	local pile = 7.9
	Kit.block(model, f * CFrame.new(pile, 0.15, -2.5), v(2.6, 0.3, 2.6), vary(T.planks, 0.08), "planks", "Pallet")
	for _, x in { -0.6, 0.6 } do
		for _, lz in { -1.9, -3.1 } do
			Kit.block(
				model,
				f * CFrame.new(pile + x, 0.65, lz) * CFrame.Angles(0, between(-0.06, 0.06), 0),
				v(1.1, 0.7, 1.1),
				vary(FRESH_STONE, 0.05),
				"ashlar",
				"CutStone"
			)
		end
		Kit.block(
			model,
			f * CFrame.new(pile + x, 1.35, -2.5) * CFrame.Angles(0, between(-0.12, 0.12), 0),
			v(1.1, 0.7, 1.1),
			vary(FRESH_STONE, 0.05),
			"ashlar",
			"CutStone"
		)
	end
	for _, p in { v(6.9, 0.25, -0.9), v(7.4, 0.2, -4.1), v(9, 0.22, -0.8) } do
		Kit.block(
			model,
			f * CFrame.new(p) * CFrame.Angles(between(-0.3, 0.3), between(0, 3), between(-0.3, 0.3)),
			v(0.7, 0.45, 0.55),
			vary(T.rubble, 0.08),
			"rubble",
			"Rubble"
		)
	end
	local mallet = f * CFrame.new(pile + 0.3, 1.78, -2.5)
	Kit.block(model, mallet, v(0.9, 0.08, 0.1), vary(T.beam, 0.08), "beam", "MalletHandle")
	Kit.block(model, mallet * CFrame.new(0.5, 0.12, 0), v(0.3, 0.32, 0.32), vary(T.darkBeam, 0.06), "beam", "Mallet")
	Kit.settle(model)
end

-- A raised coop against the south wall with a ramp, and a wattle run of hens.
local function coop(map: Folder)
	local model = Build.model("ChickenCoop", map)
	local x = middle(Plan.COOP)
	local f = wallFrame("south", x) -- local X = world X, local z = world z - 64
	local function at(lx: number, y: number, lz: number): Vector3
		local p: Vector3 = f:PointToWorldSpace(v(lx, y, lz))
		return p
	end
	for _, lx in { -1.7, 1.7 } do
		for _, lz in { -0.8, -3.2 } do
			Kit.block(model, f * CFrame.new(lx, 0.65, lz), v(0.3, 1.3, 0.3), vary(T.beam, 0.08), "beam", "Leg")
		end
	end
	Kit.block(model, f * CFrame.new(0, 1.4, -2), v(4, 0.2, 2.8), vary(T.planks, 0.08), "planks", "Floor")
	Kit.block(model, f * CFrame.new(0, 2.5, -2), v(3.9, 2, 2.7), vary(T.planks, 0.08), "planks", "CoopHouse")
	Kit.slab(
		model,
		at(0, 4.2, -0.3),
		at(0, 3.7, -3.9),
		f.RightVector,
		4.6,
		0.4,
		vary(Kit.tone.shingle, 0.04),
		"slateRoof",
		"Roof"
	)
	Kit.block(model, f * CFrame.new(0.8, 2.1, -3.37), v(0.8, 1, 0.06), T.soot, "rock", "Hatch")
	local top, bottom = at(0.8, 1.45, -3.4), at(0.8, 0.05, -5.3)
	Kit.slab(model, top, bottom, f.RightVector, 0.8, 0.1, vary(T.planks, 0.08), "planks", "Ramp")
	for _, t in { 0.25, 0.5, 0.75 } do
		local p = top:Lerp(bottom, t) + v(0, 0.08, 0)
		Kit.rod(model, p - f.RightVector * 0.35, p + f.RightVector * 0.35, 0.07, vary(T.beam, 0.08), "beam")
	end
	-- The run.
	CK.wattle(model, at(-2.4, 0, -3.4), at(-2.4, 0, -9.2), 1.4)
	CK.wattle(model, at(-2.4, 0, -9.2), at(2.4, 0, -9.2), 1.4)
	CK.wattle(model, at(2.4, 0, -9.2), at(2.4, 0, -3.4), 1.4)
	Kit.block(model, f * CFrame.new(0, 0.03, -6.3), v(4.6, 0.06, 5.6), vary(T.thatch, 0.08), "dirt", "RunStraw")
	Kit.block(model, f * CFrame.new(-1.4, 0.2, -8.4), v(1.4, 0.4, 0.5), vary(T.planks, 0.08), "planks", "Feeder")
	for _, hen in { v(-1.2, 0.6, -5), v(0.9, 2.4, -6.2), v(-0.5, 4, -7.8), v(1.5, -1, -8.3), v(0.2, 3.3, -4.6) } do
		CK.chicken(model, f * CFrame.new(hen.X, 0.06, hen.Z) * CFrame.Angles(0, hen.Y, 0))
	end
	Kit.settle(model)
end

-- A steaming heap of muck from the stables, with a fork in it.
local function dungHeap(map: Folder)
	local model = Build.model("DungHeap", map)
	local x, z = middle(Plan.DUNG_HEAP)
	Kit.ball(model, CFrame.new(x + 0.1, -0.35, z), 2.4, vary(CK.mud, 0.06), "dirt", "Muck")
	Kit.ball(model, CFrame.new(x - 0.6, -0.3, z - 0.4), 1.4, vary(CK.mud, 0.08), "dirt", "Muck")
	Kit.ball(model, CFrame.new(x + 0.6, 0.45, z + 0.4), 1, vary(CK.mud, 0.1), "dirt", "Muck")
	for i = 1, 3 do
		Kit.block(
			model,
			CFrame.new(x + between(-0.6, 0.6), 0.6, z + between(-0.6, 0.6))
				* CFrame.Angles(between(-0.4, 0.4), i * 1.3, between(-0.4, 0.4)),
			v(1, 0.05, 0.3),
			vary(T.thatch, 0.1),
			"dirt",
			"Straw"
		)
	end
	Kit.rod(model, v(x + 0.8, 0.6, z - 0.6), v(x + 0.4, 4.4, z - 1), 0.14, vary(T.beam, 0.1), "beam", true)
	local smoke = Kit.block(model, CFrame.new(x, 0.9, z), v(0.5, 0.2, 0.5), CK.mud, "dirt", "Steam")
	smoke.Transparency = 1
	Build.smoke(smoke, 1.5, 0.05)
	Kit.settle(model)
end

---------------------------------------------------------------------------
-- Free-standing clusters.

-- The smithy's supplies, between its path and the training yard: a cart of
-- charcoal and iron, crates, sacks and bar stock on battens.
local function supply(map: Folder)
	local model = Build.model("SmithySupplies", map)
	-- Bed x 26.4..32.4, shafts east to x 36, wheels at z -18.45 and -14.55.
	Props.build("supplyCart", model, CFrame.new(29.4, 0, -16.5) * CFrame.Angles(0, math.rad(-90), 0), "ravenhold")
	Props.build("crate", model, CFrame.new(28.2, 0, -11.6) * CFrame.Angles(0, 0.2, 0), "ravenhold")
	Props.build("crate", model, CFrame.new(30.8, 0, -11.4) * CFrame.Angles(0, -0.15, 0), "ravenhold")
	Props.build("sacks", model, CFrame.new(33.4, 0, -11.5), "ravenhold")
	for _, x in { 33.7, 35.1 } do
		Kit.block(model, CFrame.new(x, 0.12, -13.9), v(0.3, 0.25, 1.8), vary(T.beam, 0.08), "beam", "Batten")
	end
	for i = 0, 4 do
		Kit.block(
			model,
			CFrame.new(34.4, 0.35, -14.5 + i * 0.3) * CFrame.Angles(0, between(-0.04, 0.04), 0),
			v(2.2, 0.2, 0.2),
			T.iron,
			"iron",
			"BarStock"
		)
	end
	Kit.settle(model)
end

-- A trough for the horses and a bucket beside the well.
local function wellTrough(map: Folder)
	local model = Build.model("WellTrough", map)
	CK.trough(model, CFrame.new(-20.4, 0, 12), 2, 1.3, 1)
	CK.bucket(model, CFrame.new(-18.9, 0, 12.1))
	Kit.settle(model)
end

-- A washing line between two posts before the barracks, a basket of linen
-- and a washtub.
local function laundry(map: Folder)
	local model = Build.model("Laundry", map)
	local _, z = middle(Plan.LAUNDRY)
	local x0, x1 = -33.2, -23.8
	local sagX, high, low = (x0 + x1) / 2, 7.6, 7.15
	for _, x in { x0, x1 } do
		Kit.block(model, CFrame.new(x, 4, z), v(0.35, 8, 0.35), vary(T.beam, 0.08), "beam", "Post")
		Kit.block(model, CFrame.new(x, 7.75, z), v(0.25, 0.25, 1.4), vary(T.beam, 0.08), "beam", "Crossbar")
		Kit.block(model, CFrame.new(x, 0.2, z), v(0.8, 0.4, 0.8), vary(T.rubble, 0.08), "rubble", "Footing")
	end
	Kit.rod(model, v(x0, high, z), v(sagX, low, z), 0.06, T.rope, "wool", true)
	Kit.rod(model, v(sagX, low, z), v(x1, high, z), 0.06, T.rope, "wool", true)
	local function ropeY(x: number): number
		return low + (high - low) * math.abs(x - sagX) / (sagX - x0)
	end
	local dyes = Kit.dyes
	for _, item in
		{
			{ x = -31.9, w = 1.3, h = 1.6, color = T.linen },
			{ x = -30.2, w = 1.6, h = 2.1, color = dyes[3] },
			{ x = -28.4, w = 1.2, h = 1.3, color = T.linen },
			{ x = -26.7, w = 1.7, h = 1.9, color = dyes[1] },
			{ x = -25, w = 1.1, h = 1.5, color = dyes[5] },
		}
	do
		CK.washing(model, CFrame.new(item.x, ropeY(item.x), z + 0.04), item.w, item.h, item.color)
	end
	CK.basket(model, CFrame.new(-32.3, 0, 21.2), 0.55, 0.7)
	Kit.ball(model, CFrame.new(-32.3, 0.75, 21.2), 0.9, vary(T.linen, 0.05), "wool", "Linen")
	Kit.drum(model, CFrame.new(-24.9, 0.4, 21.4), 0.8, 0.7, vary(T.planks, 0.08), "planks", "Washtub")
	local water = Kit.drum(model, CFrame.new(-24.9, 0.72, 21.4), 0.05, 0.62, T.water, "rock", "Water")
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	Kit.block(
		model,
		CFrame.new(-24.9, 0.9, 20.95) * CFrame.Angles(math.rad(-20), 0, 0),
		v(0.7, 1.3, 0.08),
		vary(T.planks, 0.08),
		"planks",
		"Washboard"
	)
	Kit.settle(model)
end

-- The keep's herb garden: a wattle fence with a gap facing the path, four
-- plank-edged beds of herbs, cabbages and lavender, stepping stones, and two
-- straw bee skeps on a bench. (There is no room behind the keep: its south
-- face is 3 studs from the curtain wall.)
local function herbGarden(map: Folder)
	local model = Build.model("HerbGarden", map)
	local B = Plan.HERB_GARDEN
	local x0, x1, z0, z1 = B.minX + 0.2, B.maxX - 0.2, B.minZ + 0.2, B.maxZ - 0.3
	local gate0, gate1 = 41.8, 44.6
	CK.wattle(model, v(x0, 0, z0), v(x1, 0, z0), 1.3)
	CK.wattle(model, v(x1, 0, z0), v(x1, 0, z1), 1.3)
	CK.wattle(model, v(x1, 0, z1), v(x0, 0, z1), 1.3)
	CK.wattle(model, v(x0, 0, z1), v(x0, 0, gate1), 1.3)
	CK.wattle(model, v(x0, 0, gate0), v(x0, 0, z0), 1.3)
	Kit.block(
		model,
		CFrame.new((x0 + x1) / 2, 0.02, (z0 + z1) / 2),
		v(x1 - x0, 0.08, z1 - z0),
		vary(T.dirt, 0.05),
		"dirt",
		"GardenGround"
	)
	local lavender, sage, cabbage = Build.rgb(118, 98, 150), Build.rgb(120, 130, 100), Build.rgb(98, 120, 70)
	for i, centre in
		{ Vector2.new(45.2, 41.2), Vector2.new(49.8, 41.2), Vector2.new(45.2, 45.4), Vector2.new(49.8, 45.4) }
	do
		local cx, cz = centre.X, centre.Y
		Kit.block(model, CFrame.new(cx, 0.28, cz), v(3.6, 0.56, 2.6), vary(T.planks, 0.08), "planks", "Bed")
		Kit.block(model, CFrame.new(cx, 0.43, cz), v(3.3, 0.14, 2.3), vary(CK.mud, 0.06), "dirt", "Soil")
		for _, dx in { -1.1, 0, 1.1 } do
			for _, dz in { -0.55, 0.55 } do
				local size = if i == 4 then 0.8 else between(0.5, 0.75)
				local color = if i == 2 then sage elseif i == 4 then cabbage else nil
				local at = v(cx + dx + between(-0.1, 0.1), 0.5 + size * 0.3, cz + dz + between(-0.1, 0.1))
				CK.plant(model, at, size, color)
				if i == 3 then
					Kit.ball(
						model,
						CFrame.new(at + v(0, size * 0.45, 0)),
						0.28,
						vary(lavender, 0.08),
						"wool",
						"Flowers"
					)
				end
			end
		end
	end
	for _, x in { 43, 44.6, 46.3, 48, 49.7, 51.4 } do
		Kit.block(
			model,
			CFrame.new(x, 0.05, 43.3 + between(-0.12, 0.12)) * CFrame.Angles(0, between(-0.4, 0.4), 0),
			v(0.9, 0.14, 0.8),
			vary(T.flagstone, 0.06),
			"flagstone",
			"SteppingStone"
		)
	end
	-- Bee skeps on a bench in the south-east corner.
	Kit.block(model, CFrame.new(51.6, 0.9, 47.6), v(2.2, 0.15, 0.7), vary(T.planks, 0.08), "planks", "BeeBench")
	for _, x in { 50.8, 52.4 } do
		Kit.block(model, CFrame.new(x, 0.42, 47.6), v(0.2, 0.84, 0.6), vary(T.beam, 0.08), "beam", "Leg")
	end
	for _, x in { 51, 52.1 } do
		Kit.drum(model, CFrame.new(x, 1.275, 47.6), 0.6, 0.42, vary(T.thatch, 0.06), "dirt", "Skep")
		Kit.ball(model, CFrame.new(x, 1.575, 47.6), 0.84, vary(T.thatch, 0.06), "dirt", "SkepTop")
		Kit.block(model, CFrame.new(x, 1.06, 47.2), v(0.25, 0.14, 0.06), T.soot, "rock", "SkepDoor")
	end
	CK.bucket(model, CFrame.new(52.2, 0, 39))
	Kit.settle(model)
end

-- A cart of hay being unloaded into the hay shed, a bale with a fork in it,
-- and sacks.
local function hayCart(map: Folder)
	local model = Build.model("HayCart", map)
	-- Bed x 45.5..51.5, shafts east to x 55.1, wheels at z 19.55 and 23.45.
	Props.build("hayCart", model, CFrame.new(48.5, 0, 21.5) * CFrame.Angles(0, math.rad(-90), 0), "ravenhold")
	Props.build("bale", model, CFrame.new(46, 0, 25) * CFrame.Angles(0, 0.1, 0), "ravenhold")
	Props.build("sacks", model, CFrame.new(54.5, 0, 25), "ravenhold")
	local fork = vary(T.beam, 0.1)
	local foot, top = v(46.6, 1.2, 25.2), v(46.9, 4.8, 25.5)
	Kit.rod(model, foot, top, 0.14, fork, "beam", true)
	Kit.settle(model)
end

-- Post-and-rail fences on two sides of the training yard, with wooden
-- practice swords leaning on the south run.
local function trainingRails(map: Folder)
	local model = Build.model("TrainingRails", map)
	local wood = Kit.tone.oakGrey
	for _, b in { Plan.TRAINING_RAIL_S, Plan.TRAINING_RAIL_W } do
		local alongX = b.maxX - b.minX > b.maxZ - b.minZ
		local a = if alongX
			then v(b.minX + 0.2, 0, (b.minZ + b.maxZ) / 2)
			else v((b.minX + b.maxX) / 2, 0, b.minZ + 0.2)
		local e = if alongX then v(b.maxX - 0.2, 0, a.Z) else v(a.X, 0, b.maxZ - 0.2)
		local length = (e - a).Magnitude
		local posts = math.max(1, math.round(length / 3.4))
		for i = 0, posts do
			local p = a:Lerp(e, i / posts)
			Kit.block(
				model,
				CFrame.new(p.X, 1.5, p.Z) * CFrame.Angles(0, between(-0.2, 0.2), between(-0.03, 0.03)),
				v(0.4, 3, 0.4),
				vary(wood, 0.05),
				"beam",
				"FencePost"
			)
		end
		for _, y in { 1.2, 2.5 } do
			Kit.rod(model, a + v(0, y, 0), e + v(0, y + between(-0.08, 0.08), 0), 0.22, vary(wood, 0.05), "beam")
		end
	end
	local S = Plan.TRAINING_RAIL_S
	for i, x in { 22.4, 22.9, 28.1 } do
		local foot = v(x, 0.05, S.minZ - 0.7)
		local top = v(x + 0.15 * i, 2.5, S.minZ + 0.1)
		Kit.rod(model, foot, top, 0.18, vary(Kit.tone.board, 0.06), "beam")
		local cf = CFrame.lookAt(foot, top)
		Kit.block(
			model,
			cf * CFrame.new(0, 0, -(top - foot).Magnitude + 0.7),
			v(0.7, 0.1, 0.12),
			vary(Kit.tone.oak, 0.05),
			"beam",
			"Guard"
		)
	end
	Kit.settle(model)
end

function Life.build(map: Folder)
	northStore(map)
	westWood(map)
	eastStore(map)
	scaffold(map)
	task.wait()
	coop(map)
	dungHeap(map)
	supply(map)
	task.wait()
	wellTrough(map)
	laundry(map)
	herbGarden(map)
	hayCart(map)
	trainingRails(map)
end

return Life
