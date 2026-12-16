--!strict
-- Small things that appear all over Tumbleweed Canyon: barrels, crates, cacti,
-- tumbleweeds, hitching posts, horses, fences, lamp posts, palm trees.

local Kit = require(script.Parent.Kit)

local M = Enum.Material

local Props = {}

local CACTUS = Color3.fromRGB(104, 160, 82)
local CACTUS_DARK = Color3.fromRGB(84, 138, 70)
local HAY = Color3.fromRGB(232, 196, 96)
local WEED = Color3.fromRGB(206, 170, 112)
local IRON = Color3.fromRGB(70, 70, 78)
local PLANK = Color3.fromRGB(176, 124, 78)
local PLANK_DARK = Color3.fromRGB(128, 86, 54)

Props.PLANK = PLANK
Props.PLANK_DARK = PLANK_DARK
Props.IRON = IRON
Props.HAY = HAY

function Props.barrel(c: Kit.Ctx, x: number, z: number, y0: number?)
	local y = y0 or 0
	local body = Kit.cyl(c, x, y, z, 3, 2.4, PLANK, M.Wood)
	body.Name = "Barrel"
	for _, h in { 0.5, 2.3 } do
		Kit.ghost(Kit.cyl(c, x, y + h, z, 0.3, 2.6, IRON, M.Metal))
	end
end

function Props.crate(c: Kit.Ctx, x: number, z: number, size: number, y0: number?, yaw: number?)
	local y = y0 or 0
	local box = Kit.tilt(c, x, y + size / 2, z, size, size, size, 0, yaw or 0, 0, PLANK, M.Wood)
	box.Name = "Crate"
	Kit.ghost(Kit.tilt(c, x, y + size / 2, z, size + 0.15, 0.4, size + 0.15, 0, yaw or 0, 0, PLANK_DARK, M.Wood))
end

function Props.hitchingPost(c: Kit.Ctx, x: number, z: number, length: number)
	Kit.box(c, x - length / 2, 0, z, 0.6, 3.6, 0.6, PLANK_DARK, M.Wood)
	Kit.box(c, x + length / 2, 0, z, 0.6, 3.6, 0.6, PLANK_DARK, M.Wood)
	Kit.box(c, x, 2.7, z, length, 0.5, 0.5, PLANK, M.Wood)
end

function Props.lampPost(c: Kit.Ctx, x: number, z: number)
	Kit.box(c, x, 0, z, 0.6, 9, 0.6, IRON, M.Metal)
	Kit.box(c, x, 8.6, z, 2.2, 0.4, 0.4, IRON, M.Metal)
	Kit.lamp(c, x + 1, 8.1, z, 20)
end

function Props.hay(c: Kit.Ctx, x: number, z: number, yaw: number?)
	Kit.tilt(c, x, 1, z, 3.6, 2, 2, 0, yaw or 0, 0, HAY, M.Fabric)
end

-- A saguaro: trunk, rounded top, and one or two arms. Only the trunk blocks you.
function Props.cactus(c: Kit.Ctx, x: number, z: number, height: number)
	local trunk = Kit.cyl(c, x, 0, z, height, 2.2, CACTUS, M.Fabric)
	trunk.Name = "Cactus"
	Kit.ghost(Kit.ball(c, x, height, z, 2.2, CACTUS, M.Fabric))
	local rng = Kit.rng
	local arms = rng:NextInteger(0, 2)
	for i = 1, arms do
		local side = if i == 1 then 1 else -1
		local rise = height * rng:NextNumber(0.35, 0.55)
		Kit.ghost(Kit.cylX(c, x + side * 1.6, rise, z, 3.2, 1.4, CACTUS_DARK, M.Fabric))
		local up = rng:NextNumber(3, height * 0.4)
		Kit.ghost(Kit.cyl(c, x + side * 3, rise - 0.7, z, up, 1.4, CACTUS_DARK, M.Fabric))
		Kit.ghost(Kit.ball(c, x + side * 3, rise - 0.7 + up, z, 1.4, CACTUS_DARK, M.Fabric))
	end
end

function Props.barrelCactus(c: Kit.Ctx, x: number, z: number)
	local body = Kit.ball(c, x, 1.1, z, 2.6, CACTUS, M.Fabric)
	body.Name = "Barrel cactus"
	Kit.ghost(Kit.ball(c, x, 2.5, z, 0.8, Color3.fromRGB(240, 120, 150), M.Fabric))
end

-- A rolling bush of dry twigs: three crossed balls, no collision.
function Props.tumbleweed(c: Kit.Ctx, x: number, z: number, size: number)
	local a = Kit.ghost(Kit.ball(c, x, size / 2, z, size, WEED, M.Fabric))
	a.Name = "Tumbleweed"
	a.Transparency = 0.15
	Kit.ghost(
		Kit.ball(c, x + size * 0.12, size / 2 + size * 0.1, z, size * 0.7, Color3.fromRGB(176, 140, 90), M.Fabric)
	)
	Kit.ghost(Kit.ball(c, x - size * 0.15, size / 2 - size * 0.05, z + size * 0.1, size * 0.6, WEED, M.Fabric))
