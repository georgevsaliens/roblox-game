--!strict
-- Ground-level detail on the open parade ground, which stays open for troops
-- and players: a stone-kerbed drain from the keep's plaza north to an iron
-- grate, cart ruts worn into the cobbles from the gate, dark puddles, and
-- wisps of straw where hay is carried. All of it is flat, a few hundredths of
-- a stud above the ground or paving it lies on, and none of it collides.
-- Heights: terrain is at 0, trodden dirt patches top out near 0.06, the
-- gate-to-dais cobbles at 0.122, the smithy path at 0.186.

local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)

local Ground = {}

local T = Kit.tint
local v = Kit.v
local vary = Build.vary
local between = CK.between

-- The drain runs north along x = DRAIN_X from the plaza's edge (z = 12.6)
-- to its grate, which sits on the edge of the east-stairs path.
local DRAIN_X = 12.5
local DRAIN_FROM, DRAIN_TO = 12.6, -3.6

-- Puddles: x, z, the y of their top surface, size.
local PUDDLES: { { number } } = {
	{ -4.2, -24, 0.16, 2.6 }, -- on the gate path
	{ 5.5, -36, 0.16, 2 },
	{ -14, -3, 0.07, 2.4 }, -- on the bare ground west of the spawn
	{ 21, 5, 0.09, 3 }, -- in the training yard
	{ 22, -9, 0.07, 1.8 },
	{ -41.2, -11.5, 0.09, 1.6 }, -- by the market stalls
	{ 34, -24.2, 0.21, 1.8 }, -- on the smithy path
	{ 40.8, -17, 0.09, 1.4 }, -- before the smithy, off its floor
	{ 50, 51, 0.09, 2.4 }, -- before the stables
}

-- Straw: x, z, top, count, spread. Where hay is carried and fed.
local STRAW: { { number } } = {
	{ 50, 22.5, 0.07, 6, 4.5 }, -- round the hay cart
	{ 54.5, 15.5, 0.07, 4, 1.4 }, -- before the hay shed
	{ 49, 52, 0.09, 5, 3 }, -- before the stables, off the path
	{ 40.5, 9.5, 0.08, 3, 1.8 }, -- by the archery butts' backstop
	{ -58.5, 13.2, 0.07, 3, 1.4 }, -- by the west hay
	{ -36, 16.5, 0.07, 3, 1.6 }, -- by the hay before the barracks
	{ -2, -18, 0.15, 3, 3 }, -- blown onto the gate path
	{ 4, -30, 0.15, 2, 2 },
	{ 27, 53.5, 0.07, 3, 1.4 }, -- by the coop
}

local function drain(model: Model)
	local length = DRAIN_FROM - DRAIN_TO
	local pieces = 7
	local step = length / pieces
	for i = 0, pieces - 1 do
		local z = DRAIN_FROM - (i + 0.5) * step
		for _, side in { -1, 1 } do
			Kit.block(
				model,
				CFrame.new(DRAIN_X + side * 0.65 + between(-0.04, 0.04), -0.1, z)
					* CFrame.Angles(0, between(-0.02, 0.02), 0),
				v(0.5, 0.4, step - 0.06),
				vary(T.flagstone, 0.06),
				"flagstone",
				"Kerb"
			)
		end
	end
	local bed = Kit.block(
		model,
		CFrame.new(DRAIN_X, -0.15, (DRAIN_FROM + DRAIN_TO) / 2),
		v(0.8, 0.3, length),
		T.soot,
		"rock",
		"DrainBed"
	)
	bed.Material = Enum.Material.Slate
	bed.MaterialVariant = ""
	local water = Kit.block(
		model,
		CFrame.new(DRAIN_X, 0.015, (DRAIN_FROM + DRAIN_TO) / 2),
		v(0.78, 0.03, length),
		T.water,
		"rock",
		"Water"
	)
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	water.Reflectance = 0.2
	water.Transparency = 0.2
	-- The grate: a dark pit under an iron frame and bars, top at 0.21.
	local g = CFrame.new(DRAIN_X, 0, DRAIN_TO - 0.8)
	local pit = Kit.block(model, g * CFrame.new(0, 0.06, 0), v(1.5, 0.2, 1.5), T.soot, "rock", "GratePit")
	pit.Material = Enum.Material.Slate
	pit.MaterialVariant = ""
	for _, s in { -1, 1 } do
		Kit.block(model, g * CFrame.new(s * 0.75, 0.13, 0), v(0.16, 0.16, 1.66), T.iron, "iron", "GrateFrame")
		Kit.block(model, g * CFrame.new(0, 0.13, s * 0.75), v(1.66, 0.16, 0.16), T.iron, "iron", "GrateFrame")
	end
	for i = -2, 2 do
		Kit.block(model, g * CFrame.new(i * 0.25, 0.15, 0), v(0.08, 0.12, 1.4), T.iron, "iron", "GrateBar")
	end
end

-- Two worn ruts up the gate path, a cart's width apart, in a few lengths.
local function ruts(model: Model)
	local rut = vary(CK.mud, 0.04)
	for _, x in { -2.3, 2.3 } do
		local z = -43
		while z < -7 do
			local length = math.min(between(7, 10), -7 - z)
			Kit.block(
				model,
				CFrame.new(x + between(-0.12, 0.12), 0.12, z + length / 2) * CFrame.Angles(0, between(-0.012, 0.012), 0),
				v(between(0.5, 0.65), 0.03, length + 0.3),
				rut,
				"dirt",
				"Rut"
			)
			z += length
		end
	end
end

function Ground.build(map: Folder)
	local model = Build.model("GroundDetail", map)
	drain(model)
	ruts(model)
	for _, p in PUDDLES do
		CK.puddle(model, p[1], p[2], p[3], p[4])
	end
	for _, s in STRAW do
		for _ = 1, s[4] do
			CK.straw(model, s[1] + between(-s[5], s[5]), s[2] + between(-s[5], s[5]), s[3])
		end
	end
	Kit.settle(model)
end

return Ground
