--!strict
-- Shapes the courtyard is made of. The small ones (firewood stacks, wattle
-- fences, troughs, buckets, baskets, plants, chickens, laundry, straw,
-- puddles, lanterns) take a frame on the ground (X along the thing, -Z its
-- front) or world points, and none of them settles its parts: the caller puts
-- a cluster in a Model and calls Kit.settle on it, so nothing there collides.
-- The building parts below (windows, doors, chimneys, quoins, roofs, gables
-- and whole timber-framed houses) are solid.

local Assets = require(script.Parent.Assets)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.PropsKit)

local CK = {}

local T = Kit.muted
local v = Kit.v
local vary = Build.vary
local rng = Build.random

CK.greens = { Build.rgb(74, 96, 52), Build.rgb(96, 112, 62), Build.rgb(60, 82, 50), Build.rgb(110, 118, 70) }
CK.mud = Build.rgb(66, 54, 42)

-- A candle behind horn: pale, and a soft yellow light rather than orange.
local HORN = Build.rgb(150, 126, 86)
local LAMP_LIGHT = Build.rgb(255, 206, 150)
CK.lampLight = LAMP_LIGHT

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
	Kit.drum(parent, f * CFrame.new(0, height / 2, 0), height, radius, vary(T.thatch, 0.1), "dirt", "Basket")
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

