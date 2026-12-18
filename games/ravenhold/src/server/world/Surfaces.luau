--!strict
-- The realistic surfaces Ravenhold is built from: each is a base material plus
-- a MaterialVariant (a PBR texture set saved in the place's MaterialService).
-- Use them for anything a knight sees up close. If a variant is missing (for
-- example in a fresh place), the part simply shows its base material.
--
--   Surfaces.apply(part, "ashlar")
--   Build.part(parent, { ..., material = s.material, variant = s.variant })

export type Surface = { material: Enum.Material, variant: string }

local M = Enum.Material

local Surfaces = {}

Surfaces.list = {
	-- Castle masonry
	ashlar = { material = M.Limestone, variant = "RH_AshlarStone" }, -- dressed wall blocks
	rubble = { material = M.Cobblestone, variant = "RH_RubbleStone" }, -- rough tower and footing stone
	flagstone = { material = M.Slate, variant = "RH_Flagstone" }, -- walkways, keep floor, steps
	cobbles = { material = M.Pebble, variant = "RH_Cobbles" }, -- courtyard and road paving
	-- Timber and roofs
	planks = { material = M.WoodPlanks, variant = "RH_OakPlanks" }, -- doors, floors, hoardings
	beam = { material = M.Wood, variant = "RH_OakBeam" }, -- posts, frames, beams
	slateRoof = { material = M.RoofShingles, variant = "RH_SlateRoof" }, -- tower and keep roofs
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
	dirt = { material = M.Ground, variant = "RH_Dirt" }, -- paths and camp ground on parts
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
