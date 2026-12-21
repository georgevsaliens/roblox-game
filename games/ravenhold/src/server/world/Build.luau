--!strict
-- Small helpers every world module uses to make anchored parts: plain parts,
-- cylinders, wedges, beams between two points, coursed stone masonry, merlons,
-- arches, gables, and fire, smoke and light. Also the shared colour palette.
-- Every part made here counts toward Build.count, and the build yields for a
-- frame every few hundred parts so the server never freezes for long.

local Build = {}

-- One seeded random stream, so every server builds the same castle.
Build.random = Random.new(1066)
Build.count = 0

local YIELD_EVERY = 400

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Build.rgb = rgb

-- The palette: weathered stone, timber, iron, fabric. Ravenhold is royal blue
-- and gold; the Black Banner is black and blood red.
Build.colors = {
	stone = { rgb(132, 129, 122), rgb(118, 116, 111), rgb(141, 137, 128), rgb(108, 106, 103), rgb(125, 120, 110) },
	paleStone = rgb(168, 160, 144),
	darkStone = rgb(84, 82, 80),
	mortar = rgb(96, 92, 86),
	wood = rgb(104, 80, 58),
	darkWood = rgb(66, 49, 36),
	lightWood = rgb(142, 112, 80),
	iron = rgb(64, 64, 68),
	rust = rgb(92, 70, 56),
	plaster = rgb(220, 209, 184),
	roof = rgb(74, 62, 56),
	thatch = rgb(176, 146, 86),
	hay = rgb(204, 172, 92),
	moss = rgb(74, 94, 50),
	royalBlue = rgb(30, 54, 132),
	gold = rgb(214, 172, 62),
	black = rgb(24, 22, 24),
	bloodRed = rgb(122, 16, 18),
	canvas = rgb(54, 48, 44),
	slit = rgb(18, 16, 15),
	fireLight = rgb(255, 152, 72),
	windowGlow = rgb(255, 176, 96),
}

Build.stoneMaterials =
	{ Enum.Material.Cobblestone, Enum.Material.Slate, Enum.Material.Cobblestone, Enum.Material.Granite }

export type Spec = {
	name: string?,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	-- A MaterialVariant name (see Surfaces); needs the matching base material.
	variant: string?,
	transparency: number?,
	reflectance: number?,
	-- false: people and NPCs pass through it. Default true.
	collide: boolean?,
	-- Small decoration: casts no shadow, no Touched, no queries. It still
	-- collides unless `collide = false` too (and while it collides, Roblox
	-- ignores CanQuery, so raycasts still hit it).
	decor: boolean?,
}

local function finish(part: BasePart, spec: Spec, parent: Instance)
	part.Name = spec.name or "Part"
	part.Anchored = true
	part.Size = spec.size
	part.CFrame = spec.cframe
	part.Color = spec.color
	part.Material = spec.material or Enum.Material.SmoothPlastic
	if spec.variant then
		part.MaterialVariant = spec.variant
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if spec.transparency then
		part.Transparency = spec.transparency
	end
	if spec.reflectance then
		part.Reflectance = spec.reflectance
	end
	if spec.collide == false then
		part.CanCollide = false
	end
	if spec.decor then
		part.CastShadow = false
		part.CanTouch = false
		part.CanQuery = false
	end
	part.Parent = parent
	Build.count += 1
	if Build.count % YIELD_EVERY == 0 then
		task.wait()
	end
end

function Build.part(parent: Instance, spec: Spec): Part
	local part = Instance.new("Part")
	finish(part, spec, parent)
	return part
end

function Build.ball(parent: Instance, spec: Spec): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	finish(part, spec, parent)
	return part
end

-- A cylinder's axis is its local X. Spec.size is (length, diameter, diameter).
function Build.cylinder(parent: Instance, spec: Spec): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	finish(part, spec, parent)
	return part
end

-- A wedge: tall at its back (+Z), sloping down to its front (-Z).
function Build.wedge(parent: Instance, spec: Spec): WedgePart
	local part = Instance.new("WedgePart")
	finish(part, spec, parent)
	return part
end

-- The CFrame that stands a cylinder upright with its centre at `centre`.
function Build.upright(centre: Vector3): CFrame
	return CFrame.new(centre) * CFrame.Angles(0, 0, math.pi / 2)
end

-- An upright cylinder from y0 to y1 around (x, z).
function Build.column(
	parent: Instance,
	x: number,
	z: number,
	y0: number,
	y1: number,
	radius: number,
	color: Color3,
	material: Enum.Material?,
	decor: boolean?
): Part
	return Build.cylinder(parent, {
		size = Vector3.new(y1 - y0, radius * 2, radius * 2),
		cframe = Build.upright(Vector3.new(x, (y0 + y1) / 2, z)),
		color = color,
		material = material,
		decor = decor,
	})
end

-- A block from corner a to corner b (axis-aligned).
function Build.box(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	color: Color3,
	material: Enum.Material?,
	decor: boolean?
): Part
	local min, max = a:Min(b), a:Max(b)
	return Build.part(parent, {
		size = max - min,
		cframe = CFrame.new((min + max) / 2),
		color = color,
		material = material,
		decor = decor,
	})
