--!strict
-- Life inside the walls: a timber-framed barracks, the blacksmith's armory with
-- its glowing forge and smoking chimney, the clutter of a castle on the eve of
-- a siege (each spot from WorldPlan.COURTYARD_PROPS, which the spec proves
-- clear of the gameplay zones), and torches and banners on the inner faces of
-- the walls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Courtyard = {}

local c = Build.colors
local M = Enum.Material

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function timber(model: Model, a: Vector3, b: Vector3)
	Build.beam(model, a, b, 0.5, c.darkWood, M.Wood)
end

-- A pitched roof: two slabs meeting at a ridge along Z.
local function roof(
	model: Model,
	ridgeX: number,
	ridgeY: number,
	eaveY: number,
	halfSpan: number,
	z0: number,
	z1: number
)
	local rise = ridgeY - eaveY
	local slant = math.sqrt(halfSpan * halfSpan + rise * rise)
	local angle = math.atan2(rise, halfSpan)
	for _, side in { -1, 1 } do
		Build.part(model, {
			name = "Roof",
			size = v(slant + 0.4, 0.6, z1 - z0),
			cframe = CFrame.new(ridgeX + side * halfSpan / 2, (ridgeY + eaveY) / 2, (z0 + z1) / 2)
				* CFrame.Angles(0, 0, -side * angle),
			color = Build.vary(c.roof, 0.05),
			material = M.RoofShingles,
		})
	end
	Build.cylinder(model, {
		name = "Ridge",
		size = v(z1 - z0 + 0.4, 0.7, 0.7),
		cframe = CFrame.new(ridgeX, ridgeY + 0.2, (z0 + z1) / 2) * CFrame.Angles(0, math.pi / 2, 0),
		color = c.darkWood,
		material = M.Wood,
		decor = true,
	})
end

-- A small window on a wall facing +X or -X: dark glass, a timber frame and a
-- pair of shutters swung open. `lit` windows glow warm.
local function sideWindow(model: Model, x: number, y: number, z: number, out: number, lit: boolean)
	Build.part(model, {
		name = "Window",
		size = v(0.2, 2.2, 1.6),
		cframe = CFrame.new(x + out * 0.1, y, z),
		color = if lit then c.windowGlow else Build.rgb(30, 28, 26),
		material = if lit then M.Neon else M.Glass,
		transparency = if lit then 0.35 else 0,
		decor = true,
	})
	for _, side in { -1, 1 } do
		Build.part(model, {
			name = "Shutter",
			size = v(0.15, 2.2, 0.9),
			cframe = CFrame.new(x + out * 0.15, y, z + side * 1.3),
			color = Build.vary(c.royalBlue, 0.1),
			material = M.WoodPlanks,
			decor = true,
		})
	end
end

---------------------------------------------------------------------------

