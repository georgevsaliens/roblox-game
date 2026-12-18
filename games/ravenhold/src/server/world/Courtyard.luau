--!strict
-- Life inside the walls: cobbled paths with worn dirt edges between the gate,
-- the keep, the wall stairs and the buildings; the timber-framed barracks; the
-- smithy with its forge, anvil and quench trough; lean-to sheds against the
-- curtain wall (CourtyardSheds); a small market; a training yard; lanterns on
-- posts; torches and banners on the inner faces of the walls; and the clutter
-- of a castle on the eve of a siege. Clutter spots come from
-- WorldPlan.COURTYARD_PROPS (proved clear of the gameplay zones by its spec);
-- the few extra spots here were checked against WorldPlan.courtyardClear and
-- the ladder corridors in the same way. The clusters of daily life at the
-- wall feet and round the parade ground (CourtyardLife), the extra market
-- booths (CourtyardMarket) and the flat ground detail (CourtyardGround) stand
-- in the boxes listed in CourtyardPlan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local CourtyardGround = require(script.Parent.CourtyardGround)
local Life = require(script.Parent.CourtyardLife)
local Market = require(script.Parent.CourtyardMarket)
local Kit = require(script.Parent.PropsKit)
local Props = require(script.Parent.Props)
local Sheds = require(script.Parent.CourtyardSheds)

local Courtyard = {}

local T = Kit.tint
local v = Kit.v
local vary = Build.vary

-- Extra courtyard spots: kind, x, z, yaw in degrees.
local EXTRA_PROPS: { { kind: string, x: number, z: number, yaw: number } } = {
	-- The market, west of the sally port path.
	{ kind = "stall", x = -46, z = -14, yaw = -90 },
	{ kind = "stall", x = -46, z = -25, yaw = -90 },
	{ kind = "stall", x = -34, z = -7, yaw = 0 },
	{ kind = "sacks", x = -50, z = -19.5, yaw = 30 },
	{ kind = "barrels", x = -40, z = -5, yaw = 0 },
	-- The training yard.
	{ kind = "weaponRack", x = 24, z = 15, yaw = 0 },
	{ kind = "hayStack", x = 41.5, z = 12, yaw = 90 }, -- the butts' backstop
	-- Lanterns beside the paths, each hanging out over its path.
	{ kind = "lanternPost", x = -12, z = -24, yaw = 270 },
	{ kind = "lanternPost", x = 12, z = -20, yaw = 90 },
	{ kind = "lanternPost", x = -15, z = 17, yaw = 0 },
	{ kind = "lanternPost", x = 15, z = 17, yaw = 0 },
	{ kind = "lanternPost", x = -30, z = 34, yaw = 270 },
	{ kind = "lanternPost", x = 26, z = 46, yaw = 270 },
	{ kind = "lanternPost", x = -38, z = -23, yaw = 180 },
}

-- Paths, each from a to b (x, z) and so wide. All the cobbles are below the
-- plaza flagstones (top 0.24) and the keep's carpet and step (top 0.3). The
-- paths past the keep keep clear of its corner buttresses (x = +-23.5 from
-- z = 29.5) and its battered foot.
local PATHS: { { a: Vector2, b: Vector2, width: number } } = {
	{ a = Vector2.new(0, -43.5), b = Vector2.new(0, 13), width = 10 }, -- gate to the dais
	{ a = Vector2.new(0, 4), b = Vector2.new(-34, -37), width = 7 }, -- to the sally port
	{ a = Vector2.new(-34, -37), b = Vector2.new(-34, -43.6), width = 6 }, -- into the sally port
	{ a = Vector2.new(0, 4), b = Vector2.new(-40, -41), width = 6 }, -- to the west stairs
	{ a = Vector2.new(0, 4), b = Vector2.new(40, -41), width = 6 }, -- to the east stairs
	{ a = Vector2.new(-14, 27.6), b = Vector2.new(-26, 27.6), width = 4 }, -- west past the keep
	{ a = Vector2.new(-26, 27.6), b = Vector2.new(-41.5, 31), width = 5 }, -- to the barracks door
	{ a = Vector2.new(-25.6, 29), b = Vector2.new(-26, 53), width = 3.6 }, -- to the bakehouse
	{ a = Vector2.new(24, -23), b = Vector2.new(42, -24.5), width = 5 }, -- to the smithy
	{ a = Vector2.new(14, 27.4), b = Vector2.new(26.5, 27.4), width = 4 }, -- east past the keep
	{ a = Vector2.new(26.5, 27.4), b = Vector2.new(31, 50), width = 5 }, -- north to the stables
	{ a = Vector2.new(31, 50), b = Vector2.new(44, 53.5), width = 5 }, -- to the stables front
	{ a = Vector2.new(-17, -16), b = Vector2.new(-42, -19), width = 6 }, -- the market lane
}

