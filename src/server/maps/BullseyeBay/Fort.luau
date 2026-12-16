--!strict
-- Wooden fort and construction yard, west side. Footprint: x -135..-55, z -55..55.
-- Built by MapService at server start; see Build.luau for the helpers and the
-- Spot type. Returns the target spots in this area (TargetService puts targets there).
--
-- Layout (west is -x; the road comes in along z -5..5 and is paved as a boardwalk):
--   north-west  the wooden fort: long ramp up to a walled deck, then two more levels
--   north       the spiral-ramp tower (24 high, railed top deck) and a launch pad
--   north-east  shipping containers (stacked, one open and enterable)
--   south-east  site office, spools, cones, barriers, a long run-and-jump ramp
--   south-west  scaffolding and the yellow tower crane

local Build = require(script.Parent.Parent.Build)

local C = Build.COLORS
local M = Enum.Material
local V = Vector3.new

local GRAVEL = Color3.fromRGB(196, 176, 146)
local CONCRETE = Color3.fromRGB(176, 176, 172)
local SAFETY = Color3.fromRGB(255, 200, 30)
local CONE_ORANGE = Color3.fromRGB(255, 120, 30)

local Fort = {}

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

-- A sign board with fixed text, shown on each of the given faces.
local function sign(
	c: Ctx,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	faces: { Enum.NormalId },
	text: string,
	background: Color3,
	textColor: Color3
)
	local part = box(c, x, y, z, sx, sy, sz, background, M.WoodPlanks)
	for _, face in faces do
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

-- A run of fence posts with two rails between local points (x1, z1) and (x2, z2),
-- standing on local height y0.
local function fenceRun(
	c: Ctx,
	x1: number,
	z1: number,
	x2: number,
	z2: number,
	y0: number,
	height: number,
	color: Color3,
	mat: Enum.Material?
)
	local dx, dz = x2 - x1, z2 - z1
	local count = math.max(1, math.round(math.sqrt(dx * dx + dz * dz) / 3.5))
	for i = 0, count do
		local t = i / count
		stand(c, x1 + dx * t, y0, z1 + dz * t, 0.5, height, 0.5, color, mat)
	end
	for _, f in { 0.45, 0.9 } do
		beam(c, V(x1, y0 + height * f, z1), V(x2, y0 + height * f, z2), 0.3, 0.4, color, mat)
	end
end

-- Posts and two rails along a sloping edge, from surface point a to surface point b.
local function slopeRail(c: Ctx, a: Vector3, b: Vector3, posts: number, color: Color3)
	for i = 0, posts do
		local p = a:Lerp(b, i / posts)
		stand(c, p.X, p.Y, p.Z, 0.4, 3, 0.4, color, M.Wood)
	end
	for _, h in { 1.5, 3.0 } do
		beam(c, a + V(0, h, 0), b + V(0, h, 0), 0.3, 0.35, color, M.Wood)
	end
end

-- Stacked wooden wall panels along x (or z) from a to b, two courses high, joints
-- staggered so it looks hand-built.
local function planks(c: Ctx, alongX: boolean, a: number, b: number, fixed: number, y0: number)
	for course = 0, 1 do
		local y = y0 + 0.9 + course * 1.8
		local pos = a
		local seg = if course == 1 then 3 else 6
		local n = 0
		while pos < b - 0.01 do
			local e = math.min(pos + seg, b)
			local mid, len = (pos + e) / 2, e - pos
			local color = if (n + course) % 2 == 0 then C.wood else C.woodLight
			if alongX then
				box(c, mid, y, fixed, len, 1.8, 0.8, color, M.WoodPlanks)
			else
				box(c, fixed, y, mid, 0.8, 1.8, len, color, M.WoodPlanks)
			end
			pos = e
			seg = 6
			n += 1
		end
	end
end

local function shade(color: Color3, f: number): Color3
	return Color3.new(color.R * f, color.G * f, color.B * f)
end

local function window(w: Ctx, width: number, height: number, frame: Color3)
	box(w, 0, 0, 0.15, width + 0.8, height + 0.8, 0.3, frame)
	box(w, 0, 0, 0.35, width, height, 0.2, C.glass)
	box(w, 0, -(height / 2 + 0.55), 0.5, width + 1.2, 0.35, 0.9, frame)
end

local function crate(c: Ctx, x: number, y0: number, z: number, size: number, yaw: number, color: Color3)
	local k = sub(c, x, y0 + size / 2, z, yaw)
	box(k, 0, 0, 0, size, size, size, color, M.WoodPlanks)
	for _, s in { -1, 1 } do
		fine(box(k, s * (size / 2 - 0.2), 0, 0, 0.4, size + 0.1, size + 0.1, C.woodDark, M.Wood))
	end
end

local function barrel(c: Ctx, x: number, y0: number, z: number, color: Color3)
	cyl(c, x, y0 + 1.5, z, 3, 2.2, color)
	for _, y in { 0.6, 2.4 } do
		fine(cyl(c, x, y0 + y, z, 0.25, 2.3, C.stoneDark))
	end
end

--------------------------------------------------------------------------------
-- Ground, boardwalk, gate, lights
--------------------------------------------------------------------------------

local function floodlight(c: Ctx, x: number, z: number, yaw: number)
	local f = sub(c, x, 0, z, yaw)
	cyl(f, 0, 0.4, 0, 0.8, 1.6, CONCRETE, M.Concrete)
	stand(f, 0, 0.8, 0, 0.6, 9, 0.6, C.stoneDark)
	box(f, 0, 10, 0.6, 3.6, 1.8, 0.8, C.black)
	glow(f, 0, 10, 1.2, 40, Color3.fromRGB(255, 244, 214))
	for _, s in { -1, 1 } do
		fine(box(f, s * 1.1, 10, 1.2, 0.6, 0.6, 0.6, C.cream, M.Neon))
	end
