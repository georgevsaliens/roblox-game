--!strict
-- The roofless hill abbey. Follow the pilgrim road from the shrine at
-- the fork, through the nave to the bell stair, then look back at the siege.
local Valley = require(game:GetService("ReplicatedStorage").Shared.logic.Valley)
local Build = require(script.Parent.Build)
local Stone = require(script.Parent.CastleKit)
local Kit = require(script.Parent.OutsideKit)
local Ground = require(script.Parent.Ground)

local Abbey = {}
local v = Vector3.new
local stone = Stone.colors.stone
local cut = Stone.colors.light
local lead = Stone.colors.lead
local oak = Stone.colors.beam
local origin = v(0, Valley.ABBEY_Y + 0.25, Valley.ABBEY_Z)

local function pier(m: Model, at: Vector3, height: number)
	Stone.block(m, "Plinth", v(4, 1.8, 4), CFrame.new(at), "ashlar", Stone.colors.dark)
	Stone.block(m, "Pier", v(2.8, height, 2.8), CFrame.new(at + v(0, height / 2, 0)), "ashlar", stone)
	Stone.block(m, "Capital", v(3.65, 0.75, 3.65), CFrame.new(at + v(0, height, 0)), "dressed", cut)
end

local function nave(m: Model)
	-- An open arcade along each aisle, broken on the east side.
	Stone.block(m, "Nave", v(26, 1, 57), CFrame.new(origin - v(0, 0.5, 0)), "flagstone", Stone.colors.paving)
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			local at = origin + v(12 * s, 0, 28 - i * 14)
			pier(m, at, if s == 1 and i == 2 then 4 else 14)
			if i == 4 then
				break
			end
			local broken = s == 1 and (i == 1 or i == 2)
			if not broken then
				local arch = CFrame.new(at + v(0, 14, -7)) * CFrame.Angles(0, math.pi / 2, 0)
				Stone.pointedArch(m, arch, 5.6, 8.5, 8.5, 1.5, 6, -1.35, 1.35)
				Stone.block(m, "Clerestory", v(2.6, 2.4, 14), CFrame.new(at + v(0, 23.9, -7)), "ashlar", stone)
				Stone.block(m, "Drip", v(3, 0.45, 14), CFrame.new(at + v(0, 25.2, -7)), "dressed", cut)
			end
		end
	end
	-- The east window survived the roof. Its mullions support a stone
	-- wheel with a small open hub and eight lobes between its radial bars.
	local endWall = origin + v(0, 0, -28)
	Stone.block(m, "Chancel", v(22, 7, 2.8), CFrame.new(endWall + v(0, 3.5, 0)), "ashlar", stone)
	for _, s in { -1, 1 } do
		pier(m, endWall + v(s * 10, 0, 0), 25)
		for _, x in { 3, 6 } do
			Stone.block(m, "Mullion", v(0.5, 9, 1), CFrame.new(endWall + v(x * s, 11.5, 0)), "dressed", cut)
		end
		Stone.rod(m, "Gable", endWall + v(s * 13, 24, 0), endWall + v(0, 36, 0), 2.2, "ashlar", stone)
	end
	Stone.block(m, "Transom", v(18, 1, 2), CFrame.new(endWall + v(0, 16, 0)), "dressed", cut)
	local centre = CFrame.new(endWall + v(0, 23.6, 0))
	Stone.roundArch(m, centre, 6.5, 0.95, 0, 2 * math.pi, 22, -0.95, 0.95)
	Stone.roundArch(m, centre, 1.25, 0.5, 0, 2 * math.pi, 10, -0.55, 0.55)
	for i = 1, 8 do
		local lobe = centre * CFrame.Angles(0, 0, (i - 0.5) * math.pi / 4) * CFrame.new(0, 4.58, 0)
		Stone.roundArch(m, lobe, 1.52, 0.38, 0, 2 * math.pi, 12, -0.45, 0.45)
		Stone.block(
			m,
			"Ray",
			v(0.42, 5.2, 0.74),
			centre * CFrame.Angles(0, 0, i * math.pi / 4) * CFrame.new(0, 4.05, 0),
			"dressed",
			cut,
			"trim"
		)
	end
	for i = 1, 3 do
		Stone.block(
			m,
			"Dais",
			v(20 - i * 2, 0.52, 10 - i),
			CFrame.new(endWall + v(0, i * 0.5 - 0.25, 6 - i * 0.5)),
			"flagstone",
			Stone.colors.paving
		)
	end
	Stone.block(m, "Altar", v(7, 2.8, 2.3), CFrame.new(endWall + v(0, 2.9, 5)), "ashlar", stone)
	Stone.block(m, "Slab", v(8, 0.45, 3), CFrame.new(endWall + v(0, 4.5, 5)), "dressed", cut)
	for _, s in { -1, 1 } do
		Kit.lantern(m, CFrame.new(endWall + v(s * 3, 5.3, 5)), 14)
		for i = 0, 2 do
			local cf = CFrame.new(origin + v(s * 6.8, 0, 10 * i - 11))
				* CFrame.Angles(0, if s == 1 then i * 0.18 else 0, 0)
			Kit.block(m, "planks", v(6, 0.35, 1.6), cf * CFrame.new(0, 1.6, 0), oak)
			for _, x in { -2.3, 2.3 } do
				Kit.block(m, "beam", v(0.4, 1.55, 1.4), cf * CFrame.new(x, 0.74, 0), oak)
			end
		end
	end
