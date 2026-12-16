--!strict
-- Receives every shot a client fires. Checks the shooter (cooldown, that the shot
-- starts at their head, range, line of sight), asks TargetService whether the
-- target really was hit, awards points, and shows the tracer to everyone else.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ScoreService = require(script.Parent.ScoreService)
local TargetService = require(script.Parent.TargetService)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Scoring = require(ReplicatedStorage.Shared.logic.Scoring)
local ShotRules = require(ReplicatedStorage.Shared.logic.ShotRules)

-- A wall closer than this many studs short of the hit point blocks the shot.
local BLOCK_SLACK = 1

local ShootingService = {}

local shotBudget: { [Player]: { tokens: number, at: number } } = {}

local function isFiniteVector(v: Vector3): boolean
	return ShotRules.isFinite(v.X) and ShotRules.isFinite(v.Y) and ShotRules.isFinite(v.Z)
end

-- True if map geometry stands between the shooter's head and the hit point.
local function blocked(origin: Vector3, hitPoint: Vector3): boolean
	local exclude: { Instance } = { TargetService.getFolder() }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true
	local offset = hitPoint - origin
	local hit = Workspace:Raycast(origin, offset, params)
	return hit ~= nil and (hit.Position - origin).Magnitude < offset.Magnitude - BLOCK_SLACK
end

local function onShoot(player: Player, origin: unknown, hitPoint: unknown, target: unknown, shotTime: unknown)
	if typeof(origin) ~= "Vector3" or typeof(hitPoint) ~= "Vector3" then
		return
	end
	if not (isFiniteVector(origin) and isFiniteVector(hitPoint)) then
		return
	end
	local now = Workspace:GetServerTimeNow()
	local budget = shotBudget[player]
	local allowed, left = ShotRules.takeShot(budget and budget.tokens, budget and budget.at, now)
	if not allowed then
		return
	end
	shotBudget[player] = { tokens = left, at = now }
	local character = player.Character
	local head = if character then character:FindFirstChild("Head") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not (head and head:IsA("BasePart") and humanoid and humanoid.Health > 0) then
		return
	end
	if not ShotRules.originOk((origin - head.Position).Magnitude) then
		return
	end
	if not ShotRules.inRange((hitPoint - origin).Magnitude) then
		return
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Remotes.ShotFx:FireClient(other, player, origin, hitPoint)
		end
	end

	if typeof(target) ~= "Instance" or not target:IsDescendantOf(TargetService.getFolder()) then
		return
	end
	-- Nothing solid between the head and the claimed muzzle, or between muzzle and hit.
	if blocked(head.Position, origin) or blocked(origin, hitPoint) then
		return
	end
	local claimedTime = if type(shotTime) == "number" then shotTime else now
	local tier, bullseye, hitCount =
		TargetService.tryHit(player, target, hitPoint, ShotRules.judgeTime(claimedTime, now))
	if not tier then
		return
	end
	local points = Scoring.points(tier, bullseye)
	ScoreService.add(player, points)
	Remotes.TargetHit:FireClient(player, points, bullseye, hitPoint, tier, target, hitCount)
end

function ShootingService.Init()
	Remotes.Shoot.OnServerEvent:Connect(onShoot)
	Players.PlayerRemoving:Connect(function(player)
		shotBudget[player] = nil
	end)
end

function ShootingService.Start() end

return ShootingService
