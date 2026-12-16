--!strict
-- The railway in the south-east. One track runs east-west along z = 113 (x 30..190).
-- A station hall (x 100..136, z 82..98) with a canopy and a long platform (z 98.5..
-- 108.4, top y 1.8) faces the track. A steam train stands at the platform heading
-- east: passenger car (x 88..108), open boxcar (x 112..132, a doorway onto the
-- platform), tender (x 138..147) and locomotive (x 148..176). Ladders reach the
-- car roofs and the station roof; a water crane stands at x 176.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

local Railway = {}

local TRACK_Z = 113
local FLOOR = 1.8 -- height of the car floors and the platform
local RAIL = Color3.fromRGB(96, 92, 96)
local TIE = Color3.fromRGB(116, 80, 56)
local CAR_RED = Color3.fromRGB(176, 70, 60)
local CAR_BLUE = Color3.fromRGB(70, 110, 160)
local LOCO_GREEN = Color3.fromRGB(52, 100, 84)
local BRASS = Color3.fromRGB(226, 180, 70)
local CREAM = Color3.fromRGB(244, 232, 200)

local function track(parent: Instance)
	local c = Kit.ctx(Build.model("Track", parent), 0, TRACK_Z)
	Kit.ghost(Kit.box(c, 110, 0, 0, 160, 0.3, 7.4, Color3.fromRGB(190, 170, 146), M.Pebble))
	for x = 30, 190, 2.6 do
		Kit.ghost(Kit.box(c, x, 0.3, 0, 0.9, 0.3, 6, TIE, M.Wood))
	end
	for _, z in { -2.2, 2.2 } do
		Kit.ghost(Kit.box(c, 110, 0.6, z, 160, 0.4, 0.4, RAIL, M.Metal))
	end
	for _, x in { 30, 190 } do
		Kit.box(c, x, 0, 0, 1, 2.4, 6, TIE, M.Wood)
		Kit.box(c, x, 2.4, 0, 1.4, 0.8, 7, C.red, M.SmoothPlastic)
	end
end

local function wheels(c: Kit.Ctx, xs: { number }, diameter: number)
	for _, x in xs do
		for _, z in { -3.7, 3.7 } do
			Kit.ghost(Kit.cylZ(c, x, diameter / 2, z, 0.5, diameter, Props.IRON, M.Metal))
			Kit.ghost(Kit.cylZ(c, x, diameter / 2, z * 1.04, 0.3, diameter * 0.35, BRASS, M.Metal))
		end
	end
end

-- A railway car: floor, four walls (the north one may have a doorway), a flat roof.
local function car(
	parent: Instance,
	name: string,
	cx: number,
	length: number,
	color: Color3,
	northOpenings: { Kit.Opening },
	southOpenings: { Kit.Opening }
): Kit.Ctx
	local c = Kit.ctx(Build.model(name, parent), cx, TRACK_Z)
	local h = 11
	local hl = length / 2
	Kit.box(c, 0, 1.0, 0, length, 0.8, 7.4, Props.PLANK_DARK, M.Wood)
	local top = Kit.sub(c, 0, FLOOR, 0)
	Kit.wall(top, -hl, hl, 0, h, -3.5, 1, color, M.SmoothPlastic, northOpenings)
	Kit.wall(top, -hl, hl, 0, h, 3.5, 1, color, M.SmoothPlastic, southOpenings)
	for _, side in { -1, 1 } do
		local ec = Kit.sub(top, side * (hl - 0.5), 0, 0, 90)
		Kit.wall(ec, -3, 3, 0, h, 0, 1, color, M.SmoothPlastic, nil)
	end
	Kit.slab(top, 0, h + 0.4, 0, length + 1, 0.8, 8.6, Color3.fromRGB(110, 84, 70), M.SmoothPlastic)
	Kit.ghost(Kit.box(top, 0, h + 0.8, 0, length - 2, 0.3, 0.5, Props.PLANK_DARK, M.Wood))
	-- Bands of boards for a wooden look.
	for i = 0, math.floor(length / 2.5) - 1 do
		local x = -hl + 1.5 + i * 2.5
		Kit.ghost(Kit.box(top, x, 0, -4.05, 0.3, h, 0.3, Props.PLANK_DARK, M.Wood))
		Kit.ghost(Kit.box(top, x, 0, 4.05, 0.3, h, 0.3, Props.PLANK_DARK, M.Wood))
	end
	wheels(c, { -hl + 3.5, -hl + 5.5, hl - 5.5, hl - 3.5 }, 3)
	return c
