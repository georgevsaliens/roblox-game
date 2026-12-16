--!strict
-- The frozen pond and the creek, east and south-east. Footprint: x 86..182,
-- z -50..196.
--
-- A big round skating pond (centre 120, 0; ice you can walk on) with a gazebo in
-- the middle whose stepped roof you reach with a launch pad on the ice, ice
-- lanterns, an ice-fishing hut and snow banks. A warm skating hut (enterable)
-- stands on the east bank. A frozen creek runs south from the pond (x 114..126)
-- under a wooden bridge at z 110 (one target under it, one on top).

local Build = require(script.Parent.Parent.Build)
local Cottages = require(script.Parent.Cottages)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local Pond = {}

local CX, CZ = 120, 0
local RADIUS = 32
local ICE_TOP = 0.3
local BRIDGE_Z = 110

local function pondSurface(parent: Instance)
	local c = Kit.ctx(parent, CX, CZ)
	local disc = Kit.cyl(c, 0, 0, 0, ICE_TOP, RADIUS * 2, Kit.ICE, M.Ice)
	disc.Name = "PondIce"
	-- Paler skate-worn rings and a few cracks.
	Kit.ghost(Kit.cyl(c, 0, 0, 0, ICE_TOP + 0.02, 44, Color3.fromRGB(184, 226, 246), M.Ice))
	Kit.ghost(Kit.cyl(c, 0, 0, 0, ICE_TOP + 0.04, 26, Color3.fromRGB(196, 232, 248), M.Ice))
	for i = 0, 6 do
		local a = i * 51
		local crack = Kit.sub(c, math.cos(math.rad(a)) * 20, ICE_TOP, math.sin(math.rad(a)) * 20, a * 1.7)
		Kit.ghost(Kit.box(crack, 0, 0.0, 0, 0.2, 0.03, 9 + i, Color3.fromRGB(235, 248, 255)))
	end
	-- Snow bank around the rim, with gaps for the paths.
	for i = 0, 21 do
		local a = math.rad(i * 360 / 22 + 8)
		if math.abs(math.sin(a)) > 0.18 and not (math.sin(a) > 0.9 and math.abs(math.cos(a)) < 0.3) then
			Kit.drift(parent, CX + math.cos(a) * (RADIUS + 3.5), CZ + math.sin(a) * (RADIUS + 3.5), 10, 4.5, 8)
		end
	end
	-- Ice lanterns standing on the ice near the edge.
	for i = 0, 9 do
		local a = math.rad(i * 36 + 18)
		local lx, lz = math.cos(a) * 27, math.sin(a) * 27
		local post = Kit.cyl(c, lx, ICE_TOP, lz, 4.6, 2.4, Kit.ICE, M.Glass)
		post.Transparency = 0.25
		Kit.ghost(Kit.cyl(c, lx, ICE_TOP + 4.6, lz, 0.5, 3.0, Kit.SNOW))
		Kit.bulb(c, lx, ICE_TOP + 2.3, lz, 0.9, i % 2 == 0)
	end
end