end

local function buildGround(area: Instance)
	local g = ctx(Build.model("Ground", area), 0, 0)
	-- Packed gravel yard, and the road continued as a plank boardwalk.
	box(g, -94.5, 0.1, 0, 77, 0.2, 104, GRAVEL, M.Pebble)
	box(g, -78.5, 0.175, 0, 45, 0.35, 10, C.woodLight, M.WoodPlanks)
	for i = 0, 10 do
		fine(box(g, -58 - i * 4, 0.18, 0, 0.5, 0.37, 10, C.woodDark, M.WoodPlanks))
	end
	for _, s in { -1, 1 } do
		box(g, -78.5, 0.2, s * 5.4, 45, 0.4, 0.8, C.woodDark, M.Wood)
	end
	-- Gate: two striped posts and a beam with a sign, over the boardwalk.
	for _, s in { -1, 1 } do
		stand(g, -60, 0, s * 6.8, 2, 12, 2, C.wood, M.WoodPlanks)
		for _, y in { 1.5, 5.5, 9.5 } do
			fine(box(g, -60, y + 0.6, s * 6.8, 2.2, 1.2, 2.2, SAFETY))
		end
		ball(g, -60, 12.6, s * 6.8, 1.2, C.red, M.Neon)
		glow(g, -60, 12.6, s * 6.8, 24, Color3.fromRGB(255, 120, 100))
	end
	box(g, -60, 12.2, 0, 2, 1.6, 17.6, C.woodDark, M.Wood)
	sign(g, -60, 9.8, 0, 0.6, 2.8, 11, { Enum.NormalId.Right, Enum.NormalId.Left }, "BUILDERS' YARD", SAFETY, C.black)
	for _, s in { -1, 1 } do
		beam(g, V(-60, 8.4, s * 5.6), V(-60, 11.4, s * 6.6), 0.4, 0.5, C.woodDark, M.Wood)
	end
	floodlight(g, -64, -10, 0)
	floodlight(g, -64, 10, 0)
	floodlight(g, -100, 50, 0)
end

--------------------------------------------------------------------------------
-- Spiral-ramp tower
--------------------------------------------------------------------------------

local function buildTower(area: Instance, spots: { Build.Spot })
	local t = ctx(Build.model("Tower", area), -112, -18)
	local wood, dark = C.wood, C.woodDark
	-- Four flights of ramp wind round a 13 x 13 core: east lane north, north lane
	-- west, west lane south, south lane east, each rising 6 over 13.
	wedge(t, 9, 3, 0, 5, 6, 13, 180, wood, M.WoodPlanks)
	box(t, 9, 3, -9, 5, 6, 5, C.woodLight, M.WoodPlanks)
	box(t, 0, 3, -9, 13, 6, 5, wood, M.WoodPlanks)
	wedge(t, 0, 9, -9, 5, 6, 13, -90, wood, M.WoodPlanks)
	box(t, -9, 6, -9, 5, 12, 5, C.woodLight, M.WoodPlanks)
	box(t, -9, 6, 0, 5, 12, 13, wood, M.WoodPlanks)
	wedge(t, -9, 15, 0, 5, 6, 13, 0, wood, M.WoodPlanks)
	box(t, -9, 9, 9, 5, 18, 5, C.woodLight, M.WoodPlanks)
	box(t, 0, 9, 9, 13, 18, 5, wood, M.WoodPlanks)
	wedge(t, 0, 21, 9, 5, 6, 13, 90, wood, M.WoodPlanks)
	-- Painted bands round the chunky bases.
	for _, y in { 2.5, 8.5, 14.5 } do
		fine(box(t, 0, y, -11.55, 13, 0.7, 0.2, C.orange))
		fine(box(t, -11.55, y, 0, 0.2, 0.7, 13, C.orange))
	end

	-- Outer rails on every flight and landing.
	slopeRail(t, V(11.2, 0, 6.5), V(11.2, 6, -6.5), 4, dark)
	slopeRail(t, V(6.5, 6, -11.2), V(-6.5, 12, -11.2), 4, dark)
	slopeRail(t, V(-11.2, 12, -6.5), V(-11.2, 18, 6.5), 4, dark)
	slopeRail(t, V(-6.5, 18, 11.2), V(6.5, 24, 11.2), 4, dark)
	slopeRail(t, V(11.2, 6, -6.5), V(11.2, 6, -11.2), 1, dark)
	slopeRail(t, V(11.2, 6, -11.2), V(6.5, 6, -11.2), 1, dark)
	slopeRail(t, V(-6.5, 12, -11.2), V(-11.2, 12, -11.2), 1, dark)
	slopeRail(t, V(-11.2, 12, -11.2), V(-11.2, 12, -6.5), 1, dark)
	slopeRail(t, V(-11.2, 18, 6.5), V(-11.2, 18, 11.2), 1, dark)
	slopeRail(t, V(-11.2, 18, 11.2), V(-6.5, 18, 11.2), 1, dark)

	-- The core: four legs, cross beams and braces holding the top deck.
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			stand(t, sx * 5.8, 0, sz * 5.8, 1.2, 23.2, 1.2, dark, M.Wood)
		end
	end
	for _, y in { 6, 12, 18 } do
		for _, s in { -1, 1 } do
			box(t, 0, y, s * 5.8, 11.6, 0.6, 0.6, dark, M.Wood)
			box(t, s * 5.8, y, 0, 0.6, 0.6, 11.6, dark, M.Wood)
		end
		beam(t, V(-5.8, y - 6, 5.8), V(5.8, y, 5.8), 0.5, 0.5, dark, M.Wood)
		beam(t, V(5.8, y - 6, -5.8), V(5.8, y, 5.8), 0.5, 0.5, dark, M.Wood)
	end
	crate(t, -3.5, 0, 3.5, 3, 20, C.woodLight)
	crate(t, -3.4, 3, 3.6, 2, 50, C.wood)
	barrel(t, 3, 0, 3.5, C.blue)
	fine(box(t, 0, 22.6, 0, 0.25, 1.2, 0.25, C.black))
	glow(t, 0, 21.6, 0, 34, Color3.fromRGB(255, 220, 160))

	-- Top deck (the core plus the east strip where the last flight arrives), rails, flags.
	box(t, 0, 23.6, 0, 13, 0.8, 13, C.woodLight, M.WoodPlanks)
	box(t, 9, 23.6, 2.5, 5, 0.8, 18, C.woodLight, M.WoodPlanks)
	for _, z in { -4.5, 0, 4.5 } do
		fine(box(t, 0, 23.1, z, 13, 0.4, 0.5, dark, M.Wood))
	end
	for _, p in { { 11, -5.8 }, { 11, 11 } } do
		stand(t, p[1], 0, p[2], 1.1, 23.2, 1.1, dark, M.Wood)
	end
	fenceRun(t, -6.5, -6.5, 11.5, -6.5, 24, 3.4, C.white, M.WoodPlanks)
	fenceRun(t, 11.5, -6.5, 11.5, 11.5, 24, 3.4, C.white, M.WoodPlanks)
	fenceRun(t, 11.5, 11.5, 6.5, 11.5, 24, 3.4, C.white, M.WoodPlanks)
	fenceRun(t, -6.5, -6.5, -6.5, 6.5, 24, 3.4, C.white, M.WoodPlanks)
	fenceRun(t, -6.5, 6.5, 2, 6.5, 24, 3.4, C.white, M.WoodPlanks)
	stand(t, -5.5, 24, -5.5, 0.4, 10, 0.4, C.stoneDark)
	box(t, -3.2, 32.6, -5.5, 4.4, 2.4, 0.25, C.red, M.Fabric)
	wedge(t, 0.2, 32.6, -5.5, 0.25, 2.4, 2.4, -90, C.red, M.Fabric)
	stand(t, 10.4, 24, -5.8, 0.3, 7, 0.3, C.stoneDark)
	box(t, 11.9, 29.8, -5.8, 3, 1.8, 0.25, C.yellow, M.Fabric)
	-- A neon sign post and a bell on the top deck.
	stand(t, 8.5, 24, 9.5, 0.5, 4, 0.5, C.woodDark, M.Wood)
	box(t, 8.5, 28.6, 9.5, 2.4, 1.2, 0.4, C.orange)
	cylX(t, 8.5, 27.6, 9.5, 1.6, 0.9, C.yellow)

	-- Launch pad east of the tower throws players up onto the top deck.
	Build.launchPad(t.parent, Build.at(-94.5, 0, -12), 112)

	-- Epic target hovering east of the top deck, bobbing.
	addSpot(spots, "Epic", -95, 32, -20, -40, -20, nil, { kind = "bob", amount = 2, period = 3 })
