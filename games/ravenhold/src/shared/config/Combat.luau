--!strict
-- Numbers for the knight's fighting: combos, dodging, Valour and streaks.
-- Every bonus here is earned by doing something well, not handed out.

local Combat = {}

-- Combo: the third swing of a chain is a finisher. A swing continues the chain
-- if it comes within COMBO_WINDOW of the last swing's cooldown ending, and the
-- chain only builds on swings that hit something.
Combat.COMBO_LENGTH = 3
Combat.COMBO_WINDOW = 0.9
Combat.FINISHER_DAMAGE = 1.7
Combat.FINISHER_KNOCKBACK = 1.8
Combat.FINISHER_EXTRA_TARGETS = 1

-- Dodge: a quick roll during which blows miss. A blow that would have landed in
-- the first PERFECT_WINDOW seconds makes it a perfect dodge.
Combat.DODGE_SECONDS = 0.38 -- how long blows miss
Combat.PERFECT_WINDOW = 0.38
Combat.DODGE_SPEED = 46 -- studs a second while rolling
Combat.DODGE_COOLDOWN = 1.4
Combat.RIPOSTE_SECONDS = 2.5 -- a perfect dodge's bonus lasts this long
Combat.RIPOSTE_DAMAGE = 2.5 -- times the blow; the boon adds to it

-- Valour: 0 to 100. Full, it can be spent on Raven's Fury.
Combat.VALOUR_MAX = 100
Combat.VALOUR = {
	hit = 1.2,
	finisher = 4,
	kill = 5,
	champion = 30,
	perfect = 14,
	revive = 35,
}
Combat.FURY_DAMAGE = 120 -- plus the knight's level bonus
Combat.FURY_RADIUS = 18
Combat.FURY_KNOCKBACK = 55
Combat.FURY_PIERCE = 0.7
Combat.FURY_HEAL = 0.3 -- of the knight's own maximum health
Combat.FURY_RALLY_SECONDS = 8 -- knights and soldiers in reach hit harder this long
Combat.FURY_RALLY_DAMAGE = 0.25

-- Streak: kills no more than STREAK_SECONDS apart. Each tier raises kill gold.
Combat.STREAK_SECONDS = 7
Combat.STREAKS = {
	{ kills = 5, name = "RELENTLESS", gold = 0.1 },
	{ kills = 10, name = "UNBROKEN", gold = 0.2 },
	{ kills = 18, name = "RAVENOUS", gold = 0.35 },
	{ kills = 30, name = "LEGEND OF RAVENHOLD", gold = 0.5 },
} :: { { kills: number, name: string, gold: number } }

-- Invaders' blows
Combat.WINDUP = 0.42 -- seconds from an ordinary swing to its hit
Combat.HEAVY_WINDUP = 0.85 -- a champion's or black knight's heavy blow, marked on the ground
Combat.HEAVY_RADIUS = 8
Combat.HEAVY_DAMAGE = 2.3 -- times the ordinary blow: these are the ones to dodge
Combat.HEAVY_EVERY = 3 -- every third blow
Combat.SLAM_WINDUP = 1.15 -- a boss's slam
Combat.SLAM_RADIUS = 13
Combat.SLAM_DAMAGE = 2.2
Combat.SLAM_COOLDOWN = 7

-- Revive: another knight can raise a fallen one where they lie.
Combat.REVIVE_HOLD = 1.4
Combat.REVIVE_HEALTH = 0.6

return Combat
