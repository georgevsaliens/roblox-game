--!strict
-- The stone bridge over the river, filling MapLayout.BRIDGE. Its walking
-- surface is unchanged: a deck with its top at BRIDGE_DECK_Y, 17 studs between
-- the parapets (|x| <= 8.5), with shallow ramps down to the road at each end.
-- Under it, four low segmental arches on three piers carry the deck across the
-- water; each pier has a pointed cutwater upstream (-X) and a square buttress
-- downstream, both rising to the parapet as small refuges. Dressed voussoirs
-- and keystones ring the arches; the spandrels, piers and abutments are rubble
-- with a damp, mossy band at the waterline. Coursed ashlar parapets with
-- worn coping and a string course, newel posts with lanterns at all four
-- corners (the castle end flies Ravenhold flags), hanging lanterns over the
-- water at mid-span, ivy and moss. BridgeRiver adds the reeds and rocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local BridgeRiver = require(script.Parent.BridgeRiver)
local Kit = require(script.Parent.OutsideKit)
local Props = require(script.Parent.Props)

local Bridge = {}

local M = Enum.Material
local rgb = Build.rgb

local B = MapLayout.BRIDGE
local DECK = MapLayout.BRIDGE_DECK_Y
local WALK = 8.5 -- half the walking width: parapets start here
local KERB = 6.9 -- cobbles inside, flagstone kerbs out to WALK
local BASE = -0.2 -- underside of the deck slab
local FACE = 9.9 -- the spandrel and pier faces
local PARAPET_TOP = 3.2
local COPING_TOP = 3.6
local BED = -12 -- foundations go below the river bed (-10)

-- The water crossing: abutment faces, three piers and four equal spans.
local Z0, Z1 = -159.5, -128.5
local PIER = 2.2
local SPAN = (Z1 - Z0 - 3 * PIER) / 4
-- Segmental arches: springing just under the water (-2), crown under the deck.
local SPRING = -2.4
local CROWN = -0.85
local RING = 0.6 -- voussoir depth, radially
local VOUSSOIRS = 7
local HALF = SPAN / 2
local RISE = CROWN - SPRING
local RADIUS = (HALF * HALF + RISE * RISE) / (2 * RISE)
local SWEEP = math.asin(HALF / RADIUS) -- half the arc, either side of the crown

-- Newels: the old lamp-post footprints at both ends of each parapet.
local NEWEL_X0, NEWEL_X1 = 8.35, 10.15
local NEWEL_Z = { { -171.9, -170.1 }, { -117.9, -116.1 } }

local STONE = rgb(132, 126, 114)
local PALE = rgb(156, 150, 136)
local DAMP = rgb(66, 72, 58)

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- A box between two corners, its look and colour varied a little.
local function box(parent: Instance, look: string, a: Vector3, b: Vector3, color: Color3, mode: Kit.Mode?): BasePart
	return Kit.block(parent, look, (b - a):Abs(), CFrame.new((a + b) / 2), Build.vary(color, 0.05), mode)
end

-- Where each pier starts (its low-Z face).
local function pierStart(i: number): number
	return Z0 + i * SPAN + (i - 1) * PIER
end

---------------------------------------------------------------------------
-- The deck.

local function deck(model: Model)
	box(model, "rubble", v(-WALK, BASE, B.minZ), v(WALK, DECK - 0.2, B.maxZ), STONE)
	local length = (B.maxZ - B.minZ) / 4
	for i = 0, 3 do
		local z = B.minZ + i * length
		box(model, "cobbles", v(-KERB, DECK - 0.2, z), v(KERB, DECK, z + length), rgb(120, 112, 100))
	end
	local kerb = (B.maxZ - B.minZ) / 8
	for _, side in { -1, 1 } do
		for i = 0, 7 do
			local z = B.minZ + i * kerb
			box(model, "flagstone", v(side * KERB, DECK - 0.2, z), v(side * WALK, DECK, z + kerb), PALE)
		end
	end
	-- Ramps from the deck down to the road at each end.
	for _, ending in { { B.minZ, -1 }, { B.maxZ, 1 } } do
		local z, out = ending[1], ending[2]
		local centre = v(0, DECK / 2, z + out * 2)
		local ramp = Kit.piece(
			model,
			"wedge",
			"cobbles",
			v(WALK * 2, DECK, 4),
			CFrame.lookAt(centre, centre + v(0, 0, out)),
			rgb(120, 112, 100),
			"solid"
		)
		ramp.Name = "Ramp"
	end
