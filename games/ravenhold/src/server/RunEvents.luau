--!strict
-- What happens in a siege, for services that only want to know: BoonService
-- offers boons when a wave is cleared, RenownService counts deeds and pays at
-- the end. Whoever makes something happen fires it; nobody needs to require
-- each other. Connect in Init. Callbacks run at once and must not yield.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Oaths = require(ReplicatedStorage.Shared.config.Oaths)

export type Signal<T...> = {
	connect: (callback: (T...) -> ()) -> (),
	fire: (T...) -> (),
}

local function signal<T...>(name: string): Signal<T...>
	local callbacks: { (T...) -> () } = {}
	return {
		connect = function(callback: (T...) -> ())
			table.insert(callbacks, callback)
		end,
		fire = function(...: T...)
			for _, callback in callbacks do
				local ok, err = pcall(callback, ...)
				if not ok then
					warn(`[RunEvents] {name}: {err}`)
				end
			end
		end,
	}
end

return {
	-- A fresh siege: everyone starts over.
	runStarted = signal("runStarted") :: Signal<()>,
	-- (wave) the break before a wave begins
	prepareStarted = signal("prepareStarted") :: Signal<number>,
	-- (wave)
	waveStarted = signal("waveStarted") :: Signal<number>,
	-- (wave)
	waveCleared = signal("waveCleared") :: Signal<number>,
	-- (won, waves cleared)
	runEnded = signal("runEnded") :: Signal<boolean, number>,
	-- (player, amount) a knight lost health to an invader
	knightHurt = signal("knightHurt") :: Signal<Player, number>,
	-- (player, counter, amount) a deed that oaths, feats and Renown count. For the
	-- records (bestWave, bestStreak) the amount is the new value, not an increase.
	deed = signal("deed") :: Signal<Player, Oaths.Counter, number>,
}
