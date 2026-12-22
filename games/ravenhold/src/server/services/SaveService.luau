--!strict
-- Keeps what a knight has earned between sieges in a data store: one key each,
-- User_<UserId>, with nothing personal in it (logic/Saves says what).
--
-- Two servers can hold the same knight for a moment, when they leave one and
-- join another. Instead of a lock, which can strand a knight when a server
-- dies, a server only ever adds: UpdateAsync merges what the knight gained here
-- into whatever is stored by then. That also makes a failed load harmless: the
-- knight plays on from nothing, and the next save that gets through adds to the
-- real data and brings it back. Data this version cannot read is left alone.
--
-- In Studio nothing is read or written; progress lasts until play stops.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Oaths = require(ReplicatedStorage.Shared.logic.Oaths)
local OathsConfig = require(ReplicatedStorage.Shared.config.Oaths)
local Saves = require(ReplicatedStorage.Shared.logic.Saves)

local STORE = "Knights"
local AUTOSAVE_SECONDS = 120
local RELOAD_SECONDS = 30 -- until the next try when a knight could not be loaded
local RETRY_WAITS = { 1, 2, 4 }
local CLOSE_SECONDS = 25 -- Roblox gives a closing server 30

-- Sent but not known to have arrived. It is sent again unchanged, under the same
-- id, because a write that reports failure may still have gone through.
type Sending = { id: string, gains: Saves.Save }
type Session = {
	key: string,
	userId: number,
	total: Saves.Save, -- what the knight has, saved or not
	gains: Saves.Save, -- the part not yet sent
	hasGains: boolean,
	sending: Sending?,
	loaded: boolean,
	failed: boolean, -- the last request did not get through
	refused: boolean, -- the stored data is not ours to write over
	busy: boolean,
	closing: boolean,
}

local SaveService = {}

-- Runs before a leaving knight's last save. RenownService pays them here.
SaveService.onLeave = nil :: ((player: Player) -> ())?
-- A knight's saved progress arrived or was merged; RenownService shows it.
SaveService.onChanged = nil :: ((player: Player) -> ())?

local isStudio = RunService:IsStudio()
local serverId = HttpService:GenerateGUID(false)
local store: DataStore? = nil
local sessions: { [Player]: Session } = {}
local saveCount = 0

local function today(): number
	return Oaths.day(os.time())
end

-- Runs a data store request, trying again after a few seconds if it fails.
local function attempt(request: () -> ()): boolean
	for try = 1, #RETRY_WAITS + 1 do
		local ok, err = pcall(request)
		if ok then
			return true
		end
		if try > #RETRY_WAITS then
			warn(`[SaveService] a data store request failed: {err}`)
		else
			task.wait(RETRY_WAITS[try])
		end
	end
	return false
end

-- Saves what is unsent, or loads if there is nothing to send. Yields.
local function sync(player: Player, session: Session)
	local knights = store
	while session.busy do
		task.wait(0.1)
	end
	if not knights or session.refused then
		return
	end
	if not session.sending and session.hasGains then
		saveCount += 1
		session.sending = { id = `{serverId}:{saveCount}`, gains = session.gains }
		session.gains = Saves.empty(session.gains.day)
		session.hasGains = false
	end
	local sending: Sending? = session.sending
	if not sending and session.loaded then
		return
	end

	session.busy = true
	local stored: Saves.Save? = nil
	local ok = attempt(function()
		if sending then
			local id, gains = sending.id, sending.gains
			knights:UpdateAsync(session.key, function(raw: unknown): (any, { number }?)
				local current = Saves.read(raw, today())
				stored = if current then Saves.commit(current, gains, id) else nil
				if not stored then
					return nil -- cancels the write
				end
				return stored, { session.userId }
			end)
		else
			stored = Saves.read(knights:GetAsync(session.key), today())
		end
	end)
	session.busy = false
	session.failed = not ok
	if not ok then
		return
	end
	local current = stored
	if not current then
		session.refused = true
		warn("[SaveService] a knight's saved data has an unknown format; left as it is")
		return
	end
	session.sending = nil
	session.loaded = true
	session.total = Saves.merge(current, session.gains)
	Saves.startDay(session.total, session.gains, today())
	if SaveService.onChanged and player.Parent == Players then
		SaveService.onChanged(player)
	end
