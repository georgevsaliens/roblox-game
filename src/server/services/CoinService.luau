--!strict
-- Starter demo: spawns a ring of coins around the spawn point. Touching a coin adds
-- Coins.VALUE to the player's "Coins" leaderstat; the coin respawns after a delay.
-- Coin counts are not saved yet (see docs/backlog.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Coins = require(ReplicatedStorage.Shared.logic.Coins)

local COIN_COUNT = 6
local RING_RADIUS = 16
local COIN_HEIGHT = 3

local CoinService = {}

local function addLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = 0
	coins.Parent = leaderstats

	leaderstats.Parent = player
end

local function getCoinStat(player: Player): IntValue?
	local leaderstats = player:FindFirstChild("leaderstats")
	local stat = if leaderstats then leaderstats:FindFirstChild("Coins") else nil
	if stat and stat:IsA("IntValue") then
		return stat
	end
	return nil
end

local function spawnCoin(parent: Instance, position: Vector3)
	-- A cylinder's axis is X, so this is a disc standing on its edge.
	local coin = Instance.new("Part")
	coin.Name = "Coin"
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.4, 3, 3)
	coin.Position = position
	coin:SetAttribute("RestPosition", position) -- clients animate the coin around this point
	coin.Color = Color3.fromRGB(255, 200, 40)
	coin.Material = Enum.Material.Neon
	coin.Anchored = true
	coin.CanCollide = false
	coin.Parent = parent

	local collectedAt: number? = nil
	coin.Touched:Connect(function(hit: BasePart)
		local now = os.clock()
		if not Coins.canCollect(collectedAt, now) then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = if character then Players:GetPlayerFromCharacter(character) else nil
		local stat = if player then getCoinStat(player) else nil
		if not stat then
			return
		end
		-- The player's own client reports this touch, so check here that the character
		-- really is next to the coin (stops pickups from across the map).
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not (root and root:IsA("BasePart") and Coins.inReach((root.Position - coin.Position).Magnitude)) then
			return
		end

		collectedAt = now
		stat.Value += Coins.VALUE
		coin.Transparency = 1
		coin.CanTouch = false
		task.delay(Coins.RESPAWN_SECONDS, function()
			coin.Transparency = 0
			coin.CanTouch = true
		end)
	end)
end

function CoinService.Init()
	Players.PlayerAdded:Connect(addLeaderstats)
	for _, player in Players:GetPlayers() do
		addLeaderstats(player)
	end
end

function CoinService.Start()
	local folder = Instance.new("Folder")
	folder.Name = "Coins"
	folder.Parent = Workspace

	for _, point in Coins.ring(COIN_COUNT, RING_RADIUS) do
		spawnCoin(folder, Vector3.new(point.x, COIN_HEIGHT, point.z))
	end
end

return CoinService
