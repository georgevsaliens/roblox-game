--!strict
-- What a knight does in the break between waves: draft boons, shop, build, mend
-- the gate, vote. A purchase or a draft with at least two options open is a
-- decision (README, "What counts as a decision"), counted the same on every build.

type Option = { kind: string, id: string, price: number, value: number, pad: any?, item: any }

local Choices = {}

local WALL_TRIP = 9 -- seconds from the bridge up to a pad on the walls
local GATE_TRIP = 5 -- to the gate's inner face
local FIELD_TRIP = 2 -- to a pad on the road
local NEXT_PAD = 3 -- from one pad to another of the same sort

-- How much a swing of this weapon is worth, for comparing weapons.
local function meleePower(weapon: any): number
	return weapon.damage / weapon.cooldown * (1 + 0.3 * (weapon.maxTargets - 1)) * (1 + 0.3 * weapon.armorPierce)
end

local function troopPower(troop: any): (number, number)
	return troop.damage / troop.cooldown, troop.health / (1 - troop.armor)
end

-- What the knight could buy now, one entry for each different thing. `value` is
-- a rough gain in fighting strength per root of gold: what a sensible player
-- goes by, not what the simulator knows.
function Choices.options(siege: any, knight: any): { Option }
	local build = siege.build
	local gold, wave = knight.gold, siege.wave
	local list: { Option } = {}
	local function add(kind: string, item: any, id: string, price: number, gain: number, pad: any?)
		table.insert(list, {
			kind = kind,
			id = id,
			price = price,
			value = gain / math.sqrt(price),
			pad = pad,
			item = item,
		})
	end
	local melee = meleePower(knight.weapon)
	local hired, hiredHealth = 0, 0
	for _, troop in siege.troops do
		local dps, health = troopPower(troop.def)
		hired += dps
		hiredHealth += health
	end
	local fight = melee + hired
	for _, weapon in build.config.Weapons do
		if not knight.owned[weapon.id] and weapon.unlockWave <= wave and weapon.price <= gold then
			local gain = if weapon.kind == "melee"
				then math.log((hired + math.max(melee, meleePower(weapon))) / fight)
				elseif knight.bow then 0.05
				else 0.25
			add("weapon", weapon, weapon.id, weapon.price, gain)
		end
	end
	local reduction = build.logic.Progression.armorReduction(knight.armorTier)
	for _, armor in build.config.Armor do
		if armor.tier > knight.armorTier and armor.unlockWave <= wave and armor.price <= gold then
			local base = build.logic.Progression.maxHealth(knight.level, armor.tier)
			local gain = 0.6 * math.log(base / knight.max * (1 - reduction) / (1 - armor.reduction))
			add("armor", armor, armor.id, armor.price, gain)
		end
	end
	if #siege.troops < build.config.Balance.MAX_MELEE_TROOPS then
		for _, troop in build.config.Troops do
			if troop.unlockWave <= wave and troop.price <= gold then
				local dps, health = troopPower(troop)
				local gain = math.log((fight + dps) / fight)
					+ 0.4 * math.log((knight.max + hiredHealth + health) / (knight.max + hiredHealth))
				add("troop", troop, troop.id, troop.price, gain)
			end
		end
	end
	-- One entry for each defence and level, on the first pad that takes it.
	local seen: { [string]: boolean } = {}
	for _, pad in siege.pads do
		for _, defense in build.config.Defenses do
			local level = pad.level + 1
			local stats = defense.levels[level]
			local fits = defense.padKind == pad.kind and (pad.built == nil or pad.built == defense)
			local id = `{defense.id}:{level}`
			if fits and stats and defense.unlockWave <= wave and stats.price <= gold and not seen[id] then
				seen[id] = true
				local before = if level > 1 then defense.levels[level - 1] else nil
				local more = stats.damage - (if before then before.damage else 0)
				local dps = if defense.id == "ballista"
					then more * 1.6 * 0.6 / stats.cooldown
					elseif defense.id == "boiling_oil" then more * 2 * 0.25 / stats.cooldown
					else more * 1.5 * 0.4 + 6
				add("defense", defense, id, stats.price, math.log((fight + dps) / fight), pad)
			end
		end
	end
	local balance = build.config.Balance
	local gate = siege.gate
	local mend = if gate.broken then balance.GATE_REPAIR_PRICE * 2 else balance.GATE_REPAIR_PRICE
	if gate.hp < gate.max and mend <= gold then
		local share = gate.hp / gate.max
		add("repair", nil, "repair", mend, if gate.broken then 3 else 1.5 * (1 - share) ^ 2)
	end
	local reinforce = balance.GATE_REINFORCE_PRICES[gate.tier + 1]
	if reinforce and not gate.broken and reinforce <= gold then
		add("reinforce", nil, "reinforce", reinforce, 0.15)
	end
	return list
end

