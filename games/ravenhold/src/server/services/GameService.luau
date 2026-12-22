--!strict
-- The siege itself: Intermission, then for each of the 20 waves a Prepare
-- break (build, hire, buy; knights can vote to start early) and the Wave,
-- until the last wave is cleared (Victory) or the princess falls (Defeat).
-- Then the end screen, and a fresh siege. The sun sinks as the waves go on.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Balance = require(ReplicatedStorage.Shared.config.Balance)
local Enemies = require(ReplicatedStorage.Shared.config.Enemies)
local Omens = require(ReplicatedStorage.Shared.logic.Omens)
local Progression = require(ReplicatedStorage.Shared.logic.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Waves = require(ReplicatedStorage.Shared.logic.Waves)
local DefenseService = require(script.Parent.DefenseService)
local EnemyService = require(script.Parent.EnemyService)
local GateService = require(script.Parent.GateService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PrincessService = require(script.Parent.PrincessService)
local TroopService = require(script.Parent.TroopService)
local KnightStats = require(script.Parent.Parent.KnightStats)
local RunEvents = require(script.Parent.Parent.RunEvents)
local State = require(script.Parent.Parent.State)

local Phases = StateNames.Phases
local PRINCESS_HEAL_BETWEEN_WAVES = 0.3
local GATE_MEND_BETWEEN_WAVES = 0.3
local CLEARED_PAUSE = 2
local FIRST_CLOCK = 15.2 -- mid-afternoon at wave 1
local LAST_CLOCK = 18.3 -- the sun setting at wave 20
local CLOCK_TWEEN_SECONDS = 8

-- A warning the first time each new kind of invader comes.
local NEW_FOE_TIPS: { [string]: string } = {
	footman = "Footmen carry shields: strike hard and often!",
	archer = "Enemy archers! They can shoot knights on the walls.",
	spearman = "Spearmen strike from farther away. Get in close!",
	ram = "A BATTERING RAM! Destroy it before it smashes the gate!",
	berserker = "Berserkers! Fast and furious. Stand together!",
	black_knight = "Black Knights! Heavy armour: maces and hammers crush it.",
	ladder = "Ladder squads will climb the side walls this wave!",
}

local GameService = {}

local votes: { [Player]: boolean } = {}
local skipRequested = false
local defeated = false
local omens: { [number]: string } = {} -- this siege's, wave -> omen id

local function random(): number
	return math.random()
end

local function setPhase(phase: string, seconds: number)
	State:SetAttribute(StateNames.PHASE, phase)
	State:SetAttribute(StateNames.PHASE_ENDS_AT, if seconds > 0 then workspace:GetServerTimeNow() + seconds else 0)
end

local function updateKnights()
	local knights = #Players:GetPlayers()
	local count, health = Waves.playerMultipliers(math.max(1, knights))
	State:SetAttribute(StateNames.KNIGHTS, knights)
	State:SetAttribute(StateNames.HORDE_SIZE, count)
	State:SetAttribute(StateNames.HORDE_TOUGHNESS, health)
end

local function countVotes()
	local n = 0
	for player in votes do
		if player.Parent == Players then
			n += 1
		end
	end
	State:SetAttribute(StateNames.SKIP_VOTES, n)
	local knights = #Players:GetPlayers()
	if knights > 0 and n >= knights then
		skipRequested = true
	end
end

local function clearVotes()
	table.clear(votes)
	skipRequested = false
	State:SetAttribute(StateNames.SKIP_VOTES, 0)
end

-- Waits out a phase, ending early on a skip vote if allowed, or if the
-- princess falls during a Prepare break. Returns the seconds given up by voting.
local function waitPhase(phase: string, seconds: number, canSkip: boolean): number
	clearVotes()
	local saved = 0
	setPhase(phase, seconds)
	local endsAt = os.clock() + seconds
	while os.clock() < endsAt do
		if phase == Phases.PREPARE and defeated then
			break
		end
		if canSkip and skipRequested then
			saved = math.max(0, endsAt - os.clock())
			break
		end
		task.wait(0.2)
	end
	clearVotes()
	return saved
end

-- Pays every knight for the part of a break they gave up.
local function rewardEarlyStart(saved: number)
	local gold = math.floor(saved * Balance.EARLY_START_GOLD)
	if gold <= 0 then
		return
	end
	for _, player in Players:GetPlayers() do
		PlayerDataService.addGold(player, gold)
		RunEvents.deed.fire(player, "earlyStarts", 1)
	end
	Remotes.Notify:FireAllClients(StateNames.Notify.GOLD, `+{gold}`)
end

local function setClock(wave: number)
	local t = math.clamp((wave - 1) / (Balance.MAX_WAVE - 1), 0, 1)
	local clock = FIRST_CLOCK + (LAST_CLOCK - FIRST_CLOCK) * t
	TweenService:Create(Lighting, TweenInfo.new(CLOCK_TWEEN_SECONDS, Enum.EasingStyle.Sine), { ClockTime = clock })
		:Play()
end

local function anyoneReady(): boolean
	for _, player in Players:GetPlayers() do
		if player.Presence == Enum.PlayerPresence.Connected then
			return true
		end
	end
	return false
end

local function respawnEveryone()
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			local ok, err = pcall(function()
				player:LoadCharacterAsync()
			end)
			if not ok then
				warn(`[GameService] could not respawn {player.Name}: {err}`)
			end
		end)
	end
end

-- Announces the coming wave's omen, if it has one.
local function foretell(wave: number)
	local omen = Omens.byId(omens[wave] or "")
	State:SetAttribute(StateNames.OMEN, if omen then omen.id else "")
	if omen then
		Remotes.Notify:FireAllClients(StateNames.Notify.OMEN, `{omen.name}|{omen.line}`)
	end
end

local function clearOmen()
	State:SetAttribute(StateNames.OMEN, "")
	KnightStats.waveDamage = 1
	KnightStats.waveValour = 1
end

-- Puts the castle back as it was before the first wave.
local function resetSiege()
	defeated = false
	omens = Omens.schedule(Balance.MAX_WAVE, random)
	clearOmen()
	EnemyService.clear()
	TroopService.clear()
	DefenseService.reset()
	GateService.reset()
	State:SetAttribute(StateNames.WAVE, 0)
	PlayerDataService.resetAll()
	PrincessService.reset()
	Lighting.ClockTime = FIRST_CLOCK
	RunEvents.runStarted.fire()
	respawnEveryone()
end

local function rewardWave(wave: number)
	local gold = Progression.waveClearGold(wave)
	local xp = Progression.waveClearXp(wave)
	for _, player in Players:GetPlayers() do
		PlayerDataService.addGold(player, gold)
		PlayerDataService.addXp(player, xp)
	end
	return gold
end

local function summary(won: boolean, wave: number): Remotes.Summary
	local list: { Remotes.SummaryPlayer } = {}
	for _, player in Players:GetPlayers() do
		local kills = player:GetAttribute(StateNames.KILLS)
		local level = player:GetAttribute(StateNames.LEVEL)
		table.insert(list, {
			name = player.DisplayName,
			kills = if type(kills) == "number" then kills else 0,
			level = if type(level) == "number" then level else 1,
		})
	end
	table.sort(list, function(a: Remotes.SummaryPlayer, b: Remotes.SummaryPlayer): boolean
		return a.kills > b.kills
	end)
	return { won = won, wave = wave, players = list }
end

local function nameOf(id: string?): string?
	for _, enemy in Enemies do
		if enemy.id == id then
			return enemy.name
		end
	end
	return nil
end

local function runWave(wave: number): boolean
	local knights = math.max(1, #Players:GetPlayers())
	local plan = Waves.plan(wave, knights, { omen = omens[wave], random = random })
	local omen = Omens.byId(omens[wave] or "")
	if omen then
		KnightStats.waveDamage = omen.knightDamage
		KnightStats.waveValour = omen.valour
	end
	updateKnights()
	for _, id in Waves.newKinds(wave) do
		local tip = NEW_FOE_TIPS[id]
		if tip then
			Remotes.Notify:FireAllClients(StateNames.Notify.ALERT, tip)
		end
	end
	local bossName = nameOf(plan.boss)
	local subtitle = if wave == Balance.MAX_WAVE
		then "The final assault!"
		elseif bossName then `{bossName} leads the horde!`
		else "The Black Banner attacks!"
	Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, `WAVE {wave}|{subtitle}`)
	Remotes.Effect:FireAllClients("horn", Vector3.zero)
	setPhase(Phases.WAVE, 0)
	RunEvents.waveStarted.fire(wave)
	local cleared = false
	EnemyService.runWave(plan, function()
		cleared = true
	end)
	while not cleared and not defeated do
		task.wait(0.2)
	end
	return cleared and not defeated
end

-- For testing in Studio only: set the attribute RavenholdStartWave on
-- Workspace (Server view) during the Intermission to start at that wave.
local function firstWave(): number
	local wave = workspace:GetAttribute("RavenholdStartWave")
	if RunService:IsStudio() and type(wave) == "number" and wave == wave then
		return math.clamp(math.floor(wave), 1, Balance.MAX_WAVE)
	end
	return 1
end

local function runSiege()
	while not anyoneReady() do
		task.wait(0.5)
	end
	resetSiege()
	waitPhase(Phases.INTERMISSION, Balance.INTERMISSION_SECONDS, true)

	local start = firstWave()
	local lastWave = start - 1
	for wave = start, Balance.MAX_WAVE do
		State:SetAttribute(StateNames.WAVE, wave)
		setClock(wave)
		GateService.newWave()
		if wave == 1 then
			Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, "RAVENHOLD|Defend Princess Elara at all costs!")
		else
			Remotes.Notify:FireAllClients(
				StateNames.Notify.BANNER,
				`Prepare for wave {wave}|Build, hire and arm yourselves`
			)
		end
		foretell(wave)
		RunEvents.prepareStarted.fire(wave)
		local seconds = if wave == 1 then Balance.FIRST_PREPARE_SECONDS else Balance.PREPARE_SECONDS
		rewardEarlyStart(waitPhase(Phases.PREPARE, seconds, true))
		local cleared = not defeated and runWave(wave)
		clearOmen()
		if not cleared then
			break
		end
		lastWave = wave
		EnemyService.removeLadders()
		local gold = rewardWave(wave)
		PrincessService.heal(PRINCESS_HEAL_BETWEEN_WAVES)
		GateService.mend(GATE_MEND_BETWEEN_WAVES)
		TroopService.restAll()
		RunEvents.waveCleared.fire(wave)
		if wave < Balance.MAX_WAVE then
			Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, `WAVE {wave} CLEARED|+{gold} gold for every knight`)
			Remotes.Effect:FireAllClients("cheer", Vector3.zero)
			-- Let the cheer and the "cleared" banner land before the next one.
			task.wait(CLEARED_PAUSE)
		end
	end

	local won = not defeated and lastWave == Balance.MAX_WAVE
	if won then
		Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, "VICTORY|Ravenhold stands!")
		Remotes.Effect:FireAllClients("victory", Vector3.zero)
	else
		Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, "DEFEAT|The Princess has fallen")
		Remotes.Effect:FireAllClients("defeat", Vector3.zero)
		EnemyService.clear()
	end
	Remotes.Summary:FireAllClients(summary(won, if won then lastWave else lastWave + 1))
	RunEvents.runEnded.fire(won, lastWave)
	waitPhase(if won then Phases.VICTORY else Phases.DEFEAT, Balance.END_SCREEN_SECONDS, true)
end

function GameService.Init()
	State:SetAttribute(StateNames.PHASE, Phases.INTERMISSION)
	State:SetAttribute(StateNames.WAVE, 0)
	State:SetAttribute(StateNames.MAX_WAVE, Balance.MAX_WAVE)
	State:SetAttribute(StateNames.PHASE_ENDS_AT, 0)
	State:SetAttribute(StateNames.SKIP_VOTES, 0)
	State:SetAttribute(StateNames.OMEN, "")
	updateKnights()

	PrincessService.onDefeated = function()
		defeated = true
	end

	Remotes.VoteSkip.OnServerEvent:Connect(function(player)
		if State:GetAttribute(StateNames.PHASE) ~= Phases.WAVE then
			votes[player] = true
			countVotes()
		end
	end)
	Players.PlayerAdded:Connect(updateKnights)
	Players.PlayerRemoving:Connect(function(player)
		votes[player] = nil
		task.defer(function()
			updateKnights()
			countVotes()
		end)
	end)
end

function GameService.Start()
	task.spawn(function()
		while true do
			local ok, err = pcall(runSiege)
			if not ok then
				warn(`[GameService] the siege loop failed: {err}`)
				task.wait(3)
			end
		end
	end)
end

return GameService
