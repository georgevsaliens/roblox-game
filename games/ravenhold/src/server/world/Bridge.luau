--!strict
-- The stone bridge over the river, filling MapLayout.BRIDGE. Its walking
-- surface is unchanged: a deck with its top at BRIDGE_DECK_Y, 17 studs between
-- the parapets (|x| <= 8.5), with shallow ramps down to the road at each end.
--
-- It is built as a mason would see it, in a few large textured faces of one
-- stone in three close tones (art-direction.md): three segmental arches of
-- dressed voussoirs with a proud keystone, springing under the water from
-- two piers; each pier has a pointed cutwater both upstream and downstream,
-- darker where the water wets it, capped at the string course, with a
-- pilaster above it on the parapet. Spandrels and parapets are coursed
-- masonry; a projecting string course runs at deck level with stone spouts
-- that drain the deck, and the parapet carries long coping stones. Abutments
-- with wing walls hold the banks, and square newels with lanterns stand at
-- the four corners (the castle end flies Ravenhold flags). BridgeRiver adds
-- the reeds and rocks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local BridgeRiver = require(script.Parent.BridgeRiver)
local Kit = require(script.Parent.OutsideKit)
local Props = require(script.Parent.Props)

local Bridge = {}

local rgb = Build.rgb

local B = MapLayout.BRIDGE
local DECK = MapLayout.BRIDGE_DECK_Y
local WALK = 8.5 -- half the walking width: parapets start here
local KERB = 6.9 -- cobbles inside, flagstone kerbs out to WALK
local BASE = -0.2 -- underside of the deck slab
local FACE = 9.9 -- the spandrel faces
local PARAPET_OUT = 10 -- the parapet's outer face
local PARAPET_TOP = 3.2
local COPING_TOP = 3.6
local STRING_LOW, STRING_HIGH = -0.35, 0.15 -- the string course
local BED = -12 -- foundations go below the river bed (-10)
local WET = -1.3 -- the cutwaters are darker below this

-- The water crossing: abutment faces, two piers and three equal spans.
local Z0, Z1 = -159.5, -128.5
local PIER = 3
local SPAN = (Z1 - Z0 - 2 * PIER) / 3
local CUTWATER = 2.6 -- how far each cutwater's point stands off the face
-- Segmental arches: springing under the water (-2), crown under the deck.
local SPRING = -2.6
local CROWN = -0.95 -- the intrados at the crown
local RING = 0.6 -- voussoir depth, radially
local VOUSSOIRS = 9
local HALF = SPAN / 2
local RISE = CROWN - SPRING
local RADIUS = (HALF * HALF + RISE * RISE) / (2 * RISE)
local SWEEP = math.asin(HALF / RADIUS) -- half the arc, either side of the crown

-- Newels: the old lamp-post footprints at both ends of each parapet.
local NEWEL_X0, NEWEL_X1 = 8.35, 10.15
local NEWEL_Z = { { -171.9, -170.1 }, { -117.9, -116.1 } }

-- One stone in three tones within 6% (art-direction.md), and the wet band.
local STONE = rgb(146, 140, 130)
local DRESSED = rgb(154, 148, 138)
local DRESSED_ALT = rgb(149, 143, 133)
local WET_STONE = rgb(118, 113, 105)
local COBBLE = rgb(122, 116, 106)

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- A box between two corners.
local function box(parent: Instance, look: string, a: Vector3, b: Vector3, color: Color3, mode: Kit.Mode?): BasePart
	return Kit.block(parent, look, (b - a):Abs(), CFrame.new((a + b) / 2), color, mode)
end

-- Where each pier starts (its low-Z face), for i = 1, 2.
local function pierStart(i: number): number
	return Z0 + i * SPAN + (i - 1) * PIER
end

---------------------------------------------------------------------------
-- The deck.

local function deck(model: Model)
	box(model, "rubble", v(-WALK, BASE, B.minZ), v(WALK, DECK - 0.2, B.maxZ), STONE)
	box(model, "cobbles", v(-KERB, DECK - 0.2, B.minZ), v(KERB, DECK, B.maxZ), COBBLE)
	for _, side in { -1, 1 } do
		local a, b = side * KERB, side * WALK
		box(model, "flagstone", v(math.min(a, b), DECK - 0.2, B.minZ), v(math.max(a, b), DECK, B.maxZ), DRESSED)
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
			COBBLE,
			"solid"
		)
		ramp.Name = "Ramp"
	end
