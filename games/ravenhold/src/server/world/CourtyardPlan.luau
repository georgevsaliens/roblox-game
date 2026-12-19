--!strict
-- Ground footprints of the courtyard life (CourtyardLife, CourtyardMarket, CourtyardSquare and
-- the woodshed in CourtyardSheds), as boxes in studs. Each builder places its
-- cluster inside its box. Every box was checked by hand against
-- WorldPlan.COURTYARD_KEEP_CLEAR, WorldPlan.COURTYARD_PATHS, the cobbled paths
-- in CourtyardGround and the footprints of the buildings and older clutter.
-- Pure data, no Instances.

export type Box = { minX: number, maxX: number, minZ: number, maxZ: number }

local function box(minX: number, maxX: number, minZ: number, maxZ: number): Box
	return { minX = minX, maxX = maxX, minZ = minZ, maxZ = maxZ }
end

local Plan = {}

-- Against the north wall: a woodshed west of the old barrels (clear of the
-- sally port's torch at x = -29.5), and a water butt and tool rack east of the
-- guard shelter.
Plan.WOODSHED = box(-27.9, -22.7, -44, -38)
Plan.NORTH_STORE = box(28.6, 33.4, -43.6, -40.6)
-- Against the east wall, between the hay shed and the old barrels: a mason's
-- repair pile, and scaffolding with a hoist (its hanging stone is in the air
-- above x = 59.2).
Plan.REPAIR_PILE = box(59.6, 63.4, 24.6, 27.6)
Plan.SCAFFOLD = box(59.2, 63.6, 28, 40)
-- Against the east wall, between the armory and the east ladder drop.
Plan.EAST_STORE = box(58.4, 63.8, -9.2, -4.4)
-- Against the west wall, between the west hay and the barracks.
Plan.WEST_WOOD = box(-63.6, -60.4, 12.4, 15.2)
-- Against the south wall, east of the keep: the chicken coop and its run.
Plan.COOP = box(23.8, 28.8, 54.6, 63.6)
-- Against the east wall, between the old barrels and crates.
Plan.DUNG_HEAP = box(60.4, 63.2, 46.8, 49.2)
-- Free-standing clusters.
Plan.SUPPLY = box(26.4, 36, -18.8, -10) -- the smithy's cart, iron and charcoal
Plan.WELL_TROUGH = box(-21.6, -18.4, 10.8, 13.2) -- east of the well
Plan.LAUNDRY = box(-33.8, -23.2, 20.6, 23.4) -- before the barracks
Plan.HERB_GARDEN = box(42, 53, 38, 48.5) -- east of the keep
Plan.HAY_CART = box(44, 56, 18.5, 26.5) -- before the hay shed
-- Post-and-rail fencing on the south and west sides of the training yard. The
-- west run stops at z = 4, short of the line east ladder squads walk from
-- (50, 0) to the princess (it crosses x = 16 at z = 8.8).
Plan.TRAINING_RAIL_S = box(16.6, 33.4, 16.2, 17)
Plan.TRAINING_RAIL_W = box(15.8, 16.6, -6.2, 4)
-- The market.
Plan.BOOTH_WEST = box(-48.4, -44.4, -9.2, -4.4)
Plan.BOOTH_LANE = box(-29.5, -24.5, -13, -9.4)
Plan.BASKETS = box(-42, -39.8, -28, -25.5)

-- The open undercrofts shelter the existing braziers at (+/-14, -33).
-- The front three studs of each box are the projecting cloth sunshades.
Plan.WEAVERS = box(-19, -11, -36, -26)
Plan.WATCH = box(11, 20, -36, -25)
-- Lean-tos on the outer gallery posts. Their south eaves stop short of
-- the diagonal walks from spawn to the sally port and the east stair.
Plan.CLOTH_STORE = box(-23.1, -18.45, -36, -31.6)
Plan.WATCH_STORE = box(19.45, 24.3, -36, -31.6)
-- Goods set down beside the lantern posts at (-12,-24) and (12,-20).
Plan.WOOL_BALES = box(-15.6, -12.9, -25.1, -22.1)
Plan.PROVISIONS = box(10.4, 14.3, -24.5, -21.1)
Plan.DYER = box(-23, -15, -7, -2)
Plan.SHIELDS = box(22, 32, -9, -4)

return Plan
