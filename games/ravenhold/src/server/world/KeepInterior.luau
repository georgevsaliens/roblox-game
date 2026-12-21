--!strict
-- First floor of the great tower. The clasping turrets leave a 30 by 18
-- hall at Y 11, with a deep window recess in the middle of each end wall.
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.PropsKit)
local Hall = {}
local v, at = Kit.v, CFrame.new
local T = Kit.muted
local oak, stone = Kit.tone.oak, Build.rgb(89, 85, 79)
local BRASS = Build.rgb(134, 107, 59)
local arms = Kit.heraldry.ravenhold

local function trusses(m: Model)
	for _, sign in { -1, 1 } do
		local z = 48.5 + sign * 8.5
		-- Keep the boarded slopes above the round heads of the high windows.
		Kit.slab(
			m,
			v(0, 34.45, z + sign * 0.5),
			v(0, 38.7, 48.5),
			Vector3.xAxis,
			30,
			0.38,
			T.planks,
			"planks",
			"Soffit"
		)
		Kit.block(m, at(0, 34.45, 48.5 + sign * 4.25), v(30, 0.6, 0.6), oak, "beam", "Purlin")
		Kit.block(m, at(0, 31, z), v(30, 0.8, 0.8), oak, "beam", "WallPlate")
	end
	Kit.block(m, at(0, 38, 48.5), v(37, 1, 1), oak, "beam", "Ridge")
	for _, x in { -14, -7.5, 7.5, 14 } do
		Kit.block(m, at(x, 31, 48.5), v(0.9, 1, 18), oak, "beam", "Tie")
		Kit.block(m, at(x, 34.2, 48.5), v(0.85, 7.6, 0.85), oak, "beam", "KingPost")
		Kit.drum(m, at(x, 30.25, 48.5), 0.6, 0.65, T.gilt, "steel", "Boss")
		for _, sign in { -1, 1 } do
			local z = 48.5 + sign * 8.45
			-- The end truss sits on the east gallery wall without knee braces.
			if x ~= 14 then
				Kit.block(m, at(x, 27.9, z), v(1.2, 6.2, 1.1), stone, "dressed", "Respond")
				Kit.block(m, at(x, 24.6, z), v(1.65, 0.7, 1.5), stone, "dressed", "Corbel")
				Kit.rod(m, v(x, 26, z), v(x, 31, z - sign * 5), 0.65, oak, "beam")
			end
			Kit.rod(m, v(x, 31, z), v(x, 38, 48.5), 0.85, oak, "beam")
			Kit.rod(m, v(x, 31, 48.5), v(x, 34.5, z - sign * 4.2), 0.48, oak, "beam")
		end
	end
end

-- A wheel of beeswax lights suspended on four iron stays.
local function chandelier(m: Model)
	local hub = v(0, 26, 48.5)
	Kit.rod(m, hub, v(0, 38, 48.5), 0.13, T.iron, "iron", true)
	local function rim(i: number): Vector3
		local angle = i * math.pi / 4
		return v(3.1 * math.cos(angle), 21.5, 48.5 + 3.1 * math.sin(angle))
	end
	for i = 1, 8 do
		local p = rim(i)
		Kit.rod(m, p, rim(i + 1), 0.26, T.iron, "iron")
		if i % 2 == 0 then
			Kit.rod(m, p, hub, 0.09, T.iron, "iron", true)
		end
		Kit.drum(m, at(p), 0.18, 0.38, BRASS, "steel", "Cup")
		Kit.drum(m, at(p + v(0, 0.55, 0)), 1, 0.16, T.linen, "plaster", "Wax")
		local wick = Kit.glow(m, at(p + v(0, 1.26, 0)), v(0.15, 0.42, 0.15), Build.rgb(255, 204, 125), "Flame")
		if i % 4 == 0 then
			Build.light(wick, 13, 0.54, Build.rgb(255, 211, 158))
		end
	end
end