-- A low leafy plant (herbs, flowers in a window box): use the saved foliage when present.
function CK.plant(parent: Instance, at: Vector3, size: number, color: Color3?)
	-- Keep the fallback tint draw on the same seeded stream in both places.
	local tint = vary(color or Build.pick(CK.greens), 0.08)
	local base = CFrame.new(at - v(0, size * 0.36, 0)) * CFrame.Angles(0, at.X + 2 * at.Z, 0)
	if Assets.place("Bush", parent, base, size) then
		return
	end
	Build.ball(parent, {
		name = "Plant",
		size = Vector3.one * size,
		cframe = CFrame.new(at),
		color = tint,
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
		vary(Kit.tone.hay, 0.08),
		"dirt",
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

-- A lantern hung from `top` (world) on a short iron rod: horn panes round a
-- candle, so by day it shows only a faint warm light.
function CK.lantern(parent: Instance, top: Vector3, range: number)
	local tone = Kit.tone
	Kit.rod(parent, top, top - v(0, 0.8, 0), 0.08, tone.iron, "iron")
	Kit.block(parent, CFrame.new(top - v(0, 0.85, 0)), v(0.6, 0.16, 0.6), tone.iron, "iron", "LanternCap")
	local horn = Kit.block(parent, CFrame.new(top - v(0, 1.25, 0)), v(0.42, 0.55, 0.42), HORN, "rock", "LanternHorn")
	horn.Material = Enum.Material.Glass
	horn.MaterialVariant = ""
	horn.Transparency = 0.25
	horn.CastShadow = false
	Kit.block(parent, CFrame.new(top - v(0, 1.58, 0)), v(0.55, 0.12, 0.55), tone.iron, "iron", "LanternBase")
	Build.light(horn, math.min(range, 10), 0.45, LAMP_LIGHT)
end

---------------------------------------------------------------------------
-- Building parts. Each takes `f`, a frame on the building: X along the wall,
-- Y up, and the wall face in the plane z = `face` with its outside toward -Z.
-- Colours are Kit.tone (Roblox's own materials, no texture variant), except
-- the plank doors and shutters, which keep their oak texture.

local tone = Kit.tone

-- Drops a part's texture variant so it shows Roblox's own material.
function CK.plain(part: BasePart): BasePart
	part.MaterialVariant = ""
	return part
end

-- Plaster infill in Roblox's own Plaster (the lime-plaster variant's texture
-- is far too large at house scale).
function CK.plaster(parent: Instance, cf: CFrame, size: Vector3, name: string?): Part
	local part = Kit.block(parent, cf, size, vary(tone.plaster, 0.025), "plaster", name or "Plaster")
	part.MaterialVariant = ""
	return part
end

-- A square oak timber from a to b in f's space, `thick` across.
function CK.timber(parent: Instance, f: CFrame, a: Vector3, b: Vector3, thick: number, color: Color3?)
	Kit.stick(parent, f, a, b, thick, color or vary(tone.oak, 0.05), "beam")
end

-- An axis-aligned block in f's space from corner a to corner b.
function CK.boxIn(
	parent: Instance,
	f: CFrame,
	a: Vector3,
	b: Vector3,
	color: Color3,
	surface: string,
	name: string?
): Part
	return Kit.block(parent, f * CFrame.new((a + b) / 2), (b - a):Abs(), color, surface, name)
end

-- A leaded casement in a timber-framed wall: oak jambs, head and sill, a
-- mullion between two lights of small leaded panes, and board shutters
-- hooked back against the wall. Centred at (x, y); `w` by `h`.
function CK.leadedWindow(parent: Instance, f: CFrame, x: number, y: number, face: number, w: number, h: number)
	local glass = Kit.block(parent, f * CFrame.new(x, y, face + 0.05), v(w, h, 0.1), tone.glass, "rock", "Glass")
	Kit.pane(glass, false)
	if x >= 0 then
		glass:AddTag("RavenholdCasement")
	end
	local oak = vary(tone.oak, 0.05)
	local out = face - 0.12
	Kit.block(parent, f * CFrame.new(x, y - h / 2 - 0.12, out - 0.1), v(w + 0.7, 0.24, 0.5), oak, "beam", "Sill")
	Kit.block(parent, f * CFrame.new(x, y + h / 2 + 0.14, out), v(w + 0.5, 0.28, 0.3), oak, "beam", "Head")
	for _, s in { -1, 1 } do
		Kit.block(parent, f * CFrame.new(x + s * (w / 2 + 0.12), y, out), v(0.24, h, 0.3), oak, "beam", "Jamb")
	end
	Kit.block(parent, f * CFrame.new(x, y, out), v(0.18, h, 0.26), oak, "beam", "Mullion")
	-- The leading: three bars across both lights and one down each.
	for i = 1, 3 do
		local by = y - h / 2 + i * h / 4
		Kit.block(parent, f * CFrame.new(x, by, face - 0.01), v(w, 0.05, 0.05), tone.lead, "iron", "Came")
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, f * CFrame.new(x + s * w / 4, y, face - 0.01), v(0.05, h, 0.05), tone.lead, "iron", "Came")
	end
	for _, s in { -1, 1 } do
		Kit.block(
			parent,
			f * CFrame.new(x + s * (w * 0.75 + 0.3), y, face - 0.1),
			v(w / 2, h, 0.14),
			vary(tone.board, 0.06),
			"planks",
			"Shutter"
		)
	end
end

-- A small deep-set window in a stone wall: a dressed sill and lintel, jamb
-- stones, dark glass and two iron bars.
function CK.stoneWindow(parent: Instance, f: CFrame, x: number, y: number, face: number, w: number, h: number)
	local glass = Kit.block(parent, f * CFrame.new(x, y, face + 0.1), v(w, h, 0.1), tone.glass, "rock", "Glass")
	glass.Material = Enum.Material.Glass
	glass.MaterialVariant = ""
	glass.CastShadow = false
	local dressed = vary(tone.quoin, 0.03)
	Kit.block(parent, f * CFrame.new(x, y - h / 2 - 0.2, face - 0.15), v(w + 1, 0.4, 0.6), dressed, "rubble", "Sill")
	Kit.block(
		parent,
		f * CFrame.new(x, y + h / 2 + 0.3, face - 0.08),
		v(w + 1.2, 0.6, 0.4),
		dressed,
		"rubble",
		"Lintel"
	)
	for _, s in { -1, 1 } do
		Kit.block(
			parent,
			f * CFrame.new(x + s * (w / 2 + 0.3), y, face - 0.06),
			v(0.6, h, 0.3),
			dressed,
			"rubble",
			"Jamb"
		)
	end
	for _, s in { -1, 1 } do
		Kit.block(parent, f * CFrame.new(x + s * w / 6, y, face), v(0.1, h, 0.1), tone.iron, "iron", "Bar")
	end
end

-- A door of four oak boards with three iron strap hinges, a ring and a
-- flagstone threshold. In a stone wall it gets dressed jambs, a lintel and a
-- drip mould; in a timber wall, oak posts and a head. Centred at x, `w` by
-- `h`, standing on the ground (y = 0) unless `sill` is given.
function CK.door(
	parent: Instance,
	f: CFrame,
	x: number,
	face: number,
	w: number,
	h: number,
	stone: boolean,
	sill: number?
)
	local y0 = sill or 0
	local leaf = face - 0.08
	local recess =
		Kit.block(parent, f * CFrame.new(x, y0 + h / 2, face + 0.02), v(w, h, 0.1), tone.glass, "rock", "Reveal")
	CK.plain(recess)
	for i = 0, 3 do
		Kit.block(
			parent,
			f * CFrame.new(x - w / 2 + (i + 0.5) * w / 4, y0 + h / 2 - 0.05, leaf),
			v(w / 4 - 0.04, h - 0.1, 0.16),
			vary(tone.board, 0.07),
			"planks",
			"DoorBoard"
		)
	end
	local hingeX = x - w / 2
	for _, fy in { 0.16, 0.5, 0.84 } do
		local cy = y0 + h * fy
		Kit.block(
			parent,
			f * CFrame.new(hingeX + w * 0.36, cy, leaf - 0.1),
			v(w * 0.72, 0.2, 0.05),
			tone.iron,
			"iron",
			"Strap"
		)
		Kit.block(
			parent,
			f * CFrame.new(hingeX + w * 0.72 + 0.1, cy, leaf - 0.1),
			v(0.24, 0.32, 0.05),
			tone.iron,
			"iron",
			"StrapEnd"
		)
	end
	Kit.cylinder(
		parent,
		f * CFrame.new(x + w * 0.3, y0 + h * 0.48, leaf - 0.12) * CFrame.Angles(0, math.pi / 2, 0),
		v(0.06, 0.5, 0.5),
		tone.iron,
		"iron",
		"Ring"
	)
	if stone then
		local dressed = vary(tone.quoin, 0.03)
		for _, s in { -1, 1 } do
			Kit.block(
				parent,
				f * CFrame.new(x + s * (w / 2 + 0.4), y0 + h / 2, face - 0.15),
				v(0.8, h, 0.5),
				dressed,
				"rubble",
				"Jamb"
			)
		end
		Kit.block(
			parent,
			f * CFrame.new(x, y0 + h + 0.4, face - 0.15),
			v(w + 1.6, 0.8, 0.5),
			dressed,
			"rubble",
			"Lintel"
		)
		Kit.block(
			parent,
			f * CFrame.new(x, y0 + h + 1.05, face - 0.3),
			v(w + 2.2, 0.3, 0.6),
			dressed,
			"rubble",
			"DripMould"
		)
	else
		local oak = vary(tone.oak, 0.05)
		for _, s in { -1, 1 } do
			Kit.block(
				parent,
				f * CFrame.new(x + s * (w / 2 + 0.18), y0 + h / 2, face - 0.12),
				v(0.36, h, 0.36),
				oak,
				"beam",
				"DoorPost"
			)
		end
		Kit.block(parent, f * CFrame.new(x, y0 + h + 0.2, face - 0.12), v(w + 0.72, 0.4, 0.36), oak, "beam", "DoorHead")
	end
	if not sill then
		Kit.block(
			parent,
			f * CFrame.new(x, 0.12, face - 0.55),
			v(w + 1.2, 0.24, 1.1),
			vary(tone.flag, 0.04),
			"flagstone",
			"Threshold"
		)
	end
end

-- A stone chimney stack standing from y0 to y1 at (x, z): a corbelled
-- cap and two clay pots, one smoking if `smoke`.
function CK.chimney(parent: Instance, f: CFrame, x: number, z: number, y0: number, y1: number, smoke: boolean)
	local stone = vary(tone.stone, 0.03)
	Kit.block(parent, f * CFrame.new(x, (y0 + y1) / 2, z), v(2.8, y1 - y0, 2.2), stone, "rubble", "Chimney")
	Kit.block(
		parent,
		f * CFrame.new(x, y1 - 0.9, z),
		v(3.2, 0.35, 2.6),
		vary(tone.quoin, 0.03),
		"rubble",
		"ChimneyBand"
	)
	Kit.block(
		parent,
		f * CFrame.new(x, y1 + 0.15, z),
		v(3.1, 0.3, 2.5),
		vary(tone.flag, 0.03),
		"flagstone",
		"ChimneyCap"
	)
	for i, dx in { -0.65, 0.65 } do
		local pot =
			Kit.drum(parent, f * CFrame.new(x + dx, y1 + 0.9, z), 1.2, 0.34, vary(tone.clay, 0.05), "rubble", "Pot")
		CK.plain(pot)
		if smoke and i == 1 then
			Build.smoke(pot, 2.5, 0.08)
		end
	end
end

-- Ashlar quoins up a corner at (cx, cz) in f's space, long on alternate
-- faces; sx and sz (+1 or -1) point from the corner into the wall.
function CK.quoins(parent: Instance, f: CFrame, cx: number, cz: number, sx: number, sz: number, top: number)
	local i = 0
	local y = 1.15 -- above the dark plinth
	while y + 1.1 <= top do
		local long = i % 2 == 0
		local size = if long then v(1.9, 1.05, 1.1) else v(1.1, 1.05, 1.9)
		local centre = v(cx + sx * (size.X / 2 - 0.1), y + 0.55, cz + sz * (size.Z / 2 - 0.1))
		Kit.block(parent, f * CFrame.new(centre), size, vary(tone.quoin, 0.02), "rubble", "Quoin")
		y += 1.12
		i += 1
	end
end

export type Roof = {
	width: number, -- along X, between the gable walls
	z0: number, -- the front wall plate line
	z1: number, -- the back wall plate line
	plate: number, -- y of the top of the wall plates
	pitch: number, -- degrees
	eave: number?, -- overhang past the walls (default 1)
	gable: number?, -- overhang past the gables (default 0.8)
	material: ("slate" | "shingle")?,
	tails: boolean?, -- rafter feet under the front eave
}

-- A pitched roof with its ridge along X: two slabs, ridge tiles, and rafter
-- feet under the front eave. Returns the ridge height.
function CK.roof(parent: Instance, f: CFrame, r: Roof): number
	local theta = math.rad(r.pitch)
	local half = (r.z1 - r.z0) / 2
	local zc = (r.z0 + r.z1) / 2
	local rise = half * math.tan(theta)
	local ridge = r.plate + rise
	local eave = r.eave or 1
	local gable = r.gable or 0.8
	local thick = 0.5
	local color = if r.material == "shingle" then tone.shingle else tone.slate
	for _, side in { -1, 1 } do
		-- Outward normal of this slope, to sit the slab on the rafter line.
		local n = v(0, math.cos(theta), side * math.sin(theta)) * (thick / 2)
		local a = v(0, r.plate - eave * math.tan(theta), zc + side * (half + eave)) + n
		local b = v(0, ridge, zc) + n
		Kit.slab(
			parent,
			f:PointToWorldSpace(a),
			f:PointToWorldSpace(b),
			f.RightVector,
			r.width + 2 * gable,
			thick,
			vary(color, 0.03),
			"slateRoof",
			"Roof"
		)
	end
	-- Ridge tiles in short lengths.
	local length = r.width + 2 * gable + 0.2
	local count = math.max(2, math.round(length / 2.4))
	local step = length / count
	for i = 0, count - 1 do
		Kit.block(
			parent,
			f
				* CFrame.new(-length / 2 + (i + 0.5) * step, ridge + thick / math.cos(theta) * 0.55, zc)
				* CFrame.Angles(math.pi / 4, 0, 0),
			v(step - 0.05, 0.75, 0.75),
			vary(color, 0.05):Lerp(tone.oakDark, 0.15),
			"slateRoof",
			"RidgeTile"
		)
	end
	if r.tails ~= false then
		local tails = math.max(2, math.floor(r.width / 1.9))
		for i = 0, tails do
			local x = -r.width / 2 + 0.2 + i * (r.width - 0.4) / tails
			local p0 = v(x, r.plate - 0.22, r.z0 + 0.4)
			local p1 = v(x, r.plate - 0.22 - (eave - 0.15) * math.tan(theta), r.z0 - eave + 0.15)
			CK.timber(parent, f, p0, p1, 0.32, vary(tone.oakDark, 0.05))
		end
	end
	return ridge
end

-- The timbered gable end of a roof in the plane x = `x`, facing `sx` (+1 or
-- -1): a plaster triangle above the tie beam with a king post, a collar,
-- two raking struts, and barge boards under the roof's edge.
function CK.gable(parent: Instance, f: CFrame, x: number, sx: number, r: Roof)
	local theta = math.rad(r.pitch)
	local half = (r.z1 - r.z0) / 2
	local zc = (r.z0 + r.z1) / 2
	local rise = half * math.tan(theta)
	local infill = Kit.triangle(
		parent,
		f * CFrame.new(x - sx * 0.2, r.plate, zc) * CFrame.Angles(0, math.pi / 2, 0),
		r.z1 - r.z0,
		rise,
		0.4,
		vary(tone.plaster, 0.025),
		"plaster"
	)
	for _, part in infill do
		part.MaterialVariant = ""
	end
	local fx = x + sx * 0.02
	local oak = vary(tone.oak, 0.05)
	CK.timber(parent, f, v(fx, r.plate, zc), v(fx, r.plate + rise - 0.3, zc), 0.4, oak)
	local collarY = r.plate + rise * 0.5
	local collarHalf = half * 0.5 - 0.2
	CK.timber(parent, f, v(fx, collarY, zc - collarHalf), v(fx, collarY, zc + collarHalf), 0.35, oak)
	for _, s in { -1, 1 } do
		CK.timber(
			parent,
			f,
			v(fx, r.plate + 0.2, zc + s * 0.3),
			v(fx, collarY - 0.1, zc + s * collarHalf * 0.85),
			0.3,
			oak
		)
	end
	local gable = r.gable or 0.8
	local eave = r.eave or 1
	local bx = x + sx * (gable - 0.15)
	for _, s in { -1, 1 } do
		local foot = v(bx, r.plate - eave * math.tan(theta) - 0.25, zc + s * (half + eave))
		local top = v(bx, r.plate + rise - 0.25, zc)
		CK.timber(parent, f, foot, top, 0.3, vary(tone.oakGrey, 0.05))
	end
end

export type House = {
	name: string,
	-- At ground level on the middle of the stone footprint: X along the front,
	-- -Z out of the front.
	frame: CFrame,
	width: number,
	depth: number,
	ground: number, -- height of the stone ground floor
	upper: number, -- height of the timbered upper storey, to the wall plate
	jetty: number, -- how far the upper storey overhangs the front
	pitch: number,
	bays: number?, -- framing bays across the front (default about one per 7 studs)
	leftSide: boolean, -- whether the -X end is seen
	rightSide: boolean, -- whether the +X end is seen
	doors: { number },
	groundWindows: { number },
	upperWindows: { number },
	sideWindows: boolean?,
	chimneys: { Vector3 }, -- x, z, and 1 for a smoking chimney
}

-- A house of the 13th-century kind: a coursed rubble ground floor with
-- quoins and a dark foot, floor joists running out to a jetty on carved
-- brackets, a timber-framed upper storey (close studding between braced end
-- bays) with plaster infill, gables with exposed framing, a steep slate roof
-- with ridge tiles, stone stacks, leaded casements, a strap-hinged door.
-- Everything but its windows and door is solid. Returns the model.
function CK.house(map: Instance, h: House): Model
	local model = Build.model(h.name, map)
	local f = h.frame
	local W, D, G = h.width, h.depth, h.ground
	local front = -D / 2
	local upperFace = front - h.jetty
	local yS = G + 1.25 -- top of the bressummer
	local yT = G + h.upper -- top of the wall plate
	local yR = yS + (yT - yS) * 0.4 -- the middle rail, which carries the window sills

	-- The ground floor.
	CK.boxIn(model, f, v(-W / 2, -0.5, front), v(W / 2, G, D / 2), vary(tone.stone, 0.02), "rubble", "GroundFloor")
	CK.boxIn(
		model,
		f,
		v(-W / 2 - 0.2, -0.5, front - 0.2),
		v(W / 2 + 0.2, 1.1, D / 2),
		vary(tone.grime, 0.02),
		"rubble",
		"Plinth"
	)
	CK.boxIn(
		model,
		f,
		v(-W / 2 - 0.05, 1.1, front - 0.05),
		v(W / 2 + 0.05, 2.2, D / 2),
		vary(tone.stone:Lerp(tone.grime, 0.5), 0.02),
		"rubble",
		"Damp"
	)
	for _, sx in { -1, 1 } do
		CK.quoins(model, f, sx * (W / 2 + 0.08), front - 0.08, -sx, 1, G - 0.2)
	end
	for _, x in h.doors do
		CK.door(model, f, x, front, 3.8, 7.4, true)
	end
	for _, x in h.groundWindows do
		CK.stoneWindow(model, f, x, 5.2, front, 1.8, 2.4)
	end

	-- The jetty: joist ends on the wall top, brackets, and the bressummer.
	local oak = tone.oak
	local joists = math.floor(W / 1.5)
	for i = 0, joists do
		local x = -W / 2 + 0.3 + i * (W - 0.6) / joists
		CK.boxIn(
			model,
			f,
			v(x - 0.22, G, upperFace + 0.15),
			v(x + 0.22, G + 0.55, front + 0.4),
			vary(tone.oakDark, 0.05),
			"beam",
			"Joist"
		)
	end
	CK.boxIn(
		model,
		f,
		v(-W / 2, G + 0.55, upperFace),
		v(W / 2, yS, upperFace + 0.55),
		vary(oak, 0.04),
		"beam",
		"Bressummer"
	)
	local bays = h.bays or math.max(3, math.round(W / 7))
	local posts: { number } = {}
	for i = 0, bays do
		table.insert(posts, -W / 2 + 0.3 + i * (W - 0.6) / bays)
	end
	if h.jetty > 0.4 then
		for _, x in posts do
			Kit.wedge(
				model,
				f * CFrame.new(x, G - 0.9, front - h.jetty / 2) * CFrame.Angles(0, 0, math.pi),
				v(0.42, 1.8, h.jetty),
				vary(oak, 0.05),
				"beam",
				"Bracket"
			)
		end
	end

	-- The upper storey: plaster behind the frame, then the frame.
	CK.plaster(
		model,
		f * CFrame.new(0, (yS + yT) / 2, (upperFace + 0.15 + D / 2) / 2),
		v(W - 0.3, yT - yS, D / 2 - upperFace - 0.15),
		"Upper"
	)
	local fz = upperFace + 0.2
	CK.timber(model, f, v(-W / 2, yT - 0.3, fz), v(W / 2, yT - 0.3, fz), 0.6, vary(oak, 0.04))
	CK.timber(model, f, v(-W / 2, yR, fz), v(W / 2, yR, fz), 0.35, vary(oak, 0.04))
	for _, x in posts do
		CK.timber(model, f, v(x, yS, fz), v(x, yT - 0.6, fz), 0.55)
	end
	local function inWindow(x: number): boolean
		for _, wx in h.upperWindows do
			if math.abs(x - wx) < 1.75 then
				return true
			end
		end
		return false
	end
	for i = 1, bays do
		local a, b = posts[i], posts[i + 1]
		if i == 1 or i == bays then
			-- A braced end bay: a long brace from the outer post's foot.
			local outer, inner = if i == 1 then a else b, if i == 1 then b else a
			CK.timber(model, f, v(outer, yS + 0.2, fz), v((outer + inner) / 2, yT - 0.65, fz), 0.36)
			CK.timber(model, f, v((outer + inner) / 2, yS, fz), v((outer + inner) / 2, yT - 0.6, fz), 0.32)
		else
			local studs = math.max(1, math.floor((b - a) / 1.45))
			for k = 1, studs - 1 do
				local x = a + k * (b - a) / studs
				if inWindow(x) then
					CK.timber(model, f, v(x, yS, fz), v(x, yR, fz), 0.3)
				else
					CK.timber(model, f, v(x, yS, fz), v(x, yT - 0.6, fz), 0.3)
				end
			end
		end
	end
	for _, x in h.upperWindows do
		CK.leadedWindow(model, f, x, yR + 0.2 + 1.35, upperFace, 2.3, 2.7)
	end

	-- The ends: stone below, a framed storey and the gable above.
	local roof: Roof = {
		width = W,
		z0 = upperFace,
		z1 = D / 2,
		plate = yT,
		pitch = h.pitch,
		material = "slate",
	}
	for _, sx in { -1, 1 } do
		local seen = if sx < 0 then h.leftSide else h.rightSide
		if seen then
			local x = sx * W / 2 + sx * 0.02
			local zs = { upperFace + 0.25, (upperFace + D / 2) / 2, D / 2 - 0.3 }
			for _, z in zs do
				CK.timber(model, f, v(x, yS, z), v(x, yT - 0.6, z), 0.5)
			end
			CK.timber(model, f, v(x, yS - 0.3, upperFace), v(x, yS - 0.3, D / 2), 0.55, vary(oak, 0.04))
			CK.timber(model, f, v(x, yR, upperFace), v(x, yR, D / 2), 0.32)
			CK.timber(model, f, v(x, yT - 0.3, upperFace), v(x, yT - 0.3, D / 2), 0.55, vary(oak, 0.04))
			for k = 1, 2 do
				local z0, z1 = zs[k], zs[k + 1]
				local foot = if k == 1 then z0 else z1
				local head = (z0 + z1) / 2
				if not h.sideWindows then
					CK.timber(model, f, v(x, yS + 0.2, foot), v(x, yT - 0.65, head), 0.34)
				end
				CK.timber(model, f, v(x, yS, head), v(x, yR, head), 0.3)
			end
			CK.gable(model, f, sx * W / 2, sx, roof)
			if h.sideWindows then
				-- In sf the end wall is the plane z = -W/2, and sf's X runs
				-- along sx * f's Z.
				local sf = f * CFrame.Angles(0, -sx * math.pi / 2, 0)
				CK.leadedWindow(model, sf, sx * (zs[1] + zs[2]) / 2, yR + 1.55, -W / 2 - 0.02, 2, 2.4)
				CK.stoneWindow(model, sf, 0, 5.2, -W / 2, 1.6, 2.2)
			end
		end
	end
	local ridge = CK.roof(model, f, roof)
	for _, c in h.chimneys do
		CK.chimney(model, f, c.X, c.Y, yT - 2, ridge + 2.6, c.Z > 0)
	end
	return model
end

return CK
