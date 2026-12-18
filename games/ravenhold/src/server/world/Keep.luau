--!strict
-- The keep and the princess's dais in front of it.
-- Keep: a massive ashlar tower on a battered rubble plinth, with clasping
-- buttresses at the corners, pilaster strips and two string courses, deep-set
-- lancet windows (stone jambs, pointed heads, mullions, a dim warm glow behind
-- the lit ones), a deep arched porch with steps up to iron-strapped oak doors,
-- four corbelled corner turrets under octagonal slate spires, a corbelled
-- parapet with uneven merlons, a steep slate roof between stone gables with
-- chimneys, and Ravenhold's banners and great flag. Weathering: a damp band at
-- the foot, moss on the north ledges, soot over the torches, ivy, repairs.
-- The keep is solid; only the porch steps can be walked on.
-- Dais: two round tiers, the throne on its south side behind the princess, a
-- canopy on four posts, candles, and a royal carpet from the player spawn to
-- the dais. PRINCESS's own spot stays free.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)
local Kit = require(script.Parent.PropsKit)

local Keep = {}

local T = Kit.tint
local v = Kit.v
local vary = Build.vary
local rng = Build.random

local K = MapLayout.KEEP
local ROOF = MapLayout.KEEP_HEIGHT - 6 -- the roof deck inside the battlements
local PARAPET_TOP = ROOF + 3
local MID_Z = (K.minZ + K.maxZ) / 2
local RIDGE = ROOF + 10.3

-- The porch: an opening in the north face, PORCH_DEPTH deep, up to PORCH_TOP.
local PORCH_HALF = 5
local PORCH_DEPTH = 4
local PORCH_TOP = 17
local DOOR_Z = K.minZ + PORCH_DEPTH

local function between(lo: number, hi: number): number
	return rng:NextNumber(lo, hi)
end

-- An axis-aligned block from corner a to corner b.
local function box(model: Model, a: Vector3, b: Vector3, color: Color3, surface: string, name: string?): Part
	local lo, hi = a:Min(b), a:Max(b)
	return Kit.block(model, CFrame.new((lo + hi) / 2), hi - lo, color, surface, name)
end

-- Each face: a frame on the face at ground level, its X along the face and -Z
-- pointing out; `half` is half the face's length.
type Face = { frame: CFrame, half: number, north: boolean }
local FACES: { Face } = {
	{ frame = CFrame.lookAt(v(0, 0, K.minZ), v(0, 0, K.minZ - 1)), half = (K.maxX - K.minX) / 2, north = true },
	{ frame = CFrame.lookAt(v(0, 0, K.maxZ), v(0, 0, K.maxZ + 1)), half = (K.maxX - K.minX) / 2, north = false },
	{
		frame = CFrame.lookAt(v(K.minX, 0, MID_Z), v(K.minX - 1, 0, MID_Z)),
		half = (K.maxZ - K.minZ) / 2,
		north = false,
	},
	{
		frame = CFrame.lookAt(v(K.maxX, 0, MID_Z), v(K.maxX + 1, 0, MID_Z)),
		half = (K.maxZ - K.minZ) / 2,
		north = false,
	},
}

-- The stretches of a face a band at height y0 may run along (the north face
-- is cut by the porch below PORCH_TOP), reaching `ext` past each corner.
local function spans(face: Face, y0: number, ext: number): { { number } }
	local h = face.half + ext
	if face.north and y0 < PORCH_TOP then
		return { { -h, -PORCH_HALF }, { PORCH_HALF, h } }
	end
	return { { -h, h } }
end

-- A block on a face from along a0..a1 and y0..y1, standing `out` proud of the
-- face and sunk `inside` into it.
local function band(
	model: Model,
	face: Face,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	out: number,
	inside: number,
	color: Color3,
	surface: string,
	name: string?
): Part
	return Kit.block(
		model,
		face.frame * CFrame.new((a0 + a1) / 2, (y0 + y1) / 2, (inside - out) / 2),
		v(a1 - a0, y1 - y0, inside + out),
		color,
		surface,
		name
	)
