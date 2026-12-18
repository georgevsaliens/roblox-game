--!strict
-- Timber-framed lean-to buildings against the inner faces of the curtain wall:
-- the stables, the hay shed, the store, the bakehouse, the guard shelter and
-- the woodshed.
-- Each has stone-padded oak posts, a wall plate on the curtain wall, visible
-- rafters under an overhanging slate or thatch roof, plastered gable ends with
-- framing, and either an open front or a framed front wall with a door and
-- shuttered windows. They collide. Footprints were checked by hand clear of
-- every path, gameplay zone and ladder corridor; the tight margins are listed
-- in docs/notes/world-built-in-code.md.

local Build = require(script.Parent.Build)
local CK = require(script.Parent.CourtyardKit)
local Kit = require(script.Parent.PropsKit)
local Plan = require(script.Parent.CourtyardPlan)
local Props = require(script.Parent.Props)

local Sheds = {}

local T = Kit.tint
local v = Kit.v
local vary = Build.vary

type Spec = {
	name: string,
	-- On the wall face at the middle of the building, at ground level: X along
	-- the wall, -Z out into the courtyard.
	frame: CFrame,
	width: number,
	depth: number,
	backHeight: number,
	frontHeight: number,
	roof: "slateRoof" | "thatch",
	bays: number,
	front: "open" | "wall",
	door: number?,
	windows: { number }?,
	litWindow: number?,
}

-- A shuttered window on a front wall whose outer face is at local z = face.
local function shutteredWindow(model: Model, f: CFrame, x: number, y: number, face: number, lit: boolean)
	local pane = Kit.block(model, f * CFrame.new(x, y, face - 0.02), v(1.8, 1.4, 0.15), T.soot, "rock", "Window", true)
	Kit.pane(pane, lit)
	for _, dy in { -0.8, 0.8 } do
		Kit.stick(
			model,
			f,
			v(x - 1.1, y + dy, face - 0.1),
			v(x + 1.1, y + dy, face - 0.1),
			0.25,
			vary(T.darkBeam, 0.05),
			"beam"
		)
	end
	local dye = Kit.dyes[3]
	for _, s in { -1, 1 } do
		Kit.block(
			model,
			f * CFrame.new(x + s * 1.45, y, face - 0.12),
			v(0.9, 1.5, 0.1),
			vary(dye, 0.06),
			"planks",
			"Shutter",
			true
		)
	end
end

