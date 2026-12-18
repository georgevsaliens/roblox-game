--!strict
-- The keep and the princess's dais in front of it.
-- Keep: a massive coursed-stone block on a plinth, limestone string courses,
-- corner pilasters, battlements, four corbelled corner turrets, arched windows
-- glowing with warm light, a tall arched (decorative) door facing north,
-- Ravenhold banners and a great flag on the roof.
-- Dais: two round tiers, the throne on its south side behind the princess, a
-- blue-and-gold canopy on four posts, candles, and a royal red carpet from the
-- player spawn to the dais. PRINCESS's own spot stays free.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Keep = {}

local c = Build.colors
local M = Enum.Material

local K = MapLayout.KEEP
local HEIGHT = MapLayout.KEEP_HEIGHT
local ROOF = HEIGHT - 6 -- the roof inside the battlements
local PARAPET_TOP = HEIGHT - 3
local NORTH = K.minZ

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- An arched window on a face: a stone surround, a glowing pane, and a sill.
-- `frame` sits at the window's centre on the face, its front pointing out.
local function window(model: Model, frame: CFrame, width: number, height: number, lit: boolean)
	Build.part(model, {
		name = "WindowSurround",
		size = v(width + 0.8, height + 0.8, 0.3),
		cframe = frame * CFrame.new(0, 0, -0.1),
		color = c.paleStone,
		material = M.Limestone,
		decor = true,
	})
	local pane = Build.part(model, {
		name = "WindowGlow",
		size = v(width, height, 0.2),
		cframe = frame * CFrame.new(0, 0, -0.2),
		color = c.windowGlow,
		material = M.Neon,
		transparency = 0.25,
		decor = true,
	})
	-- The round head of the arch: a disc of the same glow, half above the pane.
	Build.cylinder(model, {
		name = "WindowGlow",
		size = v(0.2, width, width),
		cframe = frame * CFrame.new(0, height / 2, -0.2) * CFrame.Angles(0, math.pi / 2, 0),
		color = c.windowGlow,
		material = M.Neon,
		transparency = 0.25,
		decor = true,
	})
	Build.part(model, {
		name = "WindowBars",
		size = v(0.15, height + width / 2, 0.25),
		cframe = frame * CFrame.new(0, width / 4, -0.3),
		color = c.iron,
		material = M.Metal,
		decor = true,
	})
	if lit then
		Build.light(pane, 14, 1.2, c.windowGlow)
	end
end

local function body(model: Model)
	Build.box(
		model,
		v(K.minX - 0.6, -4, K.minZ - 0.6),
		v(K.maxX + 0.6, 3, K.maxZ + 0.6),
		Build.stoneColor(),
		M.Cobblestone
	)
	Build.masonry(model, v(K.minX, 3, K.minZ), v(K.maxX, ROOF, K.maxZ), { courses = 4, blockLength = 11 })
	-- Limestone string courses and the corner pilasters.
	for _, y in { 15, 28 } do
		Build.box(
			model,
			v(K.minX - 0.4, y, K.minZ - 0.4),
			v(K.maxX + 0.4, y + 0.7, K.maxZ + 0.4),
			c.paleStone,
			M.Limestone,
			true
		)
	end
	for _, x in { K.minX, K.maxX } do
		for _, z in { K.minZ, K.maxZ } do
			Build.box(model, v(x - 1, 3, z - 1), v(x + 1, ROOF, z + 1), Build.stoneColor(), M.Cobblestone)
		end
	end
	-- Battlements: a parapet round the roof with merlons.
	local t = 1.5
	local function parapet(a: Vector3, b: Vector3)
		Build.box(model, a, b, Build.stoneColor(), M.Cobblestone)
	end
	parapet(v(K.minX, ROOF, K.minZ), v(K.maxX, PARAPET_TOP, K.minZ + t))
	parapet(v(K.minX, ROOF, K.maxZ - t), v(K.maxX, PARAPET_TOP, K.maxZ))
	parapet(v(K.minX, ROOF, K.minZ + t), v(K.minX + t, PARAPET_TOP, K.maxZ - t))
	parapet(v(K.maxX - t, ROOF, K.minZ + t), v(K.maxX, PARAPET_TOP, K.maxZ - t))
	local h = t / 2
	Build.merlons(model, v(K.minX + 5, PARAPET_TOP, K.minZ + h), v(K.maxX - 5, PARAPET_TOP, K.minZ + h), { height = 3 })
	Build.merlons(model, v(K.minX + 5, PARAPET_TOP, K.maxZ - h), v(K.maxX - 5, PARAPET_TOP, K.maxZ - h), { height = 3 })
	Build.merlons(model, v(K.minX + h, PARAPET_TOP, K.minZ + 5), v(K.minX + h, PARAPET_TOP, K.maxZ - 5), { height = 3 })
	Build.merlons(model, v(K.maxX - h, PARAPET_TOP, K.minZ + 5), v(K.maxX - h, PARAPET_TOP, K.maxZ - 5), { height = 3 })
