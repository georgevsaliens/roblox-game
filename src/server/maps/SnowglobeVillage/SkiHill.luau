--!strict
-- The ski hill, west. Footprint: x -196..-90, z -62..100.
--
-- A wide ramp of snow (a wedge) climbs from the flat at x -105 to a plateau at
-- x -170 that is 38 studs up; you can walk all the way up. A chairlift runs beside
-- it (two cables, chairs, four pylons, a shelter at each end), slalom gates dot
-- the slope, and a warm lodge you can walk into stands on the plateau. A ski jump
-- (a long ramp to a deck 24 up) lies to the south. The bottom has an arch, sleds
-- and a snowman.

local Build = require(script.Parent.Parent.Build)
local Cottages = require(script.Parent.Cottages)
local Kit = require(script.Parent.Kit)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local SkiHill = {}

local FOOT_X = -105 -- where the slope starts (height 0)
local TOP_X = -170 -- where the plateau starts
local TOP_H = 38
local HALF_W = 45 -- the hill is 90 wide, z -45..45

-- Height of the snow slope at x.
local function slope(x: number): number
	if x >= FOOT_X then
		return 0
	elseif x <= TOP_X then
		return TOP_H
	end
	return TOP_H * (FOOT_X - x) / (FOOT_X - TOP_X)
end

local function hill(parent: Instance)
	local run = FOOT_X - TOP_X
	local centre = V((FOOT_X + TOP_X) / 2, TOP_H / 2, 0)
	local ramp = Build.wedge(parent, CFrame.lookAt(centre, centre + V(1, 0, 0)), V(HALF_W * 2, TOP_H, run), Kit.SNOW)
	ramp.Name = "HillSlope"
	local plateau = Build.block(parent, CFrame.new(-183, TOP_H / 2, 0), V(26, TOP_H, HALF_W * 2), Kit.SNOW)
	plateau.Name = "HillPlateau"
	-- Rocky flanks on both sides, a few boulders and pines.
	for i, x in { -112, -128, -144, -160, -178, -190 } do
		for _, side in { -1, 1 } do
			local size = 5 + (i % 3) * 1.5
			Kit.rock(parent, x, side * (HALF_W + 1.8), size, i * 37 * side)
		end
	end
	for x = -108, -192, -14 do
		for _, side in { -1, 1 } do
			Kit.pineLite(parent, x - side * 3, side * (HALF_W + 9 + (x % 3)), 1.0 + (-x % 5) * 0.06)
		end
	end
	-- Ski tracks down the slope.
	for _, z in { -8, 6, 24 } do
		for _, dz in { -0.6, 0.6 } do
			local a = V(-168, slope(-168) + 0.08, z + dz)
			local b = V(-106, slope(-106) + 0.08, z + dz)
			local mid = (a + b) / 2
			local track = Build.block(parent, CFrame.lookAt(mid, b), V(0.3, 0.05, (b - a).Magnitude), Kit.SNOW_SHADE)
			track.CanCollide = false
			track.CanQuery = false
		end
	end
	-- Slalom gates.
	local k = 0
	for x = -113, -166, -9 do
		k += 1
		local z = if k % 2 == 0 then 14 else -12
		for _, dz in { -3, 3 } do
			local color = if k % 2 == 0 then C.red else C.blue
			local base = slope(x) - 0.2
			local c = Kit.ctx(parent, x, z + dz)
			Kit.ghost(Kit.cyl(c, 0, base, 0, 5.6, 0.5, color))
			Kit.ghost(Kit.box(c, 0, base + 3.8, 0.7, 0.1, 1.6, 1.4, color, M.Fabric))
		end
	end
end

-- A cable between two points (never blocks anyone).
local function cable(parent: Instance, a: Vector3, b: Vector3)
	local part = Build.block(parent, CFrame.lookAt((a + b) / 2, b), V(0.3, 0.3, (b - a).Magnitude), C.black)
	part.CanCollide = false
	part.CastShadow = false
end

