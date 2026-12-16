--!strict
-- The frontier town in the middle of the canyon. Footprint: x -96..96, z -48..45.
--
-- A wide dirt street runs east-west (z -9..9) with an open square in the middle
-- where the six spawns are (x -22..22) and a stone well at the centre. North side,
-- west to east: sheriff's office, general store, (the water tower stands behind),
-- bank (with a ramp to its roof) and telegraph office. South side: blacksmith,
-- stable, a stagecoach, the cafe, and the windmill at the east end.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

type Ctx = Kit.Ctx

local MainStreet = {}

local ADOBE = Color3.fromRGB(232, 196, 146)
local ADOBE_PINK = Color3.fromRGB(226, 160, 128)
local BLUE_WOOD = Color3.fromRGB(110, 150, 170)
local GREEN_WOOD = Color3.fromRGB(128, 160, 110)
local CREAM_WOOD = Color3.fromRGB(240, 220, 170)
local RED_ROOF = Color3.fromRGB(176, 84, 64)
local TRIM = Color3.fromRGB(120, 78, 50)
local DECK = Color3.fromRGB(168, 118, 74)

type Spec = {
	w: number,
	d: number,
	h: number,
	wall: Color3,
	roof: Color3,
	sign: string,
	signBg: Color3,
	signFg: Color3,
	facade: number,
	doorAt: number?,
	doorWidth: number?,
	windows: { number }, -- window centres on the front wall
	sideWindows: boolean,
}

-- A one-room building. Local origin: middle of the front wall's outside face, on
-- the ground; the room runs back along local -z, the street is local +z.
local function building(parent: Instance, name: string, x: number, z: number, yaw: number, s: Spec): Ctx
	local c = Kit.ctx(Build.model(name, parent), x, z, yaw)
	local hw = s.w / 2
	local door = s.doorAt or 0
	local doorW = s.doorWidth or 6
	local openings: { Kit.Opening } = {
		{ at = door, width = doorW, bottom = 0, top = 9, frame = TRIM },
	}
	for _, wx in s.windows do
		table.insert(openings, { at = wx, width = 4, bottom = 3.5, top = 7.5, glass = true, frame = TRIM })
	end
	Kit.wall(c, -hw, hw, 0, s.h, -0.5, 1, s.wall, M.SmoothPlastic, openings)
	Kit.wall(c, -hw, hw, 0, s.h, -s.d + 0.5, 1, s.wall, M.SmoothPlastic, nil)
	local sideOpen: { Kit.Opening } = {}
	if s.sideWindows then
		table.insert(sideOpen, { at = 0, width = 4, bottom = 3.5, top = 7.5, glass = true, frame = TRIM })
	end
	for _, side in { -1, 1 } do
		local sc = Kit.sub(c, side * (hw - 0.5), 0, -s.d / 2, 90)
		Kit.wall(sc, -(s.d - 2) / 2, (s.d - 2) / 2, 0, s.h, 0, 1, s.wall, M.SmoothPlastic, sideOpen)
	end
	-- Roof, the tall false front with its sign, and a lip along the back.
	Kit.slab(c, 0, s.h + 0.5, -s.d / 2, s.w + 1, 1, s.d + 1, s.roof, M.SmoothPlastic)
	Kit.box(c, 0, s.h + 1, -0.5, s.w + 1, s.facade, 1, s.wall, M.SmoothPlastic)
	Kit.box(c, 0, s.h + 1 + s.facade, -0.5, s.w + 1.6, 0.6, 1.6, TRIM, M.Wood)
	Kit.sign(c, 0, s.h + 1 + s.facade / 2, 0.2, s.w - 2, s.facade - 1.2, s.sign, s.signBg, s.signFg)
	-- Vertical boards on the front, leaving the openings clear.
	local skip: { { number } } = { { door - doorW / 2, door + doorW / 2 } }
	for _, wx in s.windows do
		table.insert(skip, { wx - 2.5, wx + 2.5 })
	end
	Kit.planks(c, -hw, hw, 0, s.h, 0.05, 1.6, TRIM, skip)
	-- Porch: deck, posts, and a shade roof high enough to walk under.
	Kit.box(c, 0, 0, 3.2, s.w + 2, 0.6, 6.4, DECK, M.Wood)
	local posts = math.max(2, math.ceil(s.w / 8) + 1)
	for i = 0, posts - 1 do
		local px = -hw + 0.5 + (s.w - 1) * i / (posts - 1)
		Kit.box(c, px, 0.6, 6, 0.7, 9, 0.7, TRIM, M.Wood)
	end
	Kit.slab(c, 0, 10.1, 3.3, s.w + 2, 0.6, 6.8, s.roof, M.SmoothPlastic)
	Kit.ghost(Kit.slab(c, 0, -0.2, -s.d / 2, s.w - 2, 0.1, s.d - 2, Color3.fromRGB(170, 120, 80), M.Wood))
	return c
