--!strict
-- Body armour, from worst to best. Tier 0 is what every knight starts in.
-- Buying a tier replaces the one worn; it adds `bonusHealth` to the knight's
-- maximum health and takes `reduction` (0 to 1) off every blow they receive.

export type Armor = {
	id: string,
	tier: number,
	name: string,
	blurb: string,
	price: number,
	unlockWave: number,
	bonusHealth: number,
	reduction: number,
}

local Armor: { Armor } = {
	{
		id = "gambeson",
		tier = 0,
		name = "Gambeson",
		blurb = "Quilted linen. Better than nothing.",
		price = 0,
		unlockWave = 1,
		bonusHealth = 0,
		reduction = 0,
	},
	{
		id = "mail",
		tier = 1,
		name = "Mail Hauberk",
		blurb = "Riveted iron rings. +60 health, -10% damage taken.",
		price = 200,
		unlockWave = 2,
		bonusHealth = 60,
		reduction = 0.1,
	},
	{
		id = "plate",
		tier = 2,
		name = "Plate Harness",
		blurb = "Full steel plate. +150 health, -20% damage taken.",
		price = 650,
		unlockWave = 5,
		bonusHealth = 150,
		reduction = 0.2,
	},
	{
		id = "royal_plate",
		tier = 3,
		name = "Royal Guard Plate",
		blurb = "Gilded plate of the Princess's guard. +280 health, -32% damage taken.",
		price = 1600,
		unlockWave = 11,
		bonusHealth = 280,
		reduction = 0.32,
	},
}

return Armor
