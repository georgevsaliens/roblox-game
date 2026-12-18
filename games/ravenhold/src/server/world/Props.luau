--!strict
-- Props shared by the courtyard, the field and the war camps: barrels, crates,
-- hay, carts, training dummies, braziers, banners, weapon racks, tents,
-- campfires and stakes. Each is built around `cf`, a frame on the ground at the
-- prop's centre whose front (-Z) is the way the prop faces. All are decoration:
-- they cast no shadow and are skipped by raycasts, but people bump into them.

local Build = require(script.Parent.Build)

export type Side = "ravenhold" | "invader"

local Props = {}

local c = Build.colors
local M = Enum.Material

local function at(cf: CFrame, x: number, y: number, z: number): CFrame
	return cf * CFrame.new(x, y, z)
end

local function block(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	name: string?
): Part
	return Build.part(parent, {
		name = name,
		size = size,
		cframe = cf,
		color = color,
		material = material,
		decor = true,
	})
end

-- An upright cylinder at a local frame.
local function drum(
	parent: Instance,
	cf: CFrame,
	height: number,
	radius: number,
	color: Color3,
	material: Enum.Material
): Part
	return Build.cylinder(parent, {
		size = Vector3.new(height, radius * 2, radius * 2),
		cframe = cf * CFrame.Angles(0, 0, math.pi / 2),
		color = color,
		material = material,
		decor = true,
	})
end

-- A beam between two local points of cf.
local function stick(
	parent: Instance,
	cf: CFrame,
	a: Vector3,
	b: Vector3,
	thickness: number,
	color: Color3,
	round: boolean?
)
	Build.beam(parent, cf:PointToWorldSpace(a), cf:PointToWorldSpace(b), thickness, color, M.Wood, round)
end

local function colorsFor(side: Side): (Color3, Color3)
	if side == "ravenhold" then
		return c.royalBlue, c.gold
	end
	return c.black, c.bloodRed
end

---------------------------------------------------------------------------

local function barrel(parent: Instance, cf: CFrame)
	drum(parent, at(cf, 0, 1.6, 0), 3.2, 1.15, Build.vary(c.wood, 0.08), M.WoodPlanks)
	for _, y in { 0.6, 2.6 } do
		drum(parent, at(cf, 0, y, 0), 0.25, 1.2, c.iron, M.Metal)
	end
end

local function barrels(parent: Instance, cf: CFrame)
	barrel(parent, at(cf, -1.2, 0, 0.6))
	barrel(parent, at(cf, 1.3, 0, 0.4))
	barrel(parent, at(cf, 0, 0, -1.4))
end

local function crate(parent: Instance, cf: CFrame, s: number)
	block(
		parent,
		cf * CFrame.new(0, s / 2, 0),
		Vector3.new(s, s, s),
		Build.vary(c.lightWood, 0.1),
		M.WoodPlanks,
		"Crate"
	)
end

local function crates(parent: Instance, cf: CFrame)
	crate(parent, at(cf, -1.1, 0, 0), 2.2)
	crate(parent, at(cf, 1.2, 0, 0.3) * CFrame.Angles(0, 0.3, 0), 2.2)
	crate(parent, at(cf, -0.9, 2.2, 0.1) * CFrame.Angles(0, -0.2, 0), 1.8)
end

local function hayStack(parent: Instance, cf: CFrame)
	local size = Vector3.new(3.6, 1.8, 2.2)
	for i, offset in { Vector3.new(-1.9, 0.9, 0), Vector3.new(1.9, 0.9, 0), Vector3.new(0, 2.7, 0) } do
		block(
			parent,
			at(cf, offset.X, offset.Y, offset.Z) * CFrame.Angles(0, (i - 2) * 0.08, 0),
			size,
			Build.vary(c.hay, 0.06),
			M.Grass,
			"HayBale"
		)
	end
	stick(parent, cf, Vector3.new(2.6, 0, 1.6), Vector3.new(1.4, 4.4, 0.6), 0.2, c.lightWood, true)
end

local function wheel(parent: Instance, cf: CFrame)
	Build.cylinder(parent, {
		name = "Wheel",
		size = Vector3.new(0.4, 3.2, 3.2),
		cframe = cf,
		color = c.darkWood,
		material = M.Wood,
		decor = true,
	})
