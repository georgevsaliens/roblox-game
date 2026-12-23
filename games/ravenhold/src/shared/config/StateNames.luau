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
	MELEE_TROOPS = "MeleeTroops", -- hired soldiers alive (all fight on foot)
	SKIP_VOTES = "SkipVotes", -- knights who pressed "start wave now" this break
	BOSS_NAME = "BossName", -- name of the boss on the field, "" if none
	BOSS_HEALTH = "BossHealth",
	BOSS_MAX_HEALTH = "BossMaxHealth",
	OMEN = "Omen", -- id of the coming or current wave's omen (config/Omens), "" if none

	-- Player attributes
	GOLD = "Gold",
	LEVEL = "Level",
	XP = "XP", -- progress within the current level
	XP_TO_NEXT = "XPToNext",
	KILLS = "Kills",
	ARMOR_TIER = "ArmorTier",
	OWNED_WEAPONS = "OwnedWeapons", -- comma-separated weapon ids, e.g. "arming_sword,longbow"
	VALOUR = "Valour", -- 0 to 100; at 100 Raven's Fury is ready
	STREAK = "Streak", -- kills in the current streak, 0 when it ends
	STREAK_ENDS_AT = "StreakEndsAt", -- workspace:GetServerTimeNow() when it lapses
	DODGE_READY_AT = "DodgeReadyAt", -- workspace:GetServerTimeNow() when the knight can dodge again
	RESPAWN_AT = "RespawnAt", -- while fallen: workspace:GetServerTimeNow() when they respawn
	RESCUER = "Rescuer", -- while fallen: name of the knight who can raise them, "" if none
	BOON_OFFER = "BoonOffer", -- the three boon ids to draft from, comma-separated; "" when none
	BOONS_PENDING = "BoonsPending", -- drafts waiting, the one on offer included
	BOONS = "Boons", -- boons held, "id:stacks" comma-separated
	RENOWN = "Renown", -- saved between sieges: total ever earned
	RANK = "Rank", -- Renown rank
	RANK_INTO = "RankInto", -- Renown into the current rank
	RANK_NEEDS = "RankNeeds", -- Renown from this rank to the next
	BEST_WAVE = "BestWave", -- saved: the most waves ever cleared in a siege
	OATHS = "Oaths", -- today's oaths, "id:progress" comma-separated (config/Oaths)

	Phases = {
		INTERMISSION = "Intermission", -- waiting to start a fresh run
		PREPARE = "Prepare", -- the break before a wave: build, hire, buy
		WAVE = "Wave", -- invaders attacking
		VICTORY = "Victory",
		DEFEAT = "Defeat",
	},

	-- Names over parts, drawn by NameplateController from the part's attributes.
	-- Set the attributes before adding the tag; remove the tag to take it down.
	Nameplate = {
		TAG = "Nameplate",
		TITLE = "Title",
		HINT = "Hint", -- a smaller line under it, or none
		HEIGHT = "Height", -- studs above the part
		RANGE = "Range", -- studs from which it shows
		THROUGH_WALLS = "ThroughWalls",
		HIDDEN_FROM = "HiddenFrom", -- UserId of a player who does not see it
	},

	-- Kinds of Remotes.Notify messages
	Notify = {
		BANNER = "banner", -- big centre title, e.g. "WAVE 3"
		TOAST = "toast", -- small line near the bottom, e.g. "Not enough gold"
		ALERT = "alert", -- red warning, e.g. "The gate has fallen!"
		LEVEL_UP = "levelup", -- text is the new level, e.g. "5"
		GOLD = "gold", -- text is the gold just earned, e.g. "+12"
		STREAK = "streak", -- "name|kills", a kill streak reached a new tier
		PERFECT = "perfect", -- a perfect dodge; text is ""
		OATH = "oath", -- "text|renown", an oath or feat was just fulfilled
		OMEN = "omen", -- "name|line", the coming wave's omen
	},
}

return StateNames
