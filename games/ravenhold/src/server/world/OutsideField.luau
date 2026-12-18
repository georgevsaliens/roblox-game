--!strict
-- The open ground outside the walls that the knights look at in every fight.
-- On the field: anti-cavalry stakes and stones at its edges (WorldPlan's
-- FIELD_PROPS), hay and a broken-down cart in its outer corners, a few rocks
-- on the river bank, and spent arrows stuck in the turf. Beyond the river:
-- split-rail fences along both roads to the camps, a wayside shrine in the
-- fork and a milestone by the bridge. Spots on the field pass
-- WorldPlan.fieldClear; people pass through everything near a road.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)

local OutsideField = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors

local HAY = rgb(196, 166, 98)
local FLETCH_RAVENHOLD = rgb(214, 206, 190)
local FLETCH_INVADER = rgb(30, 28, 28)

-- Fences stand this far from the road's centre line (the corridor is 12).
local FENCE_OFFSET = 14.5
local FENCE_SECTION = 6.5

local function at(cf: CFrame, x: number, y: number, z: number): CFrame
	return cf * CFrame.new(x, y, z)
end

---------------------------------------------------------------------------
-- The field's edges.

-- Anti-cavalry stakes: a log along the frame's Z with crossed, pointed stakes.
local function cheval(parent: Instance, cf: CFrame)
	local model = Build.model("Cheval", parent)
	Kit.beam(
		model,
		cf:PointToWorldSpace(Vector3.new(0, 1.3, -4)),
		cf:PointToWorldSpace(Vector3.new(0, 1.3, 4)),
		0.9,
		"bark",
		Build.vary(Kit.pick(kc.bark), 0.08),
		"solid",
		true
	)
	for i = 0, 3 do
		local z = -3 + i * 2
		local wood = Build.vary(kc.timber, 0.1)
		Kit.stake(
			model,
			cf:PointToWorldSpace(Vector3.new(-1.9, -0.1, z)),
			cf:PointToWorldSpace(Vector3.new(1.9, 3.1, z + 0.3)),
			0.32,
			wood,
			"decor"
		)
		Kit.stake(
			model,
			cf:PointToWorldSpace(Vector3.new(1.9, -0.1, z + 0.3)),
			cf:PointToWorldSpace(Vector3.new(-1.9, 3.1, z)),
			0.32,
			wood,
			"decor"
		)
	end
end

-- A bale of hay, `lift` studs up (on another bale). Returns its height.
local function bale(parent: Instance, x: number, z: number, yawDegrees: number, lift: number): number
	local base = CFrame.new(x, lift, z) * CFrame.Angles(0, math.rad(yawDegrees), 0)
	local height = Kit.around(2.3, 0.08)
	if Kit.asset("HayBale", parent, base, height) then
		return height
	end
	Kit.block(parent, "thatch", Vector3.new(3.6, 2.2, 2.4), at(base, 0, 1.1, 0), Build.vary(HAY, 0.08), "shade")
	for _, bx in { -0.9, 0.9 } do
		Kit.block(parent, M.Fabric, Vector3.new(0.12, 2.26, 2.46), at(base, bx, 1.1, 0), rgb(92, 76, 52), "decor")
	end
	return 2.2
end

-- A loose haystack: a heap of hay with a smaller heap on top.
local function haystack(parent: Instance, x: number, z: number)
	local hay = Build.vary(HAY, 0.06)
	Kit.piece(parent, "ball", "thatch", Vector3.one * 5.4, CFrame.new(x, 0.9, z), hay, "shade")
	Kit.piece(
		parent,
		"ball",
		"thatch",
		Vector3.one * 3.2,
		CFrame.new(x + 0.3, 3.4, z - 0.2),
		Build.vary(hay, 0.05),
		"shade"
	)
end

