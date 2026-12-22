--!strict
local Combat = require("../src/shared/logic/Combat")

return {
	["plain hit with no armour deals base damage"] = function()
		local amount, crit = Combat.damage(24, 1, 0, 0, 0.5)
		assert(amount == 24 and not crit, `{amount}`)
	end,

	["armour blocks a share and pierce cuts through it"] = function()
		local blocked = Combat.damage(100, 1, 0.45, 0, 0.5)
		local pierced = Combat.damage(100, 1, 0.45, 0.9, 0.5)
		assert(blocked == 55, `{blocked}`)
		assert(pierced == 96, `{pierced}`)
	end,

	["levels add damage and a low roll crits"] = function()
		local levelled = Combat.damage(100, 5, 0, 0, 0.5)
		assert(levelled == 120, `{levelled}`)
		local critAmount, crit = Combat.damage(100, 1, 0, 0, 0.01)
		assert(crit and critAmount == 160, `{critAmount}`)
	end,

	["ranged shots miss more often the farther they fly"] = function()
		assert(Combat.hitChance(0.8, 0, 100) == 0.8)
		assert(math.abs(Combat.hitChance(0.8, 50, 100) - 0.6) < 1e-9)
		assert(math.abs(Combat.hitChance(0.8, 100, 100) - 0.4) < 1e-9)
		assert(math.abs(Combat.hitChance(0.8, 300, 100) - 0.4) < 1e-9)
		assert(Combat.hitChance(1.5, 0, 100) == 1)
		assert(math.abs(Combat.hitChance(0.8, 10, 0) - 0.4) < 1e-9)
	end,

	["damage is never below 1"] = function()
		assert(Combat.damage(0.1, 1, 0.95, 0, 0.5) == 1)
		assert(Combat.mitigate(1, 0.9) == 1)
		assert(Combat.mitigate(100, 0.2) == 80)
	end,

	["a swing hits in front, within reach and arc"] = function()
		-- facing +Z, 110 degree arc, reach 8
		assert(Combat.inArc(0, 0, 0, 1, 0, 6, 8, 110, 0))
		assert(Combat.inArc(0, 0, 0, 1, 4, 5, 8, 110, 0)) -- about 39 degrees off
		assert(not Combat.inArc(0, 0, 0, 1, 6, 2, 8, 110, 0)) -- about 72 degrees off
		assert(not Combat.inArc(0, 0, 0, 1, 0, -5, 8, 110, 0)) -- behind
		assert(not Combat.inArc(0, 0, 0, 1, 0, 9, 8, 110, 0)) -- too far
		assert(Combat.inArc(0, 0, 0, 1, 0, 9, 8, 110, 1.5)) -- a big target is reached
	end,

	["something touching you counts even a little to the side"] = function()
		assert(Combat.inArc(0, 0, 0, 1, 2, 0, 8, 60, 1))
		assert(not Combat.inArc(0, 0, 0, 1, 0, -2, 8, 60, 1))
	end,

	["heavy armour resists knockback"] = function()
		assert(Combat.knockback(30, 0) == 30)
		assert(Combat.knockback(30, 0.5) < 30)
	end,

	["extra critical chance widens the roll"] = function()
		local _, plain = Combat.damage(100, 1, 0, 0, 0.2)
		local _, sharp = Combat.damage(100, 1, 0, 0, 0.2, 0.1)
		assert(not plain and sharp)
	end,

	["negative armour makes a blow hurt more"] = function()
		assert(Combat.mitigate(100, -0.25) == 125)
	end,

	["attacks keep to their pace over time, with a little slack for lag"] = function()
		local ok, readyAt = Combat.paced(0, 10, 0.5, 0.1)
		assert(ok and readyAt == 10.5)
		-- Slightly early is let through, but does not bring the next one forward.
		ok, readyAt = Combat.paced(readyAt, 10.42, 0.5, 0.1)
		assert(ok and readyAt == 11)
		ok, readyAt = Combat.paced(readyAt, 10.84, 0.5, 0.1)
		assert(not ok and readyAt == 11)
		-- Spamming lands no more blows than the pace allows.
		local landed = 0
		readyAt = 0
		for step = 0, 1000 do
			ok, readyAt = Combat.paced(readyAt, step * 0.01, 0.5, 0.1)
			landed += if ok then 1 else 0
		end
		assert(landed == 21, `{landed}`)
	end,
}