end

--------------------------------------------------------------------------------
-- The wooden fort: long ramp, walled deck, turret
--------------------------------------------------------------------------------

local function buildFort(area: Instance, spots: { Build.Spot })
	local f = ctx(Build.model("WoodenFort", area), 0, 0)
	local wood, dark = C.wood, C.woodDark
	-- Ramp up from the yard (4 high), a landing, then a second ramp up to the deck (8).
	wedge(f, -94, 2, -43, 6, 4, 12, -90, wood, M.WoodPlanks)
	box(f, -102, 2, -43, 4, 4, 6, C.woodLight, M.WoodPlanks)
	box(f, -110, 2, -43, 12, 4, 6, wood, M.WoodPlanks)
	wedge(f, -110, 6, -43, 6, 4, 12, -90, wood, M.WoodPlanks)
	-- The big walled deck at 8, and a turret deck at 12 reached by a third ramp.
	box(f, -125, 4, -43, 18, 8, 18, wood, M.WoodPlanks)
	box(f, -129, 10, -48, 10, 4, 8, C.woodLight, M.WoodPlanks)
	wedge(f, -131, 10, -39, 6, 4, 10, 180, wood, M.WoodPlanks)
	-- Plank bands round the base, and rails along the ramps.
	for _, y in { 2.2, 5.6 } do
		fine(box(f, -125, y, -34, 18.4, 0.6, 0.3, dark, M.Wood))
		fine(box(f, -116, y, -43, 0.3, 0.6, 18.4, dark, M.Wood))
		fine(box(f, -134, y, -43, 0.3, 0.6, 18.4, dark, M.Wood))
	end
	for _, s in { -1, 1 } do
		slopeRail(f, V(-88, 0, -43 + s * 3.2), V(-100, 4, -43 + s * 3.2), 3, dark)
		slopeRail(f, V(-104, 4, -43 + s * 3.2), V(-116, 8, -43 + s * 3.2), 3, dark)
	end
	for _, s in { -1, 1 } do
		slopeRail(f, V(-131 + s * 2.8, 8, -34), V(-131 + s * 2.8, 12, -44), 3, dark)
	end
	-- Stacked wall panels with a gate gap where the ramp arrives and at the far ramp.
	planks(f, true, -124, -116, -51.6, 8)
	planks(f, false, -52, -47.6, -116.4, 8)
	planks(f, false, -38.4, -34, -116.4, 8)
	planks(f, true, -127.5, -116, -34.4, 8)
	for _, p in { { -124, -51.6 }, { -120, -51.6 }, { -116.4, -50 }, { -116.4, -36 }, { -122, -34.4 }, { -118, -34.4 } } do
		stand(f, p[1], 11.6, p[2], 0.8, 1.4, 0.8, dark, M.Wood)
	end
	for _, z in { -47, -39 } do
		stand(f, -116.4, 8, z, 1.2, 9, 1.2, dark, M.Wood)
	end
	box(f, -116.4, 17.2, -43, 1.4, 0.8, 9.2, dark, M.Wood)
	sign(f, -116.4, 15.6, -43, 0.3, 1.6, 6.8, { Enum.NormalId.Right }, "FORT NO. 1", SAFETY, C.red)
	-- Merlons round the turret, a flag pole.
	for k = 0, 1 do
		stand(f, -133 + k * 2.9, 12, -51.2, 1.6, 1.4, 1.6, C.woodLight, M.WoodPlanks)
		stand(f, -133 + k * 2.9, 12, -44.8, 1.6, 1.4, 1.6, C.woodLight, M.WoodPlanks)
	end
	stand(f, -133.2, 12, -48, 1.6, 1.4, 1.6, C.woodLight, M.WoodPlanks)
	stand(f, -130, 12, -48, 0.4, 9, 0.4, C.stoneDark)
	box(f, -132, 19.4, -48, 3.4, 2.2, 0.25, C.blue, M.Fabric)
	-- Deck furniture: a long table with benches, barrels, crates, banners.
	box(f, -120, 9.3, -48, 0.4, 0.4, 0.4, dark)
	box(f, -121, 9.4, -48.5, 5, 0.4, 2, C.woodLight, M.WoodPlanks)
	for _, z in { -50.4, -46.6 } do
		box(f, -121, 9.0, z, 5, 0.4, 0.9, wood, M.WoodPlanks)
	end
	for _, x in { -123, -119 } do
		stand(f, x, 8, -48.5, 0.5, 1.4, 1.4, dark, M.Wood)
	end
	barrel(f, -118, 8, -50.4, C.red)
	barrel(f, -118, 8, -47, C.teal)
	crate(f, -123.2, 8, -46.2, 2.4, 15, C.woodLight)
	for _, x in { -122, -118 } do
		box(f, x, 11.4, -51.1, 2.2, 3.6, 0.2, if x < -120 then C.red else C.teal, M.Fabric)
	end
	glow(f, -120.5, 12.4, -45.4, 28, Color3.fromRGB(255, 214, 150))
	stand(f, -120.5, 8, -45.4, 0.3, 4.4, 0.3, dark, M.Wood)

	-- Target: a Common on top of the turret, looking out over the yard.
	addSpot(spots, "Common", -126, 16.5, -48, -60, -48, true, nil)