-- A cart that lost its left wheel: the bed lies tipped onto its broken axle,
-- the wheel lies in the grass, a shaft is snapped and the load is spilled.
local function wreckedCart(parent: Instance, cf: CFrame)
	local model = Build.model("WreckedCart", parent)
	local wood = Build.vary(kc.timber, 0.08)
	local dark = Build.vary(kc.darkTimber, 0.08)
	-- The bed's frame: tilted (about 26 degrees) so the right wheel and the left
	-- axle stub both rest on the ground.
	local bed = cf * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, 0.459)
	Kit.block(model, "planks", Vector3.new(3.6, 0.3, 7), bed, wood, "shade")
	Kit.block(model, "planks", Vector3.new(0.25, 1.2, 7), at(bed, 1.8, 0.75, 0), wood, "shade")
	Kit.block(model, "planks", Vector3.new(3.6, 1, 0.25), at(bed, 0, 0.65, 3.4), dark, "shade")
	Kit.piece(model, "cylinder", "beam", Vector3.new(4.4, 0.4, 0.4), at(bed, 0.1, -0.35, 0.5), dark, "decor")
	-- The right wheel, still on its axle: wood with an iron tyre and a hub.
	local wheel = at(bed, 2.15, -0.35, 0.5)
	Kit.piece(model, "cylinder", "planks", Vector3.new(0.35, 4.4, 4.4), wheel, dark, "shade")
	Kit.piece(model, "cylinder", "iron", Vector3.new(0.3, 4.5, 4.5), wheel, kc.iron, "decor")
	Kit.piece(model, "cylinder", "beam", Vector3.new(0.7, 0.9, 0.9), wheel, wood, "decor")
	-- The lost wheel, flat in the grass.
	local lost = at(cf, -5.2, 0.22, 4.8) * CFrame.Angles(0.08, 0, math.pi / 2)
	Kit.piece(model, "cylinder", "planks", Vector3.new(0.35, 4.4, 4.4), lost, dark, "shade")
	Kit.piece(model, "cylinder", "iron", Vector3.new(0.3, 4.5, 4.5), lost, kc.iron, "decor")
	-- Shafts from the bed's front to the ground; one snapped, its end beside it.
	Kit.beam(
		model,
		bed:PointToWorldSpace(Vector3.new(1.2, -0.1, -3.4)),
		cf:PointToWorldSpace(Vector3.new(1.4, 0.2, -8.6)),
		0.32,
		"beam",
		wood,
		"decor"
	)
	Kit.beam(
		model,
		bed:PointToWorldSpace(Vector3.new(-1.2, -0.1, -3.4)),
		cf:PointToWorldSpace(Vector3.new(-1.3, 0.35, -6.4)),
		0.32,
		"beam",
		wood,
		"decor"
	)
	Kit.beam(
		model,
		cf:PointToWorldSpace(Vector3.new(-2.4, 0.16, -7.2)),
		cf:PointToWorldSpace(Vector3.new(-1.7, 0.16, -9.6)),
		0.32,
		"beam",
		wood,
		"decor"
	)
	-- The fallen side board and the spilled load.
	Kit.block(
		model,
		"planks",
		Vector3.new(1.2, 0.25, 6),
		at(cf, -3.4, 0.13, -0.6) * CFrame.Angles(0, 0.3, 0),
		wood,
		"decor"
	)
	if not Kit.asset("SackPile", model, at(cf, -3, 0, -3.4) * CFrame.Angles(0, 0.8, 0), 1.8) then
		for i, offset in { Vector3.new(-3, 0.5, -3.2), Vector3.new(-3.9, 0.45, -2.2), Vector3.new(-2.6, 1.3, -2.8) } do
			Kit.block(
				model,
				"wool",
				Vector3.new(1.5, 1, 1.1),
				at(cf, offset.X, offset.Y, offset.Z) * CFrame.Angles(0, i * 0.9, 0.1 * i),
				Build.vary(rgb(150, 128, 94), 0.08),
				"decor"
			)
		end
	end
	-- A barrel rolled off on its side.
	local barrel = at(cf, -4.6, 1.05, -6.4) * CFrame.Angles(0, 0.4, 0)
	Kit.piece(model, "cylinder", "planks", Vector3.new(2.8, 2.1, 2.1), barrel, Build.vary(kc.timber, 0.1), "shade")
	for _, bx in { -0.8, 0.8 } do
		Kit.piece(model, "cylinder", "iron", Vector3.new(0.18, 2.16, 2.16), at(barrel, bx, 0, 0), kc.iron, "decor")
	end
end

