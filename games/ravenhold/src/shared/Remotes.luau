--!strict
-- Every remote in Ravenhold. The server creates them when it first requires
-- this module; clients wait for them. Client messages are requests: the server
-- checks every argument.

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

local function unreliable(name: string): UnreliableRemoteEvent
	if isServer then
		local remote = Instance.new("UnreliableRemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name) :: UnreliableRemoteEvent
end

local function func(name: string): RemoteFunction
	if isServer then
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name) :: RemoteFunction
end

export type SummaryPlayer = { name: string, kills: number, level: number }
export type Summary = { won: boolean, wave: number, players: { SummaryPlayer } }

return {
	-- client -> server: (category: "weapon" | "armor" | "troop", id: string) -> (ok: boolean, message: string)
	BuyItem = func("BuyItem"),
	-- client -> server: (aim: Vector3?) shoot the bow or crossbow in hand toward a
	-- world point (the one under the mouse); nil means auto-aim (touch screens)
	Shoot = event("Shoot"),
	-- client -> server: () vote to start the next wave now, during Prepare
	VoteSkip = event("VoteSkip"),
	-- server -> client: (kind: string, text: string), kinds in StateNames.Notify
	Notify = event("Notify"),
	-- server -> one client: (position: Vector3, amount: number, kind: "hit" | "crit" | "kill" | "hurt")
	HitFeedback = unreliable("HitFeedback"),
	-- server -> all: (kind: "arrow" | "bolt" | "ballista", from: Vector3, to: Vector3, duration: number)
	Projectile = unreliable("Projectile"),
	-- server -> all: (kind: string, position: Vector3) one-off effects, e.g. "oil", "gatehit", "gatebreak"
	Effect = event("Effect"),
	-- server -> all: (summary: Summary) at victory or defeat
	Summary = event("Summary"),
}
