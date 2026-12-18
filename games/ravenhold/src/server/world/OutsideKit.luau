--!strict
-- Helpers shared by the Outside* and Bridge* world modules: parts with a
-- realistic surface (see Surfaces) or a plain material, beams and sharpened
-- stakes between two points, saved models placed with variety, rocks, dirt
-- patches, lanterns, fire, smoke and warm light. Every part made here counts
-- toward Build.count, saved models included.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Assets = require(script.Parent.Assets)
local Build = require(script.Parent.Build)
local Ground = require(script.Parent.Ground)
local Surfaces = require(script.Parent.Surfaces)

local Kit = {}

-- Our own random stream, so the outside looks the same however much of
-- Build.random the castle modules use before it.
Kit.random = Random.new(1346)

local rgb = Build.rgb

Kit.colors = {
	bark = { rgb(88, 70, 54), rgb(74, 60, 48), rgb(98, 82, 64) },
	timber = rgb(112, 94, 72), -- weathered, sun-greyed wood
	darkTimber = rgb(72, 58, 46),
	cutWood = rgb(156, 126, 92),
	rope = rgb(122, 106, 82),
	iron = rgb(58, 56, 56),
	rock = rgb(118, 116, 108),
	dirt = rgb(98, 82, 62),
	ember = rgb(255, 110, 40),
	glass = rgb(255, 178, 98),
	fireLight = rgb(255, 160, 82),
	smoke = rgb(112, 106, 100),
}

-- "solid": people bump into it and it casts a shadow (the Build default).
-- "decor": small detail; people pass through it, no shadow, no raycasts.
-- "shade": people pass through it, but it still casts a shadow (foliage,
-- canvas and wrecks near paths); no raycasts either.
export type Mode = "solid" | "decor" | "shade"
-- A surface name ("bark", "wool", ...) or a plain material.
export type Look = string | Enum.Material
export type Shape = "block" | "ball" | "cylinder" | "wedge"

-- Lays a cylinder (whose axis is its X) on its end.
Kit.UP = CFrame.Angles(0, 0, math.pi / 2)

function Kit.piece(
	parent: Instance,
	shape: Shape,
	look: Look,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	mode: Mode?
): BasePart
	local material: Enum.Material
	local variant: string? = nil
	if type(look) == "string" then
		local surface = Surfaces.get(look)
		material, variant = surface.material, surface.variant
	else
		material = look
	end
	local spec: Build.Spec = {
		size = size,
		cframe = cframe,
		color = color,
		material = material,
		variant = variant,
		decor = mode == "decor",
		collide = if mode == "decor" or mode == "shade" then false else nil,
	}
	local part: BasePart
	if shape == "ball" then
		part = Build.ball(parent, spec)
	elseif shape == "cylinder" then
		part = Build.cylinder(parent, spec)
	elseif shape == "wedge" then
		part = Build.wedge(parent, spec)
	else
		part = Build.part(parent, spec)
	end
	if mode == "shade" then
		part.CanQuery = false
		part.CanTouch = false
	end
	return part
end

function Kit.block(parent: Instance, look: Look, size: Vector3, cframe: CFrame, color: Color3, mode: Mode?): BasePart
	return Kit.piece(parent, "block", look, size, cframe, color, mode)
end

-- An upright cylinder `height` tall and `diameter` across, its centre at `cframe`.
function Kit.drum(
	parent: Instance,
	look: Look,
	height: number,
	diameter: number,
	cframe: CFrame,
	color: Color3,
	mode: Mode?
): BasePart
	return Kit.piece(parent, "cylinder", look, Vector3.new(height, diameter, diameter), cframe * Kit.UP, color, mode)
end

