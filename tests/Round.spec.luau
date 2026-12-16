--!strict
local Round = require("../src/shared/logic/Round")

local tests = {}

tests["the clock shows minutes and two-digit seconds, rounding up"] = function()
	assert(Round.formatClock(90) == "1:30")
	assert(Round.formatClock(65) == "1:05")
	assert(Round.formatClock(0.2) == "0:01")
	assert(Round.formatClock(0) == "0:00")
	assert(Round.formatClock(-3) == "0:00")
end

tests["ranking puts the best score first and breaks ties by name"] = function()
	local ranked = Round.rank({
		{ name = "Zed", score = 40, userId = 1 },
		{ name = "Amy", score = 90, userId = 2 },
		{ name = "Bo", score = 40, userId = 3 },
	})
	assert(ranked[1].name == "Amy")
	assert(ranked[2].name == "Bo" and ranked[3].name == "Zed")
end

tests["ranking does not change the list it was given"] = function()
	local entries = { { name = "B", score = 1, userId = 1 }, { name = "A", score = 2, userId = 2 } }
	Round.rank(entries)
	assert(entries[1].name == "B")
end

return tests
