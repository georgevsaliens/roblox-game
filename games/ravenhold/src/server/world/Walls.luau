--!strict
-- The curtain wall: four ashlar walls WALL_THICKNESS deep, paved with
-- flagstones on top at WALKWAY_Y, and a corbelled parapet with merlons on the
-- outer edge only (the inner edge is open). The outer faces get a battered
-- plinth, a damp band, uneven stones, putlog holes, a string course, moss,
-- repairs, two siege scars, rain spouts, buttresses and timber hoardings; the
-- inner faces a coping, damp and ivy. Torches light the wall walk. Four round
-- corner towers, which the walkway passes through, have machicolated tops and
-- slate cones. Then the two stairs up from the courtyard.
-- The doorways for the main gate and the sally port are left open here; the
-- Gates module dresses them. All gameplay geometry (walkway, parapet line,
-- ladder gaps, stairs, doorways) stays where MapLayout puts it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.CastleKit)
local Props = require(script.Parent.Props)

local Walls = {}

local K = Kit.colors

local W = MapLayout.WALL
local T = MapLayout.WALL_THICKNESS
local TOP = MapLayout.WALKWAY_Y
local BASE_Y = -4 -- walls start below the ground so no gap shows
local PAVING = 0.4 -- the walkway's flagstones, the top of the wall

local PARAPET_DEPTH = 1.5 -- corbelled out beyond the outer face
local PARAPET_BOTTOM = TOP - 2.5
local PARAPET_TOP = TOP + 2.5
local STRING_Y = 16.6 -- bottom of the string course under the corbels
local PLINTH_TOP = 5
local TOWER_R = MapLayout.CORNER_TOWER_RADIUS
local TOWER_H = MapLayout.CORNER_TOWER_HEIGHT

local GATE_HALF = MapLayout.GATE_WIDTH / 2
local SALLY = MapLayout.SALLY_PORT_CENTER
local SALLY_HALF = MapLayout.SALLY_PORT_WIDTH / 2
local GATEHOUSE_HALF = 21 -- the gatehouse towers stand in front of x = -21..21
local LADDER_Z = MapLayout.LADDERS.west.top.z
local LADDER_GAP = 3 -- half the gap in the parapet at each ladder top

-- The faces of the curtain wall. "Walk" faces are the parapet's inner side,
-- facing the wall walk.
local NORTH_OUT: Kit.Face = { alongX = true, face = W.minZ, out = -1 }
local SOUTH_OUT: Kit.Face = { alongX = true, face = W.maxZ, out = 1 }
local WEST_OUT: Kit.Face = { alongX = false, face = W.minX, out = -1 }
local EAST_OUT: Kit.Face = { alongX = false, face = W.maxX, out = 1 }
local NORTH_IN: Kit.Face = { alongX = true, face = W.minZ + T, out = 1 }
local SOUTH_IN: Kit.Face = { alongX = true, face = W.maxZ - T, out = -1 }
local WEST_IN: Kit.Face = { alongX = false, face = W.minX + T, out = 1 }
local EAST_IN: Kit.Face = { alongX = false, face = W.maxX - T, out = -1 }
local NORTH_WALK: Kit.Face = { alongX = true, face = W.minZ, out = 1 }
local SOUTH_WALK: Kit.Face = { alongX = true, face = W.maxZ, out = -1 }
local WEST_WALK: Kit.Face = { alongX = false, face = W.minX, out = 1 }
local EAST_WALK: Kit.Face = { alongX = false, face = W.maxX, out = -1 }

-- Outer faces run between the corner towers.
local X0, X1 = W.minX + TOWER_R, W.maxX - TOWER_R
local Z0, Z1 = W.minZ + TOWER_R, W.maxZ - TOWER_R

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function rand(a: number, b: number): number
	return Build.random:NextNumber(a, b)
end

---------------------------------------------------------------------------
-- Wall bodies and walkway.

local LIFTS = { 6, 13 }

-- Solid ashlar between corners a and b, in panels of 14-22 studs over up to
-- three lifts, each a shade apart, so the wall reads as built in campaigns.
local function body(model: Model, a: Vector3, b: Vector3)
	local min, max = a:Min(b), a:Max(b)
	local alongX = max.X - min.X >= max.Z - min.Z
	local cuts = { min.Y }
	for _, y in LIFTS do
		if y > min.Y + 1 and y < max.Y - 1 then
			table.insert(cuts, y)
		end
	end
	table.insert(cuts, max.Y)
	for i = 1, #cuts - 1 do
		local y0, y1 = cuts[i], cuts[i + 1]
		Kit.pieces(if alongX then min.X else min.Z, if alongX then max.X else max.Z, 14, 22, function(p0, p1)
			local lo = if alongX then v(p0, y0, min.Z) else v(min.X, y0, p0)
			local hi = if alongX then v(p1, y1, max.Z) else v(max.X, y1, p1)
			Kit.box(model, "Wall", lo, hi, "ashlar", Build.vary(K.ashlar, 0.035))
		end)
	end
