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
export type RunReportLine = { label: string, renown: number }
export type RunReport = {
	renown: number, -- earned this siege, in all
	lines: { RunReportLine }, -- where it came from
	rankBefore: number,
	rankAfter: number,
	into: number, -- into the new rank
	needs: number, -- from the new rank to the next
	title: string,
	unlocked: { string }, -- names of boons the new ranks opened
	nextUnlock: { name: string, rank: number }?,
	bestWave: number,
	newBest: boolean,
	saved: boolean, -- false when it could not be saved
}

return {
	-- client -> server: (category: "weapon" | "armor" | "troop", id: string) -> (ok: boolean, message: string)
	BuyItem = func("BuyItem"),
	-- client -> server: (aim: Vector3?) use the weapon in hand: swing it, or shoot
	-- it toward a world point (the one under the mouse); nil means auto-aim (touch)
	Shoot = event("Shoot"),
	-- client -> server: () vote to start the next wave now, during Prepare
	VoteSkip = event("VoteSkip"),
	-- client -> server: (direction: Vector3) roll that way along the ground
	Dodge = event("Dodge"),
	-- client -> server: () spend full Valour on Raven's Fury
	Fury = event("Fury"),
	-- client -> server: (index: number) take the first, second or third boon on offer
	PickBoon = event("PickBoon"),
	-- client -> server: (rating: number) 1 to 5, how fun the last siege was
	RateRun = event("RateRun"),
	-- server -> client: (kind: string, text: string), kinds in StateNames.Notify
	Notify = event("Notify"),
	-- server -> one client: (position: Vector3, amount: number, kind: "hit" | "crit"
	-- | "finisher" | "burn" | "kill" | "hurt" | "dodged" | "heal")
	HitFeedback = unreliable("HitFeedback"),
	-- server -> all: (kind: "arrow" | "bolt" | "ballista", from: Vector3, to: Vector3, duration: number)
	Projectile = unreliable("Projectile"),
	-- server -> all: (kind: string, position: Vector3) one-off effects, e.g. "oil", "gatehit", "gatebreak"
	Effect = event("Effect"),
	-- server -> all: (position: Vector3, radius: number, seconds: number) a heavy
	-- blow will land on this circle of ground after this long
	Telegraph = event("Telegraph"),
	-- server -> all: (summary: Summary) at victory or defeat
	Summary = event("Summary"),
	-- server -> one client: (report: RunReport, feat: { text: string,
	-- progress: number, amount: number, renown: number }?) what the siege earned them
	-- and the feat they are nearest to, after Summary
	RunReport = event("RunReport"),
}
