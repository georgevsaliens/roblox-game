--!strict
-- The war camps' tents. A ridge tent is two canvas slopes with a muddy band
-- along their foot, a closed back, one front flap thrown back on a dark
-- doorway with a bedroll inside, poles and pegged guy ropes; some are
-- patched with darker canvas, some sag along the ridge. The canvas is
-- weathered undyed linen. The commander's pavilion is twice a tent's height,
-- with striped walls under a madder roof. Only the canvas is solid; poles,
-- ropes and the rest are walked through.

local Build = require(script.Parent.Build)
local CampKit = require(script.Parent.OutsideCampKit)
local Kit = require(script.Parent.OutsideKit)
local Layout = require(script.Parent.OutsideCampLayout)

local Tents = {}

local M = Enum.Material
local rgb = Build.rgb
local kc = Kit.colors
local cc = CampKit.colors
local at, point, vary = CampKit.at, CampKit.point, CampKit.vary

-- One half of a triangular end wall: `base` is the middle of its bottom edge
-- (X along it, Z through it), side -1 the left half and +1 the right.
local function gableHalf(parent: Instance, base: CFrame, side: number, width: number, height: number, color: Color3)
	Kit.piece(
		parent,
		"wedge",
		"wool",
		Vector3.new(0.18, height, width / 2),
		base * CFrame.new(side * width / 4, height / 2, 0) * CFrame.Angles(0, -side * math.pi / 2, 0),
		color,
		"solid"
	)
end

local function grime(color: Color3): Color3
	return Color3.new(color.R * 0.62, color.G * 0.58, color.B * 0.54)
end

export type TentOptions = { canvas: number?, patched: boolean?, sag: boolean? }

