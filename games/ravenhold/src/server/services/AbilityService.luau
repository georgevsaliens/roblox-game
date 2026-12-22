--!strict
-- The knight's two moves beside the weapon in hand.
--
-- Dodge: the client rolls at once and asks here (Remotes.Dodge); if the
-- cooldown allows it, blows miss the knight for a moment (CombatService knows
-- what a dodged blow earns). The roll is announced on the character
-- ("RollDirection", then "RollAt") so every other client can show it.
-- Raven's Fury: with Valour full (Remotes.Fury), strikes every invader around,
-- heals the knight and rallies the knights near them with their soldiers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local CombatConfig = require(ReplicatedStorage.Shared.config.Combat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local CombatService = require(script.Parent.CombatService)
local KnightStats = require(script.Parent.Parent.KnightStats)
local RunEvents = require(script.Parent.Parent.RunEvents)
local State = require(script.Parent.Parent.State)

local DODGE_SLACK = 0.15 -- a dodge may arrive this many seconds early (lag bunches requests up)

local AbilityService = {}

local dodgeReadyAt: { [Player]: number } = {} -- os.clock()

-- The knight's fighter, if they are alive.
local function fighter(player: Player): CombatService.Unit?
	local character = player.Character
	local unit = if character then CombatService.unitOf(character) else nil
	return if unit and CombatService.alive(unit) then unit else nil
end

local function onDodge(player: Player, direction: unknown)
	if typeof(direction) ~= "Vector3" then
		return
	end
	-- The client sends a unit vector along the ground; anything else is not ours.
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local length = flat.Magnitude
	if not math.isfinite(length) or length < 0.5 or length > 1.5 then
		return
	end
	local unit = fighter(player)
	if not unit or unit.root.Anchored then
		return
	end
	local now = os.clock()
	local cooldown = CombatConfig.DODGE_COOLDOWN / math.max(0.1, KnightStats.get(player).dodgeHaste)
	local allowed, readyAt = Combat.paced(dodgeReadyAt[player] or 0, now, cooldown, DODGE_SLACK)
	if not allowed then
		return
	end
	dodgeReadyAt[player] = readyAt
	CombatService.startRoll(player, unit)
	local serverNow = workspace:GetServerTimeNow()
	player:SetAttribute(StateNames.DODGE_READY_AT, serverNow + readyAt - now)
	unit.model:SetAttribute("RollDirection", flat / length)
	unit.model:SetAttribute("RollAt", serverNow)
end

local function onFury(player: Player)
	-- Only in a wave: D-pad up also votes to start one, and must not waste it.
	local unit = fighter(player)
	if
		not unit
		or CombatService.valour(player) < CombatConfig.VALOUR_MAX
		or State:GetAttribute(StateNames.PHASE) ~= StateNames.Phases.WAVE
	then
		return
	end
	CombatService.addValour(player, -CombatConfig.VALOUR_MAX)
	local stats = KnightStats.get(player)
	local origin = unit.root.Position
	local radius = CombatConfig.FURY_RADIUS + stats.furyRadius
	Remotes.Effect:FireAllClients("fury", origin)

	-- Rally first, so the knight's own Fury gains from it.
	for ally in CombatService.defenders() do
		if
			ally.player
			and CombatService.alive(ally)
			and (ally == unit or (ally.root.Position - origin).Magnitude <= radius)
		then
			KnightStats.rally(ally.player, CombatConfig.FURY_RALLY_SECONDS)
		end
	end
	CombatService.heal(player, unit.humanoid.MaxHealth * CombatConfig.FURY_HEAL, true)
	RunEvents.deed.fire(player, "furies", 1)
	for _, enemy in CombatService.within(CombatService.enemies(), origin, radius) do
		CombatService.strike(player, enemy, {
			kind = "fury",
			damage = CombatConfig.FURY_DAMAGE * stats.furyDamage,
			pierce = CombatConfig.FURY_PIERCE,
			knockback = CombatConfig.FURY_KNOCKBACK,
			from = origin,
			riposte = false,
		})
	end
end

local function onPlayerAdded(player: Player)
	player:SetAttribute(StateNames.DODGE_READY_AT, 0)
	player.CharacterAdded:Connect(function()
		dodgeReadyAt[player] = nil
		player:SetAttribute(StateNames.DODGE_READY_AT, 0)
	end)
end

function AbilityService.Init()
	Remotes.Dodge.OnServerEvent:Connect(onDodge)
	Remotes.Fury.OnServerEvent:Connect(onFury)
	-- Raising a fallen knight is as brave as any blow.
	RunEvents.deed.connect(function(player, counter)
		if counter == "revives" then
			CombatService.addValour(player, CombatConfig.VALOUR.revive)
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		dodgeReadyAt[player] = nil
	end)
end

function AbilityService.Start() end

return AbilityService