local function barracks(map: Folder)
	local model = Build.model("Barracks", map)
	local B = MapLayout.BARRACKS
	local x0, x1, z0, z1 = B.minX, B.maxX, B.minZ, B.maxZ
	local doorZ = (z0 + z1) / 2
	-- Stone plinth, plastered ground floor, jettied upper floor.
	Build.box(model, v(x0, -1, z0), v(x1, 1.2, z1), Build.stoneColor(), M.Cobblestone)
	Build.box(model, v(x0 + 0.4, 1.2, z0 + 0.4), v(x1 - 0.4, 9, z1 - 0.4), c.plaster, M.Plaster)
	Build.box(model, v(x0, 9, z0 - 0.4), v(x1 + 0.6, 9.6, z1 + 0.4), c.darkWood, M.Wood)
	Build.box(model, v(x0, 9.6, z0 - 0.4), v(x1 + 0.6, 16, z1 + 0.4), Build.vary(c.plaster, 0.03), M.Plaster)
	-- Timber framing on the courtyard face and both gable ends.
	local face0, face1 = x1 - 0.25, x1 + 0.85
	for z = z0 + 0.6, z1 - 0.5, 5 do
		if math.abs(z - doorZ) > 2.6 then
			timber(model, v(face0, 1.2, z), v(face0, 9, z))
		end
	end
	for _, y in { 1.5, 5.2 } do
		timber(model, v(face0, y, z0 + 0.4), v(face0, y, doorZ - 2.4))
		timber(model, v(face0, y, doorZ + 2.4), v(face0, y, z1 - 0.4))
	end
	local panel = (z1 - z0 + 0.8) / 8
	for i = 0, 8 do
		local z = z0 - 0.4 + i * panel
		timber(model, v(face1, 9.6, z), v(face1, 16, z))
		if i < 8 and i % 2 == 0 then
			timber(model, v(face1, 9.9, z), v(face1, 15.7, z + panel))
		elseif i < 8 then
			timber(model, v(face1, 15.7, z), v(face1, 9.9, z + panel))
		end
	end
	for _, y in { 9.9, 15.7 } do
		timber(model, v(face1, y, z0 - 0.4), v(face1, y, z1 + 0.4))
	end
	local ridgeX = (x0 + x1 + 0.6) / 2
	local width = x1 + 0.6 - x0
	for _, z in { z0 - 0.4, z1 + 0.4 } do
		Build.gable(model, CFrame.new(ridgeX, 16, z), width, 8, 0.4, c.plaster, M.Plaster)
		local out = if z < doorZ then -0.3 else 0.3
		timber(model, v(ridgeX, 16, z + out), v(ridgeX, 23.6, z + out))
		timber(model, v(x0 + 1, 16.2, z + out), v(x1 - 0.4, 16.2, z + out))
		for _, x in { x0 + 4, x1 - 3.4 } do
			timber(model, v(x, 9.6, z + out), v(x, 16, z + out))
		end
	end
	roof(model, ridgeX, 24.2, 15.4, width / 2 + 1.2, z0 - 1.2, z1 + 1.2)
	-- Chimneys, one smoking.
	for i, z in { z0 + 6, z1 - 6 } do
		local stack = Build.box(model, v(x0 + 3, 14, z - 1.3), v(x0 + 5.6, 28, z + 1.3), Build.stoneColor(), M.Brick)
		if i == 1 then
			Build.smoke(stack, 3, 0.1)
		end
	end
	-- The door, with a little roof and torches.
	Build.box(model, v(x1 - 0.5, 1.2, doorZ - 1.8), v(x1 - 0.2, 7.6, doorZ + 1.8), c.darkWood, M.WoodPlanks)
	for _, side in { -1, 1 } do
		timber(model, v(x1 - 0.1, 1.2, doorZ + side * 2.1), v(x1 - 0.1, 8, doorZ + side * 2.1))
	end
	timber(model, v(x1 - 0.1, 8, doorZ - 2.4), v(x1 - 0.1, 8, doorZ + 2.4))
	Build.part(model, {
		name = "PorchRoof",
		size = v(2.6, 0.3, 6),
		cframe = CFrame.new(x1 + 0.9, 8.6, doorZ) * CFrame.Angles(0, 0, math.rad(-18)),
		color = c.roof,
		material = M.RoofShingles,
		decor = true,
	})
	for _, side in { -1, 1 } do
		Build.torch(model, v(x1 - 0.1, 6, doorZ + side * 3.2), v(1, 0, 0))
	end
	-- Windows.
	for i, z in { z0 + 5, z0 + 10, z1 - 10, z1 - 5 } do
		sideWindow(model, x1 - 0.4, 5, z, 1, i == 2)
	end
	for i, z in { z0 + 2.6, z0 + 8.2, doorZ, z1 - 8.2, z1 - 2.6 } do
		sideWindow(model, x1 + 0.6, 12.8, z, 1, i == 3 or i == 5)
	end
end

---------------------------------------------------------------------------

