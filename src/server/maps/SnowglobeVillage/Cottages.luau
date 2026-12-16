--!strict
-- The cottage lane, north of the square. Footprint: x -112..112, z -135..-60.
-- A packed-snow lane (z -96) runs east-west with four cottages on each side: three
-- you can walk into (a warm room with a target on the back wall), five with solid
-- cores. Every cottage has a porch, a snowy roof and a chimney. The lane joins the
-- square by a path along x = 0 and ends at the toy workshop (Workshop.luau).
-- `Cottages.cottage` is also used by the ski lodge, the skating hut and the cabin.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local Cottages = {}

export type Spec = {
	name: string,
	w: number,
	d: number,
	h: number?,
	rise: number?,
	wall: Color3,
	roof: Color3,
	trim: Color3,
	enter: boolean,
	base: number?, -- floor height, for a building standing on a platform
	chimney: number?, -- local x of the chimney, or nil
	deco: string?, -- "snowman" | "sled" | "woodpile" | "gifts"
}

local function yawOf(c: Kit.Ctx): number
	local _, ry = c.origin:ToOrientation()
	return math.deg(ry)
end

-- A window that is only a picture: glass, frame, sill. `yaw` turns the frame so its
-- local -Z points out of the wall.
local function dummyWindow(c: Kit.Ctx, x: number, z: number, yaw: number, trim: Color3)
	local k = Kit.sub(c, x, 0, z, yaw)
	Kit.glassy(Kit.box(k, 0, 3.5, 0, 3.2, 3.5, 0.2, C.glass), 0.35)
	Kit.box(k, 0, 3.1, -0.4, 4.2, 0.4, 0.9, trim)
	Kit.box(k, 0, 7.0, -0.2, 4.0, 0.5, 0.5, trim)
	Kit.box(k, -1.85, 3.5, -0.2, 0.4, 3.5, 0.5, trim)
	Kit.box(k, 1.85, 3.5, -0.2, 0.4, 3.5, 0.5, trim)
	Kit.box(k, 0, 3.5, -0.2, 0.25, 3.5, 0.3, trim)
end

local function interior(c: Kit.Ctx, w: number, d: number, h: number)
	local halfW = w / 2 - 1
	Kit.ghost(Kit.cyl(c, 0, 0.3, 1, 0.12, math.min(w, d) * 0.5, Kit.RED, M.Fabric))
	-- Table and stools on the right.
	local tx, tz = 4.0, -1
	Kit.cyl(c, tx, 0.3, tz, 2.4, 0.6, C.woodDark, M.Wood)
	Kit.cyl(c, tx, 2.7, tz, 0.3, 3.8, C.woodLight, M.WoodPlanks)
	Kit.ghost(Kit.ball(c, tx, 3.5, tz, 1.0, C.red))
	for _, s in { -1, 1 } do
		Kit.cyl(c, tx, 0.3, tz + s * 2.5, 1.7, 1.3, C.wood, M.Wood)
	end
	-- Bed in the back left corner.
	local bx, bz = -halfW + 2.2, d / 2 - 1 - 3.5
	Kit.box(c, bx, 0.3, bz, 3.8, 1.2, 6.6, C.woodDark, M.Wood)
	Kit.box(c, bx, 1.5, bz, 3.4, 0.7, 6.2, C.cream, M.Fabric)
	Kit.box(c, bx, 1.5, bz + 3.3, 3.8, 2.6, 0.4, C.woodDark, M.Wood)
	Kit.ghost(Kit.box(c, bx, 2.2, bz + 2.0, 2.4, 0.5, 1.5, C.white, M.Fabric))
	Kit.ghost(Kit.box(c, bx, 2.2, bz - 1.0, 3.5, 0.3, 3.8, Kit.GREEN, M.Fabric))
	-- Fireplace on the right wall, with a small fire.
	local fx = w / 2 - 1 - 0.9
	Kit.box(c, fx, 0.3, 4, 1.8, h - 0.3, 5, C.stoneDark, M.Brick)
	Kit.ghost(Kit.box(c, fx - 0.85, 0.3, 4, 0.3, 3, 3, C.black))
	local fire = Kit.ghost(Kit.ball(c, fx - 0.4, 1.2, 4, 1.2, C.orange, M.Neon))
	Kit.light(fire, 22, 0.9, Color3.fromRGB(255, 160, 80))
	-- A small tree by the front-left corner, and a shelf.
	local treeAt = Kit.world(c, -halfW + 1.6, 0.3, -d / 2 + 3)
	Kit.pine(c.parent, treeAt.X, treeAt.Z, 0.28)
	Kit.box(c, -w / 2 + 1.5, 5.2, -2, 0.6, 0.4, 5, C.woodDark, M.Wood)
	for i = 1, 3 do
		Kit.ghost(Kit.box(c, -w / 2 + 1.5, 5.6, -3.5 + i * 1.3, 0.4, 1.0, 0.7, Kit.PALETTE[i]))
	end
	-- Ceiling lamp.
	Kit.ghost(Kit.cyl(c, 0, h - 1.7, 1, 1.0, 0.15, C.black))
	Kit.bulb(c, 0, h - 2.2, 1, 1.0, false)
	local glow = Kit.ghost(Kit.box(c, 0, h - 3, 1, 0.5, 0.5, 0.5, Kit.WARM))
	glow.Transparency = 1
	Kit.light(glow, 26, 0.8, Color3.fromRGB(255, 226, 170))
