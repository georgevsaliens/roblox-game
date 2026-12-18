--!strict
-- Small shapes the courtyard life is made of: firewood stacks, wattle fences,
-- troughs, buckets, baskets, plants, chickens, laundry, straw and puddles.
-- Each takes a frame on the ground (X along the thing, -Z its front) or world
-- points. None of them settles its parts: the caller puts a cluster in a Model
-- and calls Kit.settle on it, so nothing here collides.

local Build = require(script.Parent.Build)
local Kit = require(script.Parent.PropsKit)

local CK = {}

local T = Kit.tint
local v = Kit.v
local vary = Build.vary
local rng = Build.random

CK.greens = { Build.rgb(74, 96, 52), Build.rgb(96, 112, 62), Build.rgb(60, 82, 50), Build.rgb(110, 118, 70) }
CK.mud = Build.rgb(66, 54, 42)

local function between(lo: number, hi: number): number
	return rng:NextNumber(lo, hi)
end
CK.between = between

-- Split logs stacked against a wall: `deep` rows back from the frame's Z = 0
-- toward -Z, `high` layers up, each log about `length` long along X.
function CK.logStack(parent: Instance, f: CFrame, length: number, deep: number, high: number)
	for k = 0, high - 1 do
		for j = 0, deep - 1 do
			local d = between(0.62, 0.8)
			local z = -(0.42 + j * 0.76 + (k % 2) * 0.18)
			Kit.cylinder(
				parent,
				f * CFrame.new(between(-0.15, 0.15), 0.36 + k * 0.7, z) * CFrame.Angles(between(0, 3), 0, 0),
				v(length * between(0.9, 1.03), d, d),
				vary(T.bark, 0.14),
				"bark",
				"Log",
				true
			)
		end
	end
end

-- A wattle hurdle fence from a to b (ground points): hazel weave between
-- stakes, `height` tall, in panels no longer than 3.6.
function CK.wattle(parent: Instance, a: Vector3, b: Vector3, height: number)
	local length = (b - a).Magnitude
	local panels = math.max(1, math.ceil(length / 3.6))
	local frame = CFrame.lookAt(a, b)
	local step = length / panels
	for i = 0, panels do
		local stake = frame * CFrame.new(0, height / 2 + 0.1, -i * step)
		Kit.block(parent, stake, v(0.22, height + 0.2, 0.22), vary(T.bark, 0.1), "bark", "Stake", true)
	end
	for i = 0, panels - 1 do
		local mid = frame * CFrame.new(0, height / 2, -(i + 0.5) * step) * CFrame.Angles(0, 0, between(-0.02, 0.02))
		Kit.block(parent, mid, v(0.14, height * 0.92, step - 0.1), vary(T.bark, 0.12), "bark", "Wattle", true)
	end
end

-- A plank trough of water, `length` along X.
function CK.trough(parent: Instance, f: CFrame, length: number, width: number, height: number)
	Kit.block(
		parent,
		f * CFrame.new(0, height / 2, 0),
		v(length, height, width),
		vary(T.planks, 0.08),
		"planks",
		"Trough"
	)
	local water = Kit.block(
		parent,
		f * CFrame.new(0, height - 0.12, 0),
		v(length - 0.3, 0.06, width - 0.3),
		T.water,
		"rock",
		"Water"
	)
	water.Material = Enum.Material.Glass
	water.MaterialVariant = ""
	water.Reflectance = 0.15
	for _, x in { -length / 2 + 0.3, length / 2 - 0.3 } do
		Kit.block(parent, f * CFrame.new(x, 0.15, 0), v(0.3, 0.3, width + 0.3), vary(T.darkBeam, 0.06), "beam", "Foot")
	end
end

function CK.bucket(parent: Instance, f: CFrame)
	Kit.drum(parent, f * CFrame.new(0, 0.45, 0), 0.9, 0.45, vary(T.planks, 0.1), "planks", "Bucket")
	Kit.drum(parent, f * CFrame.new(0, 0.7, 0), 0.1, 0.48, T.iron, "iron", "Hoop")
end

