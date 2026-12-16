--!strict
-- Each player's score: "Score" for the current round and "Best" for their best
-- round this session, both shown in the player list (leaderstats). Not saved
-- between sessions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Round = require(ReplicatedStorage.Shared.logic.Round)

local ScoreService = {}

local function addLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in { "Score", "Best" } do
		local stat = Instance.new("IntValue")
		stat.Name = name
		stat.Value = 0
		stat.Parent = leaderstats
	end
	leaderstats.Parent = player
end

local function stat(player: Player, name: string): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local value = if leaderstats then leaderstats:FindFirstChild(name) else nil
	return if value and value:IsA("IntValue") then value else nil
end

function ScoreService.Init()
	Players.PlayerAdded:Connect(addLeaderstats)
	for _, player in Players:GetPlayers() do
		addLeaderstats(player)
	end
end

function ScoreService.Start() end

function ScoreService.add(player: Player, points: number)
	local score = stat(player, "Score")
	if score then
		score.Value += points
	end
end

-- Everyone back to 0 for a new round.
function ScoreService.resetRound()
	for _, player in Players:GetPlayers() do
		local score = stat(player, "Score")
		if score then
			score.Value = 0
		end
	end
end

-- Updates each player's Best and returns this round's ranking, best first.
function ScoreService.finishRound(): { Round.Entry }
	local entries: { Round.Entry } = {}
	for _, player in Players:GetPlayers() do
		local score, best = stat(player, "Score"), stat(player, "Best")
		if score and best then
			best.Value = math.max(best.Value, score.Value)
			table.insert(entries, { name = player.DisplayName, score = score.Value, userId = player.UserId })
		end
	end
	return Round.rank(entries)
end

return ScoreService
