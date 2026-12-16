--!strict
-- The oasis in the south-west: a round pool (centre (-80, 105), radius 16, water
-- surface at y -2) with a rocky islet in the middle reached by stepping stones,
-- ringed by palm trees, reeds, shore rocks and a little camp. Targets: two on the
-- shore, one Epic on the islet.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

local Oasis = {}

local PX, PZ, R = Layout.POOL.x, Layout.POOL.z, Layout.POOL.radius
local REED = Color3.fromRGB(110, 160, 70)
local SHORE_ROCK = Color3.fromRGB(190, 150, 120)

local function ringPoint(radius: number, degrees: number): (number, number)
	local a = math.rad(degrees)
	return PX + math.cos(a) * radius, PZ + math.sin(a) * radius
end

local function islet(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Islet", parent), PX, PZ)
	-- The pool floor is at y -8: the rock stands on it and rises just above the water.
	Kit.cyl(c, 0, -8.5, 0, 9.5, 8, SHORE_ROCK, M.Slate)
	Kit.cyl(c, 0, 0.8, 0, 0.4, 6.4, Color3.fromRGB(150, 180, 100), M.Fabric)
	Kit.tilt(c, 1.5, 1.8, -1, 3, 3, 3, 10, 30, 8, Layout.ROCK[2], nil)
	Props.palm(c, -2, 1.5, 11, 200)
	-- Stepping stones from the east shore.
	for i = 0, 3 do
		local d = Kit.cyl(c, 7 + i * 2.6, -8.5, 0, 8.6 + (i % 2) * 0.1, 3.2, SHORE_ROCK, M.Slate)
		d.Name = "Stepping stone"
	end
	Kit.spotAt(c, spots, "Epic", 0, 0.8 + 2.3 + 1.5 + 0.6, 3.2, 40, -30, nil, Kit.bob(1.5, 3.4))
end

local function shore(parent: Instance, spots: { Build.Spot })
	local model = Build.model("Shore", parent)
	local c = Kit.ctx(model, 0, 0)
	local rng = Kit.rng
	-- Rocks around the water's edge (the pool is a 4-stud grid circle, so overlap its rim).
	for i = 0, 27 do
		local deg = i * (360 / 28) + rng:NextNumber(-4, 4)
		local x, z = ringPoint(R + 1.6 + rng:NextNumber(0, 1.4), deg)
		local s = rng:NextNumber(1.8, 3.4)
		Kit.tilt(c, x, s * 0.3, z, s, s * 0.7, s * 1.1, 0, rng:NextNumber(0, 90), 0, SHORE_ROCK, M.Slate)
	end
	-- Reeds in clumps.
	for i = 0, 17 do
		local deg = i * 20 + rng:NextNumber(-6, 6)
		local x, z = ringPoint(R + 0.4, deg)
		for _ = 1, 3 do
			local h = rng:NextNumber(3, 5.5)
			Kit.ghost(
				Kit.tilt(
					c,
					x + rng:NextNumber(-1, 1),
					h / 2,
					z + rng:NextNumber(-1, 1),
					0.35,
					h,
					0.35,
					rng:NextNumber(-8, 8),
					0,
					rng:NextNumber(-8, 8),
					REED,
					M.Fabric
				)
			)
		end
	end
	-- Palms around the oasis.
	for i = 0, 11 do
		local deg = i * 30 + rng:NextNumber(-8, 8)
		local x, z = ringPoint(R + 5 + rng:NextNumber(0, 8), deg)
		if z < 133 then
			Props.palm(c, x, z, rng:NextNumber(11, 16), deg + 180 + rng:NextNumber(-30, 30))
		end
	end
	-- A small camp on the north-east shore: tent, fire ring, log seats, crates.
	local camp = Kit.ctx(Build.model("Camp", model), PX + 25, PZ - 19, 200)
	Kit.wedge(camp, 0, 0, 0, 7, 5.5, 5, 0, Color3.fromRGB(240, 220, 170), M.Fabric)
	Kit.wedge(camp, 0, 0, 0, 7, 5.5, 5, 180, Color3.fromRGB(230, 205, 150), M.Fabric)
	Kit.box(camp, 0, 0, 0, 7, 0.4, 5, Color3.fromRGB(176, 130, 90), M.Wood)
	Kit.ghost(Kit.box(camp, 0, 0, 2.55, 0.3, 4.4, 0.3, Props.PLANK_DARK, M.Wood))
	Kit.ghost(Kit.box(camp, 0, 0, -2.55, 0.3, 4.4, 0.3, Props.PLANK_DARK, M.Wood))
	for i = 0, 7 do
		local a = math.rad(i * 45)
		Kit.ghost(
			Kit.tilt(
				camp,
				7 + math.cos(a) * 1.8,
				0.3,
				4 + math.sin(a) * 1.8,
				0.9,
				0.7,
				0.9,
				0,
				i * 45,
				0,
				C.stoneDark,
				nil
			)
		)
	end
	Kit.ghost(Kit.tilt(camp, 7, 0.4, 4, 0.8, 0.8, 2.4, 0, 20, 0, Props.PLANK_DARK, M.Wood))
	Kit.ghost(Kit.tilt(camp, 7, 0.4, 4, 0.8, 0.8, 2.4, 0, 110, 0, Props.PLANK_DARK, M.Wood))
	Kit.cylZ(camp, 7, 0.7, 8, 5, 1, Props.PLANK, M.Wood)
	Kit.cylZ(camp, 11, 0.7, 4, 5, 1, Props.PLANK, M.Wood)
	Props.crate(camp, -5, 5, 2.4)
	Props.barrel(camp, -7.5, 5)
	-- Targets on the shore: east, behind a palm; and west, among rocks.
	Kit.spot(spots, "Common", PX + 26, 4.6, PZ + 8, PX + 6, PZ + 8, true, nil)
end

function Oasis.build(parent: Model): { Build.Spot }
	local area = Build.model("Oasis", parent)
	local spots: { Build.Spot } = {}
	islet(area, spots)
	shore(area, spots)
	return spots
end

return Oasis
