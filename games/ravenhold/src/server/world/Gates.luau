--!strict
-- The gatehouse and the sally port, both in the north wall.
-- Gatehouse: two square towers standing out in front of the main gate, a
-- stone arch between them with a raised iron portcullis, cross-shaped arrow
-- slits, banners and torches. The doorway itself (GATE_WIDTH x GATE_HEIGHT
-- through the wall) stays empty: GateService builds and breaks the doors.
-- Nothing here comes below Y = GATE_HEIGHT between the towers.
-- Sally port: an invisible "SallyBarrier" fills the doorway (defenders pass,
-- invaders do not), with the heavy door swung open against the passage side,
-- torches either side, and a "SALLY PORT" sign above it on both faces.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Gates = {}

local c = Build.colors
local M = Enum.Material

local W = MapLayout.WALL
local T = MapLayout.WALL_THICKNESS
local GATE_HALF = MapLayout.GATE_WIDTH / 2
local GATE_TOP = MapLayout.GATE_HEIGHT

-- The gatehouse towers: X = +-(9..21), standing out from the wall face.
local TOWER_INNER = GATE_HALF
local TOWER_OUTER = 21
local TOWER_FRONT = W.minZ - 10
local TOWER_TOP = 30
-- The arch between the towers, at their front.
local ARCH_DEPTH = 2
local ARCH_TOP = 28

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- A cross-shaped arrow slit on a face, `out` pointing away from the face.
local function crossSlit(model: Model, centre: Vector3, out: Vector3)
	local frame = CFrame.lookAt(centre, centre + out)
	for _, size in { v(0.5, 4, 0.2), v(1.8, 0.5, 0.2) } do
		Build.part(model, {
			name = "ArrowSlit",
			size = size,
			cframe = frame,
			color = c.slit,
			material = M.Slate,
			decor = true,
		})
	end
end

local function gatehouseTower(model: Model, side: number)
	local x0, x1 = side * TOWER_INNER, side * TOWER_OUTER
	local lo, hi = math.min(x0, x1), math.max(x0, x1)
	-- A plinth on the front and outer side only (never into the passage).
	local plinthLo = if side > 0 then lo else lo - 0.6
	local plinthHi = if side > 0 then hi + 0.6 else hi
	Build.box(model, v(plinthLo, -4, TOWER_FRONT - 0.6), v(plinthHi, 1.5, W.minZ), Build.stoneColor(), M.Cobblestone)
	Build.masonry(model, v(lo, -4, TOWER_FRONT), v(hi, TOWER_TOP, W.minZ), { courses = 4, blockLength = 6 })
	local bandLo = if side > 0 then lo else lo - 0.4
	local bandHi = if side > 0 then hi + 0.4 else hi
	Build.box(model, v(bandLo, 19.6, TOWER_FRONT - 0.4), v(bandHi, 20.2, W.minZ), c.paleStone, M.Limestone, true)
	-- Battlements on the front, outer and inner edges of the roof.
	local front, back = TOWER_FRONT + 0.75, W.minZ - 0.75
	local outerX, innerX = x1 - side * 0.75, x0 + side * 0.75
	Build.merlons(model, v(lo, TOWER_TOP, front), v(hi, TOWER_TOP, front))
	Build.merlons(model, v(outerX, TOWER_TOP, front + 1.5), v(outerX, TOWER_TOP, back))
	Build.merlons(model, v(innerX, TOWER_TOP, front + 1.5), v(innerX, TOWER_TOP, back))
	local midX = (x0 + x1) / 2
	crossSlit(model, v(midX, 9, TOWER_FRONT - 0.05), v(0, 0, -1))
	crossSlit(model, v(x1 + side * 0.05, 14, TOWER_FRONT + 5), v(side, 0, 0))
	crossSlit(model, v(x1 + side * 0.05, 25, TOWER_FRONT + 5), v(side, 0, 0))
	-- A long Ravenhold banner on the front, a flag on the roof, a torch by the gate.
	Props.banner(model, CFrame.new(midX, 28, TOWER_FRONT - 0.3), 4, 9, "ravenhold")
	Props.flag(model, v(midX, TOWER_TOP, (TOWER_FRONT + W.minZ) / 2), 16, 6, "ravenhold")
	Build.torch(model, v(side * (TOWER_INNER + 2), 9, TOWER_FRONT - 0.3), v(0, 0, -1))
end

-- The arch between the towers: voussoirs on a half circle springing from the
-- top of the gate opening, solid stone around it, and merlons on top.
local function frontArch(model: Model)
	local z0, z1 = TOWER_FRONT, TOWER_FRONT + ARCH_DEPTH
	local zMid = (z0 + z1) / 2
	local ringWidth = 1.6
	local outerRadius = GATE_HALF + ringWidth
	Build.arch(model, CFrame.new(0, GATE_TOP, zMid), GATE_HALF, ringWidth, ARCH_DEPTH + 0.3, 0, 180, 11, c.paleStone)
	-- Fill between the ring and the square frame, row by row.
	local row = 1.5
	local y = GATE_TOP
	while y < ARCH_TOP - 0.01 do
		local top = math.min(y + row, ARCH_TOP)
		-- Measured at the row's top, so the fill tucks behind the ring stones.
		local rise = top - GATE_TOP
		local half = if rise < outerRadius then math.sqrt(outerRadius * outerRadius - rise * rise) else 0
		if half <= 0.01 then
			Build.box(model, v(-GATE_HALF, y, z0), v(GATE_HALF, top, z1), Build.stoneColor(), M.Cobblestone)
		elseif half < GATE_HALF then
			Build.box(model, v(-GATE_HALF, y, z0), v(-half, top, z1), Build.stoneColor(), M.Cobblestone)
			Build.box(model, v(half, y, z0), v(GATE_HALF, top, z1), Build.stoneColor(), M.Cobblestone)
		end
		y = top
	end
	Build.merlons(model, v(-GATE_HALF, ARCH_TOP, zMid), v(GATE_HALF, ARCH_TOP, zMid), { depth = ARCH_DEPTH })
	-- Ravenhold's shield over the keystone.
	Build.cylinder(model, {
		name = "Crest",
		size = v(0.3, 2.6, 2.6),
		cframe = CFrame.new(0, ARCH_TOP - 1.3, z0 - 0.15) * CFrame.Angles(0, math.pi / 2, 0),
		color = c.royalBlue,
		material = M.Metal,
		decor = true,
	})
	Build.part(model, {
		name = "Crest",
		size = v(1.2, 1.2, 0.3),
		cframe = CFrame.new(0, ARCH_TOP - 1.3, z0 - 0.3) * CFrame.Angles(0, 0, math.pi / 4),
		color = c.gold,
		material = M.Metal,
		decor = true,
	})