end

local function ladder(parent: Instance, x: number, height: number)
	local c = Kit.ctx(parent, x, TRACK_Z)
	Kit.truss(c, 0, 0, 0, height)
end

local function passengerCar(parent: Instance)
	local windows: { Kit.Opening } = {}
	for i = -2, 2 do
		table.insert(windows, { at = i * 4, width = 2.8, bottom = 4.2, top = 8.2, glass = true, frame = CREAM })
	end
	local c = car(parent, "Passenger car", 98, 20, CAR_BLUE, windows, windows)
	Kit.ghost(Kit.box(c, 0, FLOOR + 3, -4.05, 19, 0.4, 0.2, CREAM, M.SmoothPlastic))
	return c
end

local function boxcar(parent: Instance, spots: { Build.Spot })
	local door: { Kit.Opening } = { { at = 0, width = 7, bottom = 0, top = 9, frame = Props.PLANK_DARK } }
	local c = car(parent, "Boxcar", 122, 20, CAR_RED, door, {})
	-- Inside: crates and a barrel; a target on the east end of the hold.
	Props.crate(c, 6.5, -1.8, 2.4, FLOOR)
	Props.barrel(c, 6.5, 1.4, FLOOR)
	Kit.lamp(c, 0, FLOOR + 8.5, 0, 16)
	Kit.spotAt(c, spots, "Common", -6.5, FLOOR + 3.1, 0, 0, 0, true, nil)
	-- The roof walk targets.
	Kit.spot(spots, "Rare", 122, FLOOR + 11.8 + 2.8 + 0.4, TRACK_Z, 122, 160, nil, Kit.slide(5, 4.4))
end

local function loco(parent: Instance)
	local c = Kit.ctx(Build.model("Locomotive", parent), 162, TRACK_Z)
	Kit.box(c, 0, 1.0, 0, 29, 1.2, 6.8, Props.IRON, M.Metal)
	-- Boiler, smokebox, dome, stack.
	Kit.cylX(c, 3, 6.2, 0, 15, 6, LOCO_GREEN, M.SmoothPlastic)
	Kit.cylX(c, 11.2, 6.2, 0, 1.6, 6.4, Props.IRON, M.Metal)
	Kit.cylX(c, 7, 6.2, 0, 0.5, 6.2, BRASS, M.Metal)
	Kit.cyl(c, 8, 9.2, 0, 4.6, 1.8, Props.IRON, M.Metal)
	Kit.cyl(c, 8, 13.4, 0, 1.4, 3.2, Props.IRON, M.Metal)
	Kit.ball(c, 1, 9.4, 0, 2.6, BRASS, M.Metal)
	Kit.ball(c, 4.5, 9.2, 0, 1.6, BRASS, M.Metal)
	-- Cab with a roof and side windows.
	Kit.wall(c, -12, -5, 2.2, 9, -3.2, 0.8, LOCO_GREEN, M.SmoothPlastic, {
		{ at = -8.5, width = 3, bottom = 5.2, top = 8.4, glass = true, frame = BRASS },
	})
	Kit.wall(c, -12, -5, 2.2, 9, 3.2, 0.8, LOCO_GREEN, M.SmoothPlastic, {
		{ at = -8.5, width = 3, bottom = 5.2, top = 8.4, glass = true, frame = BRASS },
	})
	Kit.box(c, -11.6, 2.2, 0, 0.8, 9, 6.4, LOCO_GREEN, M.SmoothPlastic)
	Kit.box(c, -5.6, 2.2, 0, 0.8, 9, 6.4, LOCO_GREEN, M.SmoothPlastic)
	Kit.slab(c, -8.6, 11.6, 0, 8.4, 0.7, 8, Color3.fromRGB(70, 60, 60), M.SmoothPlastic)
	-- Front: cowcatcher wedge and headlamp.
	Kit.wedge(c, 14.2, 0.4, 0, 6.4, 2.6, 3.6, -90, BRASS, M.Metal)
	Kit.ghost(Kit.ball(c, 11.9, 6.2, 0, 1.2, Color3.fromRGB(255, 240, 190), M.Neon))
	wheels(c, { -6, -1.5, 3, 7.5 }, 4.4)
	-- Smoke from the stack: a slow trickle of dust-coloured puffs.
	local puff = Kit.ghost(Kit.box(c, 8, 15, 0, 0.5, 0.5, 0.5, Props.IRON, M.SmoothPlastic))
	puff.Transparency = 1
	local smoke = Instance.new("ParticleEmitter")
	smoke.Rate = 4
	smoke.Lifetime = NumberRange.new(4, 6)
	smoke.Speed = NumberRange.new(3, 4)
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	smoke.Color = ColorSequence.new(Color3.fromRGB(210, 205, 200))
	smoke.Parent = puff
