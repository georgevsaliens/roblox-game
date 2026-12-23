--!strict
-- The forest round the battlefield: pines, oaks and bushes from the place's
-- saved models (or part-built ones when a model is missing), an undergrowth
-- of bushes, ferns, fallen logs and stumps that is richest at the forest
-- edge the knights look at, and mossy rocks. Tree and rock spots come from
-- WorldPlan, so none stands on a road, the field or a camp; none stands in
-- the farmland between the river and the roads either (Kit.farmland), where
-- OutsideField puts single oaks in the hedgerows. Undergrowth keeps off the
-- open ground too. Separate pass-through thickets skirt the walls, bridge
-- and abbey trail.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Valley = require(ReplicatedStorage.Shared.logic.Valley)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)

local OutsideTrees = {}

local M = Enum.Material
local rgb = Build.rgb
local UP = Kit.UP

-- Heights in studs, from the smallest to the largest planned tree.
local PINE_HEIGHT = { 28, 45 }
local OAK_HEIGHT = { 22, 34 }
-- Undergrowth is richer within this distance of the open ground.
local EDGE = 70

local PINE_GREENS = { rgb(40, 58, 38), rgb(34, 52, 36), rgb(46, 64, 42), rgb(38, 56, 44) }
local OAK_GREENS = { rgb(70, 90, 44), rgb(80, 98, 48), rgb(62, 84, 42), rgb(96, 102, 50) }
local FERN_GREENS = { rgb(72, 96, 48), rgb(84, 104, 52), rgb(64, 86, 46) }

local function shade(color: Color3, scale: number): Color3
	return Color3.new(math.min(color.R * scale, 1), math.min(color.G * scale, 1), math.min(color.B * scale, 1))
end

local function openDistance(x: number, z: number): number
	return (WorldPlan.openDistance(x, z))
end

---------------------------------------------------------------------------
-- Part-built trees, for a place without the saved models.

-- Pine tiers as fractions of the tree's height: where the tier starts, how
-- tall it is, and how far its branches reach from the trunk.
local PINE_TIERS = { { 0.2, 0.36, 0.25 }, { 0.4, 0.32, 0.19 }, { 0.58, 0.28, 0.13 } }

-- A pine `h` tall (11 parts): a bark trunk, three tiers of three drooping
-- needle fans narrowing upward, and a spire.
local function pine(parent: Instance, base: CFrame, h: number)
	Kit.drum(
		parent,
		"bark",
		h * 0.8,
		h * 0.055,
		base * CFrame.new(0, h * 0.4 - 0.5, 0),
		Build.vary(Kit.pick(Kit.colors.bark), 0.06),
		"solid"
	)
	local green = Kit.pick(PINE_GREENS)
	local turn = Kit.yaw()
	for k, tier in PINE_TIERS do
		local y0, height, reach = tier[1] * h, tier[2] * h, tier[3] * h
		-- Each fan is a wedge, tall at the trunk and thin at its tip. The three
		-- backs close into a triangle round the trunk, so no flat face shows.
		local length = reach / 1.33
		local width = length * 1.15
		local core = width / (2 * math.sqrt(3))
		for i = 0, 2 do
			local yaw = turn + k * math.pi / 3 + i * math.pi * 2 / 3
			Kit.piece(
				parent,
				"wedge",
				M.LeafyGrass,
				Vector3.new(width, height, length),
				base
					* CFrame.Angles(0, yaw, 0)
					* CFrame.new(0, y0 + height / 2, -(core + length / 2))
					* CFrame.Angles(Kit.range(-0.08, 0.03), 0, Kit.range(-0.05, 0.05)),
				Build.vary(green, 0.07),
				"shade"
			)
		end
	end
	Kit.block(
		parent,
		M.LeafyGrass,
		Vector3.new(h * 0.045, h * 0.22, h * 0.045),
		base * CFrame.new(0, h * 0.89, 0) * CFrame.Angles(0, math.pi / 4, 0),
		Build.vary(green, 0.07),
		"shade"
	)