local function gazebo(parent: Instance, spots: { Build.Spot })
	local model = Build.model("Gazebo", parent)
	local c = Kit.ctx(model, CX, CZ)
	Kit.cyl(c, 0, ICE_TOP, 0, 0.8, 18, C.woodLight, M.WoodPlanks)
	Kit.cyl(c, 0, ICE_TOP + 0.8, 0, 0.15, 14, C.cream)
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		Kit.cyl(c, math.cos(a) * 7.6, 1.1, math.sin(a) * 7.6, 7.9, 0.9, C.white, M.Wood)
		-- Rails between the posts (two gaps left open as doorways).
		if i % 3 ~= 2 then
			local b = math.rad(i * 60 + 60)
			local mx, mz = (math.cos(a) + math.cos(b)) * 3.8, (math.sin(a) + math.sin(b)) * 3.8
			local rail = Kit.sub(c, mx, 2.2, mz, -(i * 60 + 60))
			Kit.box(rail, 0, 0, 0, 0.3, 0.4, 7.2, C.white, M.Wood)
			Kit.box(rail, 0, 1.4, 0, 0.3, 0.4, 7.2, C.white, M.Wood)
		end
	end
	-- Stepped roof: the top is flat enough to stand on.
	local tiers = { { 9, 21 }, { 10.4, 15 }, { 11.8, 9 } }
	for i, t in tiers do
		Kit.cyl(c, 0, t[1], 0, 1.4, t[2], if i % 2 == 1 then Kit.RED else C.white, M.SmoothPlastic)
		Kit.ghost(Kit.cyl(c, 0, t[1] + 1.4, 0, 0.35, t[2] - 1.6, Kit.SNOW))
	end
	Kit.ball(c, 0, 14.0, 0, 1.4, C.yellow)
	Kit.bulb(c, 0, 6.8, 0, 1.2, true)
	for _, sz in { -5, 5 } do
		local b = Kit.sub(c, 0, 1.0, sz, 0)
		Kit.box(b, 0, 0.5, 0, 4, 0.3, 1.2, C.woodDark, M.WoodPlanks)
		Kit.box(b, -1.7, 0, 0, 0.3, 0.6, 1.0, C.black)
		Kit.box(b, 1.7, 0, 0, 0.3, 0.6, 1.0, C.black)
	end
	-- An Epic hovers above the roof, bobbing.
	Kit.spot(spots, "Epic", CX, 18.6, CZ, CX + 30, CZ, nil, Kit.bob(2, 3.6))
end

local function fishingHut(parent: Instance, spots: { Build.Spot })
	local c = Kit.face(parent, CX - 14, CZ + 12, CX, CZ)
	Kit.box(c, 0, ICE_TOP, 0, 6, 5.5, 6, C.wood, M.WoodPlanks)
	Kit.gableRoof({ parent = c.parent, origin = c.origin * CFrame.new(0, ICE_TOP, 0) }, 6, 6, 5.5, 2.6, 0.6, C.woodDark)
	Kit.box(c, 0, ICE_TOP, -3.05, 2.4, 4.2, 0.3, C.woodDark, M.WoodPlanks)
	Kit.ghost(Kit.cyl(c, 0, ICE_TOP, -6, 0.06, 3, C.black))
	Kit.ghost(Kit.box(c, 4.2, ICE_TOP, -4, 0.2, 3.2, 0.2, C.trunk))
	Kit.ghost(Kit.box(c, 4.2, ICE_TOP + 3.0, -3.2, 0.15, 0.15, 1.6, C.trunk))
	-- A Common behind it, away from the pond.
	Kit.spotLocal(spots, c, "Common", 0, ICE_TOP + 3.5, 7.5, true, nil, 180)
end

local function bridge(parent: Instance, spots: { Build.Spot })
	local model = Build.model("Bridge", parent)
	local c = Kit.ctx(model, CX, BRIDGE_Z)
	local deckBottom, deckTop = 7, 8
	Kit.box(c, 0, deckBottom, 0, 24, 1, 9, C.wood, M.WoodPlanks)
	for i = -5, 5 do
		Kit.ghost(Kit.box(c, i * 2.2, deckTop, 0, 0.12, 0.05, 9, C.woodDark))
	end
	for _, sx in { -1, 1 } do
		local ramp = CFrame.new(CX + sx * 20, 4, BRIDGE_Z)
		Build.wedge(model, CFrame.lookAt(ramp.Position, ramp.Position + V(sx, 0, 0)), V(9, 8, 16), C.wood, M.WoodPlanks)
		-- Posts under the deck ends.
		for _, sz in { -3.6, 3.6 } do
			Kit.cyl(c, sx * 11, 0, sz, deckBottom, 1.4, C.woodDark, M.Wood)
		end
	end
	for _, sz in { -4.2, 4.2 } do
		Kit.box(c, 0, deckTop + 2.2, sz, 24, 0.4, 0.4, C.woodLight, M.Wood)
		Kit.box(c, 0, deckTop + 1.0, sz, 24, 0.3, 0.3, C.woodLight, M.Wood)
		for i = -5, 5 do
			Kit.box(c, i * 2.2, deckTop, sz, 0.4, 2.6, 0.4, C.woodDark, M.Wood)
		end
	end
	Kit.ghost(Kit.box(c, 0, deckTop + 2.6, -4.2, 24, 0.3, 0.8, Kit.SNOW))
	Kit.ghost(Kit.box(c, 0, deckTop + 2.6, 4.2, 24, 0.3, 0.8, Kit.SNOW))
	Kit.bulb(c, -10, deckTop + 3.0, -4.2, 0.9, true)
	Kit.bulb(c, 10, deckTop + 3.0, 4.2, 0.9, true)
	-- Under the bridge, and a bobbing Epic over the deck.
	Kit.spot(spots, "Common", CX, 3.2, BRIDGE_Z, CX, BRIDGE_Z - 40, true)
	Kit.spot(spots, "Epic", CX, 12.5, BRIDGE_Z, CX, BRIDGE_Z + 40, nil, Kit.bob(1.5, 2.8))