end

function Props.dryBush(c: Kit.Ctx, x: number, z: number)
	local rng = Kit.rng
	for _ = 1, 3 do
		local s = rng:NextNumber(1, 1.8)
		Kit.ghost(
			Kit.tilt(
				c,
				x + rng:NextNumber(-0.8, 0.8),
				s / 2,
				z + rng:NextNumber(-0.8, 0.8),
				s,
				s * 0.8,
				s,
				0,
				rng:NextNumber(0, 90),
				0,
				Color3.fromRGB(150, 140, 78),
				M.Fabric
			)
		)
	end
end

-- A cartoon horse standing at (x, z) facing local yaw `yaw` (0 = local -z).
function Props.horse(c: Kit.Ctx, x: number, z: number, yaw: number, coat: Color3, mane: Color3)
	local h = Kit.sub(c, x, 0, z, yaw)
	Kit.slab(h, 0, 4.2, 0, 2, 2.2, 4.6, coat, M.SmoothPlastic)
	for _, lx in { -0.7, 0.7 } do
		for _, lz in { -1.6, 1.6 } do
			Kit.box(h, lx, 0, lz, 0.6, 3.1, 0.6, coat, M.SmoothPlastic)
		end
	end
	Kit.tilt(h, 0, 5.8, -2.7, 1.1, 3, 1.1, -30, 0, 0, coat, M.SmoothPlastic)
	Kit.slab(h, 0, 7, -3.7, 1.2, 1.2, 2.2, coat, M.SmoothPlastic)
	Kit.ghost(Kit.slab(h, 0, 7.1, -2.2, 0.4, 2, 0.8, mane, M.SmoothPlastic))
	Kit.ghost(Kit.tilt(h, 0, 4.2, 2.8, 0.5, 2.6, 0.7, 20, 0, 0, mane, M.SmoothPlastic))
end

-- A fence of posts and two rails between local points a and b.
function Props.fence(c: Kit.Ctx, ax: number, az: number, bx: number, bz: number, y0: number?)
	local base = y0 or 0
	local length = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local count = math.max(1, math.round(length / 4))
	for i = 0, count do
		local t = i / count
		Kit.box(c, ax + (bx - ax) * t, base, az + (bz - az) * t, 0.5, 3.4, 0.5, PLANK_DARK, M.Wood)
	end
	for _, h in { 1.3, 2.6 } do
		Kit.ghost(Kit.beam(c, Vector3.new(ax, base + h, az), Vector3.new(bx, base + h, bz), 0.35, PLANK, M.Wood))
	end
end

-- A palm tree: leaning trunk of stacked tilted segments and a crown of fronds.
function Props.palm(c: Kit.Ctx, x: number, z: number, height: number, leanYaw: number)
	local rng = Kit.rng
	local lean = rng:NextNumber(0.06, 0.12)
	local segments = 4
	local dx, dz = math.sin(math.rad(leanYaw)), math.cos(math.rad(leanYaw))
	local px, py, pz = x, 0, z
	local trunkColor = Color3.fromRGB(150, 108, 70)
	for i = 1, segments do
		local len = height / segments
		local nx, nz = px + dx * lean * len * i, pz + dz * lean * len * i
		local a = Vector3.new(px, py, pz)
		local b = Vector3.new(nx, py + len, nz)
		local seg = Kit.beam(c, a, b, 1.6 - i * 0.2, trunkColor, M.Wood)
		if i > 1 then
			seg.CanCollide = false
		end
		px, py, pz = nx, py + len, nz
	end
	Kit.ghost(Kit.ball(c, px, py, pz, 2.2, Color3.fromRGB(110, 80, 50), M.Wood))
	local leaf = Color3.fromRGB(88, 160, 80)
	local leafLight = Color3.fromRGB(122, 180, 90)
	for i = 0, 5 do
		local ang = i * 60 + rng:NextNumber(-10, 10)
		local ox, oz = math.sin(math.rad(ang)), math.cos(math.rad(ang))
		local tip = Vector3.new(px + ox * 8, py - 3.2, pz + oz * 8)
		local mid = Vector3.new(px + ox * 4, py + 1, pz + oz * 4)
		local colour = if i % 2 == 0 then leaf else leafLight
		Kit.ghost(Kit.beam(c, Vector3.new(px, py + 0.4, pz), mid, 0.8, colour, M.Fabric))
		Kit.ghost(Kit.beam(c, mid, tip, 0.8, colour, M.Fabric))
	end
	-- Coconuts.
	for _ = 1, 2 do
		Kit.ghost(
			Kit.ball(
				c,
				px + rng:NextNumber(-1, 1),
				py - 1.4,
				pz + rng:NextNumber(-1, 1),
				1,
				Color3.fromRGB(90, 66, 44),
				M.Wood
			)
		)
	end
end

return Props
