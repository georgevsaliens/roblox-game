--!strict
-- The war camps' trodden ground, laid as thin pieces on the terrain:
-- trampled earth in several tones, lanes between the tents, churned mud
-- with a puddle or two, wheel ruts along the way in, loose straw, the last
-- tufts of grass by the stockade and a worn patch at each tent door. All of it
-- is walked through and casts no shadow. Each kind of piece keeps to its own
-- band of heights (trampled earth lowest, then door patches, paths, mud, ruts and straw on
-- top), and pieces of one kind that may overlap step through several tops,
-- so no two overlapping tops are level and none flickers.

local Build = require(script.Parent.Build)
local CampKit = require(script.Parent.OutsideCampKit)
local Kit = require(script.Parent.OutsideKit)
local Layout = require(script.Parent.OutsideCampLayout)

local CampGround = {}

-- Maps camp-local (x, z) to the world point on the ground there, mirroring
-- for the east camp.
export type Place = (x: number, z: number) -> Vector3

local M = Enum.Material
local rgb = Build.rgb
local cc = CampKit.colors
local vary, at = CampKit.vary, CampKit.at

local PATH_TOPS = { 0.05, 0.06, 0.07, 0.08, 0.09 }
local MUD_TOPS = { 0.1, 0.115, 0.13 }
local RUT_TOPS = { 0.14, 0.15 }
local DOOR_TOP = 0.045
local TRAMPLED_TOPS = { 0.015, 0.025, 0.035 }
-- Trampled earth: lighter dust, darker damp, the usual path colour.
local TRAMPLED_COLORS = { rgb(104, 90, 70), rgb(80, 68, 54), rgb(92, 78, 60) }
local GRASS_COLOR = rgb(96, 104, 64)
local RUT_COLOR = rgb(50, 41, 33)

local counters: { [string]: number } = {}

-- The next top from `tops`, cycling, so consecutive pieces never match.
local function nextTop(kind: string, tops: { number }): number
	local n = (counters[kind] or 0) % #tops + 1
	counters[kind] = n
	return tops[n]
end

-- A ground frame halfway from a to b, its -Z pointing from a to b.
local function between(a: Vector3, b: Vector3): (CFrame, number)
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local mid = (a + b) / 2
	return CFrame.lookAt(mid, mid + flat), flat.Magnitude
end

local function footpaths(parent: Instance, place: Place)
	for _, line in Layout.PATHS do
		for i = 1, #line.points - 1 do
			local p, q = line.points[i], line.points[i + 1]
			local cf, length = between(place(p[1], p[2]), place(q[1], q[2]))
			local width = line.width * CampKit.range(0.9, 1.05)
			-- Each strip runs past its ends so the bends close up, and a
			-- narrower worn strip wanders off its middle.
			CampKit.flat(
				parent,
				"dirt",
				vary(cc.path, 0.06),
				cf,
				width,
				length + width * 0.6,
				nextTop("path", PATH_TOPS)
			)
			CampKit.flat(
				parent,
				"dirt",
				vary(cc.path, 0.08),
				at(cf, CampKit.range(-0.3, 0.3) * width, 0, CampKit.range(-0.2, 0.2) * length)
					* CFrame.Angles(0, CampKit.range(-0.08, 0.08), 0),
				width * CampKit.range(0.45, 0.7),
				length * CampKit.range(0.5, 0.8),
				nextTop("path", PATH_TOPS)
			)
		end
	end
end

local function mud(parent: Instance, place: Place)
	for _, patch in Layout.MUD do
		local r = patch.r
		local centre = CFrame.new(place(patch.x, patch.z)) * CFrame.Angles(0, CampKit.range(0, math.pi), 0)
		CampKit.flat(
			parent,
			M.Mud,
			vary(cc.mud, 0.08),
			centre,
			2 * r * CampKit.range(0.75, 0.95),
			2 * r * CampKit.range(0.55, 0.75),
			nextTop("mud", MUD_TOPS)
		)
		for _ = 1, if r >= 4 then 2 else 1 do
			local a = CampKit.range(0, 2 * math.pi)
			CampKit.flat(
				parent,
				M.Mud,
				vary(cc.mud, 0.1),
				at(centre, math.cos(a) * r * 0.45, 0, math.sin(a) * r * 0.35)
					* CFrame.Angles(0, CampKit.range(-0.6, 0.6), 0),
				r * CampKit.range(0.7, 1.1),
				r * CampKit.range(0.5, 0.8),
				nextTop("mud", MUD_TOPS)
			)
		end
		if r >= 5 then
			local puddle = CampKit.flat(
				parent,
				M.Slate,
				cc.water,
				at(centre, CampKit.range(-0.25, 0.25) * r, 0, CampKit.range(-0.2, 0.2) * r)
					* CFrame.Angles(0, CampKit.range(0, math.pi), 0),
				r * CampKit.range(0.35, 0.5),
				r * CampKit.range(0.25, 0.35),
				0.145
			)
			puddle.Reflectance = 0.15
		end
	end
