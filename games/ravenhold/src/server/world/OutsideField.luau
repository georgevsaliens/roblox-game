--!strict
-- The land outside the walls: farmland in a siege. The fighting ground
-- before the gate stays open and flat. At its edges: anti-cavalry stakes and
-- stones (WorldPlan's FIELD_PROPS), a dry-stone wall on the west with a
-- walled corner holding a burnt-out hut and a burnt haystack, a hedge on the
-- east with a broken wattle fence, hay and a wrecked cart, boulders heaped at
-- the walls' ends and spent arrows in the turf. The cart roads have wheel ruts
-- with puddles, loose stones on the shoulders and overgrown drains.
-- Beyond the river, between the bank and the roads to the camps
-- (Kit.farmland), lie fields closed by hedgerows with lone oaks, dry-stone
-- walls, wattle and five-barred gates: bare ridge-and-furrow ploughland,
-- young green corn in rows, standing golden wheat, a reaped field of stubble
-- with stooks, a farmstead with a longhouse and a barn, a post mill on the hill
-- to the east, split-rail fences on the fields' side of the roads, a
-- wayside shrine in the fork and a milestone by the bridge. Everything that
-- collides keeps off the roads (`free`, and WorldPlan.fieldClear on the
-- field); ruts, ditches and crops are walked through.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)
local OutsideTrees = require(script.Parent.OutsideTrees)

local OutsideField = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors

local HAY = rgb(196, 166, 98)
local FLETCH_RAVENHOLD = rgb(214, 206, 190)
local FLETCH_INVADER = rgb(30, 28, 28)

