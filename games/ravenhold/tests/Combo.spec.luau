--!strict
local CombatConfig = require("../src/shared/config/Combat")
local Combo = require("../src/shared/logic/Combo")
local Stats = require("../src/shared/logic/Stats")
local Weapons = require("../src/shared/config/Weapons")

local sword = Weapons[1]

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

return {
	["every third connected swing is a finisher"] = function()
		local chain = Combo.newChain()
		local finishers = {}
		for i = 1, 7 do
			local now = i * 0.5
			finishers[i] = Combo.isFinisher(chain, now)
			chain = Combo.swung(chain, now, 0.45, true)
		end
		for i, finisher in finishers do
			assert(finisher == (i % 3 == 0), `swing {i}`)
		end
	end,

	["a miss neither builds nor breaks the chain"] = function()
		local chain = Combo.swung(Combo.newChain(), 0, 0.45, false)
		assert(chain.hits == 0)
		chain = Combo.swung(chain, 0.5, 0.45, true)
		chain = Combo.swung(chain, 1, 0.45, true)
		chain = Combo.swung(chain, 1.5, 0.45, false)
		assert(chain.hits == 2 and Combo.isFinisher(chain, 2))
		-- A finisher that hits nothing is still there to be landed.
		chain = Combo.swung(chain, 2, 0.45, false)
		assert(Combo.isFinisher(chain, 2.5))
	end,

	["waiting too long starts the chain again"] = function()
		local chain = Combo.swung(Combo.newChain(), 0, 0.45, true)
		chain = Combo.swung(chain, 0.5, 0.45, true)
		local last = 0.5 + 0.45 + CombatConfig.COMBO_WINDOW
		assert(Combo.isFinisher(chain, last))
		assert(not Combo.isFinisher(chain, last + 0.01))
		assert(Combo.swung(chain, last + 0.01, 0.45, true).hits == 1)
	end,

	["an ordinary swing without boons is the weapon's own"] = function()
		local swing = Combo.swing(sword, Stats.neutral(), false, false)
		assert(swing.damage == sword.damage and swing.knockback == sword.knockback)
		assert(swing.targets == sword.maxTargets and swing.reach == sword.reach and swing.splash == 0)
	end,

	["finishers hit harder, shove further, reach one more foe and may splash"] = function()
		local stats = Stats.neutral()
		stats.finisherDamage = 1.45
		stats.finisherSplash = 0.6
		stats.targets = 2
		stats.reach = 2
		local swing = Combo.swing(sword, stats, true, false)
		assert(near(swing.damage, sword.damage * CombatConfig.FINISHER_DAMAGE * 1.45))
		assert(near(swing.knockback, sword.knockback * CombatConfig.FINISHER_KNOCKBACK))
		assert(swing.targets == sword.maxTargets + 2 + CombatConfig.FINISHER_EXTRA_TARGETS)
		assert(swing.reach == sword.reach + 2 and swing.splash == 0.6)
		assert(Combo.swing(sword, stats, false, false).splash == 0)
	end,

	["a riposte adds the boon to everyone's bonus"] = function()
		local stats = Stats.neutral()
		assert(near(Combo.riposte(stats), CombatConfig.RIPOSTE_DAMAGE))
		stats.riposte = 0.9
		assert(near(Combo.riposte(stats), CombatConfig.RIPOSTE_DAMAGE + 0.9))
		assert(near(Combo.swing(sword, stats, false, true).damage, sword.damage * Combo.riposte(stats)))
	end,

	["streak tiers start at their kill counts and raise kill gold"] = function()
		assert(Combo.streakTier(0) == 0 and Combo.streakTier(4) == 0)
		for tier, streak in CombatConfig.STREAKS do
			assert(Combo.streakTier(streak.kills) == tier)
			assert(Combo.streakTier(streak.kills - 1) == tier - 1)
		end
		assert(Combo.killGold(10, 1, 1) == 10)
		assert(Combo.killGold(10, 1.2, 1) == 12)
		assert(Combo.killGold(100, 1.2, CombatConfig.STREAKS[1].kills) == 132)
	end,

	["Valour stays between empty and full"] = function()
		assert(near(Combo.valour(10, 5), 15))
		assert(Combo.valour(98, 5) == CombatConfig.VALOUR_MAX)
		assert(Combo.valour(3, -5) == 0)
	end,
}
