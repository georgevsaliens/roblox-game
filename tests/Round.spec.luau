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
		{ name = "Zed", score = 40, round = 0, userId = 1 },
		{ name = "Amy", score = 90, round = 0, userId = 2 },
		{ name = "Bo", score = 40, round = 0, userId = 3 },
	})
	assert(ranked[1].name == "Amy")
	assert(ranked[2].name == "Bo" and ranked[3].name == "Zed")
end

tests["ranking does not change the list it was given"] = function()
	local entries = {
		{ name = "B", score = 1, round = 1, userId = 1 },
		{ name = "A", score = 2, round = 2, userId = 2 },
	}
	Round.rank(entries)
	assert(entries[1].name == "B")
end

tests["a match is three rounds, then a new match starts at round 1"] = function()
	assert(Round.ROUNDS_PER_MATCH == 3)
	assert(Round.nextRound(1) == 2 and Round.nextRound(2) == 3 and Round.nextRound(3) == 1)
	assert(not Round.isFinal(1) and not Round.isFinal(2) and Round.isFinal(3))
end

tests["the final results stay up longer than a round's"] = function()
	assert(Round.resultsSeconds(1) == Round.RESULTS_SECONDS)
	assert(Round.resultsSeconds(2) == Round.RESULTS_SECONDS)
	assert(Round.resultsSeconds(3) == Round.FINAL_RESULTS_SECONDS)
	assert(Round.FINAL_RESULTS_SECONDS > Round.RESULTS_SECONDS)
end

return tests
