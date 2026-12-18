--!strict
-- Defences built on pads (MapLayout.PADS). A pad of `padKind` can hold one of
-- them. Level 1 costs levels[1].price to build; each later level is an upgrade
-- costing that level's price.
--
-- archer_post and ballista shoot the nearest enemy within `range`
-- (ballista bolts hit up to `pierce` enemies in a line).
-- oil pours on every enemy within `radius` of the gate every `cooldown` seconds.
-- caltrops hurt (`damage` per second) and slow (`slow`, 0 to 1) every enemy
-- within `radius`.

export type Level = {
	price: number,
	damage: number,
	cooldown: number,
	range: number,
	radius: number,
	pierce: number,
	slow: number,
}

export type Defense = {
	id: string,
	name: string,
	padKind: "wall" | "gate" | "field",
	blurb: string,
	unlockWave: number,
	levels: { Level },
}

local Defenses: { Defense } = {
	{
		id = "archer_post",
		name = "Archer Post",
		padKind = "wall",
		blurb = "A loyal archer who shoots the nearest invader.",
		unlockWave = 1,
		levels = {
			{ price = 120, damage = 16, cooldown = 1.5, range = 110, radius = 0, pierce = 1, slow = 0 },
			{ price = 160, damage = 24, cooldown = 1.3, range = 120, radius = 0, pierce = 1, slow = 0 },
			{ price = 260, damage = 36, cooldown = 1.0, range = 130, radius = 0, pierce = 1, slow = 0 },
		},
	},
	{
		id = "ballista",
		name = "Ballista",
		padKind = "wall",
		blurb = "A giant crossbow. Its bolts skewer several foes in a row.",
		unlockWave = 5,
		levels = {
			{ price = 320, damage = 110, cooldown = 4.5, range = 150, radius = 0, pierce = 3, slow = 0 },
			{ price = 380, damage = 170, cooldown = 4.0, range = 160, radius = 0, pierce = 4, slow = 0 },
			{ price = 520, damage = 250, cooldown = 3.5, range = 170, radius = 0, pierce = 5, slow = 0 },
		},
	},
	{
		id = "boiling_oil",
		name = "Boiling Oil",
		padKind = "gate",
		blurb = "Pours scalding oil on everyone battering the gate.",
		unlockWave = 3,
		levels = {
			{ price = 200, damage = 70, cooldown = 7, range = 0, radius = 15, pierce = 0, slow = 0 },
			{ price = 260, damage = 110, cooldown = 6, range = 0, radius = 16, pierce = 0, slow = 0 },
			{ price = 400, damage = 170, cooldown = 5, range = 0, radius = 18, pierce = 0, slow = 0 },
		},
	},
	{
		id = "caltrops",
		name = "Caltrops",
		padKind = "field",
		blurb = "Iron spikes on the road. Slow and wound the invaders.",
		unlockWave = 2,
		levels = {
			{ price = 70, damage = 6, cooldown = 0, range = 0, radius = 9, pierce = 0, slow = 0.35 },
			{ price = 110, damage = 10, cooldown = 0, range = 0, radius = 10, pierce = 0, slow = 0.45 },
			{ price = 180, damage = 16, cooldown = 0, range = 0, radius = 11, pierce = 0, slow = 0.55 },
		},
	},
}

return Defenses
