--!strict
-- Shape helpers shared by Props, Keep and Courtyard: parts in a Surface,
-- beams between two points, sloped slabs, triangles, voussoir arches, octagonal
-- spires, saved models placed with a little random turn and size, and the pass
-- that makes a prop non-colliding. Also the tints the surfaces are painted with:
-- light and neutral, because the textures carry the colour and the detail.

local Assets = require(script.Parent.Assets)
local Build = require(script.Parent.Build)
local Surfaces = require(script.Parent.Surfaces)

local Kit = {}

local rgb = Build.rgb

-- Tints for each surface. A MaterialVariant's texture is multiplied by the
-- part's colour, so these stay pale; `Build.vary` nudges each part.
Kit.tint = {
	ashlar = rgb(198, 192, 180),
	ashlarDamp = rgb(150, 145, 134),
	rubble = rgb(156, 150, 140),
	flagstone = rgb(168, 162, 152),
	cobbles = rgb(158, 150, 138),
	planks = rgb(172, 146, 116),
	beam = rgb(126, 102, 80),
	darkBeam = rgb(92, 74, 58),
	slate = rgb(118, 118, 124),
	thatch = rgb(196, 172, 124),
	plaster = rgb(218, 208, 186),
	iron = rgb(96, 94, 94),
	steel = rgb(176, 178, 182),
	mail = rgb(150, 150, 152),
	leather = rgb(116, 84, 60),
	linen = rgb(200, 188, 164),
	burlap = rgb(160, 136, 100),
	canvas = rgb(140, 128, 106),
	dirt = rgb(132, 114, 92),
	rock = rgb(142, 138, 130),
	bark = rgb(116, 96, 78),
	rope = rgb(156, 134, 98),
	moss = rgb(70, 84, 46),
	soot = rgb(36, 32, 30),
	gilt = rgb(178, 142, 72),
	water = rgb(44, 58, 60),
}

-- Period dyes for awnings, shutters, washing and stalls (art-direction.md).
Kit.dyes = {
	rgb(120, 40, 34), -- madder red
	rgb(160, 120, 60), -- ochre
	rgb(52, 64, 92), -- woad blue
	rgb(80, 86, 64), -- weld and woad green, faded
	rgb(170, 160, 140), -- undyed wool
}