-- Trodden dirt: min x, min z, max x, max z.
local DIRT: { { number } } = {
	{ 16, -8, 40, 16 }, -- the training yard
	{ 37, 47, 59, 55.5 }, -- in front of the stables
	{ 40, -31, 43, -9 }, -- in front of the smithy
	{ -52, -28, -40, -4 }, -- the market
	{ -62, 46, -36, 55 }, -- the bakehouse yard
	{ -61, 5, -50, 14 }, -- by the west hay
}

-- A slab of ground from below the terrain up to `top`.
local function groundStrip(
	model: Model,
	a: Vector3,
	b: Vector3,
	width: number,
	top: number,
	color: Color3,
	surface: string,
	name: string
)
	local height = top + 0.5
	local mid = (a + b) / 2
	local cf = CFrame.lookAt(Vector3.new(mid.X, top - height / 2, mid.Z), Vector3.new(b.X, top - height / 2, b.Z))
	Kit.block(model, cf, v(width, height, (b - a).Magnitude), color, surface, name, true)
end

-- One path in short, slightly uneven lengths so it doesn't read as a strip.
local function path(model: Model, from: Vector2, to: Vector2, width: number, index: number)
	local a, b = v(from.X, 0, from.Y), v(to.X, 0, to.Y)
	local along = (b - a).Unit
	local side = along:Cross(Vector3.yAxis)
	local length = (b - a).Magnitude
	local pieces = math.max(1, math.ceil(length / 11))
	local step = length / pieces
	for i = 0, pieces - 1 do
		local s0 = math.max(0, i * step - 0.6)
		local s1 = math.min(length, (i + 1) * step + 0.6)
		local shift = side * Build.random:NextNumber(-0.3, 0.3)
		local p0, p1 = a + along * s0 + shift, a + along * s1 + shift
		local wiggle = Build.random:NextNumber(-0.5, 0.5)
		local lift = (i % 2) * 0.002
		groundStrip(
			model,
			p0,
			p1,
			width + 2.4 + wiggle,
			0.06 + index * 0.003 + lift,
			vary(T.dirt, 0.05),
			"dirt",
			"PathEdge"
		)
		groundStrip(
			model,
			p0,
			p1,
			width + wiggle,
			0.12 + index * 0.008 + lift,
			vary(T.cobbles, 0.04),
			"cobbles",
			"Path"
		)
	end
end

local function paving(map: Folder)
	local model = Build.model("Paving", map)
	for i, p in PATHS do
		path(model, p.a, p.b, p.width, i - 1)
	end
	-- Flagstones before the keep, under the dais.
	for i, z in { 13, 21.5 } do
		local cf = CFrame.new(0, 0.24 - 0.37 + (i - 1) * 0.002, z + 4.25)
		Kit.block(model, cf, v(26, 0.74, 8.7), vary(T.flagstone, 0.03), "flagstone", "Plaza", true)
	end
	for i, d in DIRT do
		local cf = CFrame.new((d[1] + d[3]) / 2, 0.04 + i * 0.003 - 0.27, (d[2] + d[4]) / 2)
			* CFrame.Angles(0, Build.random:NextNumber(-0.03, 0.03), 0)
		Kit.block(model, cf, v(d[3] - d[1], 0.54, d[4] - d[2]), vary(T.dirt, 0.05), "dirt", "Dirt", true)
	end
end

---------------------------------------------------------------------------