end

-- A square beam (or a cylinder, if round) running from a to b.
function Build.beam(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	material: Enum.Material?,
	round: boolean?
): BasePart
	local length = (b - a).Magnitude
	local middle = (a + b) / 2
	-- A vertical beam needs another "up" or lookAt has no sideways axis.
	local up = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local look = CFrame.lookAt(middle, b, up)
	if round then
		-- A cylinder runs along X, so turn the look frame's Z onto X.
		return Build.cylinder(parent, {
			size = Vector3.new(length, thickness, thickness),
			cframe = look * CFrame.Angles(0, math.pi / 2, 0),
			color = color,
			material = material or Enum.Material.Wood,
			decor = true,
		})
	end
	return Build.part(parent, {
		size = Vector3.new(thickness, thickness, length),
		cframe = look,
		color = color,
		material = material or Enum.Material.Wood,
		decor = true,
	})
end

-- A colour nudged a little lighter or darker, so stone does not look flat.
function Build.vary(color: Color3, amount: number?): Color3
	local a = amount or 0.06
	local scale = 1 + Build.random:NextNumber(-a, a)
	local warm = Build.random:NextNumber(-a, a) * 0.3
	return Color3.new(
		math.clamp(color.R * scale * (1 + warm), 0, 1),
		math.clamp(color.G * scale, 0, 1),
		math.clamp(color.B * scale * (1 - warm), 0, 1)
	)
end

