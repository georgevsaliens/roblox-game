--!strict
-- The curtain wall: four stone walls WALL_THICKNESS deep with a paved walkway
-- on top at WALKWAY_Y, a corbelled parapet with merlons on the outer edge only
-- (the inner edge is open), a sloping batter and moss at the outer foot,
-- buttresses, wooden hoardings, four round corner towers the walkway passes
-- through, and the two stairs up from the courtyard.
-- The doorways for the main gate and the sally port are left open here; the
-- Gates module builds around them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Walls = {}

local c = Build.colors
local M = Enum.Material

local W = MapLayout.WALL
local T = MapLayout.WALL_THICKNESS
local TOP = MapLayout.WALKWAY_Y
local BASE_Y = -4 -- walls start below the ground so no gap shows
local PAVING = 0.4 -- the walkway's flagstones, the top of the wall

local PARAPET_DEPTH = 1.5 -- corbelled out beyond the outer face
local PARAPET_BOTTOM = TOP - 2.5
local PARAPET_TOP = TOP + 2.5
local TOWER_R = MapLayout.CORNER_TOWER_RADIUS

local GATE_HALF = MapLayout.GATE_WIDTH / 2
local SALLY = MapLayout.SALLY_PORT_CENTER
local SALLY_HALF = MapLayout.SALLY_PORT_WIDTH / 2

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- Spans of [a, b] left after removing the given holes.
local function spans(a: number, b: number, holes: { { number } }): { { number } }
	local result: { { number } } = {}
	local at = a
	table.sort(holes, function(p: { number }, q: { number }): boolean
		return p[1] < q[1]
	end)
	for _, hole in holes do
		if hole[1] > at then
			table.insert(result, { at, math.min(hole[1], b) })
		end
		at = math.max(at, hole[2])
	end
	if at < b then
		table.insert(result, { at, b })
	end
	return result
end

---------------------------------------------------------------------------
-- Wall bodies and walkway.

local function northWall(model: Model)
	local z0, z1 = W.minZ, W.minZ + T
	local gate = { -GATE_HALF, GATE_HALF, MapLayout.GATE_HEIGHT }
	local sally = { SALLY.x - SALLY_HALF, SALLY.x + SALLY_HALF, MapLayout.SALLY_PORT_HEIGHT }
	for _, span in spans(W.minX, W.maxX, { { gate[1], gate[2] }, { sally[1], sally[2] } }) do
		Build.masonry(model, v(span[1], BASE_Y, z0), v(span[2], TOP - PAVING, z1), { courses = 3 })
	end
	-- The masonry over each doorway, on a heavy timber lintel.
	for _, door in { gate, sally } do
		Build.masonry(model, v(door[1], door[3], z0), v(door[2], TOP - PAVING, z1), { courses = 1, blockLength = 7 })
		for _, z in { z0 - 0.3, z1 + 0.3 } do
			Build.part(model, {
				name = "Lintel",
				size = v(door[2] - door[1] + 1.6, 0.9, 0.6),
				cframe = CFrame.new((door[1] + door[2]) / 2, door[3] + 0.45, z),
				color = c.darkWood,
				material = M.Wood,
			})
		end
	end
end

local function walls(model: Model)
	northWall(model)
	-- South wall, then the side walls between the north and south walls.
	Build.masonry(model, v(W.minX, BASE_Y, W.maxZ - T), v(W.maxX, TOP - PAVING, W.maxZ), { courses = 3 })
	Build.masonry(model, v(W.minX, BASE_Y, W.minZ + T), v(W.minX + T, TOP - PAVING, W.maxZ - T), { courses = 3 })
	Build.masonry(model, v(W.maxX - T, BASE_Y, W.minZ + T), v(W.maxX, TOP - PAVING, W.maxZ - T), { courses = 3 })
	-- Flagstones on the walkway: a lighter slate.
	local paving: Build.MasonryOptions = { color = c.paleStone, material = M.Slate, courses = 1, blockLength = 10 }
	local y0, y1 = TOP - PAVING, TOP
	Build.masonry(model, v(W.minX, y0, W.minZ), v(W.maxX, y1, W.minZ + T), paving)
	Build.masonry(model, v(W.minX, y0, W.maxZ - T), v(W.maxX, y1, W.maxZ), paving)
	Build.masonry(model, v(W.minX, y0, W.minZ + T), v(W.minX + T, y1, W.maxZ - T), paving)
	Build.masonry(model, v(W.maxX - T, y0, W.minZ + T), v(W.maxX, y1, W.maxZ - T), paving)
end