local function fieldEdges(parent: Instance)
	for _, spot in WorldPlan.FIELD_PROPS do
		local cf = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, spot.yaw, 0)
		if spot.kind == "stakes" then
			cheval(parent, cf)
		else
			Kit.rock(parent, spot.x, spot.z, Kit.range(2, 2.6), spot.yaw, true)
		end
	end
	-- Hay in the outer corners, a broken cart and some stones on the bank.
	local hay = Build.model("Hay", parent)
	local clear = WorldPlan.fieldClear
	for i, b in { { -104, -112, 15 }, { -100, -108.5, 100 }, { -107, -108, 80 }, { 105, -95, 30 }, { 104, -99.5, 110 } } do
		if clear(b[1], b[2], 2) then
			local height = bale(hay, b[1], b[2], b[3], 0)
			if i == 1 then
				bale(hay, b[1] - 0.6, b[2] + 0.4, b[3] + 10, height) -- one stacked on the first
			end
		end
	end
	for _, s in { { -96, -116 }, { 112, -100 } } do
		if clear(s[1], s[2], 3) then
			haystack(hay, s[1], s[2])
		end
	end
	if clear(100, -114, 5) then
		wreckedCart(parent, CFrame.new(100, Ground.heightAt(100, -114), -114) * CFrame.Angles(0, math.rad(200), 0))
	end
	local stones = Build.model("Stones", parent)
	local banks = { { -80, -123, 1.8 }, { -52, -124, 1.3 }, { 55, -123.5, 1.6 }, { 84, -122, 2.1 }, { -124, -68, 2 } }
	for _, s in banks do
		if clear(s[1], s[2], 2) then
			Kit.rock(stones, s[1], s[2], s[3], Kit.yaw(), true)
		end
	end
	-- Two small stones where the knights fight: people pass through them.
	for _, s in { { 124, -58, 1.8 }, { -44, -84, 0.9 }, { 38, -88, 0.8 } } do
		if clear(s[1], s[2], 1.5) then
			Kit.rock(stones, s[1], s[2], s[3], Kit.yaw(), false)
		end
	end
end

---------------------------------------------------------------------------
-- Spent arrows.

-- True if (x, z) is open turf where an arrow can stick: off the road's
-- middle, the gate's cobbles, and every pad, post and doorway.
local function turf(x: number, z: number): boolean
	if WorldPlan.distanceToRoads(x, z) < 7 or z > MapLayout.WALL.minZ - 1.5 then
		return false
	end
	if math.abs(x) < 22 and z > -67 then
		return false
	end
	local function near(point: MapLayout.Point, radius: number): boolean
		return math.abs(point.x - x) < radius and math.abs(point.z - z) < radius
	end
	for _, post in MapLayout.MELEE_POSTS do
		if near(post, 3) then
			return false
		end
	end
	for _, pad in MapLayout.PADS do
		if near(pad.position, 4) then
			return false
		end
	end
	return not (near(MapLayout.SALLY_PORT_OUTSIDE, 6) or near(MapLayout.TROOP_SPAWN_OUTSIDE, 5))
end

-- An arrow that flew along `travel` (a flat unit vector) and stuck in the ground.
local function arrow(parent: Instance, x: number, z: number, travel: Vector3, fletch: Color3)
	local pitch = Kit.range(0.5, 1.05)
	local dir = (travel * math.cos(pitch) - Vector3.yAxis * math.sin(pitch)).Unit
	local hit = Vector3.new(x, Ground.heightAt(x, z), z)
	local tail = hit - dir * Kit.range(1.6, 2.4)
	Kit.beam(parent, hit + dir * 0.4, tail, 0.09, M.Wood, Build.vary(rgb(132, 104, 72), 0.1), "decor")
	local feathers = Kit.along(tail, tail + dir) * CFrame.new(0, 0, -0.35)
	Kit.block(parent, M.Fabric, Vector3.new(0.03, 0.26, 0.5), feathers, fletch, "decor")
	Kit.block(parent, M.Fabric, Vector3.new(0.26, 0.03, 0.5), feathers, fletch, "decor")
end

local function arrows(parent: Instance)
	local model = Build.model("SpentArrows", parent)
	local clusters, tries = 0, 0
	while clusters < 22 and tries < 400 do
		tries += 1
		-- Most fell short of the walls; some flew from them into the field.
		local nearWall = clusters % 3 == 0
		local x = Kit.range(-118, 118)
		local z = if nearWall then Kit.range(-63, -54) else Kit.range(-114, -66)
		if turf(x, z) then
			clusters += 1
			local yaw = Kit.range(-0.4, 0.4)
			-- Invaders shoot at the walls (+Z); the castle's archers shoot out (-Z).
			local travel = Vector3.new(math.sin(yaw), 0, if nearWall then 1 else -1).Unit
			local fletch = if nearWall then FLETCH_INVADER else FLETCH_RAVENHOLD
			for _ = 1, Kit.random:NextInteger(2, 6) do
				local ax, az = x + Kit.range(-2.5, 2.5), z + Kit.range(-2.5, 2.5)
				if turf(ax, az) then
					arrow(model, ax, az, travel, fletch)
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Beyond the river.

