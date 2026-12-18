--!strict
-- The stone bridge over the river, filling MapLayout.BRIDGE. Its walking
-- surface is unchanged: a deck with its top at BRIDGE_DECK_Y, 17 studs between
-- the parapets (|x| <= 8.5), with shallow ramps down to the road at each end.
--
-- It is built as a mason would see it, in a few large textured faces of one
-- stone in three close tones (art-direction.md): three round arches, each a
-- barrel vault (the soffit, a shade darker) faced on both sides by a deep
-- ring of dressed voussoirs standing proud of the spandrel, long and short
-- in turn, with a keystone. They spring just under the water (Ground's
-- WATER_Y, -5) from two piers; each pier has a pointed cutwater upstream and
-- downstream, darker where the water wets it, capped at the string course,
-- with a pilaster above it on the parapet. Spandrels and parapets are coursed
-- masonry; a projecting string course runs at deck level with stone spouts
-- that drain the deck, and the parapet carries long coping stones. Abutments
-- with wing walls retain the banks, and square newels with lanterns stand at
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
local BED = -15 -- foundations go below the river bed (Ground's RIVER_BED_Y, -13)
local WET = -4.4 -- the cutwaters are darker below this (the water is at -5)

-- The water crossing: abutment faces, two piers and three equal spans.
local Z0, Z1 = -159.5, -128.5
local PIER = 3
local SPAN = (Z1 - Z0 - 2 * PIER) / 3
-- Each cutwater is a square prism turned 45 degrees with its diagonal across
-- the pier, so half of it stands off the face as a right-angled nose.
local CUTWATER_SIDE = PIER / math.sqrt(2)
-- Nearly round arches: springing just under the water (-5), crown under the
-- string course. RISE must stay below HALF.
local SPRING = -5.4
local RING = 1.2 -- the face ring's depth, radially (its long stones go deeper)
local LONG = 0.35 -- how much deeper every other ring stone runs
local CROWN = STRING_LOW - RING -- the intrados at the crown
local VAULT = 0.9 -- the soffit stones' depth, radially
local PROUD = 0.3 -- how far the ring stands off the spandrel face
local VOUSSOIRS = 11
local HALF = SPAN / 2
local RISE = CROWN - SPRING
local RADIUS = (HALF * HALF + RISE * RISE) / (2 * RISE)
local SWEEP = math.asin(HALF / RADIUS) -- half the arc, either side of the crown

-- Newels: the old lamp-post footprints at both ends of each parapet.
local NEWEL_X0, NEWEL_X1 = 8.35, 10.15
local NEWEL_Z = { { -171.9, -170.1 }, { -117.9, -116.1 } }

-- One stone in three tones within 6% (art-direction.md), the soffit in its
-- own shade, and the wet band. Dressed stone (Slate) renders lighter than the
-- rubble masonry, so it is given a darker colour to read as the same stone.
local STONE = rgb(138, 133, 124)
local DRESSED = rgb(134, 129, 120)
local DRESSED_ALT = rgb(129, 124, 116)
local SOFFIT = rgb(124, 119, 111)
local WET_STONE = rgb(116, 111, 103)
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

-- One span between zA and zB: a barrel vault of full-width soffit stones, a
-- deep ring of voussoirs on each face standing PROUD of the spandrel (long
-- and short in turn, the keystone longest), and the spandrel fill between
-- the vault and the deck.
local function span(model: Model, zA: number, zB: number)
	local zc = (zA + zB) / 2
	local centreY = CROWN - RADIUS
	local step = 2 * SWEEP / VOUSSOIRS
	local middle = (VOUSSOIRS - 1) / 2
	local function frame(angle: number, radius: number, x: number): CFrame
		local radial = v(0, math.sin(angle), math.cos(angle))
		return CFrame.fromMatrix(v(x, centreY, zc) + radial * radius, Vector3.xAxis, radial)
	end
	-- The soffit stones' length along the arc: the chord at their outer face.
	local vaultChord = 2 * (RADIUS + VAULT) * math.sin(step / 2) * 1.03
	for i = 0, VOUSSOIRS - 1 do
		local angle = math.pi / 2 - SWEEP + step * (i + 0.5)
		local soffit = Kit.block(
			model,
			"ashlar",
			v((FACE - 0.1) * 2, VAULT, vaultChord),
			frame(angle, RADIUS + VAULT / 2, 0),
			SOFFIT
		)
		soffit.Name = "Soffit"
		local key = i == middle
		local depth = if key then RING + LONG + 0.1 elseif i % 2 == 0 then RING + LONG else RING
		local chord = 2 * (RADIUS + depth) * math.sin(step / 2) * 1.02
		local width = 0.5 + PROUD -- from 0.5 inside the face to PROUD outside it
		for _, side in { -1, 1 } do
			local stone = Kit.block(
				model,
				"flagstone",
				v(width, depth, if key then chord * 1.08 else chord),
				frame(angle, RADIUS + depth / 2, side * (FACE + PROUD - width / 2)),
				if key then DRESSED elseif i % 2 == 0 then DRESSED_ALT else DRESSED
			)
			stone.Name = if key then "Keystone" else "Voussoir"
		end
	end
	-- The ring meets the pier here; the fill is a wedge from there up to the
	-- deck slab, thinning to nothing at the crown. Its underside stays inside
	-- the vault and the ring, and its face is the spandrel.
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

-- A cutwater on the face at xFace of the pier centred at zc, from y0 to y1:
-- an upright square prism turned 45 degrees, `side` across, centred on the
-- face, so its outer half is a pointed nose and its inner half is buried in
-- the pier. Plain boxes keep the stone texture square to the courses.
local function cutwater(
	model: Model,
	xFace: number,
	zc: number,
	y0: number,
	y1: number,
	side: number,
	look: string,
	color: Color3,
	mode: Kit.Mode?
)
	Kit.block(
		model,
		look,
		v(side, y1 - y0, side),
		CFrame.new(xFace, (y0 + y1) / 2, zc) * CFrame.Angles(0, math.pi / 4, 0),
		color,
		mode
	)
end

local function pier(model: Model, z0: number)
	local z1 = z0 + PIER
	local zc = (z0 + z1) / 2
	box(model, "ashlar", v(-FACE, BED, z0), v(FACE, BASE, z1), STONE)
	for _, out in { -1, 1 } do
		local xFace = out * FACE
		cutwater(model, xFace, zc, BED, WET, CUTWATER_SIDE, "rubble", WET_STONE)
		cutwater(model, xFace, zc, WET, STRING_LOW, CUTWATER_SIDE, "ashlar", STONE)
		-- The cap: a dressed slab a little larger than the shaft.
		cutwater(model, xFace, zc, STRING_LOW, STRING_HIGH, CUTWATER_SIDE + 0.4, "flagstone", DRESSED, "decor")
		-- A pilaster on the parapet above the cutwater, with a cap.
		local a, b = out * PARAPET_OUT, out * (PARAPET_OUT + 0.45)
		box(model, "ashlar", v(math.min(a, b), STRING_HIGH, zc - 1.4), v(math.max(a, b), PARAPET_TOP, zc + 1.4), STONE)
	end
end

-- The abutments on both banks, with wing walls retaining the bank. The bank
-- falls to about -4.6 at the abutment faces (Ground), so the masonry goes
-- down to ABUTMENT_FOOT, below it. Each wing wall splays out from the face
-- into the bank and stands a little above the ground as a retaining wall,
-- with a darker plinth course at the waterline and a coping.
local ABUTMENT_FOOT = -8
local WING_TOP = 0.6

local function abutments(model: Model)
	box(model, "ashlar", v(-FACE, ABUTMENT_FOOT, B.minZ), v(FACE, BASE, Z0), STONE)
	box(model, "ashlar", v(-FACE, ABUTMENT_FOOT, Z1), v(FACE, BASE, B.maxZ), STONE)
	for _, ending in { { Z0, -1 }, { Z1, 1 } } do
		local z, out = ending[1], ending[2]
		for _, side in { -1, 1 } do
			local a, b = v(side * (FACE - 0.5), 0, z), v(side * 17, 0, z + out * 5)
			local length = (b - a).Magnitude
			local frame = CFrame.lookAt((a + b) / 2, b)
			local height = WING_TOP - ABUTMENT_FOOT
			Kit.block(model, "ashlar", v(1.4, height, length), frame * CFrame.new(0, WING_TOP - height / 2, 0), STONE)
			Kit.block(model, "rubble", v(1.9, 1.2, length), frame * CFrame.new(0, -5, 0), WET_STONE, "decor")
			Kit.block(
				model,
				"flagstone",
				v(1.7, 0.3, length + 0.3),
				frame * CFrame.new(0, WING_TOP + 0.15, 0),
				DRESSED,
				"decor"
			)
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