end

-- A hand cart: its long side along local Z, shafts toward the front.
local function cart(parent: Instance, cf: CFrame)
	block(parent, at(cf, 0, 1.9, 0), Vector3.new(3.6, 0.3, 6), Build.vary(c.wood), M.WoodPlanks, "CartBed")
	for _, x in { -1.7, 1.7 } do
		block(parent, at(cf, x, 2.5, 0), Vector3.new(0.2, 1, 6), Build.vary(c.wood), M.WoodPlanks)
		wheel(parent, at(cf, x * 1.18, 1.6, 0.8))
	end
	block(parent, at(cf, 0, 2.5, 3), Vector3.new(3.6, 1, 0.2), Build.vary(c.wood), M.WoodPlanks)
	stick(parent, cf, Vector3.new(-1.2, 1.9, -3), Vector3.new(-1.2, 0.6, -6.5), 0.25, c.wood)
	stick(parent, cf, Vector3.new(1.2, 1.9, -3), Vector3.new(1.2, 0.6, -6.5), 0.25, c.wood)
	block(parent, at(cf, 0.4, 2.6, 0.8), Vector3.new(1.6, 1.2, 1.4), c.hay, M.Fabric, "Sack")
	block(
		parent,
		at(cf, -0.7, 2.5, -1.2) * CFrame.Angles(0, 0.4, 0),
		Vector3.new(1.4, 1, 1.2),
		Build.vary(c.plaster, 0.1),
		M.Fabric,
		"Sack"
	)
end

local function woodpile(parent: Instance, cf: CFrame)
	local rows = { { -1.5, 0, 1.5 }, { -0.75, 0.75 }, { 0 } }
	for level, row in rows do
		for _, x in row do
			Build.cylinder(parent, {
				name = "Log",
				size = Vector3.new(5, 1.4, 1.4),
				cframe = at(cf, x, 0.7 + (level - 1) * 1.2, 0) * CFrame.Angles(0, math.pi / 2, 0),
				color = Build.vary(c.wood, 0.12),
				material = M.Wood,
				decor = true,
			})
		end
	end
	drum(parent, at(cf, 3, 0.8, 1), 1.6, 0.9, c.lightWood, M.Wood)
	stick(parent, cf, Vector3.new(3, 1.6, 1), Vector3.new(3.4, 3.2, 1.3), 0.2, c.lightWood)
end

local function dummy(parent: Instance, cf: CFrame)
	block(parent, at(cf, 0, 0.2, 0), Vector3.new(2, 0.4, 2), c.darkWood, M.Wood)
	drum(parent, at(cf, 0, 2.6, 0), 5, 0.25, c.wood, M.Wood)
	stick(parent, cf, Vector3.new(-1.8, 3.6, 0), Vector3.new(1.8, 3.6, 0), 0.3, c.wood)
	block(parent, at(cf, 0, 3.4, 0), Vector3.new(1.6, 2.2, 1), c.hay, M.Fabric, "StrawBody")
	Build.ball(parent, {
		name = "StrawHead",
		size = Vector3.new(1.2, 1.2, 1.2),
		cframe = at(cf, 0, 5.1, 0),
		color = Build.vary(c.plaster, 0.1),
		material = M.Fabric,
		decor = true,
	})
end

-- An archery butt facing its front (-Z).
local function target(parent: Instance, cf: CFrame)
	stick(parent, cf, Vector3.new(-1.6, 0, 0.6), Vector3.new(-0.8, 4.4, 0), 0.3, c.wood)
	stick(parent, cf, Vector3.new(1.6, 0, 0.6), Vector3.new(0.8, 4.4, 0), 0.3, c.wood)
	stick(parent, cf, Vector3.new(0, 0, 2.2), Vector3.new(0, 4.4, 0.4), 0.3, c.wood)
	local face = at(cf, 0, 3, -0.3) * CFrame.Angles(0, math.pi / 2, 0)
	for i, ring in { { 4, c.hay }, { 2.8, Build.rgb(200, 190, 170) }, { 1.6, c.bloodRed }, { 0.7, c.gold } } do
		Build.cylinder(parent, {
			name = "TargetRing",
			size = Vector3.new(0.5 + i * 0.05, ring[1] :: number, ring[1] :: number),
			cframe = face * CFrame.new(-i * 0.03, 0, 0),
			color = ring[2] :: Color3,
			material = M.Fabric,
			decor = true,
		})
	end