end

-- Round turrets on the corners, corbelled out from the walls high up.
local function turrets(model: Model)
	local radius = 4
	for _, x in { K.minX, K.maxX } do
		for _, z in { K.minZ, K.maxZ } do
			for i, ring in { { 26, 27, 2.2 }, { 27, 28, 3.2 } } do
				Build.column(model, x, z, ring[1], ring[2], ring[3], Build.stoneColor(), M.Cobblestone, i == 1)
			end
			Build.column(model, x, z, 28, HEIGHT + 4, radius, Build.stoneColor(), M.Cobblestone)
			Build.column(model, x, z, HEIGHT + 3.6, HEIGHT + 4.3, radius + 0.4, c.paleStone, M.Limestone, true)
			for k = 0, 5 do
				local a = k * math.pi / 3
				Build.part(model, {
					name = "Merlon",
					size = v(1.2, 2.2, 1.8),
					cframe = CFrame.new(
						x + math.cos(a) * (radius - 0.6),
						HEIGHT + 5.4,
						z + math.sin(a) * (radius - 0.6)
					) * CFrame.Angles(0, -a, 0),
					color = Build.stoneColor(),
					material = M.Cobblestone,
				})
			end
			-- A narrow slit facing outward.
			local out = Vector3.new(math.sign(x), 0, math.sign(z)).Unit
			local at = v(x, 36, z) + out * (radius + 0.02)
			Build.part(model, {
				name = "ArrowSlit",
				size = v(0.5, 3, 0.2),
				cframe = CFrame.lookAt(at, at + out),
				color = c.slit,
				material = M.Slate,
				decor = true,
			})
		end
	end
end

-- The great door on the north face: oak leaves banded with iron under a
-- round stone arch.
local function door(model: Model)
	local width, height = 7, 12
	local z = NORTH - 0.15
	local half = width / 2
	Build.box(model, v(-half, 0, z - 0.15), v(half, height, z + 0.15), c.darkWood, M.WoodPlanks)
	Build.cylinder(model, {
		name = "DoorHead",
		size = v(0.3, width, width),
		cframe = CFrame.new(0, height, z) * CFrame.Angles(0, math.pi / 2, 0),
		color = c.darkWood,
		material = M.WoodPlanks,
	})
	Build.box(model, v(-0.08, 0, z - 0.3), v(0.08, height + half - 0.2, z - 0.15), Build.rgb(40, 30, 22), M.Wood, true)
	for _, y in { 2.5, 6.5, 10.5 } do
		Build.box(model, v(-half, y, z - 0.3), v(half, y + 0.35, z - 0.15), c.iron, M.Metal, true)
	end
	for _, x in { -1.2, 1.2 } do
		Build.ball(model, {
			name = "DoorRing",
			size = v(0.5, 0.5, 0.5),
			cframe = CFrame.new(x, 5, z - 0.45),
			color = c.iron,
			material = M.Metal,
			decor = true,
		})
	end
	-- Stone jambs and the arch.
	for _, x in { -half - 0.7, half + 0.7 } do
		Build.box(model, v(x - 0.7, 0, NORTH - 0.6), v(x + 0.7, height, NORTH), c.paleStone, M.Limestone)
	end
	Build.arch(model, CFrame.new(0, height, NORTH - 0.3), half, 1.4, 0.6, 0, 180, 9, c.paleStone)
	-- The door step.
	Build.box(model, v(-half - 1.5, -1, NORTH - 1.6), v(half + 1.5, 0.4, NORTH), Build.stoneColor(), M.Slate)
	for _, side in { -1, 1 } do
		Build.torch(model, v(side * (half + 2.6), 8, NORTH - 0.3), v(0, 0, -1))
	end
