--!strict
local Balance = require("../src/shared/config/Balance")
local Enemies = require("../src/shared/config/Enemies")
local Champions = require("../src/shared/logic/Champions")
local Omens = require("../src/shared/config/Omens")
local Waves = require("../src/shared/logic/Waves")

-- A seeded source of numbers from 0 to 1 (a small linear congruential generator).
local function seeded(seed: number): () -> number
	local state = seed * 7919 % 2147483647 + 1
	return function()
		state = state * 48271 % 2147483647
		return state / 2147483647
	end
end

local function champions(plan: Waves.Plan): { Champions.Champion }
	local found = {}
	for _, spawn in plan.spawns do
		if spawn.champion then
			table.insert(found, spawn.champion)
		end
	end
	return found
end

local function lineUp(plan: Waves.Plan): string
	local counts: { [string]: number } = {}
	local ids: { string } = {}
	for _, spawn in plan.spawns do
		local id = if spawn.route == "ladder" then spawn.enemy .. "/" else spawn.enemy
		if not counts[id] then
			counts[id] = 0
			table.insert(ids, id)
		end
		counts[id] += 1
	end
	table.sort(ids)
	local parts = {}
	for _, id in ids do
		table.insert(parts, `{id} {counts[id]}`)
	end
	return table.concat(parts, ", ")
end

local function count(plan: Waves.Plan, id: string, route: string?): number
	local n = 0
	for _, spawn in plan.spawns do
		if spawn.enemy == id and (route == nil or spawn.route == route) then
			n += 1
		end
	end
	return n
end

local function firstWaveOf(id: string): number
	for _, enemy in Enemies do
		if enemy.id == id then
			return enemy.firstWave
		end
	end
	error(`no enemy {id}`)
end

