--!strict
--!native
-- One siege, played by simulated knights in steps of a tenth of a second (the
-- pace of the server's own loop). Positions are on the ground plane. What is
-- modelled, and what is not, is in README.md; numbers come from the build.

local Build = require("./Build")
local Choices = require("./Choices")
local Players = require("./Players")
local Rng = require("./Rng")

local TICK = 0.1

-- How bodies meet: what Roblox's physics decides and no config says. Fitted to
-- the baseline bot runs by `calibrate.luau ... fit`, and to nothing else. FROZEN.
local FIT = {
	knock = 0.17, -- a shove of n studs a second moves a body n times this far
	stagger = 0, -- seconds a shove holds up a foe's next blow
	beside = 0.62, -- chance that a second foe in the arc is really struck
	engage = 0.23, -- seconds between reaching a foe and the first swing at it
	soldierLag = 0.94, -- seconds a soldier loses between blows, finding his place
}

-- Read from Roblox's default character: 1% of full health a second.
local REGEN = 0.01
local HOLD_Z = -112 -- the castle end of the bridge, where the tutorial sends knights
local FAR_Z = -175 -- invaders beyond this are left to come
local PATIENCE = 8 -- until they have stood still for about this long (a skilled player goes out sooner)
local MAX_WAVE_SECONDS = 900 -- a wave still running then counts as stalled
local ALARM_SECONDS = 10 -- between "The Princess is under attack!" alarms
local KNIGHT_RADIUS = 1.5
local BOT_LAG = 0.15 -- seconds from a windup until the playtest bot's dodge counts on the server

export type Knight = {
	team: string,
	kind: Players.Kind,
	bot: number?, -- the playtest bot's skill, when this is the bot
	x: number,
	z: number,
	inside: boolean,
	hp: number,
	max: number,
	armor: number,
	radius: number,
	alive: boolean,
	respawnAt: number,
	gold: number,
	level: number,
	xp: number,
	weapon: any,
	bow: any,
	owned: { [string]: boolean },
	armorTier: number,
	target: any,
	lookAt: number, -- when to think about a target again
	idleUntil: number,
	busyUntil: number,
	nextSwing: number,
	engagedAt: number,
	goHome: boolean,
	retreating: boolean,
	errand: string?,
	chain: any,
	dodgeAt: number,
	safeUntil: number,
	dodgeReadyAt: number,
	perfect: boolean,
	riposteUntil: number,
	valour: number,
	valourFullAt: number,
	ralliedUntil: number,
	streak: number,
	streakUntil: number,
	secondWindWave: number,
	stats: any,
	held: { [string]: number },
	pending: number,
	taste: { [string]: number },
	log: { [string]: number }, -- everything counted in the run
	builds: { string }, -- boons in the order they were taken
}

export type Options = {
	kind: string,
	knights: number,
	seed: number,
	rank: number?,
	forced: string?, -- a boon taken as often as allowed, for the boon experiment
	forcedStacks: number?, -- how many times at most
	noDefences: boolean?, -- sanity check: nobody hires, builds or repairs
	bot: number?, -- play as tools/playtest-bot.luau at this skill
	stopAt: number?, -- end the run after this many seconds
	trace: boolean?,
}

local Siege = { FIT = FIT }

local function clamp(value: number, low: number, high: number): number
	return if value < low then low elseif value > high then high else value
end

function Siege.run(build: Build.Build, options: Options): any
	local Balance = build.config.Balance
	local Map = build.config.MapLayout
	local CombatConfig = build.config.Combat
	local Combat = build.logic.Combat
	local Progression = build.logic.Progression
	local Waves = build.logic.Waves
	local C = build.constants
	local features = build.features
	local fighting = features.combat
	local random = Rng.new(options.seed, 1)
	local planRandom = Rng.new(options.seed, 2)

	local neutral = if build.logic.Stats then build.logic.Stats.neutral() else nil
	local MELEE_WINDUP = C["EnemyService.MELEE_WINDUP"]
	local DOUBLE_TIME = C["EnemyService.DOUBLE_TIME"]
	local DOUBLE_Z = C["EnemyService.DOUBLE_TIME_UNTIL_Z"]
	local LEASH = Balance.AGGRO_RANGE * C["EnemyService.LEASH"]
	local CLIMB = C["EnemyService.CLIMB_SECONDS"] + 0.6
	local ARROW_SPEED = C["EnemyService.ARROW_SPEED"]
	local GUARD = C["TroopService.GUARD_RADIUS"]
	local SPLASH = C["DefenseService.BALLISTA_SPLASH"]
	local SHARED_XP = C["PlayerDataService.SHARED_XP"]
	local newFoes = features.champions -- the invaders' newer ways (EnemyService, README)
	local REACH_SLACK = C["EnemyService.REACH_SLACK"]
	local STRAGGLERS = C["EnemyService.STRAGGLERS"]

	local wall = Map.WALL
	local PORT_X = Map.SALLY_PORT_CENTER.x
	local PORT_OUT_Z, PORT_IN_Z = Map.SALLY_PORT_OUTSIDE.z, Map.SALLY_PORT_INSIDE.z

	local now = 0
	local wave = 0
	local won, lost, stalled = false, false, false
	local princess: any = {
		team = "princess",
		x = Map.PRINCESS.x,
		z = Map.PRINCESS.z,
		inside = true,
		hp = Balance.PRINCESS_HEALTH,
		max = Balance.PRINCESS_HEALTH,
		armor = 0,
		radius = 4,
		alive = true,
	}
	local gate = { hp = Balance.GATE_HEALTH, max = Balance.GATE_HEALTH, tier = 0, broken = false }
	local pads: { any } = {}
	for _, pad in Map.PADS do
		table.insert(pads, {
			id = pad.id,
			kind = pad.kind,
			x = pad.position.x,
			z = pad.position.z,
			built = nil :: any,
			level = 0,
			nextShot = 0,
			owner = nil :: any,
		})
	end
	local knights: { Knight } = {}
	local troops: { any } = {}
	local enemies: { any } = {}
	local shots: { any } = {} -- arrows on their way to a defender
	local plan: any = nil
	local waveDamage, waveValour, waveGold, foeSpeed, foeDamage = 1, 1, 1, 1, 1
	local waveHurt = 0
	local leftToSpawn = 0
	local alarmAt, princessHitAt = -math.huge, -math.huge
	local trace: { string } = {}
	local function note(text: string)
		if options.trace then
			table.insert(trace, string.format("%7.1f  %s", now, text))
		end
	end

	local bot = options.bot
	for i = 1, options.knights do
		local kind = Players[options.kind]
		local taste: { [string]: number } = {}
		for _, what in { "attack", "defence", "castle", "dodge" } do
			taste[what] = math.exp(0.35 * Rng.normal(random))
		end
		local owned = { arming_sword = true }
		local knight: Knight = {
			team = "knight",
			kind = kind,
			bot = bot,
			x = Map.PLAYER_SPAWN.x + 3 * (i - 1),
			z = Map.PLAYER_SPAWN.z,
			inside = true,
			hp = Progression.maxHealth(1, 0),
			max = Progression.maxHealth(1, 0),
			armor = 0,
			radius = KNIGHT_RADIUS,
			alive = true,
			respawnAt = 0,
			gold = Balance.START_GOLD,
			level = 1,
			xp = 0,
			weapon = build.weapons.arming_sword,
			bow = nil,
			owned = owned,
			armorTier = 0,
			target = nil,
			lookAt = 0,
			idleUntil = 0,
			busyUntil = 0,
			nextSwing = 0,
			engagedAt = 0,
			goHome = false,
			retreating = false,
			errand = nil,
			chain = if fighting then build.logic.Combo.newChain() else nil,
			dodgeAt = math.huge,
			safeUntil = 0,
			dodgeReadyAt = 0,
			perfect = false,
			riposteUntil = 0,
			valour = 0,
			valourFullAt = math.huge,
			ralliedUntil = 0,
			streak = 0,
			streakUntil = 0,
			secondWindWave = 0,
			stats = neutral,
			held = {},
			pending = 0,
			taste = taste,
			log = {},
			builds = {},
		}
		-- Extra starting gold for a returning knight's rank.
		local renown = build.config.Renown
		if features.renown and renown then
			knight.gold += math.min(renown.GOLD_MAX, renown.GOLD_PER_RANK * ((options.rank or 1) - 1))
		end
		table.insert(knights, knight)
	end

	local function count(knight: Knight?, name: string, by: number?)
		if knight then
			knight.log[name] = (knight.log[name] or 0) + (by or 1)
		end
	end

	-- Money, experience, health ------------------------------------------------

	local function refreshHealth(knight: Knight, fully: boolean)
		local newMax = Progression.maxHealth(knight.level, knight.armorTier)
		if knight.stats then
			newMax = math.max(60, newMax + knight.stats.maxHealth)
		end
		local gain = math.max(0, newMax - knight.max)
		knight.max = newMax
		if knight.alive then
			knight.hp = if fully then newMax else math.min(newMax, knight.hp + gain)
		end
		knight.armor = Progression.armorReduction(knight.armorTier)
	end

	local function addXp(knight: Knight, amount: number)
		local level, xp, gained = Progression.addXp(knight.level, knight.xp, math.floor(amount))
		knight.level, knight.xp = level, xp
		if gained > 0 then
			refreshHealth(knight, true)
			count(knight, "levels", gained)
		end
	end

	local function addGold(knight: Knight, amount: number)
		knight.gold += math.floor(amount)
		count(knight, "goldEarned", math.floor(amount))
	end

	-- Moving --------------------------------------------------------------------

	local function isInside(x: number, z: number): boolean
		return x > wall.minX and x < wall.maxX and z > wall.minZ and z < wall.maxZ
	end

	-- Whether two fighters are on the same side of the walls, or both in the
	-- broken gate.
	local function meets(a: any, b: any): boolean
		return a.inside == b.inside or (gate.broken and math.abs(a.x) < 12 and math.abs(b.x) < 12)
	end

	-- Where to walk now to get to (gx, gz): through the sally port (or the broken
	-- gate) between field and courtyard, and over the bridge.
	local function steer(x: number, z: number, gx: number, gz: number, port: boolean): (number, number)
		local here, there = isInside(x, z), isInside(gx, gz)
		if here ~= there or (port and math.abs(x - PORT_X) < 2.5 and z > PORT_OUT_Z and z < PORT_IN_Z) then
			local px = if gate.broken and (not port or math.abs(x) < math.abs(x - PORT_X)) then 0 else PORT_X
			if px == PORT_X and not port then
				return gx, gz
			end
			local passage = math.abs(x - px) < 2.5 and z > PORT_OUT_Z - 2 and z < PORT_IN_Z + 2
			if passage then
				return px, if there then PORT_IN_Z + 2.5 else PORT_OUT_Z - 2.5
			end
			return px, if here then PORT_IN_Z else PORT_OUT_Z
		end
		if math.abs(x) <= 10 and z > -172 and z < -116 then
			-- On the bridge: along it, until off its far or near end.
			if gz <= -172 or gz >= -116 then
				return clamp(gx, -6, 6), if gz <= -172 then -174 else -114
			end
		elseif (z < -144) ~= (gz < -144) then
			return 0, if z < -144 then -170 else -118
		end
		return gx, gz
	end

	-- One step toward (gx, gz). Returns the distance that was left before it.
	local function walk(unit: any, gx: number, gz: number, speed: number, port: boolean): number
		local sx, sz = gx, gz
		if not (unit.wades and unit.mode == "ladder") then
			sx, sz = steer(unit.x, unit.z, gx, gz, port)
		end
		local dx, dz = sx - unit.x, sz - unit.z
		local distance = math.sqrt(dx * dx + dz * dz)
		local step = speed * TICK
		if distance <= step then
			unit.x, unit.z = sx, sz
		elseif distance > 0 then
			unit.x += dx / distance * step
			unit.z += dz / distance * step
		end
		unit.inside = isInside(unit.x, unit.z)
		return distance
	end

	-- Blows on invaders ----------------------------------------------------------

	local function killed(foe: any, killer: Knight?, credit: Knight?)
		foe.alive = false
		local paid = killer or credit
		if not paid then
			return
		end
		local def = foe.def
		local gold = def.gold * waveGold
		if def.guest then
			gold = Waves.purse(wave) * waveGold
		elseif foe.champion then
			gold *= build.config.Champions.GOLD
		end
		gold = math.floor(gold + 0.5)
		if killer then
			local pay = gold
			if fighting then
				killer.streak = if now <= killer.streakUntil then killer.streak + 1 else 1
				killer.streakUntil = now + CombatConfig.STREAK_SECONDS
				killer.log.bestStreak = math.max(killer.log.bestStreak or 0, killer.streak)
				pay = build.logic.Combo.killGold(gold, if killer.stats then killer.stats.goldGain else 1, killer.streak)
			end
			addGold(killer, pay)
			addXp(killer, def.xp)
			count(killer, "kills")
			for _, other in knights do
				if other ~= killer then
					addXp(other, def.xp * SHARED_XP)
				end
			end
			if killer.stats and killer.alive then
				killer.hp = math.min(killer.max, killer.hp + killer.stats.killHeal)
			end
		else
			addGold(paid, gold)
			addXp(paid, def.xp)
			count(paid, "assists")
		end
		for _, knight in knights do
			if foe.champion or def.guest then
				if knight ~= paid then
					addGold(knight, gold)
				end
				if foe.champion then
					addXp(knight, def.xp * (build.config.Champions.XP - 1))
					count(knight, "champions")
				end
			end
			if def.boss then
				count(knight, "bosses")
			end
		end
	end

	local function heal(knight: Knight, amount: number)
		if knight.alive and amount > 0 then
			knight.hp = math.min(knight.max, knight.hp + amount)
		end
	end

	local earnsValour = true -- false while Raven's Fury strikes
	local function gainValour(knight: Knight, amount: number)
		if not fighting then
			return
		end
		local mult = if knight.stats then knight.stats.valourGain else 1
		local before = knight.valour
		knight.valour = math.min(CombatConfig.VALOUR_MAX, before + amount * mult * waveValour)
		if knight.valour >= CombatConfig.VALOUR_MAX and before < CombatConfig.VALOUR_MAX then
			knight.valourFullAt = now
		end
	end

	-- `extraCrit` is added to the build's own critical chance by choosing the roll.
	local function strike(
		foe: any,
		base: number,
		pierce: number,
		killer: Knight?,
		credit: Knight?,
		level: number,
		extraCrit: number,
		fromX: number,
		fromZ: number,
		knock: number
	): number
		if not foe.alive then
			return 0
		end
		local roll = if random() < Balance.CRIT_CHANCE + extraCrit then 0 else 0.999999
		local amount = Combat.damage(base, level, foe.armor, pierce, roll)
		-- The full blow, more than was left included, as Studio's own feedback counts it.
		count(killer or credit, if killer then "dealt" else "dealtByOthers", amount)
		if killer and killer.stats then
			heal(killer, math.min(amount, foe.hp) * killer.stats.lifesteal)
		end
		foe.hp -= amount
		if foe.hp <= 0 then
			killed(foe, killer, credit)
			if killer and fighting and earnsValour then
				local valour = CombatConfig.VALOUR
				gainValour(killer, if foe.champion or foe.def.boss then valour.champion else valour.kill)
			end
		elseif knock > 0 and foe.resist < 1 then
			local dx, dz = foe.x - fromX, foe.z - fromZ
			local distance = math.sqrt(dx * dx + dz * dz)
			if distance > 0.01 then
				local push = Combat.knockback(knock, foe.armor) * (1 - foe.resist) * FIT.knock
				foe.x += dx / distance * push
				foe.z += dz / distance * push
				foe.nextAttack = math.max(foe.nextAttack, now + FIT.stagger)
			end
		end
		return amount
	end

	local function damageMult(knight: Knight): number
		local mult = waveDamage
		if knight.stats then
			mult *= knight.stats.damage
		end
		if now < knight.ralliedUntil then
			mult *= 1 + CombatConfig.FURY_RALLY_DAMAGE
		end
		return mult
	end

	local reached: { any } = {} -- scratch: foes in the arc, nearest first
	local function swing(knight: Knight, target: any, cooldown: number)
		local weapon = knight.weapon
		local stats = knight.stats
		local Combo = build.logic.Combo
		count(knight, "swings")
		local connects = random() < (if knight.bot then 1 else knight.kind.hitRate)
		local reach = weapon.reach + (if stats then stats.reach else 0)
		local lookX, lookZ = target.x - knight.x, target.z - knight.z
		table.clear(reached)
		if connects then
			for _, foe in enemies do
				if foe.alive and foe.onGround and meets(foe, knight) then
					local dx, dz = foe.x - knight.x, foe.z - knight.z
					local squared = dx * dx + dz * dz
					local limit = reach + foe.radius
					if
						squared <= limit * limit
						and Combat.inArc(0, 0, lookX, lookZ, dx, dz, reach, weapon.arc, foe.radius)
					then
						foe.squared = squared
						table.insert(reached, foe)
					end
				end
			end
		end
		local damage, knock = weapon.damage, weapon.knockback
		local limit, splash = weapon.maxTargets + (if stats then stats.targets else 0), 0
		if fighting then
			local finisher = Combo.isFinisher(knight.chain, now)
			local riposte = now <= knight.riposteUntil
			local blow = Combo.swing(weapon, stats or neutral, finisher, riposte)
			knight.chain = Combo.swung(knight.chain, now, cooldown, #reached > 0)
			damage, knock, limit, splash = blow.damage, blow.knockback, blow.targets, blow.splash
			if #reached > 0 then
				if riposte then
					knight.riposteUntil = 0
					count(knight, "ripostes")
				end
				if finisher then
					count(knight, "finishers")
					gainValour(knight, CombatConfig.VALOUR.finisher)
				end
			end
		end
		if #reached == 0 then
			return
		end
		table.sort(reached, function(a: any, b: any): boolean
			return a.squared < b.squared
		end)
		damage *= damageMult(knight)
		local crit = if stats then stats.critChance else 0
		local struck: { [any]: boolean } = {}
		local n = 0
		for i, foe in reached do
			if n >= limit then
				break
			end
			if i == 1 or random() < FIT.beside then
				n += 1
				struck[foe] = true
				count(knight, "hits")
				if fighting then
					gainValour(knight, CombatConfig.VALOUR.hit)
				end
				local mult = if stats and (foe.champion or foe.def.boss) then stats.championDamage else 1
				local x, z = knight.x, knight.z
				strike(foe, damage * mult, weapon.armorPierce, knight, nil, knight.level, crit, x, z, knock)
				if stats and stats.burn > 0 then
					foe.burn = stats.burn
					foe.burnBy = knight
					foe.burnBites = build.logic.Stats.BURN_SECONDS
					if foe.burnAt <= now then
						foe.burnAt = now + 1
					end
				end
			end
		end
		if splash > 0 then
			local radius = build.logic.Stats.SPLASH_RADIUS
			for _, foe in enemies do
				if foe.alive and foe.onGround and not struck[foe] then
					local dx, dz = foe.x - knight.x, foe.z - knight.z
					if math.sqrt(dx * dx + dz * dz) - foe.radius <= radius then
						local x, z = knight.x, knight.z
						strike(foe, damage * splash, weapon.armorPierce, knight, nil, knight.level, crit, x, z, knock)
					end
				end
			end
		end
	end

	local function shoot(knight: Knight, target: any)
		local bow = knight.bow
		local stats = knight.stats
		count(knight, "shots")
		local arrows = 1 + (if stats then stats.arrows else 0)
		local base = bow.damage * damageMult(knight)
		local loosed = 0
		for _, foe in enemies do
			if loosed >= arrows then
				break
			end
			if foe == target or (loosed > 0 and foe.alive and foe.onGround) then
				loosed += 1
				if random() < knight.kind.aim then
					local crit = if stats then stats.critChance else 0
					strike(
						foe,
						base,
						bow.armorPierce,
						knight,
						nil,
						knight.level,
						crit,
						knight.x,
						knight.z,
						bow.knockback
					)
					if fighting then
						gainValour(knight, CombatConfig.VALOUR.hit)
					end
				end
			end
		end
	end

	local function fury(knight: Knight)
		local stats = knight.stats
		knight.valour = 0
		knight.valourFullAt = math.huge
		count(knight, "furies")
		local radius = CombatConfig.FURY_RADIUS + (if stats then stats.furyRadius else 0)
		for _, other in knights do
			local dx, dz = other.x - knight.x, other.z - knight.z
			if dx * dx + dz * dz <= radius * radius then
				other.ralliedUntil = now + CombatConfig.FURY_RALLY_SECONDS
			end
		end
		heal(knight, knight.max * CombatConfig.FURY_HEAL)
		local damage = CombatConfig.FURY_DAMAGE * damageMult(knight) * (if stats then stats.furyDamage else 1)
		local pierce, knock = CombatConfig.FURY_PIERCE, CombatConfig.FURY_KNOCKBACK
		local crit = if stats then stats.critChance else 0
		earnsValour = false
		for _, foe in enemies do
			if foe.alive and foe.onGround then
				local dx, dz = foe.x - knight.x, foe.z - knight.z
				if math.sqrt(dx * dx + dz * dz) - foe.radius <= radius then
					local mult = if stats and (foe.champion or foe.def.boss) then stats.championDamage else 1
					local x, z = knight.x, knight.z
					strike(foe, damage * mult, pierce, knight, nil, knight.level, crit, x, z, knock)
				end
			end
		end
		earnsValour = true
	end

	-- Blows on defenders -----------------------------------------------------------

	local function die(knight: Knight)
		knight.alive = false
		knight.respawnAt = now + Balance.RESPAWN_SECONDS
		knight.target = nil
		knight.riposteUntil = 0
		knight.streakUntil = 0
		if fighting then
			knight.chain = build.logic.Combo.newChain()
		end
		knight.errand = nil
		knight.retreating = false
		knight.dodgeAt = math.huge
		count(knight, "deaths")
	end

	local function hurt(victim: any, base: number, foe: any)
		if not victim.alive then
			return
		end
		if victim.team == "knight" then
			local knight: Knight = victim
			if now < knight.safeUntil then
				if knight.perfect then
					knight.perfect = false
					knight.riposteUntil = now + CombatConfig.RIPOSTE_SECONDS
					count(knight, "perfects")
					gainValour(knight, CombatConfig.VALOUR.perfect)
				end
				return
			end
			local block = knight.armor + (if knight.stats then knight.stats.armor else 0)
			local blow = base * plan.knightDamage
			local amount = math.max(1, math.floor(blow * (1 - clamp(block, -1, 0.8)) + 0.5))
			knight.hp -= amount
			waveHurt += amount
			count(knight, "damageTaken", amount)
			count(knight, "timesHurt")
			if foe and foe.leech > 0 then
				foe.hp = math.min(foe.max, foe.hp + amount * foe.leech)
			end
			if foe and foe.alive and knight.stats and knight.stats.thorns > 0 then
				strike(foe, blow * knight.stats.thorns, 1, knight, nil, 1, -1, knight.x, knight.z, 0)
			end
			if knight.hp <= 0 then
				if knight.stats and knight.stats.secondWind > 0 and knight.secondWindWave ~= wave then
					knight.secondWindWave = wave
					knight.hp = knight.max * build.logic.Stats.SECOND_WIND_HEALTH
				else
					die(knight)
				end
			end
		else
			victim.hp -= Combat.mitigate(base, victim.armor)
			if victim == princess then
				princessHitAt = now
			end
			if victim.hp <= 0 then
				victim.alive = false
				if victim == princess then
					lost = true
				end
			end
		end
	end

	-- A knight sees a blow coming and may answer it: with a dodge where the build
	-- has one, otherwise by stepping out of its reach, if there is time.
	local function foresee(knight: Knight, lands: number, clear: number, chance: number, foe: any)
		local kind = knight.kind
		if knight.bot then
			-- As tools/playtest-bot.luau: one decision a blow, and at once.
			if fighting and foe and now >= knight.dodgeReadyAt and knight.dodgeAt == math.huge then
				if random() < knight.bot * 0.7 then
					knight.dodgeAt = now + BOT_LAG
				end
			end
			return
		end
		if now < knight.idleUntil or random() >= kind.read * chance then
			return
		end
		local reactsAt = now + kind.reaction * math.exp(0.2 * Rng.normal(random))
		if fighting and now >= knight.dodgeReadyAt and knight.dodgeAt == math.huge then
			local at = math.max(reactsAt, lands - CombatConfig.DODGE_SECONDS / 2 + kind.timing * Rng.normal(random))
			if at < lands + 0.1 then
				knight.dodgeAt = at
			end
		elseif reactsAt + clear / Balance.PLAYER_WALK_SPEED < lands then
			if foe then
				foe.whiff = true
			else -- a marked circle: outside it, that one blow misses
				knight.safeUntil = math.max(knight.safeUntil, lands + 0.05)
				knight.perfect = false
			end
			knight.busyUntil = math.max(knight.busyUntil, lands + 0.15)
			count(knight, "stepsAway")
		end
	end

	-- Invaders -------------------------------------------------------------------

	-- Where a group starts when hardly anyone is left on the field (EnemyService).
	local MUSTER: { [string]: any } = { west = { x = -120, z = -233 }, east = { x = 120, z = -233 } }
	local FLEE = { { x = 0, z = -118 }, { x = 0, z = -170 }, { x = 0, z = -186 }, { x = -90, z = -215 } }

	local function spawn(entry: any, fromMuster: boolean)
		local def = build.enemies[entry.enemy]
		if not def then
			return
		end
		local trait = nil
		if entry.champion and build.config.Champions then
			for _, candidate in build.config.Champions.TRAITS do
				if candidate.id == entry.champion.trait then
					trait = candidate
				end
			end
		end
		local ladder = entry.route == "ladder"
		local route = if ladder then Map.LADDER_ROUTES[entry.side] else Map.ROUTES[entry.side]
		local camp = if fromMuster then MUSTER[entry.side] else Map.ENEMY_SPAWNS[entry.side]
		if ladder and newFoes then
			-- Along the road and over the bridge first. (The baseline sends them straight
			-- through the river, past whoever holds the bridge, and in Studio they get over.)
			local road: { any } = {}
			for _, point in Map.ROUTES[entry.side] do
				if point.z < route[1].z then
					table.insert(road, point)
				end
			end
			for _, point in route do
				table.insert(road, point)
			end
			route = road
		end
		local angle, away = random() * math.pi * 2, random() * 10
		local health = math.floor(def.health * plan.healthMultiplier * (if trait then trait.health else 1))
		local armor = if trait then math.min(0.8, def.armor + trait.armor) else def.armor
		local resist = if def.gateOnly then 1 elseif def.boss then 0.9 elseif trait then 0.6 else clamp(armor, 0, 0.6)
		table.insert(enemies, {
			def = def,
			champion = trait ~= nil,
			trait = trait,
			alive = true,
			onGround = true,
			inside = false,
			x = camp.x + math.cos(angle) * away,
			z = camp.z + math.sin(angle) * away,
			hp = health,
			max = health,
			armor = armor,
			resist = resist,
			radius = if def.gateOnly then 5 else 1.5 * def.scale * (if trait then build.config.Champions.SCALE else 1),
			speed = def.speed * foeSpeed * (if trait then trait.speed else 1),
			damage = def.damage * foeDamage * (if trait then trait.damage else 1),
			leech = if trait then trait.leech else 0,
			rally = if trait then trait.rally else 0,
			heavy = newFoes and (trait ~= nil or def.heavy == true),
			strikes = nil,
			strikesUntil = 0,
			doneAt = nil,
			blows = 0,
			slamAt = 0,
			side = entry.side,
			route = route,
			waypoint = if fromMuster then 3 else 2,
			mode = if ladder then "ladder" else "march",
			wades = ladder and not newFoes, -- goes through the river
			target = nil,
			scanAt = 0,
			nextAttack = 0,
			blowAt = math.huge,
			blowOn = nil,
			blowArea = 0,
			blowDamage = 0,
			blowX = 0,
			blowZ = 0,
			spreadX = (random() - 0.5) * 16,
			spreadZ = (random() - 0.5) * 6,
			slowUntil = 0,
			slow = 0,
			climbUntil = 0,
			burn = 0,
			burnAt = 0,
			burnBites = 0,
			burnBy = nil,
			stoodX = 0,
			stoodZ = 0,
			stoodSince = now,
			squared = 0,
			whiff = false,
		})
	end

	local function warnCircle(foe: any)
		for _, other in knights do
			local dx, dz = other.x - foe.blowX, other.z - foe.blowZ
			local from = math.sqrt(dx * dx + dz * dz)
			if other.alive and from <= foe.blowArea + 1 then
				foresee(other, foe.blowAt, foe.blowArea + 0.5 - from, 1, nil)
			end
		end
	end

	local function beginBlow(foe: any, target: any, distance: number)
		local def = foe.def
		local knight: Knight? = if target.team == "knight" then target else nil
		local damage = foe.damage
		foe.nextAttack = now + def.cooldown * (0.85 + random() * 0.3)
		if def.ranged then
			local x, z = foe.x - target.x, foe.z - target.z
			local flat = math.sqrt(x * x + z * z)
			if random() < Combat.hitChance(Balance.ENEMY_ARCHER_ACCURACY, flat, def.reach) then
				local lands = now + flat / ARROW_SPEED
				table.insert(shots, { at = lands, target = target, damage = damage, foe = foe })
				if knight and fighting then
					foresee(knight, lands, math.huge, 0.5, nil)
				end
			end
			return
		end
		foe.blows += 1
		foe.blowOn = target
		foe.blowArea = 0
		foe.blowDamage = damage
		foe.blowAt = now + MELEE_WINDUP
		if newFoes then
			foe.strikes = target
			if foe.heavy and foe.blows % CombatConfig.HEAVY_EVERY == 0 then
				foe.blowAt = now + CombatConfig.HEAVY_WINDUP
				foe.blowArea = CombatConfig.HEAVY_RADIUS
				foe.blowDamage = damage * CombatConfig.HEAVY_DAMAGE
				foe.blowX, foe.blowZ = target.x, target.z
				foe.nextAttack = math.max(foe.nextAttack, foe.blowAt) + MELEE_WINDUP
			end
			foe.strikesUntil = foe.blowAt + C["EnemyService.STRIKER_REST"]
		end
		foe.nextAttack = math.max(foe.nextAttack, foe.blowAt)
		local clear = math.max(0.5, def.reach + REACH_SLACK - distance)
		if foe.blowArea > 0 then
			warnCircle(foe)
		elseif knight then
			foresee(knight, foe.blowAt, clear, 1, foe)
		end
	end

	-- A boss strikes the ground around itself.
	local function slam(foe: any)
		foe.slamAt = now + CombatConfig.SLAM_WINDUP + CombatConfig.SLAM_COOLDOWN
		foe.nextAttack = now + CombatConfig.SLAM_WINDUP + foe.def.cooldown / 2
		foe.blowAt = now + CombatConfig.SLAM_WINDUP
		foe.blowArea = CombatConfig.SLAM_RADIUS
		foe.blowDamage = foe.damage * CombatConfig.SLAM_DAMAGE
		foe.blowX, foe.blowZ = foe.x, foe.z
		foe.blowOn = princess
		warnCircle(foe)
	end

	-- Whether there is room to swing at a target: a crowd takes turns on a knight.
	local function mayStrike(foe: any, target: any): boolean
		if not newFoes or target.team ~= "knight" or foe.def.boss or foe.champion or foe.def.ranged then
			return true
		end
		local striking = 0
		for _, other in enemies do
			if other ~= foe and other.alive and other.strikes == target and other.strikesUntil > now then
				striking += 1
			end
		end
		return striking < C["EnemyService.MAX_STRIKERS"]
	end

	local function landBlow(foe: any)
		foe.blowAt = math.huge
		local target = foe.blowOn
		if foe.blowArea > 0 then
			for _, list in { knights :: { any }, troops, { princess } } do
				for _, unit in list do
					local dx, dz = unit.x - foe.blowX, unit.z - foe.blowZ
					if
						unit.alive
						and meets(unit, foe)
						and math.sqrt(dx * dx + dz * dz) <= foe.blowArea + (if unit == princess then 4 else 0)
					then
						hurt(unit, foe.blowDamage, foe)
					end
				end
			end
			return
		end
		local dx, dz = target.x - foe.x, target.z - foe.z
		local whiff = foe.whiff
		foe.whiff = false
		if not whiff and math.sqrt(dx * dx + dz * dz) - target.radius <= foe.def.reach + REACH_SLACK then
			hurt(target, foe.blowDamage, foe)
		end
	end

	-- The nearest defender this invader may turn on, within `range`.
	local function findTarget(foe: any, range: number): any
		local best: any, bestDistance = nil, range
		local function consider(unit: any)
			if unit.alive and (unit.inside == foe.inside or gate.broken) then
				local dx, dz = unit.x - foe.x, unit.z - foe.z
				local distance = math.sqrt(dx * dx + dz * dz) - unit.radius
				if distance <= bestDistance then
					best, bestDistance = unit, distance
				end
			end
		end
		if foe.mode == "breach" or foe.mode == "inside" then
			consider(princess)
			local dx, dz = princess.x - foe.x, princess.z - foe.z
			if not foe.def.ranged and dx * dx + dz * dz < 18 * 18 then
				return princess
			end
		end
		for _, knight in knights do
			consider(knight)
		end
		for _, troop in troops do
			consider(troop)
		end
		return best
	end

	local function invade(foe: any)
		local def = foe.def
		if math.abs(foe.x - foe.stoodX) + math.abs(foe.z - foe.stoodZ) > 3 then
			foe.stoodX, foe.stoodZ, foe.stoodSince = foe.x, foe.z, now
		end
		if foe.burnBites > 0 and now >= foe.burnAt then
			foe.burnAt += 1
			foe.burnBites -= 1
			strike(foe, foe.burn, 1, foe.burnBy, nil, 1, -1, 0, 0, 0)
			if not foe.alive then
				return
			end
		end
		if foe.blowAt <= now then
			landBlow(foe)
			if not foe.alive then
				return
			end
		end
		if foe.mode == "climb" then
			if now >= foe.climbUntil then
				local drop = Map.LADDERS[foe.side].drop
				foe.x, foe.z = drop.x, drop.z
				foe.inside, foe.onGround = true, true
				foe.mode = "inside"
			end
			return
		end
		local straggler = newFoes and leftToSpawn <= 0 and #enemies <= STRAGGLERS
		local speed = foe.speed
		if now < (foe.drivenUntil or 0) then
			speed *= 1 + foe.driven
		end
		if foe.mode == "flee" then
			speed = C["EnemyService.FLEE_SPEED"]
		elseif newFoes and not foe.target then
			if foe.z < DOUBLE_Z then
				speed = clamp(speed * DOUBLE_TIME, C["EnemyService.MARCH_SPEED_MIN"], C["EnemyService.MARCH_SPEED_MAX"])
			elseif straggler then
				speed *= C["EnemyService.HURRY"]
			end
		elseif not newFoes and foe.z < DOUBLE_Z then
			speed *= DOUBLE_TIME
		end
		if now < foe.slowUntil then
			speed *= 1 - foe.slow
		end
		if foe.rally > 0 then
			local radius = build.config.Champions.RALLY_RADIUS
			for _, other in enemies do
				local dx, dz = other.x - foe.x, other.z - foe.z
				if other ~= foe and dx * dx + dz * dz <= radius * radius then
					other.driven = foe.rally
					other.drivenUntil = now + 0.3
				end
			end
		end
		if foe.blowAt < math.huge then
			return -- rooted while it strikes
		end

		local target = foe.target
		if target then
			local dx, dz = target.x - foe.x, target.z - foe.z
			local distance = math.sqrt(dx * dx + dz * dz)
			local limit = if def.ranged then def.reach + target.radius else LEASH
			if not target.alive or distance > limit or not (target.inside == foe.inside or gate.broken) then
				target = nil
			end
		end
		if not target and not def.gateOnly and not def.guest and now >= foe.scanAt then
			foe.scanAt = now + (if def.ranged then 0.5 else 0.2)
			target = findTarget(foe, if def.ranged then def.reach else Balance.AGGRO_RANGE)
		end
		foe.target = target

		if target then
			local dx, dz = target.x - foe.x, target.z - foe.z
			local distance = math.sqrt(dx * dx + dz * dz) - target.radius
			if newFoes and def.slam and now >= foe.slamAt and distance <= CombatConfig.SLAM_RADIUS * 0.75 then
				slam(foe)
			elseif distance <= def.reach then
				if now >= foe.nextAttack and mayStrike(foe, target) then
					local damage = foe.damage
					if now < (foe.drivenUntil or 0) then
						foe.damage = damage * (1 + foe.driven)
					end
					beginBlow(foe, target, distance)
					foe.damage = damage
				end
			else
				walk(foe, target.x, target.z, speed, false)
			end
			return
		end

		if foe.mode == "flee" then
			local point = FLEE[foe.waypoint]
			if not point then
				foe.alive = false -- got away with the gold
			elseif walk(foe, point.x, point.z, speed, false) < 4 then
				foe.waypoint += 1
			end
			return
		end
		if def.guest and (foe.mode == "gate" or (straggler and foe.z > FLEE[1].z)) then
			foe.mode = "flee"
			foe.waypoint = 1
			return
		end
		if foe.mode == "gate" then
			if newFoes and def.gateOnly and gate.broken then
				-- Nothing left to batter: it falls apart after a while.
				foe.doneAt = foe.doneAt or now
				if now - foe.doneAt > C["EnemyService.RAM_LINGER"] then
					foe.alive = false
					return
				end
			end
			if gate.broken and not def.gateOnly then
				foe.mode = "breach"
				foe.route = Map.BREACH_ROUTE
				foe.waypoint = 2
				return
			end
			local gx = if def.gateOnly then 0 else Map.GATE_FRONT.x + foe.spreadX
			local gz = if def.gateOnly then wall.minZ - 3.5 else Map.GATE_FRONT.z + foe.spreadZ
			local dx, dz = gx - foe.x, gz - foe.z
			if math.sqrt(dx * dx + dz * dz) < (if def.gateOnly then 2.5 else 4) then
				if now >= foe.nextAttack then
					foe.nextAttack = now + math.max(MELEE_WINDUP, def.cooldown * (0.85 + random() * 0.3))
					if not gate.broken then
						gate.hp -= def.gateDamage
						if gate.hp <= 0 then
							gate.hp = 0
							gate.broken = true
							note("GATE BROKEN")
						end
					end
				end
			else
				walk(foe, gx, gz, speed, false)
			end
			return
		end
		local point = foe.route[foe.waypoint]
		if point and foe.mode ~= "inside" then
			local spread = if foe.mode == "breach" then 0 else foe.spreadX * 0.4
			walk(foe, point.x + spread, point.z, speed, false)
			local dx, dz = point.x - foe.x, point.z - foe.z
			if dx * dx + dz * dz < 25 then
				foe.waypoint += 1
				if foe.waypoint > #foe.route then
					if foe.mode == "march" then
						foe.mode = "gate"
					elseif foe.mode == "ladder" then
						foe.mode = "climb"
						foe.onGround = false
						foe.climbUntil = now + CLIMB + 18 / foe.speed + 0.8
						alarmAt = math.min(alarmAt, now - ALARM_SECONDS) -- "Ladders on the wall!"
						princessHitAt = now
					end
				end
			end
		else
			walk(foe, princess.x, princess.z, speed, false)
		end
	end

	-- Soldiers -------------------------------------------------------------------

	local function soldier(troop: any)
		local knight: Knight = troop.owner
		local def = troop.def
		if now >= troop.lookAt or (troop.target and not troop.target.alive) then
			troop.lookAt = now + 0.5
			local centreX = if knight.alive then knight.x else troop.x
			local centreZ = if knight.alive then knight.z else troop.z
			local best, bestScore = nil, math.huge
			for _, foe in enemies do
				if foe.alive and foe.onGround and meets(foe, troop) then
					local cx, cz = foe.x - centreX, foe.z - centreZ
					if cx * cx + cz * cz <= GUARD * GUARD then
						local dx, dz = foe.x - troop.x, foe.z - troop.z
						local score = math.sqrt(dx * dx + dz * dz) - foe.radius
						if knight.target == foe then
							score += 1000 -- the knight's own duel comes last
						end
						score += 100 * (foe.helpers or 0)
						if score < bestScore then
							best, bestScore = foe, score
						end
					end
				end
			end
			if troop.target then
				troop.target.helpers = math.max(0, (troop.target.helpers or 0) - 1)
			end
			troop.target = best
			if best then
				best.helpers = (best.helpers or 0) + 1
			end
		end
		local target = troop.target
		if target and target.alive then
			local dx, dz = target.x - troop.x, target.z - troop.z
			if math.sqrt(dx * dx + dz * dz) - target.radius <= def.reach then
				if now >= troop.nextAttack then
					troop.nextAttack = now + def.cooldown * (0.9 + random() * 0.2) + FIT.soldierLag
					local mult = 1
					if knight.stats then
						mult = knight.stats.troopDamage
							* (if now < knight.ralliedUntil then 1 + CombatConfig.FURY_RALLY_DAMAGE else 1)
					end
					strike(target, def.damage * mult, 0.1, nil, knight, 1, 0, troop.x, troop.z, 8)
				end
			else
				walk(troop, target.x, target.z, def.speed, true)
			end
		elseif knight.alive then
			local gx, gz = knight.x + troop.slotX, knight.z + troop.slotZ
			local dx, dz = gx - troop.x, gz - troop.z
			local away = math.sqrt(dx * dx + dz * dz)
			if away > 120 then
				troop.x, troop.z, troop.inside = knight.x, knight.z, knight.inside
			elseif away > 3 then
				walk(troop, gx, gz, def.speed, true)
			end
		end
	end

	-- Defences -------------------------------------------------------------------

	local function fire(pad: any)
		if now < pad.nextShot then
			return
		end
		local defense = pad.built
		local level = defense.levels[pad.level]
		local owner: Knight = pad.owner
		local damage = level.damage * (if owner.stats then owner.stats.defenceDamage else 1)
		if defense.id == "caltrops" then
			pad.nextShot = now + 0.5
			for _, foe in enemies do
				local dx, dz = foe.x - pad.x, foe.z - pad.z
				if foe.alive and foe.onGround and math.sqrt(dx * dx + dz * dz) - foe.radius <= level.radius then
					foe.slowUntil = now + 0.7
					foe.slow = level.slow
					strike(foe, damage * 0.5, 0, nil, owner, 1, 0, pad.x, pad.z, 0)
				end
			end
		elseif defense.id == "boiling_oil" then
			local front = Map.GATE_FRONT
			local poured = false
			for _, foe in enemies do
				local dx, dz = foe.x - front.x, foe.z - front.z
				if foe.alive and foe.onGround and math.sqrt(dx * dx + dz * dz) - foe.radius <= level.radius then
					poured = true
					strike(foe, damage, 0.5, nil, owner, 1, 0, front.x, front.z, 0)
				end
			end
			if poured then
				pad.nextShot = now + level.cooldown
			end
		else
			-- A side wall's ballista sees only its own side of the castle.
			local side = math.abs(pad.x) > 60
			local best, bestDistance = nil, level.range
			for _, foe in enemies do
				local sees = if side then foe.x * math.sign(pad.x) > wall.maxX else foe.z < wall.minZ - 25
				if foe.alive and foe.onGround and sees then
					local dx, dz = foe.x - pad.x, foe.z - pad.z
					local distance = math.sqrt(dx * dx + dz * dz) - foe.radius
					if distance <= bestDistance then
						best, bestDistance = foe, distance
					end
				end
			end
			if not best then
				pad.nextShot = now + 0.5
				return
			end
			pad.nextShot = now + level.cooldown
			if random() < Combat.hitChance(Balance.BALLISTA_ACCURACY, bestDistance, level.range) then
				local x, z = best.x, best.z
				strike(best, damage, 0.5, nil, owner, 1, 0, pad.x, pad.z, 20)
				local hits = 1
				for _, foe in enemies do
					local dx, dz = foe.x - x, foe.z - z
					if
						hits < level.pierce
						and foe ~= best
						and foe.alive
						and foe.onGround
						and math.sqrt(dx * dx + dz * dz) - foe.radius <= SPLASH
					then
						hits += 1
						strike(foe, damage * 0.7, 0.5, nil, owner, 1, 0, pad.x, pad.z, 14)
					end
				end
			end
		end
	end

	-- Knights --------------------------------------------------------------------

	local function chooseTarget(knight: Knight): any
		local kind = knight.kind
		local clever = not knight.bot and random() < kind.targetSense
		local patience = if knight.bot then PATIENCE else PATIENCE * (1.2 - 0.7 * kind.skill)
		local best, bestScore = nil, math.huge
		for _, foe in enemies do
			if foe.alive and foe.onGround then
				local dx, dz = foe.x - knight.x, foe.z - knight.z
				local distance = math.sqrt(dx * dx + dz * dz)
				local score = distance
				if knight.goHome then
					-- Called home: only foes inside matter.
					if not foe.inside then
						score = math.huge
					end
				elseif
					(foe.inside and not knight.inside and not clever)
					or (foe.z < FAR_Z and distance > 25 and now - foe.stoodSince < patience)
				then
					score = math.huge
				elseif clever then
					if foe.inside then
						score -= 150
					elseif foe.def.gateOnly or foe.def.boss then
						score -= 45
					elseif foe.mode == "gate" then
						score -= 25
					elseif foe.champion or foe.def.guest or foe.def.ranged then
						score -= 8
					end
				end
				if #knights > 1 and clever then
					for _, other in knights do
						if other ~= knight and other.target == foe then
							score += 10
						end
					end
				end
				if score < bestScore then
					best, bestScore = foe, score
				end
			end
		end
		return best
	end

	local function act(knight: Knight)
		local kind = knight.kind
		if not knight.alive then
			if now < knight.respawnAt then
				return
			end
			knight.alive = true
			knight.x, knight.z = Map.PLAYER_SPAWN.x, Map.PLAYER_SPAWN.z
			knight.inside = true
			knight.hp = knight.max
			knight.busyUntil = now + (if knight.bot then 0 else kind.reaction * 2)
		end
		knight.hp = math.min(knight.max, knight.hp + knight.max * REGEN * TICK)
		if now >= knight.dodgeAt then
			knight.safeUntil = knight.dodgeAt + CombatConfig.DODGE_SECONDS
			knight.perfect = true
			local haste = if knight.stats then knight.stats.dodgeHaste else 1
			knight.dodgeReadyAt = knight.dodgeAt + CombatConfig.DODGE_COOLDOWN / haste
			knight.busyUntil = knight.dodgeAt + CombatConfig.DODGE_SECONDS + 0.2
			knight.dodgeAt = math.huge
			count(knight, "dodges")
		end
		if now < knight.busyUntil or now < knight.idleUntil then
			return
		end
		local speed = Balance.PLAYER_WALK_SPEED * (if knight.stats then knight.stats.moveSpeed else 1)

		-- An alarm from the castle: go home, or not notice.
		if princessHitAt > now - 1 and now - alarmAt >= ALARM_SECONDS then
			alarmAt = now
			for _, other in knights do
				if not other.bot and random() < other.kind.heed then
					other.goHome = true
				end
			end
		end
		if knight.goHome then
			local any = false
			for _, foe in enemies do
				if foe.alive and (foe.inside or foe.mode == "climb") then
					any = true
					break
				end
			end
			knight.goHome = any
		end

		-- Mend a failing gate in the middle of a wave.
		if knight.errand == "gate" then
			if walk(knight, 0, -40, speed, true) < 3 and knight.inside then
				knight.errand = nil
				if not gate.broken and knight.gold >= Balance.GATE_REPAIR_PRICE then
					knight.gold -= Balance.GATE_REPAIR_PRICE
					gate.hp = math.min(gate.max, gate.hp + gate.max * Balance.GATE_REPAIR_FRACTION)
					count(knight, "gateRepairs")
				end
				knight.busyUntil = now + 0.8
			end
			return
		end

		local target = knight.target
		if target and not target.alive then
			target = nil
			knight.lookAt = math.min(knight.lookAt, now + (if knight.bot then 0.1 else kind.reaction))
		end
		if now >= knight.lookAt then
			knight.lookAt = now + (if knight.bot then 0.1 else 0.4 + kind.reaction)
			local chosen = chooseTarget(knight)
			-- Stay on a foe already in reach rather than dither.
			if not (target and chosen and not knight.bot and not knight.goHome and random() < 0.7) then
				target = chosen
			end
			if
				not knight.bot
				and not options.noDefences
				and not gate.broken
				and gate.hp < gate.max * 0.35
				and knight.gold >= Balance.GATE_REPAIR_PRICE
				and random() < kind.castleSense * 0.15
			then
				knight.errand = "gate"
			end
		end
		knight.target = target

		-- Back off when badly hurt, until half mended or needed.
		if not knight.bot and kind.retreatAt > 0 then
			local share = knight.hp / knight.max
			if share < kind.retreatAt and not knight.goHome and not knight.retreating then
				knight.retreating = true
				count(knight, "retreats")
			elseif share > 0.5 or knight.goHome or gate.hp < gate.max * 0.5 then
				knight.retreating = false
			end
			if knight.retreating then
				walk(knight, 0, 0, speed, true)
				return
			end
		end

		if not target then
			local dx, dz = 0 - knight.x, HOLD_Z - knight.z
			if knight.goHome then
				walk(knight, 0, 10, speed, true)
			elseif dx * dx + dz * dz > 16 then
				walk(knight, 0, HOLD_Z, speed, true)
			end
		end

		if fighting and knight.valour >= CombatConfig.VALOUR_MAX and target then
			local near, dx, dz = 0, 0, 0
			for _, foe in enemies do
				dx, dz = foe.x - knight.x, foe.z - knight.z
				if foe.alive and foe.onGround and dx * dx + dz * dz < 196 then
					near += if foe.def.boss or foe.champion then 3 else 1
				end
			end
			local wants = if kind.skill > 0.7 then 3 elseif kind.skill > 0.3 then 2 else 1
			if near >= wants and now >= knight.valourFullAt + kind.furyDelay then
				fury(knight)
				knight.busyUntil = now + 0.4
				return
			end
		end
		if not target then
			return
		end

		local dx, dz = target.x - knight.x, target.z - knight.z
		local distance = math.sqrt(dx * dx + dz * dz)
		local reach = knight.weapon.reach + (if knight.stats then knight.stats.reach else 0)
		local stand = if knight.bot then reach - 1.5 else reach - 1 + target.radius * 0.5
		local haste = if knight.stats then knight.stats.attackSpeed else 1
		if distance > stand or not meets(target, knight) then
			knight.engagedAt = now
			if
				knight.bow
				and not knight.goHome
				and distance > 30
				and distance < knight.bow.reach
				and meets(target, knight)
			then
				if now >= knight.nextSwing then
					shoot(knight, target)
					knight.nextSwing = now + knight.bow.cooldown / haste + kind.swingDelay
				end
				return
			end
			walk(knight, target.x, target.z, speed, true)
			return
		end
		-- Attention wanders in a long fight.
		if not knight.bot then
			local lapse = 1.2
			if random() < (1 - kind.uptime) / (kind.uptime * lapse) * TICK then
				knight.idleUntil = now + lapse
				return
			end
		end
		if now >= knight.nextSwing and now >= knight.engagedAt + FIT.engage then
			local wait = knight.weapon.cooldown / haste
			if knight.bot then
				wait += (1 - knight.bot) * 0.25 + 0.05
			else
				wait += kind.swingDelay * (0.5 + random())
			end
			-- The step is coarser than a swing: carry what was lost over.
			local since = if knight.nextSwing > now - TICK then knight.nextSwing else now
			knight.nextSwing = since + wait
			swing(knight, target, knight.weapon.cooldown / haste)
		end
	end

	-- The break between waves --------------------------------------------------------

	local siege = {
		build = build,
		random = random,
		knights = knights,
		troops = troops,
		pads = pads,
		gate = gate,
		options = options,
		wave = 0,
		count = count,
		refreshHealth = refreshHealth,
	}

	local function waitFor(seconds: number)
		now += seconds
		for _, knight in knights do
			if knight.alive then
				knight.hp = math.min(knight.max, knight.hp + knight.max * REGEN * seconds)
			end
		end
	end

	local function prepare(seconds: number)
		local ready = 0
		local allVote = true
		for _, knight in knights do
			if not knight.alive then
				knight.alive = true
				knight.hp = knight.max
				knight.x, knight.z, knight.inside = Map.PLAYER_SPAWN.x, Map.PLAYER_SPAWN.z, true
			end
			local spent, vote = Choices.prepare(siege :: any, knight :: any, seconds)
			local kind = knight.kind
			if wave == 1 and not knight.bot then
				spent += kind.firstWalk
			end
			-- Walk back to the bridge with what time is left, or arrive late.
			knight.busyUntil = now + spent
			allVote = allVote and vote
			ready = math.max(ready, spent)
			knight.target = nil
			knight.goHome = false
			knight.retreating = false
			knight.errand = nil
		end
		local length = seconds
		if allVote then
			length = math.min(seconds, ready + (if bot then 4.1 else 1))
			local gold = math.floor((seconds - length) * (Balance.EARLY_START_GOLD or 0))
			if gold > 0 then
				for _, knight in knights do
					addGold(knight, gold)
					count(knight, "earlyStarts")
				end
			end
		end
		local ends = now + length
		for _, knight in knights do
			local left = math.floor((ends - knight.busyUntil) / TICK)
			for _ = 1, math.max(0, left) do
				if walk(knight, 0, HOLD_Z, Balance.PLAYER_WALK_SPEED, true) < 3 and not knight.inside then
					break
				end
			end
			for _, troop in troops do
				if troop.owner == knight then
					troop.x, troop.z = knight.x + troop.slotX * 0.5, knight.z + troop.slotZ * 0.5
					troop.inside = isInside(troop.x, troop.z)
					troop.target = nil
				end
			end
		end
		waitFor(length)
	end

	-- The run -----------------------------------------------------------------------

	local schedule: { [number]: string } = {}
	if features.omens then
		schedule = build.logic.Omens.schedule(Balance.MAX_WAVE, planRandom)
	end
	local lengths: { number } = {}
	local stopAt = options.stopAt or math.huge
	waitFor(if bot then 0 else Balance.INTERMISSION_SECONDS)
	local cleared = 0
	for w = 1, Balance.MAX_WAVE do
		wave = w
		siege.wave = w
		note(`PREPARE {w}  gold {knights[1].gold} level {knights[1].level}`)
		local seconds = if w == 1 then Balance.FIRST_PREPARE_SECONDS else Balance.PREPARE_SECONDS
		prepare(if bot and w == 1 then 36 else seconds)

		plan = if features.omens or features.champions
			then Waves.plan(w, #knights, { omen = schedule[w], random = planRandom })
			else Waves.plan(w, #knights)
		foeSpeed = plan.speed or 1
		foeDamage = plan.damage or 1
		waveGold = plan.gold or 1
		waveDamage, waveValour = 1, 1
		if schedule[w] then
			local omen = build.logic.Omens.byId(schedule[w])
			waveDamage, waveValour = omen.knightDamage, omen.valour
		end
		note(`WAVE {w}  {#plan.spawns} foes  omen {schedule[w] or "none"}`)
		local started = now
		waveHurt = 0
		table.clear(enemies)
		table.clear(shots)
		local nextSpawn = 1
		local spawnAt = now + 0.5
		local fromMuster = false
		leftToSpawn = #plan.spawns
		local clearedAt: number? = nil
		while not lost and clearedAt == nil do
			now += TICK
			local entry = plan.spawns[nextSpawn]
			if entry then
				-- Newer builds end the pause before a group as soon as the field is empty.
				if newFoes and #enemies == 0 and entry.pauseBefore > 0 then
					spawnAt = math.min(spawnAt, math.max(now, spawnAt - entry.pauseBefore))
				end
				if now >= spawnAt and #enemies < Balance.MAX_ENEMIES_ALIVE then
					if nextSpawn == 1 or entry.pauseBefore > 0 then
						fromMuster = newFoes and #enemies <= STRAGGLERS
						for _, knight in knights do
							for _, muster in MUSTER do
								local dx, dz = knight.x - muster.x, knight.z - muster.z
								if knight.alive and dx * dx + dz * dz < 100 * 100 then
									fromMuster = false
								end
							end
						end
					end
					spawn(entry, fromMuster)
					nextSpawn += 1
					leftToSpawn -= 1
					local following = plan.spawns[nextSpawn]
					if following then
						spawnAt = now + (plan.spawnInterval or Balance.SPAWN_INTERVAL) + following.pauseBefore
					end
				end
			elseif #enemies == 0 then
				clearedAt = now
				break
			end
			for i = #shots, 1, -1 do
				local shot = shots[i]
				if shot.at <= now then
					hurt(shot.target, shot.damage, shot.foe)
					table.remove(shots, i)
				end
			end
			for _, knight in knights do
				act(knight)
			end
			for i = #troops, 1, -1 do
				if troops[i].alive then
					soldier(troops[i])
				else
					if troops[i].target then
						troops[i].target.helpers = math.max(0, (troops[i].target.helpers or 0) - 1)
					end
					table.remove(troops, i)
				end
			end
			for _, foe in enemies do
				if foe.alive then
					invade(foe)
				end
			end
			for _, pad in pads do
				if pad.built then
					fire(pad)
				end
			end
			for i = #enemies, 1, -1 do
				local foe = enemies[i]
				if not foe.alive then
					enemies[i] = enemies[#enemies]
					enemies[#enemies] = nil
				end
			end
			if now >= stopAt then
				break
			end
			if now - started > MAX_WAVE_SECONDS then
				stalled = true
				break
			end
		end
		table.insert(lengths, now - started)
		if lost or stalled or now >= stopAt then
			break
		end
		cleared = w
		note(
			`CLEARED {w} in {math.floor(now - started)} s  hp {math.floor(knights[1].hp)}/{knights[1].max} gate {math.floor(
				gate.hp
			)} princess {math.floor(princess.hp)} troops {#troops}`
		)
		for _, knight in knights do
			addGold(knight, Progression.waveClearGold(w))
			addXp(knight, Progression.waveClearXp(w))
			if w >= 5 and waveHurt == 0 then
				count(knight, "flawless")
			end
		end
		princess.hp = math.min(princess.max, princess.hp + princess.max * C["GameService.PRINCESS_HEAL_BETWEEN_WAVES"])
		if not gate.broken then
			gate.hp = math.min(gate.max, gate.hp + gate.max * C["GameService.GATE_MEND_BETWEEN_WAVES"])
		end
		for _, troop in troops do
			troop.hp = troop.max
		end
		if features.boons then
			for _, knight in knights do
				knight.pending += 1
			end
		end
		if w < Balance.MAX_WAVE then
			waitFor(C["GameService.CLEARED_PAUSE"])
		else
			won = true
		end
	end
	note(if won then "VICTORY" elseif lost then "DEFEAT" else "STOPPED")

	local first = knights[1]
	return {
		kind = options.kind,
		seed = options.seed,
		won = won,
		stalled = stalled,
		-- The wave being fought at the end, as the game's own summary says it.
		reached = if won then Balance.MAX_WAVE else math.min(Balance.MAX_WAVE, cleared + 1),
		cleared = cleared,
		seconds = now,
		lengths = lengths,
		log = first.log,
		level = first.level,
		gold = first.gold,
		boons = first.builds,
		forced = options.forced,
		gate = gate.hp / gate.max,
		princess = math.max(0, princess.hp) / princess.max,
		troops = #troops,
		trace = trace,
	}
end

return Siege
