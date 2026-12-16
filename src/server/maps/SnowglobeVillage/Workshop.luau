--!strict
-- The toy workshop at the north end of the lane (centre x 0, z -152, front to the
-- south). A long red-roofed hall you can walk into (workbenches, shelves, a toy
-- train, a target on the back wall) with a clock tower at its front right corner:
-- a ladder leads up its side to a balcony, and the clock face has hands and ticks.
-- A launch pad on the left throws you onto the hall's roof.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local Workshop = {}

local W, D, H, RISE = 34, 22, 14, 8
local WALL = Color3.fromRGB(226, 206, 170)
local ROOF = Color3.fromRGB(176, 62, 62)
local TRIM = Color3.fromRGB(250, 246, 238)
local TOWER = V(15, 0, -12) -- tower centre, local
local TOWER_SIZE = 11
local TOWER_TOP = 32

local function interior(c: Kit.Ctx)
	local ground = 0.3
	Kit.box(c, 0, 0, 0, W - 2, ground, D - 2, C.woodLight, M.WoodPlanks)
	-- Workbenches along the back wall (right half), with tools and toys.
	for i = 0, 1 do
		local x = 7 + i * 7.5
		Kit.box(c, x, ground, D / 2 - 2.6, 6.4, 3.2, 2.6, C.woodDark, M.Wood)
		Kit.box(c, x, ground + 3.2, D / 2 - 2.6, 6.8, 0.3, 3.0, C.woodLight, M.WoodPlanks)
		Kit.ghost(Kit.box(c, x - 1.5, ground + 3.5, D / 2 - 2.6, 1.0, 1.0, 1.0, Kit.PALETTE[i + 1]))
		Kit.ghost(Kit.box(c, x + 1.5, ground + 3.5, D / 2 - 2.8, 1.4, 0.6, 0.6, C.stoneDark))
		Kit.ghost(Kit.ball(c, x + 0.2, ground + 4.0, D / 2 - 2.4, 1.2, C.red))
	end
	-- Shelves on the left wall, each with a row of toy blocks.
	for row = 0, 2 do
		Kit.box(c, -W / 2 + 2, 3 + row * 2.6, 0, 1.6, 0.3, 14, C.woodDark, M.Wood)
		for i = 0, 6 do
			Kit.ghost(
				Kit.box(
					c,
					-W / 2 + 2,
					3.3 + row * 2.6,
					-6 + i * 2,
					1.0,
					1.2,
					1.2,
					Kit.PALETTE[((i + row) % #Kit.PALETTE) + 1]
				)
			)
		end
	end
	Kit.box(c, -W / 2 + 1.2, ground, 0, 0.5, 11, 14.4, C.woodDark, M.Wood).CanCollide = false
	-- A toy train on a round track in the middle.
	local tc = Kit.sub(c, -3, ground, -1)
	for i = 0, 15 do
		local a = math.rad(i * 22.5)
		local seg = Kit.sub(tc, math.cos(a) * 5.5, 0, math.sin(a) * 5.5, -math.deg(a) + 90)
		Kit.ghost(Kit.box(seg, 0, 0, 0, 1.2, 0.15, 2.2, C.woodDark))
	end
	for i = 0, 3 do
		local a = math.rad(i * 24 + 30)
		local car = Kit.sub(tc, math.cos(a) * 5.5, 0.15, math.sin(a) * 5.5, -math.deg(a) + 90)
		Kit.ghost(Kit.box(car, 0, 0, 0, 1.4, 1.1, 1.8, if i == 0 then C.red else Kit.PALETTE[i]))
	end
	-- Gift stacks by the front wall and a big toy chest.
	local chest = Kit.sub(c, W / 2 - 3, ground, -3)
	Kit.box(chest, 0, 0, -4, 3, 2.2, 5, C.woodDark, M.Wood)
	Kit.box(chest, 0, 2.2, -4, 3.2, 0.5, 5.2, C.yellow, M.Wood)
	Kit.gift(
		c.parent,
		Kit.world(c, -W / 2 + 3, 0, -D / 2 + 3).X,
		Kit.world(c, -W / 2 + 3, 0, -D / 2 + 3).Z,
		2.6,
		C.blue,
		C.yellow,
		20
	)
	-- Lamps.
	for _, x in { -8, 8 } do
		local lamp = Kit.ghost(Kit.box(c, x, H - 3.2, 0, 0.5, 0.5, 0.5, Kit.WARM))
		lamp.Transparency = 1
		Kit.light(lamp, 30, 0.9, Color3.fromRGB(255, 226, 170))
		Kit.bulb(c, x, H - 2.2, 0, 1.0, false)
	end
end

local function clockTower(c: Kit.Ctx, spots: { Build.Spot })
	local tc = Kit.sub(c, TOWER.X, 0, TOWER.Z)
	local half = TOWER_SIZE / 2
	Kit.box(tc, 0, 0, 0, TOWER_SIZE, TOWER_TOP, TOWER_SIZE, WALL)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.box(tc, sx * (half - 0.4), 0, sz * (half - 0.4), 1.2, TOWER_TOP, 1.2, TRIM)
		end
	end
	Kit.box(tc, 0, TOWER_TOP - 0.7, 0, TOWER_SIZE + 1, 0.7, TOWER_SIZE + 1, TRIM)
	local peak = Kit.gableRoof(tc, TOWER_SIZE, TOWER_SIZE, TOWER_TOP, 6, 1.2, ROOF)
	Kit.ball(tc, 0, peak + 1.4, 0, 1.6, C.yellow)

	-- Clock on the front face (local -Z).
	local face = tc.origin * CFrame.new(0, 26.5, -half - 0.25) * CFrame.Angles(math.rad(90), 0, 0)
	Build.cylinder(c.parent, face, 0.5, 9.4, C.black)
	Build.cylinder(c.parent, face * CFrame.new(0, -0.15, 0), 0.5, 8.4, C.white)
	local fc = Kit.sub(tc, 0, 26.5, -half - 0.65)
	for i = 0, 11 do
		local a = math.rad(i * 30)
		local tick = Kit.sub(fc, -math.sin(a) * 3.4, math.cos(a) * 3.4, 0, 0)
		Kit.ghost(
			Kit.box(tick, 0, -0.3, 0, if i % 3 == 0 then 0.5 else 0.25, if i % 3 == 0 then 0.9 else 0.5, 0.2, C.black)
		)
	end
	Kit.ghost(Kit.box(fc, 0, 0, -0.1, 0.4, 3.0, 0.2, C.black)).CFrame = fc.origin * CFrame.new(0, 1.4, -0.1)
	local hour = Kit.ghost(Kit.box(fc, 0, 0, -0.2, 0.5, 2.2, 0.2, C.black))
	hour.CFrame = fc.origin * CFrame.new(-0.95, -0.55, -0.2) * CFrame.Angles(0, 0, math.rad(120))
	Kit.ghost(Kit.ball(fc, 0, 0, -0.3, 0.8, C.red))

	-- Balcony in front of the tower, a ladder on its right side.
	local deckZ = -half - 2.5
	Kit.box(tc, 0, 22, deckZ, 13, 0.6, 5, C.woodDark, M.WoodPlanks)
	for _, sx in { -6.2, 0, 6.2 } do
		Kit.box(tc, sx, 22.6, deckZ - 2.3, 0.4, 3.2, 0.4, C.woodLight, M.Wood)
	end
	Kit.box(tc, 0, 25.0, deckZ - 2.3, 13, 0.4, 0.4, C.woodLight, M.Wood)
	Kit.box(tc, 0, 23.7, deckZ - 2.3, 13, 0.3, 0.3, C.woodLight, M.Wood)
	Kit.box(tc, -6.5, 22.6, deckZ, 0.3, 1.2, 5, C.woodLight, M.Wood)
	Kit.truss(tc, 7.9, 0, deckZ, 23.6, C.orange)
	Kit.bulb(tc, 0, 24.5, deckZ + 0.5, 1.0, true)
	-- An Epic target hangs in front of the clock, bobbing.
	Kit.spotLocal(spots, tc, "Epic", 0, 30.5, -half - 8, nil, Kit.bob(2, 3.2))
end

function Workshop.build(parent: Instance, spots: { Build.Spot }, pads: { Vector3 })
	local model = Build.model("Workshop", parent)
	local c = Kit.face(model, 0, -152, 0, -96)

	Kit.box(c, 0, 0, 0, W + 1, 0.6, D + 1, Kit.ROCK, M.Slate)
	Kit.box(c, 0, 0, -D / 2 - 3, 12, 0.4, 5, Kit.PATH)
	local front: { Kit.Opening } = {
		{ kind = "door", at = 0, width = 8, bottom = 0, top = 10 },
		{ kind = "window", at = -9.5, width = 3, bottom = 4, top = 8.5 },
		{ kind = "window", at = -13.5, width = 3, bottom = 4, top = 8.5 },
	}
	local back: { Kit.Opening } = {
		{ kind = "window", at = -8, width = 3.5, bottom = 4, top = 9 },
		{ kind = "window", at = 8, width = 3.5, bottom = 4, top = 9 },
	}
	local sides: { Kit.Opening } = {
		{ kind = "window", at = -4, width = 3.5, bottom = 4, top = 9 },
		{ kind = "window", at = 4, width = 3.5, bottom = 4, top = 9 },
	}
	Kit.wall(c, 0, -D / 2 + 0.5, 0, W, H, 1, WALL, M.SmoothPlastic, TRIM, front, -1)
	Kit.wall(c, 0, D / 2 - 0.5, 0, W, H, 1, WALL, M.SmoothPlastic, TRIM, back, 1)
	Kit.wall(c, -(W / 2 - 0.5), 0, 90, D - 2, H, 1, WALL, M.SmoothPlastic, TRIM, sides, -1)
	Kit.wall(c, W / 2 - 0.5, 0, 90, D - 2, H, 1, WALL, M.SmoothPlastic, TRIM, sides, 1)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.box(c, sx * (W / 2 - 0.4), 0, sz * (D / 2 - 0.4), 1.2, H, 1.2, TRIM)
		end
	end
	Kit.box(c, 0, H - 0.7, 0, W + 0.8, 0.7, D + 0.8, TRIM)
	Kit.gableRoof(c, W, D, H, RISE, 2, ROOF)
	Kit.chimney(c, -9, 4, H, RISE, D, 2)
	Kit.chimney(c, 3, 4, H, RISE, D, 2)
	Kit.sign(c, 0, 10.9, -D / 2 - 0.4, 14, 2.4, "TOY WORKSHOP", C.woodDark, C.cream)
	interior(c)
	clockTower(c, spots)

	-- Out front: gifts, a snowman, candy canes either side of the door.
	for _, sx in { -5.6, 5.6 } do
		local p = Kit.world(c, sx, 0, -D / 2 - 1.5)
		Kit.candyCane(model, p.X, p.Z, 9)
	end
	local sn = Kit.world(c, -21, 0, -17)
	Kit.snowman(model, sn.X, sn.Z, 0, -96, 1.3, C.teal)
	local g = Kit.world(c, -10, 0, -17)
	Kit.gift(model, g.X, g.Z, 3.0, C.red, C.white, 10)
	Kit.gift(model, g.X + 3, g.Z + 1, 2.2, C.purple, C.yellow, 50)
	Kit.gift(model, g.X + 1.5, g.Z - 3, 1.8, C.orange, C.blue, 80)
	for _, sx in { -8, 8 } do
		local p = Kit.world(c, sx, 0, -D / 2 - 12)
		Kit.lamp(model, p.X, p.Z)
	end

	-- Targets: inside on the back wall, on the roof ridge, and the clock (above).
	Kit.spotLocal(spots, c, "Common", -6, 5.5, D / 2 - 1.8)
	Kit.spotLocal(spots, c, "Rare", -6, H + RISE + 5.5, 0, nil, Kit.bob(2, 3.4))

	-- Launch pad on the left: onto the roof.
	local at = Kit.world(c, -27, 0, -2)
	local toward = Kit.world(c, -17, 0, -2)
	Build.launchPad(model, CFrame.lookAt(at, V(toward.X, 0, toward.Z)), 100)
	table.insert(pads, at)
end

return Workshop