end

---------------------------------------------------------------------------
-- The body.

local function body(model: Model)
	local function core(a: Vector3, b: Vector3)
		box(model, a, b, vary(T.ashlar, 0.02), "ashlar", "KeepWall")
	end
	-- Solid, with the porch cut out of the middle of the north face.
	core(v(K.minX, -4, DOOR_Z), v(K.maxX, ROOF, K.maxZ))
	core(v(K.minX, -4, K.minZ), v(-PORCH_HALF, ROOF, DOOR_Z))
	core(v(PORCH_HALF, -4, K.minZ), v(K.maxX, ROOF, DOOR_Z))
	core(v(-PORCH_HALF, PORCH_TOP, K.minZ), v(PORCH_HALF, ROOF, DOOR_Z))
	for _, face in FACES do
		-- The battered plinth (wider at the ground) and a damp band above it.
		for _, span in spans(face, 0, 1.5) do
			Kit.wedge(
				model,
				face.frame * CFrame.new((span[1] + span[2]) / 2, 2.5, -0.75),
				v(span[2] - span[1], 5, 1.5),
				vary(T.rubble, 0.04),
				"rubble",
				"Batter"
			)
		end
		for _, span in spans(face, 5, 0) do
			band(model, face, span[1], span[2], 5, 7.5, 0.06, 0.1, vary(T.ashlarDamp, 0.03), "ashlar", "Damp")
		end
		-- String courses round the whole keep.
		for _, y in { 20, 31 } do
			band(
				model,
				face,
				-face.half - 0.5,
				face.half + 0.5,
				y,
				y + 0.9,
				0.5,
				0.2,
				vary(T.ashlar, 0.04),
				"ashlar",
				"StringCourse"
			)
		end
		-- Pilaster strips between the windows.
		for _, a in (if face.half > 20 then { -11.5, 11.5 } else { -4, 4 }) do
			band(model, face, a - 1, a + 1, 5, ROOF - 1.2, 0.6, 0.1, vary(T.ashlar, 0.03), "ashlar", "Pilaster")
		end
	end
end

-- Clasping buttresses at the corners, stepped back once, carrying the turrets.
local function buttresses(model: Model)
	for _, cx in { K.minX, K.maxX } do
		for _, cz in { K.minZ, K.maxZ } do
			local sx = math.sign(cx)
			local sz = if cz == K.maxZ then 1 else -1
			local stone = vary(T.ashlar, 0.04)
			box(
				model,
				v(cx - sx * 2.5, -1, cz - sz * 2.5),
				v(cx + sx * 1.5, 13, cz + sz * 1.5),
				stone,
				"ashlar",
				"Buttress"
			)
			box(model, v(cx - sx * 2, 13, cz - sz * 2), v(cx + sx * 1, 25, cz + sz * 1), stone, "ashlar", "Buttress")
			-- Sloped weathering on the step.
			local xStep = v(cx + sx * 1.25, 13.5, cz - sz * 0.5)
			local zStep = v(cx - sx * 0.5, 13.5, cz + sz * 1.25)
			Kit.wedge(model, CFrame.lookAt(xStep, xStep + v(sx, 0, 0)), v(4, 1, 0.5), stone, "ashlar", "SetOff")
			Kit.wedge(model, CFrame.lookAt(zStep, zStep + v(0, 0, sz)), v(4, 1, 0.5), stone, "ashlar", "SetOff")
		end
	end
end

