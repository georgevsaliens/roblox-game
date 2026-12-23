--!strict
-- What is saved for a knight, and how two servers' saves combine. A server
-- never writes the whole save it once read: it keeps only what the knight has
-- gained since (`gains`, the same shape as a save) and merges that into
-- whatever is stored at that moment. So the order in which two servers save
-- does not matter and neither can undo the other. A goal pays its Renown when
-- it first enters the save, so one fulfilled on both servers pays once.
-- Pure: no game, no Instances. SaveService does the talking to the data store.

local Oaths = require("./Oaths")
local OathsConfig = require("../config/Oaths")

local VERSION = 1

export type Save = {
	version: number,
	renown: number,
	sieges: number,
	counts: Oaths.Counts, -- deeds for life, "bestWave" and "wins" among them
	feats: Oaths.Done,
	day: number, -- the UTC day the next two belong to
	oathCounts: Oaths.Counts,
	oaths: Oaths.Done,
	lastSave: string, -- id of the last merge, so that a repeated one is seen
}

local Saves = {}

function Saves.empty(day: number): Save
	return {
		version = VERSION,
		renown = 0,
		sieges = 0,
		counts = {},
		feats = {},
		day = day,
		oathCounts = {},
		oaths = {},
		lastSave = "",
	}
end

local function whole(value: unknown): number
	if type(value) == "number" and value > 0 and value < math.huge then
		return math.floor(value)
	end
	return 0
end

local function readCounts(value: unknown): Oaths.Counts
	local counts: Oaths.Counts = {}
	if type(value) == "table" then
		for counter, amount in value :: { [unknown]: unknown } do
			if type(counter) == "string" then
				counts[counter] = whole(amount)
			end
		end
	end
	return counts
end

local function readDone(value: unknown): Oaths.Done
	local done: Oaths.Done = {}
	if type(value) == "table" then
		for id, isDone in value :: { [unknown]: unknown } do
			if type(id) == "string" and isDone == true then
				done[id] = true
			end
		end
	end
	return done
end

-- Reads what a data store returned. Nothing stored is an empty save; nil means
-- it is something this version does not understand and must not write over.
function Saves.read(raw: unknown, day: number): Save?
	if raw == nil then
		return Saves.empty(day)
	end
	if type(raw) ~= "table" then
		return nil
	end
	local stored = raw :: { [string]: unknown }
	if stored.version ~= VERSION then
		return nil
	end
	return {
		version = VERSION,
		renown = whole(stored.renown),
		sieges = whole(stored.sieges),
		counts = readCounts(stored.counts),
		feats = readDone(stored.feats),
		day = whole(stored.day),
		oathCounts = readCounts(stored.oathCounts),
		oaths = readDone(stored.oaths),
		lastSave = if type(stored.lastSave) == "string" then stored.lastSave else "",
	}
end

local function worth(id: string): number
	local goal = Oaths.byId(id)
	return if goal then goal.renown else 0
end

-- Adds the ids in `from` to `into` and returns the Renown of the new ones.
local function fulfil(into: Oaths.Done, from: Oaths.Done): number
	local renown = 0
	for id in from do
		if not into[id] then
			into[id] = true
			renown += worth(id)
		end
	end
	return renown
end

-- `stored` with `gains` added, as a new save.
function Saves.merge(stored: Save, gains: Save): Save
	local out = Saves.empty(stored.day)
	out.renown = stored.renown + gains.renown
	out.sieges = stored.sieges + gains.sieges
	out.lastSave = stored.lastSave

	Oaths.merge(out.counts, stored.counts)
	Oaths.merge(out.counts, gains.counts)
	fulfil(out.feats, stored.feats)
	out.renown += fulfil(out.feats, gains.feats)

	if gains.day > stored.day then
		out.day = gains.day
	else
		Oaths.merge(out.oathCounts, stored.oathCounts)
		fulfil(out.oaths, stored.oaths)
	end
	if gains.day == out.day then
		Oaths.merge(out.oathCounts, gains.oathCounts)
		out.renown += fulfil(out.oaths, gains.oaths)
	else
		-- Yesterday's oaths, saved late: still paid, no longer shown.
		out.renown += fulfil({}, gains.oaths)
	end
	return out
end

-- Merges under an id. A data store can report a failure for a write that went
-- through; when the same merge is then tried again it changes nothing.
function Saves.commit(stored: Save, gains: Save, id: string): Save
	if stored.lastSave == id then
		return stored
	end
	local out = Saves.merge(stored, gains)
	out.lastSave = id
	return out
end

-- Moves `total` and `gains` on to `day`: fresh oaths, keeping what the old ones
-- paid. A save from a server whose clock is ahead may be a day on already; then
-- that day stands. Returns whether the oaths changed.
function Saves.startDay(total: Save, gains: Save, today: number): boolean
	local day = math.max(today, total.day)
	if day > gains.day then
		gains.renown += fulfil({}, gains.oaths)
		gains.day, gains.oathCounts, gains.oaths = day, {}, {}
	end
	if day > total.day then
		total.day, total.oathCounts, total.oaths = day, {}, {}
		return true
	end
	return false
end

-- Counts a deed on `day` in both the knight's `total` and the unsaved `gains`,
-- pays what it fulfilled, and returns those oaths and feats.
function Saves.record(total: Save, gains: Save, day: number, counter: string, amount: number): { OathsConfig.Goal }
	Saves.startDay(total, gains, day)
	local feats = Oaths.advance(OathsConfig.FEATS, total.counts, total.feats, counter, amount)
	local oaths = Oaths.advance(Oaths.today(total.day), total.oathCounts, total.oaths, counter, amount)
	Oaths.add(gains.counts, counter, amount)
	Oaths.add(gains.oathCounts, counter, amount)
	local fulfilled = {}
	for _, goal in feats do
		gains.feats[goal.id] = true
		table.insert(fulfilled, goal)
	end
	for _, goal in oaths do
		gains.oaths[goal.id] = true
		table.insert(fulfilled, goal)
	end
	for _, goal in fulfilled do
		total.renown += goal.renown
	end
	return fulfilled
end

return Saves
