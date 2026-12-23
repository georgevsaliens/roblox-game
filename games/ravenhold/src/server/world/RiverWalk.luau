--!strict
-- The other ways along the river. The west cliff shelters a boardwalk
-- behind the spray. East of the main span a miller's bridge joins the fields.
local Valley = require(game:GetService("ReplicatedStorage").Shared.logic.Valley)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.OutsideKit)
local CK = require(script.Parent.CourtyardKit)
local Trees = require(script.Parent.OutsideTrees)
local Ground = require(script.Parent.Ground)

local RiverWalk = {}
local v = Vector3.new
local rgb = Color3.fromRGB
local wood = rgb(85, 69, 55)
local oak = rgb(124, 113, 98)
local iron = rgb(122, 116, 108)
local spray = rgb(197, 213, 208)

-- A trestle with alternating diagonal braces. Local -Z leads across.
local function trestle(m: Model, frame: CFrame, bays: number, bothRails: boolean)
	local length = bays * 8
	Kit.block(m, "planks", v(8, 0.54, length), frame * CFrame.new(0, 0.13, 0), oak)
	for _, s in { -1, 1 } do
		local x = s * 3.65
		local rail = bothRails or s == 1
		Kit.block(m, "beam", v(0.6, 0.8, length), frame * CFrame.new(x, -0.54, 0), wood)
		for i = 0, bays do
			local z = i * 8 - length / 2
			local h = if rail then 3.2 else 0.5
			Kit.drum(m, "beam", h + 14, 0.68, frame * CFrame.new(x, (h - 14) / 2, z), wood)
			if rail then
				Kit.drum(m, "iron", 0.2, 0.72, frame * CFrame.new(x, 2.95, z), iron, "decor")
				if i < bays then
					Kit.block(m, "beam", v(0.28, 0.35, 8), frame * CFrame.new(x, 2.65, z + 4), wood)
					Kit.beam(m, frame * v(x, -4, z), frame * v(x, -0.6, z + 5), 0.42, "beam", wood, "shade")
				end
			end
		end
	end
end

