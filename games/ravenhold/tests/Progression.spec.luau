--!strict
local Balance = require("../src/shared/config/Balance")
local Progression = require("../src/shared/logic/Progression")

return {
	["levels need more experience as they go"] = function()
		assert(Progression.xpToNext(1) == 40)
		local last = 0
		for level = 1, 29 do
			local need = Progression.xpToNext(level)
			assert(need > last)
			last = need
		end
	end,

	["experience carries over into several levels"] = function()
		local level, xp, gained = Progression.addXp(1, 0, 40 + 113 + 5)
		assert(level == 3 and xp == 5 and gained == 2, `{level} {xp} {gained}`)
		local same, rest, none = Progression.addXp(3, 5, 10)
		assert(same == 3 and rest == 15 and none == 0)
	end,

	["level stops at the maximum"] = function()
		local level, xp = Progression.addXp(Balance.MAX_LEVEL - 1, 0, 1e9)
		assert(level == Balance.MAX_LEVEL and xp == 0)
	end,

	["health grows with level and armour"] = function()
		assert(Progression.maxHealth(1, 0) == Balance.PLAYER_BASE_HEALTH)
		assert(Progression.maxHealth(3, 0) == Balance.PLAYER_BASE_HEALTH + 20)
		assert(Progression.maxHealth(1, 2) == Balance.PLAYER_BASE_HEALTH + 150)
		assert(Progression.armorReduction(0) == 0 and Progression.armorReduction(3) > 0.3)
	end,

	["later waves pay more"] = function()
		assert(Progression.waveClearGold(1) == 38)
		assert(Progression.waveClearGold(10) > Progression.waveClearGold(9))
		assert(Progression.waveClearXp(5) == 50)
	end,
}