-- Round turrets on the corners: corbelled out over the buttresses, with slits
-- and an octagonal slate spire.
local function turrets(model: Model)
	local radius = 4.5
	for _, cx in { K.minX, K.maxX } do
		for _, cz in { K.minZ, K.maxZ } do
			local function ring(y0: number, y1: number, r: number, surface: string, color: Color3)
				Kit.drum(model, CFrame.new(cx, (y0 + y1) / 2, cz), y1 - y0, r, vary(color, 0.03), surface, "TurretRing")
			end
			ring(25, 26, 2.8, "rubble", T.rubble)
			ring(26, 27, 3.6, "rubble", T.rubble)
			ring(27, 28, 4.3, "ashlar", T.ashlar)
			ring(28, 47, radius, "ashlar", T.ashlar)
			ring(37.5, 38.1, radius + 0.25, "ashlar", T.ashlar)
			ring(45.6, 46.6, radius + 0.4, "ashlar", T.ashlar)
			ring(46.6, 47.2, radius + 0.8, "flagstone", T.flagstone)
			Kit.spire(model, v(cx, 47.2, cz), 5.5, 9.5, T.slate, "slateRoof")
			Kit.rod(model, v(cx, 56.5, cz), v(cx, 58.6, cz), 0.18, T.iron, "iron")
			Kit.ball(model, CFrame.new(cx, 58.7, cz), 0.5, T.gilt, "iron", "Finial", true)
			-- Two slits looking out past the corner.
			local out = math.atan2(if cz == K.maxZ then 1 else -1, math.sign(cx))
			for i, turn in { -0.7, 0.7 } do
				local a = out + turn
				local direction = v(math.cos(a), 0, math.sin(a))
				local y = if i == 1 then 33 else 41
				local at = v(cx, y, cz) + direction * radius
				local frame = CFrame.lookAt(at, at + direction)
				Kit.block(
					model,
					frame * CFrame.new(0, 0, 0.05),
					v(1, 3.6, 0.3),
					vary(T.ashlar, 0.06),
					"ashlar",
					"SlitSurround",
					true
				)
				local slit = Kit.block(
					model,
					frame * CFrame.new(0, 0, -0.12),
					v(0.35, 3, 0.1),
					T.soot,
					"rock",
					"ArrowSlit",
					true
				)
				Kit.pane(slit, false)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Windows.

-- A deep lancet window. `frame` is the centre of its sill on the face (X along
-- the face, -Z out); the opening is w wide and h tall to the springing, with a
-- pointed head above. Lit windows glow; `light` adds a lamp behind one.
local function window(model: Model, frame: CFrame, w: number, h: number, lit: boolean, light: boolean)
	local rise = w * 0.75
	local pane = Kit.block(model, frame * CFrame.new(0, h / 2, 0), v(w, h, 0.2), T.soot, "rock", "Window", true)
	Kit.pane(pane, lit)
	for _, wedge in Kit.triangle(model, frame * CFrame.new(0, h, 0), w, rise, 0.2, T.soot, "rock", true) do
		Kit.pane(wedge, lit)
	end
	local stone = vary(T.ashlar, 0.05)
	local jamb = 0.8
	for _, s in { -1, 1 } do
		Kit.block(
			model,
			frame * CFrame.new(s * (w / 2 + jamb / 2), h / 2, -0.4),
			v(jamb, h, 1.2),
			stone,
			"ashlar",
			"Jamb"
		)
		-- The pointed head: a stone from each springing up to the apex.
		local dx, dy = -s * (w / 2 + jamb / 2), rise + 0.55
		local mid = v(s * (w / 2 + jamb / 2) + dx / 2, h + dy / 2, -0.4)
		Kit.block(
			model,
			frame * CFrame.new(mid) * CFrame.Angles(0, 0, math.atan2(dy, dx)),
			v(math.sqrt(dx * dx + dy * dy) + 0.5, jamb, 1.2),
			stone,
			"ashlar",
			"HeadStone"
		)
	end
	Kit.block(model, frame * CFrame.new(0, -0.225, -0.55), v(w + 2.2, 0.45, 1.5), stone, "ashlar", "Sill")
	if w >= 2.4 then
		Kit.block(
			model,
			frame * CFrame.new(0, (h + rise * 0.6) / 2, -0.2),
			v(0.3, h + rise * 0.6, 0.5),
			stone,
			"ashlar",
			"Mullion",
			true
		)
	end
	if light then
		local lamp = Instance.new("PointLight")
		lamp.Range = 10
		lamp.Brightness = 0.9
		lamp.Color = Build.colors.windowGlow
		lamp.Shadows = false
		lamp.Parent = pane
	end
end