-- Fences stand this far from the road's centre line (the corridor is 12;
-- the ditch runs between them and the road).
local FENCE_OFFSET = 17.5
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
	local y = Kit.groundUnder(x, z, 2)
	Kit.piece(parent, "ball", "thatch", Vector3.one * 5.4, CFrame.new(x, y + 0.9, z), hay, "shade")
	Kit.piece(
		parent,
		"ball",
		"thatch",
		Vector3.one * 3.2,
		CFrame.new(x + 0.3, y + 3.4, z - 0.2),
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
	-- Hay in the east corner, a broken cart and some stones on the bank.
	local hay = Build.model("Hay", parent)
	local clear = WorldPlan.fieldClear
	for i, b in { { 105, -95, 30 }, { 104, -99.5, 110 }, { 108.5, -97, 75 } } do
		if clear(b[1], b[2], 2) then
			local height = bale(hay, b[1], b[2], b[3], 0)
			if i == 1 then
				bale(hay, b[1] - 0.6, b[2] + 0.4, b[3] + 10, height) -- one stacked on the first
			end
		end
	end
	if clear(112, -100, 3) then
		haystack(hay, 112, -100)
	end
	if clear(100, -114, 5) then
		wreckedCart(parent, CFrame.new(100, Ground.heightAt(100, -114), -114) * CFrame.Angles(0, math.rad(200), 0))
	end
	local stones = Build.model("Stones", parent)
	local banks = {
		{ -80, -123, 1.8 },
		{ -52, -124, 1.3 },
		{ 55, -123.5, 1.6 },
		{ 84, -122, 2.1 },
		{ -124, -68, 2 },
		-- Boulders cleared off the fields, heaped at the walls' ends.
		{ -126, -57.5, 2.8 },
		{ -101, -101.5, 2.2 },
		{ 126, -57, 2.6 },
		{ 98.5, -109.5, 2.3 },
	}
	for _, s in banks do
		if clear(s[1], s[2], 2) then
			Kit.rock(stones, s[1], s[2], s[3], Kit.yaw(), true)
		end
	end
	-- Small stones where the knights fight: people pass through them.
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
	for _, pad in MapLayout.PADS do
		if near(pad.position, 4) then
			return false
		end
	end
	return not near(MapLayout.SALLY_PORT_OUTSIDE, 6)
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
	while clusters < 16 and tries < 400 do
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
	-- Only on the fields' side: the far side of the road is open hillside.
	if not Kit.farmland(x, z) then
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

---------------------------------------------------------------------------
-- Farmland: where things may stand, and frames that follow the ground.

local FIELD_STONE = rgb(132, 127, 117)
local WATTLE = rgb(98, 84, 66)
local HEDGE = { rgb(66, 78, 46), rgb(72, 82, 50), rgb(78, 86, 54) }
local HEDGE_CORE = rgb(62, 72, 44)
local DITCH_MUD = rgb(79, 72, 56)
local WATER = rgb(67, 75, 72)
local BANK = rgb(86, 94, 58)
local RUT = rgb(83, 71, 55)
local GRAVEL = rgb(120, 112, 99)
local FURROW, RIDGE = rgb(74, 63, 51), rgb(106, 92, 72)
local YOUNG_CORN = rgb(92, 106, 60)
local WHEAT = rgb(170, 146, 92)
local STUBBLE = rgb(146, 128, 86)
local STOOK = rgb(162, 138, 88)
local CHAR, ASH = rgb(44, 39, 35), rgb(74, 71, 67)
local SOOTY = rgb(96, 90, 84)
local PLASTER = rgb(170, 162, 146)
local THATCH = rgb(112, 98, 68)
local SAILCLOTH = rgb(170, 160, 140)

-- True if a thing of radius r at (x, z) keeps off the roads, the river and
-- the bridge, the camps, and (on the field) every pad, doorway and the walls.
local function free(x: number, z: number, r: number): boolean
	if WorldPlan.distanceToRoads(x, z) < WorldPlan.ROAD_HALF_WIDTH + r + 0.5 then
		return false
	end
	local river, bridge = MapLayout.RIVER, MapLayout.BRIDGE
	if z > river.minZ - 3 - r and z < river.maxZ + 1 + r then
		return false
	end
	if math.abs(x) < 18 + r and z > bridge.minZ - 6 - r and z < bridge.maxZ + 6 + r then
		return false
	end
	for _, spawn in { MapLayout.ENEMY_SPAWNS.west, MapLayout.ENEMY_SPAWNS.east } do
		local dx, dz = x - spawn.x, z - spawn.z
		if dx * dx + dz * dz < (WorldPlan.CAMP_RADIUS + 3 + r) ^ 2 then
			return false
		end
	end
	if z > MapLayout.FIELD.minZ - 2 then
		return WorldPlan.fieldClear(x, z, r)
	end
	return true
end

-- A frame on the ground from (ax, az) to (bx, bz): centred midway, its -Z
-- toward b and tilted with the slope between the two ends. Also its length.
local function groundSpan(ax: number, az: number, bx: number, bz: number): (CFrame, number)
	local a = Vector3.new(ax, Ground.heightAt(ax, az), az)
	local b = Vector3.new(bx, Ground.heightAt(bx, bz), bz)
	return CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
end

-- How far the ground at the middle of a span lies below the straight line
-- between its ends (0 if above), so a flat piece can be dropped to meet it.
local function dip(ax: number, az: number, bx: number, bz: number): number
	local line = (Ground.heightAt(ax, az) + Ground.heightAt(bx, bz)) / 2
	return math.min(0, Ground.heightAt((ax + bx) / 2, (az + bz) / 2) - line)
end

---------------------------------------------------------------------------
-- Field boundaries: dry-stone walls, hedgerows, wattle hurdles and gates.

export type Boundary = "wall" | "hedge" | "wattle"

local SECTION: { [string]: number } = { wall = 8, hedge = 6.5, wattle = 6 }

-- A dry-stone wall section along cf's Z: a battered body, a narrower upper
-- course and a coping of rough stones on edge. A tumbled one is a low stump
-- with its stones fallen into the grass beside it.
local function wallSection(parent: Instance, cf: CFrame, length: number, tumbled: boolean)
	local stone = Build.vary(FIELD_STONE, 0.03)
	if tumbled then
		Kit.block(parent, "rubble", Vector3.new(2, 1.3, length * 0.9), at(cf, 0, 0.25, 0), stone)
		for i = 1, 3 do
			local side = if i % 2 == 0 then 1 else -1
			Kit.block(
				parent,
				"rubble",
				Vector3.new(Kit.range(0.8, 1.3), Kit.range(0.5, 0.8), Kit.range(0.9, 1.4)),
				at(cf, side * Kit.range(1.6, 2.8), 0.2, Kit.range(-length / 2, length / 2))
					* CFrame.Angles(Kit.range(-0.3, 0.3), Kit.yaw(), Kit.range(-0.3, 0.3)),
				Build.vary(stone, 0.03),
				"decor"
			)
		end
		return
	end
	Kit.block(parent, "rubble", Vector3.new(2, 2.4, length + 0.1), at(cf, 0, 0.8, 0), stone)
	Kit.block(parent, "rubble", Vector3.new(1.5, 0.8, length + 0.05), at(cf, 0, 2.4, 0), Build.vary(stone, 0.02))
	-- Keep the load-bearing wall continuous. Stand individual coping
	-- stones on edge with different pitches and depths of bedding.
	local coping = Build.vary(Color3.new(stone.R * 0.92, stone.G * 0.92, stone.B * 0.92), 0.02)
	local count = math.max(1, math.round(length / 1.35))
	local span = length / count
	for i = 1, count do
		local lean = math.noise(cf.X * 0.7, cf.Z * 0.7, i * 0.37)
		local h = 0.74 + 0.56 * lean
		Kit.block(
			parent,
			"rubble",
			Vector3.new(1.12 + lean * 0.4, h, span * 0.97),
			at(cf, lean * 0.22, 2.64 + h / 2, (i - 0.5) * span - length / 2)
				* CFrame.Angles(0.28 * lean, -0.22 * lean, 0.14 * lean),
			coping:Lerp(stone, math.abs(lean)),
			"decor"
		)
	end
end

-- Stagger the bushes across the boundary, with taller stretches
-- separated by low, thin growth. Only the fallback needs a solid core.
local function hedgeSection(parent: Instance, cf: CFrame, length: number)
	local core = Build.vary(HEDGE_CORE, 0.05)
	local growth = math.noise(cf.X / 24, cf.Z / 24, 7.4)
	local placed = false
	local count = math.max(2, math.round(length / 2.6))
	for i = 0, count - 1 do
		local z = -length / 2 + (i + 0.5) * length / count
		local side = if i % 2 == 0 then -0.8 else 0.8
		local base = at(cf, side + Kit.range(-0.3, 0.3), -0.4, z) * CFrame.Angles(0, Kit.yaw(), 0)
		if Kit.asset("Bush", parent, base, Kit.range(3.6, 5.2) + growth * 3) then
			placed = true
		else
			break
		end
	end
	if placed then
		return
	end
	local turn = CFrame.Angles(0, math.pi / 2, 0)
	Kit.piece(
		parent,
		"cylinder",
		M.LeafyGrass,
		Vector3.new(length + 1.2, 3.4, 3.4),
		at(cf, 0, 1.1, 0) * turn,
		core,
		"shade"
	)
	local green = Kit.pick(HEDGE)
	local d = Kit.range(4.2, 4.8)
	Kit.piece(
		parent,
		"cylinder",
		M.LeafyGrass,
		Vector3.new(length + 1.4, d, d),
		at(cf, Kit.range(-0.3, 0.3), d / 2 - 0.4, 0) * turn,
		Build.vary(green, 0.05),
		"shade"
	)
	Kit.piece(
		parent,
		"cylinder",
		M.LeafyGrass,
		Vector3.new(length * Kit.range(0.5, 0.8), 3, 3),
		at(cf, Kit.range(-0.6, 0.6), d - 0.4, Kit.range(-1, 1)) * turn,
		Build.vary(green, 0.07),
		"shade"
	)
end

-- A wattle hurdle along cf's Z with a stake at its +Z end. A fallen one lies
-- in the grass, knocked over.
local function wattleSection(parent: Instance, cf: CFrame, length: number, fallen: boolean)
	local wood = Build.vary(WATTLE, 0.05)
	if fallen then
		Kit.block(
			parent,
			"bark",
			Vector3.new(0.3, 3, length),
			at(cf, 1.6, 0.17, 0) * CFrame.Angles(0, Kit.range(-0.15, 0.15), math.pi / 2 - 0.06),
			wood,
			"decor"
		)
		Kit.block(
			parent,
			"beam",
			Vector3.new(0.3, 3.6, 0.3),
			at(cf, 0.5, 1, length / 2) * CFrame.Angles(0, 0, -0.5),
			kc.darkTimber,
			"decor"
		)
		return
	end
	Kit.block(parent, "bark", Vector3.new(0.3, 3, length), at(cf, 0, 1.2, 0), wood, "shade")
	Kit.block(parent, "beam", Vector3.new(0.3, 3.8, 0.3), at(cf, 0, 1.5, length / 2), kc.darkTimber, "shade")
end

-- A five-barred field gate across cf's Z between two posts, standing open
-- `swing` radians on its hinge post at +Z.
local function gate(parent: Instance, cf: CFrame, swing: number)
	local model = Build.model("FieldGate", parent)
	local wood = Build.vary(kc.timber, 0.05)
	for _, z in { -2.9, 2.9 } do
		Kit.block(model, "beam", Vector3.new(0.7, 4.8, 0.7), at(cf, 0, 1.6, z), kc.darkTimber)
	end
	local leaf = at(cf, 0, 0, 2.5) * CFrame.Angles(0, swing, 0) * CFrame.new(0, 0, -2.4)
	for i = 0, 4 do
		Kit.block(model, "beam", Vector3.new(0.18, 0.3, 4.8), at(leaf, 0, 0.7 + i * 0.62, 0), wood, "decor")
	end
	Kit.block(model, "beam", Vector3.new(0.22, 3.1, 0.3), at(leaf, 0, 1.95, -2.25), wood, "decor")
	Kit.beam(
		model,
		leaf:PointToWorldSpace(Vector3.new(0, 0.7, 2.2)),
		leaf:PointToWorldSpace(Vector3.new(0, 3.2, -2.1)),
		0.22,
		"beam",
		wood,
		"decor"
	)
end

-- A field boundary of one kind along the polyline `points` ({x, z} pairs),
-- in sections that follow the ground. Sections that would stand on a road,
-- the river or a camp are left out, so the boundary breaks there. `gates`
-- lists distances along it where a section is a field gate instead; `ruin`
-- is the chance that a section is tumbled or knocked flat.
local function boundary(parent: Instance, kind: Boundary, points: { { number } }, gates: { number }?, ruin: number?)
	local model =
		Build.model(if kind == "wall" then "FieldWall" elseif kind == "hedge" then "Hedgerow" else "Wattle", parent)
	local walked = 0
	local open = gates or {}
	for i = 1, #points - 1 do
		local p, q = points[i], points[i + 1]
		local dx, dz = q[1] - p[1], q[2] - p[2]
		local length = math.sqrt(dx * dx + dz * dz)
		local n = math.max(1, math.ceil(length / SECTION[kind]))
		for k = 0, n - 1 do
			local ax, az = p[1] + dx * k / n, p[2] + dz * k / n
			local bx, bz = p[1] + dx * (k + 1) / n, p[2] + dz * (k + 1) / n
			local mx, mz = (ax + bx) / 2, (az + bz) / 2
			local at0 = walked + length * k / n
			local isGate = false
			for _, d in open do
				if d >= at0 and d < at0 + length / n then
					isGate = true
				end
			end
			if free(ax, az, 1.2) and free(bx, bz, 1.2) and free(mx, mz, 1.2) then
				local cf, span = groundSpan(ax, az, bx, bz)
				cf = cf * CFrame.new(0, dip(ax, az, bx, bz), 0)
				if isGate then
					gate(model, cf, Kit.range(0.2, 1.3))
				elseif kind == "wall" then
					wallSection(model, cf, span, Kit.chance(ruin or 0.14))
				elseif kind == "hedge" then
					hedgeSection(model, cf, span)
				else
					wattleSection(model, cf, span, Kit.chance(ruin or 0.12))
				end
			end
		end
		walked += length
	end
end

---------------------------------------------------------------------------
-- The roads: wheel ruts with puddles, and drainage ditches beside them.

-- Calls `each(cf, length)` for pieces of about `step` studs along a road
-- segment from a to b, offset `offset` to one side (+1 left, -1 right).
local function along(a: MapLayout.Point, b: MapLayout.Point, offset: number, step: number, each: (CFrame, number) -> ())
	local dx, dz = b.x - a.x, b.z - a.z
	local length = math.sqrt(dx * dx + dz * dz)
	local ux, uz = dx / length, dz / length
	local nx, nz = -uz, ux
	local n = math.max(1, math.round(length / step))
	for k = 0, n - 1 do
		local t0, t1 = length * k / n, length * (k + 1) / n
		local ax, az = a.x + ux * t0 + nx * offset, a.z + uz * t0 + nz * offset
		local bx, bz = a.x + ux * t1 + nx * offset, a.z + uz * t1 + nz * offset
		local cf, span = groundSpan(ax, az, bx, bz)
		each(cf, span)
	end
end

-- True where the road is plain road: not on the bridge or its ramps, and
-- not in a camp (the camps lay their own ground).
local function openRoad(x: number, z: number): boolean
	local bridge = MapLayout.BRIDGE
	if math.abs(x) < 12 and z > bridge.minZ - 5 and z < bridge.maxZ + 3 then
		return false
	end
	for _, spawn in { MapLayout.ENEMY_SPAWNS.west, MapLayout.ENEMY_SPAWNS.east } do
		local dx, dz = x - spawn.x, z - spawn.z
		if dx * dx + dz * dz < (WorldPlan.CAMP_RADIUS - 4) ^ 2 then
			return false
		end
	end
	return z < MapLayout.GATE_FRONT.z - 10
end

-- Thin translucent stains taper at both ends. The terrain texture
-- shows through the tint, including at the joins between wheel marks.
local function stain(parent: Instance, cf: CFrame, width: number, length: number, color: Color3, opacity: number)
	local part = Kit.block(parent, M.SmoothPlastic, Vector3.new(width, 0.12, length), cf, color, "decor")
	part.Transparency = 1 - opacity
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local function puddle(parent: Instance, cf: CFrame, size: number)
	local offset = Vector3.new(Kit.range(-0.4, 0.4), 0, Kit.range(0.5, 1)) * size
	for k, centre in { Vector3.zero, offset } do
		local d = size * (if k == 1 then 1 else Kit.range(0.6, 0.85))
		local flat = cf * CFrame.new(centre)
		stain(parent, flat, d + 0.5, d * 1.65 + 0.6, Build.vary(RUT, 0.04), 0.55)
		local water = stain(parent, at(flat, 0, 0.025, 0), d, d * 1.65, WATER, 0.68)
		water.Reflectance = 0.15
	end
end

-- Keep the same number and order of random draws here and in the
-- ditches: the farm and forest colliders share the outside stream.
local function ruts(parent: Instance)
	local model = Build.model("Ruts", parent)
	local done: { [string]: boolean } = {}
	for _, route in { MapLayout.ROUTES.west, MapLayout.ROUTES.east } do
		for i = 1, #route - 1 do
			local a, b = route[i], route[i + 1]
			local key = `{a.x},{a.z},{b.x},{b.z}`
			if not done[key] then
				done[key] = true
				along(a, b, 0, 12, function(cf: CFrame, length: number)
					local centre = cf.Position
					if not openRoad(centre.X, centre.Z) then
						return
					end
					if Kit.chance(0.6) then
						-- Wagon wheels kick loose stone to either shoulder.
						local size = Kit.range(0.35, 0.95)
						local depth = size * Kit.range(0.5, 0.9)
						local x = Kit.range(-1, 1)
						local chip = at(cf, math.sign(x) * 5.8 + x * 2.8, 0, Kit.range(-4, 4))
							* CFrame.Angles(x * 0.3, Kit.yaw(), -0.25)
						Kit.block(
							model,
							"rock",
							Vector3.new(size, size * 0.32, depth),
							chip,
							Build.vary(GRAVEL, 0.09),
							"decor"
						)
					end
					for _, side in { -1, 1 } do
						if Kit.chance(0.92) then
							local width = Kit.range(0.38, 0.67)
							local run = length * Kit.range(0.75, 1.15)
							local track = at(cf, side * 2.2 + Kit.range(-0.16, 0.16), -0.01, 0)
								* CFrame.Angles(0, Kit.range(-0.03, 0.03), 0)
							stain(model, track, width, run, Build.vary(RUT, 0.05), 0.43)
						end
					end
					if Kit.chance(0.25) then
						puddle(
							model,
							at(cf, Kit.pick({ -2.2, 2.2 }), 0.04, Kit.range(-length / 3, length / 3)),
							Kit.range(1.2, 2)
						)
					end
				end)
			end
		end
	end
end

-- Water collects in pockets between the roots. Break up the line
-- of the ditch with stretches of bare grass and clumps of low scrub.
local function ditch(parent: Instance, a: MapLayout.Point, b: MapLayout.Point, side: number)
	along(a, b, side * 14.4, 10, function(cf: CFrame, length: number)
		local centre = cf.Position
		if not free(centre.X, centre.Z, 0.7) or not openRoad(centre.X, centre.Z) then
			return
		end
		local width = Kit.range(1.4, 2.2)
		local turn = Kit.range(-0.13, 0.13)
		local bed = cf * CFrame.Angles(0, turn, 0)
		local soil = Build.vary(DITCH_MUD, 0.05)
		if Kit.chance(0.45) then
			stain(parent, bed, width, length, soil, 0.48)
			local w = Kit.range(0.6, 1)
			local run = length * Kit.range(0.3, 0.65)
			local water = stain(parent, at(bed, 0, 0.03, Kit.range(-1, 1)), w, run, WATER, 0.6)
			water.Reflectance = 0.15
		end
		local green = Build.vary(BANK, 0.05)
		local growth = math.noise(centre.X / 23, centre.Z / 23, 4.7)
		if growth > -0.09 then
			local base = at(bed, -side * 1.6, -0.32, turn * 22) * CFrame.Angles(0, turn * 18, 0)
			local height = width + growth * 2
			if not Kit.asset("Bush", parent, base, height) then
				Kit.piece(
					parent,
					"ball",
					M.LeafyGrass,
					Vector3.one * height,
					at(base, 0, height / 3, 0),
					green,
					"decor"
				)
			end
		end
	end)
end

local function ditches(parent: Instance)
	local model = Build.model("Ditches", parent)
	local route = MapLayout.ROUTES.west
	-- The road from the bridge to the gate, both sides.
	for i = 6, 7 do
		ditch(model, route[i], route[i + 1], 1)
		ditch(model, route[i], route[i + 1], -1)
	end
	-- The ladder roads, on their outer side; the camp roads on the fields' side.
	-- +1 is the left of travel: away from the castle on the west ladder road
	-- and toward the river on the west camp road; mirrored in the east.
	for _, side in
		{
			{ ladder = MapLayout.LADDER_ROUTES.west, camp = MapLayout.ROUTES.west, outer = 1 },
			{ ladder = MapLayout.LADDER_ROUTES.east, camp = MapLayout.ROUTES.east, outer = -1 },
		}
	do
		local ladder, camp, outer = side.ladder, side.camp, side.outer
		for i = 1, 2 do
			ditch(model, ladder[i], ladder[i + 1], outer)
		end
		for i = 1, 3 do
			ditch(model, camp[i], camp[i + 1], outer)
		end
	end
end

---------------------------------------------------------------------------
-- What grows in the fields.

-- Long strips `pitch` wide running north from the river side (zs) across
-- x0..x1 until they meet the road, a camp or the hills' edge (zn), in pieces
-- about PIECE long that follow the ground. `lay(cf, length, strip)` lays one
-- piece: cf on the ground at its middle, -Z running north.
local PIECE = 16

local function strips(
	x0: number,
	x1: number,
	zs: number,
	zn: number,
	pitch: number,
	lay: (CFrame, number, number) -> ()
)
	local strip = 0
	for x = x0 + pitch / 2, x1 - pitch / 2, pitch do
		strip += 1
		local z = zs
		while z > zn do
			local z2 = math.max(z - PIECE, zn)
			if not (free(x, z, 2.5) and free(x, z2, 2.5)) then
				break
			end
			local cf, length = groundSpan(x, z, x, z2)
			lay(cf * CFrame.new(0, dip(x, z, x, z2), 0), length + 0.1, strip)
			z = z2
		end
	end
end

-- The bare soil of one strip, and a rounded ridge down its middle, so the
-- furrows between the ridges fall into shade.
local function ridgeAndFurrow(parent: Instance, cf: CFrame, length: number, pitch: number)
	Kit.block(
		parent,
		M.Ground,
		Vector3.new(pitch - 0.05, 0.3, length),
		at(cf, 0, -0.08, 0),
		Build.vary(FURROW, 0.03),
		"decor"
	)
	Kit.piece(
		parent,
		"cylinder",
		M.Ground,
		Vector3.new(length, pitch * 0.7, pitch * 0.7),
		at(cf, 0, 0.45 - pitch * 0.35, 0) * CFrame.Angles(0, math.pi / 2, 0),
		Build.vary(RIDGE, 0.03),
		"decor"
	)
end

-- Bare ploughland: ridge and furrow, 4 to a strip.
local function ploughed(parent: Instance, x0: number, x1: number, zs: number, zn: number)
	local model = Build.model("Ploughland", parent)
	strips(x0, x1, zs, zn, 4, function(cf: CFrame, length: number)
		ridgeAndFurrow(model, cf, length, 4)
	end)
end

-- Young corn: ridge and furrow with a line of green shoots along each ridge.
local function youngCorn(parent: Instance)
	local model = Build.model("YoungCorn", parent)
	local corn = Ground.CORN
	strips(corn.minX, corn.maxX, corn.maxZ, corn.minZ, 4, function(cf: CFrame, length: number)
		ridgeAndFurrow(model, cf, length, 4)
		local growth = math.noise(cf.X / 12, cf.Z / 18, 2.8)
		Kit.piece(
			model,
			"cylinder",
			M.Grass,
			Vector3.new(length - 0.4, 1.3, 1.3),
			at(cf, 0, 0.18 + growth * 0.4, 0) * CFrame.Angles(0, math.pi / 2, 0),
			Build.vary(YOUNG_CORN, 0.04),
			"decor"
		)
	end)
end

-- Standing wheat in rows 3 apart: a bed of soil and a long band of ripe
-- corn about chest high, broken now and then where it was trampled.
local function wheat(parent: Instance, x0: number, x1: number, zs: number, zn: number)
	local model = Build.model("Wheat", parent)
	strips(x0, x1, zs, zn, 3, function(cf: CFrame, length: number)
		Kit.block(
			model,
			M.Ground,
			Vector3.new(2.95, 0.3, length),
			at(cf, 0, -0.08, 0),
			Build.vary(FURROW, 0.03),
			"decor"
		)
		local cut = if Kit.chance(0.12) then Kit.range(0.5, 0.8) else 1
		-- Stagger the heads in the direction of the wind. Short runs
		-- tip together where rain has beaten the crop down.
		local height = Kit.range(1.9, 2.4)
		local straw = Build.vary(WHEAT, 0.035)
		local count = math.ceil(length * cut / 2.4)
		local run = length * cut / count
		for i = 1, count do
			local z = length / 2 - (i - 0.5) * run
			local bend = math.noise(cf.X / 8, (cf.Z + z) / 7, 3.3)
			for _, side in { -1, 1 } do
				local tuft = math.noise(cf.X + 0.45 * side, (cf.Z + z) * 0.7, 2.5)
				local h = height + bend * 0.9 + tuft * 0.68
				local foot = at(cf, 0.65 * side - 0.18, -0.25, z + tuft * 0.36)
					* CFrame.Angles(0.32 * tuft, 0.19 * tuft, -0.16 + bend * 0.28)
				Kit.block(
					model,
					M.Grass,
					Vector3.new(1.35, h, run + 0.1),
					at(foot, 0, h / 2, 0),
					straw:Lerp(STOOK, math.abs(tuft)),
					"decor"
				)
			end
		end
	end)
end

-- A stook: three sheaves of corn stood leaning together, ears up.
local function stook(parent: Instance, x: number, z: number)
	local y = Kit.groundUnder(x, z, 0.8)
	local color = Build.vary(STOOK, 0.05)
	local yaw = Kit.yaw()
	for k = 0, 2 do
		local a = yaw + k * math.pi * 2 / 3
		local foot = CFrame.new(x, y, z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 0.55)
		Kit.block(
			parent,
			"thatch",
			Vector3.new(0.75, 2.6, 0.75),
			foot * CFrame.Angles(-0.28, 0, 0) * CFrame.new(0, 1.2, 0),
			Build.vary(color, 0.03),
			"decor"
		)
	end
end

-- A reaped field: rows of pale stubble 3.5 apart, with stooks stood along
-- every other row.
local function stubble(parent: Instance, x0: number, x1: number, zs: number, zn: number)
	local model = Build.model("Stubble", parent)
	strips(x0, x1, zs, zn, 3.5, function(cf: CFrame, length: number, strip: number)
		Kit.block(
			model,
			M.Ground,
			Vector3.new(3.45, 0.3, length),
			at(cf, 0, -0.08, 0),
			Build.vary(RIDGE, 0.03),
			"decor"
		)
		Kit.block(
			model,
			M.Grass,
			Vector3.new(2.4, 0.3, length - 0.3),
			at(cf, 0, 0.15, 0),
			Build.vary(STUBBLE, 0.04),
			"decor"
		)
		if strip % 2 == 0 then
			for t = -length / 2 + 3, length / 2 - 3, 7 do
				local p = cf:PointToWorldSpace(Vector3.new(Kit.range(-0.3, 0.3), 0, t + Kit.range(-1, 1)))
				if free(p.X, p.Z, 1) and Kit.chance(0.85) then
					stook(model, p.X, p.Z)
				end
			end
		end
	end)
end

-- Hedgerow oaks: a lone tree every so often along a hedge.
local function hedgeTrees(parent: Instance, spots: { { number } })
	local model = Build.model("HedgerowOaks", parent)
	for _, s in spots do
		if free(s[1], s[2], 2) then
			OutsideTrees.oakAt(model, s[1], s[2], Kit.range(22, 28))
		end
	end
end

---------------------------------------------------------------------------
-- Ruin and buildings.

-- A haystack burnt down to a charred heap in a ring of ash, a few
-- unburnt wisps at its edge and a thin smoke still rising.
local function burntHaystack(parent: Instance, x: number, z: number)
	local model = Build.model("BurntHaystack", parent)
	local y = Ground.heightAt(x, z)
	Kit.drum(model, M.Slate, 0.2, 9, CFrame.new(x, y + 0.02, z), ASH, "decor")
	local heap = Kit.piece(model, "ball", M.Ground, Vector3.one * 4.6, CFrame.new(x, y - 1, z), CHAR, "decor")
	Kit.smoke(heap, 3, 0.08)
	for i = 0, 2 do
		local a = i * 2.1 + Kit.range(-0.3, 0.3)
		Kit.block(
			model,
			"thatch",
			Vector3.new(1.6, 0.2, 0.7),
			CFrame.new(x + math.cos(a) * 3, y + 0.1, z + math.sin(a) * 3) * CFrame.Angles(0, -a, 0),
			Build.vary(STOOK, 0.06),
			"decor"
		)
	end
end

-- A peasant's hut burnt out: the stone footing standing, blackened along
-- its top, two charred corner posts and the stump of a third, the ridge
-- beam fallen across the floor, the thatch a charred heap, ash and a
-- door lying in front (-Z).
local function burntHut(parent: Instance, cf: CFrame)
	local model = Build.model("BurntHut", parent)
	local w, d = 8, 6
	for _, side in { -1, 1 } do
		Kit.block(model, "rubble", Vector3.new(0.9, 1.2, d), at(cf, side * w / 2, 0.3, 0), SOOTY)
		Kit.block(model, "rubble", Vector3.new(w, 1.2, 0.9), at(cf, 0, 0.3, side * d / 2), SOOTY)
	end
	Kit.block(model, M.Slate, Vector3.new(w - 0.9, 0.2, d - 0.9), at(cf, 0, 0.04, 0), ASH, "decor")
	for _, post in { { -1, -1, 5.2 }, { 1, 1, 4.4 }, { 1, -1, 1.6 } } do
		Kit.block(
			model,
			"beam",
			Vector3.new(0.6, post[3], 0.6),
			at(cf, post[1] * (w / 2 - 0.1), post[3] / 2, post[2] * (d / 2 - 0.1)) * CFrame.Angles(0, 0, post[1] * 0.04),
			CHAR,
			"decor"
		)
	end
	Kit.beam(
		model,
		cf:PointToWorldSpace(Vector3.new(-3.8, 4.6, -2.9)),
		cf:PointToWorldSpace(Vector3.new(2.6, 0.3, 1.8)),
		0.5,
		"beam",
		CHAR,
		"decor"
	)
	local heap = Kit.block(
		model,
		M.Ground,
		Vector3.new(5, 0.9, 3.4),
		at(cf, 0.6, 0.3, 0.4) * CFrame.Angles(0, 0.3, 0.06),
		rgb(56, 48, 40),
		"decor"
	)
	Kit.smoke(heap, 2, 0.06)
	Kit.block(
		model,
		"planks",
		Vector3.new(2.6, 0.2, 4.6),
		at(cf, -1, 0.12, -d / 2 - 2.6) * CFrame.Angles(0, 0.35, 0),
		rgb(64, 52, 42),
		"decor"
	)
end

-- A thatched roof with its ridge along cf's X at height `top`, `length`
-- long: two slabs lying on the rafter lines (rising `pitch` per stud from
-- eaves `half` out), overhanging the eaves by `over`, `thick` thick.
local function roof(
	parent: Instance,
	cf: CFrame,
	length: number,
	half: number,
	top: number,
	pitch: number,
	over: number,
	thick: number
)
	local angle = math.atan(pitch)
	local reach = half + over
	local slant = reach / math.cos(angle)
	for _, side in { -1, 1 } do
		local normal = Vector3.new(0, math.cos(angle), side * math.sin(angle))
		local mid = Vector3.new(0, top - reach / 2 * pitch, side * reach / 2) + normal * thick / 2
		Kit.block(
			parent,
			"thatch",
			Vector3.new(length, thick, slant),
			at(cf, mid.X, mid.Y, mid.Z) * CFrame.Angles(side * angle, 0, 0),
			Build.vary(THATCH, 0.04)
		)
	end
end

-- A timber-framed longhouse on a stone footing with a steep thatched roof,
-- its door to the front (-Z), smoke rising through the ridge.
local function longhouse(parent: Instance, cf: CFrame)
	local model = Build.model("Longhouse", parent)
	local w, d, wall, rise = 16, 8, 5, 6
	Kit.block(model, "rubble", Vector3.new(w + 0.6, 1.4, d + 0.6), at(cf, 0, 0.1, 0), FIELD_STONE)
	local timber = Build.vary(kc.darkTimber, 0.04)
	for _, side in { -1, 1 } do
		Kit.block(model, "plaster", Vector3.new(w, wall, 0.5), at(cf, 0, 0.8 + wall / 2, side * d / 2), PLASTER)
		Kit.block(model, "plaster", Vector3.new(0.5, wall, d), at(cf, side * w / 2, 0.8 + wall / 2, 0), PLASTER)
		Build.gable(
			model,
			at(cf, side * w / 2, 0.8 + wall, 0) * CFrame.Angles(0, math.pi / 2, 0),
			d,
			rise,
			0.5,
			PLASTER,
			M.Plaster
		)
		-- The frame: posts, a sill and a wall plate on each long side.
		for k = 0, 4 do
			Kit.block(
				model,
				"beam",
				Vector3.new(0.5, wall, 0.2),
				at(cf, -w / 2 + 0.25 + k * (w - 0.5) / 4, 0.8 + wall / 2, side * (d / 2 + 0.3)),
				timber,
				"decor"
			)
		end
		for _, y in { 0.95, 0.8 + wall - 0.15 } do
			Kit.block(model, "beam", Vector3.new(w, 0.3, 0.22), at(cf, 0, y, side * (d / 2 + 0.32)), timber, "decor")
		end
	end
	roof(model, cf, w + 1.4, d / 2, 0.8 + wall + rise, rise / (d / 2), 1, 0.9)
	local ridge = Kit.block(
		model,
		"thatch",
		Vector3.new(w + 1.4, 0.8, 1.2),
		at(cf, 0, 0.8 + wall + rise + 0.1, 0),
		Build.vary(THATCH, 0.03),
		"decor"
	)
	Kit.smoke(ridge, 2.5, 0.08)
	Kit.block(
		model,
		"planks",
		Vector3.new(2.4, 3.9, 0.2),
		at(cf, -3, 0.8 + 1.95, -d / 2 - 0.35),
		rgb(70, 58, 46),
		"decor"
	)
end

-- A plank barn with a thatched roof and wide doors to the front (-Z).
local function barn(parent: Instance, cf: CFrame)
	local model = Build.model("Barn", parent)
	local w, d, wall, rise = 10, 8, 5.5, 5
	local boards = Build.vary(kc.timber, 0.04)
	Kit.block(model, "planks", Vector3.new(w, wall, d), at(cf, 0, wall / 2 - 0.3, 0), boards)
	for _, side in { -1, 1 } do
		Build.gable(
			model,
			at(cf, side * (w / 2 - 0.25), wall - 0.3, 0) * CFrame.Angles(0, math.pi / 2, 0),
			d,
			rise,
			0.5,
			boards,
			M.WoodPlanks
		)
	end
	roof(model, cf, w + 1.2, d / 2, wall - 0.3 + rise, rise / (d / 2), 0.9, 0.8)
	Kit.block(model, "planks", Vector3.new(4.6, 4.4, 0.2), at(cf, 0, 1.9, -d / 2 - 0.1), rgb(70, 58, 46), "decor")
end

-- A small farmstead: the longhouse and the barn round a yard closed by
-- wattle on its open sides, with a haystack and a woodpile.
local function farmstead(parent: Instance, x: number, z: number, yaw: number)
	local model = Build.model("Farmstead", parent)
	local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
	local function ground(lx: number, lz: number, r: number): CFrame
		local p = frame * Vector3.new(lx, 0, lz)
		return CFrame.new(p.X, Kit.groundUnder(p.X, p.Z, r) - 0.2, p.Z) * CFrame.Angles(0, yaw, 0)
	end
	longhouse(model, ground(0, 8, 8))
	barn(model, ground(-13, -3, 5) * CFrame.Angles(0, -math.pi / 2, 0))
	local yard: { { number } } = {}
	for _, p in { { 14, 4 }, { 14, -12 }, { -6, -12 } } do
		local w = frame * Vector3.new(p[1], 0, p[2])
		table.insert(yard, { w.X, w.Z })
	end
	boundary(model, "wattle", yard)
	local stack = frame * Vector3.new(7, 0, -6)
	haystack(model, stack.X, stack.Z)
	local pile = ground(4, 3, 1)
	for i = 0, 2 do
		Kit.piece(
			model,
			"cylinder",
			"bark",
			Vector3.new(4, 0.9, 0.9),
			pile * CFrame.new(0, 0.45 + (if i == 2 then 0.8 else 0), -0.5 + (if i == 2 then 0.45 else i * 0.9)),
			Build.vary(Kit.pick(kc.bark), 0.05),
			"decor"
		)
	end
end

-- A post mill on its trestle, its sails to the front (-Z): crossed sills on
-- stone piers, quarter bars up to the main post, the weatherboarded body
-- with a pitched roof, four lattice sails with their cloths, and the tail
-- pole and steps down the back.
local function windmill(parent: Instance, x: number, z: number, yaw: number)
	local model = Build.model("Windmill", parent)
	local cf = CFrame.new(x, Kit.groundUnder(x, z, 4), z) * CFrame.Angles(0, yaw, 0)
	local wood, dark = Build.vary(kc.timber, 0.04), Build.vary(kc.darkTimber, 0.04)
	for k = 0, 1 do
		local turn = cf * CFrame.Angles(0, math.pi / 4 + k * math.pi / 2, 0)
		Kit.block(model, "beam", Vector3.new(0.8, 0.8, 9), at(turn, 0, 0.9, 0), dark)
		for _, s in { -1, 1 } do
			Kit.block(model, "rubble", Vector3.new(1.3, 1.2, 1.3), at(turn, 0, 0.1, s * 4), FIELD_STONE)
			Kit.beam(
				model,
				turn:PointToWorldSpace(Vector3.new(0, 1.2, s * 3.8)),
				turn:PointToWorldSpace(Vector3.new(0, 6.5, s * 0.4)),
				0.55,
				"beam",
				dark
			)
		end
	end
	Kit.block(model, "beam", Vector3.new(1, 9.5, 1), at(cf, 0, 5.4, 0), dark)
	local body = at(cf, 0, 14, 0)
	Kit.block(model, "planks", Vector3.new(6.5, 8, 7), body, wood)
	Build.gable(model, at(body, 0, 4, -3.5) * CFrame.Angles(0, 0, 0), 6.5, 2.6, 0.4, wood, M.WoodPlanks)
	Build.gable(model, at(body, 0, 4, 3.5), 6.5, 2.6, 0.4, wood, M.WoodPlanks)
	local angle = math.atan2(2.6, 3.25)
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"planks",
			Vector3.new(4.6, 0.3, 7.8),
			at(body, side * 1.7, 5.25, 0) * CFrame.Angles(0, 0, -side * angle),
			Build.vary(rgb(84, 86, 90), 0.03)
		)
	end
	-- The windshaft and the sails, turned a little off square.
	local hub = at(body, 0, 2, -4.2) * CFrame.Angles(0, 0, Kit.range(0, math.pi / 2))
	Kit.piece(
		model,
		"cylinder",
		"beam",
		Vector3.new(1.6, 1.1, 1.1),
		hub * CFrame.Angles(0, math.pi / 2, 0),
		dark,
		"decor"
	)
	for k = 0, 3 do
		local arm = hub * CFrame.Angles(0, 0, k * math.pi / 2)
		Kit.block(model, "beam", Vector3.new(0.4, 12, 0.4), at(arm, 0, 6, -0.5), dark, "decor")
		Kit.block(model, "beam", Vector3.new(2.4, 8, 0.15), at(arm, 1.3, 7.5, -0.5), wood, "decor")
		Kit.block(
			model,
			M.Fabric,
			Vector3.new(2.2, 7.6, 0.08),
			at(arm, 1.3, 7.5, -0.62),
			Build.vary(SAILCLOTH, 0.04),
			"decor"
		)
	end
	Kit.beam(
		model,
		body:PointToWorldSpace(Vector3.new(0, -3.6, 3.5)),
		cf:PointToWorldSpace(Vector3.new(0, 0.3, 11)),
		0.5,
		"beam",
		dark,
		"decor"
	)
	Kit.beam(
		model,
		body:PointToWorldSpace(Vector3.new(0, -4, 3.6)),
		cf:PointToWorldSpace(Vector3.new(0, 0.2, 8)),
		1.6,
		"planks",
		wood,
		"decor"
	)
