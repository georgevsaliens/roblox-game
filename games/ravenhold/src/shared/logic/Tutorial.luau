--!strict
-- The first-game lessons: which one shows now, if any. Each teaches one thing at
-- the moment it is useful. The client tells it what is going on (Moment) and
-- what the knight has just done (`did`); this decides. It holds at most one
-- lesson, so two hints can never stack, and anything the knight already did
-- unprompted is never taught. The boon draft explains itself, so it has no
-- lesson; lessons only keep out of its way. Pure: no game; times are seconds from any clock.

local StateNames = require("../config/StateNames")

local Phases = StateNames.Phases

export type Step = "sally" | "build" | "meet" | "swing" | "dodge" | "fury" | "arm" | "hire" | "early"

export type Moment = {
	phase: string,
	wave: number, -- the current wave; during a break, the coming one
	secondsLeft: number, -- in this break
	panelOpen: boolean, -- the boon draft or another panel is in the way
	foeNear: boolean,
	danger: boolean, -- a foe is winding up a blow at this knight
	valourFull: boolean,
	gold: number,
	padFree: boolean, -- an empty pad on the road
	canArm: boolean, -- a better weapon or armour is unlocked and affordable
}

export type State = {
	done: { [Step]: boolean },
	current: Step?,
	since: number, -- when `current` appeared
	finishedAt: number?, -- when `current` was done; its check mark is showing
	shows: { [Step]: number }, -- times it ran out without being done
	quietUntil: { [Step]: number },
	lastBreakLesson: number, -- the wave of the last lesson on spending
}

local Tutorial = {}

-- When several could show, the first in this list does.
Tutorial.STEPS = { "fury", "dodge", "swing", "sally", "build", "meet", "arm", "hire", "early" } :: { Step }

Tutorial.SKIP_AFTER_WAVE = 3 -- who joins later learns only what the fight itself brings up
Tutorial.VETERAN_WAVES = 3 -- who cleared this many in an earlier siege needs no lessons
Tutorial.CHECK_SECONDS = 1.6 -- how long the check mark shows
Tutorial.QUIET_SECONDS = 15 -- before a lesson that ran out may return
Tutorial.BUILD_GOLD = 70 -- Caltrops
Tutorial.HIRE_GOLD = 60 -- a Militia Spearman
Tutorial.EARLY_SECONDS = 6 -- not worth starting early with less left

-- A lesson nobody follows leaves after SHOW_SECONDS, and for good after MAX_SHOWS.
local SHOW_SECONDS: { [Step]: number } = {
	sally = 60,
	build = 45,
	meet = 90,
	swing = 25,
	dodge = 9,
	fury = 20,
	arm = 30,
	hire = 30,
	early = 30,
}
local MAX_SHOWS: { [Step]: number } = {
	sally = 1,
	build = 2,
	meet = 1,
	swing = 2,
	dodge = 3,
	fury = 2,
	arm = 2,
	hire = 2,
	early = 2,
}

-- These wait for a quiet moment; the others are about what is happening right now.
local CALM: { [Step]: boolean } = { sally = true, build = true, meet = true, arm = true, hire = true, early = true }
-- One of these a break, so a break is not a lecture.
local BREAK_LESSON: { [Step]: boolean } = { build = true, arm = true, hire = true, early = true }

local LATE_SKIPS: { Step } = { "sally", "build", "meet", "hire", "early" }

function Tutorial.new(joinWave: number): State
	local state: State = {
		done = {},
		current = nil,
		since = 0,
		finishedAt = nil,
		shows = {},
		quietUntil = {},
		lastBreakLesson = 0,
	}
	if joinWave > Tutorial.SKIP_AFTER_WAVE then
		for _, step in LATE_SKIPS do
			state.done[step] = true
		end
	end
	return state
end

-- Whether a knight's record shows an earlier siege. The record may already count
-- this siege's waves, so it only tells while it is ahead of the current wave.
function Tutorial.isVeteran(bestWave: number, wave: number): boolean
	return bestWave >= Tutorial.VETERAN_WAVES and bestWave > wave