end

-- An oak `h` tall (13 parts): a stout bark trunk with a root flare, three
-- boughs, and eight overlapping leaf masses, darker below and lighter on top.
local function oak(parent: Instance, base: CFrame, h: number)
	local bark = Build.vary(Kit.pick(Kit.colors.bark), 0.06)
	Kit.drum(parent, "bark", h * 0.5 + 0.5, h * 0.09, base * CFrame.new(0, h * 0.25 - 0.25, 0), bark, "solid")
	Kit.drum(parent, "bark", h * 0.07, h * 0.14, base * CFrame.new(0, h * 0.02, 0), Build.vary(bark, 0.05), "solid")
	local green = Kit.pick(OAK_GREENS)
	local function leaves(offset: Vector3, diameter: number, light: number)
		Kit.piece(
			parent,
			"ball",
			M.LeafyGrass,
			Vector3.one * diameter * h,
			base * CFrame.new(offset * h),
			shade(Build.vary(green, 0.08), light),
			"shade"
		)
	end
	local turn = Kit.yaw()
	for i = 0, 2 do
		local a = turn + i * math.pi * 2 / 3 + Kit.range(-0.3, 0.3)
		local tip = Vector3.new(math.cos(a) * 0.24, 0.58, math.sin(a) * 0.24)
		Kit.beam(
			parent,
			base:PointToWorldSpace(Vector3.new(0, h * 0.36, 0)),
			base:PointToWorldSpace(tip * h),
			h * 0.04,
			"bark",
			bark,
			"decor",
			true
		)
		leaves(tip, Kit.range(0.3, 0.36), 0.9)
		local between = a + math.pi / 3
		leaves(Vector3.new(math.cos(between) * 0.2, 0.72, math.sin(between) * 0.2), Kit.range(0.26, 0.3), 1)
	end
	leaves(Vector3.new(0, 0.64, 0), 0.44, 0.95)
	leaves(Vector3.new(Kit.range(-0.04, 0.04), 0.84, Kit.range(-0.04, 0.04)), 0.32, 1.1)
end

-- An invisible trunk to bump into: saved tree models pass people through.
local function collider(parent: Instance, base: CFrame, radius: number)
	local part = Build.cylinder(parent, {
		name = "TrunkCollider",
		size = Vector3.new(12, radius * 2, radius * 2),
		cframe = base * CFrame.new(0, 5.5, 0) * UP,
		color = Kit.colors.bark[1],
		transparency = 1,
	})
	part.CastShadow = false
	part.CanQuery = false
	part.CanTouch = false
end

local function tree(parent: Instance, spot: WorldPlan.Spot)
	local isPine = spot.kind == "pine"
	local heights = if isPine then PINE_HEIGHT else OAK_HEIGHT
	local t = math.clamp((spot.size - 0.75) / 0.65, 0, 1)
	local h = (heights[1] + (heights[2] - heights[1]) * t) * Kit.range(0.9, 1.1)
	local y = Kit.groundUnder(spot.x, spot.z, 1.5) - 0.3
	local base = CFrame.new(spot.x, y, spot.z)
		* CFrame.Angles(Kit.range(-0.035, 0.035), spot.yaw, Kit.range(-0.035, 0.035))
	local model = Build.model(if isPine then "Pine" else "Oak", parent)
	if Kit.asset(if isPine then "PineTree" else "OakTree", model, base, h) then
		collider(model, base, h * (if isPine then 0.024 else 0.04))
	elseif isPine then
		pine(model, base, h)
	else
		oak(model, base, h)
	end
end

-- A lone oak `h` tall standing at (x, z): a hedgerow tree.
function OutsideTrees.oakAt(parent: Instance, x: number, z: number, h: number)
	tree(parent, {
		kind = "oak",
		x = x,
		z = z,
		yaw = Kit.yaw(),
		size = 0.75 + (h - OAK_HEIGHT[1]) / (OAK_HEIGHT[2] - OAK_HEIGHT[1]) * 0.65,
	})
