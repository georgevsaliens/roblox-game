--!strict
-- Who is playing. Each kind is a handful of explicit numbers, the SAME on every
-- build: a number about something a build does not have (a dodge, Raven's Fury,
-- boons) is simply never read there.
--
-- These are assumptions, not fits. The baseline bot runs could not calibrate
-- them: at skill 0.15, 0.5 and 0.95 the bot reached the same wave with about the
-- same kills and damage (README, Calibration). FROZEN on 2026-12-22, before any
-- result of the new build existed. Do not tune them to make a target pass.

export type Kind = {
	name: string,
	skill: number, -- 0 to 1, for reference; everything below was set from it
	-- Hands
	reaction: number, -- seconds from a cue to a deliberate move (median)
	hitRate: number, -- share of swings with a foe in reach that connect
	swingDelay: number, -- seconds lost between one swing and the next
	uptime: number, -- share of a fight spent fighting, not looking around
	read: number, -- chance that an incoming blow is noticed and answered
	timing: number, -- seconds of spread when timing a dodge
	aim: number, -- chance that an arrow aimed at a foe hits
	-- Head
	targetSense: number, -- chance to go for the most dangerous foe, not the nearest
	heed: number, -- chance to go home when the Princess's alarm sounds
	castleSense: number, -- chance to think of pads and the gate in a break
	spendSense: number, -- chance that a purchase is the best one open, not any one
	spendAgain: number, -- chance to go on shopping after each purchase
	menuSeconds: number, -- per purchase or boon
	boonSense: number, -- chance to take the boon that looks strongest, not any one
	retreatAt: number, -- health share at which they back off (0 = never)
	voteEarly: number, -- chance to press START WAVE when ready
	furyDelay: number, -- seconds Raven's Fury lies ready before it is used
	firstWalk: number, -- extra seconds to find the way out of the castle, first time
}

local Players: { [string]: Kind } = {
	newcomer = {
		name = "newcomer",
		skill = 0.15,
		reaction = 0.5,
		hitRate = 0.75,
		swingDelay = 0.25,
		uptime = 0.65,
		read = 0.12,
		timing = 0.14,
		aim = 0.45,
		targetSense = 0.2,
		heed = 0.5,
		castleSense = 0.3,
		spendSense = 0.3,
		spendAgain = 0.6,
		menuSeconds = 4,
		boonSense = 0.2,
		retreatAt = 0,
		voteEarly = 0.2,
		furyDelay = 8,
		firstWalk = 25,
	},
	average = {
		name = "average",
		skill = 0.5,
		reaction = 0.36,
		hitRate = 0.87,
		swingDelay = 0.12,
		uptime = 0.82,
		read = 0.4,
		timing = 0.1,
		aim = 0.65,
		targetSense = 0.55,
		heed = 0.8,
		castleSense = 0.7,
		spendSense = 0.6,
		spendAgain = 0.85,
		menuSeconds = 2.5,
		boonSense = 0.5,
		retreatAt = 0.2,
		voteEarly = 0.5,
		furyDelay = 3,
		firstWalk = 8,
	},
	expert = {
		name = "expert",
		skill = 0.9,
		reaction = 0.26,
		hitRate = 0.96,
		swingDelay = 0.04,
		uptime = 0.95,
		read = 0.8,
		timing = 0.06,
		aim = 0.85,
		targetSense = 0.9,
		heed = 1,
		castleSense = 1,
		spendSense = 0.9,
		spendAgain = 1,
		menuSeconds = 1.5,
		boonSense = 0.85,
		retreatAt = 0.3,
		voteEarly = 0.9,
		furyDelay = 1,
		firstWalk = 0,
	},
}

return Players
