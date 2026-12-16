--!strict
-- Target tiers: points, size and colour. Each player can hit each target once a round.
-- Read by TargetService (server), TargetController and HudController (client) and
-- logic/Scoring. Pure Luau: colours are RGB triples, converted where they are drawn.

export type Tier = "Common" | "Rare" | "Epic" | "Legendary"

export type TierInfo = {
	points: number,
	radius: number, -- studs, radius of the bullseye face
	rgb: { number }, -- ring colour
}

local Targets = {}

Targets.TIERS = {
	Common = { points = 10, radius = 2.5, rgb = { 235, 64, 64 } },
	Rare = { points = 20, radius = 2.2, rgb = { 50, 140, 255 } },
	Epic = { points = 35, radius = 1.7, rgb = { 170, 80, 255 } },
	-- Small, high and fast-moving on every map: the hardest shot.
	Legendary = { points = 75, radius = 1.6, rgb = { 255, 190, 30 } },
} :: { [Tier]: TierInfo }

-- The yellow centre: a hit within this fraction of the radius is a bullseye.
Targets.BULLSEYE_FRACTION = 0.3
Targets.BULLSEYE_MULTIPLIER = 2
-- How thick the disc is, in studs.
Targets.THICKNESS = 0.6

function Targets.isTier(value: unknown): boolean
	return type(value) == "string" and (Targets.TIERS :: any)[value] ~= nil
end

return Targets
