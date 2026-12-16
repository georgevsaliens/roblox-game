--!strict
-- Farm, north side of the island. Footprint: x -55..55, z -135..-55.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).
--
-- Layout (north is -z): the dirt track from town runs up the middle into a farmyard.
-- Ahead is the red barn (west) and the tall silo (north); the crop field is in the
-- north-east, the farmhouse, wind pump and chicken coop sit west of the track and
-- the tractor and a duck pond east of it.

local Build = require(script.Parent.Build)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local DIRT = Color3.fromRGB(156, 112, 68)
local DIRT_DARK = Color3.fromRGB(128, 88, 54)
local BARN_RED = Color3.fromRGB(204, 56, 50)
local HAY = Color3.fromRGB(238, 198, 78)
local HAY_DARK = Color3.fromRGB(206, 160, 52)
local ROOF_DARK = Color3.fromRGB(78, 84, 112)
local TILE_RED = Color3.fromRGB(184, 74, 62)
local SILO_BODY = Color3.fromRGB(200, 216, 232)
local WALL_CREAM = Color3.fromRGB(252, 240, 210)
local BRICK = Color3.fromRGB(176, 84, 64)
local TERRACOTTA = Color3.fromRGB(214, 112, 70)
local BUTTER = Color3.fromRGB(255, 232, 150)

local Farm = {}

type Ctx = { parent: Instance, origin: CFrame }

-- A local coordinate frame at (x, 0, z), turned `yaw` degrees. Local +z is the
-- "front" of whatever is built in it; yaw 90 puts that front facing world +x.
local function ctx(parent: Instance, x: number, z: number, yaw: number?): Ctx
	return { parent = parent, origin = Build.at(x, 0, z, yaw) }
end

-- A frame inside another one (for things mounted on a wall).
local function sub(c: Ctx, x: number, y: number, z: number, yaw: number?): Ctx
	return {
		parent = c.parent,
		origin = c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0),
	}
end

