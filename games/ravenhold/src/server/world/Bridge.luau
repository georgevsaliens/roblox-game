--!strict
-- The stone bridge over the river, filling MapLayout.BRIDGE: a flat paved deck
-- with its top at BRIDGE_DECK_Y, low parapets with limestone coping, solid
-- abutments on both banks, two piers with pointed cutwaters, round arches on
-- both faces, shallow ramps down to the road (Y = 0) at each end, and lamp
-- posts with Ravenhold flags at the castle end. Humanoids walk straight over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Build = require(script.Parent.Build)
local Props = require(script.Parent.Props)

local Bridge = {}

local c = Build.colors
local M = Enum.Material

local B = MapLayout.BRIDGE
local DECK = MapLayout.BRIDGE_DECK_Y
local DECK_BOTTOM = -1.2
local PARAPET = 1.5 -- thickness of each parapet, inside the bridge box
local PARAPET_TOP = DECK + 2.7
local BED = -12
local RIVER = MapLayout.RIVER

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function deck(model: Model)
	local inner = B.maxX - PARAPET
	Build.masonry(model, v(-inner, DECK_BOTTOM, B.minZ), v(inner, DECK, B.maxZ), {
		courses = 1,
		blockLength = 7,
		material = M.Cobblestone,
	})
	for _, side in { -1, 1 } do
		local x0, x1 = side * inner, side * B.maxX
		Build.masonry(model, v(x0, DECK_BOTTOM, B.minZ), v(x1, PARAPET_TOP, B.maxZ), { courses = 1, blockLength = 8 })
		Build.box(
			model,
			v(x0 - side * 0.2, PARAPET_TOP, B.minZ),
			v(x1 + side * 0.2, PARAPET_TOP + 0.4, B.maxZ),
			c.paleStone,
			M.Limestone
		)
	end
	-- Ramps from the deck down to the road at each end.
	local width = inner * 2
	for _, ending in { { B.minZ, -1 }, { B.maxZ, 1 } } do
		local z, out = ending[1], ending[2]
		local centre = v(0, DECK / 2, z + out * 2)
		Build.wedge(model, {
			name = "Ramp",
			size = v(width, DECK, 4),
			cframe = CFrame.lookAt(centre, centre + v(0, 0, out)),
			color = Build.stoneColor(),
			material = M.Cobblestone,
		})
	end
end

local function substructure(model: Model)
	-- Abutments on both banks, under the deck.
	Build.masonry(
		model,
		v(B.minX, BED, B.minZ),
		v(B.maxX, DECK_BOTTOM, RIVER.minZ + 2),
		{ courses = 2, blockLength = 6 }
	)
	Build.masonry(
		model,
		v(B.minX, BED, RIVER.maxZ - 2),
		v(B.maxX, DECK_BOTTOM, B.maxZ),
		{ courses = 2, blockLength = 6 }
	)
	-- Two piers split the water into three equal spans.
	local z0, z1 = RIVER.minZ + 2, RIVER.maxZ - 2
	local pier = 3
	local span = (z1 - z0 - 2 * pier) / 3
	local starts = { z0 + span, z0 + 2 * span + pier }
	for _, pz in starts do
		Build.masonry(model, v(B.minX, BED, pz), v(B.maxX, DECK_BOTTOM, pz + pier), { courses = 2, blockLength = 7 })
		-- Pointed cutwaters facing up and down stream (the river runs along X).
		for _, side in { -1, 1 } do
			Build.part(model, {
				name = "Cutwater",
				size = v(pier / math.sqrt(2), DECK_BOTTOM - BED, pier / math.sqrt(2)),
				cframe = CFrame.new(side * B.maxX, (BED + DECK_BOTTOM) / 2, pz + pier / 2)
					* CFrame.Angles(0, math.pi / 4, 0),
				color = Build.stoneColor(),
				material = M.Cobblestone,
			})
		end
	end
	-- Round arches on both faces of each span.
	local edges = { z0, starts[1], starts[1] + pier, starts[2], starts[2] + pier, z1 }
	for i = 1, 5, 2 do
		local a, b = edges[i], edges[i + 1]
		local radius = (b - a) / 2
		local crownY = DECK_BOTTOM - 0.4
		for _, side in { -1, 1 } do
			local centre =
				CFrame.fromMatrix(v(side * B.maxX, crownY - radius, (a + b) / 2), Vector3.zAxis, Vector3.yAxis)
			Build.arch(model, centre, radius, 1, 0.8, 0, 180, 9, c.paleStone)
		end
	end
end

-- Lamp posts on the parapet line at both ends; the castle end flies flags.
local function lamps(model: Model)
	for _, z in { B.minZ + 1, B.maxZ - 1 } do
		for _, side in { -1, 1 } do
			local x = side * (B.maxX - PARAPET / 2)
			Build.box(
				model,
				v(x - 0.9, DECK_BOTTOM, z - 0.9),
				v(x + 0.9, 4.5, z + 0.9),
				Build.stoneColor(),
				M.Cobblestone
			)
			Build.box(model, v(x - 0.5, 4.5, z - 0.5), v(x + 0.5, 4.8, z + 0.5), c.iron, M.Metal, true)
			local lamp = Build.part(model, {
				name = "Lantern",
				size = v(0.7, 1, 0.7),
				cframe = CFrame.new(x, 5.3, z),
				color = c.windowGlow,
				material = M.Neon,
				transparency = 0.2,
				decor = true,
			})
			Build.box(model, v(x - 0.5, 5.8, z - 0.5), v(x + 0.5, 6.1, z + 0.5), c.iron, M.Metal, true)
			Build.flame(lamp, 1, 14, 1.2)
			if z > B.minZ + 1 then
				Props.flag(model, v(x, 6.1, z), 8, 4, "ravenhold")
			end
		end
	end
end

function Bridge.build(map: Folder)
	local model = Build.model("Bridge", map)
	deck(model)
	substructure(model)
	lamps(model)
end

return Bridge
