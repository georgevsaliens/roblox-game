--!strict
-- Life inside the walls. The ground (packed earth, worn cobbled paths,
-- flagstones, gutters and drains) is CourtyardGround. Here: the barracks, a
-- two-storey house with a stone ground floor and a jettied timber-framed upper
-- storey; the stone smithy with its open workshop, forge, anvil and quench
-- trough; the lean-to sheds against the curtain wall (CourtyardSheds, which
-- also has the bakehouse); unlit torches and banners on the inner faces of the
-- walls; and the clutter of a castle on the eve of a siege. Clutter spots come
-- from WorldPlan.COURTYARD_PROPS (proved clear of the gameplay zones by its
-- spec); the few extra spots here were checked by hand against
-- WorldPlan.courtyardClear and the ladder corridors. The clusters of daily
-- life (CourtyardLife) and the extra market booths (CourtyardMarket) stand in
-- the boxes listed in CourtyardPlan. Only the buildings and sheds collide.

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
local Square = require(script.Parent.CourtyardSquare)

local Courtyard = {}

local T = Kit.muted
local tone = Kit.tone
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

local function timber(model: Model, a: Vector3, b: Vector3, thick: number?)
	Kit.rod(model, a, b, thick or 0.5, vary(tone.oak, 0.06), "beam")
end

---------------------------------------------------------------------------

-- The barracks: front (+X) on the courtyard, back 2 studs off the west
-- wall, both gable ends seen. A slate pentice over the door, a lantern
-- beside it.
local function barracks(map: Folder)
	local B = MapLayout.BARRACKS
	local centre = v((B.minX + B.maxX) / 2, 0, (B.minZ + B.maxZ) / 2)
	-- Local X is world +Z, local -Z is world +X (the courtyard).
	local f = CFrame.lookAt(centre, centre + Vector3.xAxis)
	local depth = B.maxX - B.minX
	local model = CK.house(map, {
		name = "Barracks",
		frame = f,
		width = B.maxZ - B.minZ,
		depth = depth,
		ground = 9.5,
		upper = 8,
		jetty = 1.6,
		pitch = 48,
		bays = 5,
		leftSide = true,
		rightSide = true,
		doors = { 0 },
		groundWindows = { -11, -6, 6, 11 },
		upperWindows = { -5.9, 0, 5.9 },
		sideWindows = true,
		chimneys = { v(-8, 4, 1), v(8, 4, 0) },
	})
	local front = -depth / 2
	-- The pentice: two brackets and a slate board over the door.
	for _, s in { -1, 1 } do
		Kit.stick(model, f, v(s * 2.4, 7.5, front), v(s * 2.4, 8.45, front - 1.4), 0.3, vary(tone.oak, 0.05), "beam")
	end
	Kit.slab(
		model,
		f:PointToWorldSpace(v(0, 9.45, front + 0.1)),
		f:PointToWorldSpace(v(0, 8.55, front - 1.9)),
		f.RightVector,
		5.8,
		0.25,
		vary(tone.slate, 0.03),
		"slateRoof",
		"Pentice"
	)
	local lamp = Build.model("DoorLantern", model)
	Kit.stick(lamp, f, v(3.4, 7.2, front), v(3.4, 7.2, front - 1.1), 0.18, tone.iron, "iron")
	CK.lantern(lamp, f:PointToWorldSpace(v(3.4, 7.15, front - 1)), 10)
	Kit.settle(lamp)
end

---------------------------------------------------------------------------

-- An anvil on an elm stump, a hammer resting on its face.
local function anvil(model: Model, at: Vector3)
	local frame = CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0)
	local group = Build.model("Anvil", model)
	Kit.drum(group, frame * CFrame.new(0, 1, 0), 2, 0.9, vary(T.bark, 0.05), "bark", "Stump")
	Kit.drum(group, frame * CFrame.new(0, 2.04, 0), 0.08, 0.92, vary(tone.iron, 0.05), "iron", "Band")
	Kit.block(group, frame * CFrame.new(0, 2.25, 0), v(0.8, 0.5, 1), tone.iron, "iron", "Waist")
	Kit.block(group, frame * CFrame.new(0, 2.55, 0), v(1.1, 0.12, 1.4), tone.iron, "iron", "Foot")
	Kit.block(group, frame * CFrame.new(0, 2.85, -0.15), v(1, 0.7, 2.1), tone.iron, "steel", "Face")
	Kit.wedge(
		group,
		frame * CFrame.new(0, 2.85, -1.7) * CFrame.Angles(0, math.pi, 0),
		v(1, 0.7, 1),
		tone.iron,
		"steel",
		"Horn"
	)
	Kit.rod(group, at + v(0.3, 3.25, -0.4), at + v(0.3, 3.3, 0.6), 0.22, vary(tone.oak, 0.05), "beam", true)
	Kit.block(group, CFrame.new(at + v(0.3, 3.3, 0.7)), v(0.4, 0.4, 0.7), tone.iron, "iron", "HammerHead")
	-- Tongs leaning on the stump, and scale swept round its foot.
	Kit.rod(group, at + v(-0.7, 0.05, 0.4), at + v(-0.85, 2.1, 0.2), 0.1, tone.iron, "iron")
	Kit.rod(group, at + v(-0.55, 0.05, 0.6), at + v(-0.85, 2.1, 0.25), 0.1, tone.iron, "iron")
	local scale = Kit.drum(group, CFrame.new(at + v(0, 0.06, 0)), 0.04, 1.2, T.soot, "dirt", "Scale")
	CK.plain(scale)
	Kit.settle(group)
