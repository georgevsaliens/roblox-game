--!strict
local Boons = require("../src/shared/config/Boons")
local Config = require("../src/shared/config/Renown")
local Renown = require("../src/shared/logic/Renown")

local function run(changes: { [string]: any }): Renown.Run
	local base: { [string]: any } =
		{ won = false, waves = 0, kills = 0, champions = 0, bosses = 0, revives = 0, friends = 0 }
	for key, value in changes do
		base[key] = value
	end
	return base :: any
end

return {
	["a new knight is rank 1 and each rank asks for more"] = function()
		local rank, into, needs = Renown.progress(0)
		assert(rank == 1 and into == 0 and needs == Config.BASE)
		local total, last = 0, 0
		for expected = 1, Config.MAX_RANK - 1 do
			local r, i, n = Renown.progress(total)
			assert(r == expected and i == 0 and n > last, `{expected}: {r} {i} {n}`)
			local before, almost = Renown.progress(total + n - 1)
			assert(before == expected and almost == n - 1)
			total += n
			last = n
		end
		local top, full, of = Renown.progress(total)
		assert(top == Config.MAX_RANK and full == of and of > 0)
		assert(Renown.progress(total * 10) == Config.MAX_RANK)
	end,

	["titles change at their ranks"] = function()
		assert(Renown.title(1) == "Squire" and Renown.title(2) == "Squire")
		assert(Renown.title(3) == "Watchman")
		assert(Renown.title(7) == "Man-at-Arms" and Renown.title(8) == "Knight")
		assert(Renown.title(Config.MAX_RANK) == "Champion of Ravenhold")
	end,

	["starting gold grows with rank up to its limit"] = function()
		assert(Renown.startingGold(1) == 0)
		assert(Renown.startingGold(2) == Config.GOLD_PER_RANK)
		assert(Renown.startingGold(1000) == Config.GOLD_MAX)
	end,

	["every lost run pays something"] = function()
		assert(Renown.forRun(run({})).total > 0)
		local early = Renown.forRun(run({ waves = 1, kills = 9 })).total
		local later = Renown.forRun(run({ waves = 6, kills = 60 })).total
		assert(later > early and early > Renown.forRun(run({})).total)
	end,

	["the lines add up to the total and none is empty"] = function()
		local pay = Renown.forRun(
			run({ won = true, waves = 20, kills = 201, champions = 5, bosses = 2, revives = 1, friends = 1 })
		)
		local sum = 0
		for _, line in pay.lines do
			assert(line.renown > 0 and line.renown % 1 == 0, line.label)
			sum += line.renown
		end
		assert(sum == pay.total and #pay.lines == 8)
		assert(pay.lines[2].label == "20 waves cleared" and pay.lines[6].label == "1 knight raised")
	end,

	["friends add a share, up to its limit"] = function()
		local alone = Renown.forRun(run({ waves = 10 })).total
		local one = Renown.forRun(run({ waves = 10, friends = 1 })).total
		local many = Renown.forRun(run({ waves = 10, friends = 7 })).total
		assert(one == alone + math.floor(alone * Config.FRIEND_BONUS + 0.5))
		assert(many == alone + math.floor(alone * Config.FRIEND_BONUS_MAX + 0.5))
	end,

	["ranks open each boon once, and the next one is the lowest"] = function()
		local seen: { [string]: boolean } = {}
		local locked = 0
		for _, boon in Boons do
			locked += if boon.rank > 1 then 1 else 0
		end
		for rank = 1, Config.MAX_RANK - 1 do
			for _, name in Renown.unlocks(rank, rank + 1) do
				local coming = Renown.nextUnlock(rank)
				assert(not seen[name] and coming and coming.rank == rank + 1)
				seen[name] = true
				locked -= 1
			end
		end
		assert(locked == 0 and Renown.nextUnlock(Config.MAX_RANK) == nil)
	end,
}
