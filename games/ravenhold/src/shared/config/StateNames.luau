--!strict
-- Names of the replicated state the server keeps and the client reads.
--
-- Run state lives as attributes on a Folder ReplicatedStorage.GameState
-- (created by src/server/State). Each knight's own state lives as attributes on
-- their Player. Read with GetAttribute and watch with
-- GetAttributeChangedSignal; only the server writes them.

local StateNames = {
	FOLDER = "GameState",

	-- GameState attributes
	PHASE = "Phase", -- one of StateNames.Phases
	WAVE = "Wave", -- current wave, 0 before the first
	MAX_WAVE = "MaxWave",
	PHASE_ENDS_AT = "PhaseEndsAt", -- workspace:GetServerTimeNow() when the countdown ends; 0 = none
	ENEMIES_LEFT = "EnemiesLeft", -- invaders alive or still to come this wave
	PRINCESS_HEALTH = "PrincessHealth",
	PRINCESS_MAX_HEALTH = "PrincessMaxHealth",
	GATE_HEALTH = "GateHealth",
	GATE_MAX_HEALTH = "GateMaxHealth",
	GATE_TIER = "GateTier", -- reinforcements bought, 0 to #Balance.GATE_REINFORCE_PRICES
	KNIGHTS = "Knights", -- players on the server
	HORDE_SIZE = "HordeSize", -- enemy count multiplier from player count, e.g. 1.5
	HORDE_TOUGHNESS = "HordeToughness", -- enemy health multiplier from player count
	MELEE_TROOPS = "MeleeTroops", -- melee troops alive
	RANGED_TROOPS = "RangedTroops", -- crossbowmen alive
	SKIP_VOTES = "SkipVotes", -- knights who pressed "start wave now" this break
	BOSS_NAME = "BossName", -- name of the boss on the field, "" if none
	BOSS_HEALTH = "BossHealth",
	BOSS_MAX_HEALTH = "BossMaxHealth",

	-- Player attributes
	GOLD = "Gold",
	LEVEL = "Level",
	XP = "XP", -- progress within the current level
	XP_TO_NEXT = "XPToNext",
	KILLS = "Kills",
	ARMOR_TIER = "ArmorTier",
	OWNED_WEAPONS = "OwnedWeapons", -- comma-separated weapon ids, e.g. "arming_sword,longbow"

	Phases = {
		INTERMISSION = "Intermission", -- waiting to start a fresh run
		PREPARE = "Prepare", -- the break before a wave: build, hire, buy
		WAVE = "Wave", -- invaders attacking
		VICTORY = "Victory",
		DEFEAT = "Defeat",
	},

	-- Kinds of Remotes.Notify messages
	Notify = {
		BANNER = "banner", -- big centre title, e.g. "WAVE 3"
		TOAST = "toast", -- small line near the bottom, e.g. "Not enough gold"
		ALERT = "alert", -- red warning, e.g. "The gate has fallen!"
		LEVEL_UP = "levelup", -- text is the new level, e.g. "5"
		GOLD = "gold", -- text is the gold just earned, e.g. "+12"
	},
}

return StateNames