-- A wicker basket, optionally heaped with something round (cabbages, apples,
-- onions) of this colour.
function CK.basket(parent: Instance, f: CFrame, radius: number, height: number, fill: Color3?)
	Kit.drum(parent, f * CFrame.new(0, height / 2, 0), height, radius, vary(T.thatch, 0.1), "thatch", "Basket")
	Kit.drum(parent, f * CFrame.new(0, height, 0), 0.1, radius + 0.04, vary(T.beam, 0.08), "beam", "Rim")
	if fill then
		local count = if radius > 0.45 then 4 else 2
		for i = 1, count do
			local angle = i * math.pi * 2 / count
			local r = radius * 0.45
			Kit.ball(
				parent,
				f * CFrame.new(math.cos(angle) * r, height + 0.02, math.sin(angle) * r),
				radius * 0.75,
				vary(fill, 0.08),
				"leather",
				"Produce"
			)
		end
	end
end

-- A low leafy plant (herbs, flowers in a window box): a ball of leaves.
function CK.plant(parent: Instance, at: Vector3, size: number, color: Color3?)
	Build.ball(parent, {
		name = "Plant",
		size = Vector3.one * size,
		cframe = CFrame.new(at),
		color = vary(color or Build.pick(CK.greens), 0.08),
		material = Enum.Material.LeafyGrass,
	})
end

-- A hen standing on the ground facing f's -Z.
function CK.chicken(parent: Instance, f: CFrame)
	local feathers = Build.pick({ Build.rgb(214, 204, 186), Build.rgb(140, 92, 56), Build.rgb(96, 70, 50) })
	Kit.ball(parent, f * CFrame.new(0, 0.55, 0), 0.7, vary(feathers, 0.06), "wool", "Hen")
	Kit.ball(parent, f * CFrame.new(0, 0.95, -0.35), 0.34, vary(feathers, 0.06), "wool", "Head")
	Kit.block(parent, f * CFrame.new(0, 1.15, -0.37), v(0.06, 0.12, 0.18), Build.rgb(140, 40, 34), "leather", "Comb")
	Kit.wedge(
		parent,
		f * CFrame.new(0, 0.75, 0.38) * CFrame.Angles(math.rad(-35), 0, 0),
		v(0.3, 0.4, 0.3),
		vary(feathers, 0.06),
		"wool",
		"Tail"
	)
end

-- A piece of washing hanging from a line at world point `top`, facing along
-- the line's normal.
function CK.washing(parent: Instance, top: CFrame, width: number, height: number, color: Color3)
	Kit.block(
		parent,
		top * CFrame.new(0, -height / 2, 0) * CFrame.Angles(between(-0.05, 0.05), 0, 0),
		v(width, height, 0.06),
		vary(color, 0.05),
		"wool",
		"Washing"
	)
end

-- A wisp of straw on the ground with its top at y = `top`.
function CK.straw(parent: Instance, x: number, z: number, top: number)
	Kit.block(
		parent,
		CFrame.new(x, top - 0.02, z) * CFrame.Angles(0, between(0, math.pi), 0),
		v(between(0.8, 2.2), 0.04, between(0.3, 0.9)),
		vary(T.thatch, 0.1),
		"thatch",
		"Straw"
	)
end

-- A shallow puddle: a few overlapping dark, glassy discs whose tops are at
-- y = `top`, about `size` across.
function CK.puddle(parent: Instance, x: number, z: number, top: number, size: number)
	for i = 1, 3 do
		local d = size * between(0.5, 0.85)
		local ox, oz = between(-0.3, 0.3) * size, between(-0.3, 0.3) * size
		if i == 1 then
			ox, oz, d = 0, 0, size * 0.8
		end
		local disc = Build.cylinder(parent, {
			name = "Puddle",
			size = v(0.04 + i * 0.002, d, d),
			cframe = Build.upright(v(x + ox, top - 0.02 + i * 0.001, z + oz)),
			color = Build.rgb(36, 38, 37),
			material = Enum.Material.Glass,
			transparency = 0.12,
			reflectance = 0.22,
		})
		disc.CastShadow = false
	end
end

-- A lantern hung from `top` (world) on a short iron rod, with a light.
function CK.lantern(parent: Instance, top: Vector3, range: number)
	Kit.rod(parent, top, top - v(0, 0.8, 0), 0.08, T.iron, "iron")
	Kit.block(parent, CFrame.new(top - v(0, 0.85, 0)), v(0.6, 0.16, 0.6), T.iron, "iron", "LanternCap")
	local glass = Kit.glow(parent, CFrame.new(top - v(0, 1.25, 0)), v(0.42, 0.55, 0.42), Kit.glowColor, "LanternGlow")
	Kit.block(parent, CFrame.new(top - v(0, 1.58, 0)), v(0.55, 0.12, 0.55), T.iron, "iron", "LanternBase")
	Build.light(glass, range, 0.9, Build.colors.windowGlow)
end

return CK
