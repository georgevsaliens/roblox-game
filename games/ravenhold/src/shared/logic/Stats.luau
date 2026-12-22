--!strict
-- What a knight's boons add up to. Every number is neutral at the start of a
-- run (multipliers 1, extras 0); logic/Boons folds a knight's boons into one.
-- The server keeps each knight's current Stats in src/server/KnightStats.

export type Stats = {
	-- Multipliers, 1 = unchanged
	damage: number,
	attackSpeed: number,
	finisherDamage: number,
	championDamage: number, -- against champions and bosses
	moveSpeed: number,
	dodgeHaste: number, -- divides the dodge cooldown
	valourGain: number,
	furyDamage: number,
	goldGain: number, -- gold from kills
	troopDamage: number,
	troopHealth: number,
	defenceDamage: number,
	-- Extras, 0 = none
	critChance: number,
	reach: number, -- studs
	targets: number, -- more foes a swing hits
	arrows: number, -- more arrows a shot looses
	maxHealth: number,
	armor: number, -- share of damage blocked, added to armour (may be negative)
	killHeal: number, -- health for each kill
	lifesteal: number, -- share of damage dealt that heals
	thorns: number, -- share of a blow taken that is returned
	riposte: number, -- extra damage of the blow after a perfect dodge
	burn: number, -- damage a second, for BURN_SECONDS after a blow
	finisherSplash: number, -- share of a finisher that strikes everyone near
	furyRadius: number, -- studs
	secondWind: number, -- 1 = survives one killing blow a wave
}

local Stats = {}

Stats.BURN_SECONDS = 3
Stats.SPLASH_RADIUS = 9
Stats.SECOND_WIND_HEALTH = 0.35

function Stats.neutral(): Stats
	return {
		damage = 1,
		attackSpeed = 1,
		finisherDamage = 1,
		championDamage = 1,
		moveSpeed = 1,
		dodgeHaste = 1,
		valourGain = 1,
		furyDamage = 1,
		goldGain = 1,
		troopDamage = 1,
		troopHealth = 1,
		defenceDamage = 1,
		critChance = 0,
		reach = 0,
		targets = 0,
		arrows = 0,
		maxHealth = 0,
		armor = 0,
		killHeal = 0,
		lifesteal = 0,
		thorns = 0,
		riposte = 0,
		burn = 0,
		finisherSplash = 0,
		furyRadius = 0,
		secondWind = 0,
	}
end

return Stats