end

local function windows(model: Model)
	local north = CFrame.lookAt(Vector3.zero, v(0, 0, -1))
	local function on(face: CFrame, x: number, y: number, lit: boolean)
		window(model, face * CFrame.new(x, y, 0), 2.6, 4, lit)
	end
	-- North face (its front looks north, local X runs east).
	local northFace = CFrame.new(0, 0, NORTH) * north
	for _, x in { -17, -7, 7, 17 } do
		on(northFace, x, 20, true)
	end
	for _, x in { -17, -7, 0, 7, 17 } do
		on(northFace, x, 32, false)
	end
	-- East and west faces.
	local zMid = (K.minZ + K.maxZ) / 2
	for _, side in { -1, 1 } do
		local face = CFrame.lookAt(v(side * K.maxX, 0, zMid), v(side * K.maxX + side, 0, zMid))
		for _, along in { -8, 0, 8 } do
			on(face, along, 20, along == 0)
			on(face, along, 32, false)
		end
	end
	local south = CFrame.lookAt(v(0, 0, K.maxZ), v(0, 0, K.maxZ + 1))
	for _, x in { -12, 12 } do
		on(south, x, 32, false)
	end
end

local function decorate(model: Model)
	-- Long banners either side of the door.
	for _, x in { -12, 12 } do
		Props.banner(model, CFrame.new(x, 37, NORTH - 0.35), 4.4, 15, "ravenhold")
	end
	Props.flag(model, v(0, ROOF, (K.minZ + K.maxZ) / 2), 24, 12, "ravenhold")
	for _, x in { K.minX, K.maxX } do
		Props.flag(model, v(x, HEIGHT + 4, K.maxZ), 7, 4, "ravenhold")
	end
end

---------------------------------------------------------------------------
-- The dais, throne, canopy and carpet.

local function dais(model: Model)
	local centre = MapLayout.DAIS_CENTER
	local top = MapLayout.DAIS_HEIGHT
	local radius = MapLayout.DAIS_RADIUS
	-- Two tiers, so each step is low enough to walk up.
	Build.column(model, centre.x, centre.z, -1, top / 2, radius, c.paleStone, M.Marble)
	Build.column(model, centre.x, centre.z, -1, top, radius - 1.6, Build.rgb(196, 188, 172), M.Marble)
	Build.column(model, centre.x, centre.z, top, top + 0.06, radius - 2.2, Build.rgb(120, 22, 28), M.Fabric, true).CanCollide =
		false
	return centre, top, radius
end

-- The throne, on the south side of the dais facing north, behind the princess.
local function throne(model: Model, centre: Vector3, top: number)
	local base = CFrame.new(centre.X, top, centre.Z + 4)
	local function piece(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material)
		Build.part(model, {
			name = name,
			size = size,
			cframe = base * CFrame.new(offset),
			color = color,
			material = material,
		})
	end
	piece("ThroneSeat", v(3.4, 1.8, 2.4), v(0, 0.9, 0), c.darkWood, M.Wood)
	piece("ThroneCushion", v(2.8, 0.35, 2), v(0, 1.95, -0.1), c.royalBlue, M.Fabric)
	piece("ThroneBack", v(3.4, 6, 0.6), v(0, 3, 1.2), c.darkWood, M.Wood)
	piece("ThroneBackCloth", v(2.6, 4, 0.2), v(0, 4, 0.85), c.royalBlue, M.Fabric)
	piece("ThroneCrest", v(1.2, 1.2, 0.25), v(0, 5, 0.7), c.gold, M.Metal)
	for _, x in { -1.6, 1.6 } do
		piece("ThroneArm", v(0.4, 1, 2.4), v(x, 2.3, 0), c.darkWood, M.Wood)
		piece("ThroneFinial", v(0.6, 0.6, 0.6), v(x, 6.3, 1.2), c.gold, M.Metal)
	end
end

