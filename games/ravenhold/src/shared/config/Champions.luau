--!strict
-- Champions: a named, tougher invader who stands out in a wave. Each is an
-- ordinary kind (config/Enemies) with one of these traits. They pay well and
-- fill Valour. logic/Champions picks who is promoted.

export type Trait = {
	id: string,
	title: string, -- goes after the champion's name: "Osric the Swift"
	hint: string, -- how to beat them, on their nameplate
	firstWave: number,
	health: number, -- multipliers on the ordinary invader
	damage: number,
	speed: number,
	armor: number, -- added to armour
	leech: number, -- share of damage dealt that heals them
	rally: number, -- speed and damage bonus for invaders within RALLY_RADIUS
}

local Champions = {}

Champions.RALLY_RADIUS = 18
Champions.SCALE = 1.14 -- times the ordinary size
Champions.GOLD = 4 -- times the ordinary pay, to every knight
Champions.XP = 3

Champions.NAMES = {
	"Osric",
	"Wulfgar",
	"Brandt",
	"Hadrik",
	"Morwen",
	"Sigrun",
	"Torvald",
	"Ysolde",
	"Garrick",
	"Edda",
	"Ulric",
	"Rowena",
}

Champions.TRAITS = {
	{
		id = "stout",
		title = "the Stout",
		hint = "Takes a beating. Keep at it!",
		firstWave = 3,
		health = 3.2,
		damage = 1.1,
		speed = 0.95,
		armor = 0,
		leech = 0,
		rally = 0,
	},
	{
		id = "swift",
		title = "the Swift",
		hint = "Fast. Dodge, then strike.",
		firstWave = 3,
		health = 2,
		damage = 1.1,
		speed = 1.4,
		armor = 0,
		leech = 0,
		rally = 0,
	},
	{
		id = "savage",
		title = "the Savage",
		hint = "Hits like a ram. Don't get hit!",
		firstWave = 4,
		health = 2.2,
		damage = 1.8,
		speed = 1.05,
		armor = 0,
		leech = 0,
		rally = 0,
	},
	{
		id = "ironclad",
		title = "Ironclad",
		hint = "Heavy armour. Use a mace, a hammer or Raven's Fury.",
		firstWave = 6,
		health = 2.2,
		damage = 1.2,
		speed = 0.9,
		armor = 0.35,
		leech = 0,
		rally = 0,
	},
	{
		id = "leech",
		title = "Bloodletter",
		hint = "Heals with every hit. Dodge his blows!",
		firstWave = 7,
		health = 2.2,
		damage = 1.2,
		speed = 1.05,
		armor = 0.05,
		leech = 1.5,
		rally = 0,
	},
	{
		id = "standard",
		title = "Banner-bearer",
		hint = "Drives on everyone near. Kill him first!",
		firstWave = 5,
		health = 2.4,
		damage = 1,
		speed = 1,
		armor = 0.05,
		leech = 0,
		rally = 0.25,
	},
} :: { Trait }

return Champions
