--!strict
-- Renown: what a knight keeps between sieges. Every run earns some, won or
-- lost. Ranks give titles, a slightly fuller purse, and new boons in the draft
-- (config/Boons `rank`). Nothing here is sold.

local Renown = {}

Renown.MAX_RANK = 40
-- Renown needed to go from a rank to the next: BASE * rank ^ POWER.
Renown.BASE = 90
Renown.POWER = 1.15

-- What a run pays
Renown.PER_WAVE = 14 -- each wave cleared
Renown.PER_WAVE_GROWTH = 1.5 -- and this much more for each later wave
Renown.PER_KILL = 0.5
Renown.PER_CHAMPION = 6
Renown.PER_BOSS = 60
Renown.PER_REVIVE = 10
Renown.VICTORY = 250
Renown.FRIEND_BONUS = 0.1 -- for each friend on the server
Renown.FRIEND_BONUS_MAX = 0.3

Renown.GOLD_PER_RANK = 4 -- extra starting gold for each rank above 1
Renown.GOLD_MAX = 100

-- The title a knight carries from each rank on.
Renown.TITLES = {
	{ rank = 1, title = "Squire" },
	{ rank = 3, title = "Watchman" },
	{ rank = 5, title = "Man-at-Arms" },
	{ rank = 8, title = "Knight" },
	{ rank = 12, title = "Knight Banneret" },
	{ rank = 16, title = "Castellan" },
	{ rank = 21, title = "Baron" },
	{ rank = 27, title = "Earl" },
	{ rank = 33, title = "Duke" },
	{ rank = 40, title = "Champion of Ravenhold" },
} :: { { rank: number, title: string } }

return Renown