end

-- The smithy: a stone building with a steep slate roof at the back of the
-- armory plot, an open workshop under a lean-to in front.
local function armory(map: Folder)
	local model = Build.model("Armory", map)
	local A = MapLayout.ARMORY
	local back = A.minX + 10 -- the stone smithy at the back, open workshop in front
	local zMid = (A.minZ + A.maxZ) / 2
	-- In f: X along the building (world -Z), -Z toward the courtyard (world -X).
	local centre = v((back + A.maxX) / 2, 0, zMid)
	local f = CFrame.lookAt(centre, centre - Vector3.xAxis)
	local W, D = A.maxZ - A.minZ, A.maxX - back
	CK.boxIn(model, f, v(-W / 2, -0.5, -D / 2), v(W / 2, 12, D / 2), vary(tone.stone, 0.02), "rubble", "Smithy")
	CK.boxIn(
		model,
		f,
		v(-W / 2 - 0.25, -0.5, -D / 2 - 0.25),
		v(W / 2 + 0.25, 1.1, D / 2 + 0.25),
		vary(tone.grime, 0.02),
		"rubble",
		"Plinth"
	)
	CK.boxIn(
		model,
		f,
		v(-W / 2 - 0.05, 1.1, -D / 2 - 0.05),
		v(W / 2 + 0.05, 2.2, D / 2 + 0.05),
		vary(tone.stone:Lerp(tone.grime, 0.5), 0.02),
		"rubble",
		"Damp"
	)
	for _, sx in { -1, 1 } do
		CK.quoins(model, f, sx * (W / 2 + 0.08), -D / 2 - 0.08, -sx, 1, 11.8)
		-- Stone gables up to the roof.
		local gable = Kit.triangle(
			model,
			f * CFrame.new(sx * (W / 2 - 0.3), 12, 0) * CFrame.Angles(0, math.pi / 2, 0),
			D,
			D / 2 * math.tan(math.rad(50)),
			0.6,
			vary(tone.stone, 0.02),
			"rubble"
		)
		for _, part in gable do
			part.Name = "StoneGable"
		end
	end
	CK.roof(model, f, {
		width = W,
		z0 = -D / 2,
		z1 = D / 2,
		plate = 12,
		pitch = 50,
		eave = 0.6,
		gable = 0.4,
		material = "slate",
		tails = false,
	})
	-- A window in the north gable, toward the stairs.
	local nf = f * CFrame.Angles(0, -math.pi / 2, 0) -- the +X end (world north) as a front
	CK.stoneWindow(model, nf, 0, 5.6, -W / 2, 1.4, 2)

	-- The open workshop: oak posts on stone pads, a plate and a lean-to roof
	-- that tucks under the smithy's eave.
	for _, z in { A.minZ + 0.6, zMid, A.maxZ - 0.6 } do
		Kit.block(model, CFrame.new(A.minX + 0.6, 4.2, z), v(0.7, 8.4, 0.7), vary(tone.oak, 0.06), "beam", "Post")
		Kit.block(
			model,
			CFrame.new(A.minX + 0.6, 0.25, z),
			v(1.1, 0.5, 1.1),
			vary(tone.stone, 0.04),
			"rubble",
			"PostPad"
		)
		for _, s in { -1, 1 } do
			if z + s * 1.4 > A.minZ and z + s * 1.4 < A.maxZ then
				timber(model, v(A.minX + 0.6, 6.8, z), v(A.minX + 0.6, 8.2, z + s * 1.4), 0.36)
			end
		end
	end
	Kit.block(
		model,
		CFrame.new(A.minX + 0.6, 8.4, zMid),
		v(0.8, 0.6, A.maxZ - A.minZ),
		vary(tone.oakDark, 0.05),
		"beam",
		"Plate"
	)
	for z = A.minZ + 0.3, A.maxZ - 0.2, 2.5 do
		timber(model, v(A.minX - 0.4, 8.55, z), v(back, 10.55, z), 0.4)
	end
	Kit.slab(
		model,
		v(A.minX - 0.6, 9, zMid),
		v(back, 11, zMid),
		Vector3.zAxis,
		A.maxZ - A.minZ + 1,
		0.4,
		vary(tone.slate, 0.03),
		"slateRoof",
		"LeanToRoof"
	)
	local floor =
		box(model, v(A.minX, -0.4, A.minZ), v(back, 0.12, A.maxZ), vary(tone.earthDamp, 0.04), "dirt", "Floor")
	floor.Color = floor.Color:Lerp(T.soot, 0.25)

	-- The forge: a stone hearth of dim coals under a hood that becomes the chimney.
	box(model, v(back - 3.5, 0, zMid - 4), v(back, 3, zMid + 4), vary(tone.stone, 0.03), "rubble", "Hearth")
	box(model, v(back - 3.7, 3, zMid - 4.2), v(back, 3.25, zMid + 4.2), vary(tone.quoin, 0.03), "rubble", "HearthTop")
	local coals = Kit.glow(model, CFrame.new(back - 1.7, 3.33, zMid), v(1.6, 0.18, 3.2), Kit.emberColor, "Coals")
	coals.Color = Build.rgb(168, 72, 30)
	Kit.block(model, CFrame.new(back - 1.7, 3.3, zMid), v(2.8, 0.15, 6), T.soot, "rock", "Ash")
	local fire = Instance.new("Fire")
	fire.Size = 1.6
	fire.Heat = 3
	fire.Color = Build.rgb(255, 128, 40)
	fire.SecondaryColor = Build.rgb(200, 60, 10)
	fire.Parent = coals
	Build.light(coals, 16, 1.1)
	local fireLight = coals:FindFirstChildOfClass("PointLight")
	if fireLight then
		fireLight.Shadows = true -- one of the few hero lights
	end
	box(model, v(back - 2, 6.5, zMid - 2), v(back + 0.6, 22, zMid + 2), vary(tone.stone, 0.03), "rubble", "Chimney")
	box(
		model,
		v(back - 2.6, 6.1, zMid - 2.6),
		v(back + 0.6, 6.6, zMid + 2.6),
		vary(tone.quoin, 0.03),
		"rubble",
		"HoodLip"
	)
	box(
		model,
		v(back - 2.4, 20.6, zMid - 2.4),
		v(back + 1, 21, zMid + 2.4),
		vary(tone.quoin, 0.03),
		"rubble",
		"ChimneyBand"
	)
	local cap = box(
		model,
		v(back - 2.3, 22, zMid - 2.3),
		v(back + 0.9, 22.4, zMid + 2.3),
		vary(tone.flag, 0.03),
		"flagstone",
		"ChimneyCap"
	)
	Build.smoke(cap, 4, 0.14)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(Build.rgb(255, 190, 90), Build.rgb(255, 90, 20))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.12, 0)
	sparks.Lifetime = NumberRange.new(0.5, 1)
	sparks.Rate = 4
	sparks.Speed = NumberRange.new(3, 6)
	sparks.SpreadAngle = Vector2.new(35, 35)
	sparks.Acceleration = Vector3.new(0, -6, 0)
	sparks.Parent = coals

	-- Bellows beside the hearth, its nozzle in the fire.
	local tools = Build.model("SmithTools", model)
	local bellows = CFrame.new(back - 1.8, 2.2, zMid - 5.6)
	Kit.wedge(
		tools,
		bellows * CFrame.new(0, 0.25, 0),
		v(1.6, 0.3, 2.4),
		vary(tone.board, 0.05),
		"planks",
		"BellowsBoard"
	)
	Kit.block(tools, bellows, v(1.5, 0.5, 2.2), vary(T.leather, 0.05), "leather", "Bellows")
	Kit.rod(tools, bellows.Position + v(0, 0, 1.1), v(back - 1.8, 3.2, zMid - 3.6), 0.2, tone.iron, "iron", true)
	Kit.rod(
		tools,
		bellows.Position + v(0, 0.2, -1.2),
		bellows.Position + v(0, 0.4, -2.2),
		0.15,
		vary(tone.oak, 0.05),
		"beam",
		true
	)
	Kit.block(
		tools,
		CFrame.new(back - 1.8, 1, zMid - 5.6),
		v(1.4, 2, 1.4),
		vary(tone.stone, 0.04),
		"rubble",
		"BellowsStand"
	)
	-- The quench tub: a half barrel of dark water with a hoop.
	local quench = CFrame.new(back - 1.8, 0, A.maxZ - 4.2)
	Kit.drum(tools, quench * CFrame.new(0, 0.8, 0), 1.6, 1.1, vary(tone.board, 0.06), "planks", "QuenchTub")
	for _, y in { 0.3, 1.3 } do
		Kit.drum(tools, quench * CFrame.new(0, y, 0), 0.14, 1.14, tone.iron, "iron", "Hoop")
	end
	local water = Kit.drum(tools, quench * CFrame.new(0, 1.5, 0), 0.06, 0.98, T.water, "rock", "Water")
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	Kit.rod(tools, quench.Position + v(0.4, 1.4, 0.2), quench.Position + v(1.1, 2.6, 0.6), 0.1, tone.iron, "iron")
	-- Tongs and hammers on a board on the smithy wall.
	box(
		tools,
		v(back - 0.2, 3.4, A.minZ + 0.8),
		v(back, 5.8, A.minZ + 4.2),
		vary(tone.board, 0.05),
		"planks",
		"ToolBoard"
	)
	for i = 0, 3 do
		local z = A.minZ + 1.4 + i * 0.75
		Kit.rod(tools, v(back - 0.35, 5.5, z), v(back - 0.35, 3.9, z + (i % 2) * 0.2), 0.12, tone.iron, "iron", true)
		if i % 2 == 0 then
			Kit.block(tools, CFrame.new(back - 0.35, 3.9, z), v(0.3, 0.3, 0.6), tone.iron, "iron", "Head")
		end
	end
	-- A grindstone on its frame.
	local grind = CFrame.new(back - 4.5, 0, A.maxZ - 2.2)
	for _, s in { -1, 1 } do
		Kit.block(tools, grind * CFrame.new(s * 0.6, 1.1, 0), v(0.3, 2.2, 1.6), vary(tone.oak, 0.05), "beam", "Frame")
	end
	Kit.cylinder(tools, grind * CFrame.new(0, 2, 0), v(0.5, 2.2, 2.2), vary(T.rock, 0.04), "rock", "Wheel")
	Kit.rod(tools, grind.Position + v(-1, 2, 0), grind.Position + v(1.2, 2, 0), 0.12, tone.iron, "iron", true)
	-- A heap of charcoal and a bin of bar iron by the hearth.
	Kit.ball(tools, CFrame.new(back - 5.2, -0.5, zMid + 5.8), 2.6, Build.rgb(40, 38, 37), "rock", "Charcoal")
	Kit.block(tools, CFrame.new(back - 5.6, 0.6, A.minZ + 3), v(1.4, 1.2, 2.6), vary(tone.board, 0.06), "planks", "Bin")
	for i = 0, 4 do
		Kit.rod(
			tools,
			v(back - 6 + i * 0.2, 0.4, A.minZ + 2.2),
			v(back - 6.1 + i * 0.2, 2.4, A.minZ + 3.4),
			0.12,
			tone.iron,
			"iron"
		)
	end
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
		Kit.shield(model, CFrame.new(back - 0.12, 7.6, z), 2.5, colors, -1)
	end