end

---------------------------------------------------------------------------
-- The farmland north of the river and the field's outer edges.

-- Each field's boundaries, crops and buildings. Dividers run north from the
-- river-side boundary (zs) and stop where they meet the road or a camp.
local NORTH = -258

local function farmland(parent: Instance)
	local model = Build.model("Farmland", parent)
	-- West of the bridge: a hedgerow along the river, then fields divided by
	-- a wall, a hedge, wattle and a wall.
	boundary(model, "hedge", { { -24, -176 }, { -300, -176 } }, { 72, 142, 236 })
	boundary(model, "wall", { { -70, -177 }, { -70, NORTH } }, { 6 })
	boundary(model, "hedge", { { -135, -177 }, { -136, NORTH } })
	boundary(model, "wattle", { { -200, -177 }, { -199, NORTH } }, { 10 })
	boundary(model, "wall", { { -262, -177 }, { -262, NORTH } })
	ploughed(model, -133, -72, -180, -250)
	stubble(model, -197, -138, -180, -250)
	burntHaystack(model, -150, -188)
	farmstead(model, -230, -205, math.rad(-20))
	-- East of the bridge: a dry-stone wall along the river with gates, and
	-- fields divided by a hedge, a wall, a hedge and wattle.
	boundary(model, "wall", { { 24, -177 }, { 300, -177 } }, { 64, 134, 210 })
	boundary(model, "hedge", { { 58, -178 }, { 59, NORTH } })
	boundary(model, "wall", { { 122, -178 }, { 122, NORTH } }, { 8 })
	boundary(model, "hedge", { { 190, -178 }, { 189, NORTH } })
	boundary(model, "wattle", { { 248, -178 }, { 248, NORTH } })
	wheat(model, 61, 119, -181, -250)
	youngCorn(model)
	windmill(model, 220, -214, Kit.faceYaw(220, -214, 90, -120))
	hedgeTrees(model, {
		{ -48, -176 },
		{ -118, -176 },
		{ -136, -205 },
		{ -186, -176 },
		{ -280, -176 },
		{ 58, -196 },
		{ 189, -201 },
		{ 190, -230 },
	})
end

-- The field's outer edges: a dry-stone wall on the west and a hedge on the
-- east, with a walled corner holding a burnt-out hut and a burnt haystack,
-- and a broken wattle fence in the east corner by the wrecked cart.
local function fieldBounds(parent: Instance)
	local model = Build.model("FieldBounds", parent)
	boundary(model, "wall", { { -129, -112 }, { -129, -56 } }, { 30 })
	boundary(model, "wall", { { -129, -104 }, { -100, -104 } }, { 14 })
	boundary(model, "hedge", { { 129, -112 }, { 129, -56 } })
	boundary(model, "wattle", { { 128, -107 }, { 103, -107 } }, nil, 0.45)
	burntHut(model, CFrame.new(-114, Ground.heightAt(-114, -114), -114) * CFrame.Angles(0, math.rad(8), 0))
	burntHaystack(model, -101, -118)
end

function OutsideField.build(map: Instance)
	local model = Build.model("Field", map)
	fieldEdges(model)
	fieldBounds(model)
	arrows(model)
	ruts(model)
	ditches(model)
	farmland(model)
	fences(model)
	shrine(model, 0, -207)
	milestone(model, -15, -176)
end

return OutsideField
