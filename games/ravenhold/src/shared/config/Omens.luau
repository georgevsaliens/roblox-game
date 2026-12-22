--!strict
-- Omens: a twist on a wave, announced when its Prepare break begins so the
-- knights can plan for it. Which wave gets which omen is drawn afresh each run
-- (logic/Omens), so no two sieges run alike.
--
-- Multipliers apply to that wave only. `gold` multiplies what its kills pay.
-- `special` names something the services do in code.

export type Omen = {
	id: string,
	name: string,
	line: string, -- one sentence for the knights
	firstWave: number,
	weight: number,
	count: number, -- times as many invaders
	health: number,
	speed: number,
	damage: number, -- of the invaders' blows
	gold: number,
	champions: number, -- extra champions
	knightDamage: number, -- of the knights' blows
	valour: number, -- how fast knights gain Valour
	special: ("paymaster" | "duel" | "rams" | "archers" | "berserkers")?,
}

local function omen(fields: {
	id: string,
	name: string,
	line: string,
	firstWave: number,
	weight: number?,
	count: number?,
	health: number?,
	speed: number?,
	damage: number?,
	gold: number?,
	champions: number?,
	knightDamage: number?,
	valour: number?,
	special: ("paymaster" | "duel" | "rams" | "archers" | "berserkers")?,
}): Omen
	return {
		id = fields.id,
		name = fields.name,
		line = fields.line,
		firstWave = fields.firstWave,
		weight = fields.weight or 1,
		count = fields.count or 1,
		health = fields.health or 1,
		speed = fields.speed or 1,
		damage = fields.damage or 1,
		gold = fields.gold or 1,
		champions = fields.champions or 0,
		knightDamage = fields.knightDamage or 1,
		valour = fields.valour or 1,
		special = fields.special,
	}
end

local Omens: { Omen } = {
	omen({
		id = "paymaster",
		name = "The Paymaster",
		line = "Their paymaster marches with the horde. Bring him down before he flees with the gold!",
		firstWave = 2,
		weight = 1.4,
		special = "paymaster",
	}),
	omen({
		id = "swarm",
		name = "The Horde Swells",
		line = "Half as many again, but weaker. Cut wide!",
		firstWave = 3,
		count = 1.5,
		health = 0.65,
		gold = 0.8,
	}),
	omen({
		id = "forced_march",
		name = "Forced March",
		line = "They come at a run. Be ready early. +30% gold.",
		firstWave = 3,
		speed = 1.35,
		count = 0.9,
		gold = 1.3,
	}),
	omen({
		id = "blessing",
		name = "Elara's Blessing",
		line = "The Princess prays for you: +25% damage, and Valour fills twice as fast.",
		firstWave = 3,
		knightDamage = 1.25,
		valour = 2,
	}),
	omen({
		id = "duel",
		name = "Trial of Champions",
		line = "Two champions lead the wave. Their purses are full.",
		firstWave = 4,
		champions = 2,
		count = 0.75,
		special = "duel",
	}),
	omen({
		id = "iron_company",
		name = "The Iron Company",
		line = "Veterans in good steel. Slower, tougher, and worth 50% more gold.",
		firstWave = 5,
		health = 1.35,
		speed = 0.9,
		count = 0.85,
		gold = 1.5,
	}),
	omen({
		id = "twin_rams",
		name = "Rams at the Gate",
		line = "An extra battering ram is coming. Meet it on the road! +20% gold.",
		firstWave = 6,
		gold = 1.2,
		special = "rams",
	}),
	omen({
		id = "arrow_storm",
		name = "Arrow Storm",
		line = "More archers than ever. Hunt them down or keep moving. +20% gold.",
		firstWave = 6,
		gold = 1.2,
		special = "archers",
	}),
	omen({
		id = "red_mist",
		name = "The Red Mist",
		line = "Berserkers lead the charge. Dodge and strike back! +35% gold.",
		firstWave = 7,
		gold = 1.35,
		special = "berserkers",
	}),
}

return Omens
