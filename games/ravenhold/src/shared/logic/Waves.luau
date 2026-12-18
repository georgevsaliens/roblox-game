--!strict
-- Which invaders come in each wave, and in what order.
--
-- Each wave has a budget that grows with the wave number and with the number
-- of knights on the server. The budget buys enemies at their `cost`, mixing the
-- kinds whose first wave has come. Battering rams, ladder squads and bosses are
-- added on top on fixed waves. The result is a flat spawn list: EnemyService
-- spawns one entry every Balance.SPAWN_INTERVAL seconds, waiting `pauseBefore`
-- extra seconds before an entry.

local Balance = require("../config/Balance")
local Enemies = require("../config/Enemies")

export type Side = "west" | "east"
export type Route = "gate" | "ladder"
export type Spawn = { enemy: string, side: Side, route: Route, pauseBefore: number }
export type Plan = {
	wave: number,
	spawns: { Spawn },
	countMultiplier: number,
	healthMultiplier: number, -- from wave number and knights together
	knightDamage: number, -- share of an invader's blow that lands on a knight
	boss: string?,
}

local GROUP_SIZE = 6 -- enemies between pauses
-- The first waves come in smaller groups, so a new knight meets two or three
-- invaders at a time rather than the whole wave at once.
local EARLY_GROUP_SIZES: { [number]: number } = { [1] = 2, [2] = 3, [3] = 4 }
-- And their blows land softer on knights while they learn to fight.
local EARLY_KNIGHT_DAMAGE: { [number]: number } = { [1] = 0.5, [2] = 0.75 }
local RAMS_BY_WAVE: { [number]: number } = {
	[5] = 1,
	[8] = 1,
	[10] = 1,
	[12] = 1,
	[14] = 1,
	[15] = 2,
	[17] = 2,
	[18] = 1,
	[19] = 2,
	[20] = 3,
}
local BOSS_BY_WAVE: { [number]: string } = { [10] = "grimwald", [20] = "vorgath" }
local LADDER_FIRST_WAVE = 8
local LADDER_SQUAD_SIZE = 4
-- How much of the budget each kind gets, before its share fades or grows.
local BASE_WEIGHTS: { [string]: number } = {
	raider = 4,
	footman = 3,
	archer = 2,
	spearman = 2,
	berserker = 1.5,
	black_knight = 1.2,
}

local byId: { [string]: Enemies.Enemy } = {}
for _, enemy in Enemies do
	byId[enemy.id] = enemy
end

local Waves = {}

-- The budget for a wave with one knight.
function Waves.budget(wave: number): number
	return math.floor(4 + 4 * wave + 0.25 * wave * wave)
end

-- How many more enemies (count) and how much tougher (health) the horde is for
-- this many knights. Past the count cap, extra knights make enemies tougher.
function Waves.playerMultipliers(knights: number): (number, number)
	local extra = math.max(0, knights - 1)
	local count = 1 + Balance.COUNT_PER_EXTRA_PLAYER * extra
	local health = 1 + Balance.HEALTH_PER_EXTRA_PLAYER * extra
	if count > Balance.COUNT_MULTIPLIER_CAP then
		health *= count / Balance.COUNT_MULTIPLIER_CAP
		count = Balance.COUNT_MULTIPLIER_CAP
	end
	return count, health
end

-- How many invaders come together before a pause, this wave.
function Waves.groupSize(wave: number): number
	return EARLY_GROUP_SIZES[wave] or GROUP_SIZE
end

-- The share of an invader's damage that a knight takes, this wave.
function Waves.knightDamage(wave: number): number
	return EARLY_KNIGHT_DAMAGE[wave] or 1
end

-- The enemy health multiplier from the wave number alone.
function Waves.waveHealthMultiplier(wave: number): number
	return 1 + Balance.ENEMY_HEALTH_PER_WAVE * math.max(0, wave - 1)
end

local function weightFor(id: string, wave: number): number
	local weight = BASE_WEIGHTS[id] or 1
	if id == "raider" and wave > 8 then
		weight = math.max(1, weight - 0.3 * (wave - 8))
	end
	return weight
end

-- How many of each budget kind come this wave, as { id, count } newest last.
local function buyEnemies(wave: number, budget: number): { { id: string, count: number } }
	local kinds: { Enemies.Enemy } = {}
	local totalWeight = 0
	for _, enemy in Enemies do
		if not enemy.boss and not enemy.gateOnly and enemy.firstWave <= wave then
			table.insert(kinds, enemy)
			totalWeight += weightFor(enemy.id, wave)
		end
	end

	local bought: { { id: string, count: number } } = {}
	local spent = 0
	for _, enemy in kinds do
		local share = budget * weightFor(enemy.id, wave) / totalWeight
		local count = math.floor(share / enemy.cost)
		-- A kind always shows up on the wave it is introduced, if it fits at all.
		if count == 0 and enemy.firstWave == wave and enemy.cost <= budget - spent then
			count = 1
		end
		spent += count * enemy.cost
		table.insert(bought, { id = enemy.id, count = count })
	end
	-- Whatever is left buys raiders, so the budget is never wasted.
	local leftover = math.floor(budget - spent)
	if leftover > 0 and #bought > 0 then
		bought[1].count += leftover
	end
	return bought