end

----------------------------------------------------------------------------
-- The buildings
----------------------------------------------------------------------------

local function generalStore(parent: Instance, spots: { Build.Spot })
	local c = building(parent, "General Store", -48, -15, 0, {
		w = 20,
		d = 16,
		h = 11,
		wall = BLUE_WOOD,
		roof = RED_ROOF,
		sign = "GENERAL STORE",
		signBg = CREAM_WOOD,
		signFg = Color3.fromRGB(110, 60, 40),
		facade = 4.5,
		windows = { -6.5, 6.5 },
		sideWindows = true,
	})
	-- Counter, shelves, stove, barrels and crates inside.
	Kit.box(c, 4.5, 0, -6, 9, 3.6, 2, Props.PLANK_DARK, M.Wood)
	Kit.box(c, 4.5, 3.6, -6, 9.4, 0.4, 2.4, Props.PLANK, M.Wood)
	for i = 0, 2 do
		Kit.box(c, -6.5 + i * 6.5, 0, -14.5, 5.5, 9, 1, Props.PLANK_DARK, M.Wood)
		for shelf = 1, 3 do
			Kit.box(c, -6.5 + i * 6.5, shelf * 2.6, -13.6, 5.5, 0.3, 1.2, Props.PLANK, M.Wood)
			local colors = { C.red, C.yellow, C.teal, C.pink, C.blue }
			Kit.ghost(
				Kit.box(
					c,
					-8 + i * 6.5,
					shelf * 2.6 + 0.3,
					-13.6,
					1.2,
					1.2,
					1,
					colors[(i + shelf) % 5 + 1],
					M.SmoothPlastic
				)
			)
			Kit.ghost(
				Kit.box(
					c,
					-5 + i * 6.5,
					shelf * 2.6 + 0.3,
					-13.6,
					1.4,
					1.6,
					1,
					colors[(i + shelf + 2) % 5 + 1],
					M.SmoothPlastic
				)
			)
		end
	end
	Props.barrel(c, -8, -4)
	Props.barrel(c, -8, -1.2)
	Props.crate(c, -3, -3, 2.6)
	Kit.cyl(c, -8.5, 0, -10, 5, 2.2, Props.IRON, M.Metal) -- stove
	Kit.cyl(c, -8.5, 5, -10, 3, 0.8, Props.IRON, M.Metal)
	Kit.lamp(c, 0, 9.5, -8, 22)
	-- Porch things.
	Props.barrel(c, -8.5, 5)
	Props.crate(c, 8, 4.8, 2.4, 0.6)
	Props.crate(c, 8, 4.8, 2, 3, 20)
	Kit.spotAt(c, spots, "Common", -4, 3.6, -11.5, -4, 4, true, nil)
	Kit.spotAt(c, spots, "Rare", 0, 6.4, -11.8, 0, 4, nil, Kit.slide(4, 4.4))
end