local function box(
	model: Instance,
	a: Vector3,
	b: Vector3,
	color: Color3,
	surface: string,
	name: string?,
	decor: boolean?
): Part
	return Kit.block(model, CFrame.new((a + b) / 2), b - a, color, surface, name, decor)
end

local function timber(model: Model, a: Vector3, b: Vector3)
	Kit.rod(model, a, b, 0.5, vary(T.darkBeam, 0.06), "beam")
end

-- A pitched slate roof: two slabs meeting at a ridge along Z, and a ridge cap.
local function roof(
	model: Model,
	ridgeX: number,
	ridgeY: number,
	eaveY: number,
	halfSpan: number,
	z0: number,
	z1: number
)
	local zMid = (z0 + z1) / 2
	local ridge = v(ridgeX, ridgeY, zMid)
	for _, side in { -1, 1 } do
		local eave = v(ridgeX + side * halfSpan, eaveY, zMid)
		Kit.slab(model, eave, ridge, Vector3.zAxis, z1 - z0, 0.6, vary(T.slate, 0.04), "slateRoof", "Roof")
	end
	Kit.block(
		model,
		CFrame.new(ridgeX, ridgeY + 0.25, zMid) * CFrame.Angles(0, 0, math.pi / 4),
		v(0.9, 0.9, z1 - z0 + 0.2),
		vary(T.slate, 0.04),
		"slateRoof",
		"RidgeCap",
		true
	)
end

-- A window on a wall facing +X: a pane, a timber frame and open shutters.
local function sideWindow(model: Model, x: number, y: number, z: number, lit: boolean)
	local pane = Kit.block(model, CFrame.new(x + 0.1, y, z), v(0.2, 2.2, 1.6), T.soot, "rock", "Window", true)
	Kit.pane(pane, lit)
	for _, dy in { -1.2, 1.2 } do
		timber(model, v(x + 0.2, y + dy, z - 1), v(x + 0.2, y + dy, z + 1))
	end
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			CFrame.new(x + 0.2, y, z + side * 1.2),
			v(0.12, 2.2, 0.7),
			vary(Kit.dyes[3], 0.06),
			"planks",
			"Shutter",
			true
		)
	end
end

-- A window box of flowers and herbs on brackets, under a window in a wall
-- whose outer face is at x (facing +X); its top is at y + 0.5.
local FLOWERS = { Build.rgb(150, 52, 48), Build.rgb(196, 170, 84), Build.rgb(206, 196, 176) }

local function windowBox(model: Model, x: number, y: number, z: number)
	Kit.block(model, CFrame.new(x + 0.45, y + 0.25, z), v(0.9, 0.5, 1.9), vary(T.planks, 0.06), "planks", "WindowBox")
	Kit.block(model, CFrame.new(x + 0.45, y + 0.48, z), v(0.75, 0.06, 1.75), vary(CK.mud, 0.06), "dirt", "Soil")
	for i, dz in { -0.65, -0.2, 0.25, 0.65 } do
		local at = v(x + 0.45, y + 0.6, z + dz)
		local size = CK.between(0.45, 0.6)
		CK.plant(model, at, size)
		if i % 2 == 1 then
			Kit.ball(
				model,
				CFrame.new(at + v(0, size * 0.4, 0)),
				0.22,
				vary(Build.pick(FLOWERS), 0.06),
				"wool",
				"Flowers"
			)
		end
	end
	for _, side in { -1, 1 } do
		-- A wedge is tall at its +Z; turned to put that against the wall.
		Kit.wedge(
			model,
			CFrame.new(x + 0.3, y - 0.25, z + side * 0.7) * CFrame.Angles(0, -math.pi / 2, 0),
			v(0.12, 0.5, 0.6),
			vary(T.darkBeam, 0.06),
			"beam",
			"Bracket"
		)
	end
end