end

local function deco(c: Kit.Ctx, spec: Spec)
	local w, d = spec.w, spec.d
	local yaw = yawOf(c)
	local kind = spec.deco
	if kind == "snowman" then
		local p = Kit.world(c, w / 2 + 3.5, 0, -d / 2 - 4)
		local look = Kit.world(c, w / 2 + 3.5, 0, -d / 2 - 14)
		Kit.snowman(c.parent, p.X, p.Z, look.X, look.Z, 0.9, Kit.PALETTE[2])
	elseif kind == "sled" then
		local p = Kit.world(c, -w / 2 - 3, 0, -d / 2 - 2)
		Kit.sled(c.parent, p.X, p.Z, yaw + 20, C.red)
	elseif kind == "woodpile" then
		local k = Kit.sub(c, -w / 2 - 1.6, 0, 1, 0)
		for row = 0, 2 do
			for i = 0, 4 - row do
				Kit.box(k, 0, 0.4 + row * 0.9, -2.2 + row * 0.45 + i * 0.9, 1.4, 0.8, 0.8, C.woodDark, M.Wood).CanCollide = row
					== 0
			end
		end
		Kit.ghost(Kit.box(k, 0, 3.0, 0, 1.6, 0.25, 4.6, Kit.SNOW))
	elseif kind == "gifts" then
		local p = Kit.world(c, w / 2 + 3.5, 0, -d / 2 - 3)
		Kit.gift(c.parent, p.X, p.Z, 2.4, C.red, C.yellow, yaw)
		Kit.gift(c.parent, p.X + 2.4, p.Z - 0.5, 1.7, C.blue, C.white, yaw + 30)
		Kit.gift(c.parent, p.X + 0.5, p.Z + 2.6, 2.0, C.teal, C.pink, yaw + 70)
	end
end

