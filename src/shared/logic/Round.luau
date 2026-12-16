--!strict
-- Round timing, the 3-round match, and the ranking. RoundService runs the phases
-- in order: Intermission (results of the last round, then the next map loads),
-- Countdown, Playing. A match is ROUNDS_PER_MATCH rounds; points add up across it,
-- and after the last round the final standings stay up longer before a new match.
-- Pure: tested in tests/Round.spec.luau.

export type Phase = "Intermission" | "Countdown" | "Playing"
-- `score` is the match total so far; `round` is what they scored in the round just played.
export type Entry = { name: string, score: number, round: number, userId: number }

local Round = {}

Round.ROUNDS_PER_MATCH = 3
-- Into the intermission, a round's results stay up this long before the next map loads.
Round.RESULTS_SECONDS = 5
Round.FINAL_RESULTS_SECONDS = 15
-- Then everyone looks around the new map for this long before the countdown.
Round.MAP_PREVIEW_SECONDS = 9
Round.COUNTDOWN_SECONDS = 3
Round.PLAYING_SECONDS = 90

-- True for the match's last round.
function Round.isFinal(round: number): boolean
	return round >= Round.ROUNDS_PER_MATCH
end

-- The round after `round`: 1, 2, 3, then 1 again (a new match).
function Round.nextRound(round: number): number
	return round % Round.ROUNDS_PER_MATCH + 1
end

-- How long the results of `round` stay up.
function Round.resultsSeconds(round: number): number
	return if Round.isFinal(round) then Round.FINAL_RESULTS_SECONDS else Round.RESULTS_SECONDS
end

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
