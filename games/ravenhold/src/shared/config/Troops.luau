--!strict
-- Soldiers a knight can hire, in shop order. Hired troops fight for the whole
-- run and heal between waves; a fallen soldier is gone. Melee troops hold the
-- line in front of the gate, crossbowmen shoot from the north wall.
-- `reach` is melee reach for "melee" troops and shooting range for "ranged".

export type Troop = {
	id: string,
	name: string,
	role: "melee" | "ranged",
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
		role = "melee",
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
		role = "melee",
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
		id = "crossbowman",
		name = "Crossbowman",
		role = "ranged",
		blurb = "Shoots invaders from the north wall.",
		price = 180,
		unlockWave = 4,
		health = 100,
		damage = 26,
		cooldown = 2.2,
		reach = 120,
		speed = 12,
		armor = 0.05,
	},
	{
		id = "royal_knight",
		name = "Royal Knight",
		role = "melee",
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
