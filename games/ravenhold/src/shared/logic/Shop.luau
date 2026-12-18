--!strict
-- Whether a knight may buy something from the shop, and for how much.
--
-- The server calls Shop.check with the knight's state before taking gold.
-- Weapons are bought once and kept for the run. Armour replaces the worn set
-- and only goes up. Troops are hired up to the number of posts.

local Armor = require("../config/Armor")
local Balance = require("../config/Balance")
local Troops = require("../config/Troops")
local Weapons = require("../config/Weapons")

export type Category = "weapon" | "armor" | "troop"
export type Buyer = {
	gold: number,
	wave: number, -- the wave being fought, or about to be fought in a Prepare break
	ownedWeapons: { [string]: boolean },
	armorTier: number,
	meleeTroops: number,
	rangedTroops: number,
}

local Shop = {}

function Shop.findWeapon(id: string): Weapons.Weapon?
	for _, weapon in Weapons do
		if weapon.id == id then
			return weapon
		end
	end
	return nil
end

function Shop.findArmor(id: string): Armor.Armor?
	for _, armor in Armor do
		if armor.id == id then
			return armor
		end
	end
	return nil
end

function Shop.findTroop(id: string): Troops.Troop?
	for _, troop in Troops do
		if troop.id == id then
			return troop
		end
	end
	return nil
end

-- Returns whether the purchase is allowed, a short message for the knight,
-- and the price to charge.
function Shop.check(category: string, id: string, buyer: Buyer): (boolean, string, number)
	local name: string, price: number, unlockWave: number
	if category == "weapon" then
		local weapon = Shop.findWeapon(id)
		if not weapon then
			return false, "Unknown weapon", 0
		end
		if buyer.ownedWeapons[id] then
			return false, `You already own the {weapon.name}`, 0
		end
		name, price, unlockWave = weapon.name, weapon.price, weapon.unlockWave
	elseif category == "armor" then
		local armor = Shop.findArmor(id)
		if not armor then
			return false, "Unknown armour", 0
		end
		if armor.tier <= buyer.armorTier then
			return false, "You already wear armour this good", 0
		end
		name, price, unlockWave = armor.name, armor.price, armor.unlockWave
	elseif category == "troop" then
		local troop = Shop.findTroop(id)
		if not troop then
			return false, "Unknown troop", 0
		end
		if troop.role == "melee" and buyer.meleeTroops >= Balance.MAX_MELEE_TROOPS then
			return false, "No room for more soldiers outside the gate", 0
		end
		if troop.role == "ranged" and buyer.rangedTroops >= Balance.MAX_RANGED_TROOPS then
			return false, "Every wall post is already manned", 0
		end
		name, price, unlockWave = troop.name, troop.price, troop.unlockWave
	else
		return false, "Unknown item", 0
	end

	if unlockWave > buyer.wave then
		return false, `{name} unlocks at wave {unlockWave}`, 0
	end
	if buyer.gold < price then
		return false, `Not enough gold ({price} needed)`, 0
	end
	return true, `Bought {name}!`, price
end

-- Parses Player.OwnedWeapons ("a,b,c") into a set.
function Shop.parseOwned(text: string): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	for id in string.gmatch(text, "[^,]+") do
		owned[id] = true
	end
	return owned
end

return Shop