-- True where a fence post may stand: flat roadside north of the bridge, no
-- nearer another road than its own, and outside the camps.
local function roadside(x: number, z: number): boolean
	if z > MapLayout.BRIDGE.minZ - 6 or WorldPlan.distanceToRoads(x, z) < FENCE_OFFSET - 0.5 then
		return false
	end
	for _, spawn in { MapLayout.ENEMY_SPAWNS.west, MapLayout.ENEMY_SPAWNS.east } do
		local dx, dz = x - spawn.x, z - spawn.z
		if dx * dx + dz * dz < (WorldPlan.CAMP_RADIUS + 6) ^ 2 then
			return false
		end
	end
	return math.abs(Ground.heightAt(x, z)) < 0.05
end

-- A split-rail fence on one side (+1 left, -1 right) of the road from a to b:
-- leaning posts and two rails, in runs with gaps, some rails missing or fallen.
local function fence(parent: Instance, a: MapLayout.Point, b: MapLayout.Point, side: number)
	local dx, dz = b.x - a.x, b.z - a.z
	local length = math.sqrt(dx * dx + dz * dz)
	local ux, uz = dx / length, dz / length
	local nx, nz = -uz * side, ux * side
	local previous: Vector3? = nil
	local on = Kit.chance(0.7)
	local t = Kit.range(1, 4)
	while t < length - 1 do
		if Kit.chance(if on then 0.12 else 0.35) then
			on = not on
		end
		local x = a.x + ux * t + nx * FENCE_OFFSET
		local z = a.z + uz * t + nz * FENCE_OFFSET
		if on and roadside(x, z) then
			local foot = Vector3.new(x, 0, z)
			local wood = Build.vary(kc.timber, 0.1)
			Kit.block(
				parent,
				"beam",
				Vector3.new(0.55, 3.6, 0.55),
				CFrame.new(x, 1.2, z) * CFrame.Angles(Kit.range(-0.07, 0.07), Kit.yaw(), Kit.range(-0.07, 0.07)),
				wood,
				"shade"
			)
			if previous then
				for _, h in { 1, 2.2 } do
					local roll = Kit.random:NextNumber()
					if roll < 0.1 then
						-- Fallen: one end still on its post, the other in the grass.
						Kit.beam(
							parent,
							previous + Vector3.new(0, h, 0),
							foot + Vector3.new(0, 0.2, 0),
							0.32,
							"beam",
							wood,
							"shade"
						)
					elseif roll > 0.1 + (if h > 2 then 0.08 else 0.04) then
						Kit.beam(
							parent,
							previous + Vector3.new(0, h, 0),
							foot + Vector3.new(0, h, 0),
							0.32,
							"beam",
							wood,
							"shade"
						)
					end
				end
			end
			previous = foot
		else
			previous = nil
		end
		t += FENCE_SECTION + Kit.range(-0.5, 0.5)
	end
end

local function fences(parent: Instance)
	local model = Build.model("Fences", parent)
	for _, route in { MapLayout.ROUTES.west, MapLayout.ROUTES.east } do
		-- From the camp to the fork above the bridge (the first four points).
		for i = 1, 3 do
			fence(model, route[i], route[i + 1], 1)
			fence(model, route[i], route[i + 1], -1)
		end
	end
end