return {
	["wave 1 is small, all raiders, from the west only"] = function()
		local plan = Waves.plan(1, 1)
		assert(#plan.spawns >= 6 and #plan.spawns <= 10, `wave 1 has {#plan.spawns}`)
		for _, spawn in plan.spawns do
			assert(spawn.enemy == "raider", spawn.enemy)
			assert(spawn.side == "west", "wave 1 comes from one side")
		end
	end,

	["no enemy appears before its first wave"] = function()
		for wave = 1, 20 do
			local plan = Waves.plan(wave, 1)
			for _, spawn in plan.spawns do
				assert(firstWaveOf(spawn.enemy) <= wave, `{spawn.enemy} in wave {wave}`)
			end
		end
	end,

	["each new kind shows up on the wave it is introduced"] = function()
		for _, enemy in Enemies do
			if not enemy.boss and not enemy.guest then
				local plan = Waves.plan(enemy.firstWave, 1)
				assert(count(plan, enemy.id) >= 1, `{enemy.id} missing from wave {enemy.firstWave}`)
			end
		end
	end,

	["the main horde grows every wave (rams, ladders and bosses come on top)"] = function()
		local last = 0
		for wave = 1, 20 do
			local cost = 0
			for _, spawn in Waves.plan(wave, 1).spawns do
				if spawn.route == "gate" and spawn.enemy ~= "ram" then
					for _, enemy in Enemies do
						if enemy.id == spawn.enemy then
							cost += enemy.cost
						end
					end
				end
			end
			assert(cost > last, `wave {wave} cost {cost} not above {last}`)
			last = cost
		end
	end,

	["a boss comes every fifth wave, once, the great ones on waves 10 and 20"] = function()
		assert(count(Waves.plan(10, 1), "grimwald") == 1)
		assert(count(Waves.plan(20, 1), "vorgath") == 1)
		assert(Waves.plan(10, 1).boss == "grimwald")
		assert(count(Waves.plan(5, 1), "skarde") == 1)
		assert(count(Waves.plan(15, 1), "aldric") == 1)
		assert(Waves.plan(9, 1).boss == nil)
		for wave = 1, 19 do
			assert(count(Waves.plan(wave, 1), "vorgath") == 0)
		end
	end,

	["rams on wave 5, two on wave 15"] = function()
		assert(count(Waves.plan(4, 1), "ram") == 0)
		assert(count(Waves.plan(5, 1), "ram") == 1)
		assert(count(Waves.plan(15, 1), "ram") == 2)
	end,

	["ladder squads start on wave 8"] = function()
		assert(count(Waves.plan(7, 1), "raider", "ladder") == 0)
		local plan = Waves.plan(8, 1)
		local ladder = 0
		for _, spawn in plan.spawns do
			if spawn.route == "ladder" then
				ladder += 1
				assert(spawn.side == "west", "first ladder squad is on the west wall")
			end
		end
		assert(ladder == 4, `wave 8 ladder squad has {ladder}`)
		local both = { west = false, east = false }
		for _, spawn in Waves.plan(12, 1).spawns do
			if spawn.route == "ladder" then
				both[spawn.side] = true
			end
		end
		assert(both.west and both.east, "later waves use both walls")
	end,

	["more knights mean a bigger horde, capped, then tougher"] = function()
		local c1, h1 = Waves.playerMultipliers(1)
		local c2, h2 = Waves.playerMultipliers(2)
		local c5, h5 = Waves.playerMultipliers(5)
		local c8, h8 = Waves.playerMultipliers(8)
		assert(c1 == 1 and h1 == 1)
		assert(c2 == 1 + Balance.COUNT_PER_EXTRA_PLAYER and h2 == 1 + Balance.HEALTH_PER_EXTRA_PLAYER)
		assert(c5 == 3, `5 knights count {c5}`)
		assert(c8 == 3 and h8 > h5, "past the cap, knights make enemies tougher")
		local solo = #Waves.plan(6, 1).spawns
		local four = #Waves.plan(6, 4).spawns
		assert(four >= solo * 2, `4 knights {four} vs solo {solo}`)
		assert(Waves.plan(6, 4).healthMultiplier > Waves.plan(6, 1).healthMultiplier)
		assert(Waves.plan(6, 4).spawnInterval < Waves.plan(6, 1).spawnInterval, "a crew's horde comes faster")
	end,

	["groups are separated by pauses"] = function()
		local plan = Waves.plan(6, 1)
		local pauses = 0
		for _, spawn in plan.spawns do
			if spawn.pauseBefore > 0 then
				pauses += 1
			end
		end
		assert(pauses >= 2, `only {pauses} pauses`)
		assert(plan.spawns[1].pauseBefore == 0)
	end,

	["wave 1 comes two at a time, with a pause before each pair"] = function()
		local plan = Waves.plan(1, 1)
		for i, spawn in plan.spawns do
			local startsPair = i > 1 and i % 2 == 1
			assert((spawn.pauseBefore > 0) == startsPair, `spawn {i} pause {spawn.pauseBefore}`)
		end
		assert(Waves.groupSize(4) > Waves.groupSize(3) and Waves.groupSize(3) > Waves.groupSize(1))
	end,

	["invaders hit knights softer in the first two waves only"] = function()
		assert(Waves.plan(1, 1).knightDamage < Waves.plan(2, 1).knightDamage)
		assert(Waves.plan(2, 1).knightDamage < 1)
		for wave = 3, 20 do
			assert(Waves.plan(wave, 1).knightDamage == 1, `wave {wave}`)
		end
	end,

	["the horde stays a size the server can run"] = function()
		for _, omen in Omens do
			local plan = Waves.plan(20, 8, { omen = omen.id, random = seeded(1) })
			assert(#plan.spawns <= 700, `wave 20 with 8 knights and {omen.id} has {#plan.spawns}`)
		end
	end,

	["without options the horde is the one before omens, plus the two captains"] = function()
		-- Each kind and how many, with one knight; "/" marks ladder squads.
		local before: { [number]: string } = {
			[1] = "raider 8",
			[4] = "archer 2, footman 3, raider 10, spearman 2",
			[7] = "archer 3, berserker 1, black_knight 1, footman 4, raider 15, spearman 3",
			[8] = "archer 3, berserker 1, footman 5, footman/ 2, raider 27, raider/ 2, ram 1, spearman 3",
			[12] = "archer 7, berserker 3, black_knight 1, footman 10, footman/ 4, raider 25, raider/ 4, ram 1, spearman 7",
			[20] = "archer 17, berserker 8, black_knight 3, footman 25, footman/ 4, raider 24, raider/ 4, ram 3, spearman 17, vorgath 1",
		}
		for wave, expected in before do
			assert(lineUp(Waves.plan(wave, 1)) == expected, `wave {wave}: {lineUp(Waves.plan(wave, 1))}`)
		end
		for wave = 1, 20 do
			local plan = Waves.plan(wave, 1)
			assert(plan.speed == 1 and plan.gold == 1 and plan.omen == nil)
			for _, spawn in plan.spawns do
				assert(spawn.champion == nil and spawn.enemy ~= "paymaster")
			end
		end
	end,

	["the first four waves are as gentle as they were, later ones hit harder"] = function()
		for wave = 1, 4 do
			assert(Waves.plan(wave, 1).damage == 1, `wave {wave}`)
		end
		for wave = 5, 20 do
			local plan, last = Waves.plan(wave, 1), Waves.plan(wave - 1, 1)
			assert(plan.damage > last.damage and plan.healthMultiplier > last.healthMultiplier, `wave {wave}`)
		end
	end,

	["an omen's numbers reach the plan"] = function()
		local plain = Waves.plan(12, 2)
		local swarm = Waves.plan(12, 2, { omen = "swarm" })
		assert(swarm.omen == "swarm" and #swarm.spawns > #plain.spawns * 1.25)
		assert(math.abs(swarm.healthMultiplier / plain.healthMultiplier - 0.65) < 1e-9)
		assert(swarm.gold == 0.8)
		assert(Waves.plan(12, 2, { omen = "forced_march" }).speed == 1.35)
	end,

	["each omen's special changes who comes"] = function()
		local plain = Waves.plan(9, 1)
		assert(count(Waves.plan(9, 1, { omen = "twin_rams" }), "ram") == count(plain, "ram") + 1)
		local storm = Waves.plan(9, 1, { omen = "arrow_storm" })
		assert(count(storm, "archer") >= count(plain, "archer") * 2)
		assert(math.abs(Waves.cost(storm) - Waves.cost(plain)) <= 1, "from the same budget")
		local mist = Waves.plan(9, 1, { omen = "red_mist" })
		assert(count(mist, "berserker") >= count(plain, "berserker") * 2)
		local pay = Waves.plan(2, 1, { omen = "paymaster" })
		assert(count(pay, "paymaster") == 1 and #pay.spawns == #Waves.plan(2, 1).spawns + 1)
		assert(Waves.purse(10) > Waves.purse(2) and Waves.purse(2) > 0)
	end,

	["the trial of champions brings two, with their own names and traits"] = function()
		for seed = 1, 50 do
			local found = champions(Waves.plan(4 + seed % 16, 1, { omen = "duel", random = seeded(seed) }))
			assert(#found == 2, `seed {seed} has {#found}`)
			assert(found[1].trait ~= found[2].trait and found[1].name ~= found[2].name)
		end
	end,

	["champions come from wave 3, on foot, of kinds already met"] = function()
		local with, waves = 0, 0
		for seed = 1, 40 do
			for wave = 1, 20 do
				local plan = Waves.plan(wave, 1, { random = seeded(seed * 100 + wave) })
				local n = 0
				for _, spawn in plan.spawns do
					if spawn.champion then
						n += 1
						assert(spawn.route == "gate" and spawn.enemy ~= "archer" and spawn.enemy ~= "ram")
						assert(firstWaveOf(spawn.enemy) + 2 <= wave, `{spawn.enemy} champion in wave {wave}`)
					end
				end
				assert(n <= 1 and (wave >= 3 or n == 0), `{n} champions in wave {wave}`)
				if wave >= 3 and not plan.boss then
					waves += 1
					with += n
				end
			end
		end
		assert(with / waves > 0.65 and with / waves < 0.95, `{with} of {waves}`)
	end,

	["the same seed gives the same wave, another seed another"] = function()
		local function text(seed: number): string
			local parts = {}
			local random = seeded(seed)
			for wave = 1, 20 do
				for _, spawn in Waves.plan(wave, 1, { random = random }).spawns do
					local champion = spawn.champion
					table.insert(parts, spawn.enemy .. (if champion then champion.trait .. champion.name else ""))
				end
			end
			return table.concat(parts, " ")
		end
		assert(text(1) == text(1))
		assert(text(1) ~= text(2))
	end,
}
