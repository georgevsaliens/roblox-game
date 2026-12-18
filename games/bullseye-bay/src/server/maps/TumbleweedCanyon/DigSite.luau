--!strict
-- The fossil dig site, south of the town: x -44..52, z 116..172. A giant mounted
-- dinosaur skeleton lies along z = 142 with its skull at x -31 and its tail
-- reaching x 46, surrounded by dig squares with string lines, two tents, a sieve
-- and a small scaffold (reached by a ladder). Targets: Epic on the skull, one
-- among the ribs, one on the scaffold, one by the tents.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

local DigSite = {}

local BONE = Color3.fromRGB(240, 230, 200)
local BONE_DARK = Color3.fromRGB(222, 208, 172)
local DIRT = Color3.fromRGB(150, 108, 74)
local SPINE_Z = 142

local function skeleton(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Skeleton", parent), 0, SPINE_Z)
	-- Display platform of pale boards.
	Kit.box(c, 4, 0, 0, 84, 0.5, 15, Color3.fromRGB(214, 190, 150), M.Wood)
	-- Spine: vertebrae from the shoulders to the tail tip, sinking toward the end.
	for i = 0, 13 do
		Kit.slab(c, -16 + i * 3.6, 10, 0, 2.6, 2.6, 2.6, if i % 2 == 0 then BONE else BONE_DARK, M.SmoothPlastic)
	end
	for i = 0, 8 do
		local x = 35 + i * 1.6
		local size = 2.3 - i * 0.18
		Kit.ghost(
			Kit.slab(
				c,
				x,
				10 - i * 0.9,
				0,
				size + 0.3,
				size,
				size,
				if i % 2 == 0 then BONE else BONE_DARK,
				M.SmoothPlastic
			)
		)
	end
	-- Neck up to the skull.
	for i = 1, 5 do
		Kit.slab(c, -16 - i * 2.2, 10 + i * 0.7, 0, 2.2, 2.2, 2.2, BONE, M.SmoothPlastic)
	end
	-- Skull with a jaw, teeth and eye sockets, facing -x.
	Kit.slab(c, -31, 14.2, 0, 8, 4.6, 4.8, BONE, M.SmoothPlastic)
	Kit.slab(c, -32.5, 11.6, 0, 6.5, 1.2, 3.8, BONE_DARK, M.SmoothPlastic)
	for i = 0, 5 do
		for _, z in { -1.7, 1.7 } do
			Kit.ghost(Kit.slab(c, -34 + i * 1.1, 12.3, z, 0.5, 1, 0.5, C.white, M.SmoothPlastic))
		end
	end
	for _, z in { -2.5, 2.5 } do
		Kit.ghost(Kit.ball(c, -29.5, 15.2, z, 1.3, Color3.fromRGB(70, 56, 46), M.SmoothPlastic))
	end
	-- Ribs: eight arches either side, each four beams along a curve.
	for i = 0, 7 do
		local x = -11 + i * 2.9
		local scale = 1 - math.abs(i - 3) * 0.08
		for _, side in { -1, 1 } do
			local prevZ, prevY = 0, 10.4
			for step = 1, 4 do
				local a = math.rad(step * 21)
				local z = side * 5 * scale * math.sin(a) * 1.05
				local y = 10.4 - 7 * scale * (1 - math.cos(a)) * 1.3
				Kit.ghost(Kit.beam(c, Vector3.new(x, prevY, prevZ), Vector3.new(x, y, z), 0.9, BONE, M.SmoothPlastic))
				prevZ, prevY = z, y
			end
		end
	end
	-- Legs: thigh, shin and a three-toed foot, both sides; tiny arms near the front.
	for _, side in { -1, 1 } do
		local z = side * 3.4
		Kit.ghost(Kit.beam(c, Vector3.new(11, 10, side * 1.8), Vector3.new(13, 5.4, z), 2.0, BONE, M.SmoothPlastic))
		Kit.ghost(Kit.beam(c, Vector3.new(13, 5.4, z), Vector3.new(10, 0.6, z), 1.5, BONE_DARK, M.SmoothPlastic))
		for k = -1, 1 do
			Kit.ghost(Kit.box(c, 7, 0.5, z + k * 1.3, 4.4, 0.8, 0.8, BONE, M.SmoothPlastic))
		end
		Kit.ghost(
			Kit.beam(
				c,
				Vector3.new(-13, 8.4, side * 1.4),
				Vector3.new(-15.5, 5.6, side * 2.4),
				0.8,
				BONE,
				M.SmoothPlastic
			)
		)
	end
	-- Iron stands holding the spine up.
	for _, x in { -3, 20 } do
		Kit.box(c, x, 0.5, 0, 0.7, 8.6, 0.7, Props.IRON, M.Metal)
		Kit.ghost(Kit.box(c, x, 8.4, 0, 0.7, 0.7, 3, Props.IRON, M.Metal))
	end
	Kit.sign(c, 2, 4, 7.4, 8, 3, "MIND THE BONES", Color3.fromRGB(240, 226, 190), Color3.fromRGB(110, 60, 40))
	Kit.box(c, -2, 0.5, 7.4, 0.5, 2.6, 0.5, Props.PLANK_DARK, M.Wood)
	Kit.box(c, 6, 0.5, 7.4, 0.5, 2.6, 0.5, Props.PLANK_DARK, M.Wood)
	-- Targets: on the skull (Epic), and between the ribs.
	Kit.spotAt(c, spots, "Epic", -31, 16.6 + 2.3, 0, -31, 60, true, nil)
	Kit.spotAt(c, spots, "Common", 0.5, 4.8, 0, 0.5, 60, true, nil)
end

-- Dig squares: dark earth rectangles, corner stakes and string lines.
local function squares(parent: Instance)
	local c = Kit.ctx(Build.model("Dig squares", parent), 0, 0)
	local rng = Kit.rng
	for gx = 0, 4 do
		for gz = 0, 1 do
			local x = -36 + gx * 15
			local z = if gz == 0 then 124 else 160
			local w = rng:NextNumber(6, 9)
			local d = rng:NextNumber(5, 8)
			local pit = Kit.ghost(Kit.box(c, x, 0.02, z, w, 0.12, d, DIRT, M.Ground))
			pit.Name = "Dig square"
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					Kit.ghost(Kit.box(c, x + sx * w / 2, 0, z + sz * d / 2, 0.3, 2.2, 0.3, Props.PLANK_DARK, M.Wood))
				end
			end
			Kit.ghost(Kit.box(c, x, 1.6, z - d / 2, w, 0.1, 0.1, C.yellow, M.Fabric))
			Kit.ghost(Kit.box(c, x, 1.6, z + d / 2, w, 0.1, 0.1, C.yellow, M.Fabric))
			Kit.ghost(Kit.box(c, x - w / 2, 1.6, z, 0.1, 0.1, d, C.yellow, M.Fabric))
			Kit.ghost(Kit.box(c, x + w / 2, 1.6, z, 0.1, 0.1, d, C.yellow, M.Fabric))
			-- A spoil heap beside it.
			for _ = 1, 3 do
				local s = rng:NextNumber(1.4, 2.6)
				Kit.ghost(
					Kit.tilt(
						c,
						x + w / 2 + 2 + rng:NextNumber(-1, 1),
						s / 2 - 0.1,
						z + rng:NextNumber(-2, 2),
						s * 1.4,
						s,
						s * 1.2,
						0,
						rng:NextNumber(0, 90),
						0,
						DIRT,
						nil
					)
				)
			end
		end
	end
end

local function tent(parent: Instance, x: number, z: number, yaw: number, cloth: Color3)
	local c = Kit.ctx(parent, x, z, yaw)
	Kit.wedge(c, 0, 0, 0, 8, 6, 5, 0, cloth, M.Fabric)
	Kit.wedge(c, 0, 0, 0, 8, 6, 5, 180, cloth, M.Fabric)
	Kit.box(c, 0, 0, 0, 8, 0.3, 5, Color3.fromRGB(190, 150, 100), M.Wood)
	Kit.ghost(Kit.box(c, 0, 0, 0, 0.4, 6.4, 0.4, Props.PLANK_DARK, M.Wood))
	Props.crate(c, 6, 0, 2.2)
	Props.barrel(c, 6, 3)
end

local function camp(parent: Instance, spots: { Build.Spot })
	local c = Kit.ctx(Build.model("Dig camp", parent), 0, 0)
	tent(c.parent, -42, 142, 90, Color3.fromRGB(240, 226, 190))
	tent(c.parent, 44, 118, 160, Color3.fromRGB(226, 160, 120))
	-- A sieve on legs and a wheelbarrow.
	local sieve = Kit.ctx(c.parent, -12, 168, 0)
	for _, sx in { -2, 2 } do
		for _, sz in { -1.5, 1.5 } do
			Kit.box(sieve, sx, 0, sz, 0.4, 3.4, 0.4, Props.PLANK_DARK, M.Wood)
		end
	end
	Kit.box(sieve, 0, 3.4, 0, 5, 0.3, 3.4, Props.PLANK, M.Wood)
	for i = 0, 8 do
		Kit.ghost(Kit.box(sieve, -2 + i * 0.5, 3.7, 0, 0.1, 0.4, 3.2, Props.IRON, M.Metal))
	end
	local barrow = Kit.ctx(c.parent, -16, 118, 30)
	Kit.box(barrow, 0, 1.2, 0, 2.4, 1.4, 3.4, Props.PLANK, M.Wood)
	Kit.ghost(Kit.cylX(barrow, 0, 1, 2.4, 0.4, 2, Props.PLANK_DARK, M.Wood))
	Kit.ghost(Kit.box(barrow, 0, 0, -2.3, 0.3, 1.2, 0.3, Props.PLANK_DARK, M.Wood))
	-- Scaffold: four posts, a deck, a ladder; a Common on top.
	local sc = Kit.ctx(Build.model("Scaffold", c.parent), 36, 150, 0)
	for _, sx in { -4, 4 } do
		for _, sz in { -4, 4 } do
			Kit.box(sc, sx, 0, sz, 0.8, 9, 0.8, Props.PLANK_DARK, M.Wood)
		end
	end
	Kit.box(sc, 0, 9, 0, 10, 0.6, 10, Props.PLANK, M.Wood)
	for _, a in { { 4.8, 0, 0.4, 10 }, { 0, -4.8, 10, 0.4 }, { 0, 4.8, 10, 0.4 } } do
		Kit.ghost(Kit.box(sc, a[1], 9.6, a[2], a[3], 1.2, a[4], Props.PLANK_DARK, M.Wood))
	end
	for _, y in { 3, 6 } do
		Kit.ghost(Kit.beam(sc, Vector3.new(-4, y, -4), Vector3.new(4, y + 3, -4), 0.4, Props.PLANK, M.Wood))
	end
	Kit.truss(sc, -6.4, 0, 0, 9.8)
	Kit.spotAt(sc, spots, "Common", 1, 9.6 + 3.1, 1, 1, -60, true, nil)
	-- By the tents.
	Kit.spot(spots, "Common", -28, 4.6, 168, 0, 168, true, nil)
end

function DigSite.build(parent: Model): { Build.Spot }
	local area = Build.model("Dig site", parent)
	local spots: { Build.Spot } = {}
	skeleton(area, spots)
	squares(area)
	camp(area, spots)
	return spots
end

return DigSite