---------------------------------------------------------------------------
-- Parapets: a corbelled breastwork on the outer edge, with merlons.

type Run = {
	-- The run lies along X (north/south walls) or Z (side walls).
	alongX: boolean,
	-- The outer face's coordinate, and +1/-1 pointing outward.
	face: number,
	out: number,
	from: number,
	to: number,
}

local function parapet(model: Model, run: Run)
	local inner, outer = run.face, run.face + run.out * PARAPET_DEPTH
	local lo, hi = math.min(inner, outer), math.max(inner, outer)
	local middle = (lo + hi) / 2
	local function point(along: number, y: number, across: number): Vector3
		return if run.alongX then v(along, y, across) else v(across, y, along)
	end
	Build.masonry(
		model,
		point(run.from, PARAPET_BOTTOM, lo),
		point(run.to, PARAPET_TOP, hi),
		{ courses = 1, blockLength = 9 }
	)
	Build.merlons(model, point(run.from, PARAPET_TOP, middle), point(run.to, PARAPET_TOP, middle), {
		depth = PARAPET_DEPTH,
	})
	-- Corbels under the overhang, every 4 studs.
	local along = run.from + 2
	while along < run.to - 1 do
		Build.part(model, {
			name = "Corbel",
			size = if run.alongX then v(1.2, 1.6, PARAPET_DEPTH) else v(PARAPET_DEPTH, 1.6, 1.2),
			cframe = CFrame.new(point(along, PARAPET_BOTTOM - 0.8, middle)),
			color = Build.stoneColor(),
			material = M.Cobblestone,
			decor = true,
		})
		along += 4
	end
end

local function parapets(model: Model)
	local ladderGap = 3 -- half of the 6-stud gap at each ladder top (side walls, Z = 0)
	local towerEnd = TOWER_R
	local northFrom, northTo = W.minX + towerEnd, W.maxX - towerEnd
	local sideFrom, sideTo = W.minZ + towerEnd, W.maxZ - towerEnd
	-- North: interrupted by the gatehouse towers (X = 9..21 each side).
	for _, span in spans(northFrom, northTo, { { -21, -GATE_HALF }, { GATE_HALF, 21 } }) do
		parapet(model, { alongX = true, face = W.minZ, out = -1, from = span[1], to = span[2] })
	end
	parapet(model, { alongX = true, face = W.maxZ, out = 1, from = northFrom, to = northTo })
	local ladderZ = MapLayout.LADDERS.west.top.z
	for _, span in spans(sideFrom, sideTo, { { ladderZ - ladderGap, ladderZ + ladderGap } }) do
		parapet(model, { alongX = false, face = W.minX, out = -1, from = span[1], to = span[2] })
		parapet(model, { alongX = false, face = W.maxX, out = 1, from = span[1], to = span[2] })
	end
end

---------------------------------------------------------------------------
-- The outer foot: a sloping batter, moss, buttresses and hoardings.

local function batter(model: Model, run: Run)
	local depth, height = 2.5, 5
	local outward = if run.alongX then v(0, 0, run.out) else v(run.out, 0, 0)
	local at = run.from
	while at < run.to - 0.5 do
		local length = math.min(12, run.to - at)
		local along = at + length / 2
		local across = run.face + run.out * depth / 2
		local centre = if run.alongX then v(along, -1 + height / 2, across) else v(across, -1 + height / 2, along)
		Build.wedge(model, {
			name = "Batter",
			size = v(length, height, depth),
			cframe = CFrame.lookAt(centre, centre + outward),
			color = Build.stoneColor(),
			material = M.Cobblestone,
		})
		-- Moss creeping up from the ground in front of it.
		if Build.random:NextNumber() < 0.7 then
			local mossAlong = along + Build.random:NextNumber(-3, 3)
			local mossAcross = run.face + run.out * (depth + 0.2)
			local mossCentre = if run.alongX then v(mossAlong, 0.15, mossAcross) else v(mossAcross, 0.15, mossAlong)
			Build.part(model, {
				name = "Moss",
				size = v(Build.random:NextNumber(3, 7), 0.4, 1.6),
				cframe = CFrame.lookAt(mossCentre, mossCentre + outward),
				color = Build.vary(c.moss, 0.12),
				material = M.Grass,
				collide = false,
				decor = true,
			})
		end
		at += length
	end
end