end

---------------------------------------------------------------------------
-- Arches, piers and abutments.

-- One span between zA and zB: a barrel vault of full-width voussoirs whose
-- ends stand a little proud of the spandrels as the arch rings, a keystone
-- on each face, and the spandrel fill between the vault and the deck.
local function span(model: Model, zA: number, zB: number)
	local zc = (zA + zB) / 2
	local centreY = CROWN - RADIUS
	local step = 2 * SWEEP / VOUSSOIRS
	local chord = 2 * (RADIUS + RING) * math.sin(step / 2) * 1.03
	local middle = (VOUSSOIRS - 1) / 2
	for i = 0, VOUSSOIRS - 1 do
		local angle = math.pi / 2 - SWEEP + step * (i + 0.5)
		local radial = v(0, math.sin(angle), math.cos(angle))
		local key = i == middle
		local depth = if key then RING + 0.3 else RING
		local position = v(0, centreY, zc) + radial * (RADIUS + depth / 2)
		local stone = Kit.block(
			model,
			"flagstone",
			v((FACE + (if key then 0.3 else 0.15)) * 2, depth, if key then chord * 1.1 else chord),
			CFrame.fromMatrix(position, Vector3.xAxis, radial),
			if i % 2 == 0 then DRESSED else DRESSED_ALT
		)
		stone.Name = if key then "Keystone" else "Voussoir"
	end
	-- The extrados meets the pier here; the fill is a wedge from there up to
	-- the deck slab, thinning to nothing at the crown.
	local outer = RADIUS + RING
	local footY = centreY + math.sqrt(outer * outer - HALF * HALF)
	local height = BASE - footY
	for _, zP in { zA, zB } do
		local s = if zP > zc then 1 else -1
		Kit.piece(
			model,
			"wedge",
			"ashlar",
			v(FACE * 2, height, HALF),
			CFrame.fromMatrix(v(0, BASE - height / 2, (zP + zc) / 2), v(-s, 0, 0), v(0, -1, 0)),
			STONE,
			"solid"
		)
	end
end

-- Half a cutwater: a vertical triangular prism from y0 to y1 on the face at
-- xFace, pointing `out` (-1 upstream, +1 downstream), on the `zSide` half of
-- the pier centred at zc. Its long face is the cutwater's slanted face.
local function cutwaterHalf(
	model: Model,
	xFace: number,
	out: number,
	zc: number,
	zSide: number,
	y0: number,
	y1: number,
	reach: number,
	half: number,
	look: string,
	color: Color3
)
	local yAxis = v(0, 0, zSide)
	local zAxis = v(-out, 0, 0)
	local xAxis = yAxis:Cross(zAxis)
	local centre = v(xFace + out * reach / 2, (y0 + y1) / 2, zc + zSide * half / 2)
	Kit.piece(model, "wedge", look, v(y1 - y0, half, reach), CFrame.fromMatrix(centre, xAxis, yAxis), color, "solid")
end

local function pier(model: Model, z0: number)
	local z1 = z0 + PIER
	local zc = (z0 + z1) / 2
	box(model, "ashlar", v(-FACE, BED, z0), v(FACE, BASE, z1), STONE)
	for _, out in { -1, 1 } do
		local xFace = out * FACE
		for _, zSide in { -1, 1 } do
			cutwaterHalf(model, xFace, out, zc, zSide, BED, WET, CUTWATER, PIER / 2, "rubble", WET_STONE)
			cutwaterHalf(model, xFace, out, zc, zSide, WET, STRING_LOW, CUTWATER, PIER / 2, "ashlar", STONE)
			-- The cap: a dressed slab a little larger than the shaft.
			cutwaterHalf(
				model,
				xFace,
				out,
				zc,
				zSide,
				STRING_LOW,
				STRING_HIGH,
				CUTWATER + 0.3,
				PIER / 2 + 0.15,
				"flagstone",
				DRESSED
			)
		end
		-- A pilaster on the parapet above the cutwater, with a cap.
		local a, b = out * PARAPET_OUT, out * (PARAPET_OUT + 0.45)
		box(model, "ashlar", v(math.min(a, b), STRING_HIGH, zc - 1.4), v(math.max(a, b), PARAPET_TOP, zc + 1.4), STONE)
	end
end

