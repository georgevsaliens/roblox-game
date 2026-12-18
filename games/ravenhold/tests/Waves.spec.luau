--!strict
local Enemies = require("../src/shared/config/Enemies")
local Waves = require("../src/shared/logic/Waves")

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
			if not enemy.boss then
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

	["bosses come on waves 10 and 20, once"] = function()
		assert(count(Waves.plan(10, 1), "grimwald") == 1)
		assert(count(Waves.plan(20, 1), "vorgath") == 1)
		assert(Waves.plan(10, 1).boss == "grimwald")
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
		assert(c2 == 1.5 and math.abs(h2 - 1.12) < 1e-9)
		assert(c5 == 3, `5 knights count {c5}`)
		assert(c8 == 3 and h8 > h5, "past the cap, knights make enemies tougher")
		local solo = #Waves.plan(6, 1).spawns
		local four = #Waves.plan(6, 4).spawns
		assert(four >= solo * 2, `4 knights {four} vs solo {solo}`)
		assert(Waves.plan(6, 4).healthMultiplier > Waves.plan(6, 1).healthMultiplier)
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
		local plan = Waves.plan(20, 8)
		assert(#plan.spawns <= 700, `wave 20 with 8 knights has {#plan.spawns}`)
	end,
}