end

---------------------------------------------------------------------------
-- Undergrowth.

local function bush(parent: Instance, x: number, z: number)
	local h = Kit.range(4, 7)
	local base = CFrame.new(x, Kit.groundUnder(x, z, 1) - 0.3, z) * CFrame.Angles(0, Kit.yaw(), 0)
	if Kit.asset("Bush", parent, base, h) then
		return
	end
	local green = Build.vary(Kit.pick(OAK_GREENS), 0.1)
	for _, mass in { { 0, 0.42, 0, 0.75 }, { 0.32, 0.3, 0.12, 0.55 }, { -0.28, 0.28, -0.15, 0.6 } } do
		Kit.piece(
			parent,
			"ball",
			M.LeafyGrass,
			Vector3.one * mass[4] * h,
			base * CFrame.new(mass[1] * h, mass[2] * h, mass[3] * h),
			Build.vary(green, 0.06),
			"decor"
		)
	end
end

-- A fern: three or five flat fronds fanning out from the middle, tips raised.
local function fern(parent: Instance, x: number, z: number)
	local y = Kit.groundUnder(x, z, 0.5)
	local cliff = Ground.heightAt(x, z) - y > 0.55
	local distant = openDistance(x, z) > EDGE
	local green = Kit.pick(FERN_GREENS)
	local s = Kit.range(0.8, 1.25)
	local turn = Kit.yaw()
	for i = 0, 4 do
		local yaw = turn + i * math.pi * 2 / 5 + Kit.range(-0.25, 0.25)
		local length = 2.8 * s * Kit.range(0.85, 1.1)
		local pitch = Kit.range(0.3, 0.6)
		local color = Build.vary(green, 0.08)
		-- Skip exposed cliff faces and thin out distant fans. Roll all
		-- five fronds first so the next tree keeps its size and lean.
		if cliff or (distant and (i == 1 or i == 3)) then
			continue
		end
		Kit.piece(
			parent,
			"wedge",
			M.LeafyGrass,
			Vector3.new(0.08, 0.9 * s, length),
			CFrame.new(x, y + 0.1, z)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(pitch, 0, 0)
				* CFrame.new(0, 0, -length / 2)
				* UP,
			color,
			"decor"
		)
	end
end

-- A fallen log following the ground, moss along its top.
local function log(parent: Instance, x: number, z: number)
	local yaw = Kit.yaw()
	local half = Kit.range(3.5, 6.5)
	local d = Kit.range(1.2, 2)
	local dx, dz = math.cos(yaw) * half, math.sin(yaw) * half
	local a = Vector3.new(x - dx, Kit.groundUnder(x - dx, z - dz, 0) + d * 0.32, z - dz)
	local b = Vector3.new(x + dx, Kit.groundUnder(x + dx, z + dz, 0) + d * 0.32, z + dz)
	local bark = Build.vary(Kit.pick(Kit.colors.bark), 0.08)
	local moss = Build.vary(rgb(70, 92, 46), 0.08)
	-- A log spanning a drop looks suspended against the cliff.
	if math.abs(a.Y - b.Y) > half or (a.Y + b.Y) / 2 > Ground.heightAt(x, z) + d * 0.65 then
		return
	end
	Kit.beam(parent, a, b, d, "bark", bark, "decor", true)
	local lift = Vector3.new(0, d * 0.47, 0)
	local mossA, mossB = a:Lerp(b, 0.12) + lift, a:Lerp(b, 0.7) + lift
	Kit.block(
		parent,
		M.LeafyGrass,
		Vector3.new(d * 0.5, 0.12, (mossB - mossA).Magnitude),
		Kit.along(mossA, mossB),
		moss,
		"decor"
	)
