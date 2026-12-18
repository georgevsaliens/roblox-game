--!strict
-- The order of the first-game tutorial and when each step may show or ends on
-- its own because the phase moved on. The client checks the world conditions
-- (position, kills, pads, shop); this decides the timing. Pure: no game.

local StateNames = require("../config/StateNames")

local Phases = StateNames.Phases

export type Step = "sally" | "swing" | "build" | "hire"

local Tutorial = {}

Tutorial.STEPS = { "sally", "swing", "build", "hire" } :: { Step }

-- A knight who joins after this wave gets only the contextual tips.
Tutorial.SKIP_AFTER_WAVE = 3

function Tutorial.skipsSteps(joinWave: number): boolean
	return joinWave > Tutorial.SKIP_AFTER_WAVE
end

-- Whether a step may appear now. `lastDoneWave` is the wave during which the
-- previous step was completed (the "hire" step waits for a later break).
function Tutorial.canShow(step: Step, phase: string, wave: number, lastDoneWave: number): boolean
	if step == "sally" then
		return phase == Phases.INTERMISSION or phase == Phases.PREPARE or phase == Phases.WAVE
	elseif step == "swing" then
		return phase == Phases.WAVE
	elseif step == "build" then
		return phase == Phases.PREPARE and wave >= 1
	else
		return phase == Phases.PREPARE and wave > lastDoneWave
	end
end

-- Whether a step on screen counts as done because the phase changed: going out
-- is pointless once the wave starts, and the swing lesson ends with the wave.
function Tutorial.endsWithPhase(step: Step, phase: string): boolean
	if step == "sally" then
		return phase == Phases.WAVE
	elseif step == "swing" then
		return phase ~= Phases.WAVE
	end
	return false
end

return Tutorial