local function sheriffOffice(parent: Instance, spots: { Build.Spot })
	local c = building(parent, "Sheriff's Office", -76, -15, 0, {
		w = 16,
		d = 14,
		h = 11,
		wall = ADOBE,
		roof = Color3.fromRGB(150, 96, 70),
		sign = "SHERIFF",
		signBg = Color3.fromRGB(60, 80, 100),
		signFg = Color3.fromRGB(255, 226, 140),
		facade = 4,
		windows = { -5.5, 5.5 },
		sideWindows = true,
	})
	-- Desk, chair, wanted board.
	Kit.box(c, -3, 0, -5, 5, 3.2, 2.4, Props.PLANK_DARK, M.Wood)
	Kit.box(c, -3, 0, -2.6, 2, 2, 2, Props.PLANK, M.Wood)
	-- A jail cell in the back right corner: iron bars, bench inside.
	for i = 0, 6 do
		Kit.box(c, 2.5 + i * 0.9, 0, -9, 0.3, 9, 0.3, Props.IRON, M.Metal)
	end
	Kit.box(c, 5.2, 8.6, -9, 5.8, 0.4, 0.4, Props.IRON, M.Metal)
	Kit.box(c, 5.2, 0, -9, 5.8, 0.4, 0.4, Props.IRON, M.Metal)
	Kit.box(c, 5.2, 0, -12.5, 5.6, 1.6, 1.8, Props.PLANK, M.Wood)
	Kit.lamp(c, 0, 9.5, -7, 20)
	Kit.spotAt(c, spots, "Common", -1, 3.6, -11.2, -1, 4, true, nil)
	-- Hitching posts and a bench out front.
	Props.hitchingPost(c, -4, 9.5, 7)
	Kit.box(c, 4, 0.8, 3.5, 4, 0.4, 1.2, Props.PLANK, M.Wood)
end

local function bank(parent: Instance, spots: { Build.Spot })
	local c = building(parent, "Bank", 49, -15, 0, {
		w = 22,
		d = 20,
		h = 16,
		wall = ADOBE_PINK,
		roof = Color3.fromRGB(200, 150, 100),
		sign = "FIRST CANYON BANK",
		signBg = Color3.fromRGB(70, 100, 80),
		signFg = Color3.fromRGB(255, 240, 190),
		facade = 4,
		windows = { -7.5, 7.5 },
		sideWindows = false,
	})
	-- Upper windows: panes set into the front wall above the porch roof.
	for _, wx in { -7.5, 0, 7.5 } do
		Kit.ghost(Kit.slab(c, wx, 13.2, 0.05, 3.6, 3.6, 0.3, C.glass, M.Glass)).Transparency = 0.5
		Kit.ghost(Kit.box(c, wx, 11.2, 0.3, 4.8, 0.5, 0.6, TRIM, M.Wood))
		Kit.ghost(Kit.box(c, wx, 15.1, 0.3, 4.8, 0.5, 0.6, TRIM, M.Wood))
	end
	-- Counter and vault.
	Kit.box(c, 0, 0, -6, 14, 3.8, 2, Props.PLANK_DARK, M.Wood)
	for i = 0, 12 do
		Kit.box(c, -6.3 + i, 3.8, -6, 0.25, 4, 0.25, Props.IRON, M.Metal)
	end
	Kit.cylZ(c, 0, 5.5, -19.4, 1.2, 8, C.stoneDark, M.Metal)
	Kit.cylZ(c, 0, 5.5, -18.7, 0.6, 3, C.yellow, M.Metal)
	Kit.lamp(c, 0, 12, -10, 22)
	-- A ramp up the east side to the flat roof, with a rail.
	Kit.ramp(parent, 63.5, 0, -24, 6, 17, 19, 0, -1, Color3.fromRGB(190, 150, 100), M.Wood)
	-- On the roof.
	Kit.spotAt(c, spots, "Common", -4, 20.3, -12, -4, 40, true, nil)
	Kit.spotAt(c, spots, "Rare", 5, 20.2, -8, 5, 40, nil, Kit.slide(4, 4))
	Kit.box(c, 0, 17.5, -19.5, 22, 1.5, 1, TRIM, M.Wood)
	Props.hitchingPost(c, 6, 9.5, 7)
	Props.barrel(c, -10, 5)
	Props.barrel(c, -10, 7.5)
end