local function anvil(model: Model, at: Vector3)
	Build.column(model, at.X, at.Z, 0, 2, 0.9, c.wood, M.Wood, true)
	Build.box(model, at + v(-0.4, 2, -0.5), at + v(0.4, 2.5, 0.5), c.iron, M.Metal, true)
	Build.box(model, at + v(-0.5, 2.5, -1.2), at + v(0.5, 3.2, 0.9), Build.rgb(48, 48, 52), M.Metal, true)
	Build.wedge(model, {
		name = "AnvilHorn",
		size = v(1, 0.7, 1),
		cframe = CFrame.lookAt(at + v(0, 2.85, -1.7), at + v(0, 2.85, -3)),
		color = Build.rgb(48, 48, 52),
		material = M.Metal,
		decor = true,
	})
end

local function armory(map: Folder)
	local model = Build.model("Armory", map)
	local A = MapLayout.ARMORY
	local back = A.minX + 10 -- the stone smithy at the back, open workshop in front
	Build.masonry(model, v(back, -1, A.minZ), v(A.maxX, 12, A.maxZ), {
		courses = 2,
		blockLength = 7,
		material = M.Brick,
		color = Build.rgb(130, 112, 98),
	})
	local ridgeX = (back + A.maxX) / 2
	for _, z in { A.minZ, A.maxZ } do
		Build.gable(model, CFrame.new(ridgeX, 12, z), A.maxX - back, 5, 0.6, Build.rgb(130, 112, 98), M.Brick)
	end
	roof(model, ridgeX, 17.2, 11.6, (A.maxX - back) / 2 + 0.6, A.minZ - 0.6, A.maxZ + 0.6)
	-- The open workshop: posts and a lean-to roof.
	for _, z in { A.minZ + 0.6, (A.minZ + A.maxZ) / 2, A.maxZ - 0.6 } do
		Build.beam(model, v(A.minX + 0.6, 0, z), v(A.minX + 0.6, 9.4, z), 0.7, c.wood, M.Wood)
	end
	timber(model, v(A.minX + 0.6, 9.2, A.minZ), v(A.minX + 0.6, 9.2, A.maxZ))
	local run, drop = back - A.minX + 0.4, 2.8
	Build.part(model, {
		name = "LeanToRoof",
		size = v(math.sqrt(run * run + drop * drop), 0.4, A.maxZ - A.minZ + 1),
		cframe = CFrame.new((A.minX - 0.4 + back) / 2, 12.2 - drop / 2, (A.minZ + A.maxZ) / 2)
			* CFrame.Angles(0, 0, math.atan2(drop, run)),
		color = Build.vary(c.roof, 0.05),
		material = M.RoofShingles,
	})
	-- The forge: a brick hearth of glowing coals and a chimney through the roof.
	local zMid = (A.minZ + A.maxZ) / 2
	Build.box(model, v(back - 3.5, 0, zMid - 4), v(back, 3.2, zMid + 4), Build.rgb(110, 76, 62), M.Brick)
	local coals = Build.box(
		model,
		v(back - 3, 3.2, zMid - 3),
		v(back - 0.4, 3.45, zMid + 3),
		Build.rgb(255, 104, 34),
		M.Neon,
		true
	)
	Build.flame(coals, 2.5, 22, 2.4)
	-- The chimney starts as a hood over the coals.
	local chimney =
		Build.box(model, v(back - 2, 6.5, zMid - 2), v(back + 0.6, 22, zMid + 2), Build.rgb(110, 76, 62), M.Brick)
	Build.smoke(
		Build.box(model, v(back - 1.8, 22, zMid - 1.8), v(back + 0.4, 22.4, zMid + 1.8), c.slit, M.Slate, true),
		4,
		0.18
	)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(Build.rgb(255, 190, 90), Build.rgb(255, 90, 20))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.15, 0)
	sparks.Lifetime = NumberRange.new(0.6, 1.2)
	sparks.Rate = 6
	sparks.Speed = NumberRange.new(3, 6)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.Acceleration = Vector3.new(0, -6, 0)
	sparks.Parent = coals
	chimney.Name = "Chimney"
	anvil(model, v(A.minX + 4, 0, zMid))
	-- A quench trough of water.
	Build.box(model, v(back - 3, 0, A.maxZ - 5), v(back - 1, 1.6, A.maxZ - 2), Build.vary(c.wood), M.WoodPlanks)
	Build.box(
		model,
		v(back - 2.8, 1.4, A.maxZ - 4.8),
		v(back - 1.2, 1.5, A.maxZ - 2.2),
		Build.rgb(46, 62, 66),
		M.Glass,
		true
	)
	-- Weapon racks along the front, shields on the smithy wall, a barrel.
	Props.build(
		"weaponRack",
		model,
		CFrame.new(A.minX + 2, 0, A.maxZ - 3.5) * CFrame.Angles(0, math.pi / 2, 0),
		"ravenhold"
	)
	Props.build(
		"weaponRack",
		model,
		CFrame.new(A.minX + 2, 0, A.minZ + 3.5) * CFrame.Angles(0, math.pi / 2, 0),
		"ravenhold"
	)
	Props.build("barrels", model, CFrame.new(back - 2.5, 0, A.minZ + 2.5), "ravenhold")
	for _, z in { A.minZ + 3, A.minZ + 6.5, A.maxZ - 6.5, A.maxZ - 3 } do
		Build.cylinder(model, {
			name = "Shield",
			size = v(0.3, 2.6, 2.6),
			cframe = CFrame.new(back - 0.15, 7, z),
			color = c.royalBlue,
			material = M.Wood,
			decor = true,
		})
		Build.ball(model, {
			name = "ShieldBoss",
			size = v(0.7, 0.7, 0.7),
			cframe = CFrame.new(back - 0.3, 7, z),
			color = c.gold,
			material = M.Metal,
			decor = true,
		})
	end
	Build.torch(model, v(A.minX + 0.2, 6.5, zMid), v(-1, 0, 0))