-- The pale canvases a tent picks from when not told (CampKit's first four).
local PALE = { cc.canvas[1], cc.canvas[2], cc.canvas[3], cc.canvas[4] }
-- What a patch is cut from: older, darker canvas.
local PATCHES = { cc.canvas[5], cc.canvas[6], cc.canvas[3] }

-- A ridge tent scaled by s on cf (Layout.TENT at s = 1: a ridge 7.6 studs
-- up, a little over head height for a man inside), opening toward its
-- front (-Z).
function Tents.ridgeTent(parent: Instance, cf: CFrame, s: number, options: TentOptions)
	local model = Build.model("Tent", parent)
	local size = Layout.TENT
	local halfWidth, height, length = size.halfWidth * s, size.height * s, size.length * s
	local sag = if options.sag then 0.5 * s else 0
	local canvas = vary(if options.canvas then cc.canvas[options.canvas] else CampKit.pick(PALE), 0.05)
	local slant = math.sqrt(halfWidth * halfWidth + height * height)

	-- The ridge line, lower in the middle on a sagging tent, and the eaves.
	local function ridge(z: number): Vector3
		return Vector3.new(0, height - sag * (1 - math.abs(z) / (length / 2)), z)
	end
	local function slopePoint(side: number, u: number, z: number): Vector3
		-- u = 0 at the eave, 1 at the ridge.
		return cf * Vector3.new(side * halfWidth, 0, z):Lerp(ridge(z), u)
	end

	local halves = if sag > 0 then { { -length / 2, 0.1 }, { -0.1, length / 2 } } else { { -length / 2, length / 2 } }
	for _, side in { -1, 1 } do
		local outward = cf:VectorToWorldSpace(Vector3.new(side, 1, 0))
		-- Each slope runs a little past the ridge so the two overlap there.
		local over = -0.12 / slant
		local color = vary(canvas, 0.03)
		for _, half in halves do
			local z0, z1 = half[1], half[2]
			CampKit.panel(
				model,
				slopePoint(side, 1 - over, z0),
				slopePoint(side, 1 - over, z1),
				slopePoint(side, 0, z0),
				slopePoint(side, 0, z1),
				0.2,
				"wool",
				color,
				"solid",
				outward
			)
		end
		-- Mud splashed up the foot of the canvas.
		CampKit.panel(
			model,
			slopePoint(side, 0.14, -length / 2),
			slopePoint(side, 0.14, length / 2),
			slopePoint(side, 0, -length / 2),
			slopePoint(side, 0, length / 2),
			0.04,
			"wool",
			vary(grime(canvas), 0.04),
			"decor",
			outward,
			if sag > 0 then 0.16 else 0.12
		)
		if options.patched and (side == 1 or CampKit.chance(0.5)) then
			local u0 = CampKit.range(0.25, 0.55)
			local z0 = CampKit.range(-length / 2 + 0.6, length / 2 - 2.4)
			local u1, z1 = u0 + CampKit.range(0.18, 0.3), z0 + CampKit.range(1.2, 1.9)
			CampKit.panel(
				model,
				slopePoint(side, u1, z0),
				slopePoint(side, u1, z1),
				slopePoint(side, u0, z0),
				slopePoint(side, u0, z1),
				0.05,
				"wool",
				vary(CampKit.pick(PATCHES), 0.06),
				"decor",
				outward,
				if sag > 0 then 0.17 else 0.13
			)
		end
	end
	local back, front = at(cf, 0, 0, length / 2 - 0.1), at(cf, 0, 0, -length / 2 + 0.1)
	gableHalf(model, back, -1, halfWidth * 2, height, canvas)
	gableHalf(model, back, 1, halfWidth * 2, height, canvas)
	gableHalf(model, front, -1, halfWidth * 2, height, canvas)
	-- The right front flap, thrown back against the slope.
	local angle = math.atan2(height, halfWidth)
	Kit.block(
		model,
		"wool",
		Vector3.new(slant * 0.7, 0.15, 1.8 * s),
		at(cf, halfWidth * 0.62, height * 0.4, -length / 2 - 0.45 * s) * CFrame.Angles(0, -0.45, -angle * 0.9),
		vary(canvas, 0.04),
		"decor"
	)
	-- A bedroll and a blanket just inside the door.
	Kit.piece(
		model,
		"cylinder",
		"wool",
		Vector3.new(2.2 * s, 0.55, 0.55),
		at(cf, -halfWidth * 0.3, 0.28, -length / 2 + 1.6),
		vary(CampKit.pick({ rgb(92, 70, 52), rgb(70, 64, 58), rgb(110, 60, 46) }), 0.06),
		"decor"
	)
	Kit.block(
		model,
		"wool",
		Vector3.new(2.4 * s, 0.06, 3.2 * s),
		at(cf, -halfWidth * 0.25, 0.04, -length / 2 + 3.4 * s) * CFrame.Angles(0, CampKit.range(-0.15, 0.15), 0),
		vary(rgb(96, 84, 70), 0.08),
		"decor"
	)

	local pole = vary(kc.darkTimber, 0.08)
	local frontTop = point(cf, 0, height + 0.12, -length / 2 - 0.5)
	local backTop = point(cf, 0, height + 0.12, length / 2 + 0.5)
	if sag > 0 then
		local middle = point(cf, 0, height - sag + 0.12, 0)
		Kit.beam(model, frontTop, middle, 0.22, "beam", pole, "decor", true)
		Kit.beam(model, middle, backTop, 0.22, "beam", pole, "decor", true)
	else
		Kit.beam(model, frontTop, backTop, 0.22, "beam", pole, "decor", true)
	end
	for _, z in { -length / 2 - 0.35, length / 2 + 0.35 } do
		Kit.beam(model, point(cf, 0, -0.2, z), point(cf, 0, height + 0.6, z), 0.22, "beam", pole, "decor", true)
		local out = if z < 0 then -1 else 1
		for _, side in { -1, 1 } do
			local peg = point(cf, side * halfWidth * 1.1, 0, z + out * size.guy * s)
			Kit.beam(model, point(cf, 0, height + 0.3, z), peg, 0.07, M.Fabric, kc.rope, "decor")
			Kit.block(
				model,
				"beam",
				Vector3.new(0.18, 0.5, 0.18),
				CFrame.new(peg + Vector3.new(0, 0.1, 0)),
				kc.timber,
				"decor"
			)
		end
	end
	if CampKit.chance(0.5) then
		-- A small madder pennant on the front pole.
		Kit.block(
			model,
			"wool",
			Vector3.new(1.4, 0.5, 0.06),
			at(cf, 0.75, height + 0.3, -length / 2 - 0.35) * CFrame.Angles(0, 0.15, -0.08),
			cc.red,
			"decor"
		)
	end
end

-- The commander's pavilion, its door toward its front (-Z): far larger than
-- the soldiers' tents, so it stands out from the castle walls. Linen walls
-- with madder stripes under a dark valance, a madder ridge roof, a king pole
-- at each end flying a long streamer, a lantern by the door and an awning
-- over a trestle table with a map.
function Tents.marquee(parent: Instance, cf: CFrame)
	local model = Build.model("Marquee", parent)
	local width, length, wall, rise = 14, 18, 6.5, 5
	local linen = vary(cc.canvas[1], 0.04)
	local roof = rgb(116, 42, 36)
	Kit.block(model, "wool", Vector3.new(width, wall, length), at(cf, 0, wall / 2, 0), linen)
	-- The roof runs from the ridge down through the top of each wall and
	-- overhangs it by 0.8, so its gables are exactly the walls' width.
	local angle = math.atan2(rise, width / 2)
	local reach = width / 2 + 0.8
	local eave = wall + rise - reach * math.tan(angle)
	for _, side in { -1, 1 } do
		Kit.block(
			model,
			"wool",
			Vector3.new(reach / math.cos(angle) + 0.1, 0.24, length + 1.4),
			at(cf, side * reach / 2, (wall + rise + eave) / 2 + 0.12, 0) * CFrame.Angles(0, 0, -side * angle),
			vary(roof, 0.04)
		)
	end
	for _, z in { -length / 2, length / 2 } do
		gableHalf(model, at(cf, 0, wall, z), -1, width, rise, roof)
		gableHalf(model, at(cf, 0, wall, z), 1, width, rise, roof)
	end
	-- Madder stripes down the walls, a dark valance round their top and
	-- grime along their foot.
	local stripe = wall - 0.9
	for _, side in { -1, 1 } do
		for _, z in { -6.3, -2.1, 2.1, 6.3 } do
			Kit.block(
				model,
				"wool",
				Vector3.new(0.08, stripe, 1.2),
				at(cf, side * (width / 2 + 0.04), stripe / 2, z),
				cc.red,
				"decor"
			)
		end
		for _, z in { -length / 2, length / 2 } do
			Kit.block(
				model,
				"wool",
				Vector3.new(1.2, stripe, 0.08),
				at(cf, side * 4.6, stripe / 2, z + (if z < 0 then -0.04 else 0.04)),
				cc.red,
				"decor"
			)
		end
		Kit.block(
			model,
			"wool",
			Vector3.new(0.14, 0.9, length + 0.2),
			at(cf, side * (width / 2 + 0.07), wall - 0.45, 0),
			cc.black,
			"decor"
		)
		Kit.block(
			model,
			"wool",
			Vector3.new(width + 0.2, 0.9, 0.14),
			at(cf, 0, wall - 0.45, side * (length / 2 + 0.07)),
			cc.black,
			"decor"
		)
		Kit.block(
			model,
			"wool",
			Vector3.new(0.1, 0.7, length),
			at(cf, side * (width / 2 + 0.05), 0.35, 0),
			grime(linen),
			"decor"
		)
		Kit.block(
			model,
			"wool",
			Vector3.new(width, 0.7, 0.1),
			at(cf, 0, 0.35, side * (length / 2 + 0.05)),
			grime(linen),
			"decor"
		)
	end
	-- The doorway and a flap tied back beside it.
	Kit.block(model, M.Fabric, Vector3.new(3.2, 5.2, 0.1), at(cf, 0, 2.6, -length / 2 - 0.1), rgb(40, 34, 30), "decor")
	Kit.block(
		model,
		"wool",
		Vector3.new(1.6, 5.2, 0.12),
		at(cf, 2.4, 2.6, -length / 2 - 0.5) * CFrame.Angles(0, 0.6, 0),
		linen,
		"decor"
	)
	-- A lantern on an iron arm beside the door.
	Kit.block(model, "iron", Vector3.new(0.1, 0.1, 0.7), at(cf, -2.6, 5.4, -length / 2 - 0.35), kc.iron, "decor")
	Kit.lantern(model, at(cf, -2.6, 4.5, -length / 2 - 0.65), 16)
	local pole = vary(kc.darkTimber, 0.08)
	Kit.beam(
		model,
		point(cf, 0, wall + rise + 0.3, -length / 2 - 0.7),
		point(cf, 0, wall + rise + 0.3, length / 2 + 0.7),
		0.3,
		"beam",
		pole,
		"decor",
		true
	)
	-- A king pole through each gable, standing well above the ridge, with an
	-- iron finial and a long madder streamer.
	local poleTop = wall + rise + 6
	for _, end_ in { -1, 1 } do
		local z = end_ * (length / 2 + 0.3)
		Kit.beam(model, point(cf, 0, wall + rise - 1, z), point(cf, 0, poleTop, z), 0.26, "beam", pole, "decor", true)
		Kit.piece(model, "ball", "iron", Vector3.one * 0.55, at(cf, 0, poleTop + 0.2, z), kc.iron, "decor")
		local streamer = if end_ < 0 then 5 else 3.6
		Kit.block(
			model,
			"wool",
			Vector3.new(streamer, 0.8, 0.06),
			at(cf, streamer / 2 + 0.2, poleTop - 0.6, z) * CFrame.Angles(0, 0.12 * end_, -0.07),
			cc.red,
			"decor"
		)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local peg = point(cf, sx * (reach + 1.8), 0, sz * (length / 2 + 2.6))
			Kit.beam(model, point(cf, sx * reach, eave, sz * (length / 2 + 0.7)), peg, 0.08, M.Fabric, kc.rope, "decor")
			Kit.block(
				model,
				"beam",
				Vector3.new(0.22, 0.6, 0.22),
				CFrame.new(peg + Vector3.new(0, 0.15, 0)),
				kc.timber,
				"decor"
			)
		end
	end
	-- An awning over the door on two poles, sloping down to the front, with
	-- a guy rope from each pole.
	local awningDepth, awningHigh, awningLow = 5, wall - 0.6, 4.8
	local slope = math.atan2(awningHigh - awningLow, awningDepth)
	Kit.block(
		model,
		"wool",
		Vector3.new(8, 0.16, awningDepth / math.cos(slope) + 0.3),
		at(cf, 0, (awningHigh + awningLow) / 2 - 0.05, -length / 2 - awningDepth / 2) * CFrame.Angles(-slope, 0, 0),
		vary(roof, 0.04),
		"shade"
	)
	for _, ax in { -3.9, 3.9 } do
		local foot = point(cf, ax, 0, -length / 2 - awningDepth)
		Kit.beam(
			model,
			foot - Vector3.new(0, 0.3, 0),
			foot + Vector3.new(0, awningLow + 0.2, 0),
			0.2,
			"beam",
			pole,
			"decor",
			true
		)
		Kit.beam(
			model,
			foot + Vector3.new(0, awningLow, 0),
			point(cf, ax * 1.15, 0, -length / 2 - awningDepth - 1.8),
			0.06,
			M.Fabric,
			kc.rope,
			"decor"
		)
	end
	-- A trestle table with a map and two stools under the awning.
	local desk = at(cf, 0, 0, -length / 2 - 3.2)
	Kit.block(model, "planks", Vector3.new(4.4, 0.22, 2.2), at(desk, 0, 2.6, 0), vary(kc.timber, 0.06), "decor")
	for _, tx in { -1.6, 1.6 } do
		Kit.block(model, "beam", Vector3.new(0.25, 2.5, 1.8), at(desk, tx, 1.25, 0), kc.darkTimber, "decor")
	end
	Kit.block(
		model,
		M.Fabric,
		Vector3.new(1.8, 0.04, 1.2),
		at(desk, 0.3, 2.73, 0.1) * CFrame.Angles(0, 0.2, 0),
		rgb(196, 180, 146),
		"decor"
	)
	for _, tx in { -1, 1.2 } do
		Kit.drum(model, "bark", 1.6, 1, at(desk, tx, 0.75, -1.9), vary(kc.bark[1], 0.06), "decor")
	end
end

return Tents
