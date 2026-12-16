--!strict
-- Runs the game for the whole server, forever, as 3-round matches with one map per
-- round: Intermission (last round's results, then the next map loads and everyone
-- respawns on it to look around), Countdown (3, 2, 1), Playing (targets up, scores
-- count). Points add up across a match; after round 3 the final standings stay up
-- longer, then a new match starts on map 1 with everyone back to 0.
-- Clients read ReplicatedStorage attributes: RoundPhase (string), PhaseEndsAt (server
-- time, from Workspace:GetServerTimeNow()) and RoundNumber (the round being played,
-- or the next one during an intermission).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MapService = require(script.Parent.MapService)
local ScoreService = require(script.Parent.ScoreService)
local TargetService = require(script.Parent.TargetService)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Round = require(ReplicatedStorage.Shared.logic.Round)

local RoundService = {}

local function setPhase(phase: Round.Phase, seconds: number)
	ReplicatedStorage:SetAttribute("PhaseEndsAt", Workspace:GetServerTimeNow() + seconds)
	ReplicatedStorage:SetAttribute("RoundPhase", phase)
end

-- Builds map `index` and its targets. If that map's code errors, falls back to
-- map 1, so one broken map cannot stop the rounds.
local function loadMap(index: number)
	local ok, result = pcall(MapService.load, index)
	if ok then
		TargetService.load(result)
		return
	end
	warn(`[rounds] map {index} failed to build, loading map 1 instead: {result}`)
	TargetService.load(MapService.load(1))
end

-- Everyone gets a fresh character on one of the new map's spawn pads.
local function respawnEveryone()
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			if player.Parent then
				pcall(player.LoadCharacterAsync, player) -- fails only if they just left
			end
		end)
	end
end

function RoundService.Init() end

function RoundService.Start()
	task.spawn(function()
		local round = 1
		loadMap(1)
		ReplicatedStorage:SetAttribute("RoundNumber", round)
		setPhase("Intermission", Round.RESULTS_SECONDS + Round.MAP_PREVIEW_SECONDS)
		task.wait(Round.RESULTS_SECONDS + Round.MAP_PREVIEW_SECONDS)
		while true do
			setPhase("Countdown", Round.COUNTDOWN_SECONDS)
			task.wait(Round.COUNTDOWN_SECONDS)
			ScoreService.startRound()
			TargetService.setAllActive(true)
			setPhase("Playing", Round.PLAYING_SECONDS)
			task.wait(Round.PLAYING_SECONDS)
			TargetService.setAllActive(false)

			local resultsSeconds = Round.resultsSeconds(round)
			Remotes.RoundOver:FireAllClients(ScoreService.finishRound(), round)
			round = Round.nextRound(round)
			ReplicatedStorage:SetAttribute("RoundNumber", round)
			setPhase("Intermission", resultsSeconds + Round.MAP_PREVIEW_SECONDS)
			task.wait(resultsSeconds)
			if round == 1 then
				ScoreService.resetMatch()
			end
			loadMap((round - 1) % MapService.count() + 1)
			respawnEveryone()
			task.wait(Round.MAP_PREVIEW_SECONDS)
		end
	end)
end

return RoundService