local function chair(parent: Instance, p: Vector3)
	local c = Kit.ctx(parent, p.X, p.Z)
	local y = p.Y
	Kit.ghost(Kit.box(c, 0, y - 4.4, 0, 0.2, 4.2, 0.2, C.black))
	Kit.ghost(Kit.box(c, 0, y - 4.6, 0, 2.6, 0.3, 2.2, C.red, M.Wood))
	Kit.ghost(Kit.box(c, -1.1, y - 4.6, 0, 0.3, 1.6, 2.2, C.red, M.Wood))
end

-- A little open shelter: four posts, a flat snowy roof, a bench.
local function shelter(parent: Instance, x: number, y: number, z: number)
	local c = Kit.ctx(parent, x, z)
	for _, sx in { -4, 4 } do
		for _, sz in { -4, 4 } do
			Kit.cyl(c, sx, y, sz, 8, 0.8, C.woodDark, M.Wood)
		end
	end
	Kit.box(c, 0, y + 8, 0, 10.4, 0.8, 10.4, C.woodLight, M.WoodPlanks)
	Kit.ghost(Kit.box(c, 0, y + 8.8, 0, 10.8, 0.6, 10.8, Kit.SNOW))
	Kit.bulb(c, 0, y + 7.0, 0, 0.9, true)
	Kit.box(c, 3.2, y, 3.3, 0.3, 1.8, 0.5, C.black)
end

local function chairlift(parent: Instance, spots: { Build.Spot })
	local area = Build.model("Chairlift", parent)
	local poles = { -112, -132, -152, -170 }
	local function top(x: number): number
		return slope(x) + 13
	end
	local up = { V(-100, 13, -28) }
	local down = { V(-100, 13, -34) }
	for _, x in poles do
		table.insert(up, V(x, top(x), -28))
		table.insert(down, V(x, top(x), -34))
		local c = Kit.ctx(area, x, -31)
		local g = slope(x)
		Kit.cyl(c, 0, g - 0.6, 0, 14.6, 1.0, C.black)
		Kit.box(c, 0, g + 12.2, 0, 0.7, 0.7, 9, C.black)
		Kit.ghost(Kit.cyl(c, 0, g + 12.9, -3, 0.7, 1.5, C.stoneDark))
		Kit.ghost(Kit.cyl(c, 0, g + 12.9, 3, 0.7, 1.5, C.stoneDark))
	end
	table.insert(up, V(-176, TOP_H + 13, -28))
	table.insert(down, V(-176, TOP_H + 13, -34))
	for i = 1, #up - 1 do
		cable(area, up[i], up[i + 1])
		cable(area, down[i], down[i + 1])
	end
	-- Chairs along both cables, every ~14 studs.
	for i = 1, #up - 1 do
		local a, b = up[i], up[i + 1]
		local n = math.floor((b - a).Magnitude / 14)
		for j = 0, n do
			chair(area, a:Lerp(b, j / math.max(n, 1) * 0.9 + 0.05))
		end
		a, b = down[i], down[i + 1]
		for j = 0, n do
			chair(area, a:Lerp(b, (j + 0.5) / (n + 1)))
		end
	end
	shelter(area, -98, 0, -31)
	shelter(area, -175, TOP_H, -31)
	-- Top station target, standing inside the shelter.
	Kit.spot(spots, "Common", -177.5, TOP_H + 3.6, -31, -150, -31, true)
end

local function lodge(parent: Instance, spots: { Build.Spot })
	local frame = Cottages.cottage(parent, -186, 0, -150, 0, {
		name = "SkiLodge",
		w = 24,
		d = 16,
		rise = 5,
		wall = Color3.fromRGB(176, 124, 86),
		roof = Color3.fromRGB(60, 88, 130),
		trim = Color3.fromRGB(250, 246, 238),
		enter = true,
		base = TOP_H,
		chimney = 7,
		deco = "woodpile",
	})
	Kit.spotLocal(spots, frame, "Common", 0, 5.5, 6.2)
	-- An Epic hovers over the ridge.
	Kit.spotLocal(spots, frame, "Epic", 0, 21.0, 0, nil, Kit.bob(2, 3.3))
