--!strict
-- The four forest corners and what hides in them, plus pines scattered between
-- the areas. Built last: pines keep clear of every target, pad and spawn (and of
-- the reserved rectangles of the other areas), so nothing stands in front of a face.
--
--   north-east (150, -150)  a rock arch with a target under it and one on top
--   north-west (-150, -150) a rock lookout 18 up, a ladder, an Epic on top
--   south-east (150, 140)   a treehouse deck 22 up in a giant pine; launch pad
--   south-west (-150, 150)  a lumber camp: log stacks, a sawhorse, a hut

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local Forest = {}

type Rect = { number }

-- x0, x1, z0, z1 of areas the random pines must not enter.
local RESERVED: { Rect } = {
	{ -52, 52, -52, 52 }, -- square
	{ -125, 125, -140, -58 }, -- cottage lane
	{ -40, 40, -178, -90 }, -- workshop and its yard
	{ 36, 96, -9, 9 }, -- east path
	{ 78, 192, -52, 52 }, -- pond and skating hut
	{ 104, 136, 30, 198 }, -- creek and bridge
	{ -9, 9, 36, 92 }, -- south path
	{ -96, -2, 78, 160 }, -- ice fort
	{ -198, -86, -64, 104 }, -- ski hill and jump
	{ -100, -36, -9, 9 }, -- west path
	{ 128, 172, -162, -138 }, -- rock arch
	{ -168, -132, -164, -136 }, -- rock lookout
	{ 132, 168, 122, 160 }, -- treehouse
	{ -172, -128, 136, 176 }, -- lumber camp
}

local function reserved(x: number, z: number, avoid: { Vector3 }): boolean
	for _, r in RESERVED do
		if x > r[1] and x < r[2] and z > r[3] and z < r[4] then
			return true
		end
	end
	for _, p in avoid do
		local dx, dz = x - p.X, z - p.Z
		if dx * dx + dz * dz < 81 then
			return true
		end
	end
	return false
end

----------------------------------------------------------------------------
-- Landmarks
----------------------------------------------------------------------------

local function arch(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("RockArch", parent), 150, -150)
	for _, sx in { -9.5, 9.5 } do
		Kit.box(c, sx, 0, 0, 8, 14, 9, Kit.ROCK, M.Slate)
		Kit.box(c, sx + 0.8, 14, 0, 6, 4, 7, Kit.ROCK_DARK, M.Slate)
		Kit.ghost(Kit.box(c, sx + 0.8, 18, 0, 6.4, 0.5, 7.4, Kit.SNOW))
	end
	Kit.box(c, 0, 14, 0, 26, 6, 9, Kit.ROCK, M.Slate)
	Kit.ghost(Kit.box(c, 0, 20, 0, 26.6, 0.6, 9.6, Kit.SNOW))
	Kit.rock(c.parent, 128, -142, 5, 20)
	Kit.rock(c.parent, 171, -158, 6, 50)
	Kit.rock(c.parent, 145, -134, 3, 80)
	Kit.snowman(c.parent, 160, -136, 150, -120, 1.1, C.pink)
	Kit.spot(spots, "Common", 150, 3.5, -150, 150, -100, true)
	Kit.spot(spots, "Rare", 150, 26.5, -150, 150, -100, nil, Kit.bob(2, 3.6))
end

local function lookout(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("RockLookout", parent), -150, -150)
	Kit.box(c, 0, 0, 0, 26, 18, 22, Kit.ROCK, M.Slate)
	Kit.ghost(Kit.box(c, 0, 18, 0, 26.6, 0.6, 22.6, Kit.SNOW)).CanCollide = true
	for _, sx in { -12.2, 12.2 } do
		Kit.box(c, sx, 18.6, 0, 0.5, 2.4, 22, C.woodLight, M.Wood)
	end
	Kit.box(c, 0, 18.6, -10.7, 26, 2.4, 0.5, C.woodLight, M.Wood)
	Kit.truss(c, 6, 0, 12, 19.6, C.orange)
	Kit.rock(c.parent, -172, -133, 4.5, 10)
	Kit.rock(c.parent, -128, -136, 5.5, -40)
	Kit.spot(spots, "Epic", -150, 18.6 + 3.3, -150, -150, -100, true)
	Kit.spot(spots, "Common", -134, 3.5, -128, -134, -90, true)