end

---------------------------------------------------------------------------
-- Arches, piers and abutments.

-- One span between zA and zB: a barrel vault of full-width voussoirs (their
-- ends are the arch rings on both faces), keystones, and the spandrel fill
-- between the vault and the deck on each half.
local function span(model: Model, zA: number, zB: number)
	local zc = (zA + zB) / 2
	local centreY = CROWN - RADIUS
	local step = 2 * SWEEP / VOUSSOIRS
	local chord = 2 * (RADIUS + RING) * math.sin(step / 2) * 1.04
	for i = 0, VOUSSOIRS - 1 do
		local angle = math.pi / 2 - SWEEP + step * (i + 0.5)
		local radial = v(0, math.sin(angle), math.cos(angle))
		local position = v(0, centreY, zc) + radial * (RADIUS + RING / 2)
		Kit.block(
			model,
			"ashlar",
			v((FACE + 0.15) * 2, RING, chord),
			CFrame.fromMatrix(position, Vector3.xAxis, radial),
			Build.vary(PALE, 0.06)
		)
	end
	for _, side in { -1, 1 } do
		Kit.block(model, "ashlar", v(1.1, 0.85, 0.8), CFrame.new(side * 9.6, CROWN + 0.175, zc), Build.vary(PALE, 0.04))
	end
	-- The extrados meets the pier face here; the fill is a wedge from there
	-- up to the deck, thinning to nothing at the crown.
	local outer = RADIUS + RING
	local footY = centreY + math.sqrt(outer * outer - HALF * HALF)
	local height = BASE - footY
	for _, zP in { zA, zB } do
		local s = if zP > zc then 1 else -1
		Kit.piece(
			model,
			"wedge",
			"rubble",
			v(FACE * 2, height, HALF),
			CFrame.fromMatrix(v(0, BASE - height / 2, (zP + zc) / 2), v(-s, 0, 0), v(0, -1, 0)),
			Build.vary(STONE, 0.05),
			"solid"
		)
	end
end

-- A mossy band at the waterline round a block of the given half-sizes.
local function dampBand(model: Model, centre: Vector3, halfX: number, halfZ: number)
	Kit.block(
		model,
		"rock",
		v(halfX * 2 + 0.12, 1.1, halfZ * 2 + 0.12),
		CFrame.new(centre.X, -2.15, centre.Z),
		Build.vary(DAMP, 0.08),
		"decor"
	)
end

local function pier(model: Model, z0: number)
	local z1 = z0 + PIER
	local zc = (z0 + z1) / 2
	box(model, "rubble", v(-FACE, BED, z0), v(FACE, BASE, z1), STONE)
	dampBand(model, v(0, 0, zc), FACE, PIER / 2)
	-- Upstream: a pointed cutwater, its point square across the current.
	local side = PIER / math.sqrt(2)
	local diamond = CFrame.new(-FACE, 0, zc) * CFrame.Angles(0, math.pi / 4, 0)
	local top = COPING_TOP
	Kit.block(
		model,
		"rubble",
		v(side, top - BED, side),
		diamond * CFrame.new(0, (top + BED) / 2, 0),
		Build.vary(STONE, 0.05)
	)
	Kit.block(
		model,
		"rock",
		v(side + 0.12, 1.1, side + 0.12),
		diamond * CFrame.new(0, -2.15, 0),
		Build.vary(DAMP, 0.08),
		"decor"
	)
	Kit.block(
		model,
		"ashlar",
		v(1.85, 0.35, 1.85),
		diamond * CFrame.new(0, top + 0.175, 0),
		Build.vary(PALE, 0.04),
		"decor"
	)
	Kit.block(
		model,
		"ashlar",
		v(1.2, 0.25, 1.2),
		diamond * CFrame.new(0, top + 0.475, 0),
		Build.vary(PALE, 0.04),
		"decor"
	)
	-- Downstream: a square buttress.
	box(model, "rubble", v(FACE, BED, zc - 0.85), v(10.8, top, zc + 0.85), STONE)
	dampBand(model, v(10.35, 0, zc), 0.45, 0.85)
	box(model, "ashlar", v(9.8, top, zc - 1), v(11, top + 0.35, zc + 1), PALE, "decor")