end

local function skiJump(parent: Instance, spots: { Build.Spot })
	local area = Build.model("SkiJump", parent)
	local centre = V(-145, 12, 75)
	Build.wedge(area, CFrame.lookAt(centre, centre + V(1, 0, 0)), V(14, 24, 50), Kit.SNOW)
	Build.block(area, CFrame.new(-176, 12, 75), V(12, 24, 14), Kit.SNOW)
	local c = Kit.ctx(area, -176, 75)
	-- Deck rails and a start gate.
	Kit.box(c, -5.8, 24, 0, 0.4, 3, 14, C.woodLight, M.Wood)
	for _, sz in { -6.8, 6.8 } do
		Kit.box(c, 0, 24, sz, 12, 3, 0.4, C.woodLight, M.Wood)
	end
	for _, sz in { -6.4, 6.4 } do
		Kit.cyl(c, 4.8, 24, sz, 7, 0.6, C.red, M.Wood)
	end
	Kit.box(c, 4.8, 30.6, 0, 0.6, 0.8, 13.6, C.red, M.Wood)
	Kit.bulb(c, 0, 29, 5.8, 0.9, true)
	-- Rails up both sides of the in-run.
	for _, sz in { -7.2, 7.2 } do
		for x = -168, -124, 8 do
			local h = 24 * (-120 - x) / 50
			Kit.ghost(Kit.box(Kit.ctx(area, x, 75 + sz), 0, h, 0, 0.4, 2.6, 0.4, C.woodDark, M.Wood))
		end
	end
	Kit.spot(spots, "Epic", -178, 27.4, 75, -150, 75, true)
	Kit.spot(spots, "Rare", -108, 6.5, 75, -140, 75, nil, Kit.slide(5, 4.4))
	for _, sz in { 62 } do
		Kit.drift(area, -126, sz, 12, 6, 9)
	end
end

local function base(parent: Instance, spots: { Build.Spot })
	local area = Build.model("SkiBase", parent)
	-- Welcome arch over the foot of the slope.
	local arch = Kit.face(area, -101, 0, 0, 0)
	for _, sx in { -14, 14 } do
		Kit.cyl(arch, sx, 0, 0, 14, 1.4, C.woodDark, M.Wood)
		Kit.ghost(Kit.cyl(arch, sx, 14, 0, 0.5, 2.0, Kit.SNOW))
	end
	Kit.box(arch, 0, 12, 0, 30, 0.6, 1.0, C.woodDark, M.Wood)
	Kit.sign(arch, 0, 12.6, -0.3, 22, 2.8, "SKI HILL", C.red, C.white)
	-- Sleds, a snowman and a bench at the bottom.
	for i = 0, 3 do
		Kit.sled(area, -92 + (i % 2) * 3.5, 22 + i * 3.4, 80 - i * 25, Kit.PALETTE[i + 1])
	end
	Kit.snowman(area, -94, -14, 0, -14, 1.3, C.red)
	Kit.bench(area, -90, 36, -105, 36)
	Kit.lamp(area, -92, 12)
	Kit.lamp(area, -92, -12)
	-- Targets on the slope (they stand on posts) and behind the ski jump.
	local function onSlope(x: number, z: number)
		Kit.spot(spots, "Common", x, slope(x) + 3.6, z, 0, z, true)
	end
	onSlope(-125, -16)
	onSlope(-148, 22)
	Kit.spot(spots, "Rare", -140, slope(-140) + 5, 0, 0, 0, nil, Kit.slide(5, 4))
	Kit.spot(spots, "Common", -125, 3.5, 92, -125, 40, true)
end

function SkiHill.build(parent: Instance, spots: { Build.Spot }, _pads: { Vector3 })
	local area = Build.model("SkiHill", parent)
	hill(area)
	chairlift(area, spots)
	lodge(area, spots)
	skiJump(area, spots)
	base(area, spots)
end

return SkiHill