local function buttress(model: Model, run: Run, along: number)
	local depth, width = 2.5, 3.5
	local across = run.face + run.out * depth / 2
	local outward = if run.alongX then v(0, 0, run.out) else v(run.out, 0, 0)
	local function at(y: number): Vector3
		return if run.alongX then v(along, y, across) else v(across, y, along)
	end
	local frame = CFrame.lookAt(at(0), at(0) + outward)
	Build.part(model, {
		name = "Buttress",
		size = v(width, 18 - BASE_Y, depth),
		cframe = frame + v(0, (18 + BASE_Y) / 2, 0),
		color = Build.stoneColor(),
		material = M.Cobblestone,
	})
	Build.wedge(model, {
		name = "ButtressCap",
		size = v(width, 3, depth),
		cframe = frame + v(0, 19.5, 0),
		color = Build.stoneColor(),
		material = M.Cobblestone,
	})
end

-- A wooden fighting gallery hung outside the parapet, with a lean-to roof.
local function hoarding(model: Model, run: Run)
	local outward = if run.alongX then v(0, 0, run.out) else v(run.out, 0, 0)
	local length = run.to - run.from
	local mid = (run.from + run.to) / 2
	local function point(along: number, y: number, outFromFace: number): Vector3
		local across = run.face + run.out * outFromFace
		return if run.alongX then v(along, y, across) else v(across, y, along)
	end
	local frame = CFrame.lookAt(point(mid, 0, 0), point(mid, 0, 0) + outward)
	local function part(name: string, size: Vector3, offset: CFrame, color: Color3)
		Build.part(model, {
			name = name,
			size = size,
			cframe = frame * offset,
			color = Build.vary(color, 0.06),
			material = M.WoodPlanks,
			decor = true,
		})
	end
	-- In the frame: X along the wall, -Z outward, Y up.
	part("HoardingFloor", v(length, 0.4, 2.6), CFrame.new(0, TOP - 1, -PARAPET_DEPTH - 1.3), c.wood)
	part("HoardingFront", v(length, 4.6, 0.3), CFrame.new(0, TOP + 1.3, -PARAPET_DEPTH - 2.5), c.wood)
	local slope = math.atan2(2.2, 3.6)
	part(
		"HoardingRoof",
		v(length + 0.6, 0.3, 4.4),
		CFrame.new(0, TOP + 4.9, -PARAPET_DEPTH - 1.4) * CFrame.Angles(-slope, 0, 0),
		c.roof
	)
	local x = -length / 2 + 1
	while x <= length / 2 - 1 do
		Build.beam(
			model,
			frame:PointToWorldSpace(v(x, TOP - 5, -PARAPET_DEPTH + 0.2)),
			frame:PointToWorldSpace(v(x, TOP - 1.2, -PARAPET_DEPTH - 2.4)),
			0.4,
			c.darkWood
		)
		x += 4
	end
end

local function outerFoot(model: Model)
	local north = W.minZ
	local sallyLo, sallyHi = SALLY.x - SALLY_HALF - 3, SALLY.x + SALLY_HALF + 3
	for _, span in spans(W.minX + TOWER_R + 1, W.maxX - TOWER_R - 1, { { sallyLo, sallyHi }, { -22, 22 } }) do
		batter(model, { alongX = true, face = north, out = -1, from = span[1], to = span[2] })
	end
	batter(model, { alongX = true, face = W.maxZ, out = 1, from = W.minX + TOWER_R + 1, to = W.maxX - TOWER_R - 1 })
	local ladderZ = MapLayout.LADDERS.west.top.z
	for _, span in spans(W.minZ + TOWER_R + 1, W.maxZ - TOWER_R - 1, { { ladderZ - 7, ladderZ + 7 } }) do
		batter(model, { alongX = false, face = W.minX, out = -1, from = span[1], to = span[2] })
		batter(model, { alongX = false, face = W.maxX, out = 1, from = span[1], to = span[2] })
	end
	-- Buttresses on the south and side walls (none near the ladders).
	for _, x in { -40, -16, 16, 40 } do
		buttress(model, { alongX = true, face = W.maxZ, out = 1, from = 0, to = 0 }, x)
	end
	for _, z in { 20, 42 } do
		buttress(model, { alongX = false, face = W.minX, out = -1, from = 0, to = 0 }, z)
		buttress(model, { alongX = false, face = W.maxX, out = 1, from = 0, to = 0 }, z)
	end
	-- Hoardings over the approaches.
	hoarding(model, { alongX = true, face = north, out = -1, from = -46, to = -26 })
	hoarding(model, { alongX = true, face = north, out = -1, from = 26, to = 46 })
	hoarding(model, { alongX = false, face = W.minX, out = -1, from = -36, to = -12 })
	hoarding(model, { alongX = false, face = W.maxX, out = 1, from = -36, to = -12 })