end

-- The abutments on both banks, with wing walls retaining the bank.
local function abutments(model: Model)
	box(model, "rubble", v(-FACE, -6, B.minZ), v(FACE, BASE, Z0), STONE)
	box(model, "rubble", v(-FACE, -6, Z1), v(FACE, BASE, B.maxZ), STONE)
	dampBand(model, v(0, 0, Z0 + 0.03), FACE, 0)
	dampBand(model, v(0, 0, Z1 - 0.03), FACE, 0)
	for _, ending in { { Z0 - 0.1, -1 }, { Z1 + 0.1, 1 } } do
		local z, out = ending[1], ending[2]
		for _, side in { -1, 1 } do
			local a, b = v(side * FACE, 0, z), v(side * 15.5, 0, z + out * 3.9)
			local length = (b - a).Magnitude
			local frame = CFrame.lookAt((a + b) / 2, b)
			Kit.block(model, "rubble", v(1, 4.45, length), frame * CFrame.new(0, -1.775, 0), Build.vary(STONE, 0.05))
			Kit.block(
				model,
				"ashlar",
				v(1.3, 0.3, length + 0.3),
				frame * CFrame.new(0, 0.6, 0),
				Build.vary(PALE, 0.04),
				"decor"
			)
		end
	end
end

---------------------------------------------------------------------------
-- Parapets, newels and lanterns.

-- One course of parapet blocks on `side` between z0 and z1, y0..y1. The inner
-- face stays exactly on the walking edge; the outer face varies a little.
-- `offset` is the first block's length, so courses break joint.
local function course(model: Model, side: number, y0: number, y1: number, z0: number, z1: number, offset: number)
	local z = z0
	local first = true
	while z < z1 - 0.05 do
		local length = if first then offset else Kit.range(2.8, 4.4)
		first = false
		local z2 = math.min(z + length, z1)
		if z1 - z2 < 1.2 then
			z2 = z1
		end
		local inner, outer = side * WALK, side * (10 + Kit.range(-0.03, 0.03))
		box(model, "ashlar", v(math.min(inner, outer), y0, z), v(math.max(inner, outer), y1, z2), Build.stoneColor())
		z = z2
	end
end

