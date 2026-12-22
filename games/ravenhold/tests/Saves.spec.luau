--!strict
local Oaths = require("../src/shared/logic/Oaths")
local Saves = require("../src/shared/logic/Saves")

local DAY = 20000

-- One server's view of a knight: what it loaded and what it has yet to save.
local function load(stored: Saves.Save): (Saves.Save, Saves.Save)
	return Saves.merge(stored, Saves.empty(DAY)), Saves.empty(DAY)
end

local function same(a: unknown, b: unknown): boolean
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	local left, right = a :: { [unknown]: unknown }, b :: { [unknown]: unknown }
	for key, value in left do
		if not same(value, right[key]) then
			return false
		end
	end
	for key in right do
		if left[key] == nil then
			return false
		end
	end
	return true
end

return {
	["nothing stored is a fresh knight; what cannot be read is refused"] = function()
		local fresh = Saves.read(nil, DAY)
		assert(fresh and fresh.renown == 0 and fresh.day == DAY)
		assert(Saves.read("text", DAY) == nil)
		assert(Saves.read({}, DAY) == nil and Saves.read({ version = 99, renown = 5 }, DAY) == nil)
	end,

	["bad fields read as nothing, good ones survive"] = function()
		local raw =
			{ version = 1, renown = 0 / 0, sieges = 3, counts = { kills = 7, wins = -1 }, feats = "x", day = DAY }
		local save = Saves.read(raw, DAY)
		assert(save and save.renown == 0 and save.sieges == 3)
		assert(save.counts.kills == 7 and save.counts.wins == 0 and next(save.feats) == nil)
	end,

	["what is shown is what will be saved"] = function()
		local stored = Saves.empty(DAY)
		stored.renown = 500
		stored.counts = { kills = 480, bestWave = 4 }
		local total, gains = load(stored)
		for _, deed in { { "kills", 30 }, { "bestWave", 5 }, { "kills", 40 }, { "bestStreak", 16 }, { "wins", 1 } } do
			Saves.record(total, gains, DAY, deed[1] :: string, deed[2] :: number)
		end
		assert(total.renown > 500 and total.feats.f_kills500 and total.feats.f_wave5)
		assert(same(Saves.merge(stored, gains), total))
	end,

	["two servers add up, whichever saves first, and a shared feat pays once"] = function()
		local stored = Saves.empty(DAY)
		stored.counts = { kills = 495, bestWave = 6 }
		stored.feats = { f_wave5 = true }
		local totalA, a = load(stored)
		local totalB, b = load(stored)
		Saves.record(totalA, a, DAY, "kills", 10)
		Saves.record(totalB, b, DAY, "kills", 20)
		Saves.record(totalA, a, DAY, "bestWave", 9)
		Saves.record(totalB, b, DAY, "bestWave", 7)
		a.renown += 100
		b.renown += 50
		local ab = Saves.merge(Saves.merge(stored, a), b)
		local ba = Saves.merge(Saves.merge(stored, b), a)
		assert(same(ab, ba))
		assert(ab.counts.kills == 525 and ab.counts.bestWave == 9)
		local feat = Oaths.byId("f_kills500")
		assert(feat and ab.renown == 150 + feat.renown, `{ab.renown}`)
	end,

	["a save sent twice counts once"] = function()
		local gains = Saves.empty(DAY)
		gains.renown = 40
		local once = Saves.commit(Saves.empty(DAY), gains, "server:1")
		local twice = Saves.commit(once, gains, "server:1")
		assert(once.renown == 40 and twice.renown == 40)
		assert(Saves.commit(twice, gains, "server:2").renown == 80)
	end,

	["a new day brings fresh oaths and keeps what the old ones paid"] = function()
		local oath = Oaths.today(DAY)[1]
		local stored = Saves.empty(DAY)
		local total, gains = load(stored)
		local done = Saves.record(total, gains, DAY, oath.counter, oath.amount)
		assert(table.find(done, oath) and total.oaths[oath.id])
		local paid = total.renown
		assert(not Saves.startDay(total, gains, DAY))
		assert(Saves.startDay(total, gains, DAY + 1))
		assert(total.renown == paid and next(total.oaths) == nil and next(total.oathCounts) == nil)
		Saves.record(total, gains, DAY + 1, "furies", 1)
		assert(total.oathCounts.furies == 1 and total.oathCounts[oath.counter] == nil)
		assert(same(Saves.merge(stored, gains), total))
	end,

	["yesterday's save arriving late pays but does not bring its oaths back"] = function()
		local oath = Oaths.today(DAY)[1]
		local late = Saves.empty(DAY)
		late.oaths[oath.id] = true
		late.oathCounts[oath.counter] = oath.amount
		local today = Saves.empty(DAY + 1)
		today.oathCounts = { furies = 2 }
		local out = Saves.merge(today, late)
		assert(out.renown == oath.renown and out.day == DAY + 1)
		assert(next(out.oaths) == nil and out.oathCounts.furies == 2)
	end,
}