end

local function walls(model: Model)
	local z0, z1 = W.minZ, W.minZ + T
	local top = TOP - PAVING
	local holes = { { -GATE_HALF, GATE_HALF }, { SALLY.x - SALLY_HALF, SALLY.x + SALLY_HALF } }
	for _, span in Kit.spans(W.minX, W.maxX, holes) do
		body(model, v(span[1], BASE_Y, z0), v(span[2], top, z1))
	end
	-- The masonry over each doorway.
	body(model, v(-GATE_HALF, MapLayout.GATE_HEIGHT, z0), v(GATE_HALF, top, z1))
	body(model, v(SALLY.x - SALLY_HALF, MapLayout.SALLY_PORT_HEIGHT, z0), v(SALLY.x + SALLY_HALF, top, z1))
	-- South wall, then the side walls between the north and south walls.
	body(model, v(W.minX, BASE_Y, W.maxZ - T), v(W.maxX, top, W.maxZ))
	body(model, v(W.minX, BASE_Y, W.minZ + T), v(W.minX + T, top, W.maxZ - T))
	body(model, v(W.maxX - T, BASE_Y, W.minZ + T), v(W.maxX, top, W.maxZ - T))
end

-- Flagstones on the walkway, two rows to each wall with staggered joints.
local function walkway(model: Model)
	local y0, y1 = TOP - PAVING, TOP
	local function strip(a: Vector3, b: Vector3)
		local min, max = a:Min(b), a:Max(b)
		local alongX = max.X - min.X >= max.Z - min.Z
		local c0 = if alongX then min.Z else min.X
		local c1 = if alongX then max.Z else max.X
		local mid = (c0 + c1) / 2
		for _, row in { { c0, mid }, { mid, c1 } } do
			Kit.pieces(if alongX then min.X else min.Z, if alongX then max.X else max.Z, 6, 11, function(p0, p1)
				local lo = if alongX then v(p0, y0, row[1]) else v(row[1], y0, p0)
				local hi = if alongX then v(p1, y1, row[2]) else v(row[2], y1, p1)
				Kit.box(model, "Walkway", lo, hi, "flagstone", Build.vary(K.flagstone, 0.04))
			end)
		end
	end
	strip(v(W.minX, y0, W.minZ), v(W.maxX, y1, W.minZ + T))
	strip(v(W.minX, y0, W.maxZ - T), v(W.maxX, y1, W.maxZ))
	strip(v(W.minX, y0, W.minZ + T), v(W.minX + T, y1, W.maxZ - T))
	strip(v(W.maxX - T, y0, W.minZ + T), v(W.maxX, y1, W.maxZ - T))
end

---------------------------------------------------------------------------
-- Outer faces.

-- A battered (sloping) rubble plinth along the foot, with a course on top.
local function plinth(model: Model, f: Kit.Face, a0: number, a1: number)
	local depth, height = 2.4, PLINTH_TOP + 1
	Kit.pieces(a0, a1, 8, 13, function(p0, p1)
		local frame = Kit.frame(f, (p0 + p1) / 2, -1 + height / 2, depth / 2)
		Kit.wedge(model, "Plinth", v(p1 - p0, height, depth), frame, "rubble", Build.vary(K.rubble, 0.05))
		Kit.slab(
			model,
			f,
			"PlinthCourse",
			p0,
			p1,
			PLINTH_TOP,
			PLINTH_TOP + 0.45,
			-0.1,
			0.32,
			"ashlar",
			Build.vary(K.paleAshlar, 0.04),
			"trim"
		)
	end)
end

-- A darker damp band rising from y0, its top edge ragged.
local function damp(model: Model, f: Kit.Face, a0: number, a1: number, y0: number)
	Kit.pieces(a0, a1, 6, 12, function(p0, p1)
		local top = y0 + rand(1.4, 2.4)
		Kit.slab(model, f, "Damp", p0, p1, y0, top, 0, 0.05, "ashlar", Build.vary(K.damp, 0.05), "decor")
		Kit.slab(
			model,
			f,
			"Damp",
			p0,
			p1,
			top,
			top + rand(0.8, 1.6),
			0,
			0.04,
			"ashlar",
			Build.vary(K.dampLight, 0.04),
			"decor"
		)
	end)
end

-- A moulded string course: a broad band over a narrower fillet.
local function stringCourse(model: Model, f: Kit.Face, a0: number, a1: number, y: number)
	Kit.pieces(a0, a1, 5, 9, function(p0, p1)
		local color = Build.vary(K.paleAshlar, 0.04)
		Kit.slab(model, f, "StringCourse", p0, p1, y + 0.3, y + 0.8, -0.1, 0.38, "ashlar", color, "trim")
		Kit.slab(model, f, "StringCourse", p0, p1, y, y + 0.3, -0.1, 0.22, "ashlar", color, "trim")
	end)