local function barracks(map: Folder)
	local model = Build.model("Barracks", map)
	local B = MapLayout.BARRACKS
	local x0, x1, z0, z1 = B.minX, B.maxX, B.minZ, B.maxZ
	local doorZ = (z0 + z1) / 2
	-- Rubble plinth, plastered ground floor, jettied upper floor.
	box(model, v(x0, -1, z0), v(x1, 1.2, z1), vary(T.rubble, 0.04), "rubble", "Plinth")
	box(model, v(x0 + 0.4, 1.2, z0 + 0.4), v(x1 - 0.4, 9, z1 - 0.4), vary(T.plaster, 0.03), "plaster", "Walls")
	box(model, v(x0, 9, z0 - 0.4), v(x1 + 0.6, 9.6, z1 + 0.4), vary(T.darkBeam, 0.04), "beam", "Jetty")
	box(model, v(x0, 9.6, z0 - 0.4), v(x1 + 0.6, 16, z1 + 0.4), vary(T.plaster, 0.03), "plaster", "Upper")
	-- Joist ends under the jetty.
	for z = z0, z1, 1.6 do
		box(model, v(x1 - 0.4, 8.6, z - 0.2), v(x1 + 0.5, 9, z + 0.2), vary(T.darkBeam, 0.06), "beam", "Joist", true)
	end
	-- Timber framing on the courtyard face and both gable ends. Ground floor:
	-- posts in pairs either side of the door, a window between each pair, a
	-- sole plate and a head rail clear of the windows.
	local face0, face1 = x1 - 0.25, x1 + 0.85
	local posts = { z0 + 0.6, z0 + 5.6, z0 + 10.6, z1 - 10.6, z1 - 5.6, z1 - 0.6 }
	for _, z in posts do
		timber(model, v(face0, 1.2, z), v(face0, 9, z))
	end
	for _, y in { 1.5, 7.6 } do
		timber(model, v(face0, y, z0 + 0.4), v(face0, y, doorZ - 2.4))
		timber(model, v(face0, y, doorZ + 2.4), v(face0, y, z1 - 0.4))
	end
	-- Upper floor: eight panels; windows in panels 1, 3, 4 and 6, braces in
	-- the others.
	local panel = (z1 - z0 + 0.8) / 8
	local windowPanels = { 1, 3, 4, 6 }
	for i = 0, 8 do
		local z = z0 - 0.4 + i * panel
		timber(model, v(face1, 9.6, z), v(face1, 16, z))
		if i < 8 and not table.find(windowPanels, i) then
			if i < 4 then
				timber(model, v(face1, 9.9, z), v(face1, 15.7, z + panel))
			else
				timber(model, v(face1, 15.7, z), v(face1, 9.9, z + panel))
			end
		end
	end
	for _, y in { 9.9, 15.7 } do
		timber(model, v(face1, y, z0 - 0.4), v(face1, y, z1 + 0.4))
	end
	local ridgeX = (x0 + x1 + 0.6) / 2
	local width = x1 + 0.6 - x0
	for _, z in { z0 - 0.4, z1 + 0.4 } do
		Kit.triangle(model, CFrame.new(ridgeX, 16, z), width, 8, 0.4, vary(T.plaster, 0.03), "plaster")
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
		local stack =
			box(model, v(x0 + 3, 14, z - 1.3), v(x0 + 5.6, 28, z + 1.3), vary(T.rubble, 0.04), "rubble", "Chimney")
		box(
			model,
			v(x0 + 2.7, 28, z - 1.6),
			v(x0 + 5.9, 28.4, z + 1.6),
			vary(T.flagstone, 0.04),
			"flagstone",
			"ChimneyCap",
			true
		)
		if i == 1 then
			Build.smoke(stack, 3, 0.1)
		end
	end
	-- The plank door with iron straps, a little slate hood and torches.
	box(model, v(x1 - 0.5, 1.2, doorZ - 1.8), v(x1 - 0.2, 7.6, doorZ + 1.8), vary(T.planks, 0.05), "planks", "Door")
	for _, y in { 2.4, 6.2 } do
		box(
			model,
			v(x1 - 0.2, y - 0.12, doorZ - 1.7),
			v(x1 - 0.1, y + 0.12, doorZ + 1.4),
			T.iron,
			"iron",
			"Strap",
			true
		)
	end
	Kit.drum(
		model,
		CFrame.new(x1 - 0.05, 4.4, doorZ + 1.2) * CFrame.Angles(0, 0, math.pi / 2),
		0.08,
		0.3,
		T.iron,
		"iron",
		"Ring",
		true
	)
	for _, side in { -1, 1 } do
		timber(model, v(x1 - 0.1, 1.2, doorZ + side * 2.1), v(x1 - 0.1, 8, doorZ + side * 2.1))
		Kit.stick(
			model,
			CFrame.identity,
			v(x1, 6.6, doorZ + side * 2.1),
			v(x1 + 1.8, 8.4, doorZ + side * 2.1),
			0.3,
			vary(T.darkBeam, 0.06),
			"beam"
		)
	end
	timber(model, v(x1 - 0.1, 8, doorZ - 2.4), v(x1 - 0.1, 8, doorZ + 2.4))
	Kit.block(
		model,
		CFrame.new(x1 + 1.1, 8.8, doorZ) * CFrame.Angles(0, 0, math.rad(-18)),
		v(2.8, 0.3, 6),
		vary(T.slate, 0.04),
		"slateRoof",
		"PorchRoof",
		true
	)
	box(model, v(x1, 0, doorZ - 2), v(x1 + 1.2, 0.4, doorZ + 2), vary(T.flagstone, 0.04), "flagstone", "Step")
	for _, side in { -1, 1 } do
		Build.torch(model, v(x1 - 0.1, 6, doorZ + side * 3.2), v(1, 0, 0))
	end
	-- Windows.
	-- Windows: between posts k and k + 1 below, centred in their panels above.
	for _, k in { 1, 2, 4, 5 } do
		sideWindow(model, x1 - 0.4, 5, (posts[k] + posts[k + 1]) / 2, k == 2)
	end
	for _, i in windowPanels do
		sideWindow(model, x1 + 0.6, 12.8, z0 - 0.4 + (i + 0.5) * panel, i == 3 or i == 6)
	end
	-- Window boxes under every window: on the posts' face below, on the
	-- framing's face above.
	local boxes = Build.model("WindowBoxes", model)
	for _, k in { 1, 2, 4, 5 } do
		windowBox(boxes, x1, 3.05, (posts[k] + posts[k + 1]) / 2)
	end
	for _, i in windowPanels do
		windowBox(boxes, x1 + 1.1, 11, z0 - 0.4 + (i + 0.5) * panel)
	end
	Kit.settle(boxes)