end

local function treehouse(parent: Instance, spots: { Build.Spot }, pads: { Vector3 })
	local model = Build.model("Treehouse", parent)
	local c = Kit.ctx(model, 150, 140)
	Kit.pine(model, 150, 140, 2.4)
	Kit.cyl(c, 0, 0, 0, 24, 4.2, C.trunk, M.Wood)
	Kit.cyl(c, 0, 22, 0, 0.8, 21, C.woodLight, M.WoodPlanks)
	Kit.cyl(c, 0, 21.4, 0, 0.6, 18.4, C.woodDark, M.Wood)
	-- Brace logs under the deck.
	for i = 0, 5 do
		local a = math.rad(i * 60)
		local brace = Kit.sub(c, math.cos(a) * 5, 17.5, math.sin(a) * 5, -i * 60 + 90)
		Kit.ghost(Kit.box(brace, 0, 0, 0, 0.6, 0.6, 9, C.woodDark, M.Wood))
	end
	-- Rail: posts every 30 degrees, a gap on the south-west (pad) and north sides.
	for i = 0, 11 do
		local deg = i * 30
		if deg ~= 210 and deg ~= 240 and deg ~= 270 then
			local a = math.rad(deg)
			Kit.box(c, math.cos(a) * 9.6, 22.8, math.sin(a) * 9.6, 0.5, 3, 0.5, C.woodDark, M.Wood)
			local b = math.rad(deg + 15)
			local rail = Kit.sub(c, math.cos(b) * 9.4, 24.4, math.sin(b) * 9.4, -(deg + 15))
			Kit.box(rail, 0, 0, 0, 0.3, 0.4, 5.0, C.woodLight, M.Wood)
		end
	end
	Kit.truss(c, 0, 0, -11.2, 23.6, C.orange)
	for _, deg in { 110, 160 } do
		local a = math.rad(deg)
		local b = Kit.sub(c, math.cos(a) * 6.3, 22.8, math.sin(a) * 6.3, -deg + 90)
		Kit.box(b, 0, 0, 0, 4, 0.5, 1.2, C.wood, M.WoodPlanks)
		Kit.box(b, -1.7, 0, 0, 0.3, 0.5, 1.0, C.black)
		Kit.box(b, 1.7, 0, 0, 0.3, 0.5, 1.0, C.black)
	end
	Kit.bulb(c, 3.2, 28.4, 3.2, 1.1, true)
	Kit.bulb(c, -3.2, 28.4, -3.2, 1.1, true)
	-- A target on the deck's far side, facing the pad.
	Kit.spot(spots, "Common", 153, 22.8 + 3.2, 143.5, 136, 130, true)
	-- Launch pad at the foot: up onto the deck.
	local padAt = V(136, 0, 130)
	Build.launchPad(model, CFrame.lookAt(padAt, V(150, 0, 140)), 105)
	table.insert(pads, padAt)
end