-- Builds one lean-to and returns its model.
local function shed(map: Folder, spec: Spec): Model
	local model = Build.model(spec.name, map)
	local f = spec.frame
	local w, d = spec.width, spec.depth
	local fh, bh = spec.frontHeight, spec.backHeight
	local inner = d - 0.4 -- from the wall to the line of the front posts
	local frontZ = -inner
	local function at(x: number, y: number, z: number): CFrame
		return f * CFrame.new(x, y, z)
	end

	-- Posts on stone pads, with knee braces under the plate on open fronts.
	for i = 0, spec.bays do
		local x = -w / 2 + 0.4 + i * (w - 0.8) / spec.bays
		Kit.block(model, at(x, fh / 2, frontZ), v(0.7, fh, 0.7), vary(T.beam, 0.06), "beam", "Post")
		Kit.block(model, at(x, 0.25, frontZ), v(1.1, 0.5, 1.1), vary(T.rubble, 0.06), "rubble", "PostPad", true)
		if spec.front == "open" then
			for _, s in { -1, 1 } do
				if (i > 0 or s > 0) and (i < spec.bays or s < 0) then
					Kit.stick(
						model,
						f,
						v(x, fh - 1.6, frontZ),
						v(x + s * 1.4, fh, frontZ),
						0.3,
						vary(T.beam, 0.06),
						"beam"
					)
				end
			end
		end
	end
	local yFront = fh + 0.7
	Kit.block(model, at(0, fh + 0.35, frontZ), v(w, 0.7, 0.8), vary(T.darkBeam, 0.05), "beam", "Plate")
	Kit.block(model, at(0, bh + 0.3, -0.3), v(w, 0.6, 0.6), vary(T.darkBeam, 0.05), "beam", "WallPlate")

	-- The roof line: the top of the plates, rising from the front to the wall.
	local slope = (bh + 0.6 - yFront) / inner
	local function roofY(z: number): number
		return yFront + slope * (z - frontZ)
	end
	local tail = -d - 1.4
	local count = math.max(2, math.floor(w / 2.2))
	for i = 0, count do
		local x = -w / 2 + 0.3 + i * (w - 0.6) / count
		Kit.stick(
			model,
			f,
			v(x, roofY(0) + 0.175, 0),
			v(x, roofY(tail) + 0.175, tail),
			0.35,
			vary(T.darkBeam, 0.06),
			"beam"
		)
	end
	local thickness = if spec.roof == "thatch" then 1 else 0.5
	local lift = 0.35 + thickness / 2
	local r0, r1 = 0.3, tail - 0.2
	Kit.slab(
		model,
		f:PointToWorldSpace(v(0, roofY(r0) + lift, r0)),
		f:PointToWorldSpace(v(0, roofY(r1) + lift, r1)),
		f.RightVector,
		w + 0.8,
		thickness,
		vary(if spec.roof == "thatch" then T.thatch else T.slate, 0.04),
		spec.roof,
		"Roof"
	)

	-- Plastered gable ends on a rubble plinth, with a post, brace and sill.
	for _, sx in { -1, 1 } do
		local x = sx * (w / 2 - 0.25)
		Kit.block(
			model,
			at(x, yFront / 2, -inner / 2),
			v(0.5, yFront, inner),
			vary(T.plaster, 0.03),
			"plaster",
			"SideWall"
		)
		Kit.wedge(
			model,
			at(x, yFront + (bh + 0.6 - yFront) / 2, -inner / 2),
			v(0.5, bh + 0.6 - yFront, inner),
			vary(T.plaster, 0.03),
			"plaster",
			"SideGable"
		)
		Kit.block(model, at(x, 0.4, -inner / 2), v(0.7, 0.8, inner), vary(T.rubble, 0.05), "rubble", "Plinth", true)
		local ox = sx * (w / 2 + 0.02)
		local mid = -inner / 2
		Kit.stick(model, f, v(ox, 0.8, mid), v(ox, roofY(mid), mid), 0.35, vary(T.darkBeam, 0.05), "beam")
		Kit.stick(model, f, v(ox, 0.9, frontZ + 0.3), v(ox, roofY(mid) - 0.3, mid), 0.3, vary(T.darkBeam, 0.05), "beam")
		Kit.stick(model, f, v(ox, 0.9, -0.2), v(ox, 0.9, frontZ + 0.3), 0.3, vary(T.darkBeam, 0.05), "beam")
	end

	if spec.front == "wall" then
		local face = frontZ - 0.22
		Kit.block(model, at(0, 0.45, frontZ), v(w - 0.2, 0.9, 0.8), vary(T.rubble, 0.05), "rubble", "Plinth")
		Kit.block(
			model,
			at(0, (0.9 + fh) / 2, frontZ),
			v(w - 0.6, fh - 0.9, 0.4),
			vary(T.plaster, 0.03),
			"plaster",
			"FrontWall"
		)
		local beam = vary(T.darkBeam, 0.05)
		Kit.stick(model, f, v(-w / 2, 0.95, face), v(w / 2, 0.95, face), 0.35, beam, "beam")
		local railY = fh * 0.55
		local door = spec.door
		if door then
			Kit.stick(model, f, v(-w / 2, railY, face), v(door - 1.6, railY, face), 0.3, beam, "beam")
			Kit.stick(model, f, v(door + 1.6, railY, face), v(w / 2, railY, face), 0.3, beam, "beam")
			Kit.block(
				model,
				at(door, 0.9 + 2.6, face - 0.02),
				v(2.4, 5.2, 0.25),
				vary(T.planks, 0.06),
				"planks",
				"Door"
			)
			for _, y in { 2, 4.8 } do
				Kit.block(model, at(door, y, face - 0.16), v(2.2, 0.2, 0.06), T.iron, "iron", "Strap", true)
			end
			for _, s in { -1, 1 } do
				Kit.stick(
					model,
					f,
					v(door + s * 1.4, 0.9, face - 0.05),
					v(door + s * 1.4, 6.4, face - 0.05),
					0.35,
					beam,
					"beam"
				)
			end
			Kit.stick(model, f, v(door - 1.8, 6.4, face - 0.05), v(door + 1.8, 6.4, face - 0.05), 0.35, beam, "beam")
			Kit.block(
				model,
				at(door, 0.225, frontZ - 0.9),
				v(3.2, 0.45, 1),
				vary(T.flagstone, 0.05),
				"flagstone",
				"Step"
			)
		else
			Kit.stick(model, f, v(-w / 2, railY, face), v(w / 2, railY, face), 0.3, beam, "beam")
		end
		-- Braces in the end bays.
		for _, s in { -1, 1 } do
			local x = s * (w / 2 - 0.4)
			Kit.stick(model, f, v(x, 0.95, face), v(x - s * 2.4, railY, face), 0.3, beam, "beam")
		end
		for _, x in spec.windows or {} do
			shutteredWindow(model, f, x, railY + 1.3, face, x == spec.litWindow)
		end
	else
		Kit.block(model, at(0, 0.06, -inner / 2), v(w - 0.6, 0.12, inner), vary(T.dirt, 0.05), "dirt", "Floor", true)
	end
	return model