local function hire(siege: any, knight: any, troop: any)
	local places = 0
	for _, other in siege.troops do
		if other.owner == knight then
			places += 1
		end
	end
	local toughness = if knight.stats then knight.stats.troopHealth else 1
	table.insert(siege.troops, {
		team = "troop",
		owner = knight,
		def = troop,
		x = knight.x,
		z = knight.z,
		inside = knight.inside,
		slotX = ((places % 3) - 1) * 4,
		slotZ = 4 + 3 * math.floor(places / 3),
		hp = math.floor(troop.health * toughness),
		max = math.floor(troop.health * toughness),
		armor = troop.armor,
		radius = 1.5,
		alive = true,
		target = nil,
		lookAt = 0,
		nextAttack = 0,
	})
end

local function buy(siege: any, knight: any, option: Option)
	knight.gold -= option.price
	siege.count(knight, "purchases")
	siege.count(knight, "goldSpent", option.price)
	if option.kind == "weapon" then
		knight.owned[option.id] = true
		if option.item.kind == "ranged" then
			if not knight.bow or option.item.damage > knight.bow.damage then
				knight.bow = option.item
			end
		elseif meleePower(option.item) > meleePower(knight.weapon) then
			knight.weapon = option.item
		end
	elseif option.kind == "armor" then
		knight.armorTier = option.item.tier
		siege.refreshHealth(knight, false)
	elseif option.kind == "troop" then
		hire(siege, knight, option.item)
	elseif option.kind == "defense" then
		local pad = option.pad
		if pad.built == nil then
			pad.owner = knight
		end
		pad.built = option.item
		pad.level += 1
		pad.nextShot = 0
		siege.count(knight, "builds")
	elseif option.kind == "repair" then
		local gate = siege.gate
		if gate.broken then
			gate.broken = false
			gate.hp = gate.max * 0.5
		else
			gate.hp = math.min(gate.max, gate.hp + gate.max * siege.build.config.Balance.GATE_REPAIR_FRACTION)
		end
	else
		local balance, gate = siege.build.config.Balance, siege.gate
		gate.tier += 1
		local newMax = balance.GATE_HEALTH * (1 + balance.GATE_REINFORCE_BONUS * gate.tier)
		gate.hp += newMax - gate.max
		gate.max = newMax
	end
end

-- The playtest bot's shopping, as tools/playtest-bot.luau does it: the dearest
-- better melee weapon, the dearest armour, then soldiers from the dearest down,
-- keeping 60 gold. It never builds.
local function botShop(siege: any, knight: any): number
	local build, wave = siege.build, siege.wave
	local bought = 0
	local function take(kind: string, item: any)
		buy(siege, knight, { kind = kind, id = item.id, price = item.price, value = 0, item = item, pad = nil })
		bought += 1
	end
	local Weapons, Armor, Troops = build.config.Weapons, build.config.Armor, build.config.Troops
	local best = knight.weapon.damage / knight.weapon.cooldown
	for i = #Weapons, 1, -1 do
		local weapon = Weapons[i]
		if
			weapon.kind == "melee"
			and not knight.owned[weapon.id]
			and weapon.unlockWave <= wave
			and weapon.price <= knight.gold
			and weapon.damage / weapon.cooldown > best * 1.1
		then
			take("weapon", weapon)
			break
		end
	end
	for i = #Armor, 1, -1 do
		local armor = Armor[i]
		if armor.tier > knight.armorTier and armor.unlockWave <= wave and armor.price <= knight.gold then
			take("armor", armor)
			break
		end
	end
	for i = #Troops, 1, -1 do
		local troop = Troops[i]
		while
			troop.unlockWave <= wave
			and troop.price + 60 <= knight.gold
			and #siege.troops < build.config.Balance.MAX_MELEE_TROOPS
		do
			take("troop", troop)
		end
	end
	return 1.6 + 0.32 * bought
end

-- Boons -------------------------------------------------------------------------

-- What a sensible player makes of each effect: worth of one unit of it, and the
-- taste it speaks to. Players differ in taste (Siege draws it for each run).
local WORTH: { [string]: { number | string } } = {
	damage = { 6, "attack" },
	attackSpeed = { 6, "attack" },
	finisherDamage = { 2, "attack" },
	championDamage = { 1.2, "attack" },
	critChance = { 4, "attack" },
	reach = { 0.15, "attack" },
	targets = { 0.3, "attack" },
	arrows = { 0.3, "attack" },
	burn = { 0.08, "attack" },
	finisherSplash = { 1.6, "attack" },
	valourGain = { 1.8, "attack" },
	furyDamage = { 1.2, "attack" },
	furyRadius = { 0.05, "attack" },
	maxHealth = { 0.012, "defence" },
	armor = { 5, "defence" },
	killHeal = { 0.09, "defence" },
	lifesteal = { 14, "defence" },
	thorns = { 0.8, "defence" },
	secondWind = { 1, "defence" },
	moveSpeed = { 3, "dodge" },
	dodgeHaste = { 2.5, "dodge" },
	riposte = { 0.8, "dodge" },
	goldGain = { 2.8, "castle" },
	troopDamage = { 2.6, "castle" },
	troopHealth = { 1.4, "castle" },
	defenceDamage = { 2, "castle" },
}