end

type Placed = { id: string, at: number }

-- Interleaves kinds so a wave starts with the weaker ones and mixes in the
-- tougher ones, rather than sending each kind in a block.
local function interleave(bought: { { id: string, count: number } }): { string }
	local order: { string } = {}
	-- Each kind's entries are spread evenly over the list, newer kinds weighted later.
	local placed: { Placed } = {}
	for i, entry in bought do
		for k = 1, entry.count do
			local at = (k - 0.5) / entry.count + 0.02 * i
			table.insert(placed, { id = entry.id, at = at })
		end
	end
	table.sort(placed, function(a: Placed, b: Placed): boolean
		if a.at == b.at then
			return a.id < b.id
		end
		return a.at < b.at
	end)
	for _, entry in placed do
		table.insert(order, entry.id)
	end
	return order
end

function Waves.plan(wave: number, knights: number): Plan
	local countMultiplier, knightHealth = Waves.playerMultipliers(knights)
	local budget = Waves.budget(wave) * countMultiplier
	local order = interleave(buyEnemies(wave, budget))

	local spawns: { Spawn } = {}
	local function add(enemy: string, side: Side, route: Route)
		local spawn: Spawn = { enemy = enemy, side = side, route = route, pauseBefore = 0 }
		table.insert(spawns, spawn)
	end

	-- Wave 1 comes from one side only, so a new knight is not overwhelmed.
	for i, id in order do
		local side: Side = if wave == 1 or i % 2 == 1 then "west" else "east"
		add(id, side, "gate")
	end

	-- Battering rams join at fixed points in the list (a third, two thirds, ...).
	local rams = RAMS_BY_WAVE[wave] or 0
	if rams > 0 then
		rams = math.max(1, math.floor(rams * (1 + (countMultiplier - 1) * 0.5) + 0.5))
	end
	for r = 1, rams do
		local at = math.clamp(math.floor(#spawns * r / (rams + 1)) + 1, 1, #spawns + 1)
		local side: Side = if r % 2 == 1 then "west" else "east"
		local spawn: Spawn = { enemy = "ram", side = side, route = "gate", pauseBefore = 0 }
		table.insert(spawns, at, spawn)
	end

	-- Ladder squads: raiders and footmen who climb the side walls.
	if wave >= LADDER_FIRST_WAVE then
		local squads: { Side } = if wave == LADDER_FIRST_WAVE
			then { "west" }
			elseif wave == LADDER_FIRST_WAVE + 1 then { "east" }
			else { "west", "east" }
		local size = math.max(LADDER_SQUAD_SIZE, math.floor(LADDER_SQUAD_SIZE * countMultiplier + 0.5))
		for s, side in squads do
			local at = math.clamp(math.floor(#spawns * (0.35 + 0.3 * (s - 1))) + 1, 1, #spawns + 1)
			for k = size, 1, -1 do
				local id = if k % 2 == 0 then "footman" else "raider"
				local spawn: Spawn = { enemy = id, side = side, route = "ladder", pauseBefore = 0 }
				table.insert(spawns, at, spawn)
			end
		end
	end

	-- A boss arrives about two thirds of the way through its wave.
	local boss = BOSS_BY_WAVE[wave]
	if boss then
		local at = math.clamp(math.floor(#spawns * 0.6) + 1, 1, #spawns + 1)
		local spawn: Spawn = { enemy = boss, side = "west", route = "gate", pauseBefore = 0 }
		table.insert(spawns, at, spawn)
	end

	-- Pauses between groups, and a longer breath before a boss.
	local groupSize = Waves.groupSize(wave)
	for i, spawn in spawns do
		if i > 1 and (i - 1) % groupSize == 0 then
			spawn.pauseBefore = Balance.GROUP_INTERVAL
		end
		if byId[spawn.enemy] and byId[spawn.enemy].boss then
			spawn.pauseBefore = Balance.GROUP_INTERVAL * 1.5
		end
	end

	return {
		wave = wave,
		spawns = spawns,
		countMultiplier = countMultiplier,
		healthMultiplier = Waves.waveHealthMultiplier(wave) * knightHealth,
		knightDamage = Waves.knightDamage(wave),
		boss = boss,
	}
end

-- The total budget cost of a plan's spawns (bosses cost nothing).
function Waves.cost(plan: Plan): number
	local total = 0
	for _, spawn in plan.spawns do
		local enemy = byId[spawn.enemy]
		if enemy then
			total += enemy.cost
		end
	end
	return total
end

-- The ids of kinds that appear in a wave for the first time (for warnings).
function Waves.newKinds(wave: number): { string }
	local ids: { string } = {}
	for _, enemy in Enemies do
		if enemy.firstWave == wave then
			table.insert(ids, enemy.id)
		end
	end
	if wave == LADDER_FIRST_WAVE then
		table.insert(ids, "ladder")
	end
	return ids
end

return Waves
