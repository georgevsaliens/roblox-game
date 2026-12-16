--!strict
-- The edge of the world: a ring of big snow-capped mountains (crossed gable ridges
-- of wedges, 50-110 studs tall) and a row of snowy pines in front of them, all
-- outside the invisible walls at +-200 (between 200 and about 245). Nothing here
-- is reachable; it is only there so the horizon is scenery, not void.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)

local V = Vector3.new

local Mountains = {}

local CAP = 0.42 -- the share of the height that is snow

-- A gable ridge: two wedges back to back, ridge along local x, with a snow cap.
local function ridge(
	parent: Instance,
	cx: number,
	cz: number,
	yaw: number,
	length: number,
	depth: number,
	height: number
)
	local origin = Build.at(cx, 0, cz, yaw)
	local half = depth / 2
	Build.wedge(parent, origin * CFrame.new(0, height / 2, -half / 2), V(length, height, half), Kit.ROCK)
	Build.wedge(
		parent,
		origin * CFrame.new(0, height / 2, half / 2) * CFrame.Angles(0, math.pi, 0),
		V(length, height, half),
		Kit.ROCK
	)
	-- Snow: the same slope on the upper part, lifted half a stud so it never z-fights.
	local capH, capRun = height * CAP, half * CAP
	local capY = height - capH / 2 + 0.5
	local size = V(length * 0.7, capH, capRun)
	Build.wedge(parent, origin * CFrame.new(0, capY, -capRun / 2), size, Kit.SNOW)
	Build.wedge(parent, origin * CFrame.new(0, capY, capRun / 2) * CFrame.Angles(0, math.pi, 0), size, Kit.SNOW)
end

local function mountain(parent: Instance, x: number, z: number, alongX: boolean, rng: Random)
	local height = rng:NextNumber(52, 108)
	local length = rng:NextNumber(70, 105)
	local depth = rng:NextNumber(38, 46)
	local yaw = if alongX then 0 else 90
	ridge(parent, x, z, yaw, length, depth, height)
	-- A shorter ridge across it makes a peak.
	local length2 = rng:NextNumber(44, 62)
	ridge(parent, x, z, yaw + 90, length2, rng:NextNumber(30, 40), height * 0.78)
end

function Mountains.build(parent: Instance)
	local area = Build.model("Mountains", parent)
	local rng = Random.new(1207)
	local rock = Build.model("Ranges", area)
	for side = 1, 4 do
		for i = -5, 5 do
			local along = i * 44 + rng:NextNumber(-8, 8)
			local offset = 224 + rng:NextNumber(0, 6)
			if side == 1 then
				mountain(rock, along, -offset, true, rng)
			elseif side == 2 then
				mountain(rock, along, offset, true, rng)
			elseif side == 3 then
				mountain(rock, -offset, along, false, rng)
			else
				mountain(rock, offset, along, false, rng)
			end
		end
	end
	-- Pines in front of the mountains, just beyond the walls.
	local trees = Build.model("EdgePines", area)
	for side = 1, 4 do
		local along = -234
		while along < 234 do
			along += rng:NextNumber(9, 13)
			local offset = rng:NextNumber(203, 214)
			local scale = rng:NextNumber(0.9, 1.5)
			if side == 1 then
				Kit.pineLite(trees, along, -offset, scale)
			elseif side == 2 then
				Kit.pineLite(trees, along, offset, scale)
			elseif side == 3 then
				Kit.pineLite(trees, -offset, along, scale)
			else
				Kit.pineLite(trees, offset, along, scale)
			end
		end
	end
end

return Mountains