local function boonValue(boon: any, knight: any): number
	local total = 0
	for effect, amount in boon.effects do
		local worth = WORTH[effect]
		if worth then
			total += amount * (worth[1] :: number) * knight.taste[worth[2] :: string]
		end
	end
	return total
end

local function draft(siege: any, knight: any)
	local Boons = siege.build.logic.Boons
	local options = siege.options
	local id: string? = nil
	local forced: string? = options.forced
	if forced and (knight.held[forced] or 0) < (options.forcedStacks or math.huge) then
		local boon = Boons.byId(forced)
		if boon and (knight.held[forced] or 0) < boon.max then
			id = forced
		end
	end
	if id == nil then
		local offer = Boons.offer(knight.held, options.rank or 1, siege.random)
		if #offer == 0 then
			return
		end
		if #offer >= 2 then
			siege.count(knight, "decisions")
			siege.count(knight, "draftDecisions")
		end
		if options.forced == nil and not knight.bot and siege.random() < knight.kind.boonSense then
			local bestValue = -math.huge
			for _, candidate in offer do
				local value = boonValue(Boons.byId(candidate), knight)
				if value > bestValue then
					id, bestValue = candidate, value
				end
			end
		else
			id = offer[1 + math.floor(siege.random() * #offer)]
		end
	end
	local chosen = id :: string
	knight.held[chosen] = (knight.held[chosen] or 0) + 1
	table.insert(knight.builds, chosen)
	local before = if knight.stats then knight.stats.troopHealth else 1
	knight.stats = Boons.stats(knight.held)
	siege.count(knight, "boons")
	siege.refreshHealth(knight, false)
	local ratio = knight.stats.troopHealth / before
	for _, troop in siege.troops do
		if troop.owner == knight and ratio ~= 1 then
			troop.max *= ratio
			troop.hp *= ratio
		end
	end
end

-- A knight's whole break. Returns the seconds it took and whether they then
-- vote to start the wave early.
function Choices.prepare(siege: any, knight: any, seconds: number): (number, boolean)
	local kind = knight.kind
	local random: () -> number = siege.random
	if siege.build.features.boons and siege.wave == 1 then
		knight.pending += 1
	end
	if knight.bot then
		while knight.pending > 0 do
			knight.pending -= 1
			draft(siege, knight)
		end
		return botShop(siege, knight), siege.wave > 1
	end
	local spent = 1
	if siege.build.features.boons then
		while knight.pending > 0 do
			knight.pending -= 1
			draft(siege, knight)
			spent += kind.menuSeconds
		end
	end
	if siege.options.noDefences then
		return spent, random() < kind.voteEarly
	end
	local minded = random() < kind.castleSense -- thinks of pads and the gate this time
	local decided = false
	local place = "field"
	while spent < seconds do
		local open = Choices.options(siege, knight)
		-- The decision is about everything open; these are what this knight considers.
		local considered: { Option } = {}
		for _, option in open do
			local castle = option.kind == "defense" or option.kind == "repair" or option.kind == "reinforce"
			if option.value > 0.0015 and (minded or not castle) then
				table.insert(considered, option)
			end
		end
		if #considered == 0 then
			break
		end
		local pick = considered[1 + math.floor(random() * #considered)]
		if random() < kind.spendSense then
			for _, option in considered do
				if option.value > pick.value then
					pick = option
				end
			end
		end
		local cost = kind.menuSeconds
		if pick.kind == "defense" and pick.item.padKind ~= "field" then
			cost = if place == "wall" then NEXT_PAD else WALL_TRIP
			place = "wall"
		elseif pick.kind == "defense" then
			cost = if place == "road" then NEXT_PAD else FIELD_TRIP
			place = "road"
		elseif pick.kind == "repair" or pick.kind == "reinforce" then
			cost = if place == "gate" then 1 else GATE_TRIP
			place = "gate"
		end
		if spent + cost > seconds then
			break
		end
		spent += cost
		if #open >= 2 then
			siege.count(knight, "decisions")
			if not decided then
				decided = true
				siege.count(knight, "shopVisits")
			end
		end
		buy(siege, knight, pick)
		if random() >= kind.spendAgain then
			break
		end
	end
	if place == "wall" then
		knight.x, knight.z, knight.inside = -40, -36, true
	elseif place == "gate" then
		knight.x, knight.z, knight.inside = 0, -40, true
	end
	return spent, random() < kind.voteEarly
end

return Choices