local function camp(parent: Instance, spots: { Build.Spot })
	local model = Build.model("LumberCamp", parent)
	local c = Kit.ctx(model, -150, 150)
	-- Stacked logs: three rows of lying cylinders.
	for row = 0, 2 do
		for i = 0, 5 - row do
			local log = Kit.sub(c, -9 + i * 1.7 + row * 0.85, 0.9 + row * 1.5, 0, 0)
			Build.cylinder(
				model,
				log.origin * CFrame.Angles(math.rad(90), 0, 0),
				10,
				1.7,
				if (i + row) % 2 == 0 then C.wood else C.woodDark,
				M.Wood
			)
		end
	end
	Kit.ghost(Kit.box(c, 0, 4.6, 0, 11, 0.4, 2.4, Kit.SNOW))
	-- Sawhorse and a stump with an axe.
	for _, sx in { -1.4, 1.4 } do
		Kit.box(c, 16 + sx, 0, 8, 0.4, 3.6, 3, C.woodDark, M.Wood)
	end
	Kit.box(c, 16, 3.4, 8, 3.6, 0.4, 0.5, C.wood, M.Wood)
	Kit.cyl(c, 22, 0, 4, 2.2, 3, C.woodLight, M.Wood)
	Kit.ghost(Kit.box(c, 22, 2.2, 4, 0.3, 2.6, 0.3, C.trunk))
	-- A small hut with a snowy roof.
	local hut = Kit.face(model, -150, 166, -150, 100)
	Kit.box(hut, 0, 0, 0, 10, 7, 8, C.woodDark, M.WoodPlanks)
	Kit.box(hut, 0, 0, -4.05, 3.2, 5.6, 0.3, C.black)
	Kit.gableRoof(hut, 10, 8, 7, 3.4, 1, Kit.GREEN)
	Kit.chimney(hut, 2.5, 1, 7, 3.4, 8, 1)
	Kit.snowman(model, -134, 142, -150, 100, 1.1, Kit.RED)
	Kit.sled(model, -166, 142, 25, C.teal)
	Kit.spot(spots, "Common", -150, 3.5, 137, -150, 100, true)
end

----------------------------------------------------------------------------
-- Pines
----------------------------------------------------------------------------

local function stand(parent: Instance, box: Rect, count: number, rng: Random, avoid: { Vector3 })
	local placed = 0
	local tries = 0
	while placed < count and tries < count * 8 do
		tries += 1
		local x = rng:NextNumber(box[1], box[2])
		local z = rng:NextNumber(box[3], box[4])
		if not reserved(x, z, avoid) then
			placed += 1
			local scale = rng:NextNumber(0.9, 1.7)
			if placed % 3 == 0 then
				Kit.pineLite(parent, x, z, scale * 1.1)
			else
				Kit.pine(parent, x, z, scale, if placed % 2 == 0 then Kit.PINE_LIGHT else Kit.PINE)
			end
		end
	end
end

function Forest.build(parent: Instance, spots: { Build.Spot }, pads: { Vector3 }, avoid: { Vector3 })
	local area = Build.model("Forest", parent)
	arch(area, spots)
	lookout(area, spots)
	treehouse(area, spots, pads)
	camp(area, spots)

	-- Everything the pines must keep clear of: every target (and its post), pad, spawn.
	local keep = table.clone(avoid)
	for _, spot in spots do
		table.insert(keep, spot.cframe.Position)
	end
	for _, pad in pads do
		table.insert(keep, pad)
	end
	local pines = Build.model("Pines", area)
	local rng = Random.new(4242)
	-- Four corner stands, then a thin scatter along the edges.
	stand(pines, { 100, 194, -194, -100 }, 34, rng, keep)
	stand(pines, { -194, -100, -194, -100 }, 34, rng, keep)
	stand(pines, { 100, 194, 108, 194 }, 34, rng, keep)
	stand(pines, { -194, -100, 108, 194 }, 34, rng, keep)
	stand(pines, { -194, 194, -194, -150 }, 14, rng, keep)
	stand(pines, { -194, 194, 160, 194 }, 14, rng, keep)
	stand(pines, { -100, 100, -194, 194 }, 26, rng, keep)
	-- A few boulders and drifts out in the open.
	for _ = 1, 14 do
		local x, z = rng:NextNumber(-190, 190), rng:NextNumber(-190, 190)
		if not reserved(x, z, keep) then
			Kit.rock(area, x, z, rng:NextNumber(2.4, 4.5), rng:NextNumber(0, 180))
		end
		local dx, dz = rng:NextNumber(-190, 190), rng:NextNumber(-190, 190)
		if not reserved(dx, dz, keep) then
			Kit.drift(area, dx, dz, rng:NextNumber(7, 12), rng:NextNumber(3, 5), rng:NextNumber(6, 10))
		end
	end
end

return Forest