local function windows(model: Model)
	for _, face in FACES do
		local long = face.half > 20
		local function at(a: number, sill: number): CFrame
			return face.frame * CFrame.new(a, sill, 0)
		end
		if long then
			for _, a in { -15, -8, 0, 8, 15 } do
				local great = a == 0
				local lit = face.north or great
				local light = face.north and (great or math.abs(a) == 15)
				window(model, at(a, 22), if great then 3.2 else 2.4, if great then 5.4 else 5.2, lit, light)
			end
			for _, a in (if face.north then { -15, -8, 0, 8, 15 } else { -15, 0, 15 }) do
				window(model, at(a, 32.6), 1.8, 3.4, face.north and a == 0, false)
			end
			if not face.north then
				for _, a in { -6, 0, 6 } do
					window(model, at(a, 7), 0.7, 2.6, false, false)
				end
			end
		else
			for _, a in { -8, 0, 8 } do
				window(model, at(a, 22), 2.4, 5.2, a == 0, a == 0)
			end
			for _, a in { -8, 8 } do
				window(model, at(a, 32.6), 1.8, 3.4, false, false)
				window(model, at(a, 7), 0.7, 2.6, false, false)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Battlements and roof.

local function battlements(model: Model)
	for _, face in FACES do
		local half = face.half
		-- A corbel table carrying the parapet out over the face.
		local a = -half + 5.4
		while a <= half - 5.4 do
			Kit.block(
				model,
				face.frame * CFrame.new(a, ROOF - 0.6, -0.3),
				v(0.9, 1.2, 1),
				vary(T.ashlar, 0.05),
				"ashlar",
				"Corbel"
			)
			a += 2.4
		end
		band(
			model,
			face,
			-half - 0.8,
			half + 0.8,
			ROOF,
			PARAPET_TOP,
			0.8,
			1.5,
			vary(T.ashlar, 0.03),
			"ashlar",
			"Parapet"
		)
		band(
			model,
			face,
			-half - 0.8,
			half + 0.8,
			PARAPET_TOP,
			PARAPET_TOP + 0.3,
			0.95,
			1.6,
			vary(T.flagstone, 0.04),
			"flagstone",
			"Coping"
		)
		-- Merlons of uneven height, a few broken down, mossy on the north.
		local width, gap = 2.2, 1.5
		local length = 2 * (half - 5.2)
		local count = math.floor((length + gap) / (width + gap))
		local spacing = (length - count * width) / (count - 1)
		for i = 0, count - 1 do
			local along = -half + 5.2 + width / 2 + i * (width + spacing)
			local h = if rng:NextNumber() < 0.15 then 1.5 else between(2.3, 3.2)
			local cf = face.frame
				* CFrame.new(along, PARAPET_TOP + 0.3 + h / 2, 0.35)
				* CFrame.Angles(0, between(-0.03, 0.03), between(-0.02, 0.02))
			Kit.block(model, cf, v(width, h, 2.1), vary(T.ashlar, 0.06), "ashlar", "Merlon")
			if face.north and rng:NextNumber() < 0.6 then
				Build.part(model, {
					name = "Moss",
					size = v(width * 0.9, 0.12, 1.9),
					cframe = cf * CFrame.new(0, h / 2 + 0.05, 0),
					color = vary(T.moss, 0.12),
					material = Enum.Material.LeafyGrass,
					decor = true,
				})
			end
		end
	end
end