end

local function open(player: Player): Session?
	local existing = sessions[player]
	if existing or player.Parent ~= Players then
		return existing
	end
	local day = today()
	local session: Session = {
		key = `User_{player.UserId}`,
		userId = player.UserId,
		total = Saves.empty(day),
		gains = Saves.empty(day),
		hasGains = false,
		sending = nil,
		loaded = isStudio,
		failed = false,
		refused = false,
		busy = false,
		closing = false,
	}
	sessions[player] = session
	task.spawn(function()
		sync(player, session)
		while store and not session.refused do
			task.wait(if session.loaded then AUTOSAVE_SECONDS else RELOAD_SECONDS)
			if session.closing then
				return
			end
			sync(player, session)
		end
	end)
	return session
end

local function close(player: Player)
	local session = sessions[player]
	if session and session.closing then
		return
	end
	if SaveService.onLeave then
		SaveService.onLeave(player)
	end
	if not session then
		return
	end
	session.closing = true
	-- A second round when an earlier save was still on its way.
	for _ = 1, 2 do
		if session.sending or session.hasGains then
			sync(player, session)
		end
	end
	-- After whoever else is told that they left, so that no one opens it again.
	task.defer(function()
		sessions[player] = nil
	end)
end

-- Everything the knight has, saved or not. Read only.
function SaveService.total(player: Player): Saves.Save
	local session = open(player)
	return if session then session.total else Saves.empty(today())
end

-- Whether that is the whole of it: false until the saved part has loaded.
function SaveService.isLoaded(player: Player): boolean
	local session = open(player)
	return session ~= nil and session.loaded
end

-- Whether what the knight earns now is being saved.
function SaveService.isSaving(player: Player): boolean
	local session = open(player)
	return store ~= nil and session ~= nil and session.loaded and not session.failed and not session.refused
end

-- Counts a deed. Returns the oaths and feats it fulfilled, already paid.
function SaveService.record(player: Player, counter: OathsConfig.Counter, amount: number): { OathsConfig.Goal }
	local session = open(player)
	if not session then
		return {}
	end
	session.hasGains = true
	return Saves.record(session.total, session.gains, today(), counter, amount)
end

-- Adds one siege and the Renown it paid.
function SaveService.addSiege(player: Player, renown: number)
	local session = open(player)
	if not session then
		return
	end
	session.hasGains = true
	for _, save in { session.total, session.gains } do
		save.sieges += 1
		save.renown += renown
	end
end

-- Moves on to today's oaths if the day has turned.
function SaveService.startDay(player: Player)
	local session = open(player)
	if session then
		Saves.startDay(session.total, session.gains, today())
	end
end

-- Saves soon, without waiting for the autosave.
function SaveService.saveNow(player: Player)
	local session = open(player)
	if session then
		task.spawn(sync, player, session)
	end
end

function SaveService.Init()
	if isStudio then
		print("[SaveService] Studio: Renown lasts until play stops")
	else
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(STORE)
		end)
		if ok then
			store = result
		else
			warn(`[SaveService] nothing will be saved: {result}`)
		end
	end
end

function SaveService.Start()
	Players.PlayerAdded:Connect(function(player)
		open(player)
	end)
	for _, player in Players:GetPlayers() do
		open(player)
	end
	Players.PlayerRemoving:Connect(close)
	game:BindToClose(function()
		for player in table.clone(sessions) do
			task.spawn(close, player)
		end
		local deadline = os.clock() + CLOSE_SECONDS
		while next(sessions) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return SaveService