end

-- A lantern hung from a beam at `top` (world), with a light.
local function hangingLantern(model: Model, top: Vector3)
	Kit.rod(model, top, top - v(0, 1, 0), 0.08, T.iron, "iron")
	Kit.block(model, CFrame.new(top - v(0, 1.05, 0)), v(0.7, 0.18, 0.7), T.iron, "iron", "LanternCap", true)
	local glass = Kit.glow(model, CFrame.new(top - v(0, 1.5, 0)), v(0.5, 0.65, 0.5), Kit.glowColor, "LanternGlow")
	Build.light(glass, 14, 1, Build.colors.windowGlow)
end

local function stables(map: Folder)
	local f = CFrame.lookAt(v(48, 0, 64), v(48, 0, 63))
	local model = shed(map, {
		name = "Stables",
		frame = f,
		width = 24,
		depth = 8,
		backHeight = 12,
		frontHeight = 7.5,
		roof = "thatch",
		bays = 4,
		front = "open",
	})
	local function at(x: number, y: number, z: number): CFrame
		return f * CFrame.new(x, y, z)
	end
	for _, x in { -6, 0, 6 } do
		Kit.block(model, at(x, 2.2, -3.8), v(0.3, 4.4, 6.6), vary(T.planks, 0.06), "planks", "StallBoard")
	end
	Kit.block(model, at(0, 2.6, -0.9), v(23, 1.2, 1.4), vary(T.planks, 0.06), "planks", "Manger")
	Kit.block(model, at(0, 3.3, -0.9), v(22.6, 0.4, 1.1), vary(T.thatch, 0.06), "thatch", "MangerHay", true)
	for _, p in { v(-9, 0.6, -3.2), v(3, 0.6, -2.6) } do
		Kit.wedge(model, at(p.X, p.Y, p.Z), v(2.8, 1.2, 2.4), vary(T.thatch, 0.08), "thatch", "LooseHay", true)
	end
	Kit.block(model, at(0, 4.7, -4.6), v(1.4, 0.6, 1.6), vary(T.leather, 0.06), "leather", "Saddle", true)
	Kit.block(model, at(0, 4.35, -4.6), v(1.7, 0.1, 1.9), vary(Kit.dyes[1], 0.06), "wool", "SaddleCloth", true)
	Props.build("bucket", model, at(-3, 0, -5.6), "ravenhold")
	Props.build("bale", model, at(9, 0, -4.2) * CFrame.Angles(0, 0.2, 0), "ravenhold")
	-- Hung from the rafter at x = 2.34 (rafters every 2.34 from -11.7).
	hangingLantern(model, f:PointToWorldSpace(v(2.34, 8.7, -6.8)))
	-- A water trough out front (a prop: walked around, not into).
	local trough = Build.model("Trough", model)
	Kit.block(trough, at(6, 0.6, -9.5), v(3.6, 1.2, 1.4), vary(T.planks, 0.06), "planks", "Trough", true)
	local water = Kit.block(trough, at(6, 1.12, -9.5), v(3.2, 0.1, 1), T.water, "rock", "Water", true)
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	Kit.settle(trough)
end