-- A steep slate roof between stone gables, with two chimneys and the flag.
local function roof(model: Model)
	local eave = (K.maxZ - K.minZ) / 2 - 1.2
	for _, s in { -1, 1 } do
		Kit.slab(
			model,
			v(0, ROOF + 0.3, MID_Z + s * eave),
			v(0, RIDGE, MID_Z),
			Vector3.xAxis,
			39.6,
			0.7,
			vary(T.slate, 0.03),
			"slateRoof",
			"Roof"
		)
	end
	Kit.block(model, CFrame.new(0, RIDGE + 0.25, MID_Z), v(40, 0.5, 1.2), vary(T.slate, 0.06), "slateRoof", "Ridge")
	for _, sx in { -1, 1 } do
		local x = sx * (K.maxX - 2.4)
		Kit.triangle(
			model,
			CFrame.fromMatrix(v(x, ROOF, MID_Z), Vector3.zAxis, Vector3.yAxis),
			2 * eave,
			RIDGE - ROOF,
			1.2,
			vary(T.ashlar, 0.03),
			"ashlar"
		)
		local outer = v(x + sx * 0.6, 0, MID_Z)
		window(model, CFrame.lookAt(outer, outer + v(sx, 0, 0)) * CFrame.new(0, ROOF + 3.6, 0), 1.6, 2.2, false, false)
	end
	for i, x in { -11, 11 } do
		local stack = box(
			model,
			v(x - 1.2, ROOF + 4, MID_Z + 5),
			v(x + 1.2, RIDGE + 4.2, MID_Z + 7.4),
			vary(T.rubble, 0.05),
			"rubble",
			"Chimney"
		)
		local cap = Kit.block(
			model,
			CFrame.new(x, RIDGE + 4.4, MID_Z + 6.2),
			v(3, 0.4, 3),
			vary(T.flagstone, 0.05),
			"flagstone",
			"ChimneyCap"
		)
		if i == 2 then
			Build.smoke(cap, 3, 0.1)
		end
		stack.Name = "Chimney"
	end
	Props.flag(model, v(0, RIDGE + 0.5, MID_Z), 16, 10, "ravenhold")
	for _, x in { K.minX, K.maxX } do
		Props.flag(model, v(x, 58.9, K.maxZ), 4, 3, "ravenhold")
	end
end

---------------------------------------------------------------------------
-- The porch and great door.

