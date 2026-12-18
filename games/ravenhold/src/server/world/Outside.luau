--!strict
-- Everything outside the walls but the bridge: the field's edge stones and
-- anti-cavalry stakes, the forest of part-built pines and oaks with rocks and
-- undergrowth, and the Black Banner's two war camps. Every position comes from
-- WorldPlan, whose spec proves none of it lands on a road, the field, a camp's
-- spawn circle or another gameplay spot.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Props = require(script.Parent.Props)

local Outside = {}

local M = Enum.Material

local PINE_GREENS = { Build.rgb(46, 66, 40), Build.rgb(38, 58, 38), Build.rgb(54, 72, 44), Build.rgb(42, 62, 46) }
local OAK_GREENS = {
	Build.rgb(76, 98, 46),
	Build.rgb(88, 106, 50),
	Build.rgb(66, 90, 44),
	Build.rgb(112, 112, 52), -- a touch of late-summer yellow
}
local BARK = { Build.rgb(84, 64, 48), Build.rgb(72, 56, 44), Build.rgb(96, 76, 58) }

-- Foliage: people walk under and through it, and it never blocks a raycast.
local function leaves(parent: Instance, spec: Build.Spec, ball: boolean)
	local part = if ball then Build.ball(parent, spec) else Build.part(parent, spec)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- A trunk you bump into, slightly tilted.
local function trunk(parent: Instance, base: CFrame, height: number, radius: number)
	Build.cylinder(parent, {
		name = "Trunk",
		size = Vector3.new(height + 1, radius * 2, radius * 2),
		cframe = base * CFrame.new(0, height / 2 - 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color = Build.vary(Build.pick(BARK), 0.08),
		material = M.Wood,
	}).CanTouch =
		false
end

-- A pine: a straight trunk and tiers of needles narrowing to a point.
local function pine(parent: Instance, base: CFrame, s: number)
	trunk(parent, base, 11 * s, 0.6 * s)
	local green = Build.pick(PINE_GREENS)
	for k = 0, 4 do
		local width = (9.5 - 1.7 * k) * s
		leaves(parent, {
			name = "Needles",
			size = Vector3.new(width, 2.8 * s, width),
			cframe = base
				* CFrame.new(0, (4 + 2.5 * k) * s, 0)
				* CFrame.Angles(Build.random:NextNumber(-0.06, 0.06), k * 0.55, Build.random:NextNumber(-0.06, 0.06)),
			color = Build.vary(green, 0.07),
			material = M.LeafyGrass,
		}, false)
	end
	leaves(parent, {
		name = "Needles",
		size = Vector3.new(1.4 * s, 3 * s, 1.4 * s),
		cframe = base * CFrame.new(0, 16.6 * s, 0) * CFrame.Angles(0, 0.4, 0),
		color = Build.vary(green, 0.07),
		material = M.LeafyGrass,
	}, false)
end

-- An oak: a stout trunk, two boughs and a crown of rounded leaf masses.
local function oak(parent: Instance, base: CFrame, s: number)
	trunk(parent, base, 8 * s, 0.8 * s)
	local crown = base * CFrame.new(0, 10 * s, 0)
	for _, side in { -1, 1 } do
		Build.beam(
			parent,
			base:PointToWorldSpace(Vector3.new(0, 6 * s, 0)),
			base:PointToWorldSpace(Vector3.new(side * 3.2 * s, 9.5 * s, side * 0.8 * s)),
			0.55 * s,
			Build.pick(BARK),
			M.Wood,
			true
		)
	end
	local green = Build.pick(OAK_GREENS)
	local masses = {
		{ Vector3.new(0, 0.5, 0), 6.5 },
		{ Vector3.new(3.4, -0.6, 1), 4.6 },
		{ Vector3.new(-3.2, -0.4, -1.2), 4.8 },
		{ Vector3.new(0.6, 2.6, -1.6), 4.2 },
	}
	for _, mass in masses do
		local offset, radius = mass[1] :: Vector3, mass[2] :: number
		local d = radius * 2 * s
		leaves(parent, {
			name = "Leaves",
			size = Vector3.new(d, d * 0.85, d),
			cframe = crown * CFrame.new(offset * s),
			color = Build.vary(green, 0.08),
			material = M.LeafyGrass,
		}, true)
	end
end

local function forest(map: Folder)
	local model = Build.model("Forest", map)
	for _, spot in WorldPlan.treeSpots() do
		local y = Ground.heightAt(spot.x, spot.z)
		local tilt = (spot.size - 1) * 0.1
		local base = CFrame.new(spot.x, y, spot.z) * CFrame.Angles(tilt, spot.yaw, -tilt)
		local tree = Build.model(if spot.kind == "pine" then "Pine" else "Oak", model)
		if spot.kind == "pine" then
			pine(tree, base, spot.size)
		else
			oak(tree, base, spot.size)
		end
		-- Undergrowth: a low bush beside some trees.
		if spot.size > 1.05 then
			local bx, bz = spot.x + math.cos(spot.yaw) * 6, spot.z + math.sin(spot.yaw) * 6
			local d = 3 + spot.size * 2
			leaves(tree, {
				name = "Bush",
				size = Vector3.new(d, d * 0.6, d),
				cframe = CFrame.new(bx, Ground.heightAt(bx, bz) + d * 0.15, bz),
				color = Build.vary(Build.pick(OAK_GREENS), 0.1),
				material = M.LeafyGrass,
			}, true)
		end
	end
	local rocks = Build.model("Rocks", map)
	for _, spot in WorldPlan.rockSpots() do
		local y = Ground.heightAt(spot.x, spot.z)
		Props.rock(
			rocks,
			CFrame.new(spot.x, y - spot.size * 0.2, spot.z) * CFrame.Angles(0, spot.yaw, 0),
			spot.size * 2
		)
	end
end

local function field(map: Folder)
	local model = Build.model("Field", map)
	for _, spot in WorldPlan.FIELD_PROPS do
		Props.build(spot.kind, model, CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, spot.yaw, 0), "ravenhold")
	end
end

local function camp(map: Folder, name: "west" | "east")
	local model = Build.model(if name == "west" then "CampWest" else "CampEast", map)
	for _, spot in WorldPlan.campProps(name) do
		local y = Ground.heightAt(spot.x, spot.z)
		Props.build(spot.kind, model, CFrame.new(spot.x, y, spot.z) * CFrame.Angles(0, spot.yaw, 0), "invader")
	end
end

function Outside.build(map: Folder)
	field(map)
	camp(map, "west")
	camp(map, "east")
	task.wait()
	forest(map)
end

return Outside