function Build.pick<T>(list: { T }): T
	return list[Build.random:NextInteger(1, #list)]
end

function Build.stoneColor(): Color3
	return Build.vary(Build.pick(Build.colors.stone), 0.05)
end

function Build.model(name: string, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

export type MasonryOptions = {
	courses: number?,
	blockLength: number?,
	material: Enum.Material?,
	color: Color3?,
	name: string?,
}

-- Fills the axis-aligned box from `a` to `b` with stone blocks laid in
-- courses: cut along the longer horizontal side into blocks of varied length,
-- staggered from course to course, each a slightly different grey.
function Build.masonry(parent: Instance, a: Vector3, b: Vector3, options: MasonryOptions?)
	local opts: MasonryOptions = options or {}
	local min, max = a:Min(b), a:Max(b)
	local size = max - min
	if size.X <= 0.01 or size.Y <= 0.01 or size.Z <= 0.01 then
		return
	end
	local alongX = size.X >= size.Z
	local length = if alongX then size.X else size.Z
	local courses = opts.courses or math.max(1, math.round(size.Y / 9))
	local blockLength = opts.blockLength or 12
	local courseHeight = size.Y / courses
	for course = 0, courses - 1 do
		local y0 = min.Y + course * courseHeight
		local at = 0
		-- Stagger: odd courses start with a half block.
		local first = if course % 2 == 1 then blockLength * 0.5 else blockLength
		while at < length - 0.01 do
			local piece = if at == 0 then first else blockLength * Build.random:NextNumber(0.75, 1.25)
			if length - (at + piece) < blockLength * 0.4 then
				piece = length - at
			end
			local s0, s1 = at, math.min(at + piece, length)
			local lo, hi
			if alongX then
				lo = Vector3.new(min.X + s0, y0, min.Z)
				hi = Vector3.new(min.X + s1, y0 + courseHeight, max.Z)
			else
				lo = Vector3.new(min.X, y0, min.Z + s0)
				hi = Vector3.new(max.X, y0 + courseHeight, min.Z + s1)
			end
			local part = Build.box(
				parent,
				lo,
				hi,
				if opts.color then Build.vary(opts.color, 0.05) else Build.stoneColor(),
				opts.material or Build.pick(Build.stoneMaterials)
			)
			if opts.name then
				part.Name = opts.name
			end
			at = s1
		end
	end
end

export type MerlonOptions = {
	width: number?,
	gap: number?,
	height: number?,
	depth: number?,
	color: Color3?,
}

-- Merlons (the raised teeth of a battlement) standing on the straight line
-- from a to b, which runs along the top of a parapet.
function Build.merlons(parent: Instance, a: Vector3, b: Vector3, options: MerlonOptions?)
	local opts: MerlonOptions = options or {}
	local width = opts.width or 3
	local gap = opts.gap or 2
	local height = opts.height or 3.5
	local depth = opts.depth or 1.5
	local length = (b - a).Magnitude
	if length < width then
		return
	end
	local direction = (b - a).Unit
	local count = math.max(1, math.floor((length + gap) / (width + gap)))
	local spacing = if count > 1 then (length - count * width) / (count - 1) else 0
	for i = 0, count - 1 do
		local offset = if count > 1 then width / 2 + i * (width + spacing) else length / 2
		local position = a + direction * offset + Vector3.new(0, height / 2, 0)
		Build.part(parent, {
			name = "Merlon",
			size = Vector3.new(depth, height, width),
			cframe = CFrame.lookAt(position, position + direction),
			color = opts.color or Build.stoneColor(),
			material = Enum.Material.Cobblestone,
		})
	end
end

-- An arch of wedge-like stones (voussoirs). `centre` is the centre of the
-- arch's circle: its X points right, Y up and Z through the wall. Angles are
-- in degrees, 0 at the right springing and 180 at the left.
function Build.arch(
	parent: Instance,
	centre: CFrame,
	innerRadius: number,
	ringWidth: number,
	depth: number,
	fromDegrees: number,
	toDegrees: number,
	stones: number,
	color: Color3?,
	material: Enum.Material?
)
	local step = math.rad(toDegrees - fromDegrees) / stones
	local middle = innerRadius + ringWidth / 2
	local chord = 2 * (innerRadius + ringWidth) * math.sin(step / 2) * 1.04
	for i = 0, stones - 1 do
		local angle = math.rad(fromDegrees) + step * (i + 0.5)
		local offset = Vector3.new(math.cos(angle) * middle, math.sin(angle) * middle, 0)
		Build.part(parent, {
			name = "Voussoir",
			size = Vector3.new(chord, ringWidth, depth),
			cframe = centre * CFrame.new(offset) * CFrame.Angles(0, 0, angle - math.pi / 2),
			color = if color then Build.vary(color, 0.05) else Build.stoneColor(),
			material = material or Enum.Material.Limestone,
		})
	end
end

-- A triangle (a gable end, a tent's back) from two wedges. `base` is the
-- centre of its bottom edge: X along the bottom, Y up, Z through it.
function Build.gable(
	parent: Instance,
	base: CFrame,
	width: number,
	height: number,
	thickness: number,
	color: Color3,
	material: Enum.Material?
)
	for _, side in { -1, 1 } do
		Build.wedge(parent, {
			name = "Gable",
			size = Vector3.new(thickness, height, width / 2),
			cframe = base * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
			color = color,
			material = material,
		})
	end
end

-- Flames (a Fire) and a warm light on a part.
function Build.flame(part: BasePart, size: number, range: number, brightness: number?)
	local fire = Instance.new("Fire")
	fire.Size = size
	fire.Heat = size * 2
	fire.Color = rgb(255, 128, 40)
	fire.SecondaryColor = rgb(255, 60, 10)
	fire.Parent = part
	Build.light(part, range, brightness or 1.5)
end

function Build.light(part: BasePart, range: number, brightness: number, color: Color3?)
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = color or Build.colors.fireLight
	light.Shadows = false
	light.Parent = part
end

-- Narrow at the chimney, then entrained in the same wind as the standards.
function Build.smoke(part: BasePart, size: number, opacity: number?)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Woodsmoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(rgb(128, 121, 112), rgb(191, 186, 177))
	smoke.Lifetime = NumberRange.new(3.8, 6)
	smoke.Rate = 4
	smoke.Speed = NumberRange.new(3, 5)
	smoke.Acceleration = Vector3.new(0, 1.2, 0)
	smoke.Drag = 0.42
	smoke.WindAffectsDrag = true
	smoke.SpreadAngle = Vector2.new(9, 9)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-26, 26)
	smoke.Size = NumberSequence.new(size * 0.45, size * 3.5)
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 1 - (opacity or 0.15)),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Parent = part
end

-- A wall torch: an iron bracket on the wall at `at`, a stick leaning out along
-- `out` (a horizontal unit vector away from the wall), flames and warm light.
function Build.torch(parent: Instance, at: Vector3, out: Vector3)
	local c = Build.colors
	Build.part(parent, {
		name = "TorchBracket",
		size = Vector3.new(0.6, 1, 0.6),
		cframe = CFrame.lookAt(at, at + out),
		color = c.iron,
		material = Enum.Material.Metal,
		decor = true,
	})
	local tip = at + out * 0.9 + Vector3.new(0, 1.6, 0)
	Build.beam(parent, at + out * 0.2, tip, 0.3, c.darkWood, Enum.Material.Wood, true)
	local head = Build.part(parent, {
		name = "TorchHead",
		size = Vector3.new(0.5, 0.5, 0.5),
		cframe = CFrame.new(tip),
		color = rgb(40, 30, 24),
		material = Enum.Material.Fabric,
		decor = true,
	})
	Build.flame(head, 2.2, 16, 1.3)
end

function Build.candle(parent: Model, position: Vector3): Part
	local wick = Build.part(parent, {
		name = "Wick",
		size = Vector3.new(0.04, 0.09, 0.04),
		cframe = CFrame.new(position),
		material = Enum.Material.Wood,
		color = rgb(45, 38, 28),
		collide = false,
		decor = true,
	})
	local flame = Instance.new("ParticleEmitter")
	flame.Name = "CandleFlame"
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.Color = ColorSequence.new(rgb(255, 216, 133), rgb(226, 105, 29))
	flame.LightEmission = 0.75
	flame.LightInfluence = 0
	flame.Rate = 32
	flame.Lifetime = NumberRange.new(0.22, 0.31)
	flame.Speed = NumberRange.new(0.96, 1.18)
	flame.SpreadAngle = Vector2.new(5, 5)
	flame.Size = NumberSequence.new(0.24, 0.03)
	flame.Transparency = NumberSequence.new(0.13, 0.78)
	flame.Parent = wick
	return wick
end

return Build