local function porch(model: Model)
	local stone = T.ashlar
	-- One step outside, three inside, up to a landing at the door.
	local steps = {
		{ K.minZ - 1.4, K.minZ, 0.3 },
		{ K.minZ, K.minZ + 1.2, 0.6 },
		{ K.minZ + 1.2, K.minZ + 2.4, 1.2 },
		{ K.minZ + 2.4, DOOR_Z, 1.8 },
	}
	for _, step in steps do
		box(
			model,
			v(-PORCH_HALF, -1, step[1]),
			v(PORCH_HALF, step[3], step[2]),
			vary(T.flagstone, 0.05),
			"flagstone",
			"Step"
		)
	end
	-- The vault through the porch, the corners above it filled, a hood mould.
	Kit.arch(model, CFrame.new(0, 12, K.minZ + PORCH_DEPTH / 2), 4.6, 1.6, PORCH_DEPTH, 0, 180, 11, stone, "ashlar")
	for _, s in { -1, 1 } do
		box(
			model,
			v(s * 3.5, 15.4, K.minZ),
			v(s * PORCH_HALF, PORCH_TOP, DOOR_Z),
			vary(stone, 0.03),
			"ashlar",
			"Spandrel"
		)
		-- Colonnettes under the springing.
		local x, z = s * 4.6, K.minZ + 0.4
		Kit.drum(model, CFrame.new(x, 0.8, z), 0.4, 0.5, vary(stone, 0.04), "ashlar", "Base")
		Kit.drum(model, CFrame.new(x, 6.2, z), 10.4, 0.4, vary(stone, 0.04), "ashlar", "Colonnette")
		Kit.block(model, CFrame.new(x, 11.7, z), v(1.1, 0.6, 1.1), vary(stone, 0.04), "ashlar", "Capital")
	end
	Kit.arch(model, CFrame.new(0, 12, K.minZ - 0.2), 6.2, 0.8, 0.6, -4, 184, 13, stone, "ashlar")
	-- Oak doors with iron straps under their own arch.
	local oak = Build.rgb(140, 112, 86)
	for _, s in { -1, 1 } do
		Kit.block(model, CFrame.new(s * 1.7, 6.2, DOOR_Z - 0.15), v(3.35, 8.8, 0.3), vary(oak, 0.04), "planks", "Door")
		box(model, v(s * 3.4, 1.8, DOOR_Z - 0.5), v(s * 4.3, 10.6, DOOR_Z), vary(stone, 0.04), "ashlar", "DoorJamb")
		Kit.ball(model, CFrame.new(s * 0.6, 5.8, DOOR_Z - 0.4), 0.45, T.iron, "iron", "DoorRing", true)
	end
	Kit.cylinder(
		model,
		CFrame.new(0, 10.6, DOOR_Z - 0.05) * CFrame.Angles(0, math.pi / 2, 0),
		v(0.3, 6.8, 6.8),
		vary(oak, 0.04),
		"planks",
		"DoorHead"
	)
	for _, y in { 3.6, 8.4 } do
		Kit.block(model, CFrame.new(0, y, DOOR_Z - 0.34), v(6.6, 0.3, 0.08), T.iron, "iron", "Strap", true)
	end
	Kit.block(model, CFrame.new(0, 6.2, DOOR_Z - 0.33), v(0.15, 8.8, 0.06), T.soot, "iron", "Seam", true)
	Kit.arch(model, CFrame.new(0, 10.6, DOOR_Z - 0.25), 3.4, 0.9, 0.5, 0, 180, 9, stone, "ashlar")
	-- A lantern hanging in the vault: the keep's one shadow-casting light.
	local lanternZ = K.minZ + PORCH_DEPTH / 2
	Kit.rod(model, v(0, 16.5, lanternZ), v(0, 13.6, lanternZ), 0.1, T.iron, "iron")
	Kit.block(model, CFrame.new(0, 13.55, lanternZ), v(0.9, 0.2, 0.9), T.iron, "iron", "LanternCap", true)
	local glass = Kit.glow(model, CFrame.new(0, 13, lanternZ), v(0.65, 0.9, 0.65), Kit.glowColor, "LanternGlow")
	Kit.block(model, CFrame.new(0, 12.48, lanternZ), v(0.8, 0.15, 0.8), T.iron, "iron", "LanternBase", true)
	local lamp = Instance.new("PointLight")
	lamp.Range = 16
	lamp.Brightness = 1.3
	lamp.Color = Build.colors.windowGlow
	lamp.Shadows = true
	lamp.Parent = glass
	-- Torches either side, soot above them, and banners on the pilasters.
	for _, s in { -1, 1 } do
		Build.torch(model, v(s * 6.8, 8, K.minZ - 0.05), v(0, 0, -1))
		Build.part(model, {
			name = "Soot",
			size = v(1.8, 3.4, 0.05),
			cframe = CFrame.new(s * 6.8, 12, K.minZ - 0.06),
			color = T.soot,
			transparency = 0.6,
			decor = true,
		})
		Props.banner(model, CFrame.new(s * 11.5, 30, K.minZ - 0.95), 2.6, 11, "ravenhold")
	end
end

