--!strict
local Tutorial = require("../src/shared/logic/Tutorial")

return {
	["joining after wave 3 skips the steps"] = function()
		assert(not Tutorial.skipsSteps(0))
		assert(not Tutorial.skipsSteps(3))
		assert(Tutorial.skipsSteps(4))
	end,
	["each step shows in its phase"] = function()
		assert(Tutorial.canShow("sally", "Intermission", 0, 0))
		assert(not Tutorial.canShow("sally", "Defeat", 0, 0))
		assert(Tutorial.canShow("swing", "Wave", 1, 0))
		assert(not Tutorial.canShow("swing", "Prepare", 1, 0))
		assert(Tutorial.canShow("build", "Prepare", 1, 0))
		assert(not Tutorial.canShow("build", "Prepare", 0, 0))
	end,
	["hire waits for a break after the build step"] = function()
		assert(not Tutorial.canShow("hire", "Prepare", 1, 1))
		assert(not Tutorial.canShow("hire", "Wave", 2, 1))
		assert(Tutorial.canShow("hire", "Prepare", 2, 1))
	end,
	["sally and swing end with the phase"] = function()
		assert(Tutorial.endsWithPhase("sally", "Wave"))
		assert(not Tutorial.endsWithPhase("sally", "Prepare"))
		assert(Tutorial.endsWithPhase("swing", "Prepare"))
		assert(not Tutorial.endsWithPhase("swing", "Wave"))
		assert(not Tutorial.endsWithPhase("build", "Wave"))
	end,
}
