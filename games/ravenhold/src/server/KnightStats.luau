--!strict
-- Each knight's current Stats (logic/Stats): what their boons add up to, plus
-- bonuses that come and go (an omen's blessing, a rally from Raven's Fury).
-- BoonService sets them; everything that deals or takes damage reads them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.Shared.config.Combat)
local Stats = require(ReplicatedStorage.Shared.logic.Stats)

local KnightStats = {}

local current: { [Player]: Stats.Stats } = {}
local ralliedUntil: { [Player]: number } = {}
local changed: { (player: Player) -> () } = {}
local neutral = Stats.neutral()

-- This wave's omen: multiplies every knight's damage and Valour.
KnightStats.waveDamage = 1
KnightStats.waveValour = 1

function KnightStats.get(player: Player?): Stats.Stats
	return if player then current[player] or neutral else neutral
end

function KnightStats.set(player: Player, stats: Stats.Stats)
	current[player] = stats
	for _, callback in changed do
		callback(player)
	end
end

-- Calls `callback` whenever a knight's stats are set.
function KnightStats.onChanged(callback: (player: Player) -> ())
	table.insert(changed, callback)
end

function KnightStats.rally(player: Player, seconds: number)
	ralliedUntil[player] = os.clock() + seconds
end

function KnightStats.isRallied(player: Player?): boolean
	return player ~= nil and (ralliedUntil[player] or 0) > os.clock()
end

local function rallyMult(player: Player?): number
	return if KnightStats.isRallied(player) then 1 + CombatConfig.FURY_RALLY_DAMAGE else 1
end

-- Everything that multiplies a knight's own blows, apart from what depends on the blow.
function KnightStats.damageMult(player: Player?): number
	return KnightStats.get(player).damage * KnightStats.waveDamage * rallyMult(player)
end

-- The same for the soldiers a knight hired.
function KnightStats.troopDamageMult(owner: Player?): number
	return KnightStats.get(owner).troopDamage * rallyMult(owner)
end

Players.PlayerRemoving:Connect(function(player)
	current[player] = nil
	ralliedUntil[player] = nil
end)

return KnightStats
