--!strict
local Tutorial = require("../src/shared/logic/Tutorial")

type Changes = {
	phase: string?,
	wave: number?,
	secondsLeft: number?,
	panelOpen: boolean?,
	foeNear: boolean?,
	danger: boolean?,
	valourFull: boolean?,
	gold: number?,
	padFree: boolean?,
	canArm: boolean?,
}

-- A quiet break, changed as the test says.
local function moment(changes: Changes): Tutorial.Moment
	return {
		phase = changes.phase or "Prepare",
		wave = changes.wave or 1,
		secondsLeft = changes.secondsLeft or 15,
		panelOpen = changes.panelOpen or false,
		foeNear = changes.foeNear or false,
		danger = changes.danger or false,
		valourFull = changes.valourFull or false,
		gold = changes.gold or 120,
		padFree = changes.padFree ~= false,
		canArm = changes.canArm or false,
	}
end

local function expect(state: Tutorial.State, m: Tutorial.Moment, now: number, wanted: Tutorial.Step?, done: boolean?)
	local step, finished = Tutorial.update(state, m, now)
	assert(step == wanted, `at {now}: wanted {wanted}, got {step}`)
	assert(finished == (done or false), `at {now}: {step} finished = {finished}`)
end

-- A newcomer who has learned the given lessons.
local function knowing(steps: { Tutorial.Step }): Tutorial.State
	local state = Tutorial.new(0)
	for _, step in steps do
		Tutorial.did(state, step, 0)
	end
	return state
end

return {
	["a first game teaches each thing in its moment, in order"] = function()
		local state = Tutorial.new(0)
		expect(state, moment({ phase = "Intermission", wave = 0 }), 0, "sally")
		Tutorial.did(state, "sally", 5)
		expect(state, moment({}), 5, "sally", true)
		expect(state, moment({}), 7, "build")
		Tutorial.did(state, "build", 12)
		expect(state, moment({}), 12, "build", true)
		expect(state, moment({ gold = 50 }), 14, "meet")
		expect(state, moment({ phase = "Wave", gold = 50 }), 20, "meet")
		expect(state, moment({ phase = "Wave", foeNear = true }), 30, "swing")
		Tutorial.did(state, "swing", 35)
		expect(state, moment({ phase = "Wave", foeNear = true }), 35, "swing", true)
		expect(state, moment({ phase = "Wave", foeNear = true }), 37, nil)
		expect(state, moment({ wave = 2, panelOpen = true, canArm = true }), 60, nil)
		expect(state, moment({ wave = 2, canArm = true }), 65, "arm")
		Tutorial.did(state, "arm", 70)
		expect(state, moment({ wave = 2 }), 72, nil) -- one spending lesson a break
		expect(state, moment({ phase = "Wave", wave = 2, foeNear = true, danger = true }), 90, "dodge")
		Tutorial.did(state, "dodge", 91)
		expect(state, moment({ phase = "Wave", wave = 2, foeNear = true, valourFull = true }), 93, "fury")
		Tutorial.did(state, "fury", 95)
		expect(state, moment({ wave = 3 }), 110, "hire")
		Tutorial.did(state, "hire", 112)
		expect(state, moment({ wave = 3 }), 114, nil)
		expect(state, moment({ wave = 4 }), 140, "early")
		Tutorial.did(state, "early", 142)
		expect(state, moment({ wave = 5, canArm = true }), 160, nil)
	end,
	["what the knight already did is not taught"] = function()
		local state = knowing({ "sally", "build", "swing", "dodge" })
		expect(state, moment({ phase = "Wave", foeNear = true, danger = true }), 1, nil)
		expect(state, moment({ wave = 2 }), 2, "hire")
	end,
	["a panel and a foe push a calm lesson aside, and it comes back"] = function()
		local state = Tutorial.new(0)
		expect(state, moment({}), 0, "sally")
		expect(state, moment({ phase = "Wave", foeNear = true }), 1, "swing")
		state = knowing({ "sally", "build", "meet", "swing" })
		expect(state, moment({ wave = 2 }), 1, "hire")
		expect(state, moment({ wave = 2, panelOpen = true }), 2, nil)
		expect(state, moment({ wave = 2, panelOpen = true }), 5, nil)
		expect(state, moment({ wave = 2 }), 6, "hire")
	end,
	["the fight's own lessons wait their turn"] = function()
		local state = knowing({ "sally", "build", "meet" })
		expect(state, moment({ phase = "Wave", foeNear = true, danger = true }), 0, "swing")
		expect(state, moment({ phase = "Wave", foeNear = true, danger = true, valourFull = true }), 1, "swing")
	end,
	["dodge is taught only after the first swings"] = function()
		local state = knowing({ "sally", "build", "meet" })
		expect(state, moment({ phase = "Wave", danger = true }), 0, nil)
		Tutorial.did(state, "swing", 1)
		expect(state, moment({ phase = "Wave", danger = true }), 1, "dodge")
		expect(state, moment({ phase = "Wave" }), 5, "dodge") -- long enough to read
	end,
	["a lesson nobody follows leaves, returns, then stops"] = function()
		local state = knowing({ "swing" })
		local danger = moment({ phase = "Wave", wave = 2, danger = true, foeNear = true })
		local now = 0
		for _ = 1, 3 do
			expect(state, danger, now, "dodge")
			expect(state, danger, now + 9, nil)
			expect(state, danger, now + 10, nil)
			now += 9 + Tutorial.QUIET_SECONDS
		end
		expect(state, danger, now + 100, nil)
	end,
	["a break lesson cut short by the wave returns next break"] = function()
		local state = knowing({ "sally", "build", "meet", "swing" })
		expect(state, moment({ wave = 2 }), 0, "hire")
		expect(state, moment({ phase = "Wave", wave = 2 }), 10, nil)
		expect(state, moment({ wave = 3 }), 60, "hire")
		expect(state, moment({ phase = "Wave", wave = 3 }), 70, nil)
		expect(state, moment({ wave = 4 }), 130, "early")
	end,
	["nothing asks for gold the knight does not have"] = function()
		local state = knowing({ "sally", "meet", "swing" })
		expect(state, moment({ wave = 2, gold = 10, secondsLeft = 3 }), 0, nil)
		expect(state, moment({ wave = 2, gold = 10 }), 1, "early")
	end,
	["late joiners learn only what the fight brings"] = function()
		local state = Tutorial.new(Tutorial.SKIP_AFTER_WAVE + 1)
		expect(state, moment({ wave = 5 }), 0, nil)
		expect(state, moment({ wave = 5, canArm = true }), 1, "arm")
		expect(state, moment({ phase = "Wave", wave = 5, foeNear = true }), 30, "swing")
		local early = Tutorial.new(Tutorial.SKIP_AFTER_WAVE)
		expect(early, moment({ wave = 3 }), 0, "sally")
	end,
	["veterans are known by an earlier siege, not this one"] = function()
		assert(Tutorial.isVeteran(3, 0))
		assert(not Tutorial.isVeteran(2, 0))
		assert(not Tutorial.isVeteran(5, 5))
	end,
	["skipping ends every lesson"] = function()
		local state = Tutorial.new(0)
		expect(state, moment({}), 0, "sally")
		Tutorial.finish(state)
		expect(state, moment({ phase = "Wave", foeNear = true, panelOpen = true, valourFull = true }), 1, nil)
	end,
}