end

-- Uneven masonry: a wavering levelling course and stones standing a little proud.
local function stones(model: Model, f: Kit.Face, a0: number, a1: number, y0: number, y1: number)
	if a1 - a0 < 4 then
		return
	end
	local line = rand(10.5, 11.5)
	Kit.pieces(a0, a1, 7, 14, function(p0, p1)
		local y = line + rand(-0.25, 0.25)
		Kit.slab(model, f, "Course", p0, p1, y, y + 0.22, 0, 0.07, "ashlar", Build.vary(K.paleAshlar, 0.03), "decor")
	end)
	for _ = 1, math.floor((a1 - a0) / 3.5) do
		local along = rand(a0 + 1.5, a1 - 1.5)
		local y = rand(y0, y1)
		local w = rand(1.6, 2.6)
		Kit.slab(
			model,
			f,
			"Stone",
			along - w / 2,
			along + w / 2,
			y,
			y + rand(0.85, 1.15),
			0,
			rand(0.1, 0.2),
			"ashlar",
			Build.vary(K.ashlar, 0.08),
			"decor"
		)
	end
end

-- Putlog holes left by the builders' scaffolding, in two rows.
local function putlogs(model: Model, f: Kit.Face, a0: number, a1: number)
	for _, y in { 8.2, 14.4 } do
		local along = a0 + rand(2, 5)
		while along < a1 - 1 do
			if Build.random:NextNumber() < 0.7 then
				Kit.slab(model, f, "Putlog", along - 0.3, along + 0.3, y, y + 0.6, 0, 0.09, nil, K.hole, "decor")
			end
			along += rand(5.5, 7)
		end
	end
end

-- Moss streaks hanging from the string course, and moss at the foot.
local function mossy(model: Model, f: Kit.Face, a0: number, a1: number, density: number)
	local along = a0 + rand(1, 6)
	while along < a1 - 1 do
		if Build.random:NextNumber() < density then
			Kit.streak(model, Kit.frame(f, along, STRING_Y - 0.02), rand(3, 7), rand(0.6, 1.3))
		end
		along += rand(4, 9)
	end
	Kit.pieces(a0, a1, 3, 8, function(p0, p1)
		if p1 - p0 > 1 and Build.random:NextNumber() < 0.6 then
			Kit.slab(
				model,
				f,
				"Moss",
				p0 + 0.3,
				p1 - 0.3,
				-0.2,
				0.35,
				2,
				rand(2.8, 3.6),
				Enum.Material.LeafyGrass,
				Build.vary(K.ivy, 0.15),
				"decor"
			)
		end
	end)
end

-- A patch of newer, paler stone set in later, some of it standing proud.
local function repair(model: Model, f: Kit.Face, along: number, y: number, w: number, h: number)
	Kit.slab(
		model,
		f,
		"Repair",
		along - w / 2,
		along + w / 2,
		y,
		y + h,
		0,
		0.1,
		"ashlar",
		Build.vary(K.paleAshlar, 0.03),
		"decor"
	)
	for _ = 1, 3 do
		local x = along + rand(-w / 2 + 0.8, w / 2 - 0.8)
		local yy = y + rand(0, h - 1)
		Kit.slab(
			model,
			f,
			"Repair",
			x - 0.8,
			x + 0.8,
			yy,
			yy + 1,
			0,
			0.17,
			"ashlar",
			Build.vary(K.paleAshlar, 0.05),
			"decor"
		)
	end
end

-- Where a siege engine knocked out the facing: the dark rubble core shows,
-- ringed by broken facing stones, with fallen stones on the ground below.
local function scar(model: Model, f: Kit.Face, along: number, y: number, w: number, h: number)
	for _ = 1, 4 do
		local x = along + rand(-w * 0.2, w * 0.2)
		local yy = y + rand(-h * 0.15, h * 0.15)
		local cw, ch = w * rand(0.45, 0.65), h * rand(0.5, 0.7)
		Kit.slab(
			model,
			f,
			"RubbleCore",
			x - cw / 2,
			x + cw / 2,
			yy - ch / 2,
			yy + ch / 2,
			0,
			rand(0.05, 0.09),
			"rubble",
			Build.vary(K.damp, 0.08),
			"decor"
		)
	end
	for i = 0, 9 do
		local angle = i * math.pi * 2 / 10 + rand(-0.15, 0.15)
		local frame = Kit.frame(f, along + math.cos(angle) * w / 2, y + math.sin(angle) * h / 2)
		local sw, sh = rand(1.4, 2.2), rand(0.8, 1.1)
		Kit.onFace(
			model,
			frame * CFrame.Angles(0, 0, rand(-0.2, 0.2)),
			"BrokenStone",
			-sw / 2,
			sw / 2,
			-sh / 2,
			sh / 2,
			-0.1,
			rand(0.22, 0.34),
			"ashlar",
			Build.vary(K.ashlar, 0.06),
			"decor"
		)
	end
	for _ = 1, 4 do
		local s = rand(0.6, 1.2)
		local at = Kit.point(f, along + rand(-w / 2, w / 2), s * 0.35, rand(2.8, 4.2))
		local cf = CFrame.new(at) * CFrame.Angles(rand(0, 1), rand(0, 3), rand(0, 1))
		Kit.block(model, "Rubble", v(s, s * 0.7, s * 0.9), cf, "rubble", Build.vary(K.rubble, 0.08), "decor")
	end
