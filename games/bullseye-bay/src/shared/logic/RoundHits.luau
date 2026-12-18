--!strict
-- Which targets each player has hit this round. Each player may hit each target
-- once per round; other players can still hit it. TargetService keeps one log for
-- the server, clears it when a round starts and forgets players who leave.
-- Pure: tested in tests/RoundHits.spec.luau.

export type Log = { [number]: { spots: { [number]: true }, count: number } }

local RoundHits = {}

function RoundHits.new(): Log
	return {}
end

-- True if player `userId` has already hit spot `spotId` this round.
function RoundHits.has(log: Log, userId: number, spotId: number): boolean
	local entry = log[userId]
	return entry ~= nil and entry.spots[spotId] == true
end

-- Records a hit. Returns true if it is this player's first hit on that spot this
-- round (it counts), false if they had already hit it (it does not).
function RoundHits.record(log: Log, userId: number, spotId: number): boolean
	local entry = log[userId]
	if not entry then
		entry = { spots = {}, count = 0 }
		log[userId] = entry
	end
	if entry.spots[spotId] then
		return false
	end
	entry.spots[spotId] = true
	entry.count += 1
	return true
end

-- How many different targets the player has hit this round.
function RoundHits.count(log: Log, userId: number): number
	local entry = log[userId]
	return if entry then entry.count else 0
end

-- Forgets one player (they left).
function RoundHits.forget(log: Log, userId: number)
	log[userId] = nil
end

-- Forgets everyone (a new round).
function RoundHits.clear(log: Log)
	table.clear(log)
end

return RoundHits
