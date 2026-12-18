--!strict
-- What a shop card shows for one item: already owned, locked until a later
-- wave, affordable, or too expensive. The server still decides every purchase;
-- this only picks the look of the card. Pure: no game, no Instances.

export type CardState = "owned" | "locked" | "affordable" | "expensive"

local ShopRules = {}

-- The set of weapon ids in a comma-separated list such as "arming_sword,longbow".
function ShopRules.parseOwned(csv: string?): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	if csv == nil then
		return owned
	end
	for id in string.gmatch(csv, "[^,%s]+") do
		owned[id] = true
	end
	return owned
end

-- The card state of an item. Wave is GameState.Wave (0 before the first wave
-- counts as wave 1, so wave-1 items are open during the first break).
function ShopRules.state(price: number, unlockWave: number, owned: boolean, gold: number, wave: number): CardState
	if owned then
		return "owned"
	end
	if math.max(wave, 1) < unlockWave then
		return "locked"
	end
	if gold >= price then
		return "affordable"
	end
	return "expensive"
end

-- Armour is owned when its tier is at or below the tier worn.
function ShopRules.armorOwned(tier: number, armorTier: number): boolean
	return tier <= armorTier
end

-- Names of items that unlock exactly at this wave, in catalogue order.
function ShopRules.unlockedAt(items: { { name: string, unlockWave: number } }, wave: number): { string }
	local names: { string } = {}
	for _, item in items do
		if item.unlockWave == wave and wave > 1 then
			table.insert(names, item.name)
		end
	end
	return names
end

return ShopRules