local function telegraph(parent: Instance)
	local c = building(parent, "Telegraph Office", 76, -15, 0, {
		w = 14,
		d = 12,
		h = 11,
		wall = GREEN_WOOD,
		roof = RED_ROOF,
		sign = "TELEGRAPH",
		signBg = CREAM_WOOD,
		signFg = Color3.fromRGB(60, 90, 60),
		facade = 3.6,
		windows = { 4.5 },
		sideWindows = true,
		doorAt = -3,
	})
	Kit.box(c, 2, 0, -5, 6, 3.4, 2, Props.PLANK_DARK, M.Wood)
	Kit.ghost(Kit.box(c, 2, 3.4, -5, 1.6, 0.8, 1.2, Props.IRON, M.Metal))
	Kit.lamp(c, 0, 9.5, -6, 18)
	-- Telegraph pole outside with crossbar.
	local pole = Kit.ctx(parent, 90, -12, 0)
	Kit.box(pole, 0, 0, 0, 0.8, 16, 0.8, Props.PLANK_DARK, M.Wood)
	Kit.ghost(Kit.box(pole, 0, 14.5, 0, 5, 0.5, 0.5, Props.PLANK, M.Wood))
end

-- South-side buildings face -z, so they are turned 180 degrees.
local function blacksmith(parent: Instance)
	local c = building(parent, "Blacksmith", -78, 15, 180, {
		w = 14,
		d = 14,
		h = 11,
		wall = Color3.fromRGB(150, 140, 136),
		roof = Color3.fromRGB(96, 90, 92),
		sign = "BLACKSMITH",
		signBg = Color3.fromRGB(60, 60, 66),
		signFg = Color3.fromRGB(255, 170, 80),
		facade = 3.6,
		windows = { -4.5 },
		sideWindows = false,
		doorAt = 3,
	})
	-- Forge with chimney, anvil, bellows.
	Kit.box(c, -3, 0, -11, 6, 4, 4, C.stoneDark, M.Slate)
	Kit.box(c, -3, 4, -11.5, 3, 12, 3, C.stoneDark, M.Slate)
	Kit.ghost(Kit.box(c, -3, 2, -8.9, 4, 1, 0.3, Color3.fromRGB(255, 140, 60), M.SmoothPlastic))
	Kit.box(c, 3, 0, -9, 1.6, 2, 2.6, Props.IRON, M.Metal)
	Kit.box(c, 3, 2, -9, 3.2, 0.8, 1.4, Props.IRON, M.Metal)
	Kit.lamp(c, 3, 9.5, -6, 18)
	-- Outside: a shoeing rail and a trough.
	Props.hitchingPost(c, -4, 9, 6)
	Kit.box(c, 5, 0.6, 9, 4, 1.4, 1.6, Props.PLANK_DARK, M.Wood)
end

local function stable(parent: Instance, spots: { Build.Spot })
	local c = building(parent, "Stable", -52, 15, 180, {
		w = 26,
		d = 18,
		h = 11,
		wall = Color3.fromRGB(190, 120, 90),
		roof = Color3.fromRGB(140, 96, 70),
		sign = "STABLE",
		signBg = CREAM_WOOD,
		signFg = Color3.fromRGB(120, 70, 40),
		facade = 4,
		windows = { -9, 9 },
		sideWindows = true,
		doorWidth = 10,
	})
	-- Three stalls along the back, each with a rail and hay.
	for i = -1, 1 do
		local sx = i * 8
		Kit.box(c, sx - 4, 0, -12, 0.4, 5, 8, Props.PLANK_DARK, M.Wood)
		Props.hay(c, sx, -14, 0)
		Props.horse(
			c,
			sx,
			-10.5,
			0,
			if i == 0 then Color3.fromRGB(150, 98, 60) else Color3.fromRGB(226, 214, 190),
			Color3.fromRGB(60, 44, 36)
		)
	end
	Kit.lamp(c, 0, 9.5, -8, 22)
	Kit.spotAt(c, spots, "Common", 7, 3.5, -5, 7, 6, true, nil)
	-- A horse by the hitching rail outside, and a trough.
	Props.hitchingPost(c, 8, 10, 8)
	Props.horse(c, 8, 12.5, 90, Color3.fromRGB(110, 76, 52), Color3.fromRGB(40, 30, 26))
	Kit.box(c, -9, 0.6, 9, 5, 1.4, 1.6, Props.PLANK_DARK, M.Wood)
	Props.hay(c, 11, 4, 20)