-- Weathering: mismatched repair stones, moss on the north ledges, and ivy
-- climbing the east and west faces near their south corners.
local function weathering(model: Model)
	for _ = 1, 14 do
		local face = FACES[rng:NextInteger(1, #FACES)]
		local a = between(-face.half + 4, face.half - 4)
		if not (face.north and math.abs(a) < 8) then
			Kit.block(
				model,
				face.frame * CFrame.new(a, between(11, 18.5), -0.04), -- above the batter, below the string course
				v(between(1.4, 2.2), between(0.7, 1), 0.1),
				vary(T.ashlar, 0.12),
				"ashlar",
				"Repair",
				true
			)
		end
	end
	local north = FACES[1]
	for _, y in { 20.9, 31.9 } do
		for _ = 1, 4 do
			local length = between(2, 6)
			local a = between(-north.half + length / 2, north.half - length / 2)
			Build.part(model, {
				name = "Moss",
				size = v(length, 0.1, 0.45),
				cframe = north.frame * CFrame.new(a, y + 0.05, -0.25),
				color = vary(T.moss, 0.12),
				material = Enum.Material.LeafyGrass,
				decor = true,
			})
		end
	end
	for _, face in { FACES[3], FACES[4] } do
		-- Along -11.5 on the west face and +11.5 on the east is near z = 57.5.
		local centre = if face == FACES[3] then -11.8 else 11.8
		for i = 1, 9 do
			local y = 4 + i * 1.7 -- rooted above the battered plinth
			local spread = 1.2 * (1 - y / 24)
			Build.part(model, {
				name = "Ivy",
				size = v(between(1.2, 2.4), between(1.5, 2.8), 0.2),
				cframe = face.frame
					* CFrame.new(centre + between(-spread, spread), y, -0.12)
					* CFrame.Angles(0, 0, between(-0.4, 0.4)),
				color = vary(Build.rgb(58, 74, 42), 0.12),
				material = Enum.Material.LeafyGrass,
				decor = true,
			})
		end
	end
end

---------------------------------------------------------------------------
-- The dais, throne, canopy and carpet.

local function dais(model: Model): (Vector3, number)
	local centre = MapLayout.DAIS_CENTER
	local top = MapLayout.DAIS_HEIGHT
	local radius = MapLayout.DAIS_RADIUS
	local c3 = v(centre.x, 0, centre.z)
	-- Two tiers, so each step is low enough to walk up.
	Kit.drum(
		model,
		CFrame.new(c3 + v(0, (top / 2 - 1) / 2, 0)),
		top / 2 + 1,
		radius,
		vary(T.flagstone, 0.03),
		"flagstone",
		"DaisStep"
	)
	Kit.drum(
		model,
		CFrame.new(c3 + v(0, (top - 1) / 2, 0)),
		top + 1,
		radius - 1.6,
		Build.rgb(206, 200, 188),
		"ashlar",
		"DaisTop"
	)
	local cloth = Kit.drum(
		model,
		CFrame.new(c3 + v(0, top + 0.03, 0)),
		0.06,
		radius - 2.2,
		Build.rgb(110, 30, 32),
		"wool",
		"DaisCarpet",
		true
	)
	cloth.CanCollide = false
	return c3, top
end

-- The throne, on the south side of the dais facing north, behind the princess.
local function throne(model: Model, centre: Vector3, top: number)
	local base = CFrame.new(centre.X, top, centre.Z + 4)
	local oak = Build.rgb(112, 86, 64)
	local blue = Kit.heraldry.ravenhold.main
	local function piece(name: string, size: Vector3, offset: Vector3, color: Color3, surface: string)
		Kit.block(model, base * CFrame.new(offset), size, color, surface, name)
	end
	piece("ThroneSeat", v(3.4, 1.8, 2.4), v(0, 0.9, 0), oak, "beam")
	piece("ThroneCushion", v(2.8, 0.35, 2), v(0, 1.95, -0.1), blue, "wool")
	piece("ThroneBack", v(3.4, 6, 0.6), v(0, 3, 1.2), oak, "beam")
	piece("ThroneBackCloth", v(2.6, 4, 0.2), v(0, 4, 0.85), blue, "wool")
	piece("ThroneCrest", v(1.2, 1.2, 0.25), v(0, 5, 0.7), T.gilt, "iron")
	for _, x in { -1.6, 1.6 } do
		piece("ThroneArm", v(0.4, 1, 2.4), v(x, 2.3, 0), oak, "beam")
		piece("ThroneFinial", v(0.6, 0.6, 0.6), v(x, 6.3, 1.2), T.gilt, "iron")
	end
end

local function canopy(model: Model, centre: Vector3, top: number)
	local h = 13
	local corner = 4.6
	local blue, gold = Kit.heraldry.ravenhold.main, Kit.heraldry.ravenhold.accent
	for _, x in { -corner, corner } do
		for _, z in { -corner, corner } do
			Kit.drum(
				model,
				CFrame.new(centre.X + x, (top / 2 + h) / 2, centre.Z + z),
				h - top / 2,
				0.25,
				Build.rgb(112, 86, 64),
				"beam",
				"CanopyPost",
				true
			)
			Kit.ball(model, CFrame.new(centre.X + x, h + 0.2, centre.Z + z), 0.5, T.gilt, "iron", "Finial", true)
		end
	end
	Kit.block(
		model,
		CFrame.new(centre.X, h + 0.15, centre.Z),
		v(2 * corner + 0.8, 0.3, 2 * corner + 0.8),
		blue,
		"wool",
		"Canopy",
		true
	)
	-- A gold-trimmed valance on all four sides.
	for _, side in { -1, 1 } do
		local edge = side * (corner + 0.4)
		local long = 2 * corner + 1
		Kit.block(
			model,
			CFrame.new(centre.X, h - 0.6, centre.Z + edge),
			v(long, 1.2, 0.16),
			blue,
			"wool",
			"Valance",
			true
		)
		Kit.block(
			model,
			CFrame.new(centre.X + edge, h - 0.6, centre.Z),
			v(0.16, 1.2, long),
			blue,
			"wool",
			"Valance",
			true
		)
		Kit.block(
			model,
			CFrame.new(centre.X, h - 1.3, centre.Z + edge),
			v(long, 0.2, 0.2),
			gold,
			"wool",
			"Fringe",
			true
		)
		Kit.block(
			model,
			CFrame.new(centre.X + edge, h - 1.3, centre.Z),
			v(0.2, 0.2, long),
			gold,
			"wool",
			"Fringe",
			true
		)
	end
	Kit.ball(model, CFrame.new(centre.X, h + 0.8, centre.Z), 1, T.gilt, "iron", "CanopyFinial", true)
end

-- Candles on stands around the back of the dais, one light for them all.
local function candles(model: Model, centre: Vector3, top: number)
	for i = 0, 5 do
		local a = math.rad(25 + i * 26)
		local x, z = centre.X + math.cos(a) * 6.2, centre.Z + math.sin(a) * 6.2
		Kit.drum(model, CFrame.new(x, top / 2 + 1.2, z), 2.4, 0.15, T.iron, "iron", "CandleStand", true)
		Kit.drum(
			model,
			CFrame.new(x, top / 2 + 2.75, z),
			0.7,
			0.18,
			Build.rgb(236, 228, 206),
			"plaster",
			"Candle",
			true
		)
		local flame = Build.ball(model, {
			name = "CandleFlame",
			size = v(0.25, 0.4, 0.25),
			cframe = CFrame.new(x, top / 2 + 3.35, z),
			color = Build.rgb(255, 196, 110),
			material = Enum.Material.Neon,
			collide = false,
			decor = true,
		})
		if i == 2 then
			Build.light(flame, 12, 1, Build.rgb(255, 190, 120))
		end
	end
end

-- The royal carpet from the player spawn to the dais. It lies on the plaza
-- paving and nothing collides with it.
local function carpet(model: Model)
	local spawn = MapLayout.PLAYER_SPAWN
	local daisFront = MapLayout.DAIS_CENTER.z - MapLayout.DAIS_RADIUS
	local z0, z1 = spawn.z - 4, daisFront + 0.2
	local function strip(x0: number, x1: number, color: Color3, y: number)
		local part = box(model, v(x0, -0.1, z0), v(x1, y, z1), color, "wool", "Carpet")
		part.CanCollide = false
		part.CanQuery = false
		part.CastShadow = false
	end
	strip(-2, 2, Build.rgb(112, 28, 32), 0.3)
	strip(-2.2, -1.8, Kit.heraldry.ravenhold.accent, 0.32)
	strip(1.8, 2.2, Kit.heraldry.ravenhold.accent, 0.32)
end

function Keep.build(map: Folder)
	local keep = Build.model("Keep", map)
	body(keep)
	buttresses(keep)
	task.wait()
	turrets(keep)
	windows(keep)
	task.wait()
	battlements(keep)
	roof(keep)
	porch(keep)
	weathering(keep)
	task.wait()
	local daisModel = Build.model("Dais", map)
	local centre, top = dais(daisModel)
	throne(daisModel, centre, top)
	canopy(daisModel, centre, top)
	candles(daisModel, centre, top)
	carpet(daisModel)
end

return Keep
