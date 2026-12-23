--!strict
local Config = require("../src/shared/config/Oaths")
local Oaths = require("../src/shared/logic/Oaths")

return {
	["the day turns over at midnight UTC"] = function()
		assert(Oaths.day(0) == 0 and Oaths.day(86399) == 0 and Oaths.day(86400) == 1)
	end,

	["three oaths a day, the same for everyone, none twice running"] = function()
		local seen: { [string]: boolean } = {}
		for day = 20000, 20200 do
			local goals, tomorrow = Oaths.today(day), Oaths.today(day + 1)
			assert(#goals == Config.PER_DAY)
			for i, goal in goals do
				assert(goal == Oaths.today(day)[i] and goal ~= tomorrow[i])
				seen[goal.id] = true
			end
		end
		for _, list in Config.DAILY do
			for _, goal in list do
				assert(seen[goal.id], `{goal.id} never comes`)
			end
		end
	end,

	["ids are unique and found"] = function()
		local seen: { [string]: boolean } = {}
		local lists = table.clone(Config.DAILY)
		table.insert(lists, Config.FEATS)
		for _, list in lists do
			for _, goal in list do
				assert(not seen[goal.id] and Oaths.byId(goal.id) == goal)
				seen[goal.id] = true
			end
		end
		assert(Oaths.byId("nothing") == nil)
	end,

	["records keep the best, the rest add up"] = function()
		local counts: Oaths.Counts = {}
		Oaths.add(counts, "kills", 3)
		Oaths.add(counts, "kills", 4)
		Oaths.add(counts, "bestWave", 6)
		Oaths.add(counts, "bestWave", 4)
		Oaths.add(counts, "bestStreak", 9)
		Oaths.merge(counts, { kills = 1, bestStreak = 12 })
		assert(counts.kills == 8 and counts.bestWave == 6 and counts.bestStreak == 12)
	end,

	["a feat fires once"] = function()
		local counts: Oaths.Counts = {}
		local done: Oaths.Done = {}
		assert(#Oaths.advance(Config.FEATS, counts, done, "bestWave", 4) == 0)
		local first = Oaths.advance(Config.FEATS, counts, done, "bestWave", 5)
		assert(#first == 1 and first[1].id == "f_wave5" and done.f_wave5)
		assert(#Oaths.advance(Config.FEATS, counts, done, "bestWave", 5) == 0)
		local two = Oaths.advance(Config.FEATS, counts, done, "bestWave", 15)
		assert(#two == 2)
	end,

	["the nearest goal is the one furthest along and not done"] = function()
		local goal = Oaths.nearest(Config.FEATS, { bestWave = 5, kills = 450 }, { f_wave5 = true })
		assert(goal and goal.id == "f_kills500")
		local all: Oaths.Done = {}
		for _, feat in Config.FEATS do
			all[feat.id] = true
		end
		assert(Oaths.nearest(Config.FEATS, {}, all) == nil)
	end,

	["the attribute text reads back, stopping at the goal's amount"] = function()
		local goals = Oaths.today(20000)
		local text = Oaths.encode(goals, { [goals[1].counter] = 1e6, [goals[2].counter] = 2 })
		local read = Oaths.decode(text)
		assert(#read == 3 and read[1].goal == goals[1] and read[1].progress == goals[1].amount)
		assert(read[2].progress == 2 and read[3].progress == 0)
		assert(#Oaths.decode("") == 0 and #Oaths.decode("gone:3,,x") == 0)
	end,
}
