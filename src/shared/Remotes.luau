--!strict
-- Every RemoteEvent in the game, declared once. The server creates them when this
-- module is first required; clients wait for them to replicate.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"
local isServer = RunService:IsServer()

local folder: Instance
if isServer then
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
end

local function event(name: string): RemoteEvent
	if isServer then
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name) :: RemoteEvent
end

return {
	-- Client -> server, a shot: (origin: Vector3, hitPoint: Vector3, target: Model?, shotTime: number).
	-- `target` is the target the client's ray hit, if any; the server checks everything.
	Shoot = event("Shoot"),
	-- Server -> every other client, so they see the tracer: (shooter: Player, origin: Vector3, hitPoint: Vector3).
	ShotFx = event("ShotFx"),
	-- Server -> the shooter, a confirmed hit: (points: number, bullseye: boolean, position: Vector3,
	-- tier: string, target: Model, hitCount: number). The target stays down on the shooter's
	-- screen for the rest of the round; hitCount is how many different targets they have hit.
	TargetHit = event("TargetHit"),
	-- Server -> everyone at the end of a round: (standings: { Round.Entry }, round: number).
	-- Standings are by match total, best first; `round` is the round just played (1-3).
	RoundOver = event("RoundOver"),
}
