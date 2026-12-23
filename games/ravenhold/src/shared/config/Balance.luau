--!strict
-- Numbers that tune a whole run: length, timing, money, levels and how the
-- horde grows with the number of knights on the server.

local Balance = {}

-- The run
Balance.MAX_WAVE = 20
Balance.INTERMISSION_SECONDS = 6 -- before wave 1 of a fresh run
Balance.FIRST_PREPARE_SECONDS = 12 -- the calm before wave 1: time to walk from spawn to the bridge
Balance.PREPARE_SECONDS = 20 -- between waves
Balance.EARLY_START_GOLD = 2 -- to every knight, for each second of the break they give up
Balance.END_SCREEN_SECONDS = 18 -- victory or defeat screen, then a new run

-- Castle
Balance.PRINCESS_HEALTH = 600
Balance.GATE_HEALTH = 1500
Balance.GATE_REPAIR_PRICE = 60 -- each repair restores GATE_REPAIR_FRACTION
Balance.GATE_REPAIR_FRACTION = 0.35
Balance.GATE_REINFORCE_PRICES = { 300, 700 } -- iron bands, then steel
Balance.GATE_REINFORCE_BONUS = 0.5 -- each reinforcement adds this much max health

-- Knights
Balance.START_GOLD = 120
Balance.PLAYER_BASE_HEALTH = 200
Balance.PLAYER_WALK_SPEED = 20
Balance.RESPAWN_SECONDS = 5
Balance.CRIT_CHANCE = 0.12
Balance.CRIT_MULTIPLIER = 1.6
Balance.LEVEL_DAMAGE_BONUS = 0.05 -- per level above 1
Balance.LEVEL_HEALTH_BONUS = 10 -- per level above 1
Balance.MAX_LEVEL = 30
Balance.WAVE_CLEAR_GOLD_BASE = 30
Balance.WAVE_CLEAR_GOLD_PER_WAVE = 8
Balance.WAVE_CLEAR_XP_PER_WAVE = 10

-- Troops
Balance.MAX_MELEE_TROOPS = 12 -- hired soldiers alive at once, across all knights

-- Ranged attacks can miss (logic/Combat.hitChance): this is the chance a shot
-- lands at point-blank range, falling to half of it at the shooter's full range.
Balance.ENEMY_ARCHER_ACCURACY = 0.75
Balance.BALLISTA_ACCURACY = 0.8

-- The horde
-- How much tougher each wave is than the last. Knights grow faster than this
-- looks: boons, levels and weapons. tools/sim shows what a change does.
Balance.ENEMY_HEALTH_PER_WAVE = 0.235
Balance.MAX_ENEMIES_ALIVE = 40 -- spawning pauses while this many are alive
Balance.SPAWN_INTERVAL = 0.9 -- seconds between enemies in a group, for one knight
Balance.GROUP_INTERVAL = 5 -- seconds between groups; the next comes at once when the field is empty
Balance.AGGRO_RANGE = 22 -- invaders turn to fight defenders this close

-- More knights on the server means a bigger, tougher horde. Extra knights first
-- add enemies (up to COUNT_MULTIPLIER_CAP times as many), then make them tougher.
Balance.COUNT_PER_EXTRA_PLAYER = 0.6
Balance.COUNT_MULTIPLIER_CAP = 3
Balance.HEALTH_PER_EXTRA_PLAYER = 0.25

return Balance