end

local function creek(parent: Instance)
	local c = Kit.ctx(parent, CX, 0)
	local length = 196 - 32
	local strip = Kit.ghost(Kit.box(c, 0, 0, 32 + length / 2, 12, 0.2, length, Kit.ICE_DEEP, M.Ice))
	strip.CanCollide = true
	strip.Name = "CreekIce"
	for z = 40, 190, 15 do
		local sx = if (z // 15) % 2 == 0 then 8.5 else -8.5
		Kit.drift(parent, CX + sx, z, 9, 3.5, 8)
		Kit.drift(parent, CX - sx * 1.2, z + 7, 8, 3, 7)
	end
	Kit.rock(parent, CX + 10, 58, 3.2, 30)
	Kit.rock(parent, CX + 9.5, 71, 2.6, -20)
	Kit.rock(parent, CX - 11, 150, 3.4, 70)
	for _, z in { 80, 140, 176 } do
		Kit.lamp(parent, CX + 11, z)
	end
end

function Pond.build(parent: Instance, spots: { Build.Spot }, pads: { Vector3 })
	local area = Build.model("Pond", parent)
	pondSurface(area)
	gazebo(area, spots)
	fishingHut(area, spots)
	bridge(area, spots)
	creek(area)

	-- Skating hut on the east bank, its door to the pond.
	local hut = Cottages.cottage(area, 172, 0, CX, CZ, {
		name = "SkatingHut",
		w = 16,
		d = 14,
		wall = Color3.fromRGB(214, 168, 120),
		roof = Color3.fromRGB(62, 100, 150),
		trim = Color3.fromRGB(250, 246, 238),
		enter = true,
		chimney = 4,
		deco = "sled",
	})
	Kit.spotLocal(spots, hut, "Common", 0, 5.5, 5.2)
	Kit.spot(spots, "Common", 187, 3.5, 0, 220, 0, true) -- behind the hut
	Kit.ghost(Kit.box(Kit.ctx(area, 158, 0), 0, 0, 0, 16, 0.15, 10, Kit.PATH))

	-- Benches and lamps around the bank.
	for _, deg in { 25, 155, 205, 335 } do
		local a = math.rad(deg)
		Kit.bench(area, CX + math.cos(a) * 37, CZ + math.sin(a) * 37, CX, CZ)
	end
	for _, deg in { 60, 120, 240, 300 } do
		local a = math.rad(deg)
		Kit.lamp(area, CX + math.cos(a) * 38, CZ + math.sin(a) * 38)
	end
	Kit.snowman(area, 110, -42, CX, CZ, 1.2, C.pink)
	Kit.snowman(area, 150, 40, CX, CZ, 1.0, C.yellow)
	Kit.sled(area, 150, -30, 40, C.blue)
	Kit.sled(area, 90, 30, -30, C.red)

	-- Pad on the ice by the gazebo: throws you onto its roof.
	local padAt = V(CX + 16, ICE_TOP, CZ)
	Build.launchPad(area, CFrame.lookAt(padAt, V(CX, ICE_TOP, CZ)), 90)
	table.insert(pads, padAt)

	-- More targets: a Common far out on the west bank, a sliding Rare over the ice,
	-- a Common on the creek's east bank.
	Kit.spot(spots, "Common", 84, 3.5, -30, CX, CZ, true)
	Kit.spot(spots, "Rare", CX, 4.6, 22, CX, CZ - 20, nil, Kit.slide(6, 4.5))
	Kit.spot(spots, "Common", CX + 13, 3.5, 64, CX - 30, 64, true)
end

return Pond