end

---------------------------------------------------------------------------

-- An anvil on a stump, from the saved model if the place has it.
local function anvil(model: Model, at: Vector3)
	local frame = CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0)
	local saved = Kit.asset("Anvil", model, frame, 3.2, 0.3)
	if saved then
		Kit.settle(saved)
		return
	end
	local group = Build.model("Anvil", model)
	Kit.drum(group, frame * CFrame.new(0, 1, 0), 2, 0.9, vary(T.bark, 0.05), "bark", "Stump")
	Kit.block(group, frame * CFrame.new(0, 2.25, 0), v(0.8, 0.5, 1), T.iron, "iron", "Waist")
	Kit.block(group, frame * CFrame.new(0, 2.85, -0.15), v(1, 0.7, 2.1), T.iron, "steel", "Face")
	Kit.wedge(
		group,
		frame * CFrame.new(0, 2.85, -1.7) * CFrame.Angles(0, math.pi, 0),
		v(1, 0.7, 1),
		T.iron,
		"steel",
		"Horn"
	)
	Kit.rod(group, at + v(0.3, 3.25, -0.4), at + v(0.3, 3.3, 0.6), 0.22, T.iron, "iron", true) -- a hammer handle
	Kit.block(group, CFrame.new(at + v(0.3, 3.3, 0.7)), v(0.4, 0.4, 0.7), T.iron, "iron", "HammerHead")
	Kit.settle(group)
end