local function hearth(m: Model)
	Kit.block(m, at(0, 11.2, 55.5), v(10, 0.4, 4), T.flagstone, "flagstone", "Hearth")
	Kit.block(m, at(0, 14, 57.25), v(7, 5.4, 0.5), T.soot, "rubble", "Fireback")
	for _, s in { -1, 1 } do
		local x = s * 3.75
		Kit.block(m, at(x, 13.8, 56), v(1.25, 5, 3), stone, "dressed", "Jamb")
		Kit.drum(m, at(x, 13.7, 54.5), 4.6, 0.52, stone, "dressed", "Shaft")
		for _, y in { 11.65, 15.95 } do
			Kit.block(m, at(x, y, 54.5), v(1.45, 0.6, 1.5), stone, "dressed", "Capital")
		end
		Kit.rod(m, v(2 * s, 11.75, 54.4), v(2 * s, 11.75, 56.6), 0.25, T.iron, "iron")
		Kit.drum(m, at(2 * s, 12.1, 54.4), 1.45, 0.13, T.iron, "iron", "Andiron")
		Kit.ball(m, at(2 * s, 12.9, 54.4), 0.4, T.gilt, "steel", "Finial")
	end
	Kit.block(m, at(0, 16.7, 55.6), v(9.6, 1, 3.8), stone, "dressed", "Lintel")
	Kit.block(m, at(0, 17.35, 55.5), v(10, 0.35, 4), T.flagstone, "flagstone", "Mantel")
	Kit.block(m, at(0, 28, 56.2), v(7.8, 21, 2.6), T.plaster, "plaster", "ChimneyBreast")
	Kit.wedge(m, at(0, 19.5, 54.25), v(7.8, 4, 1.3), T.plaster, "plaster", "Hood")
	for i = -1, 1 do
		Kit.cylinder(
			m,
			at(0, 11.95, 55.6 + i * 0.53) * CFrame.Angles(0, i * 0.1, 0),
			v(5, 0.55, 0.55),
			T.soot,
			"bark",
			"Log"
		)
		local coal = Kit.glow(m, at(i * 1.55, 12.12, 55.5), v(1.4, 0.3, 0.75), Kit.emberColor, "Coal")
		Build.flame(coal, if i == 0 then 3.6 else 2.2, 12, 0.72)
	end
end

local function hanging(m: Model, top: CFrame)
	Kit.stick(m, top, v(-2.6, 0, 0), v(2.6, 0, 0), 0.22, T.gilt, "steel", true)
	Kit.block(m, top * at(0, -5, 0), v(4, 10, 0.12), arms.main, "wool", "Hanging")
	Kit.triangle(m, top * at(0, -10, 0) * CFrame.Angles(0, 0, math.pi), 4, 1.6, 0.12, arms.main, "wool")
	for _, s in { -1, 1 } do
		Kit.block(m, top * at(s * 1.8, -5, -0.08), v(0.2, 10, 0.05), arms.accent, "wool", "Braid")
	end
	local crest = top * at(0, -5, -0.1) * CFrame.Angles(0, 0, math.pi / 4)
	Kit.block(m, crest, v(1.9, 1.9, 0.08), arms.accent, "wool", "Lozenge")
	Kit.block(m, crest * at(0, 0, -0.05), v(1.1, 1.1, 0.08), arms.main, "wool", "Field")
end

local function gallery(m: Model)
	-- Rise 13.5 over 15 treads. Leave the front four studs of the
	-- gallery edge open for the landing.
	local run = 14 / 15
	for i = 1, 15 do
		Kit.block(m, at(-3 + (i - 0.5) * run, 10.85 + i * 0.9, 41.6), v(run, 0.3, 4.2), T.planks, "planks", "Tread")
	end
	for _, z in { 39.85, 43.35 } do
		Kit.slab(m, v(-3, 10.85, z), v(11, 24.35, z), Vector3.zAxis, 0.45, 0.65, oak, "beam", "Stringer")
	end
	Kit.block(m, at(13, 24, 48.5), v(4, 1, 18), T.planks, "planks", "Gallery")
	Kit.block(m, at(16.75, 24, 48.5), v(3.5, 1, 11), T.planks, "planks", "Lookout")
	Kit.rod(m, v(-3 + run / 2, 14.9, 43.55), v(11 - run / 2, 27.5, 43.55), 0.26, oak, "beam")
	for i = 1, 15, 2 do
		Kit.block(m, at(-3 + (i - 0.5) * run, 12.5 + i * 0.9, 43.55), v(0.26, 3.1, 0.26), oak, "beam", "Spindle")
	end
	for _, z in { 44, 53, 57 } do
		Kit.block(m, at(11.25, 17.25, z), v(0.6, 12.5, 0.6), oak, "beam", "Post")
	end
	for i = 0, 8 do
		Kit.block(m, at(11.25, 26, 44 + i * 1.625), v(0.26, 3, 0.26), oak, "beam", "Baluster")
	end
	Kit.block(m, at(11.25, 27.5, 50.5), v(0.44, 0.36, 13.5), oak, "beam", "Rail")