end

--------------------------------------------------------------------------------
-- Shipping containers
--------------------------------------------------------------------------------

-- A standard container: corrugated body, darker frame, doors at both ends.
-- Length 14 along local x, width 6, height 6. `y0` is its floor height.
local function container(c: Ctx, x: number, y0: number, z: number, yaw: number, color: Color3)
	local k = sub(c, x, y0 + 3, z, yaw)
	box(k, 0, 0, 0, 14, 6, 6, color, M.Metal)
	local frame = shade(color, 0.6)
	for _, sz in { -1, 1 } do
		box(k, 0, 3, sz * 3, 14.2, 0.4, 0.4, frame)
		box(k, 0, -3, sz * 3, 14.2, 0.4, 0.4, frame)
	end
	for _, sx in { -1, 1 } do
		box(k, sx * 7, 0, 0, 0.3, 6.2, 6.2, frame)
		for _, dz in { -0.6, 0.6 } do
			fine(cyl(k, sx * 7.35, 0, dz, 4.6, 0.3, C.stoneDark))
		end
	end
end

-- The big open container you can walk into: 16 long, 9 wide, 9.2 tall inside.
local function openContainer(c: Ctx, x: number, z: number, yaw: number, color: Color3)
	local k = sub(c, x, 0, z, yaw)
	local frame = shade(color, 0.6)
	box(k, 0, 0.2, 0, 16, 0.4, 9, C.woodDark, M.WoodPlanks)
	box(k, 0, 9.9, 0, 16, 0.5, 9.4, color, M.Metal)
	box(k, -7.8, 5, 0, 0.4, 9.2, 9, color, M.Metal)
	for _, s in { -1, 1 } do
		box(k, 0, 5, s * 4.5, 16, 9.2, 0.4, color, M.Metal)
		box(k, 0, 10.2, s * 4.6, 16.2, 0.4, 0.5, frame)
		box(k, 8.1, 5, s * 4.6, 0.5, 10.4, 0.5, frame)
		box(k, -8.1, 5, s * 4.6, 0.5, 10.4, 0.5, frame)
		-- Door leaf swung open against the outside.
		box(k, 10, 5, s * 4.9, 4.2, 9.2, 0.3, shade(color, 0.85), M.Metal)
		fine(box(k, 10, 5, s * 5.1, 0.3, 9.2, 0.3, C.stoneDark))
	end
	-- Inside: shelving, crates, a table with a lantern.
	for _, y in { 2.2, 4.6, 7 } do
		box(k, -6.8, y, -2.1, 2.4, 0.3, 4.2, C.woodLight, M.WoodPlanks)
	end
	for _, p in { { 2.2, 0.8 }, { 4.6, 2.2 }, { 7, 1.4 } } do
		crate(k, -6.8, p[1] + 0.15, -4.6 + p[2], 1.6, 10, C.wood)
	end
	for _, cz in { -1.2, 2.4 } do
		crate(k, -5.4, 0.4, cz, 2, 0, C.woodLight)
	end
	box(k, 2.5, 2.4, 0.6, 3.6, 0.3, 2.2, C.woodLight, M.WoodPlanks)
	for _, p in { { 1, -0.4 }, { 4, -0.4 }, { 1, 1.6 }, { 4, 1.6 } } do
		stand(k, 2.5 + (p[1] - 2.5), 0.4, 0.6 + p[2] - 0.2, 0.3, 2, 0.3, C.woodDark, M.Wood)
	end
	cyl(k, 3.2, 2.9, 0.6, 0.8, 0.9, C.yellow)
	barrel(k, 6, 0.4, 3, C.red)
	barrel(k, 3.4, 0.4, -3.2, C.blue)
	glow(k, 0, 8.6, 0, 34, Color3.fromRGB(255, 226, 170))
	fine(box(k, 0, 9.5, 0, 0.25, 1.6, 0.25, C.black))
	sign(k, 4, 7.4, -4.2, 4, 1.6, 0.2, { Enum.NormalId.Back }, "TOOL STORE", SAFETY, C.black)