end

local function brazier(parent: Instance, cf: CFrame)
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		stick(
			parent,
			cf,
			Vector3.new(math.cos(a) * 1.4, 0, math.sin(a) * 1.4),
			Vector3.new(math.cos(a) * 0.7, 2.8, math.sin(a) * 0.7),
			0.25,
			c.iron
		)
	end
	drum(parent, at(cf, 0, 3, 0), 0.9, 1.2, c.iron, M.CorrodedMetal)
	local coals = drum(parent, at(cf, 0, 3.45, 0), 0.1, 1.05, Build.rgb(255, 110, 40), M.Neon)
	Build.flame(coals, 3, 20, 1.8)
end

-- A hanging banner: a rod at `top`, cloth falling `length` below it, facing
-- the frame's front. Ravenhold: blue with a gold lozenge; invaders: black
-- with a red one.
function Props.banner(parent: Instance, top: CFrame, width: number, length: number, side: Side)
	local main, accent = colorsFor(side)
	stick(parent, top, Vector3.new(-width / 2 - 0.4, 0, 0), Vector3.new(width / 2 + 0.4, 0, 0), 0.25, c.darkWood, true)
	block(parent, top * CFrame.new(0, -length / 2, 0), Vector3.new(width, length, 0.15), main, M.Fabric, "Banner")
	block(
		parent,
		top * CFrame.new(0, -length + 0.3, -0.03),
		Vector3.new(width, 0.5, 0.16),
		accent,
		M.Fabric,
		"BannerTrim"
	)
	block(parent, top * CFrame.new(0, -0.4, -0.03), Vector3.new(width, 0.3, 0.16), accent, M.Fabric, "BannerTrim")
	local s = width * 0.42
	block(
		parent,
		top * CFrame.new(0, -length * 0.45, -0.05) * CFrame.Angles(0, 0, math.pi / 4),
		Vector3.new(s, s, 0.16),
		accent,
		M.Fabric,
		"Emblem"
	)
	block(
		parent,
		top * CFrame.new(0, -length * 0.45, -0.08) * CFrame.Angles(0, 0, math.pi / 4),
		Vector3.new(s * 0.45, s * 0.45, 0.16),
		main,
		M.Fabric,
		"Emblem"
	)
end

-- A flag on a pole, flying east (+X) with the wind in three wavy panels.
function Props.flag(parent: Instance, base: Vector3, height: number, flagLength: number, side: Side)
	local main, accent = colorsFor(side)
	Build.column(parent, base.X, base.Z, base.Y, base.Y + height, 0.2, c.darkWood, M.Wood, true)
	Build.ball(parent, {
		name = "Finial",
		size = Vector3.new(0.7, 0.7, 0.7),
		cframe = CFrame.new(base + Vector3.new(0, height + 0.3, 0)),
		color = c.gold,
		material = M.Metal,
		decor = true,
	})
	local flagHeight = flagLength * 0.6
	local panel = flagLength / 3
	local x = base.X + 0.2
	for i = 1, 3 do
		local yaw = if i == 2 then 0.14 else -0.1
		local centre = Vector3.new(x + panel / 2, base.Y + height - flagHeight / 2 - 0.3, base.Z)
		block(
			parent,
			CFrame.new(centre) * CFrame.Angles(0, yaw, 0),
			Vector3.new(panel + 0.1, flagHeight, 0.12),
			main,
			M.Fabric,
			"Flag"
		)
		block(
			parent,
			CFrame.new(centre - Vector3.new(0, flagHeight * 0.05, 0)) * CFrame.Angles(0, yaw, 0),
			Vector3.new(panel + 0.1, flagHeight * 0.22, 0.14),
			accent,
			M.Fabric,
			"FlagStripe"
		)
		x += panel * 0.99
	end
end