end

local function cafe(parent: Instance)
	local c = building(parent, "Cafe", 46, 15, 180, {
		w = 18,
		d = 14,
		h = 11,
		wall = Color3.fromRGB(240, 210, 160),
		roof = Color3.fromRGB(80, 150, 150),
		sign = "CACTUS CAFE",
		signBg = Color3.fromRGB(100, 160, 90),
		signFg = Color3.fromRGB(255, 250, 230),
		facade = 4,
		windows = { -6, 6 },
		sideWindows = true,
	})
	Kit.box(c, -3, 0, -12, 12, 3.4, 2, Props.PLANK_DARK, M.Wood)
	for i = 0, 2 do
		Kit.cyl(c, -5 + i * 4, 0, -6, 3, 0.4, Props.PLANK, M.Wood)
		Kit.cyl(c, -5 + i * 4, 0, -6, 3, 1.2, Props.PLANK_DARK, M.Wood)
		for _, sx in { -2, 2 } do
			Kit.cyl(c, -5 + i * 4 + sx, 0, -6, 2, 1.4, C.teal, M.SmoothPlastic)
		end
	end
	Kit.lamp(c, 0, 9.5, -7, 18)
	-- Parasol tables on the porch.
	for _, tx in { -5, 5 } do
		Kit.cyl(c, tx, 0.6, 3.4, 3, 2.4, Props.PLANK, M.Wood)
		Kit.cyl(c, tx, 0.6, 3.4, 8, 0.4, Props.PLANK_DARK, M.Wood)
	end
end

----------------------------------------------------------------------------
-- Water tower, windmill, well, coach, street furniture
----------------------------------------------------------------------------

