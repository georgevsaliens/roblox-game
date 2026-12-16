--!strict
-- Runs the rounds for the whole server, forever: Intermission (last round's results,
-- then "get ready"), Countdown (3, 2, 1), Playing (targets up, scores count).
-- Clients read the phase from ReplicatedStorage attributes: RoundPhase (string) and
-- PhaseEndsAt (server time, from Workspace:GetServerTimeNow()).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ScoreService = require(script.Parent.ScoreService)
local TargetService = require(script.Parent.TargetService)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Round = require(ReplicatedStorage.Shared.logic.Round)

local RoundService = {}

local function enterPhase(phase: Round.Phase, seconds: number)
	ReplicatedStorage:SetAttribute("PhaseEndsAt", Workspace:GetServerTimeNow() + seconds)
	ReplicatedStorage:SetAttribute("RoundPhase", phase)
	task.wait(seconds)
end

function RoundService.Init() end

function RoundService.Start()
	task.spawn(function()
		while true do
			enterPhase("Intermission", Round.INTERMISSION_SECONDS)
			enterPhase("Countdown", Round.COUNTDOWN_SECONDS)
			ScoreService.resetRound()
			TargetService.setAllActive(true)
			enterPhase("Playing", Round.PLAYING_SECONDS)
			TargetService.setAllActive(false)
			Remotes.RoundOver:FireAllClients(ScoreService.finishRound())
		end
	end)
end

return RoundService
