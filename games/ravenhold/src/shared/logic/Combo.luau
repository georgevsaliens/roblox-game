--!strict
-- The knight's combo chain, what each swing is worth, kill streaks and Valour.
-- Numbers are in config/Combat; a knight's boons come in as logic/Stats.

local CombatConfig = require("../config/Combat")
local Stats = require("./Stats")
local Weapons = require("../config/Weapons")

-- `hits` swings of the chain have connected; after `lapsesAt` it starts again.
export type Chain = { hits: number, lapsesAt: number }
export type Swing = {
	damage: number, -- before the knight's level and damage bonuses
	knockback: number,
	targets: number,
	reach: number,
	splash: number, -- share of `damage` for everyone else within Stats.SPLASH_RADIUS
}

local Combo = {}

-- Player attribute with the chain's `hits`, so the client knows which swing
-- will be the finisher and can show it as one.
Combo.ATTRIBUTE = "Combo"

function Combo.newChain(): Chain
	return { hits = 0, lapsesAt = 0 }
end

-- Whether a swing made now is the chain's finisher.
function Combo.isFinisher(chain: Chain, now: number): boolean
	return chain.hits >= CombatConfig.COMBO_LENGTH - 1 and now <= chain.lapsesAt
end

-- The chain after a swing made now. Only a swing that hit someone builds it.
function Combo.swung(chain: Chain, now: number, cooldown: number, connected: boolean): Chain
	local hits = if now <= chain.lapsesAt then chain.hits else 0
	if connected then
		hits = (hits + 1) % CombatConfig.COMBO_LENGTH
	end
	return { hits = hits, lapsesAt = now + cooldown + CombatConfig.COMBO_WINDOW }
end

-- How much harder the blow after a perfect dodge hits.
function Combo.riposte(stats: Stats.Stats): number
	return CombatConfig.RIPOSTE_DAMAGE + stats.riposte
end

-- What a melee swing does.
function Combo.swing(weapon: Weapons.Weapon, stats: Stats.Stats, finisher: boolean, riposte: boolean): Swing
	local damage = weapon.damage
	if finisher then
		damage *= CombatConfig.FINISHER_DAMAGE * stats.finisherDamage
	end
	if riposte then
		damage *= Combo.riposte(stats)
	end
	return {
		damage = damage,
		knockback = weapon.knockback * (if finisher then CombatConfig.FINISHER_KNOCKBACK else 1),
		targets = weapon.maxTargets + stats.targets + (if finisher then CombatConfig.FINISHER_EXTRA_TARGETS else 0),
		reach = weapon.reach + stats.reach,
		splash = if finisher then stats.finisherSplash else 0,
	}
end

-- How many streak tiers `kills` kills in a row have reached, 0 for none.
function Combo.streakTier(kills: number): number
	local reached = 0
	for tier, streak in CombatConfig.STREAKS do
		if kills >= streak.kills then
			reached = tier
		end
	end
	return reached
end

-- The gold for a kill that brings the streak to `kills`.
function Combo.killGold(gold: number, goldGain: number, kills: number): number
	local tier = Combo.streakTier(kills)
	local bonus = if tier > 0 then CombatConfig.STREAKS[tier].gold else 0
	return math.floor(gold * goldGain * (1 + bonus) + 0.5)
end

function Combo.valour(current: number, gain: number): number
	return math.clamp(current + gain, 0, CombatConfig.VALOUR_MAX)
end

return Combo