end

---------------------------------------------------------------------------

-- An unlit wall torch: an iron bracket, a stick and a pitch-dark head. By day
-- the castle burns no torches.
local function torch(model: Instance, at: Vector3, out: Vector3)
	Kit.block(model, CFrame.lookAt(at, at + out), v(0.5, 0.9, 0.5), tone.iron, "iron", "TorchBracket")
	local tip = at + out * 0.9 + v(0, 1.5, 0)
	Kit.rod(model, at + out * 0.2, tip, 0.26, vary(tone.oakDark, 0.05), "beam", true)
	Kit.block(model, CFrame.new(tip), v(0.42, 0.55, 0.42), Build.rgb(44, 38, 34), "leather", "TorchHead")
end

-- Torches and banners on the inner faces of the curtain wall.
local function wallDressing(map: Folder)
	local model = Build.model("WallDressing", map)
	local W = MapLayout.WALL
	local thick = MapLayout.WALL_THICKNESS
	local north, south = W.minZ + thick, W.maxZ - thick
	local west, east = W.minX + thick, W.maxX - thick
	for _, x in { -18, 34 } do -- -18: clear of the woodshed's roof
		torch(model, v(x, 8, north + 0.3), v(0, 0, 1))
	end
	for _, x in { -32, 32 } do
		torch(model, v(x, 8, south - 0.3), v(0, 0, -1))
	end
	for _, z in { -26, 10, 49 } do
		torch(model, v(west + 0.3, 8, z), v(1, 0, 0))
	end
	for _, z in { -34, 26, 56 } do
		torch(model, v(east - 0.3, 8, z), v(-1, 0, 0))
	end
	Kit.settle(model)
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
	CourtyardGround.build(map)
	task.wait()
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
	Square.build(map)
end

return Courtyard