end

local function buildContainers(area: Instance, spots: { Build.Spot })
	local m = Build.model("Containers", area)
	local g = ctx(m, 0, 0)
	-- Row of two, with a staggered third on top, one more behind.
	container(g, -79, 0, -43.5, 0, C.red)
	container(g, -65, 0, -43.5, 0, C.blue)
	container(g, -72, 6, -43.5, 0, C.orange)
	container(g, -79, 0, -51, 0, C.teal)
	container(g, -63, 0, -51, 0, C.lime)
	-- Crate steps up to the first tier.
	crate(g, -56.5, 0, -40.5, 3, 0, C.woodLight)
	crate(g, -56.5, 0, -43.5, 3, 0, C.wood)
	crate(g, -56.5, 3, -43.5, 3, 0, C.woodLight)
	-- The open container, mouth facing the boardwalk.
	openContainer(g, -70, -26, -90, C.yellow)
	-- Mixer, bags and a wheelbarrow by the stack.
	barrel(g, -57.5, 0, -33, C.orange)
	local mix = sub(g, -82, 0, -34)
	for _, s in { -1, 1 } do
		cyl(mix, s * 1.4, 1.4, 0, 2.8, 0.4, C.stoneDark)
		cylX(mix, s * 1.4, 0.7, 0.8, 0.5, 1.4, C.black)
	end
	Build.cylinder(m, mix.origin * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.rad(28)), 4, 3, C.orange)
	Build.cylinder(
		m,
		mix.origin * CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.rad(28)) * CFrame.new(0, 2.1, 0),
		0.5,
		2,
		C.stoneDark
	)
	for k = 0, 2 do
		box(g, -86 + k * 1.6, 0.5, -34, 1.5, 1, 2.2, C.cream, M.Fabric)
	end

	-- Targets: a Common on the yard in front of the stack, and a Rare sliding high
	-- above and behind it.
	addSpot(spots, "Common", -90, 4.7, -30, -90, 0, true, nil)
	addSpot(spots, "Rare", -72, 14.5, -52.5, -72, 0, nil, { kind = "slide", amount = 5, period = 4.5 })
end

--------------------------------------------------------------------------------
-- Scaffolding, run-and-jump ramp, office
--------------------------------------------------------------------------------

local function buildScaffold(area: Instance, spots: { Build.Spot })
	local s = ctx(Build.model("Scaffold", area), -106, 28)
	local pole = C.stoneDark
	for _, x in { -5.5, 0, 5.5 } do
		for _, z in { -7.5, -2.5, 2.5, 7.5 } do
			stand(s, x, 0, z, 0.6, 19.4, 0.6, pole, M.Metal)
		end
	end
	for _, y in { 7.5, 15.5 } do
		for _, z in { -7.5, -2.5, 2.5, 7.5 } do
			box(s, 0, y, z, 11.8, 0.5, 0.5, pole, M.Metal)
		end
		for _, x in { -5.5, 0, 5.5 } do
			box(s, x, y, 0, 0.5, 0.5, 15.8, pole, M.Metal)
		end
	end
	box(s, 0, 7.8, 0, 12, 0.4, 16.4, C.woodLight, M.WoodPlanks)
	box(s, 0, 15.8, 0, 12, 0.4, 16.4, C.woodLight, M.WoodPlanks)
	for _, y in { 7.9, 15.9 } do
		for _, z in { -5, 0, 5 } do
			fine(box(s, 0, y + 0.05, z, 12.1, 0.3, 0.25, C.woodDark, M.WoodPlanks))
		end
	end
	for _, z in { -7.5, 7.5 } do
		beam(s, V(-5.5, 0, z), V(0, 8, z), 0.35, 0.35, pole, M.Metal)
		beam(s, V(5.5, 8, z), V(0, 16, z), 0.35, 0.35, pole, M.Metal)
	end
	for _, x in { -5.5, 5.5 } do
		beam(s, V(x, 0, -7.5), V(x, 8, 7.5), 0.35, 0.35, pole, M.Metal)
		beam(s, V(x, 8, 7.5), V(x, 16, -7.5), 0.35, 0.35, pole, M.Metal)
	end
	-- Rails: gaps at the ladders, and an open edge on the east side at the jump spot.
	fenceRun(s, -6, -8, -6, 8, 16, 3.4, SAFETY, M.Metal)
	fenceRun(s, -6, 8, 6, 8, 16, 3.4, SAFETY, M.Metal)
	fenceRun(s, 6, 8, 6, -8, 16, 3.4, SAFETY, M.Metal)
	fenceRun(s, 6, -8, 0, -8, 16, 3.4, SAFETY, M.Metal)
	fenceRun(s, -4, -8, -6, -8, 16, 3.4, SAFETY, M.Metal)
	fenceRun(s, -6, -8, -6, 8, 8, 3.4, SAFETY, M.Metal)
	fenceRun(s, -6, 8, 0, 8, 8, 3.4, SAFETY, M.Metal)
	fenceRun(s, 4, 8, 6, 8, 8, 3.4, SAFETY, M.Metal)
	fenceRun(s, 6, 8, 6, 4.5, 8, 3.4, SAFETY, M.Metal)
	fenceRun(s, 6, -4.5, 6, -8, 8, 3.4, SAFETY, M.Metal)
	fenceRun(s, 6, -8, 0, -8, 8, 3.4, SAFETY, M.Metal)
	fenceRun(s, -4, -8, -6, -8, 8, 3.4, SAFETY, M.Metal)
	-- Ladders (trusses) up the south and north faces.
	truss(s, 2, 4.9, 9.2, 9.8, C.orange)
	truss(s, -2, 8.9, -9.2, 17.8, C.orange)
	-- Hoist bucket, cable and sacks on the lower deck.
	box(s, -3.6, 8.9, 5, 1.8, 1.8, 1.8, C.woodDark, M.WoodPlanks)
	for k = 0, 2 do
		box(s, 3.4, 8.4 + k * 0.7, -5.4 + k * 1.1, 2, 0.7, 1.3, C.cream, M.Fabric)
	end
	-- Banner board on the upper deck.
	sign(s, -1.8, 17.6, 7.7, 5, 1.8, 0.3, { Enum.NormalId.Back, Enum.NormalId.Front }, "HARD HATS ON", SAFETY, C.black)

	-- Targets: a Common on the upper deck, facing the yard.
	addSpot(spots, "Common", -109, 20.5, 28, -60, 28, true, nil)