local function bannerPole(parent: Instance, cf: CFrame, side: Side)
	drum(parent, at(cf, 0, 5, 0), 10, 0.2, c.darkWood, M.Wood)
	Build.ball(parent, {
		size = Vector3.new(0.6, 0.6, 0.6),
		cframe = at(cf, 0, 10.2, 0),
		color = c.gold,
		material = M.Metal,
		decor = true,
	})
	Props.banner(parent, at(cf, 0, 9.4, -0.3), 2.6, 5, side)
end

local function weaponRack(parent: Instance, cf: CFrame, side: Side)
	for _, x in { -2.2, 2.2 } do
		stick(parent, cf, Vector3.new(x, 0, 0), Vector3.new(x, 4, 0), 0.4, c.wood)
	end
	stick(parent, cf, Vector3.new(-2.4, 3.6, 0), Vector3.new(2.4, 3.6, 0), 0.3, c.wood)
	stick(parent, cf, Vector3.new(-2.4, 0.8, 0.3), Vector3.new(2.4, 0.8, 0.3), 0.3, c.wood)
	local _, accent = colorsFor(side)
	for i = 0, 3 do
		local x = -1.5 + i
		stick(parent, cf, Vector3.new(x, 0.2, 0.5), Vector3.new(x, 4.8, -0.2), 0.18, c.lightWood, true)
		block(
			parent,
			cf * CFrame.new(x, 5.2, -0.25) * CFrame.Angles(math.rad(-8), 0, 0),
			Vector3.new(0.3, 0.9, 0.1),
			c.iron,
			M.Metal,
			"SpearTip"
		)
	end
	-- A shield leaning on the rack in the side's colours.
	Build.cylinder(parent, {
		name = "Shield",
		size = Vector3.new(0.2, 2.4, 2.4),
		cframe = at(cf, 3, 1.2, -0.4) * CFrame.Angles(0, math.pi / 2, math.rad(80)),
		color = accent,
		material = M.Wood,
		decor = true,
	})
end

local function bench(parent: Instance, cf: CFrame)
	block(parent, at(cf, 0, 1.4, 0), Vector3.new(1.4, 0.3, 4.4), Build.vary(c.wood), M.WoodPlanks, "Bench")
	for _, z in { -1.8, 1.8 } do
		block(parent, at(cf, 0, 0.65, z), Vector3.new(1.2, 1.3, 0.3), c.darkWood, M.Wood)
	end
	drum(parent, at(cf, 0.2, 1.85, 0.8), 0.6, 0.25, c.iron, M.Metal)
end

local function well(parent: Instance, cf: CFrame)
	for i = 0, 7 do
		local a = i * math.pi / 4
		block(
			parent,
			at(cf, math.cos(a) * 2.6, 1.3, math.sin(a) * 2.6) * CFrame.Angles(0, -a, 0),
			Vector3.new(1.1, 2.6, 2.3),
			Build.stoneColor(),
			M.Cobblestone,
			"WellStone"
		)
	end
	drum(parent, at(cf, 0, 0.9, 0), 0.2, 2.2, Build.rgb(40, 52, 50), M.Glass)
	for _, x in { -2.6, 2.6 } do
		stick(parent, cf, Vector3.new(x, 2.4, 0), Vector3.new(x, 6.6, 0), 0.45, c.wood)
	end
	stick(parent, cf, Vector3.new(-3, 5.6, 0), Vector3.new(3, 5.6, 0), 0.4, c.darkWood, true)
	for _, side in { -1, 1 } do
		block(
			parent,
			at(cf, 0, 7.1, side * 1.15) * CFrame.Angles(side * math.rad(35), 0, 0),
			Vector3.new(6.4, 0.25, 2.8),
			c.roof,
			M.WoodPlanks,
			"WellRoof"
		)
	end
	drum(parent, at(cf, 0.6, 4.2, 0), 0.8, 0.45, c.wood, M.WoodPlanks)
	stick(parent, cf, Vector3.new(0.6, 4.6, 0), Vector3.new(0.6, 5.6, 0), 0.06, Build.rgb(150, 130, 100))
end