local function waterTower(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Water tower", parent), 22, -40, 0)
	for _, sx in { -6.5, 6.5 } do
		for _, sz in { -6.5, 6.5 } do
			Kit.box(c, sx, 0, sz, 1.2, 14.4, 1.2, Props.PLANK_DARK, M.Wood)
		end
	end
	for _, y in { 4, 9 } do
		for _, s in { -6.5, 6.5 } do
			Kit.ghost(Kit.beam(c, Vector3.new(-6.5, y, s), Vector3.new(6.5, y, s), 0.5, Props.PLANK, M.Wood))
			Kit.ghost(Kit.beam(c, Vector3.new(s, y, -6.5), Vector3.new(s, y, 6.5), 0.5, Props.PLANK, M.Wood))
		end
	end
	Kit.ghost(Kit.beam(c, Vector3.new(-6.5, 0.5, -6.5), Vector3.new(6.5, 9, -6.5), 0.5, Props.PLANK, M.Wood))
	Kit.ghost(Kit.beam(c, Vector3.new(6.5, 0.5, -6.5), Vector3.new(-6.5, 9, -6.5), 0.5, Props.PLANK, M.Wood))
	Kit.box(c, 0, 14, 0, 17, 0.6, 17, DECK, M.Wood)
	-- Railings all round, open on the ladder side (south, +z).
	for _, s in { -1, 1 } do
		Kit.box(c, s * 8.2, 14.6, 0, 0.4, 1.4, 17, TRIM, M.Wood)
	end
	Kit.box(c, 0, 14.6, -8.2, 17, 1.4, 0.4, TRIM, M.Wood)
	Kit.truss(c, 0, 0, 9.4, 15.4)
	-- Tank, bands, cap and a spout.
	Kit.cyl(c, 0, 14.6, 0, 8, 8.4, Color3.fromRGB(150, 100, 70), M.Wood)
	for _, y in { 15.6, 18.6, 21.2 } do
		Kit.ghost(Kit.cyl(c, 0, y, 0, 0.4, 8.8, Props.IRON, M.Metal))
	end
	Kit.cyl(c, 0, 22.6, 0, 1.4, 6, RED_ROOF, M.SmoothPlastic)
	Kit.cyl(c, 0, 24, 0, 1, 2.6, RED_ROOF, M.SmoothPlastic)
	Kit.ghost(Kit.cyl(c, 5.4, 16, 0, 5, 0.8, Props.IRON, M.Metal))
	Kit.sign(c, 0, 18.4, 4.3, 5, 2, "H2O", Color3.fromRGB(240, 230, 200), Color3.fromRGB(60, 100, 140))
	Kit.spotAt(c, spots, "Common", -2, 17.8, 6.2, -2, 20, true, nil)
	Kit.spotAt(c, spots, "Epic", -6.2, 14.6 + 2.3 + 1.5 + 0.2, -2, -30, -2, nil, Kit.bob(1.5, 3.3))
end

local function windmill(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Windmill", parent), 74, 36, 180)
	Kit.box(c, 0, 0, 0, 12, 7.4, 12, Color3.fromRGB(226, 206, 170), M.SmoothPlastic)
	Kit.box(c, 0, 0, 6.05, 5.6, 7.3, 0.3, TRIM, M.Wood)
	Kit.box(c, 0, 7.4, 0, 16, 0.6, 16, DECK, M.Wood)
	Kit.box(c, -7.8, 8, 0, 0.4, 1.2, 16, TRIM, M.Wood)
	for _, s in { -1, 1 } do
		Kit.box(c, 0, 8, s * 7.8, 16, 1.2, 0.4, TRIM, M.Wood)
	end
	Kit.box(c, 0, 8, 0, 9, 9, 9, Color3.fromRGB(226, 206, 170), M.SmoothPlastic)
	Kit.box(c, 0, 17, 0, 7, 5, 7, Color3.fromRGB(206, 168, 130), M.SmoothPlastic)
	Kit.slab(c, 0, 20.3, 0, 8.4, 1.6, 8.4, RED_ROOF, M.SmoothPlastic)
	Kit.slab(c, 0, 21.6, 0, 5, 1.4, 5, RED_ROOF, M.SmoothPlastic)
	Kit.truss(c, 9, 0, -2, 8.6)
	Kit.ghost(Kit.cylZ(c, 0, 18, 4.6, 2, 2.2, Props.IRON, M.Metal))
	-- Four sails with cross-slats, turning in the plane facing the street.
	for i = 0, 3 do
		local deg = 45 + i * 90
		local rad = math.rad(deg)
		local ax, ay = math.cos(rad), math.sin(rad)
		Kit.ghost(Kit.tilt(c, ax * 7.5, 18 + ay * 7.5, 5.4, 1, 15, 0.4, 0, 0, deg - 90, Props.PLANK_DARK, M.Wood))
		for k = 0, 3 do
			local d = 3 + k * 3.2
			local bx, by = ax * d - ay * 2, 18 + ay * d + ax * 2
			Kit.ghost(Kit.tilt(c, bx, by, 5.5, 0.8, 3.4, 0.3, 0, 0, deg - 90 + 90 * 0, CREAM_WOOD, M.Fabric))
		end
	end
	Kit.spotAt(c, spots, "Common", 4, 11.1, 6, 4, 20, true, nil)
	Props.crate(c, -3, 9, 2.6)
	Props.barrel(c, -5.5, 9)
	Props.hay(c, 4, 10, 10)
end

local function well(parent: Instance)
	local c = Kit.ctx(Build.model("Well", parent), 0, 0, 0)
	Kit.cyl(c, 0, 0, 0, 2.4, 6, C.stoneDark, M.Slate)
	Kit.ghost(Kit.cyl(c, 0, 2.4, 0, 0.3, 4.8, Color3.fromRGB(70, 150, 190), M.Glass))
	for _, s in { -2.6, 2.6 } do
		Kit.box(c, s, 2.4, 0, 0.5, 6, 0.5, Props.PLANK_DARK, M.Wood)
	end
	Kit.box(c, 0, 8.4, 0, 6.6, 0.5, 0.5, Props.PLANK, M.Wood)
	Kit.wedge(c, 0, 8.6, 0, 7, 2.2, 4.4, 90, RED_ROOF, M.SmoothPlastic)
	Kit.wedge(c, 0, 8.6, 0, 7, 2.2, 4.4, -90, RED_ROOF, M.SmoothPlastic)
	Kit.ghost(Kit.cyl(c, 0, 5.6, 0, 1.6, 1.6, Props.PLANK, M.Wood))
end

local function stagecoach(parent: Instance)
	local c = Kit.ctx(Build.model("Stagecoach", parent), -30, -22, 20)
	local body = Color3.fromRGB(176, 60, 56)
	Kit.box(c, 0, 2.2, 0, 5, 5, 8, body, M.SmoothPlastic)
	Kit.ghost(Kit.box(c, 0, 4.2, 0, 5.2, 0.5, 8.2, Color3.fromRGB(250, 220, 120), M.SmoothPlastic))
	Kit.box(c, 0, 7.2, 0, 5.6, 0.5, 8.6, TRIM, M.Wood)
	Kit.box(c, 0, 7.7, 0, 4, 1.6, 6, Props.PLANK_DARK, M.Wood)
	Kit.box(c, 0, 4.8, 5, 4, 0.6, 3, Props.PLANK, M.Wood)
	for _, s in { -1, 1 } do
		for _, z in { -2.6, 2.6 } do
			local wheel = Kit.cylX(c, s * 2.9, 2.2, z, 0.5, 4.4, TRIM, M.Wood)
			wheel.CanCollide = false
			Kit.ghost(Kit.cylX(c, s * 3.15, 2.2, z, 0.3, 1, Props.IRON, M.Metal))
		end
	end
	Kit.box(c, 0, 1.4, 5.5, 0.3, 0.3, 3.6, Props.PLANK_DARK, M.Wood)
	Props.horse(c, -1.6, 10.5, 180, Color3.fromRGB(96, 70, 52), Color3.fromRGB(30, 24, 22))
	Props.horse(c, 1.6, 10.5, 180, Color3.fromRGB(180, 140, 100), Color3.fromRGB(80, 56, 40))
	Props.crate(c, 0, -2, 2.4, 7.5)
end

-- Planters, benches and troughs along the porches.
local function townDecor(parent: Instance)
	local c = Kit.ctx(Build.model("Town decor", parent), 0, 0)
	local rng = Kit.rng
	for _, x in { -56, -40, -78, -72, 42, 56, 72, 80 } do
		Props.barrelCactus(c, x, -9.2)
	end
	for _, x in { -80, -72, -58, -44, 40, 52 } do
		Props.barrelCactus(c, x, 9.2)
	end
	for _, x in { -52, 46, -76, 70 } do
		local z = if x < 0 and x > -60 then 9.4 else -9.4
		local bench = Kit.ctx(c.parent, x, z, 0)
		Kit.box(bench, 0, 1.2, 0, 5, 0.4, 1.4, Props.PLANK, M.Wood)
		Kit.box(bench, 0, 1.6, 0.6, 5, 1.6, 0.3, Props.PLANK_DARK, M.Wood)
		Kit.box(bench, -2.2, 0, 0, 0.4, 1.2, 1.2, Props.PLANK_DARK, M.Wood)
		Kit.box(bench, 2.2, 0, 0, 0.4, 1.2, 1.2, Props.PLANK_DARK, M.Wood)
	end
	-- A rope fence round the well, hay and crates in the square's corners.
	for i = 0, 7 do
		local a = math.rad(i * 45)
		Kit.box(c, math.cos(a) * 6, 0, math.sin(a) * 6, 0.5, 2.6, 0.5, Props.PLANK_DARK, M.Wood)
	end
	for i = 0, 7 do
		local a, b = math.rad(i * 45), math.rad((i + 1) * 45)
		Kit.ghost(
			Kit.beam(
				c,
				Vector3.new(math.cos(a) * 6, 2.2, math.sin(a) * 6),
				Vector3.new(math.cos(b) * 6, 2.2, math.sin(b) * 6),
				0.25,
				Color3.fromRGB(196, 168, 120),
				M.Fabric
			)
		)
	end
	-- Flags on strings across the street, high enough to walk under.
	local colours = { C.red, C.yellow, C.teal, C.pink, C.orange }
	for _, x in { -40, 42 } do
		for _, z in { -8.4, 8.4 } do
			Kit.box(c, x, 0, z, 0.7, 13, 0.7, Props.PLANK_DARK, M.Wood)
		end
		Kit.ghost(Kit.box(c, x, 12.6, 0, 0.1, 0.1, 16.8, Color3.fromRGB(196, 168, 120), M.Fabric))
		for i = 0, 7 do
			local z = -7.2 + i * 2.05
			Kit.ghost(
				Kit.box(c, x, 11.0 - math.sin(i / 7 * math.pi) * 0.3, z, 0.1, 1.6, 1.4, colours[i % 5 + 1], M.Fabric)
			)
		end
	end
	-- Dry grass tufts between the planks of the street.
	for _ = 1, 40 do
		local x = rng:NextNumber(-90, 90)
		if math.abs(x) > 24 then
			Props.dryBush(c, x, rng:NextNumber(-9, 9))
		end
	end
end

local function streetProps(parent: Instance)
	local c = Kit.ctx(Build.model("Street props", parent), 0, 0, 0)
	local rng = Kit.rng
	-- Lamp posts along both edges of the street (a few glow, dimly).
	for _, x in { -64, -34, 34, 90 } do
		Props.lampPost(c, x, -10.5)
	end
	for _, x in { -68, -34, 34, 66 } do
		Props.lampPost(Kit.sub(c, 0, 0, 10.5, 180), -x, 0)
	end
	-- Barrels, crates and hitching posts along the porches.
	for i = 0, 11 do
		local x = -84 + i * 15 + rng:NextNumber(-2, 2)
		local z = if i % 2 == 0 then -7 else 7
		if math.abs(x) > 24 then
			Props.barrel(c, x, z)
		end
	end
	for _, p in { { -28, 7.5 }, { 28, 7.5 }, { 60, 7.5 }, { -90, 7.5 }, { 30, -7.5 }, { -30, -7.5 } } do
		Props.hitchingPost(c, p[1], p[2], 6)
	end
	for _, p in { { -26, 9 }, { -24, 9.5 }, { 26, -9.5 }, { 27, -9 }, { 66, 10 }, { -88, -9.5 } } do
		Props.crate(c, p[1], p[2], rng:NextNumber(2, 3), 0, rng:NextNumber(0, 40))
	end
	-- Hay bales and a trough in the square.
	Props.hay(c, 14, 2, 10)
	Props.hay(c, 17, 4, -20)
	Props.hay(c, -14, -3, 5)
	Props.horse(c, 12.5, -3, 70, Color3.fromRGB(220, 200, 170), Color3.fromRGB(100, 80, 60))
	-- Boardwalk stretches and a fence past the telegraph office.
	Props.fence(c, 86, -26, 86, -44)
	Props.fence(c, 86, -44, 96, -44)
	Props.fence(c, -92, 24, -92, 44)
	-- A signpost pointing to each part of the map.
	local post = Kit.ctx(c.parent, -44, 6, 0)
	Kit.box(post, 0, 0, 0, 0.8, 9, 0.8, Props.PLANK_DARK, M.Wood)
	local arrows = { { "MINE", -1, 8.2 }, { "OASIS", -1, 6.4 }, { "RAILWAY", 1, 7.4 }, { "BRIDGE", 1, 5.6 } }
	for _, a in arrows do
		local side = a[2] :: number
		local board = Kit.sign(
			post,
			side * 3,
			a[3] :: number,
			0.5,
			6,
			1.4,
			a[1] :: string,
			CREAM_WOOD,
			Color3.fromRGB(100, 60, 40)
		)
		board.CanCollide = false
	end
end

function MainStreet.build(parent: Model): { Build.Spot }
	local area = Build.model("Main Street", parent)
	local spots: { Build.Spot } = {}
	generalStore(area, spots)
	sheriffOffice(area, spots)
	bank(area, spots)
	telegraph(area)
	blacksmith(area)
	stable(area, spots)
	cafe(area)
	waterTower(area, spots)
	windmill(area, spots)
	well(area)
	stagecoach(area)
	streetProps(area)
	townDecor(area)
	-- Two targets right on the street.
	Kit.spot(spots, "Common", -68, 4.6, 1, -68, 30, true, nil)
	Kit.spot(spots, "Rare", 66, 5.2, -2, 66, 30, nil, Kit.slide(5, 4.6))
	return spots
end

return MainStreet