end

local function buildRunRamp(area: Instance, spots: { Build.Spot })
	local r = ctx(Build.model("RunRamp", area), 0, 0)
	local wood, dark = C.wood, C.woodDark
	-- Long ramp rising west from the boardwalk side to an 8-high lip.
	wedge(r, -74, 4, 28, 7, 8, 28, -90, wood, M.WoodPlanks)
	box(r, -91, 4, 28, 6, 8, 7, C.woodLight, M.WoodPlanks)
	fine(box(r, -92.5, 8.4, 28, 0.5, 0.8, 7, SAFETY, M.Metal))
	-- Chevrons painted on the ramp surface.
	local along = V(-28, 8, 0).Unit
	local normal = V(8, 28, 0).Unit
	for k = 0, 4 do
		local x = -64 - k * 5
		local at = V(x, (-60 - x) * 8 / 28, 28) + normal * 0.16
		local mark = Build.block(r.parent, CFrame.lookAt(at, at + along), V(6, 0.3, 1.2), SAFETY)
		mark.CanCollide = false
		mark.CastShadow = false
	end
	-- Side curbs, posts and a sign at the lip.
	for _, s in { -1, 1 } do
		slopeRail(r, V(-62, 0.57, 28 + s * 3.6), V(-88, 8, 28 + s * 3.6), 5, dark)
	end
	stand(r, -89.6, 8, 24.8, 0.4, 3.4, 0.4, dark, M.Wood)
	sign(r, -89.6, 11.6, 24.8, 0.3, 1.6, 4.2, { Enum.NormalId.Right }, "MIND THE GAP", SAFETY, C.black)

	-- Rare target sliding over the gap, facing the ramp.
	addSpot(spots, "Rare", -97, 15.5, 28, -40, 28, nil, { kind = "slide", amount = 5, period = 4 })
end

local function buildOffice(area: Instance)
	local c = ctx(Build.model("SiteOffice", area), -72, 17, 180)
	for _, s in { -1, 1 } do
		box(c, 0, 0.25, s * 1.8, 12.4, 0.5, 0.6, C.stoneDark, M.Metal)
	end
	box(c, 0, 2.7, 0, 12, 4.4, 5.4, C.white, M.SmoothPlastic)
	box(c, 0, 1.5, 0, 12.2, 0.9, 5.6, C.blue)
	box(c, 0, 5.1, 0, 12.8, 0.4, 6.2, C.stoneDark)
	-- Rooftop air conditioner and a vent pipe.
	box(c, 3.5, 6.0, 0.4, 2.4, 1.4, 1.8, C.stone)
	cyl(c, 3.5, 6.75, 0.4, 0.2, 1.4, C.black)
	stand(c, -4, 5.3, -1, 0.5, 1.6, 0.5, C.stoneDark)
	-- Windows and door on the boardwalk side.
	for _, x in { -3.8, 3.8 } do
		window(sub(c, x, 3.2, 2.7, 0), 2.4, 1.8, C.white)
	end
	for _, s in { -1, 1 } do
		window(sub(c, s * 6, 3.2, 0, s * 90), 1.8, 1.8, C.white)
	end
	box(c, 0, 2.5, 2.8, 2.2, 3.8, 0.3, C.white)
	box(c, 0, 2.4, 2.95, 1.8, 3.4, 0.3, C.orange, M.WoodPlanks)
	ball(c, 0.6, 2.2, 3.2, 0.4, C.yellow)
	box(c, 0, 0.35, 3.8, 3.4, 0.7, 1.8, C.woodLight, M.WoodPlanks)
	glow(c, 0, 4.7, 3.4, 20, Color3.fromRGB(255, 240, 200))
	sign(c, 0, 4.4, 2.9, 4.6, 0.7, 0.2, { Enum.NormalId.Back }, "SITE OFFICE", C.blue, C.white)
	-- A bench, a picnic table and a flag.
	box(c, -7.6, 1.5, 5, 0.6, 0.3, 3.2, C.woodDark, M.Wood)
	box(c, 7.5, 1.6, 4, 2.2, 0.3, 4, C.woodLight, M.WoodPlanks)
	for _, z in { 1.6, 6.4 } do
		box(c, 7.5, 1.0, z, 1.0, 0.3, 4, C.wood, M.WoodPlanks)
	end
	for _, z in { 2.4, 5.6 } do
		stand(c, 7.5, 0, z, 2, 1.5, 0.3, C.woodDark, M.Wood)
	end
	stand(c, -6.4, 0, -3.5, 0.3, 8, 0.3, C.stoneDark)
	box(c, -5.2, 7.4, -3.5, 2.4, 1.4, 0.2, C.yellow, M.Fabric)