-- A box centred at local (x, y, z).
local function box(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return Build.block(c.parent, c.origin * CFrame.new(x, y, z), V(sx, sy, sz), color, mat)
end

-- A box standing on local height y0.
local function stand(
	c: Ctx,
	x: number,
	y0: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return box(c, x, y0 + sy / 2, z, sx, sy, sz, color, mat)
end

-- A wedge whose slope faces local yaw `yaw` (0 = local -z, 180 = local +z,
-- 90 = local -x, -90 = local +x). Its low edge is on that side.
local function wedge(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	yaw: number,
	color: Color3,
	mat: Enum.Material?
): WedgePart
	return Build.wedge(
		c.parent,
		c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0),
		V(sx, sy, sz),
		color,
		mat
	)
end

-- Upright cylinder.
local function cyl(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	height: number,
	diameter: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return Build.cylinder(c.parent, c.origin * CFrame.new(x, y, z), height, diameter, color, mat)
end

-- Cylinder lying along local x.
local function cylX(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	length: number,
	diameter: number,
	color: Color3,
	mat: Enum.Material?
): Part
	local cf = c.origin * CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.rad(90))
	return Build.cylinder(c.parent, cf, length, diameter, color, mat)
end

-- Cylinder lying along local z.
local function cylZ(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	length: number,
	diameter: number,
	color: Color3,
	mat: Enum.Material?
): Part
	local cf = c.origin * CFrame.new(x, y, z) * CFrame.Angles(math.rad(90), 0, 0)
	return Build.cylinder(c.parent, cf, length, diameter, color, mat)
end

local function ball(c: Ctx, x: number, y: number, z: number, diameter: number, color: Color3, mat: Enum.Material?): Part
	return Build.ball(c.parent, c.origin:PointToWorldSpace(V(x, y, z)), diameter, color, mat)
end

-- A bar from local point a to local point b. `sx` is its width (horizontal when the
-- bar is level), `sy` its thickness. Not for exactly vertical bars; use stand().
local function beam(c: Ctx, a: Vector3, b: Vector3, sx: number, sy: number, color: Color3, mat: Enum.Material?): Part
	local wa = c.origin:PointToWorldSpace(a)
	local wb = c.origin:PointToWorldSpace(b)
	return Build.block(c.parent, CFrame.lookAt((wa + wb) / 2, wb), V(sx, sy, (wb - wa).Magnitude), color, mat)
end

local function fine(part: BasePart)
	part.CastShadow = false
end

-- A sign board with fixed text. `face` is the side of the board the text is on.
local function sign(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	face: Enum.NormalId,
	text: string,
	background: Color3,
	textColor: Color3
)
	local part = box(c, x, y, z, sx, sy, sz, background, M.WoodPlanks)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = textColor
	label.Parent = gui
end

local function truss(c: Ctx, x: number, y: number, z: number, height: number, color: Color3): TrussPart
	local part = Instance.new("TrussPart")
	part.Size = V(2, height, 2)
	part.CFrame = c.origin * CFrame.new(x, y, z)
	part.Anchored = true
	part.Color = color
	part.Parent = c.parent
	return part
end

local function glow(c: Ctx, x: number, y: number, z: number, range: number, color: Color3)
	local anchor = box(c, x, y, z, 0.6, 0.6, 0.6, C.cream, M.Neon)
	fine(anchor)
	anchor.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = anchor
end

local function addSpot(
	spots: { Build.Spot },
	tier: Build.Tier,
	x: number,
	y: number,
	z: number,
	lookX: number,
	lookZ: number,
	post: boolean?,
	motion: Build.Motion?
)
	table.insert(spots, {
		cframe = CFrame.lookAt(V(x, y, z), V(lookX, y, lookZ)),
		tier = tier,
		post = post,
		motion = motion,
	})
end

-- A run of fence posts with two rails between local points (x1, z1) and (x2, z2).
local function fenceRun(
	c: Ctx,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	height: number,
	color: Color3,
	mat: Enum.Material?
)
	local dx, dz = x2 - x1, z2 - z1
	local count = math.max(1, math.round(math.sqrt(dx * dx + dz * dz) / 3.5))
	for i = 0, count do
		local t = i / count
		stand(c, x1 + dx * t, 0, z1 + dz * t, 0.6, height, 0.6, color, mat)
	end
	for _, f in { 0.4, 0.8 } do
		beam(c, V(x1, height * f, z1), V(x2, height * f, z2), 0.3, 0.45, color, mat)
	end
end

-- A framed window mounted on a wall. The frame's local +z points out of the wall.
local function window(w: Ctx, width: number, height: number, frame: Color3, shutter: Color3?)
	box(w, 0, 0, 0.15, width + 0.8, height + 0.8, 0.3, frame)
	box(w, 0, 0, 0.35, width, height, 0.2, C.glass)
	box(w, 0, -(height / 2 + 0.55), 0.5, width + 1.2, 0.35, 0.9, frame)
	if shutter then
		for _, s in { -1, 1 } do
			box(w, s * (width / 2 + 1.0), 0, 0.25, 0.9, height + 0.8, 0.3, shutter)
		end
	end
end

local function flowerBox(w: Ctx, width: number, y: number)
	box(w, 0, y, 0.9, width, 0.8, 0.8, C.woodDark, M.WoodPlanks)
	local colors = { C.pink, C.yellow, C.red, C.white, C.purple }
	local n = math.floor(width / 0.9)
	for i = 1, n do
		local fx = -width / 2 + (i - 0.5) * width / n
		fine(ball(w, fx, y + 0.65, 0.9, 0.8, colors[(i - 1) % #colors + 1]))
	end
end

--------------------------------------------------------------------------------
-- Ground: track, yard, paths, lamps
--------------------------------------------------------------------------------

local function lamp(c: Ctx, x: number, z: number)
	cyl(c, x, 0.4, z, 0.8, 1.4, C.stoneDark, M.Cobblestone)
	stand(c, x, 0.8, z, 0.5, 4.6, 0.5, C.black)
	glow(c, x, 5.9, z, 22, Color3.fromRGB(255, 226, 160))
	cyl(c, x, 6.5, z, 0.3, 1.8, C.black)
end

local function buildGround(area: Instance)
	local g = ctx(Build.model("Ground", area), 0, 0)
	-- The road continues as a dirt track with two wheel ruts.
	box(g, 0, 0.1, -66.5, 10, 0.2, 23, DIRT)
	for _, s in { -1, 1 } do
		box(g, s * 2.6, 0.12, -66.5, 1.4, 0.24, 23, DIRT_DARK)
	end
	-- The farmyard in front of the barn, and the path to the field gate.
	box(g, -15, 0.09, -87.5, 58, 0.18, 19, DIRT)
	box(g, 16, 0.09, -105.5, 12, 0.18, 17, DIRT)
	for _, s in { -1, 1 } do
		box(g, s * 2.6, 0.11, -87.5, 1.4, 0.22, 19, DIRT_DARK)
	end
	-- Stepping stones to the farmhouse.
	for i = 0, 4 do
		cyl(g, -19 + i * 3.4, 0.1, -69, 0.2, 2.6, C.stone, M.Cobblestone)
	end
	for _, z in { -60, -73 } do
		lamp(g, -7.5, z)
		lamp(g, 7.5, z)
	end
	-- Mailbox by the track.
	stand(g, 8, 0, -57, 0.4, 3.6, 0.4, C.woodDark, M.Wood)
	box(g, 8, 3.9, -57, 1.3, 1.1, 2.2, C.blue)
	box(g, 8.8, 4.6, -57.6, 0.25, 1.2, 0.5, C.red)
end

--------------------------------------------------------------------------------
-- Barn
--------------------------------------------------------------------------------

-- The wall above the eaves at one end of the barn (a five-sided gambrel gable).
local function barnGable(b: Ctx, z: number, front: boolean)
	if front then
		-- The hay door opening is 8 wide, y 14.5 to 20.
		box(b, 0, 13.75, z, 18, 1.5, 1, BARN_RED, M.WoodPlanks)
		for _, s in { -1, 1 } do
			box(b, s * 6.5, 17.25, z, 5, 5.5, 1, BARN_RED, M.WoodPlanks)
		end
		box(b, 0, 20.5, z, 18, 1, 1, BARN_RED, M.WoodPlanks)
		-- White frame round the opening, and a hoist beam above it.
		box(b, 0, 14.6, z + 0.6, 8.8, 0.5, 0.5, C.white)
		box(b, 0, 20.0, z + 0.6, 8.8, 0.5, 0.5, C.white)
		for _, s in { -1, 1 } do
			box(b, s * 4.2, 17.3, z + 0.6, 0.5, 5.6, 0.5, C.white)
		end
		box(b, 0, 21.4, z + 3.2, 0.8, 0.8, 6.4, C.woodDark, M.Wood)
		ball(b, 0, 21.4, z + 6.2, 1.4, C.stoneDark)
	else
		box(b, 0, 17, z, 18, 8, 1, BARN_RED, M.WoodPlanks)
	end
	for _, s in { -1, 1 } do
		wedge(b, s * 12, 17, z, 1, 8, 6, s * -90, BARN_RED, M.WoodPlanks)
		wedge(b, s * 4.5, 23.5, z, 1, 5, 9, s * -90, BARN_RED, M.WoodPlanks)
	end
end

local function barnShell(b: Ctx)
	-- Plank floor and a stone plinth.
	box(b, 0, 0.15, 0, 29.6, 0.3, 25.6, C.woodDark, M.WoodPlanks)
	for _, s in { -1, 1 } do
		box(b, s * 10.7, 0.5, 12.7, 9.4, 1, 1.6, C.stoneDark, M.Cobblestone)
		box(b, s * 14.7, 0.5, 0, 1.6, 1, 25.4, C.stoneDark, M.Cobblestone)
	end
	box(b, 0, 0.5, -12.7, 31, 1, 1.6, C.stoneDark, M.Cobblestone)

	-- Walls: back, two sides, and the front either side of the big doorway.
	box(b, 0, 6.5, -12.5, 30, 13, 1, BARN_RED, M.WoodPlanks)
	for _, s in { -1, 1 } do
		box(b, s * 14.5, 6.5, 0, 1, 13, 24, BARN_RED, M.WoodPlanks)
		box(b, s * 10.5, 6.5, 12.5, 9, 13, 1, BARN_RED, M.WoodPlanks)
	end
	box(b, 0, 12.5, 12.5, 12, 1, 1, BARN_RED, M.WoodPlanks)
	barnGable(b, 12.5, true)
	barnGable(b, -12.5, false)

	-- White corner boards, battens and the belt under the roof.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			box(b, sx * 14.6, 6.6, sz * 12.6, 1.6, 13.2, 1.6, C.white)
		end
		box(b, sx * 14.6, 13.2, 0, 1.6, 0.8, 24, C.white)
		for _, z in { -9, -3, 3, 9 } do
			box(b, sx * 15.15, 6.5, z, 0.3, 12.4, 0.7, C.white)
		end
		for _, x in { -9, -3, 3, 9 } do
			box(b, x, 6.5, -13.15, 0.7, 12.4, 0.3, C.white)
		end
	end
	for _, sz in { -1, 1 } do
		box(b, 0, 13.2, sz * 12.6, 31, 0.8, 1.6, C.white)
	end

	-- The big doorway: white frame and two doors swung open against the yard.
	for _, s in { -1, 1 } do
		box(b, s * 6.4, 6.2, 12.8, 0.8, 12.4, 1.4, C.white)
		-- Open door leaf, planks with a white frame and X brace on both faces.
		box(b, s * 6.9, 6, 16, 0.6, 12, 6, BARN_RED, M.WoodPlanks)
		box(b, s * 6.9, 11.55, 16, 0.9, 0.9, 6.2, C.white)
		box(b, s * 6.9, 0.45, 16, 0.9, 0.9, 6.2, C.white)
		for _, z in { 13.45, 18.55 } do
			box(b, s * 6.9, 6, z, 0.9, 12, 0.9, C.white)
		end
		for _, face in { -1, 1 } do
			local x = s * 6.9 + face * 0.42
			beam(b, V(x, 1.0, 13.6), V(x, 11.1, 18.4), 0.25, 0.7, C.white)
			beam(b, V(x, 11.1, 13.6), V(x, 1.0, 18.4), 0.25, 0.7, C.white)
		end
	end
	box(b, 0, 12.45, 12.8, 13.6, 0.8, 1.4, C.white)

	-- Windows on both sides, and a painted sign beside the doors.
	for _, s in { -1, 1 } do
		for _, z in { -6, 6 } do
			window(sub(b, s * 15, 8.5, z, s * 90), 2.6, 3.2, C.white, nil)
		end
	end
	sign(b, -10.8, 7.5, 13.2, 6.4, 2.4, 0.3, Enum.NormalId.Back, "HONEY HILL FARM", C.cream, BARN_RED)
	box(b, 10.8, 7.5, 13.2, 6.4, 2.4, 0.3, C.cream, M.WoodPlanks)
	ball(b, 10.8, 7.5, 13.5, 1.6, C.yellow)
end

local function barnRoof(b: Ctx)
	-- Gambrel roof: a steep lower slope and a gentle upper slope each side, built
	-- from slabs, with rounded caps hiding the joints. The gable ends are filled
	-- with wedges (see barnGable).
	for _, s in { -1, 1 } do
		beam(b, V(s * 16.22, 12.04, 0), V(s * 9.32, 21.24, 0), 29.4, 0.8, ROOF_DARK, M.Slate)
		beam(b, V(s * 9.19, 21.35, 0), V(0, 26.35, 0), 29.4, 0.8, ROOF_DARK, M.Slate)
		cylZ(b, s * 9.25, 21.3, 0, 29.6, 1.5, ROOF_DARK, M.Slate)
		-- White rake boards along the gable edges.
		for _, z in { -14.6, 14.6 } do
			beam(b, V(s * 16.4, 11.9, z), V(s * 9.1, 21.4, z), 0.4, 1.1, C.white)
			beam(b, V(s * 9.1, 21.4, z), V(0, 26.5, z), 0.4, 1.1, C.white)
		end
	end
	cylZ(b, 0, 26.3, 0, 29.6, 1.8, ROOF_DARK, M.Slate)

	-- Cupola on the ridge with a weathervane.
	box(b, 0, 27.7, 0, 3, 3, 3, C.white)
	for _, s in { -1, 1 } do
		box(b, s * 1.55, 27.7, 0, 0.2, 1.8, 1.4, C.glass)
		box(b, 0, 27.7, s * 1.55, 1.4, 1.8, 0.2, C.glass)
		wedge(b, 0, 30.2, s * 0.9, 3.6, 1.8, 1.8, s > 0 and 180 or 0, BARN_RED, M.Slate)
	end
	stand(b, 0, 31, 0, 0.25, 3.4, 0.25, C.black)
	box(b, 0, 33.6, 0, 0.3, 0.3, 2.6, C.black)
	wedge(b, 0, 33.6, 1.6, 0.3, 0.9, 0.9, 180, C.red)
	box(b, 0, 33.6, -1.4, 0.25, 1.1, 0.25, C.red)
	box(b, 0, 32.5, 0, 1.8, 0.25, 0.25, C.black)
end

local function haybale(c: Ctx, x: number, y: number, z: number, yaw: number)
	local h = sub(c, x, y, z, yaw)
	box(h, 0, 0, 0, 3, 1.5, 1.8, HAY, M.Fabric)
	fine(box(h, 0, 0, 0, 0.25, 1.6, 1.9, HAY_DARK, M.Fabric))
end

local function barrel(c: Ctx, x: number, z: number)
	cyl(c, x, 1.7, z, 3.2, 2.2, C.woodDark, M.Wood)
	for _, y in { 0.6, 2.8 } do
		fine(cyl(c, x, y, z, 0.25, 2.35, C.stoneDark))
	end
end

local function crate(c: Ctx, x: number, y: number, z: number, size: number, yaw: number, color: Color3)
	local k = sub(c, x, y, z, yaw)
	box(k, 0, 0, 0, size, size, size, color, M.WoodPlanks)
	for _, s in { -1, 1 } do
		fine(box(k, s * (size / 2 - 0.2), 0, 0, 0.4, size + 0.1, size + 0.1, C.woodDark, M.Wood))
	end
end

local function barnInterior(b: Ctx)
	-- Hay loft floor at y 13 with a hole for the ladder in the west-front corner.
	box(b, 0, 13, -7, 28, 0.8, 10, C.wood, M.WoodPlanks)
	box(b, 2, 13, 1, 24, 0.8, 6, C.wood, M.WoodPlanks)
	box(b, 0, 13, 8, 28, 0.8, 8, C.wood, M.WoodPlanks)
	-- Joists under the floor, four posts and braces.
	for _, z in { -9, -5, 5, 9 } do
		box(b, 0, 12.25, z, 28, 0.5, 0.7, C.woodDark, M.Wood)
	end
	box(b, 2, 12.25, 1, 24, 0.5, 0.7, C.woodDark, M.Wood)
	for _, sx in { -1, 1 } do
		for _, z in { -8, 8 } do
			stand(b, sx * 9, 0.3, z, 0.9, 12, 0.9, C.woodDark, M.Wood)
			beam(b, V(sx * 9, 9.5, z), V(sx * 11.6, 12.2, z), 0.5, 0.6, C.woodDark, M.Wood)
		end
	end
	-- Tie beams under the roof.
	for _, z in { -9, -3, 3, 9 } do
		box(b, 0, 20.4, z, 19.6, 0.8, 0.8, C.woodDark, M.Wood)
	end
	-- Ladder (a truss) up through the hole to the loft.
	truss(b, -12, 7.75, 1, 15.5, C.orange)

	-- Hay in the loft.
	local loft = {
		{ -10, -10.5, 0 },
		{ -6.8, -10.5, 0 },
		{ -10, -9.0, 0 },
		{ 9, -10.5, 0 },
		{ 12, -10.5, 0 },
		{ 12.9, -7.5, 90 },
		{ 12.4, 3, 90 },
		{ 12.4, 6, 90 },
	}
	for _, p in loft do
		haybale(b, p[1], 14.15, p[2], p[3])
	end
	haybale(b, -10, 15.65, -10.5, 0)
	haybale(b, 10.5, 15.65, -10.5, 0)
	haybale(b, 12.4, 15.65, 4.5, 90)
	wedge(b, -2, 14.2, -9.6, 7, 1.6, 4, 180, HAY, M.Fabric)
	wedge(b, 4, 14.2, -9.6, 4, 1.0, 3, 180, HAY_DARK, M.Fabric)
	-- A pitchfork stuck in the hay.
	stand(b, -2, 14.5, -9.5, 0.25, 5, 0.25, C.woodDark, M.Wood)
	for _, s in { -1, 0, 1 } do
		fine(stand(b, -2 + s * 0.4, 19.2, -9.5, 0.2, 0.9, 0.2, C.stoneDark))
	end
	fine(box(b, -2, 19.2, -9.5, 1.0, 0.25, 0.25, C.stoneDark))

	-- Ground floor: two stalls on the east side with hay and feed troughs.
	for _, z in { -7.4, -2.4 } do
		box(b, 11, 2.4, z, 6, 4.2, 0.4, C.wood, M.WoodPlanks)
	end
	for _, z in { -9.9, -4.9 } do
		box(b, 8, 1.8, z, 0.4, 3, 4.6, C.woodLight, M.WoodPlanks)
		box(b, 12.6, 1.1, z, 2, 1.6, 3, C.woodDark, M.Wood)
		box(b, 12.6, 2.0, z, 1.6, 0.4, 2.6, HAY, M.Fabric)
	end
	haybale(b, 10.5, 1.05, -11.2, 0)
	-- Barrels, crates and milk cans on the west side.
	barrel(b, -12.2, 7.2)
	barrel(b, -12.2, 9.8)
	barrel(b, -10, 10.9)
	crate(b, -12.4, 2.8, -10.5, 5, 0, C.woodLight)
	crate(b, -12.4, 6.5, -10.5, 2.4, 20, C.wood)
	crate(b, -8.6, 1.2, -10.8, 1.8, 15, C.wood)
	for _, p in { { -13, -2.5 }, { -13, -4.2 } } do
		cyl(b, p[1], 1.2, p[2], 1.8, 1.3, C.stone)
		cyl(b, p[1], 2.2, p[2], 0.3, 0.7, C.stoneDark)
	end
	-- Workbench on the east wall with tools.
	box(b, 13.1, 2.7, 7.5, 1.6, 0.4, 5, C.woodLight, M.WoodPlanks)
	for _, z in { 5.2, 9.8 } do
		stand(b, 13.1, 0.3, z, 1.4, 2.2, 0.4, C.woodDark, M.Wood)
	end
	box(b, 13.9, 5.2, 7.5, 0.3, 3, 5.2, C.woodDark, M.WoodPlanks)
	for i = 0, 3 do
		fine(box(b, 13.6, 5.5, 5.8 + i * 1.1, 0.25, 1.6, 0.3, i % 2 == 0 and C.red or C.stoneDark))
	end
	-- A hanging lantern.
	fine(box(b, 0, 11.25, 0, 0.25, 2.7, 0.25, C.black))
	glow(b, 0, 9.8, 0, 36, Color3.fromRGB(255, 214, 150))
	fine(box(b, 0, 18.7, 3, 0.25, 2.6, 0.25, C.black))
	glow(b, 0, 17.1, 3, 26, Color3.fromRGB(255, 214, 150))
end

local function buildBarn(area: Instance, spots: { Build.Spot })
	local b = ctx(Build.model("Barn", area), -35, -110)
	barnShell(b)
	barnRoof(b)
	barnInterior(b)

	-- Hay-bale steps up the west side lead onto the roof (6 steps of 1.5).
	local steps = sub(b, -17.5, 0, 0)
	for k = 1, 6 do
		local z = 17 - (k - 1) * 3 - 1.5
		box(steps, 0, k * 0.75, z, 5, k * 1.5, 3, HAY, M.Fabric)
	end

	-- Crates and barrels by the doors.
	crate(b, -13, 1.2, 17, 2.4, 10, C.wood)
	crate(b, -10.2, 1.0, 18, 2.0, -15, C.woodLight)
	crate(b, -12.4, 3.4, 17.4, 1.8, 30, C.woodLight)
	barrel(b, 12.5, 17)
	barrel(b, 15, 15.5)
	barrel(b, 13.5, 19.2)

	-- Targets: one inside the barn, one sliding in front of the gable (Rare).
	addSpot(spots, "Common", -35, 4.8, -116, -35, -60, true, nil)
	addSpot(spots, "Rare", -35, 16.3, -89.5, -35, -40, nil, { kind = "slide", amount = 6, period = 4.5 })

	-- Launch pad east of the barn: throws players onto the roof or into the loft.
	Build.launchPad(b.parent, Build.at(-12.5, 0, -105), 118)
end

--------------------------------------------------------------------------------
-- Silo
--------------------------------------------------------------------------------

local function polar(r: number, degrees: number, y: number): Vector3
	local a = math.rad(degrees)
	return V(r * math.sin(a), y, r * math.cos(a))
end

local function buildSilo(area: Instance, spots: { Build.Spot })
	local s = ctx(Build.model("Silo", area), -4, -122)
	cyl(s, 0, 0.5, 0, 1, 12.8, C.stoneDark, M.Cobblestone)
	cyl(s, 0, 14, 0, 28, 12, SILO_BODY)
	for i = 0, 6 do
		cyl(s, 0, 4 + i * 4, 0, 0.5, 12.4, C.stoneDark)
	end
	ball(s, 0, 28, 0, 12, BARN_RED)
	cyl(s, 0, 28.2, 0, 0.7, 12.4, C.stoneDark)
	-- Lightning rod and a little ball finial.
	stand(s, 0, 33.6, 0, 0.4, 3, 0.4, C.black)
	ball(s, 0, 36.8, 0, 0.8, C.yellow)
	-- Door, hatches and a grain pipe.
	box(s, 6.0, 2.6, 0, 0.4, 5, 3.4, C.woodDark, M.WoodPlanks)
	for _, y in { 12, 18 } do
		box(s, 6.0, y, 0, 0.4, 1.4, 1.4, C.glass)
	end
	for _, a in { 90, 270 } do
		fine(box(sub(s, 0, 0, 0, a), 0, 8, 6.0, 0.5, 1.6, 1.6, C.black))
	end

	-- Railed platform near the top, held on braces.
	cyl(s, 0, 22, 0, 0.6, 17, C.wood, M.WoodPlanks)
	for i = 0, 7 do
		beam(s, polar(6, i * 45, 17.6), polar(8.0, i * 45, 21.7), 0.5, 0.5, C.woodDark, M.Wood)
	end
	local posts: { Vector3 } = {}
	for i = 1, 11 do
		local p = polar(8.2, i * 30, 22.3)
		posts[#posts + 1] = p
		stand(s, p.X, 22.3, p.Z, 0.4, 3.4, 0.4, C.white)
	end
	for i = 1, #posts - 1 do
		for _, y in { 24.0, 25.7 } do
			local a, bb = posts[i], posts[i + 1]
			beam(s, V(a.X, y, a.Z), V(bb.X, y, bb.Z), 0.3, 0.3, C.white)
		end
	end
	-- Ladder up the south side, tied back to the silo.
	truss(s, 0, 12.75, 9.5, 25.5, C.orange)
	for _, y in { 5, 10, 15, 20 } do
		box(s, 0, y, 7.35, 0.5, 0.5, 2.7, C.stoneDark)
	end

	-- Epic target hovering above the platform, bobbing.
	addSpot(spots, "Epic", -4, 32, -110.5, -4, -60, nil, { kind = "bob", amount = 2, period = 3 })
end

--------------------------------------------------------------------------------
-- Crop field, scarecrow, hay bales
--------------------------------------------------------------------------------

local function plant(f: Ctx, kind: string, x: number, z: number)
	if kind == "corn" then
		stand(f, x, 0.9, z, 0.6, 4.2, 0.6, C.leaf)
		fine(box(f, x + 0.5, 3.4, z, 0.6, 1.3, 0.6, C.yellow))
	elseif kind == "pumpkin" then
		ball(f, x, 1.9, z, 2.2, C.orange)
	elseif kind == "cabbage" then
		ball(f, x, 1.8, z, 2.4, C.lime)
	else
		ball(f, x, 1.7, z, 1.8, C.leafLight)
	end
end

local function buildScarecrow(area: Instance)
	local s = ctx(Build.model("Scarecrow", area), 44, -112, -90)
	stand(s, 0, 0, 0, 0.6, 7, 0.6, C.woodDark, M.Wood)
	box(s, 0, 5.0, 0, 6, 0.5, 0.5, C.woodDark, M.Wood)
	box(s, 0, 4.6, 0, 2.8, 3, 1.3, C.blue, M.Fabric)
	box(s, 0.5, 4.9, 0.7, 0.9, 0.9, 0.25, C.yellow, M.Fabric)
	for _, sd in { -1, 1 } do
		box(s, sd * 1.9, 5.0, 0, 2.2, 1.0, 1.0, C.red, M.Fabric)
		box(s, sd * 3.3, 4.5, 0, 0.8, 1.4, 0.8, HAY, M.Fabric)
		for k = -1, 1 do
			fine(box(s, sd * 3.3 + k * 0.25, 3.6, 0, 0.15 + 0.1, 0.9, 0.25, HAY, M.Fabric))
		end
	end
	for k = -1, 1 do
		fine(box(s, k * 0.8, 2.8, 0, 0.5, 1.2, 0.5, HAY, M.Fabric))
	end
	ball(s, 0, 7.2, 0, 2.6, C.orange)
	for _, sd in { -1, 1 } do
		fine(box(s, sd * 0.6, 7.5, 1.25, 0.5, 0.6, 0.3, C.black))
	end
	fine(box(s, 0, 6.7, 1.25, 1.4, 0.3, 0.3, C.black))
	cyl(s, 0, 8.5, 0, 0.3, 3.8, C.purple)
	cyl(s, 0, 8.8, 0, 0.5, 2.3, C.yellow)
	cyl(s, 0, 9.5, 0, 1.2, 2.2, C.purple)
	-- A crow sitting on the arm.
	ball(s, -2.2, 5.9, 0, 1.2, C.black)
	ball(s, -2.4, 6.6, 0.3, 0.7, C.black)
	fine(box(s, -2.4, 6.55, 0.8, 0.25, 0.25, 0.5, C.orange))
	wedge(s, -2.0, 5.9, -0.9, 0.5, 0.5, 1.2, 0, C.black)
end

local function roundBale(c: Ctx, x: number, y: number, z: number, alongX: boolean)
	if alongX then
		cylX(c, x, y, z, 4.5, 5, HAY, M.Fabric)
		for _, s in { -1, 1 } do
			fine(cylX(c, x + s * 1.2, y, z, 0.3, 5.1, HAY_DARK, M.Fabric))
		end
	else
		cylZ(c, x, y, z, 4.5, 5, HAY, M.Fabric)
		for _, s in { -1, 1 } do
			fine(cylZ(c, x, y, z + s * 1.2, 0.3, 5.1, HAY_DARK, M.Fabric))
		end
	end
end

local function buildField(area: Instance, spots: { Build.Spot })
	local f = ctx(Build.model("Field", area), 0, 0)
	-- Dirt path through the middle, beds either side.
	box(f, 37, 0.1, -112, 30, 0.2, 8, DIRT)
	local rows: { { number | string } } = {
		{ -128.5, "corn" },
		{ -125.5, "corn" },
		{ -122.5, "pumpkin" },
		{ -119.5, "cabbage" },
		{ -104.5, "carrot" },
		{ -101.5, "cabbage" },
		{ -98.5, "pumpkin" },
	}
	for _, row in rows do
		local z = row[1] :: number
		box(f, 37.5, 0.45, z, 26, 0.9, 1.8, DIRT_DARK)
		for k = 0, 6 do
			plant(f, row[2] :: string, 26.5 + k * 3.6, z)
		end
	end

	-- Fence round the field, with a gate arch on the west side.
	fenceRun(f, 22, -130, 52, -130, 3.4, C.white, M.WoodPlanks)
	fenceRun(f, 52, -130, 52, -96, 3.4, C.white, M.WoodPlanks)
	fenceRun(f, 52, -96, 22, -96, 3.4, C.white, M.WoodPlanks)
	fenceRun(f, 22, -96, 22, -108.5, 3.4, C.white, M.WoodPlanks)
	fenceRun(f, 22, -115.5, 22, -130, 3.4, C.white, M.WoodPlanks)
	for _, z in { -115.5, -108.5 } do
		stand(f, 22, 0, z, 0.9, 9, 0.9, C.woodDark, M.Wood)
	end
	box(f, 22, 8.7, -112, 0.9, 0.9, 8.2, C.woodDark, M.Wood)
	sign(f, 22, 7.5, -112, 0.3, 1.6, 5.4, Enum.NormalId.Left, "CROPS", C.cream, C.leaf)
	sign(f, 22, 7.5, -112, 0.3, 1.6, 5.4, Enum.NormalId.Right, "CROPS", C.cream, C.leaf)

	buildScarecrow(area)

	-- Round bales stacked beside the yard path, a pyramid in the east pasture.
	roundBale(f, 9, 2.5, -94, true)
	roundBale(f, 24.5, 2.5, -88, false)
	roundBale(f, 29.9, 2.5, -85, false)
	roundBale(f, 35.1, 2.5, -85, false)
	roundBale(f, 32.5, 6.7, -85, false)
	roundBale(f, -49, 2.5, -87.2, true)
	roundBale(f, -49, 2.5, -82, true)
	roundBale(f, -49, 6.7, -84.6, true)
	roundBale(f, 51, 2.5, -82, false)

	-- Targets: Commons in the yard, the field and the pasture; Rares slide along the
	-- field fence lines.
	addSpot(spots, "Common", 13, 4.7, -87, 0, -62, true, nil)
	addSpot(spots, "Common", 31, 4.7, -112, 0, -112, true, nil)
	addSpot(spots, "Common", 42, 4.5, -84, 10, -60, true, nil)
	addSpot(spots, "Common", -22, 4.7, -85, -10, -60, true, nil)
	addSpot(spots, "Common", 45, 4.5, -77, 10, -60, true, nil)
	addSpot(spots, "Rare", 19, 7.5, -123, -40, -123, nil, { kind = "slide", amount = 5, period = 4 })
	addSpot(spots, "Rare", 47, 7.5, -93, 47, -40, nil, { kind = "slide", amount = 5, period = 5 })
end

--------------------------------------------------------------------------------
-- Tractor and trailer
--------------------------------------------------------------------------------

local function buildTractor(area: Instance)
	local t = ctx(Build.model("Tractor", area), 21, -66, 240)
	local body = Color3.fromRGB(40, 190, 170)
	local tyre = Color3.fromRGB(40, 40, 46)
	-- Big rear wheels and small front wheels, each with a bright hub.
	for _, s in { -1, 1 } do
		cylX(t, s * 2.6, 2.4, -1.2, 1.5, 4.8, tyre)
		cylX(t, s * 2.7, 2.4, -1.2, 1.7, 2.0, C.yellow)
		cylX(t, s * 1.9, 1.4, 3.6, 0.9, 2.8, tyre)
		cylX(t, s * 1.95, 1.4, 3.6, 1.0, 1.2, C.yellow)
		stand(t, s * 1.9, 3.0, -1.2, 0.4, 2.2, 3, body)
		box(t, s * 2.6, 5.2, -1.2, 1.8, 0.4, 3.4, body)
		ball(t, s * 0.9, 4.7, 5.0, 0.8, C.cream, M.Neon)
	end
	cylX(t, 0, 2.4, -1.2, 5.6, 0.8, C.stoneDark)
	cylX(t, 0, 1.4, 3.6, 3.8, 0.5, C.stoneDark)
	box(t, 0, 2.9, 0.8, 3, 1.6, 7.6, body)
	box(t, 0, 4.5, 3.0, 2.6, 1.9, 3.6, body)
	box(t, 0, 4.4, 4.9, 2.2, 1.6, 0.3, C.yellow)
	fine(box(t, 0, 4.6, 5.1, 1.8, 0.25, 0.2, C.black))
	stand(t, 0.8, 5.4, 3.8, 0.5, 2.6, 0.5, C.black)
	cyl(t, 0.8, 8.1, 3.8, 0.25, 0.9, C.black)
	-- Cabin: four pillars, a roof, a windscreen, seat and steering wheel.
	for _, sx in { -1, 1 } do
		for _, z in { -2.4, 0 } do
			stand(t, sx * 1.35, 3.7, z, 0.35, 4.3, 0.35, C.white)
		end
	end
	box(t, 0, 8.2, -1.2, 3.4, 0.35, 3.4, C.yellow)
	box(t, 0, 5.8, 0.05, 2.6, 3.4, 0.2, C.glass)
	box(t, 0, 4.2, -1.6, 1.5, 0.5, 1.4, C.blue)
	box(t, 0, 5.0, -2.3, 1.5, 1.4, 0.4, C.blue)
	cyl(t, 0, 4.4, -0.4, 1.2, 0.3, C.black)
	cyl(t, 0, 5.05, -0.4, 0.2, 1.1, C.black)

	-- Hay trailer behind it.
	local tr = sub(t, 0, 0, -9.5)
	box(tr, 0, 2.2, 0, 4.4, 0.5, 6, C.woodDark, M.WoodPlanks)
	box(t, 0, 2.2, -4.8, 0.5, 0.4, 3.6, C.stoneDark)
	for _, s in { -1, 1 } do
		box(tr, s * 2.1, 3.1, 0, 0.3, 1.3, 6, C.wood, M.WoodPlanks)
		cylX(tr, s * 2.5, 1.8, 0, 0.8, 3.6, tyre)
		cylX(tr, s * 2.55, 1.8, 0, 0.9, 1.4, C.red)
	end
	for _, s in { -1, 1 } do
		box(tr, 0, 3.1, s * 2.9, 4.4, 1.3, 0.3, C.wood, M.WoodPlanks)
	end
	haybale(tr, 0, 3.2, -1.5, 0)
	haybale(tr, 0, 3.2, 1.5, 0)
	haybale(tr, 0, 4.7, 0, 90)
end

--------------------------------------------------------------------------------
-- Wind pump
--------------------------------------------------------------------------------

local function buildWindPump(area: Instance)
	local w = ctx(Build.model("WindPump", area), -12, -74)
	local metal = C.stoneDark
	local height = 18
	local function legAt(y: number): number
		return 3.2 - (3.2 - 1.4) * y / height
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			beam(w, V(sx * 3.2, 0, sz * 3.2), V(sx * 1.4, height, sz * 1.4), 0.5, 0.5, metal)
		end
	end
	local levels = { 0.3, 5, 10, 15, 18 }
	for li, y in levels do
		local h = legAt(y)
		if li > 1 and li < #levels then
			beam(w, V(-h, y, -h), V(h, y, -h), 0.3, 0.3, metal)
			beam(w, V(-h, y, h), V(h, y, h), 0.3, 0.3, metal)
			beam(w, V(-h, y, -h), V(-h, y, h), 0.3, 0.3, metal)
			beam(w, V(h, y, -h), V(h, y, h), 0.3, 0.3, metal)
		end
		if li < #levels then
			local y2 = levels[li + 1]
			local h2 = legAt(y2)
			if li % 2 == 0 then
				beam(w, V(-h, y, -h), V(h2, y2, -h2), 0.25, 0.25, metal)
				beam(w, V(h, y, h), V(-h2, y2, h2), 0.25, 0.25, metal)
			else
				beam(w, V(-h, y, h), V(-h2, y2, -h2), 0.25, 0.25, metal)
				beam(w, V(h, y, -h), V(h2, y2, h2), 0.25, 0.25, metal)
			end
		end
	end
	box(w, 0, 18.2, 0, 3.6, 0.4, 3.6, C.woodDark, M.WoodPlanks)
	box(w, 0, 19.3, 0.4, 1.4, 1.6, 2.6, C.teal)
	box(w, 0, 19.6, -3.5, 0.35, 0.35, 5.6, metal)
	box(w, 0, 20.0, -6.6, 0.25, 3, 3.2, C.red)
	ball(w, 0, 19.6, 1.9, 1.4, C.yellow)
	for i = 0, 7 do
		local blade = Build.block(
			w.parent,
			w.origin * CFrame.new(0, 19.6, 2.3) * CFrame.Angles(0, 0, math.rad(i * 45)) * CFrame.new(0, 3.1, 0),
			V(1.3, 4.4, 0.25),
			i % 2 == 0 and C.white or C.red
		)
		blade.CastShadow = false
	end
	cyl(w, 0, 9.3, 0, 17, 0.35, C.black)
	cyl(w, 0, 1.1, 0, 2.2, 1.8, C.blue)
	-- Raised water tank beside it, and a pipe.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			stand(w, -7 + sx * 1.6, 0, sz * 1.6, 0.6, 3, 0.6, C.woodDark, M.Wood)
		end
	end
	cyl(w, -7, 4.5, 0, 3, 4.4, C.wood, M.WoodPlanks)
	for _, y in { 3.6, 5.4 } do
		fine(cyl(w, -7, y, 0, 0.25, 4.6, C.stoneDark))
	end
	cyl(w, -7, 6.15, 0, 0.3, 4.6, C.stoneDark)
	beam(w, V(-1.2, 1.4, 0), V(-5.4, 3.0, 0), 0.4, 0.4, C.blue)
end

--------------------------------------------------------------------------------
-- Chicken coop
--------------------------------------------------------------------------------

local function chicken(c: Ctx, x: number, z: number, yaw: number, color: Color3)
	local k = sub(c, x, 0, z, yaw)
	ball(k, 0, 0.95, 0, 1.5, color)
	ball(k, 0, 1.45, -0.8, 0.9, color)
	ball(k, 0, 1.85, 0.7, 0.8, color)
	fine(box(k, 0, 1.75, 1.15, 0.3, 0.25, 0.5, C.orange))
	fine(box(k, 0, 2.35, 0.7, 0.2, 0.4, 0.5, C.red))
end

local function buildCoop(area: Instance)
	local c = ctx(Build.model("Coop", area), -12, -62, 270)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			stand(c, sx * 2.8, 0, sz * 2.2, 0.6, 1.5, 0.6, C.woodDark, M.Wood)
		end
	end
	box(c, 0, 1.5, 0, 6.4, 0.4, 5.4, C.woodDark, M.WoodPlanks)
	box(c, 0, 3.5, 0, 6, 3.6, 5, BUTTER, M.WoodPlanks)
	for _, s in { -1, 1 } do
		beam(c, V(0, 5.1, s * 3.2), V(0, 7.0, 0), 7.2, 0.4, BARN_RED, M.Slate)
		wedge(c, -3.0, 6.15, s * 1.3, 0.5, 1.7, 2.6, s > 0 and 180 or 0, C.cream, M.WoodPlanks)
		wedge(c, 3.0, 6.15, s * 1.3, 0.5, 1.7, 2.6, s > 0 and 180 or 0, C.cream, M.WoodPlanks)
	end
	cylX(c, 0, 7.0, 0, 7.4, 0.5, BARN_RED, M.Slate)
	-- Pop-hole with ramp, window, nest box on the back.
	box(c, 0, 3.0, 2.55, 1.8, 2.0, 0.2, C.black)
	wedge(c, 0, 0.85, 4.1, 1.4, 1.7, 2.8, 180, C.wood, M.WoodPlanks)
	window(sub(c, 2.0, 4.0, 2.5, 0), 1.2, 1.2, C.white, nil)
	box(c, 0, 3.6, -3.2, 3.6, 2.0, 1.4, C.wood, M.WoodPlanks)
	wedge(c, 0, 4.9, -3.2, 3.8, 0.6, 1.6, 180, BARN_RED, M.Slate)
	-- Run with a fence and a few chickens.
	fenceRun(c, -3.2, 2.7, -3.2, 8.7, 2.4, C.white, M.WoodPlanks)
	fenceRun(c, -3.2, 8.7, 3.2, 8.7, 2.4, C.white, M.WoodPlanks)
	fenceRun(c, 3.2, 8.7, 3.2, 2.7, 2.4, C.white, M.WoodPlanks)
	chicken(c, -1.5, 5.0, 40, C.white)
	chicken(c, 1.6, 6.5, -70, C.cream)
	chicken(c, -1.9, 7.6, 100, C.white)
	box(c, 1.9, 0.3, 3.9, 1.4, 0.6, 0.9, C.woodDark, M.Wood)
end

--------------------------------------------------------------------------------
-- Farmhouse
--------------------------------------------------------------------------------

local function buildFarmhouse(area: Instance)
	local c = ctx(Build.model("Farmhouse", area), -39, -69, 90)
	box(c, 0, 0.4, 0, 18.6, 0.8, 14.6, C.stoneDark, M.Cobblestone)
	box(c, 0, 4.9, 0, 18, 8.2, 14, WALL_CREAM, M.WoodPlanks)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			stand(c, sx * 9, 0.8, sz * 7, 0.8, 8.4, 0.8, C.white)
		end
	end
	-- Gable-roof: two slabs, wedge infill on the gable ends, white barge boards.
	for _, s in { -1, 1 } do
		beam(c, V(0, 8.2, s * 8.8), V(0, 14.285, 0), 21.4, 0.7, TILE_RED, M.Slate)
		for _, x in { -10.7, 10.7 } do
			beam(c, V(x, 8.1, s * 8.8), V(x, 14.285, 0), 0.4, 1.0, C.white)
		end
		for _, x in { -8.6, 8.6 } do
			wedge(c, x, 11.5, s * 3.5, 0.8, 5, 7, s > 0 and 180 or 0, WALL_CREAM, M.WoodPlanks)
		end
	end
	cylX(c, 0, 14.3, 0, 21.6, 1.0, ROOF_DARK, M.Slate)
	-- Chimney.
	stand(c, -5, 8.8, -3.3, 2, 7.6, 2.2, BRICK, M.Brick)
	box(c, -5, 16.6, -3.3, 2.7, 0.5, 2.9, C.stoneDark)
	-- Windows: two on the front, two on the back, one on each gable end.
	for _, x in { -5.5, 5.5 } do
		window(sub(c, x, 4.9, 7, 0), 3, 3.6, C.white, C.teal)
		local back = sub(c, x, 4.9, -7, 180)
		window(back, 3, 3.6, C.white, C.teal)
		flowerBox(back, 3.6, -3.1)
	end
	for _, s in { -1, 1 } do
		window(sub(c, s * 9, 4.9, 0, s * 90), 3, 3.6, C.white, C.teal)
		window(sub(c, s * 8.9, 11, 0, s * 90), 1.6, 1.8, C.white, nil)
	end
	-- Front door.
	local d = sub(c, 0, 1.0, 7, 0)
	box(d, 0, 3.2, 0.2, 3.6, 6.4, 0.4, C.white)
	box(d, 0, 3.0, 0.45, 2.8, 5.8, 0.3, C.teal, M.WoodPlanks)
	box(d, 0, 4.2, 0.65, 1.4, 1.4, 0.2, C.glass)
	ball(d, 0.9, 2.8, 0.7, 0.5, C.yellow)
	-- Porch: deck, posts, roof, rails, steps, bench, pots.
	box(c, 0, 0.5, 9.7, 12.6, 1, 5.4, C.woodLight, M.WoodPlanks)
	for _, sx in { -1, 1 } do
		stand(c, sx * 5.8, 1.0, 12.0, 0.7, 5.9, 0.7, C.white)
	end
	beam(c, V(0, 7.55, 7.0), V(0, 6.95, 12.9), 13.4, 0.5, TILE_RED, M.Slate)
	box(c, 0, 6.75, 13.0, 13.6, 0.8, 0.3, C.white)
	for _, s in { -1, 1 } do
		for _, y in { 1.5, 2.3 } do
			box(c, s * 4.2, 1.0 + y, 12.0, 3.2, 0.3, 0.35, C.white)
			box(c, s * 5.8, 1.0 + y, 9.5, 0.35, 0.3, 4.9, C.white)
		end
		for k = 0, 2 do
			fine(stand(c, s * (3.0 + k * 0.9), 1.0, 12.0, 0.25, 1.3, 0.25, C.white))
			fine(stand(c, s * 5.8, 1.0, 8.4 + k * 1.5, 0.25, 1.3, 0.25, C.white))
		end
	end
	wedge(c, 0, 0.5, 13.6, 4.8, 1.0, 2.4, 180, C.woodLight, M.WoodPlanks)
	box(c, -3.8, 2.0, 7.9, 3.6, 0.4, 1.3, C.woodDark, M.Wood)
	box(c, -3.8, 3.0, 7.35, 3.6, 1.6, 0.3, C.woodDark, M.Wood)
	for _, s in { -1, 1 } do
		stand(c, -3.8 + s * 1.5, 1.0, 7.9, 0.4, 1.0, 1.0, C.woodDark, M.Wood)
	end
	for _, x in { 2.6, 5.0 } do
		cyl(c, x, 1.5, 8.2, 1.0, 1.2, TERRACOTTA)
		ball(c, x, 2.5, 8.2, 1.6, C.leaf)
	end
	-- White picket fence across the front garden, with a gap for the path.
	for _, s in { -1, 1 } do
		for k = 0, 4 do
			local x = s * (2.4 + k * 1.2)
			stand(c, x, 0, 18, 0.4, 2.2, 0.25, C.white, M.WoodPlanks)
		end
		beam(c, V(s * 2.4, 0.7, 18), V(s * 7.2, 0.7, 18), 0.3, 0.3, C.white)
		beam(c, V(s * 2.4, 1.6, 18), V(s * 7.2, 1.6, 18), 0.3, 0.3, C.white)
	end
	-- Flowers in the garden and bushes at the corners.
	for i = 0, 5 do
		local fx = -7.5 + i * 3
		local fz = 15.5 + (i % 2) * 1.0
		ball(c, fx, 0.8, fz, 1.6, ({ C.pink, C.yellow, C.red, C.purple })[i % 4 + 1])
	end
	for _, sz in { -1, 1 } do
		ball(c, -10.2, 1.1, sz * 6.2, 2.4, C.leaf)
		ball(c, -10.8, 0.9, sz * 5.0, 1.8, C.leafLight)
	end
end

--------------------------------------------------------------------------------
-- Pond, trees, odds and ends
--------------------------------------------------------------------------------

local function tree(c: Ctx, x: number, z: number, scale: number)
	cyl(c, x, 2 * scale, z, 4 * scale, 1.4 * scale, C.trunk, M.Wood)
	ball(c, x, 6.2 * scale, z, 7 * scale, C.leaf)
	ball(c, x + 1.6 * scale, 7.8 * scale, z + 0.5 * scale, 5 * scale, C.leafLight)
	ball(c, x - 1.5 * scale, 7.4 * scale, z - 0.8 * scale, 4.6 * scale, C.leaf)
	for i = 0, 1 do
		local a = i * 3.4 + x
		fine(ball(c, x + math.cos(a) * 2.8 * scale, 5.6 * scale, z + math.sin(a) * 2.8 * scale, 0.9, C.red))
	end
end

local function bush(c: Ctx, x: number, z: number)
	ball(c, x, 1.0, z, 2.4, C.leaf)
	ball(c, x + 1.1, 0.8, z + 0.4, 1.8, C.leafLight)
end

local function buildPond(area: Instance)
	local p = ctx(Build.model("Pond", area), 44, -66)
	cyl(p, 0, 0.15, 0, 0.3, 16, C.stone, M.Cobblestone)
	cyl(p, 0, 0.225, 0, 0.25, 14.4, C.water)
	for i = 0, 7 do
		local a = math.rad(i * 45 + 10)
		ball(p, math.cos(a) * 8.2, 0.5, math.sin(a) * 8.2, 1.4 + (i % 3) * 0.4, C.stoneDark, M.Slate)
	end
	for i = 0, 3 do
		local a = math.rad(i * 90 + 30)
		fine(cyl(p, math.cos(a) * 3.5, 0.4, math.sin(a) * 3.5, 0.2, 1.8, C.leafLight))
	end
	for i = 0, 3 do
		local a = math.rad(i * 90 + 70)
		local rx, rz = math.cos(a) * 7.2, math.sin(a) * 7.2
		fine(stand(p, rx, 0.3, rz, 0.25, 3 + (i % 3) * 0.6, 0.25, C.leaf))
		fine(stand(p, rx, 3.3 + (i % 3) * 0.6, rz, 0.4, 0.9, 0.4, C.trunk))
	end
	for _, d in { { -1.5, 1.0, 30 }, { 2.0, -1.5, 200 } } do
		local k = sub(p, d[1], 0.4, d[2], d[3])
		ball(k, 0, 0.5, 0, 1.6, C.white)
		ball(k, 0, 1.0, -0.9, 0.9, C.white)
		ball(k, 0, 1.4, 0.7, 0.9, C.leaf)
		fine(box(k, 0, 1.3, 1.25, 0.3, 0.25, 0.5, C.orange))
	end
end

local function buildProps(area: Instance)
	local p = ctx(Build.model("Props", area), 0, 0)
	-- Water trough and hand pump in the yard.
	box(p, -14, 0.25, -82, 6.2, 0.5, 1.8, C.woodDark, M.WoodPlanks)
	box(p, -14, 1.3, -82, 6.2, 0.2, 1.8, C.water)
	for _, s in { -1, 1 } do
		box(p, -14, 0.8, -82 + s * 1.1, 7, 1.6, 0.4, C.woodDark, M.WoodPlanks)
		box(p, -14 + s * 3.3, 0.8, -82, 0.4, 1.6, 1.8, C.woodDark, M.WoodPlanks)
		stand(p, -14 + s * 2.2, 0, -82, 0.5, 0.6, 3, C.wood, M.Wood)
	end
	cyl(p, -9.4, 1.2, -82, 2.4, 1.2, C.blue)
	beam(p, V(-9.4, 2.4, -82), V(-12.3, 2.0, -82), 0.4, 0.4, C.blue)
	beam(p, V(-9.4, 3.0, -82), V(-7.9, 3.4, -82), 0.3, 0.3, C.red)
	-- Trees and bushes round the edges.
	tree(p, -51, -59.5, 0.9)
	tree(p, -51, -72, 0.9)
	tree(p, 51, -58.5, 0.8)
	tree(p, 10, -130, 1)
	tree(p, -50, -128, 1)
	for _, b in { { -20, -57 }, { -27, -56.5 }, { 14, -60 }, { 16, -74 }, { 52, -90 }, { 8, -101 } } do
		bush(p, b[1], b[2])
	end
	-- A little stack of crates and a wagon wheel by the barn corner.
	crate(p, -15.5, 1.2, -95, 2.4, 20, C.wood)
	crate(p, -12.9, 1.0, -95.6, 2, -10, C.woodLight)
	crate(p, -14.7, 3.1, -95.4, 1.8, 40, C.woodLight)
end

function Farm.build(parent: Instance): { Build.Spot }
	local area = Build.model("Farm", parent)
	local spots: { Build.Spot } = {}
	buildGround(area)
	buildBarn(area, spots)
	buildSilo(area, spots)
	buildField(area, spots)
	buildTractor(area)
	buildWindPump(area)
	buildCoop(area)
	buildFarmhouse(area)
	buildPond(area)
	buildProps(area)
	return spots
end

return Farm