end

---------------------------------------------------------------------------
-- Corner towers: solid below the walkway; above it a ring of wall open on the
-- quarter that faces the courtyard, so the walkway runs straight through.

local function cornerTower(model: Model, cx: number, cz: number)
	local inX, inZ = -math.sign(cx), -math.sign(cz) -- toward the courtyard
	local height = MapLayout.CORNER_TOWER_HEIGHT
	Build.column(model, cx, cz, BASE_Y, 2, TOWER_R + 1, Build.stoneColor(), M.Cobblestone)
	Build.column(model, cx, cz, BASE_Y, 9, TOWER_R, Build.stoneColor(), M.Cobblestone)
	-- The floor sits a hair under the walkway so the paving shows on top.
	Build.column(model, cx, cz, 9, TOP - 0.04, TOWER_R, Build.stoneColor(), M.Cobblestone)
	Build.column(model, cx, cz, TOP - 1.6, TOP - 0.6, TOWER_R + 0.5, c.paleStone, M.Limestone, true)

	local segments = 16
	local step = math.pi * 2 / segments
	local ringMiddle = TOWER_R - 1
	local chord = 2 * TOWER_R * math.tan(step / 2) + 0.1
	for i = 0, segments - 1 do
		local angle = (i + 0.5) * step
		local dx, dz = math.cos(angle), math.sin(angle)
		local facesIn = dx * inX > 0 and dz * inZ > 0
		local y0 = if facesIn then TOP + 8 else TOP
		local frame = CFrame.new(cx + dx * ringMiddle, 0, cz + dz * ringMiddle) * CFrame.Angles(0, -angle, 0)
		Build.part(model, {
			name = "TowerRing",
			size = v(2, height - y0, chord),
			cframe = frame + v(0, (y0 + height) / 2, 0),
			color = Build.stoneColor(),
			material = M.Cobblestone,
		})
		if i % 2 == 0 then
			Build.part(model, {
				name = "Merlon",
				size = v(2, 3, chord * 0.75),
				cframe = frame + v(0, height + 1.5, 0),
				color = Build.stoneColor(),
				material = M.Cobblestone,
			})
		end
		if not facesIn and i % 2 == 1 then
			-- Arrow slits: one in the upper ring, one lower down.
			for _, y in { TOP + 5, 10 } do
				Build.part(model, {
					name = "ArrowSlit",
					size = v(0.3, 3.2, 0.5),
					cframe = frame * CFrame.new(1.05, y, 0),
					color = c.slit,
					material = M.Slate,
					decor = true,
				})
			end
		end
	end
	-- Ravenhold's flag, on the outer half of the tower floor.
	Props.flag(model, v(cx - inX * 4, TOP, cz - inZ * 4), 22, 7, "ravenhold")
end

---------------------------------------------------------------------------
-- Stairs: real steps no higher than 1.2 studs, with a wooden handrail on the
-- courtyard side.

local function stairs(model: Model)
	for _, stair in MapLayout.STAIRS do
		local length = math.abs(stair.topX - stair.bottomX)
		local count = math.ceil(TOP / 1.15)
		local rise, run = TOP / count, length / count
		local direction = math.sign(stair.topX - stair.bottomX)
		for i = 1, count do
			local x0 = stair.bottomX + direction * (i - 1) * run
			local x1 = stair.bottomX + direction * i * run
			Build.box(model, v(x0, -1, stair.minZ), v(x1, i * rise, stair.maxZ), Build.stoneColor(), M.Slate).Name =
				"Step"
		end
		local railZ = stair.maxZ - 0.3
		local railLow = v(stair.bottomX, rise + 3, railZ)
		local railHigh = v(stair.topX, TOP + 3, railZ)
		Build.beam(model, railLow, railHigh, 0.35, c.darkWood)
		for i = 1, count, 3 do
			local x = stair.bottomX + direction * (i - 0.5) * run
			Build.beam(model, v(x, i * rise, railZ), v(x, i * rise + 3, railZ), 0.35, c.darkWood)
		end
	end
end

function Walls.build(map: Folder)
	local model = Build.model("CurtainWall", map)
	walls(model)
	task.wait()
	parapets(model)
	task.wait()
	outerFoot(model)
	task.wait()
	local towers = Build.model("CornerTowers", map)
	for _, corner in { { W.minX, W.minZ }, { W.maxX, W.minZ }, { W.minX, W.maxZ }, { W.maxX, W.maxZ } } do
		cornerTower(towers, corner[1], corner[2])
	end
	stairs(Build.model("Stairs", map))
end

return Walls