end

-- A stone rain spout through the parapet foot, with the streak it leaves.
local function spout(model: Model, f: Kit.Face, along: number)
	local pale = Build.vary(K.paleAshlar, 0.04)
	Kit.slab(
		model,
		f,
		"Spout",
		along - 0.4,
		along + 0.4,
		TOP - 0.45,
		TOP + 0.05,
		PARAPET_DEPTH - 0.2,
		PARAPET_DEPTH + 1.3,
		"ashlar",
		pale,
		"trim"
	)
	Kit.slab(
		model,
		f,
		"SpoutChannel",
		along - 0.18,
		along + 0.18,
		TOP + 0.05,
		TOP + 0.09,
		PARAPET_DEPTH + 0.1,
		PARAPET_DEPTH + 1.3,
		nil,
		K.hole,
		"decor"
	)
	Kit.slab(
		model,
		f,
		"Damp",
		along - 0.5,
		along + 0.5,
		PARAPET_BOTTOM + 0.2,
		TOP - 0.45,
		PARAPET_DEPTH,
		PARAPET_DEPTH + 0.05,
		"ashlar",
		K.damp,
		"decor"
	)
	Kit.streak(model, Kit.frame(f, along, STRING_Y - 0.02), rand(5, 9), 1.1)
end

-- A two-stage buttress with sloping set-offs, below the string course.
local function buttress(model: Model, f: Kit.Face, along: number)
	local color = Build.vary(K.ashlar, 0.035)
	Kit.slab(model, f, "Buttress", along - 1.8, along + 1.8, BASE_Y, 9, -0.2, 2.6, "ashlar", color)
	Kit.wedge(model, "ButtressSetOff", v(3.6, 1.2, 1), Kit.frame(f, along, 9.6, 2.1), "ashlar", color)
	Kit.slab(model, f, "Buttress", along - 1.6, along + 1.6, 9, 15.2, -0.2, 1.6, "ashlar", color)
	Kit.wedge(
		model,
		"ButtressCap",
		v(3.2, 1.2, 1.6),
		Kit.frame(f, along, 15.8, 0.8),
		"ashlar",
		Build.vary(K.paleAshlar, 0.04)
	)
end

-- A timber fighting gallery hung outside the battlement at walkway level:
-- joists through the parapet on braces from the wall, a plank floor, a boarded
-- front with loops, and a lean-to roof up over the merlons.
local function hoarding(model: Model, f: Kit.Face, a0: number, a1: number)
	local floor = TOP
	local front = PARAPET_DEPTH + 2.8
	local count = math.max(2, math.floor((a1 - a0) / 3))
	local step = (a1 - a0) / count
	for i = 0, count do
		local a = a0 + i * step
		local frame = Kit.frame(f, a, 0)
		local wood = Build.vary(K.darkOak, 0.06)
		Kit.onFace(
			model,
			frame,
			"HoardingJoist",
			-0.25,
			0.25,
			floor - 0.5,
			floor,
			PARAPET_DEPTH - 0.3,
			front + 0.2,
			"beam",
			wood,
			"trim"
		)
		Kit.rod(
			model,
			"HoardingBrace",
			Kit.point(f, a, 15, 0.1),
			Kit.point(f, a, floor - 0.45, front - 0.5),
			0.4,
			"beam",
			wood
		)
		Kit.onFace(
			model,
			frame,
			"HoardingPost",
			-0.22,
			0.22,
			floor + 0.3,
			floor + 5.2,
			front - 0.45,
			front,
			"beam",
			wood,
			"trim"
		)
	end
	for i = 0, count - 1 do
		for _, t in { 0.3, 0.7 } do
			local a = a0 + (i + t) * step
			Kit.slab(
				model,
				f,
				"HoardingLoop",
				a - 0.2,
				a + 0.2,
				floor + 1.6,
				floor + 3.2,
				front,
				front + 0.05,
				nil,
				K.hole,
				"decor"
			)
		end
	end
	Kit.slab(
		model,
		f,
		"HoardingFloor",
		a0,
		a1,
		floor,
		floor + 0.3,
		PARAPET_DEPTH,
		front + 0.15,
		"planks",
		Build.vary(K.darkOak, 0.05),
		"trim"
	)
	Kit.slab(
		model,
		f,
		"HoardingFront",
		a0,
		a1,
		floor + 0.3,
		floor + 4.9,
		front - 0.3,
		front,
		"planks",
		Build.vary(K.oak, 0.05),
		"trim"
	)
	for _, a in { a0, a1 - 0.3 } do
		Kit.slab(
			model,
			f,
			"HoardingEnd",
			a,
			a + 0.3,
			floor + 0.3,
			floor + 5.2,
			PARAPET_DEPTH,
			front,
			"planks",
			Build.vary(K.oak, 0.05),
			"trim"
		)
	end
	-- The roof rises from beyond the front (out 4.7, y 27.2) to over the
	-- merlons' inner edge (out 0.6, y 29.4), clearing the tallest merlon cap.
	local lowOut, lowY, highOut, highY = front + 0.4, floor + 5.2, 0.6, floor + 7.4
	local slope = math.atan2(highY - lowY, lowOut - highOut)
	local slant = math.sqrt((lowOut - highOut) ^ 2 + (highY - lowY) ^ 2) + 0.4
	local roof = Kit.frame(f, (a0 + a1) / 2, (lowY + highY) / 2, (lowOut + highOut) / 2) * CFrame.Angles(-slope, 0, 0)
	Kit.block(model, "HoardingRoof", v(a1 - a0 + 0.6, 0.3, slant), roof, "planks", Build.vary(K.darkOak, 0.05), "trim")