-- A wayside shrine in the fork of the roads, facing the castle: a stone
-- pillar with a roofed niche holding a small saint, a candle and flowers.
local function shrine(parent: Instance, x: number, z: number)
	local model = Build.model("Shrine", parent)
	local cf = CFrame.new(x, Ground.heightAt(x, z), z)
		* CFrame.Angles(0, Kit.faceYaw(x, z, 0, MapLayout.GATE_FRONT.z), 0)
	local stone = Build.vary(rgb(150, 144, 132), 0.05)
	Kit.block(model, "rubble", Vector3.new(3.2, 0.5, 3.2), at(cf, 0, 0.05, 0), Build.vary(kc.rock, 0.06))
	Kit.block(model, "ashlar", Vector3.new(2.2, 0.8, 2.2), at(cf, 0, 0.7, 0), stone)
	Kit.block(model, "ashlar", Vector3.new(1.3, 3.4, 1.3), at(cf, 0, 2.8, 0), Build.vary(stone, 0.04))
	-- The niche: floor, back, sides and a lintel slab, open to the front (-Z).
	Kit.block(model, "ashlar", Vector3.new(2.2, 0.3, 1.9), at(cf, 0, 4.65, 0), stone, "decor")
	Kit.block(model, "ashlar", Vector3.new(2.2, 2, 0.35), at(cf, 0, 5.8, 0.775), stone, "decor")
	for _, sx in { -0.925, 0.925 } do
		Kit.block(model, "ashlar", Vector3.new(0.35, 2, 1.9), at(cf, sx, 5.8, 0), Build.vary(stone, 0.04), "decor")
	end
	Kit.block(model, "ashlar", Vector3.new(2.4, 0.3, 2.1), at(cf, 0, 6.95, 0), stone, "decor")
	-- A little slate roof, ridge front to back, and a stone cross on its gable.
	local rise, halfSpan = 0.75, 1.35
	local slope = math.atan2(rise, halfSpan)
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"slateRoof",
			Vector3.new(math.sqrt(rise * rise + halfSpan * halfSpan) + 0.1, 0.18, 2.5),
			at(cf, side * halfSpan / 2, 7.1 + rise / 2 + 0.09, 0) * CFrame.Angles(0, 0, -side * slope),
			Build.vary(rgb(84, 82, 80), 0.05),
			"decor"
		)
	end
	Kit.block(model, "ashlar", Vector3.new(0.15, 0.8, 0.15), at(cf, 0, 8.25, -1.05), stone, "decor")
	Kit.block(model, "ashlar", Vector3.new(0.5, 0.15, 0.15), at(cf, 0, 8.4, -1.05), stone, "decor")
	-- The saint, the candle and the flowers.
	Kit.block(model, "plaster", Vector3.new(0.55, 1.2, 0.45), at(cf, 0, 5.4, 0.3), rgb(196, 188, 170), "decor")
	Kit.piece(model, "ball", "plaster", Vector3.one * 0.45, at(cf, 0, 6.22, 0.3), rgb(196, 188, 170), "decor")
	Kit.drum(model, M.SmoothPlastic, 0.35, 0.18, at(cf, 0.55, 4.98, -0.45), rgb(232, 222, 196), "decor")
	local flame = Kit.piece(model, "ball", M.Neon, Vector3.one * 0.12, at(cf, 0.55, 5.22, -0.45), kc.glass, "decor")
	Kit.light(flame, 8, 0.8)
	for i, color in { rgb(176, 48, 44), rgb(226, 214, 170), rgb(206, 170, 60) } do
		Kit.piece(model, "ball", M.Fabric, Vector3.one * 0.3, at(cf, -0.6 + i * 0.3, 0.45, -1.35), color, "decor")
	end
	Kit.block(model, M.LeafyGrass, Vector3.new(3.3, 0.05, 1.2), at(cf, 0.2, 0.32, 1.1), rgb(74, 94, 50), "decor")
end

-- A weathered milestone at (x, z), its face to the road (+X of it).
local function milestone(parent: Instance, x: number, z: number)
	local model = Build.model("Milestone", parent)
	local cf = CFrame.new(x, Ground.heightAt(x, z), z)
		* CFrame.Angles(0, Kit.faceYaw(x, z, 0, z), 0)
		* CFrame.Angles(0.05, 0, 0.08)
	local stone = Build.vary(rgb(146, 140, 126), 0.05)
	Kit.block(model, "ashlar", Vector3.new(1.3, 2.4, 0.8), at(cf, 0, 0.8, 0), stone, "decor")
	Kit.piece(
		model,
		"cylinder",
		"ashlar",
		Vector3.new(0.8, 1.3, 1.3),
		at(cf, 0, 2, 0) * CFrame.Angles(0, math.pi / 2, 0),
		stone,
		"decor"
	)
	for i = 0, 1 do
		Kit.block(
			model,
			M.Slate,
			Vector3.new(0.7, 0.12, 0.04),
			at(cf, 0, 1.75 - i * 0.35, -0.41),
			rgb(70, 68, 64),
			"decor"
		)
	end
	Kit.block(model, M.LeafyGrass, Vector3.new(1.1, 0.5, 0.05), at(cf, 0.05, 2.2, 0.42), rgb(74, 94, 50), "decor")
end

function OutsideField.build(map: Instance)
	local model = Build.model("Field", map)
	fieldEdges(model)
	arrows(model)
	fences(model)
	shrine(model, 0, -207)
	milestone(model, -15, -176)
end

return OutsideField