end

-- The portcullis, raised: an iron grid just behind the arch whose spiked
-- bottom hangs in the top of the opening, above GATE_TOP.
local function portcullis(model: Model)
	local z = TOWER_FRONT + ARCH_DEPTH + 0.4
	local bottom, top = GATE_TOP + 0.6, ARCH_TOP - 0.5
	local x = -GATE_HALF + 0.6
	while x <= GATE_HALF - 0.6 do
		Build.part(model, {
			name = "PortcullisBar",
			size = v(0.35, top - bottom, 0.35),
			cframe = CFrame.new(x, (bottom + top) / 2, z),
			color = Build.rgb(56, 54, 52),
			material = M.CorrodedMetal,
			decor = true,
		})
		x += 1.6
	end
	for y = bottom + 1.2, top, 2.4 do
		Build.part(model, {
			name = "PortcullisBar",
			size = v(GATE_HALF * 2 - 1, 0.35, 0.3),
			cframe = CFrame.new(0, y, z + 0.1),
			color = Build.rgb(56, 54, 52),
			material = M.CorrodedMetal,
			decor = true,
		})
	end
end

local function gatehouse(map: Folder)
	local model = Build.model("Gatehouse", map)
	gatehouseTower(model, -1)
	gatehouseTower(model, 1)
	frontArch(model)
	portcullis(model)
	-- Torches inside the walls, either side of the gate.
	for _, side in { -1, 1 } do
		Build.torch(model, v(side * (GATE_HALF + 2.5), 9, W.minZ + T + 0.3), v(0, 0, 1))
	end
end

---------------------------------------------------------------------------

-- A wooden sign reading "SALLY PORT" on one face of the wall.
local function sign(model: Model, z: number, facing: Enum.NormalId)
	local centre = MapLayout.SALLY_PORT_CENTER
	local y = MapLayout.SALLY_PORT_HEIGHT + 2.1
	local board = Build.part(model, {
		name = "SallyPortSign",
		size = v(6, 1.5, 0.3),
		cframe = CFrame.new(centre.x, y, z),
		color = c.darkWood,
		material = M.WoodPlanks,
		decor = true,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = facing
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.6
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "SALLY PORT"
	label.TextScaled = true
	label.FontFace = Font.fromEnum(Enum.Font.Fantasy)
	label.TextColor3 = Build.rgb(236, 204, 120)
	label.TextStrokeTransparency = 0.4
	label.TextStrokeColor3 = Build.rgb(30, 20, 12)
	label.Parent = gui
end

local function sallyPort(map: Folder)
	local model = Build.model("SallyPort", map)
	local centre = MapLayout.SALLY_PORT_CENTER
	local width, height = MapLayout.SALLY_PORT_WIDTH, MapLayout.SALLY_PORT_HEIGHT
	local outerZ, innerZ = W.minZ, W.minZ + T

	-- The barrier: invaders collide with it, defenders pass (CollisionService
	-- sets which groups collide).
	local barrier = Build.part(model, {
		name = "SallyBarrier",
		size = v(width, height, T),
		cframe = CFrame.new(centre.x, centre.y, (outerZ + innerZ) / 2),
		color = Build.rgb(255, 255, 255),
		transparency = 1,
	})
	barrier.CanQuery = false
	barrier.CastShadow = false
	barrier.CollisionGroup = CollisionGroups.ENEMY_BARRIER

	-- The door, swung open into the passage against its east side.
	local doorX = centre.x + width / 2 - 0.3
	local doorLength = 5.6
	local doorZ = innerZ - doorLength / 2
	Build.part(model, {
		name = "SallyDoor",
		size = v(0.5, height - 0.4, doorLength),
		cframe = CFrame.new(doorX, (height - 0.4) / 2, doorZ),
		color = Build.vary(c.darkWood, 0.05),
		material = M.WoodPlanks,
	})
	for _, y in { 1.6, height / 2, height - 2 } do
		Build.part(model, {
			name = "DoorBand",
			size = v(0.6, 0.35, doorLength - 0.4),
			cframe = CFrame.new(doorX - 0.06, y, doorZ),
			color = c.iron,
			material = M.Metal,
			decor = true,
		})
	end

	-- Torches either side and the sign above, on both faces.
	for _, dx in { -(width / 2 + 1.5), width / 2 + 1.5 } do
		Build.torch(model, v(centre.x + dx, 7, innerZ + 0.3), v(0, 0, 1))
		Build.torch(model, v(centre.x + dx, 7, outerZ - 0.3), v(0, 0, -1))
	end
	sign(model, innerZ + 0.2, Enum.NormalId.Back)
	sign(model, outerZ - 0.2, Enum.NormalId.Front)
end

function Gates.build(map: Folder)
	gatehouse(map)
	sallyPort(map)
end

return Gates