-- An A-frame tent opening toward its front (-Z): dark canvas, a ridge pole,
-- a closed back and one flap thrown open.
local function tent(parent: Instance, cf: CFrame)
	local halfWidth, height, length = 3.8, 5.2, 9
	local slant = math.sqrt(halfWidth * halfWidth + height * height)
	local angle = math.atan2(height, halfWidth)
	local canvas = Build.vary(c.canvas, 0.1)
	for _, side in { -1, 1 } do
		block(
			parent,
			at(cf, side * halfWidth / 2, height / 2, 0) * CFrame.Angles(0, 0, -side * angle),
			Vector3.new(slant, 0.2, length),
			canvas,
			M.Fabric,
			"TentPanel"
		)
	end
	Build.gable(parent, at(cf, 0, 0, length / 2), halfWidth * 2, height, 0.2, canvas, M.Fabric)
	stick(
		parent,
		cf,
		Vector3.new(0, height, -length / 2 - 0.6),
		Vector3.new(0, height, length / 2 + 0.6),
		0.25,
		c.darkWood,
		true
	)
	for _, z in { -length / 2 - 0.4, length / 2 + 0.4 } do
		stick(parent, cf, Vector3.new(0, 0, z), Vector3.new(0, height + 0.8, z), 0.25, c.darkWood, true)
	end
	block(
		parent,
		at(cf, -halfWidth * 0.7, height * 0.45, -length / 2 - 0.9) * CFrame.Angles(0, 0.7, -angle * 0.6),
		Vector3.new(slant * 0.8, 0.15, 2.2),
		canvas,
		M.Fabric,
		"TentFlap"
	)
	block(
		parent,
		at(cf, halfWidth * 0.5, height * 0.62, -length / 2 + 0.05),
		Vector3.new(0.9, 1.6, 0.1),
		c.bloodRed,
		M.Fabric,
		"TentMark"
	)
end

local function campfire(parent: Instance, cf: CFrame)
	for i = 0, 6 do
		local a = i * math.pi * 2 / 7
		block(
			parent,
			at(cf, math.cos(a) * 1.9, 0.3, math.sin(a) * 1.9) * CFrame.Angles(0, a, 0.2),
			Vector3.new(1, 0.7, 0.9),
			Build.vary(c.darkStone, 0.12),
			M.Slate,
			"FireStone"
		)
	end
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		stick(
			parent,
			cf,
			Vector3.new(math.cos(a) * 1.4, 0.1, math.sin(a) * 1.4),
			Vector3.new(0, 1.3, 0),
			0.4,
			c.darkWood,
			true
		)
	end
	local embers =
		block(parent, at(cf, 0, 0.15, 0), Vector3.new(1.8, 0.2, 1.8), Build.rgb(255, 96, 30), M.Neon, "Embers")
	Build.flame(embers, 4, 26, 2)
	Build.smoke(embers, 6, 0.12)
	-- A log to sit on.
	Build.cylinder(parent, {
		size = Vector3.new(4, 1.2, 1.2),
		cframe = at(cf, 0, 0.6, 3.4) * CFrame.Angles(0, 0.2, 0),
		color = c.wood,
		material = M.Wood,
		decor = true,
	})
end

local function lumber(parent: Instance, cf: CFrame)
	for level = 0, 2 do
		for i = 0, 3 - level do
			Build.cylinder(parent, {
				name = "Timber",
				size = Vector3.new(9, 1.3, 1.3),
				cframe = at(cf, -1.95 + level * 0.65 + i * 1.3, 0.65 + level * 1.1, 0)
					* CFrame.Angles(0, math.pi / 2, 0),
				color = Build.vary(c.lightWood, 0.1),
				material = M.Wood,
				decor = true,
			})
		end
	end
end

local function ladder(parent: Instance, cf: CFrame)
	for _, x in { -0.9, 0.9 } do
		block(parent, at(cf, x, 0, 0), Vector3.new(0.3, 0.3, 10), c.wood, M.Wood, "LadderRail")
	end
	for i = 0, 4 do
		block(parent, at(cf, 0, 0, -4 + i * 2), Vector3.new(1.8, 0.2, 0.25), c.lightWood, M.Wood, "LadderRung")
	end
end

local function ladders(parent: Instance, cf: CFrame)
	ladder(parent, at(cf, -1.2, 0.2, 0))
	ladder(parent, at(cf, 1.1, 0.2, 0.4) * CFrame.Angles(0, 0.08, 0))
	ladder(parent, at(cf, 0, 0.55, 0.2) * CFrame.Angles(0, -0.12, 0))