-- The abutments on both banks, with wing walls retaining the bank.
local function abutments(model: Model)
	box(model, "ashlar", v(-FACE, -6, B.minZ), v(FACE, BASE, Z0), STONE)
	box(model, "ashlar", v(-FACE, -6, Z1), v(FACE, BASE, B.maxZ), STONE)
	for _, ending in { { Z0 - 0.1, -1 }, { Z1 + 0.1, 1 } } do
		local z, out = ending[1], ending[2]
		for _, side in { -1, 1 } do
			local a, b = v(side * FACE, 0, z), v(side * 15.5, 0, z + out * 3.9)
			local length = (b - a).Magnitude
			local frame = CFrame.lookAt((a + b) / 2, b)
			Kit.block(model, "ashlar", v(1, 4.45, length), frame * CFrame.new(0, -1.775, 0), STONE)
			Kit.block(model, "flagstone", v(1.3, 0.3, length + 0.3), frame * CFrame.new(0, 0.6, 0), DRESSED, "decor")
		end
	end
end

---------------------------------------------------------------------------
-- Parapets, newels and lanterns.

local COPINGS = 13
-- Stone spouts under the string course that drain the deck, as fractions
-- along the parapet.
local SPOUTS = { 0.14, 0.38, 0.62, 0.86 }

local function parapets(model: Model)
	local z0, z1 = NEWEL_Z[1][2], NEWEL_Z[2][1]
	for _, side in { -1, 1 } do
		local inner, outer = side * WALK, side * PARAPET_OUT
		box(model, "ashlar", v(math.min(inner, outer), BASE, z0), v(math.max(inner, outer), PARAPET_TOP, z1), STONE)
		-- Long coping stones, flush with the walking edge and overhanging outside.
		local length = (z1 - z0) / COPINGS
		local ci, co = side * WALK, side * (PARAPET_OUT + 0.2)
		for i = 0, COPINGS - 1 do
			local z = z0 + i * length
			local stone = box(
				model,
				"flagstone",
				v(math.min(ci, co), PARAPET_TOP, z + 0.02),
				v(math.max(ci, co), COPING_TOP, z + length - 0.02),
				if i % 2 == 0 then DRESSED else DRESSED_ALT
			)
			stone.Name = "Coping"
		end
		-- The string course along the outer face at deck level.
		local a, b = side * (FACE - 0.05), side * (PARAPET_OUT + 0.35)
		box(
			model,
			"flagstone",
			v(math.min(a, b), STRING_LOW, B.minZ + 0.5),
			v(math.max(a, b), STRING_HIGH, B.maxZ - 0.5),
			DRESSED,
			"decor"
		)
		for _, f in SPOUTS do
			local z = z0 + (z1 - z0) * f
			box(
				model,
				"flagstone",
				v(side * (PARAPET_OUT + 0.3), STRING_LOW - 0.3, z - 0.3),
				v(side * (PARAPET_OUT + 1.1), STRING_LOW, z + 0.3),
				DRESSED_ALT,
				"decor"
			)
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
			-- A dressed plinth at deck level and a moulded cap.
			local p0, p1 = side * (NEWEL_X0 - 0.15), side * (NEWEL_X1 + 0.15)
			box(
				model,
				"flagstone",
				v(math.min(p0, p1), DECK, span_[1] - 0.15),
				v(math.max(p0, p1), DECK + 0.6, span_[2] + 0.15),
				DRESSED,
				"decor"
			)
			box(
				model,
				"flagstone",
				v(math.min(p0, p1), 4.4, span_[1] - 0.15),
				v(math.max(p0, p1), 4.75, span_[2] + 0.15),
				DRESSED,
				"decor"
			)
			Kit.lantern(model, CFrame.new(side * 9.25, 4.75 + 0.56, zc), 16)
			if castle then
				Props.flag(model, v(side * 9.95, 4.75, zc - 0.55), 8, 4, "ravenhold")
			end
		end
	end
end

function Bridge.build(map: Folder)
	local model = Build.model("Bridge", map)
	deck(model)
	for i = 1, 3 do
		local zA = Z0 + (i - 1) * (SPAN + PIER)
		span(model, zA, zA + SPAN)
	end
	for i = 1, 2 do
		pier(model, pierStart(i))
	end
	abutments(model)
	parapets(model)
	newels(model)
	BridgeRiver.build(model)
end

return Bridge
