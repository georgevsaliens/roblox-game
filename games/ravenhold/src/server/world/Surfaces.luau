--!strict
-- The realistic surfaces Ravenhold is built from: each is a base material plus
-- a MaterialVariant (a PBR texture set saved in the place's MaterialService).
-- Use them for anything a knight sees up close. If a variant is missing (for
-- example in a fresh place), the part simply shows its base material.
--
--   Surfaces.apply(part, "ashlar")
--   Build.part(parent, { ..., material = s.material, variant = s.variant })
--
-- Every variant was compared side by side with Roblox's own materials in a
-- playtest (December 2026). The generated ashlar, flagstone, oak beam, slate
-- roof and dirt textures read as cartoons (moss painted in, black outlines, a
-- blue tint, orange pebbles), so those surfaces use Roblox's own materials
-- (an empty variant). Part colours multiply the texture; colours that looked
-- right in that test: rubble masonry rgb(160, 154, 142), Cobblestone
-- (128, 124, 116), a Slate or RoofShingles roof (84, 86, 90), Wood (90, 70, 52),
-- Ground (112, 96, 76). Roblox's Limestone and Plaster render near white even
-- at rgb(160, 154, 142), so they need darker colours still.

export type Surface = { material: Enum.Material, variant: string }

local M = Enum.Material

-- The saved eight-stud swatch made individual stones nearly head-high.
-- Set the scale before constructing the map, without editing the place.
local materials = game:GetService("MaterialService")
local masonry = materials:FindFirstChild("RH_RubbleStone3", true) or materials:FindFirstChild("RH_RubbleStone", true)
if masonry and masonry:IsA("MaterialVariant") then
	masonry.StudsPerTile = 3.75
end

-- Large links read as striped, quilted sleeves on a human-sized arm.
local mail = materials:FindFirstChild("RH_Chainmail", true)
if mail and mail:IsA("MaterialVariant") then
	mail.StudsPerTile = 0.62
end

local Surfaces = {}

Surfaces.list = {
	-- Castle masonry
	dressed = { material = M.Sandstone, variant = "" }, -- cut blocks around openings
	ashlar = { material = M.Cobblestone, variant = if masonry then masonry.Name else "" }, -- coursed wall masonry
	rubble = { material = M.Cobblestone, variant = "" }, -- rough footings, bridge piers, small stone
	flagstone = { material = M.Slate, variant = "" }, -- walkways, keep floor, steps, copings
	cobbles = { material = M.Pebble, variant = "RH_Cobbles" }, -- courtyard and road paving
	-- Timber and roofs
	planks = { material = M.WoodPlanks, variant = "RH_OakPlanks" }, -- doors, floors, hoardings
	beam = { material = M.Wood, variant = "" }, -- posts, frames, beams
	slateRoof = { material = M.RoofShingles, variant = "" }, -- tower and keep roofs
	-- Garish yellow strands in close-up: keep thatch small, dark and far off.
	thatch = { material = M.Grass, variant = "RH_Thatch" }, -- stall and hut roofs
	plaster = { material = M.Plaster, variant = "RH_LimePlaster" }, -- timber-framed walls
	-- Metal, cloth, leather
	iron = { material = M.CorrodedMetal, variant = "RH_ForgedIron" }, -- bands, hinges, brackets
	-- Roblox's own Metal: the generated RH_Steel variant renders near-black.
	steel = { material = M.Metal, variant = "" }, -- blades, plate armour
	mail = { material = M.DiamondPlate, variant = "RH_Chainmail" }, -- mail shirts and coifs
	wool = { material = M.Fabric, variant = "RH_Wool" }, -- banners, tabards, awnings, tents
	leather = { material = M.Leather, variant = "RH_Leather" }, -- straps, grips, belts
	-- Ground and nature
	dirt = { material = M.Ground, variant = "" }, -- paths and camp ground on parts
	rock = { material = M.Rock, variant = "RH_MossyRock" }, -- boulders and cliffs
	bark = { material = M.Wood, variant = "RH_Bark" }, -- tree trunks and logs
} :: { [string]: Surface }

-- The surface by name. Errors on an unknown name so typos show up at once.
function Surfaces.get(name: string): Surface
	local surface = Surfaces.list[name]
	assert(surface, `unknown surface {name}`)
	return surface
end

-- Gives a part a surface's material and variant.
function Surfaces.apply(part: BasePart, name: string)
	local surface = Surfaces.get(name)
	part.Material = surface.material
	part.MaterialVariant = surface.variant
end

return Surfaces