end

--------------------------------------------------------------------------------
-- Crane
--------------------------------------------------------------------------------

local function buildCrane(area: Instance, spots: { Build.Spot })
	local k = ctx(Build.model("Crane", area), -124, 44)
	local y = C.yellow
	box(k, 0, 1, 0, 8, 2, 8, CONCRETE, M.Concrete)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			stand(k, sx * 1.5, 2, sz * 1.5, 0.5, 32.5, 0.5, y)
		end
	end
	local levels = { 2, 8, 14, 20, 26, 32.2 }
	for i, h in levels do
		if i > 1 then
			for _, s in { -1, 1 } do
				box(k, 0, h, s * 1.5, 3.5, 0.4, 0.4, y)
				box(k, s * 1.5, h, 0, 0.4, 0.4, 3.5, y)
			end
		end
		if i < #levels then
			local h2 = levels[i + 1]
			beam(k, V(-1.5, h, 1.5), V(1.5, h2, 1.5), 0.3, 0.3, y)
			beam(k, V(1.5, h, -1.5), V(-1.5, h2, -1.5), 0.3, 0.3, y)
			beam(k, V(1.5, h, 1.5), V(1.5, h2, -1.5), 0.3, 0.3, y)
			beam(k, V(-1.5, h, -1.5), V(-1.5, h2, 1.5), 0.3, 0.3, y)
		end
	end
	-- Slewing platform, cab, counterweights.
	box(k, 0, 34.8, 0, 4, 0.6, 4, y)
	box(k, 0.4, 36.4, 2.6, 2.4, 2.4, 2.4, y)
	box(k, 0.4, 36.6, 3.85, 1.6, 1.2, 0.2, C.glass)
	box(k, -0.85, 36.4, 2.6, 0.2, 1.4, 1.6, C.glass)
	for _, sz in { -1, 1 } do
		beam(k, V(-9, 35.2, sz * 0.9), V(32, 35.2, sz * 0.9), 0.5, 0.5, y)
	end
	beam(k, V(-9, 36.9, 0), V(32, 36.9, 0), 0.5, 0.5, y)
	local x = -9
	while x < 31 do
		local nx = math.min(x + 3, 32)
		for _, sz in { -1, 1 } do
			if (math.floor(x) % 2 == 0) == (sz > 0) then
				beam(k, V(x, 35.2, sz * 0.9), V(nx, 36.9, 0), 0.3, 0.3, y)
			else
				beam(k, V(x, 36.9, 0), V(nx, 35.2, sz * 0.9), 0.3, 0.3, y)
			end
		end
		x = nx
	end
	box(k, -8, 36.6, 0, 2.4, 1.6, 2.4, C.stoneDark, M.Concrete)
	box(k, -5.4, 36.6, 0, 2.4, 1.6, 2.4, C.stone, M.Concrete)
	-- Trolley, hook line, a hanging crate.
	box(k, 20, 34.4, 0, 2.2, 0.8, 2.4, C.orange)
	cyl(k, 20, 29.2, 0, 9.6, 0.3, C.black)
	box(k, 20, 24, 0, 1.4, 1.2, 1.4, C.red)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			beam(k, V(20, 23.6, 0), V(20 + sx * 1.5, 22.6, sz * 1.5), 0.2, 0.2, C.black)
		end
	end
	crate(k, 20, 18.8, 0, 3.8, 0, C.woodLight)
	-- Warning light and a boom flag.
	ball(k, 32, 36.9, 0, 0.9, C.red, M.Neon)
	stand(k, -9, 35.5, 0, 0.2, 2, 0.2, C.stoneDark)

	-- Epic target past the tip of the jib, bobbing.
	addSpot(spots, "Epic", -87.5, 31, 44, -40, 44, nil, { kind = "bob", amount = 2, period = 3.5 })
end

--------------------------------------------------------------------------------
-- Props: cones, barriers, spools, lumber, crates
--------------------------------------------------------------------------------

local function cone(c: Ctx, x: number, z: number)
	cyl(c, x, 0.45, z, 0.9, 1.7, CONE_ORANGE)
	cyl(c, x, 1.35, z, 0.9, 1.25, C.white)
	cyl(c, x, 2.2, z, 0.8, 0.8, CONE_ORANGE)
end

local function barrier(c: Ctx, x: number, z: number, yaw: number)
	local b = sub(c, x, 0, z, yaw)
	for _, s in { -1, 1 } do
		stand(b, s * 2.3, 0, 0, 0.4, 2.8, 1.8, C.stoneDark, M.Metal)
	end
	box(b, 0, 2.4, 0, 5.8, 1.1, 0.3, SAFETY)
	for k = -2, 2 do
		local stripe = Build.block(
			b.parent,
			b.origin * CFrame.new(k * 1.05, 2.4, 0.18) * CFrame.Angles(0, 0, math.rad(35)),
			V(0.45, 1.15, 0.2),
			C.black
		)
		stripe.CastShadow = false
	end
