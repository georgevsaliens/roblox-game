--!strict
-- Two things up high. The rope bridge hangs between the tops of the two bridge
-- mesas W1 and W2 (30 high) along x = -145, z -30..30, over a canyon corridor
-- with a target on its floor and another hanging under the planks. The hot-air
-- balloon is tethered to the top of the balloon mesa (basket at x 138, z -90, 32
-- high) with a big striped envelope floating above it.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

local Heights = {}

local BRIDGE_X, BRIDGE_Y = -145, 30
local ROPE = Color3.fromRGB(196, 168, 120)

local function bridge(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Rope bridge", parent), BRIDGE_X, 0)
	-- Planks, one every two studs, in two alternating tones.
	for i = 0, 29 do
		local z = -29 + i * 2
		local tone = if i % 2 == 0 then Props.PLANK else Color3.fromRGB(190, 140, 90)
		Kit.box(c, 0, BRIDGE_Y - 0.5, z, 6, 0.5, 1.96, tone, M.Wood)
	end
	-- Two thick cables under the planks, and the hand ropes with their posts.
	for _, x in { -2.4, 2.4 } do
		Kit.ghost(Kit.box(c, x, BRIDGE_Y - 1.1, 0, 0.5, 0.6, 62, ROPE, M.Fabric))
	end
	for _, x in { -3.2, 3.2 } do
		for i = 0, 10 do
			Kit.box(c, x, BRIDGE_Y, -30 + i * 6, 0.5, 4.2, 0.5, Props.PLANK_DARK, M.Wood)
		end
		Kit.ghost(Kit.box(c, x, BRIDGE_Y + 1.3, 0, 0.3, 0.3, 60, ROPE, M.Fabric))
		Kit.ghost(Kit.box(c, x, BRIDGE_Y + 3.8, 0, 0.3, 0.3, 60, ROPE, M.Fabric))
		-- Hanging ropes between rail and plank every 3 studs.
		for i = 0, 18 do
			Kit.ghost(Kit.box(c, x, BRIDGE_Y + 1.3, -27 + i * 3, 0.15, 2.5, 0.15, ROPE, M.Fabric))
		end
	end
	-- Gate posts at both ends and a lantern in the middle.
	for _, z in { -30.5, 30.5 } do
		for _, x in { -3.8, 3.8 } do
			Kit.box(c, x, BRIDGE_Y, z, 0.9, 7, 0.9, Props.PLANK_DARK, M.Wood)
		end
		Kit.box(c, 0, BRIDGE_Y + 7, z, 8.6, 0.8, 0.9, Props.PLANK_DARK, M.Wood)
	end
	Kit.ghost(Kit.box(c, 0, BRIDGE_Y + 6.2, 0, 0.2, 1.2, 0.2, ROPE, M.Fabric))
	-- (the lantern hangs from a crossbar over the middle)
	Kit.ghost(Kit.box(c, 0, BRIDGE_Y + 7.4, 0, 8.6, 0.5, 0.5, Props.PLANK_DARK, M.Wood))
	for _, x in { -3.8, 3.8 } do
		Kit.ghost(Kit.box(c, x, BRIDGE_Y + 4.2, 0, 0.7, 3.2, 0.7, Props.PLANK_DARK, M.Wood))
	end
	Kit.lamp(c, 0, BRIDGE_Y + 5.4, 0, 20)
	-- Corridor floor: dry creek stones, a few cacti, and the targets.
	local floor = Kit.ctx(c.parent, 0, 0)
	local rng = Kit.rng
	for _ = 1, 16 do
		local s = rng:NextNumber(0.8, 2)
		Kit.ghost(
			Kit.tilt(
				floor,
				rng:NextNumber(-12, 12) + BRIDGE_X,
				s / 2 - 0.1,
				rng:NextNumber(-24, 24),
				s * 1.4,
				s,
				s,
				0,
				rng:NextNumber(0, 90),
				0,
				C.stone,
				nil
			)
		)
	end
	Props.cactus(floor, BRIDGE_X + 14, -14, 9)
	Props.cactus(floor, BRIDGE_X - 12, 16, 7)
	Props.tumbleweed(floor, BRIDGE_X - 4, 10, 3)
	Kit.spot(spots, "Common", BRIDGE_X + 5, 4.6, -8, BRIDGE_X + 5, 30, true, nil)
	Kit.spot(spots, "Rare", BRIDGE_X, 21, 8, BRIDGE_X, 40, nil, Kit.slide(4, 4.6))
end

local function balloon(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Hot-air balloon", parent), 138, -90)
	local top = 32
	local wicker = Color3.fromRGB(190, 140, 80)
	-- Basket: floor, four walls with a gap, rim, sandbags.
	Kit.box(c, 0, top, 0, 6.4, 0.6, 6.4, wicker, M.Wood)
	Kit.box(c, 0, top + 0.6, -3, 6.4, 3.2, 0.5, wicker, M.Wood)
	Kit.box(c, 0, top + 0.6, 3, 6.4, 3.2, 0.5, wicker, M.Wood)
	Kit.box(c, -3, top + 0.6, 0, 0.5, 3.2, 6.4, wicker, M.Wood)
	Kit.box(c, 3, top + 0.6, 0, 0.5, 3.2, 6.4, wicker, M.Wood)
	Kit.ghost(Kit.box(c, 0, top + 3.8, 3, 6.8, 0.4, 0.8, Props.PLANK_DARK, M.Wood))
	Kit.ghost(Kit.box(c, 0, top + 3.8, -3, 6.8, 0.4, 0.8, Props.PLANK_DARK, M.Wood))
	for _, p in { { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } } do
		Kit.ghost(
			Kit.beam(
				c,
				Vector3.new(p[1], top + 4, p[2]),
				Vector3.new(p[1] * 3, top + 11.5, p[2] * 3),
				0.35,
				ROPE,
				M.Fabric
			)
		)
	end
	Kit.ghost(Kit.box(c, 0, top + 0.6, 0, 1.6, 1.2, 1.6, C.red, M.Fabric))
	-- Envelope: a big ball with bands, a collar and a cap.
	local centre = top + 24
	Kit.ghost(Kit.ball(c, 0, centre, 0, 24, Color3.fromRGB(236, 96, 70), M.SmoothPlastic))
	Kit.ghost(Kit.cyl(c, 0, centre - 0.8, 0, 1.6, 24.1, C.yellow, M.SmoothPlastic))
	for _, off in { -5, 5 } do
		local d = 2 * math.sqrt(144 - off * off) + 0.1
		Kit.ghost(Kit.cyl(c, 0, centre + off - 0.8, 0, 1.6, d, C.cream, M.SmoothPlastic))
	end
	for _, off in { -9, 9 } do
		local d = 2 * math.sqrt(144 - off * off) + 0.1
		Kit.ghost(Kit.cyl(c, 0, centre + off - 0.6, 0, 1.2, d, C.teal, M.SmoothPlastic))
	end
	Kit.ghost(Kit.cyl(c, 0, top + 11.2, 0, 1.4, 5, Props.IRON, M.Metal))
	-- Tether ropes to stakes in the rock.
	for _, z in { -8, 8 } do
		Kit.box(c, -10, top, z, 0.7, 2, 0.7, Props.PLANK_DARK, M.Wood)
		Kit.ghost(Kit.beam(c, Vector3.new(-3, top + 2.4, z * 0.3), Vector3.new(-10, top + 1.8, z), 0.3, ROPE, M.Fabric))
	end
	-- Sandbags and a crate.
	Props.crate(c, 6, 5, 2.4, top)
	Kit.spotAt(c, spots, "Epic", -7, top + 2.3 + 2.2, 0, -50, 0, nil, Kit.bob(1.5, 3.4))
end

function Heights.build(parent: Model): { Build.Spot }
	local area = Build.model("Heights", parent)
	local spots: { Build.Spot } = {}
	bridge(area, spots)
	balloon(area, spots)
	return spots
end

return Heights
