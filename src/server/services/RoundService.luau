--!strict
-- Runs the rounds for the whole server, forever, on a new map each round:
-- Intermission (last round's results, then the next map loads and everyone respawns
-- on it to look around), Countdown (3, 2, 1), Playing (targets up, scores count).
-- Clients read the phase from ReplicatedStorage attributes: RoundPhase (string) and
-- PhaseEndsAt (server time, from Workspace:GetServerTimeNow()).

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
-- map 1, so one broken map cannot stop the rounds. Returns the index loaded.
local function loadMap(index: number): number
	local ok, result = pcall(MapService.load, index)
	if ok then
		TargetService.load(result)
		return index
	end
	warn(`[rounds] map {index} failed to build, loading map 1 instead: {result}`)
	TargetService.load(MapService.load(1))
	return 1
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
		local mapIndex = loadMap(1)
		local first = true
		while true do
			setPhase("Intermission", Round.INTERMISSION_SECONDS)
			if first then
				task.wait(Round.INTERMISSION_SECONDS)
			else
				task.wait(Round.RESULTS_SECONDS)
				mapIndex = loadMap(mapIndex % MapService.count() + 1)
				respawnEveryone()
				task.wait(Round.INTERMISSION_SECONDS - Round.RESULTS_SECONDS)
			end
			first = false
			setPhase("Countdown", Round.COUNTDOWN_SECONDS)
			task.wait(Round.COUNTDOWN_SECONDS)
			ScoreService.resetRound()
			TargetService.setAllActive(true)
			setPhase("Playing", Round.PLAYING_SECONDS)
			task.wait(Round.PLAYING_SECONDS)
			TargetService.setAllActive(false)
			Remotes.RoundOver:FireAllClients(ScoreService.finishRound())
		end
	end)
end

return RoundService
