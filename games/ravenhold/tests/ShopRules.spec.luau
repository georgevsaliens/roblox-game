--!strict
local ShopRules = require("../src/shared/logic/ShopRules")

return {
	["parseOwned reads a comma list"] = function()
		local owned = ShopRules.parseOwned("arming_sword, longbow")
		assert(owned.arming_sword and owned.longbow)
		assert(owned.halberd == nil)
		assert(next(ShopRules.parseOwned(nil)) == nil)
		assert(next(ShopRules.parseOwned("")) == nil)
	end,
	["state picks owned, locked, affordable or expensive"] = function()
		assert(ShopRules.state(150, 2, true, 0, 0) == "owned")
		assert(ShopRules.state(150, 2, false, 999, 1) == "locked")
		assert(ShopRules.state(150, 2, false, 150, 2) == "affordable")
		assert(ShopRules.state(150, 2, false, 149, 5) == "expensive")
	end,
	["wave 0 counts as wave 1"] = function()
		assert(ShopRules.state(60, 1, false, 120, 0) == "affordable")
		assert(ShopRules.state(150, 2, false, 999, 0) == "locked")
	end,
	["armour at or below the worn tier is owned"] = function()
		assert(ShopRules.armorOwned(0, 0))
		assert(ShopRules.armorOwned(1, 2))
		assert(not ShopRules.armorOwned(3, 2))
	end,
	["unlockedAt lists items new at this wave, never at wave 1"] = function()
		local items = {
			{ name = "Sword", unlockWave = 1 },
			{ name = "Mace", unlockWave = 2 },
			{ name = "Axe", unlockWave = 2 },
		}
		local names = ShopRules.unlockedAt(items, 2)
		assert(#names == 2 and names[1] == "Mace" and names[2] == "Axe")
		assert(#ShopRules.unlockedAt(items, 1) == 0)
		assert(#ShopRules.unlockedAt(items, 3) == 0)
	end,
}