-- One cottage at (x, z) whose front looks at (faceX, faceZ). Returns its frame
-- (front = local -Z) so the caller can place targets in it.
function Cottages.cottage(parent: Instance, x: number, z: number, faceX: number, faceZ: number, spec: Spec): Kit.Ctx
	local model = Build.model(spec.name, parent)
	local c = Kit.sub(Kit.face(model, x, z, faceX, faceZ), 0, spec.base or 0, 0, 0)
	local w, d = spec.w, spec.d
	local h = spec.h or 10
	local rise = spec.rise or 6
	local over = 1.5
	local t = 1
	local function window(at: number, width: number): Kit.Opening
		return { kind = "window", at = at, width = width, bottom = 3.5, top = 7 }
	end
	local front: { Kit.Opening } = { { kind = "door", at = 0, width = 5.5, bottom = 0, top = 8.5 } }
	for _, side in { -1, 1 } do
		table.insert(front, window(side * 5, 3))
		if w > 20 then
			table.insert(front, window(side * 9.4, 3))
		end
	end
	local left: { Kit.Opening } = { window(0, 3.4) }

	if spec.enter then
		Kit.box(c, 0, 0, 0, w - 2 * t, 0.3, d - 2 * t, C.woodLight, M.WoodPlanks)
		Kit.wall(c, 0, -d / 2 + t / 2, 0, w, h, t, spec.wall, M.SmoothPlastic, spec.trim, front, -1)
		local back: { Kit.Opening } = { window(-5, 3), window(5, 3) }
		Kit.wall(c, 0, d / 2 - t / 2, 0, w, h, t, spec.wall, M.SmoothPlastic, spec.trim, back, 1)
		Kit.wall(c, -(w / 2 - t / 2), 0, 90, d - 2 * t, h, t, spec.wall, M.SmoothPlastic, spec.trim, left, -1)
		Kit.wall(c, w / 2 - t / 2, 0, 90, d - 2 * t, h, t, spec.wall, M.SmoothPlastic, spec.trim, {}, 1)
		interior(c, w, d, h)
	else
		Kit.box(c, 0, 0, t / 2, w, h, d - t, spec.wall, M.SmoothPlastic)
		Kit.wall(c, 0, -d / 2 + t / 2, 0, w, h, t, spec.wall, M.SmoothPlastic, spec.trim, front, -1)
		Kit.box(c, 0, 0, -d / 2 + t / 2 - 0.1, 5.5, 8.5, 0.5, C.woodDark, M.WoodPlanks)
		Kit.ghost(Kit.ball(c, 2.0, 4, -d / 2 - 0.4, 0.5, C.yellow))
		dummyWindow(c, -(w / 2 + 0.1), 0, 90, spec.trim)
		dummyWindow(c, w / 2 + 0.1, 0, -90, spec.trim)
		dummyWindow(c, 0, d / 2 + 0.1, 180, spec.trim)
	end
	-- Corner posts and cornice.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			Kit.box(c, sx * (w / 2 - 0.4), 0, sz * (d / 2 - 0.4), 1.2, h, 1.2, spec.trim)
		end
	end
	Kit.box(c, 0, h - 0.7, 0, w + 0.8, 0.7, d + 0.8, spec.trim)
	if not spec.enter then
		Kit.box(c, 0, 0, 0, w + 0.6, 0.6, d + 0.6, Kit.ROCK, M.Slate)
	end

	Kit.gableRoof(c, w, d, h, rise, over, spec.roof)
	if spec.chimney then
		Kit.chimney(c, spec.chimney, d / 4, h, rise, d, over)
	end

	-- Porch: two posts and a sloping roof over the door.
	local pz = -d / 2 - 2.4
	Kit.box(c, 0, 0, pz, 8.6, 0.4, 4.6, Kit.PATH)
	for _, sx in { -3.5, 3.5 } do
		Kit.cyl(c, sx, 0.4, -d / 2 - 3.8, 8.4, 0.7, C.woodLight, M.Wood)
	end
	Kit.wedge(c, 0, 8.8, pz - 0.2, V(9.2, 1.4, 5.4), spec.roof)
	Kit.ghost(Kit.wedge(c, 0, 9.35, pz - 0.2, V(8.8, 1.4, 5.0), Kit.SNOW))
	Kit.bulb(c, 0, 7.9, -d / 2 - 2.6, 0.9, true)
	deco(c, spec)
	return c
end

----------------------------------------------------------------------------
-- The lane
----------------------------------------------------------------------------

local LANE_Z = -96

local WALLS = {
	Color3.fromRGB(240, 214, 196),
	Color3.fromRGB(196, 222, 232),
	Color3.fromRGB(246, 232, 188),
	Color3.fromRGB(214, 226, 200),
	Color3.fromRGB(236, 200, 206),
}
local ROOFS = {
	Color3.fromRGB(180, 70, 64),
	Color3.fromRGB(64, 98, 150),
	Color3.fromRGB(62, 120, 90),
	Color3.fromRGB(150, 84, 52),
}