local function hayShed(map: Folder)
	local f = CFrame.lookAt(v(64, 0, 15.5), v(63, 0, 15.5))
	local model = shed(map, {
		name = "HayShed",
		frame = f,
		width = 18,
		depth = 8,
		backHeight = 11,
		frontHeight = 7,
		roof = "slateRoof",
		bays = 2,
		front = "open",
	})
	-- The hay stacks inside are courtyard clutter (WorldPlan); add sacks.
	Props.build("sacks", model, f * CFrame.new(-6.5, 0, -2), "ravenhold")
end

local function store(map: Folder)
	local f = CFrame.lookAt(v(-64, 0, -13), v(-63, 0, -13))
	local model = shed(map, {
		name = "Store",
		frame = f,
		width = 16,
		depth = 7,
		backHeight = 11,
		frontHeight = 7,
		roof = "slateRoof",
		bays = 2,
		front = "open",
	})
	Props.build("sacks", model, f * CFrame.new(5, 0, -2.5), "ravenhold")
	Props.build("crate", model, f * CFrame.new(-6.5, 0, -2) * CFrame.Angles(0, 0.2, 0), "ravenhold")
end

local function bakehouse(map: Folder)
	local f = CFrame.lookAt(v(-49, 0, 64), v(-49, 0, 63))
	local model = shed(map, {
		name = "Bakehouse",
		frame = f,
		width = 26,
		depth = 9,
		backHeight = 13,
		frontHeight = 8,
		roof = "slateRoof",
		bays = 4,
		front = "wall",
		door = 4,
		windows = { -9.5, 10 }, -- between the posts at -12.6, -6.3 and 6.3, 12.6
		litWindow = -9.5,
	})
	local stack =
		Kit.block(model, f * CFrame.new(-9, 13, -2), v(2.6, 10, 2.6), vary(T.rubble, 0.05), "rubble", "Chimney")
	Kit.block(model, f * CFrame.new(-9, 18.2, -2), v(3.2, 0.4, 3.2), vary(T.flagstone, 0.05), "flagstone", "ChimneyCap")
	Build.smoke(stack, 3, 0.12)
	-- A domed bread oven in the yard, glowing at the mouth, and its firewood.
	local oven = v(-58, 0, 51)
	local yard = Build.model("Oven", model)
	Kit.drum(yard, CFrame.new(oven + v(0, 0.7, 0)), 1.4, 2.6, vary(T.rubble, 0.05), "rubble", "OvenBase", true)
	Kit.ball(yard, CFrame.new(oven + v(0, 1.2, 0)), 4.8, vary(T.rubble, 0.05), "rubble", "OvenDome", true)
	Kit.drum(yard, CFrame.new(oven + v(0.6, 3.9, 0.6)), 1.4, 0.35, vary(T.rubble, 0.05), "rubble", "OvenFlue", true)
	Kit.block(
		yard,
		CFrame.new(oven + v(0, 1.4, -2.35)),
		v(1.6, 1.4, 0.5),
		vary(T.ashlar, 0.05),
		"ashlar",
		"OvenMouth",
		true
	)
	local mouth =
		Kit.block(yard, CFrame.new(oven + v(0, 1.25, -2.62)), v(1, 0.9, 0.1), T.soot, "rock", "OvenDark", true)
	mouth.Material = Enum.Material.Slate
	local embers = Kit.glow(yard, CFrame.new(oven + v(0, 0.95, -2.6)), v(0.8, 0.25, 0.1), Kit.emberColor, "OvenEmbers")
	Build.light(embers, 10, 1.2)
	Kit.settle(yard)
	Props.build("woodpile", model, CFrame.new(-51, 0, 51), "ravenhold")
