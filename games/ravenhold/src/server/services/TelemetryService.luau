--!strict
-- Tells the Creator Dashboard how sieges go, so that the owner can see whether
-- real players have more fun: where newcomers drop off (the onboarding
-- funnel), and as custom events the rating players give, how long a siege
-- lasts, how each wave ends, and which boons and oaths matter.
--
-- Roblox's limits: 100 event names, 3 text fields an event, 8,000 different
-- field values in all, and 120 + 20 a player requests a minute. This sends about
-- two a minute for each knight. Nothing is sent from Studio.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boons = require(ReplicatedStorage.Shared.logic.Boons)
local OathsConfig = require(ReplicatedStorage.Shared.config.Oaths)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local RunEvents = require(script.Parent.Parent.RunEvents)
local SaveService = require(script.Parent.SaveService)
local State = require(script.Parent.Parent.State)

-- The first session, in the order it happens. Roblox counts each step once a
-- player and fills in skipped ones.
local FUNNEL = {
	"Joined",
	"First boon picked",
	"First kill",
	"Wave 1 cleared",
	"Wave 3 cleared",
	"First siege ended",
	"Second siege started",
}

type Fields = { [string]: string }
type Visit = {
	steps: { [number]: boolean }, -- funnel steps sent this session
	joinedRunAt: number?, -- os.clock() when this siege began for them
	wave: number, -- the wave they are fighting, 0 in a break
	boons: Boons.Held, -- as last seen, to tell which one was picked
	rateable: Fields?, -- the siege that ended and that they have not rated
}

local TelemetryService = {}

local isStudio = RunService:IsStudio()
local visits: { [Player]: Visit } = {}
local running = false

local function send(log: () -> ())
	if not isStudio then
		pcall(log) -- a lost event must never disturb the siege
	end
end

local function event(player: Player, name: string, value: number, fields: Fields)
	send(function()
		AnalyticsService:LogCustomEvent(player, name, value, fields)
	end)
end

local function fields(first: string, second: string?, third: string?): Fields
	local out: Fields = { [Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = first }
	if second then
		out[Enum.AnalyticsCustomFieldKeys.CustomField02.Name] = second
	end
	if third then
		out[Enum.AnalyticsCustomFieldKeys.CustomField03.Name] = third
	end
	return out
end

local function step(player: Player, number: number)
	local visit = visits[player]
	if visit and not visit.steps[number] then
		visit.steps[number] = true
		send(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, number, FUNNEL[number])
		end)
	end
end

local function knights(): string
	return `Knights - {#Players:GetPlayers()}`
end

local function wave(): number
	local value = State:GetAttribute(StateNames.WAVE)
	return if type(value) == "number" then value else 0
end

local function waveEnded(player: Player, visit: Visit, outcome: string)
	if visit.wave > 0 then
		event(player, "WaveEnded", visit.wave, fields(`Wave - {visit.wave}`, `Outcome - {outcome}`, knights()))
		visit.wave = 0
	end
end

local function siegeEnded(player: Player, visit: Visit, outcome: string): Fields?
	local since = visit.joinedRunAt
	if not since then
		return nil
	end
	waveEnded(player, visit, outcome)
	visit.joinedRunAt = nil
	local about = fields(`Outcome - {outcome}`, `Wave - {wave()}`, knights())
	event(player, "SiegeSeconds", math.floor(os.clock() - since), about)
	return about
end

local function onPlayerAdded(player: Player)
	if visits[player] then
		return
	end
	visits[player] = {
		steps = {},
		joinedRunAt = if running then os.clock() else nil,
		wave = 0,
		boons = {},
		rateable = nil,
	}
	step(player, 1)
end

local function onRunStarted()
	running = true
	for player, visit in visits do
		visit.joinedRunAt = os.clock()
		visit.wave = 0
		visit.boons = {}
		if SaveService.total(player).sieges > 0 then
			step(player, 7)
		end
	end
end

local function onRunEnded(won: boolean, _waves: number)
	running = false
	for player, visit in visits do
		visit.rateable = siegeEnded(player, visit, if won then "Won" else "Lost")
		if visit.rateable then
			step(player, 6)
		end
	end
end

local function onDeed(player: Player, counter: OathsConfig.Counter, _amount: number)
	local visit = visits[player]
	if not visit then
		return
	end
	if counter == "kills" then
		step(player, 3)
	elseif counter == "boons" then
		step(player, 2)
		local text = player:GetAttribute(StateNames.BOONS)
		local held = Boons.decode(if type(text) == "string" then text else "")
		for id, stacks in held do
			if stacks > (visit.boons[id] or 0) then
				event(player, "BoonPicked", stacks, fields(`Boon - {id}`, `Wave - {wave()}`))
			end
		end
		visit.boons = held
	end
end

local function onRating(player: Player, rating: unknown)
	local visit = visits[player]
	local about = visit and visit.rateable
	if not visit or not about or typeof(rating) ~= "number" then
		return
	end
	if not math.isfinite(rating) or rating % 1 ~= 0 or rating < 1 or rating > 5 then
		return
	end
	visit.rateable = nil
	event(player, "SiegeRating", rating, about)
end

-- An oath or feat was fulfilled. RenownService says so.
function TelemetryService.fulfilled(player: Player, goal: OathsConfig.Goal)
	local kind = if table.find(OathsConfig.FEATS, goal) then "Feat" else "Oath"
	event(player, "GoalFulfilled", goal.renown, fields(`Goal - {goal.id}`, `Kind - {kind}`))
end

function TelemetryService.Init()
	RunEvents.runStarted.connect(onRunStarted)
	RunEvents.waveStarted.connect(function(number)
		for _, visit in visits do
			visit.wave = number
		end
	end)
	RunEvents.waveCleared.connect(function(number)
		for player, visit in visits do
			if visit.wave == number then
				waveEnded(player, visit, "Cleared")
				step(player, if number >= 3 then 5 else 4)
			end
		end
	end)
	RunEvents.runEnded.connect(onRunEnded)
	RunEvents.deed.connect(onDeed)
	Remotes.RateRun.OnServerEvent:Connect(onRating)
end

function TelemetryService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local visit = visits[player]
		if visit then
			siegeEnded(player, visit, "Left")
			visits[player] = nil
		end
	end)
end

return TelemetryService
