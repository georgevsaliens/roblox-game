--!strict
-- The boon draft. Every knight drafts one of three boons at the start of a
-- siege and after each cleared wave. Drafts wait until they are used; only a
-- new siege clears them. A knight who joins late gets half of the drafts they
-- missed. What a knight holds becomes their Stats in KnightStats.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.config.Balance)
local Boons = require(ReplicatedStorage.Shared.logic.Boons)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local KnightStats = require(script.Parent.Parent.KnightStats)
local RunEvents = require(script.Parent.Parent.RunEvents)
local SaveService = require(script.Parent.SaveService)

local LATE_SHARE = 0.5 -- of the drafts a knight missed, rounded up
local MIN_INTERVAL = 0.1 -- seconds between picks

type Draft = {
	held: Boons.Held,
	offer: { string }, -- the boons on offer now, empty when none
	pending: number, -- drafts waiting, the one on offer included
	unranked: boolean, -- the offer was drawn before the knight's saved rank was known
}

local BoonService = {}

local drafts: { [Player]: Draft } = {}
local lastPick: { [Player]: number } = {}
local given = 0 -- drafts each knight has had so far this siege

-- Drafts of knights who left, by UserId, for this siege only: rejoining gives
-- the same boons and the same offer back.
local leftWith: { [number]: { draft: Draft, given: number } } = {}

local rng = Random.new()
local function random(): number
	return rng:NextNumber()
end

local function publish(player: Player, draft: Draft)
	player:SetAttribute(StateNames.BOONS, Boons.encode(draft.held))
	player:SetAttribute(StateNames.BOONS_PENDING, draft.pending)
	player:SetAttribute(StateNames.BOON_OFFER, table.concat(draft.offer, ","))
end

-- Draws the next offer if a draft is waiting and none is on the table.
local function deal(player: Player, draft: Draft)
	if draft.pending > 0 and #draft.offer == 0 then
		local rank = player:GetAttribute(StateNames.RANK)
		draft.unranked = not SaveService.isLoaded(player)
		draft.offer = Boons.offer(draft.held, if type(rank) == "number" then rank else 1, random)
		if #draft.offer == 0 then
			draft.pending = 0 -- nothing left to take
		end
	end
	publish(player, draft)
end

local function giveEveryone()
	given += 1
	for player, draft in drafts do
		draft.pending += 1
		deal(player, draft)
	end
end

local function newSiege()
	given = 0
	table.clear(leftWith)
	for player in drafts do
		local draft: Draft = { held = {}, offer = {}, pending = 0, unranked = false }
		drafts[player] = draft
		publish(player, draft)
		KnightStats.set(player, Boons.stats(draft.held))
	end
end

local function onPlayerAdded(player: Player)
	if drafts[player] then
		return
	end
	local before = leftWith[player.UserId]
	local draft: Draft = if before then before.draft else { held = {}, offer = {}, pending = 0, unranked = false }
	local missed = given - (if before then before.given else 0)
	draft.pending += math.ceil(missed * LATE_SHARE)
	drafts[player] = draft
	KnightStats.set(player, Boons.stats(draft.held))
	deal(player, draft)
end

-- For when a knight's saved rank may have arrived: draws the offer on the table
-- again if it was drawn without the boons their rank gives. Any other offer
-- stays as it is, for the knight may be choosing.
function BoonService.redeal(player: Player)
	local draft = drafts[player]
	if draft and draft.unranked and #draft.offer > 0 and SaveService.isLoaded(player) then
		draft.offer = {}
		deal(player, draft)
	end
end

local function pick(player: Player, index: unknown)
	local draft = drafts[player]
	if not draft or typeof(index) ~= "number" or not math.isfinite(index) then
		return
	end
	local id = draft.offer[index]
	local now = os.clock()
	if not id or now - (lastPick[player] or 0) < MIN_INTERVAL then
		return
	end
	lastPick[player] = now
	draft.held[id] = (draft.held[id] or 0) + 1
	draft.pending -= 1
	draft.offer = {}
	KnightStats.set(player, Boons.stats(draft.held))
	deal(player, draft)
	RunEvents.deed.fire(player, "boons", 1)
end

function BoonService.Init()
	RunEvents.runStarted.connect(newSiege)
	RunEvents.prepareStarted.connect(function()
		-- The first break of the siege, whichever wave it starts at.
		if given == 0 then
			giveEveryone()
		end
	end)
	RunEvents.waveCleared.connect(function(wave)
		if wave < Balance.MAX_WAVE then
			giveEveryone()
		end
	end)
	Remotes.PickBoon.OnServerEvent:Connect(pick)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local draft = drafts[player]
		if draft then
			leftWith[player.UserId] = { draft = draft, given = given }
		end
		drafts[player] = nil
		lastPick[player] = nil
	end)
end

function BoonService.Start() end

return BoonService
