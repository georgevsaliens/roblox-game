--!strict
-- Helpers for building maps from code, and the MapDef every map returns. Every part
-- is anchored, smooth and brightly coloured (the cartoon look). Each map lives in
-- its own folder, maps/<Name>/, whose Map.luau returns a MapDef; MapService builds
-- one map at a time and swaps to the next between rounds.
--
-- Coordinates: Y is up. Every map's ground is flat at Y = 0 (see flatGround), so a
-- part standing on the ground has its bottom at Y = 0 (centre at Y = size.Y / 2).
-- Players stay inside x, z in [-200, 200] (MapService adds invisible walls there).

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

-- A map's sky and mood. MapService applies it to Lighting and its effects when the
-- map loads. Keep it easy on the eyes: brightness about 2, bloom subtle.
export type Lighting = {
	clockTime: number, -- 0..24
	brightness: number, -- Lighting.Brightness
	exposure: number, -- Lighting.ExposureCompensation; below 0 darkens (snow and sand need it)
	ambient: Color3,
	outdoorAmbient: Color3,
	atmosphere: { density: number, offset: number, color: Color3, decay: Color3, glare: number, haze: number },
	colorCorrection: { brightness: number, contrast: number, saturation: number, tint: Color3 },
	bloom: { intensity: number, size: number, threshold: number },
	sunRays: { intensity: number, spread: number },
	clouds: { cover: number, density: number, color: Color3 },
}

-- What a map's build() returns: where targets go, and where players spawn. Each
-- spawn is a CFrame on the ground (its Y is the floor height) whose LookVector is
-- the way players face when they appear; MapService puts a spawn pad there.
export type Built = { spots: { Spot }, spawns: { CFrame } }

-- One whole map. `build` gets an empty Model to fill (MapService parents it to
-- Workspace afterwards) and the Terrain, already cleared. It sets its own terrain
-- colours and water look (Terrain:SetMaterialColor, Terrain.WaterColor ...).
-- SetMaterialColor takes terrain materials only: Water there errors ("Unsupported
-- terrain material"; use Terrain.WaterColor), and so do part-only ones like Ice.
export type MapDef = {
	name: string, -- shown to players when the map comes up, e.g. "Bullseye Bay"
	lighting: Lighting,
	build: (parent: Model, terrain: Terrain) -> Built,
}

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

-- Flat terrain ground for a whole map, its surface exactly at y = 0, covering x and
-- z in [-half, half] (`half` a multiple of 4; 240 reaches past the walls at 200).
-- `pick(x, z)` names the material of the 4 x 4-stud column centred at (x, z): any
-- solid terrain material, or Water for a pool whose surface is at y = -2. Beneath
-- the top layer everything down to y = -24 is `bed`.
--
-- Why it writes voxels directly, measured in a playtest: terrain is made of 4-stud
-- voxels, and the Fill* functions round to them (FillCylinder's surface can only sit
-- at -2, 2, 6 ...). A full voxel layer up to y = -4 with a half-full layer on top
-- (y -4..0) puts the ground exactly at 0. Use parts, not terrain, for hills, cliffs
-- and rocks. Avoid Enum.Material.Grass: it grows tall blades through floors and
-- scripts may not turn that off (LeafyGrass has none).
function Build.flatGround(
	terrain: Terrain,
	half: number,
	pick: (x: number, z: number) -> Enum.Material,
	bed: Enum.Material
)
	local cells = half * 2 // 4
	local layers = 6 -- y -24..0, 4 studs each
	local materials: { { { Enum.Material } } } = {}
	local occupancies: { { { number } } } = {}
	for i = 1, cells do
		local x = -half + 4 * i - 2 -- voxel centre
		local materialColumn: { { Enum.Material } } = {}
		local occupancyColumn: { { number } } = {}
		for layer = 1, layers do
			materialColumn[layer] = {}
			occupancyColumn[layer] = {}
		end
		for k = 1, cells do
			local z = -half + 4 * k - 2
			local top = pick(x, z)
			for layer = 1, layers do
				local material, occupancy = bed, 1
				if top == Enum.Material.Water then
					if layer == layers then
						material, occupancy = Enum.Material.Water, 0.5 -- surface at -2
					elseif layer == layers - 1 then
						material = Enum.Material.Water
					end
				elseif layer == layers then
					material, occupancy = top, 0.5 -- surface at 0
				elseif layer == layers - 1 then
					material = top
				end
				materialColumn[layer][k] = material
				occupancyColumn[layer][k] = occupancy
			end
		end
		materials[i] = materialColumn
		occupancies[i] = occupancyColumn
	end
	local region = Region3.new(Vector3.new(-half, -4 * layers, -half), Vector3.new(half, 0, half))
	terrain:WriteVoxels(region, 4, materials, occupancies)
end

return Build