end

local function ruts(parent: Instance, place: Place)
	for _, line in Layout.RUTS do
		local half = line.width / 2
		for i = 1, #line.points - 1 do
			local p, q = line.points[i], line.points[i + 1]
			local cf, length = between(place(p[1], p[2]), place(q[1], q[2]))
			local top = nextTop("rut", RUT_TOPS)
			for _, side in { -1, 1 } do
				CampKit.flat(parent, M.Mud, vary(RUT_COLOR, 0.06), at(cf, side * half, 0, 0), 0.45, length + 0.6, top)
			end
		end
	end
end

local function straw(parent: Instance, place: Place)
	for _, patch in Layout.STRAW do
		for _ = 1, patch.count or 6 do
			local a = CampKit.range(0, 2 * math.pi)
			local d = patch.r * math.sqrt(CampKit.range(0, 1))
			local spot = place(patch.x + math.cos(a) * d, patch.z + math.sin(a) * d)
			CampKit.flat(
				parent,
				"thatch",
				vary(cc.straw, 0.1),
				CFrame.new(spot) * CFrame.Angles(0, CampKit.range(0, math.pi), 0),
				CampKit.range(0.5, 1.3),
				CampKit.range(0.25, 0.45),
				CampKit.range(0.16, 0.21)
			)
		end
	end
end

-- Each patch is two or three overlapping, turned slabs of earth in
-- different tones, so the camp's floor reads as worn, not as one disc.
local function trampled(parent: Instance, place: Place)
	for _, patch in Layout.TRAMPLED do
		local centre = CFrame.new(place(patch.x, patch.z))
		for i = 1, if patch.r >= 10 then 3 else 2 do
			local a = CampKit.range(0, 2 * math.pi)
			local off = if i == 1 then 0 else patch.r * 0.4
			CampKit.flat(
				parent,
				"dirt",
				vary(TRAMPLED_COLORS[(i - 1) % #TRAMPLED_COLORS + 1], 0.05),
				at(centre, math.cos(a) * off, 0, math.sin(a) * off) * CFrame.Angles(0, CampKit.range(0, math.pi), 0),
				2 * patch.r * CampKit.range(0.7, 0.95),
				2 * patch.r * CampKit.range(0.5, 0.75),
				nextTop("trampled", TRAMPLED_TOPS)
			)
		end
	end
end

local function grass(parent: Instance, place: Place)
	for _, patch in Layout.GRASS do
		for _ = 1, patch.count or 4 do
			local a = CampKit.range(0, 2 * math.pi)
			local d = patch.r * math.sqrt(CampKit.range(0, 1))
			local spot = place(patch.x + math.cos(a) * d, patch.z + math.sin(a) * d)
			local size = CampKit.range(0.9, 1.8)
			Kit.block(
				parent,
				M.LeafyGrass,
				Vector3.new(size, CampKit.range(0.25, 0.45), size * CampKit.range(0.6, 0.9)),
				CFrame.new(spot) * CFrame.Angles(0, CampKit.range(0, math.pi), 0),
				vary(GRASS_COLOR, 0.08),
				"decor"
			)
		end
	end
end

-- Lays the camp's trampled earth, lanes, mud, ruts, straw and grass.
function CampGround.dress(parent: Instance, place: Place)
	trampled(parent, place)
	grass(parent, place)
	footpaths(parent, place)
	mud(parent, place)
	ruts(parent, place)
	straw(parent, place)
end

-- A worn patch of earth before the door of a tent `s` times the usual size,
-- standing on the ground frame `cf` (its door at its front, -Z).
function CampGround.doorPatch(parent: Instance, cf: CFrame, s: number)
	CampKit.flat(
		parent,
		"dirt",
		vary(cc.path, 0.06),
		at(cf, CampKit.range(-0.2, 0.2), 0, -(Layout.TENT.length * s / 2 + 1.5))
			* CFrame.Angles(0, CampKit.range(-0.15, 0.15), 0),
		3.4 * s,
		3.2,
		DOOR_TOP
	)
end

return CampGround