-- Runoff leaves the ledge horizontally and turns vertical in free fall.
-- Each sheet has its own tangent and width. Spray drifts up from the pool.
local function falls(map: Folder)
	local m = Build.model("Veil Falls", map)
	local rng = Random.new(146)
	local lip = v(-193, 57, -113)
	local anchor = Kit.block(m, "rock", v(20, 3, 10), CFrame.new(lip - v(0, 2, -4)), rgb(71, 75, 71), "shade")
	anchor.Transparency = 1
	anchor.CastShadow = false
	local function attachment(at: Vector3, axis: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Position = at - anchor.Position
		a.Axis = axis
		a.SecondaryAxis = Vector3.xAxis
		a.Parent = anchor
		return a
	end
	for i = -9, 9 do
		local x = i * 1.05
		local drop = rng:NextNumber(19, 26)
		local start = lip + v(x, rng:NextNumber(-1, 0.3), rng:NextNumber(4, 6))
		local pool = v(lip.X + x * 1.25, Ground.WATER_Y - 0.4, lip.Z - drop)
		local sheet = Instance.new("Beam")
		sheet.Attachment0 = attachment(start, -Vector3.zAxis)
		sheet.Attachment1 = attachment(pool, -Vector3.yAxis)
		sheet.CurveSize0 = drop * 0.65
		sheet.CurveSize1 = 31
		sheet.Width0 = rng:NextNumber(3.6, 9.5)
		sheet.Width1 = sheet.Width0 * 1.7
		sheet.Color = ColorSequence.new(rgb(87, 123, 128), spray)
		sheet.LightInfluence = 0.35
		sheet.Transparency = NumberSequence.new(rng:NextNumber(0.03, 0.17), 0.22)
		sheet.Segments = 18
		sheet.Texture = "rbxasset://textures/particles/smoke_main.dds"
		sheet.TextureLength = rng:NextNumber(28, 63)
		sheet.TextureSpeed = rng:NextNumber(26, 42) / sheet.TextureLength

		sheet.Parent = anchor
		if i % 4 == 0 then
			local mist = Instance.new("ParticleEmitter")
			mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
			mist.Color = ColorSequence.new(spray)
			mist.Rate = 22
			mist.Lifetime = NumberRange.new(1.1, 2.2)
			mist.Speed = NumberRange.new(4, 9)
			mist.SpreadAngle = Vector2.new(45, 45)
			mist.Transparency = NumberSequence.new(0.28, 1)
			mist.Size = NumberSequence.new(8, 16)
			mist.Parent = sheet.Attachment1
		end
	end
	-- A shelf of large rock outcrops, then smaller blocks at water level.
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			local shoulder = CFrame.new(lip.X + s * (11 + i * 3.5), 48 - i * 1.4, -107 + i * 0.4)
				* CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			Kit.asset("Boulder", m, shoulder, rng:NextNumber(9, 13), false)
		end
		for i = 0, 6 do
			local x = lip.X + s * (15 + i * 5)
			local h = Ground.heightAt(x, -103)
			local at = CFrame.new(x, h - 5, -103) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
			Kit.asset("Boulder", m, at, rng:NextNumber(4, 8), false)
			Kit.asset("Bush", m, at * CFrame.new(0, 3, 0), rng:NextNumber(4, 8), false)
			if i > 0 then
				local bank = CFrame.new(x, Ground.heightAt(x, -117) - 1.5, -117)
				Kit.asset("Boulder", m, bank, rng:NextNumber(3, 6), false)
				Kit.asset("Bush", m, bank * CFrame.new(2, 1.1, 0), rng:NextNumber(3, 6), false)
			end
			Kit.rock(m, x, -133 - i % 3 * 2, 3 + i % 4, i, false)
		end
		Kit.lantern(m, CFrame.new(lip.X + s * 20, 3.8, -126.65), 16)
	end
	trestle(m, CFrame.new(-193, 0, -123) * CFrame.Angles(0, math.pi / 2, 0), 10, false)
end

local function mill(map: Folder)
	local m = Build.model("Mill Crossing", map)
	local x = Valley.MILL_X
	trestle(m, CFrame.new(x, 0, -144), 6, true)
	for _, z in { -160, -128 } do
		Kit.lantern(m, CFrame.new(x - 3.65, 3.8, z), 15)
	end
	CK.house(m, {
		name = "Gristmill",
		frame = CFrame.new(x + 22, 0, -115),
		width = 26,
		depth = 19,
		ground = 9,
		upper = 9,
		jetty = 1.1,
		pitch = 43,
		bays = 4,
		leftSide = true,
		rightSide = true,
		doors = { -8 },
		groundWindows = { 0, 8 },
		upperWindows = { -9, -3, 3, 9 },
		sideWindows = true,
		chimneys = { v(7, 1, 1) },
	})
	-- The axle runs into the lower floor. Twin rims share a row of floats.
	local hub = CFrame.new(x + 23, 4, -132)
	Kit.piece(
		m,
		"cylinder",
		"beam",
		v(13, 1.6, 1.6),
		hub * CFrame.new(0, 0, 4) * CFrame.Angles(0, math.pi / 2, 0),
		wood
	)
	for i = 0, 19 do
		local f = hub * CFrame.Angles(0, 0, i * math.pi / 10)
		for _, s in { -1, 1 } do
			Kit.block(m, "beam", v(2.8, 0.55, 0.42), f * CFrame.new(0, 8.4, s * 1.65), wood)
			if i % 2 == 0 then
				Kit.block(m, "beam", v(0.43, 8.4, 0.38), f * CFrame.new(0, 4.2, s * 1.65), wood)
			end
		end
		Kit.block(m, "planks", v(0.32, 1.8, 4), f * CFrame.new(0, 8.9, 0), oak)
	end
	Kit.piece(m, "cylinder", "iron", v(4.6, 2.7, 2.7), hub * CFrame.Angles(0, math.pi / 2, 0), iron)
	Kit.block(m, "planks", v(12, 0.55, 9), CFrame.new(168, 0.05, -128), oak)
	for _, px in { 164, 172 } do
		Kit.drum(m, "beam", 16, 0.88, CFrame.new(px, -6, -132), wood)
	end
	Kit.asset("SackPile", m, CFrame.new(170, 0.32, -131), 2.7, false)
	Kit.asset("HandCart", m, CFrame.new(162, 0, -107) * CFrame.Angles(0, 0.65, 0), 4, false)
	Trees.oakAt(m, 151, -103, 32)
	Trees.oakAt(m, 202, -116, 27)
end

function RiverWalk.build(map: Folder)
	falls(map)
	mill(map)
end
return RiverWalk