-- Ashlar quoins up one corner: blocks alternating long on each face.
local function quoins(model: Model, corner: Vector3, sx: number, sz: number, top: number)
	local i = 0
	for y = 0, top - 1.3, 1.3 do
		local long = i % 2 == 0
		local size = if long then v(1.8, 1.25, 1.1) else v(1.1, 1.25, 1.8)
		local centre = corner + v(sx * (size.X / 2 - 0.1), y + 0.65, sz * (size.Z / 2 - 0.1))
		Kit.block(model, CFrame.new(centre), size, vary(T.ashlar, 0.05), "ashlar", "Quoin", true)
		i += 1
	end
end

local function armory(map: Folder)
	local model = Build.model("Armory", map)
	local A = MapLayout.ARMORY
	local back = A.minX + 10 -- the stone smithy at the back, open workshop in front
	local zMid = (A.minZ + A.maxZ) / 2
	box(model, v(back, -1, A.minZ), v(A.maxX, 12, A.maxZ), vary(T.rubble, 0.04), "rubble", "Smithy")
	box(
		model,
		v(back - 0.3, -1, A.minZ - 0.3),
		v(A.maxX + 0.3, 1, A.maxZ + 0.3),
		vary(T.rubble, 0.05),
		"rubble",
		"Plinth"
	)
	for _, corner in { v(back, 0, A.minZ), v(back, 0, A.maxZ), v(A.maxX, 0, A.minZ), v(A.maxX, 0, A.maxZ) } do
		local sx = if corner.X == back then 1 else -1
		local sz = if corner.Z == A.minZ then 1 else -1
		quoins(model, corner - v(sx * 0.12, 0, sz * 0.12), sx, sz, 12)
	end
	local ridgeX = (back + A.maxX) / 2
	for _, z in { A.minZ, A.maxZ } do
		Kit.triangle(model, CFrame.new(ridgeX, 12, z), A.maxX - back, 5, 0.6, vary(T.rubble, 0.04), "rubble")
	end
	roof(model, ridgeX, 17.2, 11.6, (A.maxX - back) / 2 + 0.6, A.minZ - 0.6, A.maxZ + 0.6)
	-- The open workshop: oak posts on stone pads, a plate and a lean-to roof
	-- that tucks under the smithy's eave (its line at x = back is y = 12.2).
	for _, z in { A.minZ + 0.6, zMid, A.maxZ - 0.6 } do
		Kit.block(model, CFrame.new(A.minX + 0.6, 4.2, z), v(0.7, 8.4, 0.7), vary(T.beam, 0.06), "beam", "Post")
		Kit.block(
			model,
			CFrame.new(A.minX + 0.6, 0.25, z),
			v(1.1, 0.5, 1.1),
			vary(T.rubble, 0.06),
			"rubble",
			"PostPad",
			true
		)
		for _, s in { -1, 1 } do
			if z + s * 1.4 > A.minZ and z + s * 1.4 < A.maxZ then
				timber(model, v(A.minX + 0.6, 6.8, z), v(A.minX + 0.6, 8.2, z + s * 1.4))
			end
		end
	end
	Kit.block(
		model,
		CFrame.new(A.minX + 0.6, 8.4, zMid),
		v(0.8, 0.6, A.maxZ - A.minZ),
		vary(T.darkBeam, 0.05),
		"beam",
		"Plate"
	)
	for z = A.minZ + 0.3, A.maxZ - 0.2, 2.5 do
		timber(model, v(A.minX - 0.4, 8.55, z), v(back, 10.55, z))
	end
	Kit.slab(
		model,
		v(A.minX - 0.6, 9, zMid),
		v(back, 11, zMid),
		Vector3.zAxis,
		A.maxZ - A.minZ + 1,
		0.4,
		vary(T.slate, 0.04),
		"slateRoof",
		"LeanToRoof"
	)
	box(model, v(A.minX, -0.4, A.minZ), v(back, 0.1, A.maxZ), vary(T.dirt, 0.05), "dirt", "Floor", true)
	-- The forge: a stone hearth of dim coals under a hood that becomes the chimney.
	box(model, v(back - 3.5, 0, zMid - 4), v(back, 3, zMid + 4), vary(T.rubble, 0.04), "rubble", "Hearth")
	box(
		model,
		v(back - 3.7, 3, zMid - 4.2),
		v(back, 3.25, zMid + 4.2),
		vary(T.ashlar, 0.04),
		"ashlar",
		"HearthTop",
		true
	)
	local coals = Kit.glow(model, CFrame.new(back - 1.7, 3.35, zMid), v(2.4, 0.25, 5.4), Kit.emberColor, "Coals")
	Kit.block(model, CFrame.new(back - 1.7, 3.3, zMid), v(2.8, 0.15, 6), T.soot, "rock", "Ash", true)
	Build.flame(coals, 2, 22, 1.6)
	local fireLight = coals:FindFirstChildOfClass("PointLight")
	if fireLight then
		fireLight.Shadows = true -- one of the few hero lights
	end
	local chimney =
		box(model, v(back - 2, 6.5, zMid - 2), v(back + 0.6, 22, zMid + 2), vary(T.rubble, 0.04), "rubble", "Chimney")
	box(
		model,
		v(back - 2.6, 6.1, zMid - 2.6),
		v(back + 0.6, 6.6, zMid + 2.6),
		vary(T.ashlar, 0.04),
		"ashlar",
		"HoodLip",
		true
	)
	local cap = box(
		model,
		v(back - 2.3, 22, zMid - 2.3),
		v(back + 0.9, 22.4, zMid + 2.3),
		vary(T.flagstone, 0.04),
		"flagstone",
		"ChimneyCap",
		true
	)
	Build.smoke(cap, 4, 0.18)
	chimney.Name = "Chimney"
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
	-- Bellows beside the hearth, its nozzle in the fire.
	local tools = Build.model("SmithTools", model)
	local bellows = CFrame.new(back - 1.8, 2.2, zMid - 5.6)
	Kit.wedge(tools, bellows * CFrame.new(0, 0.25, 0), v(1.6, 0.3, 2.4), vary(T.planks, 0.05), "planks", "BellowsBoard")
	Kit.block(tools, bellows, v(1.5, 0.5, 2.2), vary(T.leather, 0.05), "leather", "Bellows")
	Kit.rod(tools, bellows.Position + v(0, 0, 1.1), v(back - 1.8, 3.2, zMid - 3.6), 0.2, T.iron, "iron", true)
	Kit.rod(
		tools,
		bellows.Position + v(0, 0.2, -1.2),
		bellows.Position + v(0, 0.4, -2.2),
		0.15,
		vary(T.beam, 0.05),
		"beam",
		true
	)
	Kit.block(
		tools,
		CFrame.new(back - 1.8, 1, zMid - 5.6),
		v(1.4, 2, 1.4),
		vary(T.rubble, 0.05),
		"rubble",
		"BellowsStand"
	)
	-- A quench trough of water.
	box(tools, v(back - 2.8, 0, A.maxZ - 5.5), v(back - 0.8, 1.6, A.maxZ - 3), vary(T.planks, 0.05), "planks", "Quench")
	local water =
		box(tools, v(back - 2.6, 1.45, A.maxZ - 5.3), v(back - 1, 1.52, A.maxZ - 3.2), T.water, "rock", "Water")
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	-- Tongs and hammers on a board on the smithy wall.
	box(
		tools,
		v(back - 0.2, 3.4, A.minZ + 0.8),
		v(back, 5.8, A.minZ + 4.2),
		vary(T.planks, 0.05),
		"planks",
		"ToolBoard"
	)
	for i = 0, 3 do
		local z = A.minZ + 1.4 + i * 0.75
		Kit.rod(tools, v(back - 0.35, 5.5, z), v(back - 0.35, 3.9, z + (i % 2) * 0.2), 0.12, T.iron, "iron", true)
		if i % 2 == 0 then
			Kit.block(tools, CFrame.new(back - 0.35, 3.9, z), v(0.3, 0.3, 0.6), T.iron, "iron", "Head")
		end
	end
	-- A grindstone on its frame.
	local grind = CFrame.new(back - 4.5, 0, A.maxZ - 2.2)
	for _, s in { -1, 1 } do
		Kit.block(tools, grind * CFrame.new(s * 0.6, 1.1, 0), v(0.3, 2.2, 1.6), vary(T.beam, 0.05), "beam", "Frame")
	end
	Kit.cylinder(tools, grind * CFrame.new(0, 2, 0), v(0.5, 2.2, 2.2), vary(T.rock, 0.04), "rock", "Wheel")
	Kit.rod(tools, grind.Position + v(-1, 2, 0), grind.Position + v(1.2, 2, 0), 0.12, T.iron, "iron", true)
	anvil(model, v(A.minX + 4, 0, zMid))
	Kit.settle(tools)
	-- Weapon racks (one along the front, one against the north end, both
	-- clear of the path in at z = -27..-22), shields on the smithy wall, a barrel.
	Props.build(
		"weaponRack",
		model,
		CFrame.new(A.minX + 2, 0, A.maxZ - 3.5) * CFrame.Angles(0, math.pi / 2, 0),
		"ravenhold"
	)
	Props.build(
		"weaponRack",
		model,
		CFrame.new(A.minX + 4.5, 0, A.minZ + 1.4) * CFrame.Angles(0, math.pi, 0),
		"ravenhold"
	)
	Props.build("barrel", model, CFrame.new(back - 1.2, 0, A.minZ + 1.5), "ravenhold")
	local colors = Kit.heraldry.ravenhold
	for _, z in { A.minZ + 5.6, A.maxZ - 5.4, A.maxZ - 2 } do
		local shield = CFrame.new(back - 0.12, 7.6, z)
		Kit.cylinder(model, shield, v(0.2, 2.5, 2.5), vary(colors.main, 0.05), "planks", "Shield", true)
		Kit.ball(model, shield * CFrame.new(-0.15, 0, 0), 0.65, colors.accent, "iron", "Boss", true)
	end
	Build.torch(model, v(A.minX + 0.2, 5, zMid), v(-1, 0, 0))
