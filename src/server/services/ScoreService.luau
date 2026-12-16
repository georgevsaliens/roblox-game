--!strict
-- Each player's score. leaderstats "Score" (shown in the player list and the top
-- bar) is their total for the current 3-round match; it goes back to 0 when a new
-- match starts. What they scored in the round being played is kept here too, for
-- the results. Not saved between sessions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Round = require(ReplicatedStorage.Shared.logic.Round)

local ScoreService = {}

local roundPoints: { [Player]: number } = {}

local function addLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local score = Instance.new("IntValue")
	score.Name = "Score"
	score.Value = 0
	score.Parent = leaderstats
	leaderstats.Parent = player
end

local function total(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local value = if leaderstats then leaderstats:FindFirstChild("Score") else nil
	return if value and value:IsA("IntValue") then value else nil
end

function ScoreService.Init()
	Players.PlayerAdded:Connect(addLeaderstats)
	for _, player in Players:GetPlayers() do
		addLeaderstats(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		roundPoints[player] = nil
	end)
end

function ScoreService.Start() end

function ScoreService.add(player: Player, points: number)
	local score = total(player)
	if score then
		score.Value += points
		roundPoints[player] = (roundPoints[player] or 0) + points
	end
end

-- A round is starting: this round's points go back to 0 (match totals stay).
function ScoreService.startRound()
	table.clear(roundPoints)
end

-- A new match is starting: everyone's total goes back to 0.
function ScoreService.resetMatch()
	for _, player in Players:GetPlayers() do
		local score = total(player)
		if score then
			score.Value = 0
		end
	end
end

-- The standings after a round, best match total first, with each player's points
-- from that round.
function ScoreService.finishRound(): { Round.Entry }
	local entries: { Round.Entry } = {}
	for _, player in Players:GetPlayers() do
		local score = total(player)
		if score then
			table.insert(entries, {
				name = player.DisplayName,
				score = score.Value,
				round = roundPoints[player] or 0,
				userId = player.UserId,
			})
		end
	end
	return Round.rank(entries)
end

return ScoreService
