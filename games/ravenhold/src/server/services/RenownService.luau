--!strict
-- What a siege is worth once it is over. Counts each knight's deeds
-- (RunEvents), fulfils their oaths and feats, and pays Renown when the siege
-- ends, won or lost, or when they leave. Shows it all as attributes on the
-- Player and on Roblox's player list, and sends each knight their RunReport.
-- The rules are in logic/Renown and logic/Oaths; SaveService keeps the result.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Oaths = require(ReplicatedStorage.Shared.logic.Oaths)
local OathsConfig = require(ReplicatedStorage.Shared.config.Oaths)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Renown = require(ReplicatedStorage.Shared.logic.Renown)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local BoonService = require(script.Parent.BoonService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RunEvents = require(script.Parent.Parent.RunEvents)
local SaveService = require(script.Parent.SaveService)
local TelemetryService = require(script.Parent.TelemetryService)

local FLAWLESS_FROM_WAVE = 5

-- One knight's siege so far.
type Tally = {
	kills: number,
	champions: number,
	bosses: number,
	revives: number,
	waves: number, -- cleared with them there from its start
	newBest: boolean,
	fighting: number, -- the wave they were there for the start of, 0 if none
	hurt: boolean, -- during that wave
	goals: { OathsConfig.Goal }, -- oaths and feats fulfilled
}

local RenownService = {}

local running = false
local tallies: { [Player]: Tally } = {}
local friends: { [Player]: { [number]: boolean } } = {} -- by the other's UserId
local boards: { [Player]: { rank: IntValue, bestWave: IntValue } } = {}
-- By UserId: knights who had their rank's starting gold this siege. Rejoining
-- does not give it again.
local hadPurse: { [number]: boolean } = {}

local function newTally(): Tally
	return {
		kills = 0,
		champions = 0,
		bosses = 0,
		revives = 0,
		waves = 0,
		newBest = false,
		fighting = 0,
		hurt = false,
		goals = {},
	}
end

local function rankOf(player: Player): number
	return (Renown.progress(SaveService.total(player).renown))
end

-- Shows a knight's saved progress to everyone.
local function publish(player: Player)
	local total = SaveService.total(player)
	local rank, into, needs = Renown.progress(total.renown)
	local bestWave = total.counts.bestWave or 0
	player:SetAttribute(StateNames.RENOWN, total.renown)
	player:SetAttribute(StateNames.RANK, rank)
	player:SetAttribute(StateNames.RANK_INTO, into)
	player:SetAttribute(StateNames.RANK_NEEDS, needs)
	player:SetAttribute(StateNames.BEST_WAVE, bestWave)
	player:SetAttribute(StateNames.OATHS, Oaths.encode(Oaths.today(total.day), total.oathCounts))
	local board = boards[player]
	if board then
		board.rank.Value = rank
		board.bestWave.Value = bestWave
	end
end

local function count(player: Player, counter: OathsConfig.Counter, amount: number)
	for _, goal in SaveService.record(player, counter, amount) do
		if not SaveService.isLoaded(player) then
			continue -- they may have had it long ago
		end
		local tally = tallies[player]
		if tally then
			table.insert(tally.goals, goal)
		end
		Remotes.Notify:FireClient(player, StateNames.Notify.OATH, `{goal.text}|{goal.renown}`)
		TelemetryService.fulfilled(player, goal)
	end
	publish(player)
end

local function friendsHere(player: Player): number
	local known = friends[player]
	local n = 0
	for _, other in Players:GetPlayers() do
		if known and known[other.UserId] then
			n += 1
		end
	end
	return n
end

-- Pays a knight for the siege so far.
local function pay(player: Player, tally: Tally, won: boolean): { total: number, lines: { Renown.Line } }
	local earned = Renown.forRun({
		won = won,
		waves = tally.waves,
		kills = tally.kills,
		champions = tally.champions,
		bosses = tally.bosses,
		revives = tally.revives,
		friends = friendsHere(player),
	})
	SaveService.addSiege(player, earned.total)
	return earned
end

local function nearestFeat(player: Player): { text: string, progress: number, amount: number, renown: number }?
	local total = SaveService.total(player)
	local goal = Oaths.nearest(OathsConfig.FEATS, total.counts, total.feats)
	return if goal
		then {
			text = goal.text,
			progress = Oaths.progress(goal, total.counts),
			amount = goal.amount,
			renown = goal.renown,
		}
		else nil
end

-- Whether reaching `wave` is a knight's own doing: they cleared half the way
-- there. Joining a strong siege near its end pays its victory Renown, but counts
-- as neither a best wave nor a win.
local function stoodFor(tally: Tally, wave: number): boolean
	return tally.waves * 2 >= wave
end

local function finish(player: Player, tally: Tally, victory: boolean, waves: number)
	-- Arriving after the last wave began is no victory of theirs.
	local won = victory and tally.waves > 0
	if won and stoodFor(tally, waves) then
		count(player, "wins", 1)
	end
	local earned = pay(player, tally, won)
	for _, goal in tally.goals do
		table.insert(earned.lines, { label = goal.text, renown = goal.renown })
		earned.total += goal.renown
	end
	publish(player)

	local total = SaveService.total(player)
	local rank, into, needs = Renown.progress(total.renown)
	local rankBefore = Renown.progress(total.renown - earned.total)
	local report: Remotes.RunReport = {
		renown = earned.total,
		lines = earned.lines,
		rankBefore = rankBefore,
		rankAfter = rank,
		into = into,
		needs = needs,
		title = Renown.title(rank),
		unlocked = Renown.unlocks(rankBefore, rank),
		nextUnlock = Renown.nextUnlock(rank),
		-- 0 when their saved best could not be read: better silent than wrong.
		bestWave = if SaveService.isLoaded(player) then total.counts.bestWave or 0 else 0,
		newBest = tally.newBest,
		saved = SaveService.isSaving(player),
	}
	-- With it, the feat they are closest to, for the end screen.
	Remotes.RunReport:FireClient(player, report, nearestFeat(player))
	SaveService.saveNow(player)
end

local function onRunStarted()
	running = true
	table.clear(tallies)
	for _, player in Players:GetPlayers() do
		tallies[player] = newTally()
		SaveService.startDay(player)
		publish(player)
	end
end

local function onWaveCleared(wave: number)
	for player, tally in tallies do
		if tally.fighting ~= wave then
			continue
		end
		tally.fighting = 0
		tally.waves += 1
		count(player, "waves", 1)
		if stoodFor(tally, wave) then
			if SaveService.isLoaded(player) and wave > (SaveService.total(player).counts.bestWave or 0) then
				tally.newBest = true
			end
			count(player, "bestWave", wave)
		end
		if wave >= FLAWLESS_FROM_WAVE and not tally.hurt then
			count(player, "flawless", 1)
		end
	end
end

local function onRunEnded(won: boolean, waves: number)
	running = false
	for player, tally in tallies do
		finish(player, tally, won, waves)
	end
	table.clear(tallies)
	table.clear(hadPurse)
end

local function onDeed(player: Player, counter: OathsConfig.Counter, amount: number)
	local tally = tallies[player]
	if tally then
		if counter == "kills" then
			tally.kills += amount
		elseif counter == "champions" then
			tally.champions += amount
		elseif counter == "bosses" then
			tally.bosses += amount
		elseif counter == "revives" then
			tally.revives += amount
		end
	end
	count(player, counter, amount)
end

-- Leaving in the middle of a siege pays for what was done.
local function onLeave(player: Player)
	local tally = tallies[player]
	if tally and (tally.waves > 0 or tally.kills > 0) then
		pay(player, tally, false)
	end
	tallies[player] = nil
	friends[player] = nil
	boards[player] = nil
end

-- PlayerDataService asks at the start of a siege and when a knight joins.
local function startingBonus(player: Player): number
	if not SaveService.isLoaded(player) then
		return 0 -- onChanged gives it once their rank is known
	end
	hadPurse[player.UserId] = true
	return Renown.startingGold(rankOf(player))
end

local function onChanged(player: Player)
	publish(player)
	BoonService.redeal(player)
	if running and not hadPurse[player.UserId] then
		PlayerDataService.addGold(player, startingBonus(player))
	end
end

local function findFriends(player: Player)
	for _, other in Players:GetPlayers() do
		if other == player then
			continue
		end
		task.spawn(function()
			local ok, areFriends = pcall(function()
				return player:IsFriendsWithAsync(other.UserId)
			end)
			local mine, theirs = friends[player], friends[other]
			if ok and areFriends and mine and theirs then
				mine[other.UserId] = true
				theirs[player.UserId] = true
			end
		end)
	end
end

local function stat(parent: Instance, name: string): IntValue
	local value = Instance.new("IntValue")
	value.Name = name
	value.Parent = parent
	return value
end

local function onPlayerAdded(player: Player)
	if boards[player] then
		return
	end
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	boards[player] = { rank = stat(leaderstats, "Rank"), bestWave = stat(leaderstats, "Best wave") }
	friends[player] = {}
	if running then
		tallies[player] = newTally()
	end
	publish(player)
	leaderstats.Parent = player
	findFriends(player)
end

function RenownService.Init()
	PlayerDataService.startingBonus = startingBonus
	SaveService.onChanged = onChanged
	SaveService.onLeave = onLeave
	RunEvents.runStarted.connect(onRunStarted)
	RunEvents.waveStarted.connect(function(wave)
		for _, tally in tallies do
			tally.fighting = wave
			tally.hurt = false
		end
	end)
	RunEvents.waveCleared.connect(onWaveCleared)
	RunEvents.runEnded.connect(onRunEnded)
	RunEvents.knightHurt.connect(function(player, _amount)
		local tally = tallies[player]
		if tally then
			tally.hurt = true
		end
	end)
	RunEvents.deed.connect(onDeed)
end

function RenownService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return RenownService
