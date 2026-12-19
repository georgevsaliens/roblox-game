--!strict
-- The river's edges either side of the bridge: clumps of reeds and cattails
-- in the shallows and on the wet bank (thick near the bridge, thinning and
-- breaking into gaps further off), weathered rocks at the waterline, and a
-- driftwood log caught on the middle cutwater. All of it is decoration that
-- people pass through.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)

local BridgeRiver = {}

local M = Enum.Material
local rgb = Build.rgb

local RIVER = MapLayout.RIVER
local CENTRE_Z = (RIVER.minZ + RIVER.maxZ) / 2
local WATER_Y = Ground.WATER_Y
-- Reeds grow from 2 studs deep up to just above the waterline: this band of
-- distance from the river's centre line (the water's edge is at about 15.3).
local REED_NEAR, REED_FAR = 14.4, 15.9
local REED_REACH = 220 -- how far along the river from the bridge (|x|)
local BRIDGE_CLEAR = 15.5 -- no reeds against the bridge or its wing walls

local BLADES = { rgb(96, 104, 58), rgb(112, 112, 64), rgb(132, 122, 78), rgb(84, 94, 54) }
local CATTAIL = rgb(86, 58, 38)

-- A clump of reed blades fanning from a point, with a cattail or two.
local function reeds(parent: Instance, x: number, z: number)
	local y = Ground.heightAt(x, z)
	local base = CFrame.new(x, y - 0.65, z) * CFrame.Angles(0, Kit.yaw(), 0)
	local tallest = math.max(WATER_Y - y, 0) + Kit.range(2.8, 4.4) -- always clears the water
	for i = 1, 4 do
		local height = tallest * Kit.range(0.65, 1)
		local yaw = i * math.pi / 2 + Kit.range(-0.5, 0.5)
		local lean = Kit.range(0.14, 0.47)
		local blade = base * CFrame.Angles(0, yaw, 0) * CFrame.Angles(-lean, 0, 0)
		Kit.piece(
			parent,
			"wedge",
			M.Grass,
			Vector3.new(0.075, height, Kit.range(0.28, 0.46)),
			blade * CFrame.new(0, height / 2, 0),
			Build.vary(Kit.pick(BLADES), 0.08),
			"decor"
		)
	end
	for _ = 1, if Kit.chance(0.35) then 2 else 1 do
		local height = tallest * Kit.range(0.9, 1.15)
		local stalk = base * CFrame.Angles(Kit.range(-0.08, 0.08), Kit.yaw(), Kit.range(-0.08, 0.08))
		Kit.block(
			parent,
			M.Grass,
			Vector3.new(0.07, height, 0.07),
			stalk * CFrame.new(0, height / 2, 0),
			BLADES[1],
			"decor"
		)
		Kit.drum(
			parent,
			M.Fabric,
			0.75,
			0.24,
			stalk * CFrame.new(0, height - 0.55, 0),
			Build.vary(CATTAIL, 0.08),
			"decor"
		)
	end
end

local function bank(parent: Instance, side: number)
	local x = -REED_REACH
	while x < REED_REACH do
		local far = math.abs(x)
		-- Gaps open further from the bridge.
		local gap = math.noise(x / 26, side * 3.7, 1.3) + far / REED_REACH * 0.35
		if far > BRIDGE_CLEAR and gap < 0.3 then
			-- Draw neighbouring clumps together in stands without changing
			-- the number of random draws before the forest is built.
			local stand = x + math.sin(x / 5 + side) * math.min(4, (far - BRIDGE_CLEAR) / 2)
			local dz = Kit.range(REED_NEAR, REED_FAR)
			reeds(parent, stand + Kit.range(-1, 1), CENTRE_Z + side * dz)
			if far < 60 and Kit.chance(0.5) then
				reeds(parent, stand + Kit.range(-1.5, 1.5), CENTRE_Z + side * Kit.range(REED_NEAR, REED_FAR))
			end
		end
		x += Kit.range(3.5, 6) + far / 40
	end
end

-- Rocks half in the water along both banks, more of them near the bridge.
local ROCKS = {
	{ -16, 1, 3.2 },
	{ -23, -1, 2.6 },
	{ 18, -1, 3.6 },
	{ 26, 1, 2.4 },
	{ -38, 1, 2.8 },
	{ 41, -1, 3 },
	{ -57, -1, 3.4 },
	{ 63, 1, 2.6 },
	{ -84, 1, 2.4 },
	{ 92, -1, 3.2 },
	{ -118, -1, 3 },
	{ 124, 1, 3.4 },
	{ -160, 1, 2.8 },
	{ 171, -1, 3 },
}

local function rocks(parent: Instance)
	for _, rock in ROCKS do
		local x, side, size = rock[1], rock[2], rock[3]
		-- Kit.rock seats the downhill edge, so put that edge at the
		-- waterline. Centring the rock there submerged most of it.
		local dz = Kit.range(15, 15.8) + size * 0.45
		local yaw = Kit.yaw()
		Kit.rock(parent, x, CENTRE_Z + side * dz, size, yaw, false)
		local crest = CFrame.new(x, -0.6, CENTRE_Z + side * 19.8)
		Kit.asset("Bush", parent, crest * CFrame.Angles(0, yaw, 0), size + 0.6)
		if math.abs(x) < 65 then
			Kit.asset("Bush", parent, crest * CFrame.new(3.1, 0.2, side) * CFrame.Angles(0, -yaw, 0), size * 0.7)
		end
	end
end

-- A barkless log, swollen and grey, wedged on the upstream (-X) cutwater of
-- the middle pier at the waterline.
local function driftwood(parent: Instance)
	local a, b = Vector3.new(-11.6, WATER_Y + 0.1, CENTRE_Z - 2.6), Vector3.new(-11.4, WATER_Y + 0.2, CENTRE_Z + 2.2)
	Kit.beam(parent, a, b, 0.8, M.Wood, rgb(118, 110, 96), "decor", true)
	Kit.beam(parent, b, b + Vector3.new(-0.9, 0.3, 1.1), 0.3, M.Wood, rgb(118, 110, 96), "decor", true)
end

function BridgeRiver.build(parent: Instance)
	local model = Build.model("Riverside", parent)
	bank(model, -1)
	bank(model, 1)
	rocks(model)
	driftwood(model)
end

return BridgeRiver