end

local function guardShelter(map: Folder)
	local f = CFrame.lookAt(v(21, 0, -44), v(21, 0, -43))
	local model = shed(map, {
		name = "GuardShelter",
		frame = f,
		width = 14,
		depth = 6,
		backHeight = 11,
		frontHeight = 7,
		roof = "slateRoof",
		bays = 2,
		front = "open",
	})
	-- Bench (x -6.7..-2.3), rack (x -1..4.4 with its shield), barrel (x 4.5..6.6).
	Props.build("weaponRack", model, f * CFrame.new(1.4, 0, -1.6), "ravenhold")
	Props.build("bench", model, f * CFrame.new(-4.5, 0, -2.4) * CFrame.Angles(0, math.pi / 2, 0), "ravenhold")
	Props.build("barrel", model, f * CFrame.new(5.6, 0, -4), "ravenhold")
	local colors = Kit.heraldry.ravenhold
	for _, x in { -4.5, -2.2, 5.6 } do
		local shield = f * CFrame.new(x, 4.6, -0.12) * CFrame.Angles(0, math.pi / 2, 0)
		Kit.cylinder(model, shield, v(0.2, 2.3, 2.3), colors.main, "planks", "Shield", true)
		Kit.ball(model, shield * CFrame.new(0.15, 0, 0), 0.6, colors.accent, "iron", "Boss", true)
	end
end

-- A small thatched woodshed on the north wall, stacked with split logs, and
-- a chopping block with an axe in it under the eave. It stands in
-- CourtyardPlan.WOODSHED, between the sally port's east torch and the barrels.
local function woodshed(map: Folder)
	local B = Plan.WOODSHED
	local x = (B.minX + B.maxX) / 2
	local f = CFrame.lookAt(v(x, 0, B.minZ), v(x, 0, B.minZ + 1)) -- local X is world -X
	local model = shed(map, {
		name = "Woodshed",
		frame = f,
		width = B.maxX - B.minX,
		depth = 4.6,
		backHeight = 9,
		frontHeight = 6.2,
		roof = "thatch",
		bays = 1,
		front = "open",
	})
	local wood = Build.model("Firewood", model)
	CK.logStack(wood, f * CFrame.new(0, 0, -0.3), 3.8, 4, 5)
	local block = f * CFrame.new(1.4, 0, -5)
	Kit.drum(wood, block * CFrame.new(0, 0.5, 0), 1, 0.55, vary(T.bark, 0.08), "bark", "ChoppingBlock")
	Kit.block(wood, block * CFrame.new(0, 1.1, 0.1), v(0.1, 0.35, 0.55), T.iron, "iron", "AxeHead")
	Kit.stick(wood, block, v(0, 1.2, 0.3), v(0.3, 1.9, 1.5), 0.13, vary(T.beam, 0.08), "beam", true)
	for i, z in { -0.2, 0.6 } do
		Kit.cylinder(
			wood,
			block * CFrame.new(-1.2, 0.3, z) * CFrame.Angles(0, 0.4 * i, 0),
			v(1.1, 0.6, 0.6),
			vary(T.bark, 0.12),
			"bark",
			"SplitLog"
		)
	end
	Kit.settle(wood)
end

function Sheds.build(map: Folder)
	stables(map)
	hayShed(map)
	store(map)
	task.wait()
	bakehouse(map)
	guardShelter(map)
	woodshed(map)
end

return Sheds