local function canopy(model: Model, centre: Vector3, top: number)
	local h = 13
	local corner = 4.6
	for _, x in { -corner, corner } do
		for _, z in { -corner, corner } do
			Build.column(model, centre.X + x, centre.Z + z, top / 2, h, 0.25, c.gold, M.Metal, true)
		end
	end
	Build.box(
		model,
		v(centre.X - corner - 0.4, h, centre.Z - corner - 0.4),
		v(centre.X + corner + 0.4, h + 0.3, centre.Z + corner + 0.4),
		c.royalBlue,
		M.Fabric,
		true
	)
	-- A gold-trimmed blue valance on all four sides.
	for _, side in { -1, 1 } do
		Build.box(
			model,
			v(centre.X - corner - 0.5, h - 1.2, centre.Z + side * (corner + 0.4) - 0.08),
			v(centre.X + corner + 0.5, h, centre.Z + side * (corner + 0.4) + 0.08),
			c.royalBlue,
			M.Fabric,
			true
		)
		Build.box(
			model,
			v(centre.X + side * (corner + 0.4) - 0.08, h - 1.2, centre.Z - corner - 0.5),
			v(centre.X + side * (corner + 0.4) + 0.08, h, centre.Z + corner + 0.5),
			c.royalBlue,
			M.Fabric,
			true
		)
		Build.box(
			model,
			v(centre.X - corner - 0.5, h - 1.4, centre.Z + side * (corner + 0.4) - 0.1),
			v(centre.X + corner + 0.5, h - 1.2, centre.Z + side * (corner + 0.4) + 0.1),
			c.gold,
			M.Fabric,
			true
		)
	end
	Build.ball(model, {
		name = "CanopyFinial",
		size = v(1, 1, 1),
		cframe = CFrame.new(centre.X, h + 0.8, centre.Z),
		color = c.gold,
		material = M.Metal,
		decor = true,
	})
end

-- Candles on stands around the back of the dais, one light for them all.
local function candles(model: Model, centre: Vector3, top: number)
	for i = 0, 5 do
		local a = math.rad(25 + i * 26)
		local x, z = centre.X + math.cos(a) * 6.2, centre.Z + math.sin(a) * 6.2
		Build.column(model, x, z, top / 2, top / 2 + 2.4, 0.15, c.iron, M.Metal, true)
		Build.column(model, x, z, top / 2 + 2.4, top / 2 + 3.1, 0.18, Build.rgb(236, 228, 206), M.SmoothPlastic, true)
		local flame = Build.ball(model, {
			name = "CandleFlame",
			size = v(0.25, 0.4, 0.25),
			cframe = CFrame.new(x, top / 2 + 3.35, z),
			color = Build.rgb(255, 196, 110),
			material = M.Neon,
			collide = false,
			decor = true,
		})
		if i == 2 then
			Build.light(flame, 12, 1, Build.rgb(255, 190, 120))
		end
	end
end

-- The royal carpet from the player spawn to the dais. It lies flush on the
-- cobbles and nothing collides with it.
local function carpet(model: Model)
	local spawn = MapLayout.PLAYER_SPAWN
	local daisFront = MapLayout.DAIS_CENTER.z - MapLayout.DAIS_RADIUS
	local z0, z1 = spawn.z - 4, daisFront + 0.2
	local function strip(x0: number, x1: number, color: Color3, y: number)
		local part = Build.box(model, v(x0, -0.1, z0), v(x1, y, z1), color, M.Fabric, true)
		part.CanCollide = false
	end
	strip(-2, 2, Build.rgb(124, 20, 26), 0.1)
	strip(-2.2, -1.8, c.gold, 0.12)
	strip(1.8, 2.2, c.gold, 0.12)
end

function Keep.build(map: Folder)
	local keep = Build.model("Keep", map)
	body(keep)
	task.wait()
	turrets(keep)
	door(keep)
	windows(keep)
	decorate(keep)
	task.wait()
	local daisModel = Build.model("Dais", map)
	local centre, top = dais(daisModel)
	local c3 = Vector3.new(centre.x, 0, centre.z)
	throne(daisModel, c3, top)
	canopy(daisModel, c3, top)
	candles(daisModel, c3, top)
	carpet(daisModel)
end

return Keep
