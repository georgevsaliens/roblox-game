--!strict
-- The forest round the battlefield: pines, oaks and bushes from the place's
-- saved models (or part-built ones when a model is missing), an undergrowth
-- of bushes, ferns, fallen logs and stumps that is richest at the forest
-- edge the knights look at, and mossy rocks. Tree and rock spots come from
-- WorldPlan, so none stands on a road, the field or a camp; none stands in
-- the farmland between the river and the roads either (Kit.farmland), where
-- OutsideField puts single oaks in the hedgerows. Undergrowth keeps off the
-- open ground too, and people pass through it (trunks and rocks collide).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Valley = require(ReplicatedStorage.Shared.logic.Valley)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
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

-- A fern: five flat fronds fanning out from the middle, tips raised.
local function fern(parent: Instance, x: number, z: number)
	local y = Kit.groundUnder(x, z, 0.5)
	local green = Kit.pick(FERN_GREENS)
	local s = Kit.range(0.8, 1.25)
	local turn = Kit.yaw()
	for i = 0, 4 do
		local yaw = turn + i * math.pi * 2 / 5 + Kit.range(-0.25, 0.25)
		local length = 2.8 * s * Kit.range(0.85, 1.1)
		-- A thin wedge laid on its side is a frond: broad at the middle, pointed at the tip.
		Kit.piece(
			parent,
			"wedge",
			M.LeafyGrass,
			Vector3.new(0.08, 0.9 * s, length),
			CFrame.new(x, y + 0.1, z)
				* CFrame.Angles(0, yaw, 0)
				* CFrame.Angles(Kit.range(0.3, 0.6), 0, 0)
				* CFrame.new(0, 0, -length / 2)
				* UP,
			Build.vary(green, 0.08),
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
	Kit.beam(parent, a, b, d, "bark", Build.vary(Kit.pick(Kit.colors.bark), 0.08), "decor", true)
	local lift = Vector3.new(0, d * 0.47, 0)
	local mossA, mossB = a:Lerp(b, 0.12) + lift, a:Lerp(b, 0.7) + lift
	Kit.block(
		parent,
		M.LeafyGrass,
		Vector3.new(d * 0.5, 0.12, (mossB - mossA).Magnitude),
		Kit.along(mossA, mossB),
		Build.vary(rgb(70, 92, 46), 0.08),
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
end

return OutsideTrees
