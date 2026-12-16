--!strict
-- Helpers for building the map from code. Every part is anchored, smooth and
-- brightly coloured (the cartoon look). Area modules (Town, Farm, ...) use these;
-- MapService calls each area's build() at server start.
--
-- Coordinates: Y is up. The island's grass is flat at Y = 0, so a part standing on
-- the ground has its bottom at Y = 0 (centre at Y = size.Y / 2).

local CollectionService = game:GetService("CollectionService")

local Build = {}

-- What kind of target goes at a spot. Points and size per tier: config/Targets.luau.
export type Tier = "Common" | "Rare" | "Epic" | "Legendary"

-- How a target moves. `amount` is studs, `period` is seconds per full cycle.
-- slide: side to side along the face's right vector, ±amount.
-- bob:   up and down, ±amount.
-- orbit: circles the spot at radius `amount`, spinning slowly so it shows every side.
export type Motion = { kind: "slide" | "bob" | "orbit", amount: number, period: number }

-- One place a target appears. `cframe` is the centre of the target's face; the
-- face is a double-sided disc whose flat sides point along cframe.LookVector.
-- `post = true` puts a wooden post under it down to whatever is below.
export type Spot = { cframe: CFrame, tier: Tier, motion: Motion?, post: boolean? }

Build.LAUNCH_PAD_TAG = "LaunchPad"

-- The shared palette. Prefer these so every area looks like one world.
Build.COLORS = {
	grass = Color3.fromRGB(96, 196, 76),
	grassDark = Color3.fromRGB(64, 150, 58),
	leaf = Color3.fromRGB(70, 180, 70),
	leafLight = Color3.fromRGB(130, 210, 80),
	trunk = Color3.fromRGB(120, 78, 44),
	wood = Color3.fromRGB(196, 140, 84),
	woodDark = Color3.fromRGB(140, 92, 52),
	woodLight = Color3.fromRGB(225, 180, 120),
	stone = Color3.fromRGB(170, 170, 180),
	stoneDark = Color3.fromRGB(120, 120, 132),
	sand = Color3.fromRGB(238, 214, 150),
	water = Color3.fromRGB(60, 190, 230),
	white = Color3.fromRGB(245, 245, 240),
	cream = Color3.fromRGB(250, 236, 200),
	black = Color3.fromRGB(35, 35, 40),
	red = Color3.fromRGB(230, 70, 60),
	orange = Color3.fromRGB(255, 150, 50),
	yellow = Color3.fromRGB(255, 215, 60),
	lime = Color3.fromRGB(160, 230, 60),
	teal = Color3.fromRGB(50, 200, 180),
	blue = Color3.fromRGB(60, 140, 240),
	purple = Color3.fromRGB(160, 90, 230),
	pink = Color3.fromRGB(255, 120, 170),
	glass = Color3.fromRGB(170, 225, 255),
}

-- CFrame at (x, y, z), turned `yawDegrees` about the vertical axis.
function Build.at(x: number, y: number, z: number, yawDegrees: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDegrees or 0), 0)
end

-- An empty Model to group one prop or building. Parent it yourself or pass `parent`.
function Build.model(name: string, parent: Instance?): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

local function finish<T>(part: T & BasePart, parent: Instance, color: Color3, material: Enum.Material?): T
	part.Anchored = true
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- A box centred at `cframe`.
function Build.block(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Size = size
	part.CFrame = cframe
	return finish(part, parent, color, material)
end

-- A wedge (ramp/roof slope) centred at `cframe`. The slope faces the cframe's front
-- (LookVector, local -Z) and rises toward its back: the low edge is at local -Z on
-- the bottom, the tall vertical face is at local +Z. (Checked in Studio.) So a ramp
-- you climb while walking in direction d needs a LookVector of -d. Roof: two wedges
-- back to back, each with LookVector pointing away from the ridge.
function Build.wedge(
	parent: Instance,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
): WedgePart
	local part = Instance.new("WedgePart")
	part.Size = size
	part.CFrame = cframe
	return finish(part, parent, color, material)
end

-- An upright cylinder centred at `cframe`, `height` tall along the cframe's UpVector.
-- For a lying-down cylinder, rotate the cframe (e.g. * CFrame.Angles(0, 0, math.rad(90))).
function Build.cylinder(
	parent: Instance,
	cframe: CFrame,
	height: number,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, diameter, diameter) -- a cylinder's axis is its X
	part.CFrame = cframe * CFrame.Angles(0, 0, math.rad(90))
	return finish(part, parent, color, material)
end

-- A sphere centred at `position`.
function Build.ball(
	parent: Instance,
	position: Vector3,
	diameter: number,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(diameter, diameter, diameter)
	part.Position = position
	return finish(part, parent, color, material)
end

-- A bouncy launch pad lying on the ground at `cframe` (its centre at ground level).
-- Stepping on it throws the player up; `power` is the upward speed (default 110,
-- about 30 studs high). LaunchPadController does the throwing.
function Build.launchPad(parent: Instance, cframe: CFrame, power: number?): Model
	local pad = Build.model("LaunchPad", parent)
	Build.cylinder(pad, cframe * CFrame.new(0, 0.3, 0), 0.6, 9, Build.COLORS.black)
	local top = Build.cylinder(pad, cframe * CFrame.new(0, 0.75, 0), 0.4, 7.5, Build.COLORS.lime, Enum.Material.Neon)
	top.Name = "Pad"
	top:SetAttribute("LaunchPower", power or 110)
	CollectionService:AddTag(top, Build.LAUNCH_PAD_TAG)
	-- Chevrons pointing up, so it reads as "jump here".
	for i = 0, 2 do
		local chevron = Build.wedge(
			pad,
			cframe * CFrame.new(0, 1.05 + i * 0.01, 1.5 - i * 1.5),
			Vector3.new(3, 0.2, 1),
			Build.COLORS.yellow,
			Enum.Material.Neon
		)
		chevron.CanCollide = false
	end
	return pad
end

return Build
