--!strict
-- Levels, experience and the gold a wave pays out.
--
-- Levels last one run (no saving). Each level above 1 adds
-- Balance.LEVEL_DAMAGE_BONUS damage and Balance.LEVEL_HEALTH_BONUS health.

local Armor = require("../config/Armor")
local Balance = require("../config/Balance")

local Progression = {}

-- Experience needed to go from `level` to the next one.
function Progression.xpToNext(level: number): number
	return math.floor(40 * level ^ 1.5)
end

-- Adds `amount` experience. Returns the new level, the experience into that
-- level, and how many levels were gained.
function Progression.addXp(level: number, xp: number, amount: number): (number, number, number)
	local gained = 0
	xp += amount
	while level < Balance.MAX_LEVEL and xp >= Progression.xpToNext(level) do
		xp -= Progression.xpToNext(level)
		level += 1
		gained += 1
	end
	if level >= Balance.MAX_LEVEL then
		xp = 0
	end
	return level, xp, gained
end

-- A knight's maximum health for a level and armour tier.
function Progression.maxHealth(level: number, armorTier: number): number
	local bonus = 0
	for _, armor in Armor do
		if armor.tier == armorTier then
			bonus = armor.bonusHealth
		end
	end
	return Balance.PLAYER_BASE_HEALTH + Balance.LEVEL_HEALTH_BONUS * math.max(0, level - 1) + bonus
end

-- The fraction of incoming damage an armour tier blocks.
function Progression.armorReduction(armorTier: number): number
	for _, armor in Armor do
		if armor.tier == armorTier then
			return armor.reduction
		end
	end
	return 0
end

-- Gold each knight gets for surviving a wave.
function Progression.waveClearGold(wave: number): number
	return Balance.WAVE_CLEAR_GOLD_BASE + Balance.WAVE_CLEAR_GOLD_PER_WAVE * wave
end

-- Experience each knight gets for surviving a wave.
function Progression.waveClearXp(wave: number): number
	return Balance.WAVE_CLEAR_XP_PER_WAVE * wave
end

return Progression