end

---------------------------------------------------------------------------
-- Parapets.

-- The breastwork corbelled out over the face, on stepped corbels, with a
-- battlement on top. A machicolated run (over the gate) has closer corbels
-- with murder slots between them.
local function parapet(model: Model, f: Kit.Face, a0: number, a1: number, moss: number, machicolated: boolean?)
	Kit.pieces(a0, a1, 6, 10, function(p0, p1)
		Kit.slab(
			model,
			f,
			"Parapet",
			p0,
			p1,
			PARAPET_BOTTOM,
			PARAPET_TOP,
			0,
			PARAPET_DEPTH,
			"ashlar",
			Build.vary(K.ashlar, 0.035)
		)
	end)
	if machicolated then
		local count = math.max(2, math.floor((a1 - a0) / 3))
		local step = (a1 - a0) / count
		for i = 0, count do
			Kit.corbel(model, Kit.frame(f, a0 + i * step, PARAPET_BOTTOM), PARAPET_DEPTH, 1.3)
		end
		for i = 0, count - 1 do
			local m = a0 + (i + 0.5) * step
			Kit.slab(
				model,
				f,
				"MurderSlot",
				m - step / 2 + 0.75,
				m + step / 2 - 0.75,
				PARAPET_BOTTOM - 0.08,
				PARAPET_BOTTOM,
				0.15,
				PARAPET_DEPTH - 0.3,
				nil,
				K.hole,
				"decor"
			)
		end
	else
		local along = a0 + 1.5
		while along < a1 - 1 do
			Kit.corbel(model, Kit.frame(f, along, PARAPET_BOTTOM), PARAPET_DEPTH, 1.3)
			along += 3.5
		end
	end
	Kit.merlons(model, f, a0, a1, PARAPET_TOP, 0, PARAPET_DEPTH, { slits = true, moss = moss })
end

local function parapets(model: Model)
	for _, span in Kit.spans(X0, X1, { { -GATEHOUSE_HALF, -GATE_HALF }, { GATE_HALF, GATEHOUSE_HALF } }) do
		parapet(model, NORTH_OUT, span[1], span[2], 0.3, span[1] == -GATE_HALF)
	end
	parapet(model, SOUTH_OUT, X0, X1, 0.08)
	for _, span in Kit.spans(Z0, Z1, { { LADDER_Z - LADDER_GAP, LADDER_Z + LADDER_GAP } }) do
		parapet(model, WEST_OUT, span[1], span[2], 0.15)
		parapet(model, EAST_OUT, span[1], span[2], 0.15)
	end
end

---------------------------------------------------------------------------
-- Dressing the outer faces.

local function outerFace(model: Model, f: Kit.Face, a0: number, a1: number, holes: { { number } })
	for _, span in Kit.spans(a0, a1, holes) do
		plinth(model, f, span[1], span[2])
		damp(model, f, span[1], span[2], PLINTH_TOP + 0.45)
		stones(model, f, span[1], span[2], 6.5, 15.5)
		putlogs(model, f, span[1], span[2])
	end
end

