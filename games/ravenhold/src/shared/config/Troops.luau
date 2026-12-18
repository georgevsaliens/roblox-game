--!strict
-- Soldiers a knight can hire, in shop order. All fight on foot with melee
-- weapons and follow the knight who hired them. Hired troops fight for the
-- whole run and heal between waves; a fallen soldier is gone. `reach` is how
-- far a blow lands.

export type Troop = {
	id: string,
	name: string,
	blurb: string,
	price: number,
	unlockWave: number,
	health: number,
	damage: number,
	cooldown: number,
	reach: number,
	speed: number,
	armor: number,
}

local Troops: { Troop } = {
	{
		id = "militia",
		name = "Militia Spearman",
		blurb = "A brave farmer with a spear. Cheap, and holds the line.",
		price = 60,
		unlockWave = 1,
		health = 120,
		damage = 11,
		cooldown = 1.1,
		reach = 8,
		speed = 14,
		armor = 0.05,
	},
	{
		id = "man_at_arms",
		name = "Man-at-Arms",
		blurb = "A trained soldier with sword and shield.",
		price = 150,
		unlockWave = 3,
		health = 240,
		damage = 18,
		cooldown = 1.0,
		reach = 6.5,
		speed = 14,
		armor = 0.2,
	},
	{
		id = "royal_knight",
		name = "Royal Knight",
		blurb = "A sworn knight of Ravenhold in full plate.",
		price = 420,
		unlockWave = 7,
		health = 520,
		damage = 34,
		cooldown = 1.0,
		reach = 7,
		speed = 15,
		armor = 0.4,
	},
}

return Troops