end

local function stump(parent: Instance, x: number, z: number)
	local d = Kit.range(1.6, 2.6)
	local h = Kit.range(0.8, 1.8)
	local y = Kit.groundUnder(x, z, d / 2) - 0.2
	Kit.drum(
		parent,
		"bark",
		h + 0.2,
		d,
		CFrame.new(x, y + h / 2, z),
		Build.vary(Kit.pick(Kit.colors.bark), 0.08),
		"decor"
	)
	Kit.drum(
		parent,
		"beam",
		0.06,
		d - 0.25,
		CFrame.new(x, y + h + 0.12, z),
		Build.vary(Kit.colors.cutWood, 0.08),
		"decor"
	)
end

-- A point `minR`..`maxR` from (x, z) in a random direction.
local function near(x: number, z: number, minR: number, maxR: number): (number, number)
	local a, r = Kit.yaw(), Kit.range(minR, maxR)
	return x + math.cos(a) * r, z + math.sin(a) * r
end

local function undergrowth(parent: Instance, spot: WorldPlan.Spot)
	local edge = openDistance(spot.x, spot.z) < EDGE
	if Kit.chance(if edge then 0.6 else 0.25) then
		local x, z = near(spot.x, spot.z, 4, 9)
		if openDistance(x, z) > 2 then
			bush(parent, x, z)
		end
	end
	for _ = 1, if edge then 2 else 1 do
		if Kit.chance(if edge then 0.4 else 0.15) then
			local x, z = near(spot.x, spot.z, 2.5, 6)
			if openDistance(x, z) > 2 then
				fern(parent, x, z)
			end
		end
	end
	if Kit.chance(0.08) then
		local x, z = near(spot.x, spot.z, 5, 10)
		if openDistance(x, z) > 7 then
			log(parent, x, z)
		end
	elseif Kit.chance(0.07) then
		local x, z = near(spot.x, spot.z, 3, 7)
		if openDistance(x, z) > 2 then
			stump(parent, x, z)
		end
	end
end

---------------------------------------------------------------------------

-- Low brambles collect in the shelter of the plinths, on field
-- margins and in pockets along the abbey climb. Leave the doorway,
-- siege pads and ladder landings open. Each group has a tall heart,
-- smaller shoots on the sunny edge and a stone breaking the turf.
local THICKETS = {
	-- x, z, height, direction along the bank in degrees
	{ -77, -60, 3.1, 30 },
	{ -56, -57, 3.8, 4 },
	{ -45, -56, 2.1, -8 },
	{ -24, -58, 2.5, 63 },
	{ 23, -61, 3.2, -42 },
	{ 32, -57, 2.4, -6 },
	{ 51, -56, 3.6, 4 },
	{ 59, -60, 2.6, 38 },
	{ 75, -61, 3.7, -36 },
	{ -77, -29, 2.9, 84 },
	{ 77, -35, 2.2, 94 },
	{ 77, 25, 3.3, 79 },
	{ -78, 35, 3.5, 90 },
	{ -45, 77, 3.3, 2 },
	{ 27, 77, 2.8, -5 },
	{ -48, -82, 1.9, -15 },
	{ 39, -89, 2.1, 24 },
	{ -101, -98, 3.6, 8 },
	-- Discontinuous strands of scrub and shingle above the waterline.
	{ -87, -121, 2.5, 4 },
	{ -69, -120, 3.6, -30 },
	{ -51, -123, 2.6, 8 },
	{ -40, -115, 1.9, 52 },
	{ 39, -121, 3.1, 16 },
	{ 57, -116, 2.4, 65 },
	{ 85, -121, 3.9, 28 },
	{ 92, -120, 2.6, -6 },
	{ 97, -111, 2, 25 },
	{ 110, -76, 3.2, -37 },
	{ -12, -120, 2.5, 78 },
	{ 12, -118, 1.8, -75 },
	{ -12, -169, 2.2, 45 },
	{ 13, -170, 3.1, -16 },
	{ -16, -216, 3.6, 8 },
	{ 34, -235, 4.5, 55 },
	{ 24, -253, 3.2, -7 },
	{ -28, -280, 3.8, 31 },
	{ 5, -294, 2.4, -15 },
}

