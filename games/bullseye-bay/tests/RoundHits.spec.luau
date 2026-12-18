--!strict
local RoundHits = require("../src/shared/logic/RoundHits")

local tests = {}

tests["a player's first hit on a target counts, a second does not"] = function()
	local log = RoundHits.new()
	assert(RoundHits.record(log, 1, 7) == true)
	assert(RoundHits.record(log, 1, 7) == false)
	assert(RoundHits.has(log, 1, 7))
	assert(RoundHits.count(log, 1) == 1)
end

tests["another player can still hit a target someone else hit"] = function()
	local log = RoundHits.new()
	RoundHits.record(log, 1, 7)
	assert(not RoundHits.has(log, 2, 7))
	assert(RoundHits.record(log, 2, 7) == true)
end

tests["count goes up once per different target"] = function()
	local log = RoundHits.new()
	RoundHits.record(log, 1, 1)
	RoundHits.record(log, 1, 2)
	RoundHits.record(log, 1, 2)
	RoundHits.record(log, 1, 3)
	assert(RoundHits.count(log, 1) == 3)
	assert(RoundHits.count(log, 99) == 0)
end

tests["a new round forgets every hit; a leaving player is forgotten alone"] = function()
	local log = RoundHits.new()
	RoundHits.record(log, 1, 5)
	RoundHits.record(log, 2, 5)
	RoundHits.forget(log, 1)
	assert(not RoundHits.has(log, 1, 5) and RoundHits.has(log, 2, 5))
	RoundHits.clear(log)
	assert(not RoundHits.has(log, 2, 5))
	assert(RoundHits.record(log, 2, 5) == true)
end

return tests