end

---------------------------------------------------------------------------

-- Torches and banners on the inner faces of the curtain wall.
local function wallDressing(map: Folder)
	local model = Build.model("WallDressing", map)
	local W = MapLayout.WALL
	local thick = MapLayout.WALL_THICKNESS
	local north, south = W.minZ + thick, W.maxZ - thick
	local west, east = W.minX + thick, W.maxX - thick
	for _, x in { -18, 34 } do -- -18: clear of the woodshed's roof
		Build.torch(model, v(x, 8, north + 0.3), v(0, 0, 1))
	end
	for _, x in { -32, 32 } do
		Build.torch(model, v(x, 8, south - 0.3), v(0, 0, -1))
	end
	for _, z in { -26, 10, 49 } do
		Build.torch(model, v(west + 0.3, 8, z), v(1, 0, 0))
	end
	for _, z in { -34, 26, 56 } do
		Build.torch(model, v(east - 0.3, 8, z), v(-1, 0, 0))
	end
	local function banner(at: Vector3, facing: Vector3)
		Props.banner(model, CFrame.lookAt(at, at + facing), 4, 7, "ravenhold")
	end
	banner(v(-17, 21.5, north + 0.25), v(0, 0, 1))
	banner(v(17, 21.5, north + 0.25), v(0, 0, 1))
	banner(v(-40, 21.5, south - 0.25), v(0, 0, -1))
	banner(v(40, 21.5, south - 0.25), v(0, 0, -1))
	banner(v(west + 0.25, 21.5, -18), v(1, 0, 0))
	banner(v(east - 0.25, 21.5, 18), v(-1, 0, 0))
end

local function clutter(map: Folder)
	local model = Build.model("Clutter", map)
	for _, spot in WorldPlan.COURTYARD_PROPS do
		Props.build(spot.kind, model, CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, spot.yaw, 0), "ravenhold")
	end
	for _, spot in EXTRA_PROPS do
		local cf = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
		Props.build(spot.kind, model, cf, "ravenhold")
	end
end

function Courtyard.build(map: Folder)
	paving(map)
	barracks(map)
	task.wait()
	armory(map)
	task.wait()
	Sheds.build(map)
	wallDressing(map)
	clutter(map)
	task.wait()
	Life.build(map)
	task.wait()
	Market.build(map)
	CourtyardGround.build(map)
end

return Courtyard
