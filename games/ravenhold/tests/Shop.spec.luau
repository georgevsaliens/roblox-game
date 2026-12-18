--!strict
local Balance = require("../src/shared/config/Balance")
local Shop = require("../src/shared/logic/Shop")

local function buyer(overrides: { [string]: any }?): Shop.Buyer
	local b: Shop.Buyer = {
		gold = 1000,
		wave = 5,
		ownedWeapons = { arming_sword = true },
		armorTier = 0,
		meleeTroops = 0,
		rangedTroops = 0,
	}
	for key, value in overrides or {} do
		(b :: any)[key] = value
	end
	return b
end

return {
	["a knight with gold buys an unlocked weapon"] = function()
		local ok, message, price = Shop.check("weapon", "longsword", buyer())
		assert(ok and price == 400, message)
	end,

	["owned weapons cannot be bought twice"] = function()
		local ok = Shop.check("weapon", "arming_sword", buyer())
		assert(not ok)
	end,

	["locked items say when they unlock"] = function()
		local ok, message = Shop.check("weapon", "war_hammer", buyer())
		assert(not ok and string.find(message, "wave 10") ~= nil, message)
	end,

	["not enough gold is refused with the price"] = function()
		local ok, message = Shop.check("weapon", "longsword", buyer({ gold = 10 }))
		assert(not ok and string.find(message, "400") ~= nil, message)
	end,

	["armour only goes up"] = function()
		assert((Shop.check("armor", "mail", buyer())))
		assert(not (Shop.check("armor", "mail", buyer({ armorTier = 2 }))))
	end,

	["troops stop at the number of posts"] = function()
		assert((Shop.check("troop", "militia", buyer())))
		assert(not (Shop.check("troop", "militia", buyer({ meleeTroops = Balance.MAX_MELEE_TROOPS }))))
		assert(not (Shop.check("troop", "crossbowman", buyer({ rangedTroops = Balance.MAX_RANGED_TROOPS }))))
	end,

	["unknown categories and ids are refused"] = function()
		assert(not (Shop.check("spell", "fireball", buyer())))
		assert(not (Shop.check("weapon", "laser", buyer())))
	end,

	["owned list parses from the attribute text"] = function()
		local owned = Shop.parseOwned("arming_sword,longbow")
		assert(owned.arming_sword and owned.longbow and not owned.halberd)
		assert(next(Shop.parseOwned("")) == nil)
	end,
}