end

---------------------------------------------------------------------------

-- Torches and banners on the inner faces of the curtain wall.
local function wallDressing(map: Folder)
	local model = Build.model("WallDressing", map)
	local W = MapLayout.WALL
	local T = MapLayout.WALL_THICKNESS
	local north, south = W.minZ + T, W.maxZ - T
	local west, east = W.minX + T, W.maxX - T
	for _, x in { -24, 24, 34 } do
		Build.torch(model, v(x, 8, north + 0.3), v(0, 0, 1))
	end
	for _, x in { -50, -32, 32, 50 } do
		Build.torch(model, v(x, 8, south - 0.3), v(0, 0, -1))
	end
	for _, z in { -26, -10, 10, 54 } do
		Build.torch(model, v(west + 0.3, 8, z), v(1, 0, 0))
	end
	for _, z in { -34, 10, 26, 44, 56 } do
		Build.torch(model, v(east - 0.3, 8, z), v(-1, 0, 0))
	end
	local function banner(at: Vector3, facing: Vector3)
		Props.banner(model, CFrame.lookAt(at, at + facing), 4.4, 10, "ravenhold")
	end
	banner(v(-17, 19, north + 0.25), v(0, 0, 1))
	banner(v(17, 19, north + 0.25), v(0, 0, 1))
	banner(v(-40, 19, south - 0.25), v(0, 0, -1))
	banner(v(40, 19, south - 0.25), v(0, 0, -1))
	banner(v(west + 0.25, 19, -18), v(1, 0, 0))
	banner(v(east - 0.25, 19, 18), v(-1, 0, 0))
end

local function clutter(map: Folder)
	local model = Build.model("Clutter", map)
	for _, spot in WorldPlan.COURTYARD_PROPS do
		Props.build(spot.kind, model, CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, spot.yaw, 0), "ravenhold")
	end
end

function Courtyard.build(map: Folder)
	barracks(map)
	task.wait()
	armory(map)
	task.wait()
	wallDressing(map)
	clutter(map)
end

return Courtyard