local function paths(parent: Instance)
	local c = Kit.ctx(parent, 0, 0)
	-- Lane east-west, and the road from the square to the lane and on to the workshop.
	Kit.ghost(Kit.box(c, 0, 0, LANE_Z, 224, 0.15, 10, Kit.PATH))
	Kit.ghost(Kit.box(c, 0, 0, -66, 10, 0.15, 60, Kit.PATH))
	Kit.ghost(Kit.box(c, 0, 0, -118, 10, 0.15, 44, Kit.PATH))
	for _, x in { -100, -76, -28, 28, 76, 100 } do
		Kit.lamp(parent, x, LANE_Z + 6)
	end
	for _, x in { -28, 28 } do
		Kit.lamp(parent, x, LANE_Z - 6)
	end
	for _, x in { -64, 64 } do
		Kit.bench(parent, x, LANE_Z + 5.5, x, LANE_Z - 6)
	end
	Kit.snowman(parent, -16, -88, -16, -96, 1.2, Kit.RED)
	Kit.snowman(parent, 16, -104, 16, -96, 1.0, Kit.PALETTE[3])
	Kit.candyCane(parent, -8, -62, 7)
	Kit.candyCane(parent, 8, -62, 7)
	Kit.fence(parent, -112, -98, -104, -98)
	Kit.fence(parent, 104, -98, 112, -98)
end

function Cottages.build(parent: Instance, spots: { Build.Spot }, _pads: { Vector3 })
	local area = Build.model("Cottages", parent)
	paths(area)

	-- North row (z -118) faces the lane to the south; south row (z -74) faces north.
	type Plan = {
		x: number,
		z: number,
		enter: boolean,
		deco: string,
		chimney: number,
	}
	local plans: { Plan } = {
		{ x = -90, z = -118, enter = false, deco = "snowman", chimney = 4 },
		{ x = -52, z = -118, enter = true, deco = "sled", chimney = -5 },
		{ x = 52, z = -118, enter = false, deco = "woodpile", chimney = 4 },
		{ x = 90, z = -118, enter = true, deco = "gifts", chimney = -5 },
		{ x = -90, z = -74, enter = false, deco = "gifts", chimney = -4 },
		{ x = -52, z = -74, enter = false, deco = "snowman", chimney = 5 },
		{ x = 52, z = -74, enter = true, deco = "sled", chimney = 4 },
		{ x = 90, z = -74, enter = false, deco = "woodpile", chimney = -4 },
	}
	local frames: { Kit.Ctx } = {}
	for i, plan in plans do
		local spec: Spec = {
			name = `Cottage{i}`,
			w = 16,
			d = 14,
			wall = WALLS[(i % #WALLS) + 1],
			roof = ROOFS[(i % #ROOFS) + 1],
			trim = Color3.fromRGB(250, 246, 238),
			enter = plan.enter,
			chimney = plan.chimney,
			deco = plan.deco,
		}
		frames[i] = Cottages.cottage(area, plan.x, plan.z, plan.x, LANE_Z, spec)
	end
	local ridge = 16.55 -- roof top: wall 10 + rise 6 + snow 0.55

	-- Rooftops (the targets stand on the ridge, facing the lane).
	Kit.spotLocal(spots, frames[1], "Common", 0, ridge + 3.3, 0, true)
	Kit.spotLocal(spots, frames[6], "Common", 0, ridge + 3.3, 0, true)
	Kit.spotLocal(spots, frames[3], "Rare", 0, ridge + 5.5, 0, nil, Kit.bob(2, 3))
	-- Inside the three open cottages, on the back wall facing the door.
	Kit.spotLocal(spots, frames[2], "Common", 0, 5.5, 5.2)
	Kit.spotLocal(spots, frames[7], "Common", 0, 5.5, 5.2)
	Kit.spotLocal(spots, frames[4], "Rare", 0, 5.5, 5.2, nil, Kit.slide(3, 3.5))
	-- Behind a cottage, and in the gap between two.
	Kit.spot(spots, "Common", 52, 3.5, -134, 52, -170, true)
	Kit.spot(spots, "Common", 71, 3.5, -118, 71, -96, true)

	-- Snow drifts and little hedges between the houses.
	for _, x in { -71, -33, 33, 71 } do
		Kit.drift(area, x, -126, 9, 5, 7)
		Kit.drift(area, x + 4, -66, 8, 4, 6)
	end
	Kit.rock(area, -110, -112, 3, 20)
	Kit.rock(area, 108, -80, 3.4, -35)
end

return Cottages
