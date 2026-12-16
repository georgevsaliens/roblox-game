--!strict
-- The ice fort, south-west of the square. Footprint: x -90..-10, z 80..155.
--
-- A walled courtyard (x -80..-20, z 100..146) built of ice blocks: walls 12 high
-- with a wide gate in the north wall, a round tower at each corner (22 high, with
-- a ladder up its inner side), a keep in the middle with a ramp to its roof, and a
-- stair-ramp along the inside of the west wall that leads onto the wall tops.
-- A launch pad outside the north-west tower throws you onto its platform. A snow
-- army, a catapult and ice spikes fill the courtyard.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local IceFort = {}

local X0, X1 = -80, -20 -- wall centre lines (west, east)
local Z0, Z1 = 101.5, 144.5 -- north, south
local WALL_H = 12
local WALL_T = 3
local GATE_X = -50
local GATE_W = 10
local TOWER_H = 22
local TOWER_D = 12
local ICES = {
	Color3.fromRGB(168, 214, 240),
	Color3.fromRGB(150, 200, 234),
	Color3.fromRGB(184, 226, 246),
}

local function iceBlock(parent: Instance, cframe: CFrame, size: Vector3, i: number): Part
	return Build.block(parent, cframe, size, ICES[(i % #ICES) + 1], M.Ice)
end

-- A wall of 5 x 3 x 3 blocks along one axis. `horizontal` walls run along x.
local function wall(parent: Instance, a: number, b: number, fixed: number, horizontal: boolean, gap: boolean)
	local length = b - a
	local n = math.floor(length / 5)
	for row = 0, 3 do
		for k = 0, n - 1 do
			local centre = a + (k + 0.5) * length / n
			local isGate = gap and row < 3 and math.abs(centre - GATE_X) < GATE_W / 2
			if not isGate then
				local y = row * 3 + 1.5
				local size = if horizontal then V(length / n - 0.1, 2.9, WALL_T) else V(WALL_T, 2.9, length / n - 0.1)
				local at = if horizontal then V(centre, y, fixed) else V(fixed, y, centre)
				iceBlock(parent, CFrame.new(at), size, k + row)
			end
		end
	end
	-- Merlons along the outer edge, every other block.
	for k = 0, n - 1, 2 do
		local centre = a + (k + 0.5) * length / n
		local outer = if horizontal
			then (if fixed < 120 then fixed - 0.8 else fixed + 0.8)
			else (if fixed < -50 then fixed - 0.8 else fixed + 0.8)
		local skip = (horizontal and fixed < 120 and math.abs(centre - -62.5) < 4.5)
		if not skip then
			local at = if horizontal then V(centre, WALL_H + 1.25, outer) else V(outer, WALL_H + 1.25, centre)
			local size = if horizontal then V(length / n - 0.6, 2.5, 1.4) else V(1.4, 2.5, length / n - 0.6)
			iceBlock(parent, CFrame.new(at), size, k)
		end
	end
	-- Snow along the walkway.
	local snowAt = if horizontal then V((a + b) / 2, WALL_H + 0.1, fixed) else V(fixed, WALL_H + 0.1, (a + b) / 2)
	local snowSize = if horizontal then V(length, 0.2, WALL_T - 0.3) else V(WALL_T - 0.3, 0.2, length)
	local snow = Build.block(parent, CFrame.new(snowAt), snowSize, Kit.SNOW)
	snow.CanCollide = false
	snow.CastShadow = false
end

local function tower(parent: Instance, x: number, z: number, inX: number, inZ: number)
	local c = Kit.ctx(parent, x, z)
	for i = 0, 2 do
		Kit.cyl(c, 0, i * (TOWER_H / 3), 0, TOWER_H / 3 - 0.05, TOWER_D - i * 0.4, ICES[(i % #ICES) + 1], M.Ice)
	end
	Kit.cyl(c, 0, TOWER_H, 0, 0.5, TOWER_D + 1.2, Kit.ICE_DEEP, M.Ice)
	Kit.ghost(Kit.cyl(c, 0, TOWER_H + 0.5, 0, 0.15, TOWER_D - 1.5, Kit.SNOW))
	-- Parapet: merlons around the platform, none on the ladder side.
	local inward = math.deg(math.atan2(inZ, inX))
	for k = 0, 11 do
		local deg = k * 30
		local diff = math.abs((deg - inward + 180) % 360 - 180)
		if diff > 40 then
			local a = math.rad(deg)
			iceBlock(
				parent,
				CFrame.new(x + math.cos(a) * 5.6, TOWER_H + 1.75, z + math.sin(a) * 5.6),
				V(2.6, 2.5, 2.6),
				k
			)
		end
	end
	-- Ladder up the inner diagonal.
	local lx, lz = x + inX * 5.2, z + inZ * 5.2
	local ladder = Kit.truss(Kit.ctx(parent, lx, lz), 0, 0, 0, TOWER_H + 1.5, C.orange)
	ladder.Name = "Ladder"
end

local function gate(parent: Instance)
	local c = Kit.ctx(parent, GATE_X, Z0)
	for _, sx in { -1, 1 } do
		Kit.box(c, sx * (GATE_W / 2 + 1.2), 0, -2.3, 2.4, 14, 1.8, ICES[2], M.Ice)
		Kit.ghost(Kit.box(c, sx * (GATE_W / 2 + 1.2), 14, -2.3, 2.8, 0.5, 2.2, Kit.SNOW))
		-- A banner hung beside each side of the gate.
		Kit.ghost(
			Kit.box(c, sx * (GATE_W / 2 + 3.8), 3.5, -2.8, 1.6, 5.5, 0.15, if sx < 0 then C.blue else Kit.RED, M.Fabric)
		)
		Kit.bulb(c, sx * (GATE_W / 2 + 1.2), 11, -3.6, 0.9, true)
	end
end

-- A snow crystal: a few leaning ice blocks.
local function spike(parent: Instance, x: number, z: number, height: number, yaw: number)
	for i = 0, 2 do
		local h = height * (1 - i * 0.28)
		local cf = CFrame.new(x + i * 1.3 - 1.3, h / 2 - 0.3, z + (i % 2) * 1.0)
			* CFrame.Angles(math.rad(6 - i * 6), math.rad(yaw + i * 40), math.rad(5 + i * 4))
		iceBlock(parent, cf, V(1.6, h, 1.6), i)
	end
end

local function keep(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(parent, -50, 125)
	Kit.box(c, 0, 0, 0, 14, 11, 14, ICES[1], M.Ice)
	Kit.box(c, 0, 0, -7.1, 5.5, 8.2, 0.4, Kit.ICE_DEEP, M.Ice).CanCollide = false
	Kit.box(c, 0, 11, 0, 15, 0.8, 15, Kit.ICE_DEEP, M.Ice)
	Kit.ghost(Kit.box(c, 0, 11.8, 0, 13, 0.2, 13, Kit.SNOW))
	for _, sx in { -6.4, 6.4 } do
		for _, sz in { -6.4, 6.4 } do
			Kit.box(c, sx, 11.8, sz, 2.2, 2.4, 2.2, ICES[3], M.Ice)
		end
	end
	Kit.box(c, 0, 11.8, 6.4, 8, 2.0, 1.4, ICES[3], M.Ice)
	Kit.box(c, -6.4, 11.8, 0, 1.4, 2.0, 8, ICES[3], M.Ice)
	Kit.cyl(c, 0, 11.8, 3.5, 7, 0.4, C.black, M.Wood) -- flagpole
	Kit.ghost(Kit.box(c, 1.6, 17.8, 3.5, 3.2, 1.8, 0.12, Kit.RED, M.Fabric))
	-- Ramp up the east side to the roof (climb westwards).
	local centre = V(-33, 5.5, 125)
	Build.wedge(parent, CFrame.lookAt(centre, centre + V(1, 0, 0)), V(6, 11, 20), ICES[2], M.Ice)
	Kit.spot(spots, "Common", -50, 3.5, 113, -50, 60, true)
	Kit.spot(spots, "Rare", -50, 17.5, 125, -50, 60, nil, Kit.bob(2, 3.4))
end

local function yard(parent: Instance, spots: { Build.Spot })
	-- Stair-ramp along the inside of the west wall, up to the wall top at z 130.
	local centre = V(-76.5, 6, 122)
	Build.wedge(parent, CFrame.lookAt(centre, centre + V(0, 0, -1)), V(4, 12, 24), ICES[3], M.Ice)
	-- A snow army in two rows, a catapult, some crates.
	local army = { { -71, 108 }, { -64, 108 }, { -36, 108 }, { -29, 108 }, { -70, 117 }, { -29, 116 } }
	for i, p in army do
		Kit.snowman(parent, p[1], p[2], p[1], 60, 0.95, if i % 2 == 0 then Kit.RED else C.blue)
	end
	Kit.snowman(parent, -64, 138, -64, 60, 1.1, C.teal)
	Kit.snowman(parent, -26, 136, -26, 60, 1.1, C.orange)
	local c = Kit.face(parent, -40, 139, -40, 60)
	Kit.box(c, 0, 0.8, 0, 4, 0.6, 5, C.woodDark, M.Wood)
	for _, sx in { -2.2, 2.2 } do
		Build.cylinder(
			c.parent,
			c.origin * CFrame.new(sx, 1.2, 0.6) * CFrame.Angles(0, 0, math.rad(90)),
			0.5,
			2.4,
			C.black
		)
		Kit.box(c, sx, 1.4, -1.6, 0.4, 3.4, 0.4, C.wood, M.Wood)
	end
	Kit.box(c, 0, 4.4, -1.6, 4.6, 0.4, 0.4, C.wood, M.Wood)
	Build.block(
		c.parent,
		c.origin * CFrame.new(0, 4.4, 0.4) * CFrame.Angles(math.rad(-28), 0, 0),
		V(0.5, 0.5, 7),
		C.woodLight,
		M.Wood
	)
	Kit.ghost(Kit.ball(c, 0, 6.5, -2.8, 1.6, C.stoneDark))
	Kit.crate(parent, -27, 0, 140, 25, 2.2)
	Kit.crate(parent, -27, 2.2, 140, 50, 1.8)
	Kit.crate(parent, -24.5, 0, 142.5, 5, 2.2)
	spike(parent, -72, 136, 6.5, 70)
	spike(parent, -66, 90, 6, 10)
	spike(parent, -34, 90, 7, 50)
	spike(parent, -8, 112, 6, 30)
	spike(parent, -10, 140, 6.5, 80)
	Kit.lamp(parent, -66, 125)
	Kit.lamp(parent, -34, 112)
	-- Targets: south wall (inside), the north wall top, outside the east wall.
	Kit.spot(spots, "Common", -50, 3.5, 140, -50, 60, true)
	Kit.spot(spots, "Common", -62.5, WALL_H + 3.5, Z0, -62.5, 40, true)
	Kit.spot(spots, "Common", -14, 3.5, 125, 40, 125, true)
	Kit.spot(spots, "Rare", -50, 5.5, 88, -50, 40, nil, Kit.slide(6, 4.2))
	Kit.spot(spots, "Epic", X0, TOWER_H + 5.5, Z0 - 1.5, X0, 60, nil, Kit.bob(2, 3.1))
	Kit.spot(spots, "Epic", X1, TOWER_H + 5.5, Z1 + 1.5, 20, Z1, nil, Kit.bob(2, 3.5))
end

function IceFort.build(parent: Instance, spots: { Build.Spot }, pads: { Vector3 })
	local area = Build.model("IceFort", parent)
	wall(area, X0, X1, Z0, true, true)
	wall(area, X0, X1, Z1, true, false)
	wall(area, Z0, Z1, X0, false, false)
	wall(area, Z0, Z1, X1, false, false)
	-- Floor of the courtyard: a pale paving of packed snow.
	Kit.ghost(Kit.box(Kit.ctx(area, -50, 123), 0, 0, 0, 57, 0.12, 40, Kit.PATH))
	tower(area, X0, Z0 - 1.5, 1, 1)
	tower(area, X1, Z0 - 1.5, -1, 1)
	tower(area, X0, Z1 + 1.5, 1, -1)
	tower(area, X1, Z1 + 1.5, -1, -1)
	gate(area)
	keep(area, spots)
	yard(area, spots)

	-- Pad outside the north-west tower: onto its platform.
	local padAt = V(X0, 0, 86)
	Build.launchPad(area, CFrame.lookAt(padAt, V(X0, 0, Z0)), 105)
	table.insert(pads, padAt)
end

return IceFort