local function outerFaces(model: Model)
	-- North: the enemy's side, mossy and scarred. The gatehouse stands in front
	-- of x = -21..21; the sally port's approach stays clear.
	local sallyClear = { SALLY.x - SALLY_HALF - 3, SALLY.x + SALLY_HALF + 3 }
	local gatehouse = { -GATEHOUSE_HALF - 1, GATEHOUSE_HALF + 1 }
	outerFace(model, NORTH_OUT, X0, X1, { sallyClear, gatehouse })
	for _, span in Kit.spans(X0, X1, { { -GATEHOUSE_HALF, GATEHOUSE_HALF } }) do
		stringCourse(model, NORTH_OUT, span[1], span[2], STRING_Y)
		mossy(model, NORTH_OUT, span[1], span[2], 0.55)
	end
	scar(model, NORTH_OUT, 50, 10.8, 5, 3.6)
	repair(model, NORTH_OUT, -53, 10, 4, 3)
	repair(model, NORTH_OUT, 33, 6.4, 3, 2.4)
	for _, x in { -56, 54 } do
		spout(model, NORTH_OUT, x)
	end
	hoarding(model, NORTH_OUT, -46, -26)
	hoarding(model, NORTH_OUT, 26, 46)

	-- South: the sunny side, with buttresses.
	outerFace(model, SOUTH_OUT, X0, X1, {})
	stringCourse(model, SOUTH_OUT, X0, X1, STRING_Y)
	mossy(model, SOUTH_OUT, X0, X1, 0.2)
	for _, x in { -40, -16, 16, 40 } do
		buttress(model, SOUTH_OUT, x)
	end
	for _, x in { -50, -4, 28, 56 } do
		spout(model, SOUTH_OUT, x)
	end
	repair(model, SOUTH_OUT, -28, 11, 3.5, 2.6)

	-- The side walls, where ladder squads climb at LADDER_Z.
	for _, f in { WEST_OUT, EAST_OUT } do
		outerFace(model, f, Z0, Z1, {})
		stringCourse(model, f, Z0, Z1, STRING_Y)
		mossy(model, f, Z0, Z1, 0.35)
		for _, z in { 20, 42 } do
			buttress(model, f, z)
		end
		hoarding(model, f, -36, -12)
	end
	for _, z in { 10, 37, 54 } do
		spout(model, WEST_OUT, z)
	end
	for _, z in { 8, 32, 54 } do
		spout(model, EAST_OUT, z)
	end
	scar(model, WEST_OUT, 31, 12.6, 4.4, 3.2)
	repair(model, WEST_OUT, -24, 7, 3.2, 2.6)
	repair(model, EAST_OUT, 12, 12, 4, 2.8)
end

---------------------------------------------------------------------------
-- The inner faces: a coping along the walkway's open edge, damp at the foot,
-- moss on the north-facing south wall, and ivy.

local function innerFace(model: Model, f: Kit.Face, a0: number, a1: number, dampSpans: { { number } })
	Kit.pieces(a0, a1, 5, 9, function(p0, p1)
		Kit.slab(
			model,
			f,
			"WalkEdge",
			p0,
			p1,
			TOP - 0.5,
			TOP - 0.06,
			-0.1,
			0.28,
			"ashlar",
			Build.vary(K.paleAshlar, 0.04),
			"trim"
		)
	end)
	for _, span in dampSpans do
		damp(model, f, span[1], span[2], 0)
	end
end

local function innerFaces(model: Model)
	local inMin, inMax = W.minX + T, W.maxX - T
	local stairTop = MapLayout.STAIRS[1].maxZ -- the stairs cover the side walls' faces up to here
	innerFace(model, NORTH_IN, inMin, inMax, {
		{ -40, SALLY.x - SALLY_HALF },
		{ SALLY.x + SALLY_HALF, -GATE_HALF },
		{ GATE_HALF, 40 },
	})
	innerFace(model, SOUTH_IN, inMin, inMax, { { inMin, inMax } })
	innerFace(model, WEST_IN, W.minZ + T, W.maxZ - T, { { stairTop, W.maxZ - T } })
	innerFace(model, EAST_IN, W.minZ + T, W.maxZ - T, { { stairTop, W.maxZ - T } })
	local along = inMin + rand(2, 6)
	while along < inMax - 2 do
		if Build.random:NextNumber() < 0.35 then
			Kit.streak(model, Kit.frame(SOUTH_IN, along, TOP - 0.52), rand(3, 6), rand(0.6, 1.2))
		end
		along += rand(5, 10)
	end
	-- Ivy, clear of the courtyard's torches and banners on these faces.
	Kit.ivy(model, Kit.frame(SOUTH_IN, -57, 0), 13, 5)
	Kit.ivy(model, Kit.frame(SOUTH_IN, 46, 0), 11, 4.5)
	Kit.ivy(model, Kit.frame(WEST_IN, 3, 0), 12, 5)
	Kit.ivy(model, Kit.frame(EAST_IN, 1, 0), 10, 4)
	Kit.ivy(model, Kit.frame(EAST_IN, 35, 0), 14, 5)
	repair(model, NORTH_IN, 16, 3, 3, 2.4)
	repair(model, SOUTH_IN, -12, 9, 4, 3)
