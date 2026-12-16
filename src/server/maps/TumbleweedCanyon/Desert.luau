--!strict
-- The open desert between the landmarks: cacti, tumbleweeds, dry bushes, bones,
-- broken wagons, a corral and drifting dust. Everything is placed at random on
-- free ground (Layout.isFree), in clumps so it reads as natural. Returns the few
-- target spots that stand alone in the open.

local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Props = require(script.Parent.Props)

local C = Build.COLORS
local M = Enum.Material

local Desert = {}

local BONE = Color3.fromRGB(240, 230, 200)

-- Pick a free spot near (cx, cz) within `spread`; nil after a few tries.
local function nearFree(cx: number, cz: number, spread: number): (number?, number?)
	local rng = Kit.rng
	for _ = 1, 6 do
		local x = cx + rng:NextNumber(-spread, spread)
		local z = cz + rng:NextNumber(-spread, spread)
		if Layout.isFree(x, z, 3) then
			return x, z
		end
	end
	return nil, nil
end

local function plants(parent: Instance)
	local c = Kit.ctx(Build.model("Plants", parent), 0, 0)
	local rng = Kit.rng
	for _ = 1, 64 do
		local cx, cz = rng:NextNumber(-186, 186), rng:NextNumber(-186, 186)
		if Layout.isFree(cx, cz, 4) then
			local kind = rng:NextNumber()
			for _ = 1, rng:NextInteger(2, 4) do
				local x, z = nearFree(cx, cz, 14)
				if x and z then
					if kind < 0.45 then
						Props.cactus(c, x, z, rng:NextNumber(6, 12))
					elseif kind < 0.7 then
						Props.barrelCactus(c, x, z)
						Props.dryBush(c, x + 3, z + 2)
					else
						Props.dryBush(c, x, z)
						Props.tumbleweed(c, x + 2, z - 3, rng:NextNumber(2, 3.4))
					end
				end
			end
		end
	end
	for _ = 1, 70 do
		local x, z = rng:NextNumber(-190, 190), rng:NextNumber(-190, 190)
		if Layout.isFree(x, z, 2) then
			Props.tumbleweed(c, x, z, rng:NextNumber(1.6, 3.6))
		end
	end
	for _ = 1, 40 do
		local x, z = rng:NextNumber(-190, 190), rng:NextNumber(-190, 190)
		if Layout.isFree(x, z, 2) then
			Props.dryBush(c, x, z)
		end
	end
end

local function bones(parent: Instance)
	local c = Kit.ctx(Build.model("Bones", parent), 0, 0)
	local rng = Kit.rng
	for _ = 1, 9 do
		local x, z = rng:NextNumber(-185, 185), rng:NextNumber(-185, 185)
		if Layout.isFree(x, z, 3) then
			local yaw = rng:NextNumber(0, 360)
			-- A cow skull: dome, snout and two horns.
			Kit.ghost(Kit.tilt(c, x, 0.7, z, 1.8, 1.4, 2.4, 0, yaw, 0, BONE, M.SmoothPlastic))
			Kit.ghost(Kit.tilt(c, x, 0.5, z, 1.2, 0.9, 1.4, 0, yaw, 0, BONE, M.SmoothPlastic))
			for _, side in { -1, 1 } do
				local at = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(side * 1.2, 1.3, 0.2)
				Kit.ghost(
					Kit.tilt(c, x + at.X, at.Y, z + at.Z, 0.4, 1.4, 0.4, 0, yaw, side * 40, BONE, M.SmoothPlastic)
				)
			end
			Kit.ghost(Kit.tilt(c, x + 3, 0.3, z + 1, 0.5, 0.4, 3.2, 0, yaw + 30, 0, BONE, M.SmoothPlastic))
		end
	end
end

local function brokenWagon(parent: Instance, x: number, z: number, yaw: number)
	local c = Kit.ctx(Build.model("Broken wagon", parent), x, z, yaw)
	Kit.box(c, 0, 1.4, 0, 5, 0.5, 8, Props.PLANK, M.Wood)
	Kit.box(c, 2.4, 1.9, 0, 0.4, 2, 8, Props.PLANK_DARK, M.Wood)
	Kit.box(c, -2.4, 1.9, 0, 0.4, 2, 8, Props.PLANK_DARK, M.Wood)
	Kit.ghost(Kit.box(c, 0, 1.9, -3.8, 5, 2, 0.4, Props.PLANK_DARK, M.Wood))
	for i = 0, 3 do
		Kit.ghost(Kit.tilt(c, 0, 4.4, -3 + i * 2, 5.2, 0.3, 0.4, 0, 0, 0, Props.PLANK_DARK, M.Wood))
	end
	Kit.cylX(c, 3, 2.1, 2.4, 0.5, 4.2, Props.PLANK_DARK, M.Wood).CanCollide = false
	Kit.cylX(c, -3, 1.2, -2.4, 0.5, 4.2, Props.PLANK_DARK, M.Wood).CanCollide = false
	Kit.ghost(Kit.beam(c, Vector3.new(0, 1.8, 4), Vector3.new(0.6, 1, 10), 0.5, Props.PLANK_DARK, M.Wood))
	Props.crate(c, -1, -2, 2.2, 1.9)
	Props.barrel(c, 1.2, 1.5, 1.9)
end

local function corral(parent: Instance)
	local c = Kit.ctx(Build.model("Corral", parent), 0, 0)
	-- Behind the blacksmith: a rail fence square with hay and a horse inside.
	Props.fence(c, -94, 32, -94, 42)
	Props.fence(c, -94, 42, -80, 42)
	Props.fence(c, -80, 42, -80, 32)
	Props.hay(c, -91, 39, 20)
	Props.horse(c, -86, 37, 40, Color3.fromRGB(240, 236, 226), Color3.fromRGB(90, 70, 56))
	-- A fence in front of the mine yard and along the north street edge.
	Props.fence(c, -20, -100, 10, -100)
	Props.fence(c, 50, -100, 80, -100)
end

-- Soft drifting dust: a few emitters low over the plain with a gentle push.
local function dust(parent: Instance)
	local model = Build.model("Dust", parent)
	for i, p in { { -90, -60 }, { 80, -40 }, { 20, 80 }, { 130, 20 }, { -130, 30 }, { -20, -100 } } do
		local part = Kit.ghost(Build.block(model, CFrame.new(p[1], 6, p[2]), Vector3.new(60, 1, 60), C.sand))
		part.Transparency = 1
		part.CanQuery = false
		part.CanTouch = false
		part.Name = `Dust{i}`
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 3
		emitter.Lifetime = NumberRange.new(6, 9)
		emitter.Speed = NumberRange.new(4, 7)
		emitter.SpreadAngle = Vector2.new(20, 5)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 14) })
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.88),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Color = ColorSequence.new(Color3.fromRGB(226, 190, 140))
		emitter.EmissionDirection = Enum.NormalId.Right
		emitter.Parent = part
	end
end

function Desert.build(parent: Model): { Build.Spot }
	local area = Build.model("Desert", parent)
	local spots: { Build.Spot } = {}
	plants(area)
	bones(area)
	corral(area)
	for _, w in { { -20, -66, 30 }, { 120, 22, -50 }, { -40, 100, 80 } } do
		brokenWagon(area, w[1], w[2], w[3])
	end
	dust(area)
	-- Targets standing alone in the open: cover behind rocks and wagons.
	Kit.spot(spots, "Common", 118, 4.6, 8, 160, 8, true, nil)
	Kit.spot(spots, "Common", -60, 4.6, -52, -60, 0, true, nil)
	return spots
end

return Desert