end

-- A run of sharpened palisade stakes leaning outward (+Z, away from a camp).
local function stakes(parent: Instance, cf: CFrame)
	block(parent, at(cf, 0, 1.4, 0.2), Vector3.new(8, 0.4, 0.4), c.darkWood, M.Wood, "StakeRail")
	for i = 0, 4 do
		local x = -3.4 + i * 1.7
		stick(
			parent,
			cf,
			Vector3.new(x, -0.5, -0.4),
			Vector3.new(x, 5 + (i % 2) * 0.8, 1.4),
			0.55,
			Build.vary(c.wood, 0.1),
			true
		)
	end
end

-- Anti-cavalry stakes for the field: a log with crossed, sharpened stakes.
local function cheval(parent: Instance, cf: CFrame)
	Build.cylinder(parent, {
		name = "ChevalLog",
		size = Vector3.new(8, 0.9, 0.9),
		cframe = at(cf, 0, 1.4, 0) * CFrame.Angles(0, math.pi / 2, 0),
		color = c.darkWood,
		material = M.Wood,
		decor = true,
	})
	for i = 0, 3 do
		local z = -3 + i * 2
		stick(parent, cf, Vector3.new(-1.8, 0, z), Vector3.new(1.8, 3, z), 0.3, c.wood, true)
		stick(parent, cf, Vector3.new(1.8, 0, z), Vector3.new(-1.8, 3, z), 0.3, c.wood, true)
	end
end

-- A weathered stone or boulder of about `size` studs.
function Props.rock(parent: Instance, cf: CFrame, size: number)
	local grey = Build.vary(Build.colors.darkStone, 0.15)
	block(
		parent,
		cf * CFrame.new(0, size * 0.3, 0) * CFrame.Angles(0.3, 0.5, 0.2),
		Vector3.new(size * 1.4, size, size * 1.1),
		grey,
		M.Slate,
		"Rock"
	)
	block(
		parent,
		cf * CFrame.new(size * 0.5, size * 0.15, size * 0.3) * CFrame.Angles(-0.2, 1.1, 0.4),
		Vector3.new(size * 0.8, size * 0.6, size * 0.7),
		Build.vary(grey, 0.08),
		M.Rock,
		"Rock"
	)
end

local BUILDERS: { [string]: (Instance, CFrame, Side) -> () } = {
	barrels = function(p, cf, _)
		barrels(p, cf)
	end,
	crates = function(p, cf, _)
		crates(p, cf)
	end,
	hayStack = function(p, cf, _)
		hayStack(p, cf)
	end,
	cart = function(p, cf, _)
		cart(p, cf)
	end,
	woodpile = function(p, cf, _)
		woodpile(p, cf)
	end,
	dummy = function(p, cf, _)
		dummy(p, cf)
	end,
	target = function(p, cf, _)
		target(p, cf)
	end,
	brazier = function(p, cf, _)
		brazier(p, cf)
	end,
	bannerPole = bannerPole,
	banner = bannerPole,
	weaponRack = weaponRack,
	bench = function(p, cf, _)
		bench(p, cf)
	end,
	well = function(p, cf, _)
		well(p, cf)
	end,
	tent = function(p, cf, _)
		tent(p, cf)
	end,
	campfire = function(p, cf, _)
		campfire(p, cf)
	end,
	lumber = function(p, cf, _)
		lumber(p, cf)
	end,
	ladders = function(p, cf, _)
		ladders(p, cf)
	end,
	stakes = function(p, cf, side)
		if side == "invader" then
			stakes(p, cf)
		else
			cheval(p, cf)
		end
	end,
	stone = function(p, cf, _)
		Props.rock(p, cf, 1.6)
	end,
}

-- Builds one prop of this kind (a WorldPlan spot kind) at cf, in a Model.
function Props.build(kind: string, parent: Instance, cf: CFrame, side: Side)
	local builder = BUILDERS[kind]
	assert(builder, `no prop called {kind}`)
	local model = Build.model(kind, parent)
	builder(model, cf, side)
end

return Props