end

-- Ends every lesson (the Skip button, a veteran).
function Tutorial.finish(state: State)
	for _, step in Tutorial.STEPS do
		state.done[step] = true
	end
	state.current = nil
	state.finishedAt = nil
end

-- The knight has done what a lesson teaches, prompted or not.
function Tutorial.did(state: State, step: Step, now: number)
	if state.done[step] then
		return
	end
	state.done[step] = true
	if state.current == step then
		if step == "meet" then
			state.current = nil -- the foe is here: no time for a check mark
		else
			state.finishedAt = now
		end
	end
end

-- Whether a lesson that is showing still makes sense.
local function stays(step: Step, state: State, moment: Moment): boolean
	local prepare = moment.phase == Phases.PREPARE
	local wave = moment.phase == Phases.WAVE
	local opening = moment.phase == Phases.INTERMISSION or (moment.wave <= 1 and (prepare or wave))
	if CALM[step] and moment.panelOpen then
		return false
	elseif step == "fury" then
		return wave and moment.valourFull
	elseif step == "dodge" or step == "swing" then
		return wave
	elseif wave and moment.foeNear then
		return false
	elseif step == "sally" then
		return opening or prepare or wave
	elseif step == "meet" then
		return (opening or wave) and not state.done.swing
	elseif step == "build" then
		return moment.padFree and (opening or prepare)
	end
	return prepare and moment.wave >= 2
end

local function starts(step: Step, state: State, moment: Moment, now: number): boolean
	if state.done[step] or now < (state.quietUntil[step] or 0) or not stays(step, state, moment) then
		return false
	end
	if BREAK_LESSON[step] and moment.wave >= 2 and moment.wave <= state.lastBreakLesson then
		return false
	end
	if step == "dodge" then
		return moment.danger and state.done.swing == true
	elseif step == "swing" then
		return moment.foeNear
	elseif step == "build" then
		return state.done.sally == true and moment.gold >= Tutorial.BUILD_GOLD
	elseif step == "meet" then
		return state.done.sally == true
	elseif step == "arm" then
		return moment.canArm
	elseif step == "hire" then
		return moment.gold >= Tutorial.HIRE_GOLD
	elseif step == "early" then
		return moment.secondsLeft >= Tutorial.EARLY_SECONDS
	end
	return true
end

local function firstToStart(state: State, moment: Moment, now: number, urgentOnly: boolean): Step?
	for _, step in Tutorial.STEPS do
		if not (urgentOnly and CALM[step]) and starts(step, state, moment, now) then
			return step
		end
	end
	return nil
end

-- Moves on to the present. Returns the lesson to show, and whether it is done
-- (its check mark shows).
function Tutorial.update(state: State, moment: Moment, now: number): (Step?, boolean)
	local current = state.current
	if current then
		local finishedAt = state.finishedAt
		local ranOut = now - state.since >= SHOW_SECONDS[current]
		if finishedAt then
			if now - finishedAt < Tutorial.CHECK_SECONDS then
				return current, true
			end
			state.current = nil
		elseif ranOut or not stays(current, state, moment) then
			state.current = nil
			-- Making way for a panel or a foe does not count against a lesson.
			local gaveWay = CALM[current] and (moment.panelOpen or moment.foeNear)
			if ranOut or not gaveWay then
				local shows = (state.shows[current] or 0) + 1
				state.shows[current] = shows
				state.quietUntil[current] = now + Tutorial.QUIET_SECONDS
				if shows >= MAX_SHOWS[current] then
					state.done[current] = true
				end
			end
		elseif CALM[current] and firstToStart(state, moment, now, true) then
			state.current = nil
		end
		if state.current == nil then
			state.finishedAt = nil
			if BREAK_LESSON[current] and (state.done[current] or state.shows[current]) then
				state.lastBreakLesson = moment.wave
			end
		end
	end
	if state.current == nil then
		local step = firstToStart(state, moment, now, false)
		if step then
			state.current = step
			state.since = now
		end
	end
	return state.current, false
end

return Tutorial