-- A frame at the middle of a and b whose -Z points at b.
function Kit.along(a: Vector3, b: Vector3): CFrame
	local up = if math.abs((b - a).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return CFrame.lookAt((a + b) / 2, b, up)
end

-- A square beam (or a log, if round) from a to b.
function Kit.beam(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	thickness: number,
	look: Look,
	color: Color3,
	mode: Mode?,
	round: boolean?
): BasePart
	local length = (b - a).Magnitude
	if round then
		return Kit.piece(
			parent,
			"cylinder",
			look,
			Vector3.new(length, thickness, thickness),
			Kit.along(a, b) * CFrame.Angles(0, math.pi / 2, 0),
			color,
			mode
		)
	end
	return Kit.piece(parent, "block", look, Vector3.new(thickness, thickness, length), Kit.along(a, b), color, mode)
end

-- A hewn stake from a to b, cut to a chisel point at b.
function Kit.stake(parent: Instance, a: Vector3, b: Vector3, thickness: number, color: Color3, mode: Mode?)
	local dir = (b - a).Unit
	local tip = math.min(thickness * 2.2, (b - a).Magnitude * 0.4)
	local shaftEnd = b - dir * tip
	Kit.beam(parent, a, shaftEnd, thickness, "beam", color, mode)
	-- The wedge's flat bottom continues the shaft's side; its slope ends in the point.
	local centre = shaftEnd + dir * (tip / 2)
	local up = if math.abs(dir.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	Kit.piece(
		parent,
		"wedge",
		"beam",
		Vector3.new(thickness, thickness, tip),
		CFrame.lookAt(centre, centre + dir, up),
		color,
		"decor"
	)
end

---------------------------------------------------------------------------
-- Variety.

function Kit.range(a: number, b: number): number
	return Kit.random:NextNumber(a, b)
end

function Kit.chance(p: number): boolean
	return Kit.random:NextNumber() < p
end

-- `value` give or take `fraction` of it.
function Kit.around(value: number, fraction: number): number
	return value * Kit.random:NextNumber(1 - fraction, 1 + fraction)
end

function Kit.yaw(): number
	return Kit.random:NextNumber(0, math.pi * 2)
end

function Kit.pick<T>(list: { T }): T
	return list[Kit.random:NextInteger(1, #list)]
end

-- The lowest ground at (x, z) and four points `radius` away, so a thing
-- stood there does not hang over a slope.
function Kit.groundUnder(x: number, z: number, radius: number): number
	local h = Ground.heightAt(x, z)
	if radius > 0 then
		h = math.min(
			h,
			Ground.heightAt(x + radius, z),
			Ground.heightAt(x - radius, z),
			Ground.heightAt(x, z + radius),
			Ground.heightAt(x, z - radius)
		)
	end
	return h
end

-- The yaw that turns a frame's front (-Z) from (x, z) toward (tx, tz).
function Kit.faceYaw(x: number, z: number, tx: number, tz: number): number
	return math.atan2(-(tx - x), -(tz - z))
end

-- True in the farmland north of the river: the strip of fields between the
-- river bank and the roads to the camps, outside the camps and the road
-- corridors. OutsideField lays out its fields here and the forest stays out.
function Kit.farmland(x: number, z: number): boolean
	if z > MapLayout.RIVER.minZ - 4 or z < -262 or math.abs(x) < 18 or math.abs(x) > 305 then
		return false
	end
	for _, spawn in { MapLayout.ENEMY_SPAWNS.west, MapLayout.ENEMY_SPAWNS.east } do
		local dx, dz = x - spawn.x, z - spawn.z
		if dx * dx + dz * dz < (WorldPlan.CAMP_RADIUS + 2) ^ 2 then
			return false
		end
	end
	-- South of the road only: the fields lie between the road and the river.
	local road = WorldPlan.distanceToRoads(x, z)
	return road > WorldPlan.ROAD_HALF_WIDTH and z > Kit.roadZ(x)
end

-- The z of the camp road at x, north of the river (the routes from the
-- fork above the bridge out to the camps).
function Kit.roadZ(x: number): number
	local route = if x < 0 then MapLayout.ROUTES.west else MapLayout.ROUTES.east
	for i = 4, 2, -1 do
		local a, b = route[i], route[i - 1]
		local lo, hi = math.min(a.x, b.x), math.max(a.x, b.x)
		if x >= lo and x <= hi then
			local t = (x - a.x) / (b.x - a.x)
			return a.z + (b.z - a.z) * t
		end
	end
	return route[1].z
end

---------------------------------------------------------------------------
-- Saved models.

local placed = 0

-- Places a saved model (see Assets) `height` studs tall standing on `base`.
-- Its parts never fire Touched or block raycasts; unless `solid`, people walk
-- through them too. Returns nil if the place lacks the model.
function Kit.asset(name: string, parent: Instance, base: CFrame, height: number?, solid: boolean?): Model?
	local model = Assets.place(name, parent, base, height)
	if not model then
		return nil
	end
	local before = Build.count
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanTouch = false
			item.CanQuery = false
			if not solid then
				item.CanCollide = false
			end
			Build.count += 1
		end
	end
	placed += 1
	if placed % 40 == 0 or Build.count // 400 > before // 400 then
		task.wait()
	end
	return model
end

---------------------------------------------------------------------------
-- Rocks, ground and light.

-- A weathered rock about `size` studs tall at (x, z): the place's Boulder or
-- RockSmall model, or a few mossy blocks.
function Kit.rock(parent: Instance, x: number, z: number, size: number, yaw: number, solid: boolean?)
	local y = Kit.groundUnder(x, z, size * 0.45)
	local base = CFrame.new(x, y - size * 0.15, z) * CFrame.Angles(0, yaw, 0)
	if Kit.asset(if size >= 3 then "Boulder" else "RockSmall", parent, base, size, solid) then
		return
	end
	local model = Build.model("Rock", parent)
	local grey = Build.vary(Kit.colors.rock, 0.12)
	Kit.block(
		model,
		"rock",
		Vector3.new(size * 1.3, size, size * 1.05),
		base * CFrame.new(0, size * 0.42, 0) * CFrame.Angles(Kit.range(-0.2, 0.2), 0, Kit.range(-0.2, 0.2)),
		grey,
		if solid then "solid" else "decor"
	)
	Kit.block(
		model,
		"rock",
		Vector3.new(size * 0.75, size * 0.62, size * 0.7),
		base
			* CFrame.new(size * 0.55, size * 0.22, size * 0.25)
			* CFrame.Angles(Kit.range(-0.4, 0.4), Kit.range(0, 1.5), Kit.range(-0.4, 0.4)),
		Build.vary(grey, 0.08),
		"decor"
	)
	if size > 2 then
		Kit.block(
			model,
			"rock",
			Vector3.one * size * 0.38,
			base
				* CFrame.new(-size * 0.6, size * 0.1, -size * 0.3)
				* CFrame.Angles(Kit.range(-0.6, 0.6), Kit.range(0, 1.5), Kit.range(-0.6, 0.6)),
			Build.vary(grey, 0.1),
			"decor"
		)
	end
end

local patchLayer = 0

-- A patch of bare, trodden earth lying on the ground. Overlapping patches
-- get different thicknesses so their tops never flicker.
function Kit.dirtPatch(parent: Instance, x: number, z: number, width: number, length: number, yaw: number)
	patchLayer = patchLayer % 5 + 1
	local thick = 0.06 + patchLayer * 0.012
	Kit.block(
		parent,
		"dirt",
		Vector3.new(width, thick, length),
		CFrame.new(x, Ground.heightAt(x, z) - 0.03 + thick / 2, z) * CFrame.Angles(0, yaw, 0),
		Build.vary(Kit.colors.dirt, 0.08),
		"decor"
	)
end

function Kit.light(part: BasePart, range: number, brightness: number, shadows: boolean?)
	local light = Instance.new("PointLight")
	light.Range = range
	light.Brightness = brightness
	light.Color = Kit.colors.fireLight
	light.Shadows = shadows == true
	light.Parent = part
end

function Kit.fire(part: BasePart, size: number)
	local fire = Instance.new("Fire")
	fire.Size = size
	fire.Heat = size * 2
	fire.Color = rgb(255, 128, 40)
	fire.SecondaryColor = rgb(255, 60, 10)
	fire.Parent = part
end

-- Thin grey smoke rising from a part.
function Kit.smoke(part: BasePart, size: number, opacity: number)
	local smoke = Instance.new("Smoke")
	smoke.Size = size
	smoke.Opacity = opacity
	smoke.RiseVelocity = 5
	smoke.Color = Kit.colors.smoke
	smoke.Parent = part
end

-- An iron lantern with warm glass, centred at `centre` (about 1.4 tall:
-- 0.56 below the centre, 0.8 above), lit with one light.
function Kit.lantern(parent: Instance, centre: CFrame, range: number, shadows: boolean?)
	local iron = Kit.colors.iron
	Kit.block(parent, "iron", Vector3.new(0.85, 0.12, 0.85), centre * CFrame.new(0, -0.5, 0), iron, "decor")
	local glass = Kit.block(parent, Enum.Material.Neon, Vector3.new(0.6, 0.8, 0.6), centre, Kit.colors.glass, "decor")
	glass.Transparency = 0.3
	glass.Name = "LanternGlass"
	-- Two crossed iron frames show as bars down the middle of each pane.
	Kit.block(parent, "iron", Vector3.new(0.68, 0.84, 0.07), centre, iron, "decor")
	Kit.block(parent, "iron", Vector3.new(0.07, 0.84, 0.68), centre, iron, "decor")
	Kit.block(parent, "iron", Vector3.new(0.95, 0.14, 0.95), centre * CFrame.new(0, 0.48, 0), iron, "decor")
	Kit.block(
		parent,
		"iron",
		Vector3.new(0.45, 0.3, 0.45),
		centre * CFrame.new(0, 0.65, 0) * CFrame.Angles(0, math.pi / 4, 0),
		iron,
		"decor"
	)
	Kit.light(glass, range, 1.3, shadows)
end

return Kit