end

local function tender(parent: Instance)
	local c = Kit.ctx(Build.model("Tender", parent), 142.5, TRACK_Z)
	Kit.box(c, 0, 1.0, 0, 9, 0.8, 6.8, Props.IRON, M.Metal)
	Kit.box(c, 0, FLOOR, 0, 9, 4.6, 6.4, Color3.fromRGB(60, 60, 66), M.SmoothPlastic)
	for i = 0, 6 do
		Kit.ghost(
			Kit.ball(c, -3 + (i % 4) * 2, FLOOR + 5.4, -1.6 + (i // 4) * 3.2, 2.4, Color3.fromRGB(40, 40, 44), M.Slate)
		)
	end
	wheels(c, { -2.5, 2.5 }, 3)
	-- Couplings.
	Kit.ghost(Kit.box(c, -5.6, 2.2, 0, 2.4, 0.5, 0.5, Props.IRON, M.Metal))
	Kit.ghost(Kit.box(c, 5.6, 2.2, 0, 2.4, 0.5, 0.5, Props.IRON, M.Metal))
end

----------------------------------------------------------------------------
-- Station
----------------------------------------------------------------------------

local function station(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Station", parent), 118, 98, 0)
	local wall = Color3.fromRGB(236, 210, 160)
	local trim = Color3.fromRGB(150, 100, 70)
	local openings: { Kit.Opening } = {
		{ at = -6, width = 6, bottom = 0, top = 9, frame = trim },
		{ at = 6, width = 6, bottom = 0, top = 9, frame = trim },
	}
	for _, x in { -14, 0, 14 } do
		table.insert(openings, { at = x, width = 4, bottom = 3.5, top = 7.5, glass = true, frame = trim })
	end
	Kit.wall(c, -18, 18, 0, 11, -0.5, 1, wall, M.SmoothPlastic, openings)
	Kit.wall(c, -18, 18, 0, 11, -15.5, 1, wall, M.SmoothPlastic, nil)
	for _, side in { -1, 1 } do
		local sc = Kit.sub(c, side * 17.5, 0, -8, 90)
		Kit.wall(sc, -7, 7, 0, 11, 0, 1, wall, M.SmoothPlastic, {
			{ at = 0, width = 4, bottom = 3.5, top = 7.5, glass = true, frame = trim },
		})
	end
	Kit.slab(c, 0, 11.5, -8, 38, 1, 17, Color3.fromRGB(170, 84, 66), M.SmoothPlastic)
	Kit.box(c, 0, 12, -0.5, 38, 3.2, 1, wall, M.SmoothPlastic)
	Kit.box(c, 0, 15.2, -0.5, 39, 0.6, 1.6, trim, M.Wood)
	Kit.sign(c, 0, 13.6, 0.2, 26, 2.2, "CANYON JUNCTION", Color3.fromRGB(60, 90, 80), Color3.fromRGB(255, 240, 200))
	Kit.planks(c, -18, 18, 0, 11, 0.05, 1.6, trim, { { -9, -3 }, { 3, 9 }, { -16, -12 }, { -2, 2 }, { 12, 16 } })
	-- A round clock over the doors.
	Kit.cylZ(c, 0, 9.8, 0.4, 0.6, 3.4, C.white, M.SmoothPlastic)
	Kit.ghost(Kit.box(c, 0, 9.8, 0.8, 0.2, 1.3, 0.2, C.black, M.SmoothPlastic))
	Kit.ghost(Kit.box(c, 0.5, 9.8, 0.8, 0.9, 0.2, 0.2, C.black, M.SmoothPlastic))
	-- Inside: ticket counter, benches, luggage.
	Kit.box(c, 0, 0, -11, 12, 3.6, 1.8, Props.PLANK_DARK, M.Wood)
	for _, x in { -12, 12 } do
		Kit.box(c, x, 0, -6, 6, 1.4, 1.4, Props.PLANK, M.Wood)
		Kit.box(c, x, 1.4, -6.8, 6, 2.2, 0.4, Props.PLANK_DARK, M.Wood)
	end
	Props.crate(c, -14, -12.5, 2.4)
	Props.crate(c, -11, -12.5, 2.4)
	Props.barrel(c, 14, -12.5)
	Kit.lamp(c, 0, 10, -6, 24)
	-- Roof access by ladder on the west end, and a target on the roof.
	Kit.truss(c, -20.4, 0, -8, 12.4)
	Kit.spotAt(c, spots, "Epic", 4, 12 + 2.3 + 1.5 + 0.6, -8, 4, 60, nil, Kit.bob(1.5, 3.3))
	-- Platform with canopy, posts and ramps up at both ends.
	local p = Kit.ctx(parent, 114, 103.7)
	Kit.box(p, 0, 0, 0, 52, FLOOR, 10.4, Color3.fromRGB(200, 170, 130), M.Wood)
	Kit.ramp(parent, 84.2, 0, 103.7, 8, FLOOR, 8, 1, 0, Color3.fromRGB(200, 170, 130), M.Wood)
	Kit.ramp(parent, 143.8, 0, 103.7, 8, FLOOR, 8, -1, 0, Color3.fromRGB(200, 170, 130), M.Wood)
	for _, x in { -22, -8, 8, 22 } do
		Kit.box(p, x, FLOOR, 3.6, 0.8, 9.2, 0.8, trim, M.Wood)
		Kit.lamp(p, x, 11.4, 3.6, 18)
	end
	Kit.slab(p, 0, FLOOR + 9.6, 1.6, 52, 0.6, 6.4, Color3.fromRGB(170, 84, 66), M.SmoothPlastic)
	Props.barrel(p, 24, -3.5, FLOOR)
	Props.crate(p, 20, -3.8, 2.6, FLOOR)
	Props.crate(p, 22.5, -3.5, 2.0, FLOOR, 25)
	Kit.box(p, -14, FLOOR, -2.5, 6, 1.2, 1.4, Props.PLANK, M.Wood)
	Kit.box(p, -14, FLOOR + 1.2, -3, 6, 2, 0.4, Props.PLANK_DARK, M.Wood)
end

local function waterCrane(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Water crane", parent), 176, 100)
	for _, sx in { -3, 3 } do
		for _, sz in { -3, 3 } do
			Kit.box(c, sx, 0, sz, 0.9, 10, 0.9, Props.PLANK_DARK, M.Wood)
		end
	end
	Kit.ghost(Kit.beam(c, Vector3.new(-3, 1, -3), Vector3.new(3, 8, -3), 0.4, Props.PLANK, M.Wood))
	Kit.ghost(Kit.beam(c, Vector3.new(3, 1, -3), Vector3.new(-3, 8, -3), 0.4, Props.PLANK, M.Wood))
	Kit.cyl(c, 0, 10, 0, 6, 8, Color3.fromRGB(150, 100, 70), M.Wood)
	Kit.cyl(c, 0, 16, 0, 1, 8.6, RAIL, M.Metal)
	Kit.cyl(c, 0, 17, 0, 2, 3, RAIL, M.Metal)
	for _, y in { 11.2, 14.4 } do
		Kit.ghost(Kit.cyl(c, 0, y, 0, 0.4, 8.4, Props.IRON, M.Metal))
	end
	-- Pipe swinging out over the track.
	Kit.ghost(Kit.beam(c, Vector3.new(0, 9, 4), Vector3.new(0, 8, 9), 0.9, Props.IRON, M.Metal))
	Kit.ghost(Kit.beam(c, Vector3.new(0, 8, 9), Vector3.new(0, 5, 9.4), 0.9, Props.IRON, M.Metal))
	Kit.spotAt(c, spots, "Common", -7.5, 4.6, 0, -50, 0, true, nil)
end

function Railway.build(parent: Model): { Build.Spot }
	local area = Build.model("Railway", parent)
	local spots: { Build.Spot } = {}
	track(area)
	station(area, spots)
	passengerCar(area)
	boxcar(area, spots)
	tender(area)
	loco(area)
	ladder(area, 86.4, FLOOR + 12.4)
	ladder(area, 133.6, FLOOR + 12.4)
	waterCrane(area, spots)
	-- Targets on the passenger car's roof.
	Kit.spot(spots, "Common", 98, FLOOR + 11.8 + 3.1 + 0.4, TRACK_Z, 98, 160, true, nil)
	return spots
end

return Railway