end

-- Torches in iron sconces on the parapet's inner side, along the wall walk.
local function walkTorches(model: Model)
	local y = TOP + 1.6
	for _, x in { -44, -28, 28, 44 } do
		Kit.sconce(model, Kit.frame(NORTH_WALK, x, y))
	end
	for _, x in { -32, 32 } do
		Kit.sconce(model, Kit.frame(SOUTH_WALK, x, y))
	end
	for _, z in { -36, 40 } do
		Kit.sconce(model, Kit.frame(WEST_WALK, z, y))
		Kit.sconce(model, Kit.frame(EAST_WALK, z, y))
	end
end

---------------------------------------------------------------------------
-- Corner towers: a stepped plinth and a round ashlar body, solid below the
-- walkway; above it a ring of wall open on the quarter that faces the
-- courtyard (so the walkway runs straight through), a corbelled, machicolated
-- band, and a slate cone with Ravenhold's flag.

-- A frame on a tower's curved face at `angle`, `radius` from its axis, -Z out.
local function towerFrame(cx: number, cz: number, angle: number, radius: number, y: number): CFrame
	local d = v(math.cos(angle), 0, math.sin(angle))
	local p = v(cx, y, cz) + d * radius
	return CFrame.lookAt(p, p + d)
end

local function angleBetween(a: number, b: number): number
	return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi)
end

local function cornerTower(model: Model, cx: number, cz: number)
	local inX, inZ = -math.sign(cx), -math.sign(cz) -- toward the courtyard
	local outAngle = math.atan2(-inZ, -inX)
	local R = TOWER_R
	local floorY = TOP - PAVING
	local pale = Build.vary(K.paleAshlar, 0.03)
	Kit.column(model, "TowerPlinth", cx, cz, BASE_Y, 1, R + 1.4, "rubble", Build.vary(K.rubble, 0.04))
	Kit.column(model, "TowerPlinth", cx, cz, 1, 2.6, R + 0.8, "rubble", Build.vary(K.rubble, 0.04))
	Kit.column(model, "TowerPlinth", cx, cz, 2.6, 3.3, R + 0.4, "ashlar", pale, "ledge")
	Kit.column(model, "Tower", cx, cz, BASE_Y, 12.5, R, "ashlar", Build.vary(K.ashlar, 0.03))
	Kit.column(model, "Tower", cx, cz, 12.5, floorY, R, "ashlar", Build.vary(K.ashlar, 0.03))
	-- The floor sits a little under the walkway so its paving shows on top.
	Kit.column(model, "TowerFloor", cx, cz, floorY, TOP - 0.08, R - 0.02, "flagstone", Build.vary(K.flagstone, 0.03))
	Kit.column(model, "TowerDamp", cx, cz, 3.3, 5.4, R + 0.05, "ashlar", Build.vary(K.damp, 0.04), "decor")
	Kit.column(model, "TowerString", cx, cz, 12.2, 12.8, R + 0.3, "ashlar", pale, "trim")
	Kit.column(model, "TowerString", cx, cz, TOP - 1.1, TOP - 0.05, R + 0.4, "ashlar", pale, "trim")

	local segments = 16
	local step = math.pi * 2 / segments
	local chord = 2 * R * math.tan(step / 2) + 0.1
	local bandChord = 2 * (R + 1.2) * math.tan(step / 2) + 0.1
	local corbelTop = TOWER_H + 1.65
	local bandTop = corbelTop + 2.9
	-- The segment that faces straight out holds a lit window (and a torch inside).
	local windowSegment = math.floor((outAngle % (2 * math.pi)) / step) % segments
	for i = 0, segments - 1 do
		local angle = (i + 0.5) * step
		local dx, dz = math.cos(angle), math.sin(angle)
		local facesIn = dx * inX > 0 and dz * inZ > 0
		local y0 = if facesIn then TOP + 8 else TOP
		local frame = towerFrame(cx, cz, angle, R - 1, 0)
		Kit.block(
			model,
			"TowerRing",
			v(chord, TOWER_H - y0, 2),
			frame + v(0, (y0 + TOWER_H) / 2, 0),
			"ashlar",
			Build.vary(K.ashlar, 0.035)
		)
		Kit.corbel(model, towerFrame(cx, cz, angle, R, corbelTop), 1.2, 1.5)
		Kit.block(
			model,
			"TowerBand",
			v(bandChord, bandTop - corbelTop, 1.4),
			towerFrame(cx, cz, angle, R + 0.5, (corbelTop + bandTop) / 2),
			"ashlar",
			Build.vary(K.ashlar, 0.035),
			"trim"
		)
		local between = towerFrame(cx, cz, angle + step / 2, R + 0.6, corbelTop)
		Kit.onFace(model, between, "MurderSlot", -1.1, 1.1, -0.08, 0, -0.4, 0.4, nil, K.hole, "decor")
		local outside = not facesIn and angleBetween(angle, outAngle) < 1.8
		if i == windowSegment then
			Kit.window(model, towerFrame(cx, cz, angle, R, TOP + 6), 1.5, 2.4, true)
			Kit.soot(model, towerFrame(cx, cz, angle, R, TOP + 7.95), 1.8, 2.2)
			local p = v(cx, TOP + 2.6, cz) + v(dx, 0, dz) * (R - 2)
			Kit.sconce(model, CFrame.lookAt(p, p - v(dx, 0, dz)), { range = 14 })
		elseif outside and i % 2 == 1 then
			Kit.slit(model, towerFrame(cx, cz, angle, R, TOP + 5), 2.4)
		end
		-- Moss below the string courses on the north-facing side.
		if outside and dz < -0.2 and Build.random:NextNumber() < 0.6 then
			local a = angle + rand(-0.1, 0.1)
			Kit.streak(model, towerFrame(cx, cz, a, R, 12.15), rand(3, 6.5), rand(0.6, 1.1))
			Kit.streak(model, towerFrame(cx, cz, a + step / 2, R, TOP - 1.15), rand(2.5, 5), rand(0.5, 1))
		end
	end
	-- Arrow slits in the lower body, fanned around the outward side.
	for k = -2, 2 do
		local angle = outAngle + k * math.rad(50)
		Kit.slit(model, towerFrame(cx, cz, angle, R, 8.5), 2.6)
		if k == -1 or k == 1 then
			Kit.slit(model, towerFrame(cx, cz, angle, R, 16.5), 2.6)
		end
	end
	-- The roof, its lead cap, and Ravenhold's flag on the point.
	local apexY = bandTop + 17
	Kit.cone(model, v(cx, bandTop, cz), R + 2.1, 17, segments, "slateRoof", K.slate)
	Kit.column(model, "RoofCap", cx, cz, apexY - 1.4, apexY + 0.3, 0.55, "iron", K.lead, "trim")
	Props.flag(model, v(cx, apexY + 0.3, cz), 7, 4.5, "ravenhold")