end

local function feast(m: Model, x: number)
	local function board(dx: number, y: number, z: number, w: number, h: number, d: number)
		Kit.block(m, at(x + dx, y, z), v(w, h, d), T.planks, "planks", "Trestle")
	end
	board(0, 13.65, 49, 3.6, 0.3, 8.5)
	board(0, 12, 49, 0.35, 0.5, 7.4)
	for _, s in { -1, 1 } do
		board(0, 12.25, 49 + s * 3.2, 2.8, 2.5, 0.4)
		board(s * 2.55, 12.4, 49, 1, 0.3, 8)
		for _, z in { 46, 52 } do
			board(s * 2.55, 11.65, z, 0.85, 1.3, 0.38)
		end
		for _, z in { 46, 49, 52 } do
			Kit.drum(m, at(x + s * 1.08, 13.86, z), 0.12, 0.58, T.linen, "plaster", "Trencher")
			Kit.drum(m, at(x + s * 1.1, 14.1, z + s * 0.88), 0.6, 0.23, BRASS, "steel", "Cup")
		end
	end
	Kit.block(m, at(x, 13.84, 49), v(0.88, 0.08, 8.55), Kit.dyes[1], "wool", "Runner")
	Kit.drum(m, at(x, 14, 49), 0.23, 0.37, BRASS, "steel", "Foot")
	Kit.drum(m, at(x, 14.54, 49), 0.9, 0.1, BRASS, "steel", "Stem")
	Kit.drum(m, at(x, 15, 49), 0.14, 0.35, BRASS, "steel", "DripPan")
	Kit.drum(m, at(x, 15.55, 49), 1, 0.18, T.linen, "plaster", "Wax")
	local flame = Build.ball(m, {
		name = "Wick",
		cframe = at(x, 16.26, 49),
		size = v(0.18, 0.42, 0.18),
		material = Enum.Material.Neon,
		color = Build.rgb(255, 204, 125),
		collide = false,
		decor = true,
	})
	Build.light(flame, 9, 0.68, Build.rgb(255, 200, 137))
	for _, z in { 47.5, 50.5 } do
		Kit.drum(m, at(x, 13.94, z), 0.12, 0.75, T.iron, "steel", "Salver")
		Kit.ball(m, at(x, 14.16, z), 0.85, Kit.dyes[2], "plaster", "Loaf")
	end
end

function Hall.build(keep: Model)
	local hall = Build.model("GreatHall", keep)
	gallery(hall)
	hearth(hall)
	feast(hall, -9)
	feast(hall, 6)
	local detail = Build.model("HallDecor", hall)
	trusses(detail)
	chandelier(detail)
	hanging(detail, at(0, 33.5, 54.6))
	hanging(detail, at(1, 30, 39.75) * CFrame.Angles(0, math.pi, 0))
	for _, z in { 41.5, 55.5 } do
		hanging(detail, at(-14.6, 29, z) * CFrame.Angles(0, -math.pi / 2, 0))
	end
	Kit.block(detail, at(-1, 11.04, 49), v(6, 0.08, 12), Kit.dyes[1], "wool", "Carpet")
	for _, x in { -3.65, 1.65 } do
		Kit.block(detail, at(x, 11.1, 49), v(0.16, 0.06, 12), arms.accent, "wool", "Braid")
	end
	Kit.settle(detail)
end

return Hall