local function parapets(model: Model)
	local z0, z1 = NEWEL_Z[1][2], NEWEL_Z[2][1]
	local middle = (BASE + PARAPET_TOP) / 2
	for _, side in { -1, 1 } do
		course(model, side, BASE, middle, z0, z1, Kit.range(2.8, 4.4))
		course(model, side, middle, PARAPET_TOP, z0, z1, Kit.range(1.2, 2))
		-- Coping: one stone lost, one knocked askew, a few with moss.
		local count = 16
		local lost = Kit.random:NextInteger(3, count - 2)
		local askew = (lost + 6) % count
		local length = (z1 - z0) / count
		for i = 0, count - 1 do
			local z = z0 + i * length
			local inner, outer = side * WALK, side * 10.25
			if i ~= lost then
				local stone = box(
					model,
					"ashlar",
					v(math.min(inner, outer), PARAPET_TOP, z + 0.03),
					v(math.max(inner, outer), COPING_TOP, z + length - 0.03),
					PALE
				)
				if i == askew then
					stone.CFrame *= CFrame.new(side * 0.08, 0, 0) * CFrame.Angles(0, 0.04, 0)
				end
				if Kit.chance(0.3) then
					local mossLength = length * Kit.range(0.4, 0.9)
					Kit.block(
						model,
						M.Grass,
						v(1.1, 0.05, mossLength),
						CFrame.new(side * 9.7, COPING_TOP + 0.02, z + length / 2 + Kit.range(-0.3, 0.3)),
						Build.vary(rgb(78, 92, 52), 0.1),
						"decor"
					)
				end
			end
		end
		-- A projecting string course at deck level.
		local band = (z1 - z0) / 4
		for i = 0, 3 do
			local a, b = side * 9.85, side * 10.3
			box(
				model,
				"ashlar",
				v(math.min(a, b), -0.35, z0 + i * band),
				v(math.max(a, b), 0.15, z0 + (i + 1) * band),
				PALE,
				"decor"
			)
		end
		-- Ivy hanging over the outer face.
		local z = z0 + Kit.range(1, 6)
		while z < z1 - 2 do
			local width = Kit.range(1.2, 3)
			local drop = Kit.range(1.2, 3.2)
			Kit.block(
				model,
				M.LeafyGrass,
				v(0.1, drop, width),
				CFrame.new(side * 10.05, COPING_TOP - drop / 2, z) * CFrame.Angles(Kit.range(-0.05, 0.05), 0, 0),
				Build.vary(rgb(52, 70, 40), 0.12),
				"decor"
			)
			z += Kit.range(6, 14)
		end
	end
end

local function newels(model: Model)
	for end_, span_ in NEWEL_Z do
		local zc = (span_[1] + span_[2]) / 2
		local castle = end_ == 2
		for _, side in { -1, 1 } do
			local x0, x1 = side * NEWEL_X0, side * NEWEL_X1
			box(model, "ashlar", v(math.min(x0, x1), BASE, span_[1]), v(math.max(x0, x1), 4.4, span_[2]), STONE)
			local outer = side * 10.4
			box(
				model,
				"ashlar",
				v(math.min(x0, outer), 4.4, span_[1] - 0.15),
				v(math.max(x0, outer), 4.75, span_[2] + 0.15),
				PALE,
				"decor"
			)
			Kit.lantern(model, CFrame.new(side * 9.05, 4.75 + 0.56, zc), 16, castle)
			if castle then
				Props.flag(model, v(side * 9.95, 4.75, zc - 0.55), 8, 4, "ravenhold")
			end
		end
	end
end

-- Iron lanterns hung out over the water from the middle cutwater and buttress.
local function midLanterns(model: Model)
	local zc = pierStart(2) + PIER / 2
	for _, post in { { -FACE, COPING_TOP + 0.6, -1 }, { 10.4, COPING_TOP + 0.35, 1 } } do
		local x, y0, out = post[1], post[2], post[3]
		local armY = y0 + 2.6
		local tipX = x + out * 1.4
		Kit.block(
			model,
			"iron",
			v(0.22, armY - y0 + 0.1, 0.22),
			CFrame.new(x, (y0 + armY) / 2, zc),
			Kit.colors.iron,
			"decor"
		)
		Kit.block(
			model,
			"iron",
			v(math.abs(tipX - x) + 0.2, 0.16, 0.16),
			CFrame.new((x + tipX) / 2, armY, zc),
			Kit.colors.iron,
			"decor"
		)
		Kit.beam(model, v(x, armY - 0.9, zc), v(x + out * 0.9, armY, zc), 0.1, "iron", Kit.colors.iron, "decor")
		Kit.lantern(model, CFrame.new(tipX, armY - 0.95, zc), 14)
	end
end

function Bridge.build(map: Folder)
	local model = Build.model("Bridge", map)
	deck(model)
	for i = 1, 4 do
		local zA = Z0 + (i - 1) * (SPAN + PIER)
		span(model, zA, zA + SPAN)
	end
	for i = 1, 3 do
		pier(model, pierStart(i))
	end
	abutments(model)
	parapets(model)
	newels(model)
	midLanterns(model)
	BridgeRiver.build(model)
end

return Bridge