end

---------------------------------------------------------------------------
-- Stairs: real steps no higher than 1.2 studs (ashlar risers, flagstone
-- treads with a nosing), with a timber handrail on the courtyard side.

local function stairs(model: Model)
	for _, stair in MapLayout.STAIRS do
		local length = math.abs(stair.topX - stair.bottomX)
		local count = math.ceil(TOP / 1.15)
		local rise, run = TOP / count, length / count
		local direction = math.sign(stair.topX - stair.bottomX)
		for i = 1, count do
			local x0 = stair.bottomX + direction * (i - 1) * run
			local x1 = stair.bottomX + direction * i * run
			local top = i * rise
			Kit.box(
				model,
				"Step",
				v(x0, -1, stair.minZ),
				v(x1, top - 0.3, stair.maxZ),
				"ashlar",
				Build.vary(K.ashlar, 0.04)
			)
			Kit.box(
				model,
				"Step",
				v(x0 - direction * 0.15, top - 0.3, stair.minZ),
				v(x1, top, stair.maxZ + 0.1),
				"flagstone",
				Build.vary(K.flagstone, 0.05)
			)
		end
		local railZ = stair.maxZ - 0.3
		local railLow = v(stair.bottomX, rise + 3, railZ)
		local railHigh = v(stair.topX, TOP + 3, railZ)
		Kit.rod(model, "Handrail", railLow, railHigh, 0.35, "beam", K.darkOak)
		for i = 1, count, 3 do
			local x = stair.bottomX + direction * (i - 0.5) * run
			Kit.rod(model, "RailPost", v(x, i * rise, railZ), v(x, i * rise + 3, railZ), 0.35, "beam", K.darkOak)
		end
	end
end

function Walls.build(map: Folder)
	local model = Build.model("CurtainWall", map)
	walls(model)
	walkway(model)
	task.wait()
	parapets(model)
	task.wait()
	local detail = Build.model("CurtainWallDetail", map)
	outerFaces(detail)
	task.wait()
	innerFaces(detail)
	walkTorches(detail)
	task.wait()
	local towers = Build.model("CornerTowers", map)
	for _, corner in { { W.minX, W.minZ }, { W.maxX, W.minZ }, { W.minX, W.maxZ }, { W.maxX, W.maxZ } } do
		cornerTower(towers, corner[1], corner[2])
	end
	stairs(Build.model("Stairs", map))
end

return Walls