local function thickets(parent: Instance)
	local random = Random.new(196)
	for _, group in THICKETS do
		local frame = CFrame.new(group[1], 0, group[2]) * CFrame.Angles(0, math.rad(group[4]), 0)
		local function place(name: string, offset: number, height: number)
			local p = frame * Vector3.new(offset, 0, random:NextNumber(-1, 1))
			local y = Kit.groundUnder(p.X, p.Z, height * 0.23)
			local base = CFrame.new(p.X, y - height * 0.22, p.Z)
				* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
			Kit.asset(name, parent, base, height)
		end
		local h = group[3]
		place("Bush", 0, h)
		place("Bush", h * 0.85, h * random:NextNumber(0.45, 0.78))
		place("RockSmall", -h * 0.67, h * random:NextNumber(0.24, 0.48))
		if h > 3 then
			place("Bush", -h, h * 0.55)
		end
	end
end

-- Broken stands along the toes of the cliffs and in the saddle behind
-- the castle. The steep rock faces between them stay bare. These saved
-- trees and their understorey are scenery, clear of the open ground.
local function hillside(parent: Instance)
	local rng = Random.new(377)
	for _, side in { -1, 1 } do
		for i = 1, 18 do
			local rear = i > 12
			local cx = side * (if rear then rng:NextNumber(20, 128) else rng:NextNumber(111, 147))
			local cz = if rear then rng:NextNumber(125, 159) else rng:NextNumber(-38, 99)
			for _ = 1, rng:NextInteger(5, 10) do
				local x = cx + rng:NextNumber(-19, 19)
				local z = cz + rng:NextNumber(-19, 19)
				if openDistance(x, z) < 7 or Valley.reserved(x, z) then
					continue
				end
				local y = Ground.heightAt(x, z)
				local foot = Kit.groundUnder(x, z, 2)
				if y - foot > 2.4 then
					continue
				end
				local angle = CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
				local isOak = y < 25 and rng:NextNumber() < 0.28
				local h = rng:NextNumber(17, if isOak then 29 else 46)
				Kit.asset(if isOak then "OakTree" else "PineTree", parent, CFrame.new(x, foot - 0.8, z) * angle, h)
				if h < 25 then
					Kit.asset("Bush", parent, CFrame.new(x, foot - 0.5, z) * angle, rng:NextNumber(3, 6))
				end
			end
		end
	end
end

function OutsideTrees.build(map: Instance)
	local forest = Build.model("Forest", map)
	local floor = Build.model("Undergrowth", map)
	for _, spot in WorldPlan.treeSpots() do
		if not Kit.farmland(spot.x, spot.z) and not Valley.reserved(spot.x, spot.z) then
			tree(forest, spot)
			undergrowth(floor, spot)
		end
	end
	local rocks = Build.model("Rocks", map)
	for _, spot in WorldPlan.rockSpots() do
		if Kit.farmland(spot.x, spot.z) or Valley.reserved(spot.x, spot.z) then
			continue
		end
		local size = spot.size * 1.6
		Kit.rock(rocks, spot.x, spot.z, size, spot.yaw, true)
		-- A smaller stone beside some of them.
		if Kit.chance(0.5) then
			local x, z = near(spot.x, spot.z, size * 0.9 + 1, size * 0.9 + 2.5)
			if openDistance(x, z) > 2 then
				Kit.rock(rocks, x, z, size * Kit.range(0.3, 0.5), Kit.yaw(), false)
			end
		end
	end
	thickets(Build.model("Thickets", map))
	hillside(Build.model("Hillside", map))
end

return OutsideTrees
