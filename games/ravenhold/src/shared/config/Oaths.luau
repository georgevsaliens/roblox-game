--!strict
-- Goals that carry over between sieges. Oaths are today's three, the same for
-- everyone and drawn by the date; missing a day costs nothing. Feats are for
-- life. Both count the same `counter`s, which logic/Oaths lists.

export type Counter =
	"kills"
	| "finishers"
	| "perfects"
	| "furies"
	| "champions"
	| "bosses"
	| "waves"
	| "revives"
	| "builds"
	| "boons"
	| "earlyStarts"
	| "bestWave" -- the highest wave cleared (a record, not a sum)
	| "bestStreak" -- the longest kill streak (a record)
	| "wins"
	| "flawless" -- waves from 5 on cleared without being hurt
export type Goal = {
	id: string,
	text: string,
	counter: Counter,
	amount: number,
	renown: number,
}

local Oaths = {}

Oaths.PER_DAY = 3

-- Each day draws one from each list: something easy, something about fighting
-- well, something bigger.
Oaths.DAILY = {
	{
		{ id = "d_kills", text = "Slay 60 invaders", counter = "kills", amount = 60, renown = 40 },
		{ id = "d_waves", text = "Clear 8 waves", counter = "waves", amount = 8, renown = 40 },
		{ id = "d_boons", text = "Take 6 boons", counter = "boons", amount = 6, renown = 40 },
		{ id = "d_builds", text = "Build or upgrade 5 defences", counter = "builds", amount = 5, renown = 40 },
		{ id = "d_early", text = "Start 4 waves early", counter = "earlyStarts", amount = 4, renown = 40 },
	},
	{
		{ id = "d_finish", text = "Land 40 finishers", counter = "finishers", amount = 40, renown = 55 },
		{ id = "d_perfect", text = "Make 8 perfect dodges", counter = "perfects", amount = 8, renown = 55 },
		{ id = "d_fury", text = "Unleash Raven's Fury 6 times", counter = "furies", amount = 6, renown = 55 },
		{ id = "d_streak", text = "Reach a streak of 15", counter = "bestStreak", amount = 15, renown = 55 },
	},
	{
		{ id = "d_champ", text = "Fell 6 champions", counter = "champions", amount = 6, renown = 80 },
		{ id = "d_boss", text = "Defeat a boss", counter = "bosses", amount = 1, renown = 80 },
		{ id = "d_wave8", text = "Clear wave 8 in one siege", counter = "bestWave", amount = 8, renown = 80 },
		{
			id = "d_flawless",
			text = "Clear 2 waves unhurt, from wave 5 on",
			counter = "flawless",
			amount = 2,
			renown = 80,
		},
	},
} :: { { Goal } }

Oaths.FEATS = {
	{ id = "f_wave5", text = "Clear wave 5", counter = "bestWave", amount = 5, renown = 60 },
	{ id = "f_wave10", text = "Clear wave 10", counter = "bestWave", amount = 10, renown = 150 },
	{ id = "f_wave15", text = "Clear wave 15", counter = "bestWave", amount = 15, renown = 250 },
	{ id = "f_win", text = "Save Ravenhold", counter = "wins", amount = 1, renown = 500 },
	{ id = "f_win5", text = "Save Ravenhold 5 times", counter = "wins", amount = 5, renown = 900 },
	{ id = "f_kills500", text = "Slay 500 invaders", counter = "kills", amount = 500, renown = 200 },
	{ id = "f_kills5000", text = "Slay 5,000 invaders", counter = "kills", amount = 5000, renown = 900 },
	{ id = "f_perfect50", text = "Make 50 perfect dodges", counter = "perfects", amount = 50, renown = 250 },
	{ id = "f_streak30", text = "Reach a streak of 30", counter = "bestStreak", amount = 30, renown = 300 },
	{ id = "f_champ50", text = "Fell 50 champions", counter = "champions", amount = 50, renown = 350 },
	{ id = "f_revive10", text = "Raise 10 fallen knights", counter = "revives", amount = 10, renown = 250 },
	{ id = "f_flawless10", text = "Clear 10 waves unhurt", counter = "flawless", amount = 10, renown = 350 },
} :: { Goal }

return Oaths