end

local function belfry(m: Model)
	local at = origin + v(-22, 0, 20)
	Stone.block(m, "BellTower", v(15, 18, 15), CFrame.new(at + v(0, 8, 0)), "ashlar", stone)
	Stone.block(m, "Landing", v(16.5, 1, 16.5), CFrame.new(at + v(0, 17.5, 0)), "flagstone", Stone.colors.paving)
	-- Enter from the broken north cloister and rise toward the river.
	for i = 1, 30 do
		Stone.block(
			m,
			"Stair",
			v(7, i * 0.6 + 0.5, 1.01),
			CFrame.new(at + v(0, i * 0.3 - 0.25, i - 38)),
			"ashlar",
			stone
		)
	end
	for _, x in { -3.65, 3.65 } do
		Stone.rod(m, "StairRail", at + v(x, 2, -38), at + v(x, 20, -8), 0.4, "beam", oak)
		for i = 0, 5 do
			Stone.rod(
				m,
				"Upright",
				at + v(x, 3.6 * i - 0.5, 6 * i - 38),
				at + v(x, 3.6 * i + 2, 6 * i - 38),
				0.42,
				"beam",
				oak
			)
		end
	end
	for _, x in { -6, 6 } do
		for _, z in { -6, 6 } do
			pier(m, at + v(x, 18, z), 15)
		end
	end
	for i = 1, 4 do
		local face = CFrame.new(at) * CFrame.Angles(0, i * math.pi / 2, 0)
		Stone.pointedArch(m, face * CFrame.new(0, 33, -6), 4.6, 7, 7, 1.4, 5, -1.3, 1.3)
		if i ~= 4 then
			Stone.block(m, "Breastwork", v(10, 2.4, 1.1), face * CFrame.new(0, 19.2, -6.8), "ashlar", stone)
		end
	end
	Stone.block(m, "Cornice", v(16, 1.8, 16), CFrame.new(at + v(0, 40.5, 0)), "ashlar", stone)
	Stone.block(m, "Eaves", v(17, 0.7, 17), CFrame.new(at + v(0, 41.5, 0)), "beam", oak)
	Stone.cone(m, at + v(0, 41.8, 0), 12.1, 27, 4, "slateRoof", Stone.colors.slate)
	Stone.column(m, "Finial", at.X, at.Z, at.Y + 67, at.Y + 73, 0.24, "iron", lead, "trim")
	Stone.block(m, "Yoke", v(14, 0.85, 1), CFrame.new(at + v(0, 32, 0)), "beam", oak)
	for i, r in { 1.25, 1.65, 1.8, 2.2, 2.7 } do
		Stone.column(
			m,
			"Bell",
			at.X,
			at.Z,
			at.Y + 31.7 - i,
			at.Y + 32.8 - i,
			r,
			Enum.Material.Metal,
			Build.rgb(94, 88, 58),
			"trim"
		)
	end
	Stone.column(m, "Clapper", at.X, at.Z, at.Y + 25.9, at.Y + 27, 0.38, "iron", lead, "trim")
end

function Abbey.build(map: Folder)
	local m = Build.model("High Abbey", map)
	nave(m)
	belfry(m)
	for i = 0, 6 do
		local z = -222 - i * 14
		local x = Valley.trailX(z) + (if i % 2 == 0 then 7 else -7)
		local cf = CFrame.new(x, Ground.heightAt(x, z), z)
		Kit.block(m, "ashlar", v(1.7, 4, 1.7), cf * CFrame.new(0, 1, 0), stone)
		Kit.block(m, "dressed", v(2, 0.45, 2), cf * CFrame.new(0, 3.2, 0), cut)
		Kit.lantern(m, cf * CFrame.new(0, 4, 0), 13)
	end
	for i = 1, 14 do
		local x = if i <= 8 then 16 + (i % 3) * 2 else -15
		local z = Valley.ABBEY_Z + math.sin(i * 8) * 19
		Kit.rock(m, x, z, 1 + i % 4, i, false)
		Kit.asset("Bush", m, CFrame.new(x + 1, Valley.ABBEY_Y - 0.3, z + 1), 2 + i % 3, false)
	end
end
return Abbey
