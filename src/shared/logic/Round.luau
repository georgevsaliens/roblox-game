--!strict
-- Round timing and the end-of-round ranking. RoundService runs the phases in order:
-- Intermission (results of the last round, then the next map loads), Countdown,
-- Playing.
-- Pure: tested in tests/Round.spec.luau.

export type Phase = "Intermission" | "Countdown" | "Playing"
export type Entry = { name: string, score: number, userId: number }

local Round = {}

Round.INTERMISSION_SECONDS = 14
-- Into the intermission, the results stay up this long before the next map loads.
Round.RESULTS_SECONDS = 5
Round.COUNTDOWN_SECONDS = 3
Round.PLAYING_SECONDS = 90

-- "1:05" for 65 seconds. Rounds up, so the clock shows 0:01 until time is really up.
function Round.formatClock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- Entries sorted best first; equal scores keep name order so the list is stable.
function Round.rank(entries: { Entry }): { Entry }
	local sorted = table.clone(entries)
	table.sort(sorted, function(a: Entry, b: Entry)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.name < b.name
	end)
	return sorted
end

return Round