-- Colours for surfaces drawn in Roblox's own materials (an empty variant), as
-- art-direction.md gives them. Unlike `tint`, these are the colour the eye
-- should see: weathered grey-brown oak, dark slate, warm off-white plaster
-- (darker than it looks, since Roblox's Plaster renders bright), coursed rubble
-- with quoins 6% lighter, packed earth and its damp patches.
Kit.tone = {
	oak = rgb(84, 70, 56),
	oakDark = rgb(66, 55, 45),
	oakGrey = rgb(98, 89, 78), -- silvered, rain-washed
	board = rgb(132, 116, 98), -- planks (with their oak texture)
	slate = rgb(84, 86, 90),
	shingle = rgb(88, 80, 70), -- weathered oak shingles
	plaster = rgb(138, 131, 116),
	stone = rgb(150, 144, 134),
	quoin = rgb(159, 153, 142),
	grime = rgb(116, 110, 101), -- the darker foot of a wall
	flag = rgb(142, 138, 130),
	cobble = rgb(146, 139, 128),
	earth = rgb(112, 96, 76),
	earthWorn = rgb(122, 106, 86),
	earthDamp = rgb(86, 74, 60),
	iron = rgb(74, 72, 72),
	lead = rgb(66, 68, 70),
	glass = rgb(40, 44, 46),
	hay = rgb(150, 132, 94),
	clay = rgb(124, 86, 66),
}

-- `tint` muted for the courtyard and its props: oak and stone in their `tone`
-- colours, planks, cloth and rope a shade darker, and hay (drawn in "dirt",
-- since the thatch variant reads as bright straw) in a dry grey-gold.
local muted = table.clone(Kit.tint)
muted.beam = Kit.tone.oak
muted.darkBeam = Kit.tone.oakDark
muted.planks = rgb(150, 128, 104)
muted.slate = Kit.tone.slate
muted.thatch = Kit.tone.hay
muted.plaster = Kit.tone.plaster
muted.rubble = Kit.tone.stone
muted.flagstone = Kit.tone.flag
muted.dirt = Kit.tone.earth
muted.bark = rgb(100, 84, 70)
muted.linen = rgb(176, 166, 146)
muted.burlap = rgb(140, 120, 90)
muted.canvas = rgb(128, 118, 100)
muted.rope = rgb(140, 122, 92)
Kit.muted = muted

-- Heraldry: Ravenhold's woad blue and ochre gold; the Black Banner's black and
-- blood red. Dyed, not painted, so neither is saturated.
Kit.heraldry = {
	ravenhold = { main = rgb(52, 64, 92), accent = rgb(166, 133, 74) },
	invader = { main = rgb(30, 28, 28), accent = rgb(106, 24, 22) },
} :: { [string]: { main: Color3, accent: Color3 } }

Kit.glowColor = rgb(176, 108, 52) -- a lit window or lantern pane: dim amber
Kit.emberColor = rgb(214, 92, 34)

function Kit.v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function spec(
	cf: CFrame,
	size: Vector3,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Build.Spec
	local s = Surfaces.get(surface)
	return {
		name = name,
		size = size,
		cframe = cf,
		color = color,
		material = s.material,
		variant = s.variant,
		decor = decor,
	}
end

-- A block in a surface. `decor` parts cast no shadow and skip touch; they still
-- collide (see Build.Spec). Props.build makes the whole prop pass-through.
function Kit.block(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Part
	return Build.part(parent, spec(cf, size, color, surface, name, decor))
end

-- A wedge in a surface: tall at its back (+Z), sloping down to its front (-Z).
function Kit.wedge(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): WedgePart
	return Build.wedge(parent, spec(cf, size, color, surface, name, decor))
end

-- A cylinder in a surface; its axis is the frame's X.
function Kit.cylinder(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Part
	return Build.cylinder(parent, spec(cf, size, color, surface, name, decor))
end

-- An upright cylinder centred on cf.
function Kit.drum(
	parent: Instance,
	cf: CFrame,
	height: number,
	radius: number,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Part
	return Kit.cylinder(
		parent,
		cf * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(height, radius * 2, radius * 2),
		color,
		surface,
		name,
		decor
	)
end

-- A round shield of painted boards: a dark leather rim, the side's colour
-- painted on, a diagonal band in its accent colour and an iron boss. The disc
-- lies across cf's X axis; `face` (+1 or -1) is the side the boss is on.
function Kit.shield(
	parent: Instance,
	cf: CFrame,
	diameter: number,
	colors: { main: Color3, accent: Color3 },
	face: number
)
	local thick = 0.18
	Kit.cylinder(parent, cf, Vector3.new(thick, diameter, diameter), rgb(70, 50, 36), "leather", "ShieldRim", true)
	local front = cf * CFrame.new(face * 0.02, 0, 0)
	Kit.cylinder(
		parent,
		front,
		Vector3.new(thick, diameter - 0.22, diameter - 0.22),
		colors.main:Lerp(Color3.new(1, 1, 1), 0.12),
		"plaster",
		"Shield",
		true
	)
	Kit.block(
		parent,
		front * CFrame.new(face * (thick / 2 + 0.01), 0, 0) * CFrame.Angles(math.rad(45), 0, 0),
		Vector3.new(0.03, diameter - 0.3, diameter * 0.16),
		colors.accent,
		"plaster",
		"ShieldBand",
		true
	)
	Kit.ball(
		parent,
		front * CFrame.new(face * (thick / 2), 0, 0),
		diameter * 0.24,
		rgb(150, 146, 140),
		"iron",
		"Boss",
		true
	)
end

function Kit.ball(
	parent: Instance,
	cf: CFrame,
	diameter: number,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Part
	return Build.ball(parent, spec(cf, Vector3.one * diameter, color, surface, name, decor))
end

-- A glowing part (coals, a lit pane, a flame): Neon, decor, no surface.
function Kit.glow(parent: Instance, cf: CFrame, size: Vector3, color: Color3, name: string?): Part
	return Build.part(parent, {
		name = name or "Glow",
		size = size,
		cframe = cf,
		color = color,
		material = Enum.Material.Neon,
		decor = true,
	})
end

-- A beam from a to b (world points), square or round. Decor unless `solid`.
function Kit.rod(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	surface: string,
	round: boolean?,
	solid: boolean?
): BasePart
	local length = (b - a).Magnitude
	local up = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local look = CFrame.lookAt((a + b) / 2, b, up)
	if round then
		-- A cylinder runs along X; turn the look frame's -Z onto X.
		return Kit.cylinder(
			parent,
			look * CFrame.Angles(0, math.pi / 2, 0),
			Vector3.new(length, thickness, thickness),
			color,
			surface,
			"Rod",
			not solid
		)
	end
	return Kit.block(parent, look, Vector3.new(thickness, thickness, length), color, surface, "Beam", not solid)
end

-- A beam between two points given in cf's local space.
function Kit.stick(
	parent: Instance,
	cf: CFrame,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	surface: string,
	round: boolean?,
	solid: boolean?
): BasePart
	return Kit.rod(parent, cf:PointToWorldSpace(a), cf:PointToWorldSpace(b), thickness, color, surface, round, solid)
end

-- A flat slab whose centre line runs from a to b (a roof slope, a ramp),
-- `width` wide along `across` (a unit vector at right angles to a-b).
function Kit.slab(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	across: Vector3,
	width: number,
	thickness: number,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Part
	local along = (b - a).Unit
	local x = across.Unit
	local y = along:Cross(x).Unit
	local cf = CFrame.fromMatrix((a + b) / 2, x, y, along)
	return Kit.block(parent, cf, Vector3.new(width, thickness, (b - a).Magnitude), color, surface, name, decor)
end

-- A triangle from two wedges. `base` is the centre of its bottom edge: X runs
-- along the bottom, Y up to the apex, Z through it (thickness centred on it).
function Kit.triangle(
	parent: Instance,
	base: CFrame,
	width: number,
	height: number,
	thickness: number,
	color: Color3,
	surface: string,
	decor: boolean?
): { WedgePart }
	local parts = {}
	for _, side in { -1, 1 } do
		local part = Kit.wedge(
			parent,
			base * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
			Vector3.new(thickness, height, width / 2),
			color,
			surface,
			"Gable",
			decor
		)
		table.insert(parts, part)
	end
	return parts
end

-- Turns a part into plain glass or a dim glow (dropping its surface).
function Kit.pane(part: BasePart, lit: boolean)
	part.MaterialVariant = ""
	part.Material = if lit then Enum.Material.Neon else Enum.Material.Glass
	part.Color = if lit then Kit.glowColor else Build.rgb(30, 28, 27)
	part.Reflectance = if lit then 0 else 0.08
	part.CastShadow = false
end

-- A round arch of voussoirs. `centre` is the arch circle's centre: X right,
-- Y up, Z through the wall. Angles in degrees, 0 at the right springing.
function Kit.arch(
	parent: Instance,
	centre: CFrame,
	innerRadius: number,
	ringWidth: number,
	depth: number,
	fromDegrees: number,
	toDegrees: number,
	stones: number,
	color: Color3,
	surface: string
)
	local step = math.rad(toDegrees - fromDegrees) / stones
	local middle = innerRadius + ringWidth / 2
	local chord = 2 * (innerRadius + ringWidth) * math.sin(step / 2) * 1.04
	for i = 0, stones - 1 do
		local angle = math.rad(fromDegrees) + step * (i + 0.5)
		local offset = Vector3.new(math.cos(angle) * middle, math.sin(angle) * middle, 0)
		Kit.block(
			parent,
			centre * CFrame.new(offset) * CFrame.Angles(0, 0, angle - math.pi / 2),
			Vector3.new(chord, ringWidth, depth),
			Build.vary(color, 0.05),
			surface,
			"Voussoir"
		)
	end
end

-- An octagonal spire (a conical roof): eight triangular faces from a ring of
-- `radius` at `base` (a world point on the axis) up to an apex `height` above.
function Kit.spire(parent: Instance, base: Vector3, radius: number, height: number, color: Color3, surface: string)
	local sides = 8
	local half = math.pi / sides
	local apothem = radius * math.cos(half)
	local width = 2 * radius * math.sin(half)
	local apex = base + Vector3.new(0, height, 0)
	local thickness = 0.4
	for i = 0, sides - 1 do
		local angle = i * 2 * half
		local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local edgeMiddle = base + radial * apothem
		local up = (apex - edgeMiddle).Unit
		local normal = (radial - up * radial:Dot(up)).Unit
		local across = up:Cross(normal)
		local frame = CFrame.fromMatrix(edgeMiddle - normal * thickness / 2, across, up, normal)
		Kit.triangle(parent, frame, width, (apex - edgeMiddle).Magnitude, thickness, Build.vary(color, 0.04), surface)
	end
end

-- Makes every part under `root` a prop: no collisions, touches or raycasts,
-- and only the bigger, opaque parts cast shadows.
function Kit.settle(root: Instance)
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			local size = item.Size
			local big = math.max(size.X, size.Y, size.Z) >= 2.5
			item.CastShadow = big and item.Transparency < 0.3 and item.Material ~= Enum.Material.Neon
		end
	end
end

-- Places a saved model (see Assets) `height` studs tall, give or take 13%,
-- turned up to `spin` radians either way. Nil if the place lacks it.
function Kit.asset(name: string, parent: Instance, cf: CFrame, height: number, spin: number): Model?
	local turn = Build.random:NextNumber(-spin, spin)
	local scale = Build.random:NextNumber(0.87, 1.13)
	return Assets.place(name, parent, cf * CFrame.Angles(0, turn, 0), height * scale)
end

return Kit