end

local function spool(c: Ctx, x: number, z: number, yaw: number, wire: Color3)
	local s = sub(c, x, 2.6, z, yaw)
	for _, sz in { -1, 1 } do
		cylZ(s, 0, 0, sz * 1.5, 0.5, 5.2, C.woodLight, M.WoodPlanks)
	end
	cylZ(s, 0, 0, 0, 2.6, 2.4, C.woodDark, M.Wood)
	cylZ(s, 0, 0, 0, 2.6, 4.1, wire)
end

local function lumber(c: Ctx, x: number, z: number, yaw: number)
	local l = sub(c, x, 0, z, yaw)
	for _, sx in { -2.4, 2.4 } do
		stand(l, sx, 0, 0, 0.8, 0.6, 3.4, C.stoneDark)
	end
	for layer = 0, 3 do
		local wide = layer % 2 == 0
		if wide then
			box(l, 0, 0.9 + layer * 0.85, 0, 7.4, 0.8, 3.4, if layer == 2 then C.woodLight else C.wood, M.WoodPlanks)
		else
			box(l, 0, 0.9 + layer * 0.85, 0, 7.4, 0.8, 3.0, C.wood, M.WoodPlanks)
		end
	end
end

local function toilet(c: Ctx, x: number, z: number, yaw: number)
	local t = sub(c, x, 0, z, yaw)
	box(t, 0, 3.1, 0, 3.2, 6.2, 3.2, C.blue)
	box(t, 0, 6.3, 0, 3.6, 0.4, 3.6, C.white)
	box(t, 0, 2.9, 1.65, 2.2, 4.6, 0.2, C.teal)
	fine(box(t, 0.6, 2.9, 1.8, 0.2, 0.8, 0.2, C.white))
end

local function buildProps(area: Instance, spots: { Build.Spot })
	local p = ctx(Build.model("Props", area), 0, 0)
	-- Cones along the boardwalk and round the jump ramp.
	for _, z in { -8, 8 } do
		for k = 0, 1 do
			cone(p, -68 - k * 12, z)
		end
	end
	for k = 0, 2 do
		cone(p, -57.5, 23 + k * 3.2)
	end
	for _, q in { { -97, 22 }, { -95, 24.5 }, { -97, 34 }, { -95, 31.8 } } do
		cone(p, q[1], q[2])
	end
	-- Warning barriers.
	barrier(p, -59, -15, 0)
	barrier(p, -61, 15.5, 0)
	barrier(p, -92, 18, 90)
	barrier(p, -92, 38, 90)
	barrier(p, -80, -16, 0)
	barrier(p, -86, 16, 0)
	-- Cable spools lying about, lumber piles, a portable toilet.
	spool(p, -80, 42, 20, C.orange)
	spool(p, -86, 46, -30, C.black)
	spool(p, -74, 47, 70, C.orange)
	spool(p, -92, 47, 10, C.black)
	lumber(p, -96, 6.8, 0)
	lumber(p, -64, 40, 10)
	toilet(p, -58, 21, 0)
	-- Loose crate stacks and barrels.
	crate(p, -100, 0, 14, 2.6, 20, C.wood)
	crate(p, -100, 2.6, 14.4, 2.2, 40, C.woodLight)
	crate(p, -96.8, 0, 15, 2, -20, C.woodLight)
	crate(p, -128, 0, 12, 3, 5, C.woodLight)
	crate(p, -128.4, 3, 12.5, 2.2, 30, C.wood)
	crate(p, -125, 0, 14.5, 2.4, -10, C.wood)
	crate(p, -62, 0, 36, 2.4, 15, C.woodLight)
	crate(p, -59.6, 0, 37.6, 2, 45, C.wood)
	barrel(p, -60, 0, -24, C.red)
	barrel(p, -62.4, 0, -22, C.blue)
	barrel(p, -112, 0, 6, C.orange)
	barrel(p, -114.6, 0, 7.4, C.teal)
	-- Dirt heaps from the digging, and a sand pile.
	for _, q in { { -128, 24, 6 }, { -116, 48, 5 }, { -82, -12, 4 } } do
		ball(p, q[1] + 0, q[3] * 0.18, q[2], q[3], C.woodDark, M.Slate)
	end
	wedge(p, -124, 0.9, 6, 7, 1.8, 5, 90, GRAVEL, M.Pebble)
	-- Concrete pipes stacked by the tower.
	for _, q in { { -122, 36 }, { -122, 31 } } do
		cylZ(p, q[1], 1.4, q[2], 4.4, 2.8, CONCRETE, M.Concrete)
	end
	cylZ(p, -122, 4.0, 33.5, 4.4, 2.8, CONCRETE, M.Concrete)

	-- Targets: a Common on the south side by the office, one out by the pipes,
	-- one on the yard by the crane base.
	addSpot(spots, "Common", -88, 4.5, 12, -88, 0, true, nil)
	addSpot(spots, "Common", -121, 4.5, 15, -60, 15, true, nil)
end

function Fort.build(parent: Instance): { Build.Spot }
	local area = Build.model("Fort", parent)
	local spots: { Build.Spot } = {}
	buildGround(area)
	buildTower(area, spots)
	buildFort(area, spots)
	buildContainers(area, spots)
	buildScaffold(area, spots)
	buildRunRamp(area, spots)
	buildOffice(area)
	buildCrane(area, spots)
	buildProps(area, spots)
	return spots
end

return Fort
