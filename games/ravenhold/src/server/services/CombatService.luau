--!strict
-- Who is fighting, and what a blow does.
--
-- Every fighter is a Unit: invaders (team "enemy") and knights, hired troops
-- and the princess (team "defender"). The services that make fighters
-- register them here; everything that attacks finds targets here and deals
-- damage: a knight's own blow through strike, a troop's or a defence's through
-- damageEnemy, an invader's through damageDefender. These apply armour, crits,
-- knockback and the knight's boons (KnightStats), show hit numbers to the
-- knight responsible, and pay for kills.
--
-- Fighting well is counted here too: Valour, kill streaks, perfect dodges and
-- the riposte they earn. Raven's Fury and the roll itself are AbilityService's.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Aim = require(ReplicatedStorage.Shared.logic.Aim)
local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local CombatConfig = require(ReplicatedStorage.Shared.config.Combat)
local Combo = require(ReplicatedStorage.Shared.logic.Combo)
local Progression = require(ReplicatedStorage.Shared.logic.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Stats = require(ReplicatedStorage.Shared.logic.Stats)
local CollisionService = require(script.Parent.CollisionService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local KnightStats = require(script.Parent.Parent.KnightStats)
local RunEvents = require(script.Parent.Parent.RunEvents)

local BODY_SECONDS = 4 -- a fallen invader lies this long before it is removed
local KNIGHT_RADIUS = 1.5
local MISS_OVERSHOOT = 6 -- a missed shot flies this far past its mark looking for ground
local MAX_ARMOR = 0.8 -- the most a knight's armour and boons block together
local BURN_TICK = 1 -- seconds between a burn's bites
local STEP = 0.1 -- how often burns and streaks are looked at

export type Team = "enemy" | "defender"
export type Unit = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	team: Team,
	kind: string, -- enemy id, troop id, "player" or "princess"
	armor: number, -- 0 to 1, share of damage blocked
	radius: number, -- half the body's width, for reach checks
	owner: Player?, -- who is paid for this unit's kills (troops)
	player: Player?, -- set when the unit is a knight
	boss: boolean,
	champion: boolean, -- a named, tougher invader (config/Champions)
	invulnerableUntil: number, -- os.clock() until which blows miss (a dodging knight)
	gold: number, -- paid to whoever kills it
	xp: number,
	knockbackResist: number, -- 0 = full knockback, 1 = none
	dead: boolean,
	slowUntil: number,
	slow: number, -- 0 to 1, share of speed taken away while slowed
	onDied: ((killer: Player?) -> ())?,
}

export type UnitFields = {
	model: Model,
	team: Team,
	kind: string,
	armor: number?,
	radius: number?,
	owner: Player?,
	player: Player?,
	boss: boolean?,
	champion: boolean?,
	gold: number?,
	xp: number?,
	knockbackResist: number?,
}

-- What a knight strikes with. Only the direct blows of a weapon ("swing",
-- "finisher", "arrow") earn Valour for hitting; Raven's Fury earns none at all,
-- or it would pay for the next one.
export type Blow = {
	kind: "swing" | "finisher" | "arrow" | "splash" | "fury",
	damage: number, -- before the knight's level and bonuses
	pierce: number,
	knockback: number,
	from: Vector3,
	riposte: boolean, -- the blow after a perfect dodge
}

-- How a knight is fighting right now (os.clock times).
type Knight = {
	streak: number,
	streakEndsAt: number,
	rolledAt: number,
	perfect: boolean, -- this roll has already dodged a blow
	riposteUntil: number,
	windUsed: boolean, -- Second Wind has saved them this wave
}

type Burn = { player: Player, damage: number, bites: number, nextAt: number }

local CombatService = {}

local knights: { [Player]: Knight } = {}
local burning: { [Unit]: Burn } = {}

local enemies: { [Unit]: boolean } = {}
local defenders: { [Unit]: boolean } = {}
local byModel: { [Model]: Unit } = {}

function CombatService.newUnit(fields: UnitFields): Unit
	local humanoid = fields.model:FindFirstChildOfClass("Humanoid")
	local root = fields.model:FindFirstChild("HumanoidRootPart")
	assert(humanoid and root and root:IsA("BasePart"), `{fields.model.Name} is not a humanoid rig`)
	return {
		model = fields.model,
		humanoid = humanoid,
		root = root,
		team = fields.team,
		kind = fields.kind,
		armor = fields.armor or 0,
		radius = fields.radius or KNIGHT_RADIUS,
		owner = fields.owner,
		player = fields.player,
		boss = fields.boss or false,
		champion = fields.champion or false,
		invulnerableUntil = 0,
		gold = fields.gold or 0,
		xp = fields.xp or 0,
		knockbackResist = fields.knockbackResist or 0,
		dead = false,
		slowUntil = 0,
		slow = 0,
		onDied = nil,
	}
end

-- Set below; register needs it for deaths that skip damageEnemy.
local killEnemy: (unit: Unit, killer: Player?, credit: Player?, earnsValour: boolean) -> ()

function CombatService.register(unit: Unit)
	if unit.team == "enemy" then
		enemies[unit] = true
		-- A death that did not come through damageEnemy (a fall, a script)
		-- still counts, unpaid, so a wave can never wait on a dead invader.
		unit.humanoid.Died:Once(function()
			if not unit.dead then
				killEnemy(unit, nil, nil, false)
			end
		end)
	else
		defenders[unit] = true
	end
	byModel[unit.model] = unit
end

function CombatService.unregister(unit: Unit)
	enemies[unit] = nil
	defenders[unit] = nil
	burning[unit] = nil
	if byModel[unit.model] == unit then
		byModel[unit.model] = nil
	end
end

function CombatService.enemies(): { [Unit]: boolean }
	return enemies
end

function CombatService.defenders(): { [Unit]: boolean }
	return defenders
end

function CombatService.unitOf(model: Model): Unit?
	return byModel[model]
end

function CombatService.alive(unit: Unit): boolean
	return not unit.dead and unit.humanoid.Health > 0 and unit.model.Parent ~= nil
end

-- Shots are raycast as Debris, which skips every fighter and every body, with
-- RespectCanCollide, which skips the pass-through scenery: only what a knight
-- would bump into (walls, towers, the gate, rocks, the ground) stops a shot.
local shotParams = RaycastParams.new()
shotParams.CollisionGroup = CollisionGroups.DEBRIS
shotParams.RespectCanCollide = true

-- The first solid part of the world a shot from `from` along `offset` strikes, if any.
function CombatService.shotHit(from: Vector3, offset: Vector3): RaycastResult?
	return workspace:Raycast(from, offset, shotParams)
end

-- Whether a shot from `from` to `to` has a clear line.
function CombatService.clearShot(from: Vector3, to: Vector3): boolean
	local offset = to - from
	local length = offset.Magnitude
	if length < 1 then
		return true
	end
	-- Stop a stud short so the target's own feet or the ground under it never count.
	return CombatService.shotHit(from, offset * ((length - 1) / length)) == nil
end

-- Where a missed shot from `from` at `target` lands: aimed at the ground a few
-- studs beside and past the target's feet (logic/Aim.missOffset), it stops at
-- the first wall or ground on the way, flying up to MISS_OVERSHOOT past its mark.
function CombatService.missPoint(from: Vector3, target: Unit): Vector3
	local root = target.root
	local torso = root.Position
	local ox, oz = Aim.missOffset(torso.X - from.X, torso.Z - from.Z, math.random(), math.random(), math.random())
	local feet = torso.Y - target.humanoid.HipHeight - root.Size.Y / 2
	local mark = Vector3.new(torso.X + ox, feet, torso.Z + oz)
	local offset = mark - from
	local length = offset.Magnitude
	if length < 1 then
		return mark
	end
	local hit = CombatService.shotHit(from, offset * ((length + MISS_OVERSHOOT) / length))
	return if hit then hit.Position else mark
end

-- The nearest living unit of a set within `range` of a point (measured on the
-- ground plane, minus the unit's radius), optionally filtered.
function CombatService.nearest(
	set: { [Unit]: boolean },
	position: Vector3,
	range: number,
	filter: ((Unit) -> boolean)?
): (Unit?, number)
	local best: Unit? = nil
	local bestDistance = range
	for unit in set do
		if CombatService.alive(unit) and (filter == nil or filter(unit)) then
			local offset = unit.root.Position - position
			local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude - unit.radius
			if distance <= bestDistance then
				best = unit
				bestDistance = distance
			end
		end
	end
	return best, bestDistance
end

-- Every living unit of a set within `radius` of a point (3D distance).
function CombatService.within(set: { [Unit]: boolean }, position: Vector3, radius: number): { Unit }
	local found: { Unit } = {}
	for unit in set do
		if CombatService.alive(unit) and (unit.root.Position - position).Magnitude - unit.radius <= radius then
			table.insert(found, unit)
		end
	end
	return found
end

local function feedback(player: Player?, position: Vector3, amount: number, kind: string)
	if player and player.Parent == Players then
		Remotes.HitFeedback:FireClient(player, position, amount, kind)
	end
end

-- Lays a fallen body to rest: it stops blocking anyone and is removed shortly.
local function layToRest(unit: Unit)
	CollisionService.setGroup(unit.model, CollisionGroups.DEBRIS)
	unit.humanoid:ChangeState(Enum.HumanoidStateType.Dead)
	local root = unit.root
	if not root.Anchored then
		local tip = root.CFrame.RightVector * root.AssemblyMass * (if math.random() < 0.5 then 30 else -30)
		root:ApplyAngularImpulse(tip)
	end
	task.delay(BODY_SECONDS, function()
		if unit.model.Parent then
			unit.model:Destroy()
		end
	end)
end

-- Heals a knight, showing how much when `shown`.
local function heal(player: Player, amount: number, shown: boolean)
	local unit = player.Character and byModel[player.Character]
	if not unit or not CombatService.alive(unit) or amount <= 0 then
		return
	end
	local humanoid = unit.humanoid
	local healed = math.min(amount, humanoid.MaxHealth - humanoid.Health)
	if healed <= 0 then
		return
	end
	humanoid.Health += healed
	if shown and healed >= 1 then
		feedback(player, unit.root.Position + Vector3.new(0, 2, 0), healed, "heal")
	end
end
CombatService.heal = heal

-- Fills (or with a negative amount, spends) a knight's Valour. The knight's
-- boons and the wave's omen raise what they gain.
function CombatService.addValour(player: Player, amount: number)
	if not knights[player] then
		return
	end
	if amount > 0 then
		amount *= KnightStats.get(player).valourGain * KnightStats.waveValour
	end
	player:SetAttribute(StateNames.VALOUR, Combo.valour(CombatService.valour(player), amount))
end

function CombatService.valour(player: Player): number
	local value = player:GetAttribute(StateNames.VALOUR)
	return if type(value) == "number" then value else 0
end

local function endStreak(player: Player, knight: Knight)
	knight.streak = 0
	player:SetAttribute(StateNames.STREAK, 0)
	player:SetAttribute(StateNames.STREAK_ENDS_AT, 0)
end

-- Counts a kill toward the knight's streak and returns its new length.
local function extendStreak(player: Player, knight: Knight): number
	local now = os.clock()
	knight.streak = if now <= knight.streakEndsAt then knight.streak + 1 else 1
	knight.streakEndsAt = now + CombatConfig.STREAK_SECONDS
	player:SetAttribute(StateNames.STREAK_ENDS_AT, workspace:GetServerTimeNow() + CombatConfig.STREAK_SECONDS)
	player:SetAttribute(StateNames.STREAK, knight.streak)
	local tier = CombatConfig.STREAKS[Combo.streakTier(knight.streak)]
	if tier and tier.kills == knight.streak then
		Remotes.Notify:FireClient(player, StateNames.Notify.STREAK, `{tier.name}|{knight.streak}`)
	end
	RunEvents.deed.fire(player, "bestStreak", knight.streak)
	return knight.streak
end

function killEnemy(unit: Unit, killer: Player?, credit: Player?, earnsValour: boolean)
	unit.dead = true
	CombatService.unregister(unit)
	local above = unit.root.Position + Vector3.new(0, 3, 0)
	local knight = if killer then knights[killer] else nil
	if killer and knight then
		local stats = KnightStats.get(killer)
		local gold = Combo.killGold(unit.gold, stats.goldGain, extendStreak(killer, knight))
		feedback(killer, above, gold, "kill")
		PlayerDataService.rewardKill(killer, gold, unit.xp)
		heal(killer, stats.killHeal, true)
		if earnsValour then
			local valour = CombatConfig.VALOUR
			CombatService.addValour(killer, if unit.champion or unit.boss then valour.champion else valour.kill)
		end
		RunEvents.deed.fire(killer, "kills", 1)
	elseif credit then
		feedback(credit, above, unit.gold, "kill")
		PlayerDataService.rewardAssist(credit, unit.gold, unit.xp)
	end
	-- Champions and bosses are everyone's victory, whoever lands the last blow.
	if killer or credit then
		for player in knights do
			if unit.champion then
				RunEvents.deed.fire(player, "champions", 1)
			end
			if unit.boss then
				RunEvents.deed.fire(player, "bosses", 1)
			end
		end
	end
	if unit.onDied then
		unit.onDied(killer or credit)
	end
	layToRest(unit)
end

-- Takes health from an invader and pays whoever felled it. `kind` is the
-- hit number's look (Remotes.HitFeedback).
local function wound(unit: Unit, amount: number, kind: string, attacker: Player?, credit: Player?, earnsValour: boolean)
	local taken = math.min(amount, unit.humanoid.Health)
	unit.humanoid.Health -= taken
	if attacker then
		feedback(attacker, unit.root.Position + Vector3.new(0, 2.5, 0), amount, kind)
		heal(attacker, taken * KnightStats.get(attacker).lifesteal, false)
	end
	if unit.humanoid.Health <= 0 then
		killEnemy(unit, attacker, credit, earnsValour)
	end
end

local function shove(unit: Unit, from: Vector3, knockback: number)
	if knockback <= 0 or unit.knockbackResist >= 1 or unit.root.Anchored then
		return
	end
	local away = unit.root.Position - from
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude > 0.01 then
		local speed = Combat.knockback(knockback, unit.armor) * (1 - unit.knockbackResist)
		unit.root:ApplyImpulse((away.Unit * speed + Vector3.new(0, speed * 0.25, 0)) * unit.root.AssemblyMass)
	end
end

-- Hits an invader with a troop's or a defence's blow. `credit` is its owner
-- (paid for the kill, no kill count). `level` is the striker's level. With an
-- `attacker` the kill and the hit numbers are that knight's, but none of their
-- boons apply: a knight's own blows go through strike.
function CombatService.damageEnemy(
	unit: Unit,
	base: number,
	pierce: number,
	attacker: Player?,
	credit: Player?,
	level: number,
	knockFrom: Vector3?,
	knockback: number?
): number
	if not CombatService.alive(unit) then
		return 0
	end
	local amount, crit = Combat.damage(base, level, unit.armor, pierce, math.random())
	wound(unit, amount, if crit then "crit" else "hit", attacker, credit, true)
	if knockFrom and knockback and CombatService.alive(unit) then
		shove(unit, knockFrom, knockback)
	end
	return amount
end

-- Hits an invader with a knight's own blow: their level, boons and any rally
-- count, the blow may burn, and it earns Valour. Returns the damage done.
function CombatService.strike(player: Player, unit: Unit, blow: Blow): number
	if not CombatService.alive(unit) then
		return 0
	end
	local stats = KnightStats.get(player)
	local base = blow.damage * KnightStats.damageMult(player)
	if unit.champion or unit.boss then
		base *= stats.championDamage
	end
	local level = PlayerDataService.level(player)
	local amount, crit = Combat.damage(base, level, unit.armor, blow.pierce, math.random(), stats.critChance)
	local kind = if blow.kind == "finisher" or blow.kind == "fury"
		then "finisher"
		elseif crit or blow.riposte then "crit"
		else "hit"
	if blow.kind ~= "splash" and blow.kind ~= "fury" then
		CombatService.addValour(player, CombatConfig.VALOUR.hit)
	end
	wound(unit, amount, kind, player, nil, blow.kind ~= "fury")
	if CombatService.alive(unit) then
		shove(unit, blow.from, blow.knockback)
		-- Not from Raven's Fury, whose damage must not fill Valour again.
		if stats.burn > 0 and blow.kind ~= "fury" then
			local burn = burning[unit]
			burning[unit] = {
				player = player,
				damage = stats.burn * BURN_TICK,
				bites = Stats.BURN_SECONDS / BURN_TICK,
				nextAt = if burn then burn.nextAt else os.clock() + BURN_TICK,
			}
		end
	end
	return amount
end

-- A knight starts to roll: blows miss them for DODGE_SECONDS.
function CombatService.startRoll(player: Player, unit: Unit)
	local knight = knights[player]
	if not knight then
		return
	end
	local now = os.clock()
	knight.rolledAt = now
	knight.perfect = false
	unit.invulnerableUntil = math.max(unit.invulnerableUntil, now + CombatConfig.DODGE_SECONDS)
end

-- Whether a perfect dodge has earned this knight a riposte.
function CombatService.riposteReady(player: Player): boolean
	local knight = knights[player]
	return knight ~= nil and os.clock() <= knight.riposteUntil
end

function CombatService.spendRiposte(player: Player)
	local knight = knights[player]
	if knight then
		knight.riposteUntil = 0
	end
end

-- A blow missed a knight. If that was a roll's doing (and not, say, the
-- moment's grace after being raised), the first blow of the roll is a perfect dodge.
local function missed(player: Player, unit: Unit, now: number)
	local knight = knights[player]
	if not knight or now - knight.rolledAt > CombatConfig.PERFECT_WINDOW then
		return
	end
	feedback(player, unit.root.Position + Vector3.new(0, 2, 0), 0, "dodged")
	if knight.perfect then
		return
	end
	knight.perfect = true
	knight.riposteUntil = now + CombatConfig.RIPOSTE_SECONDS
	CombatService.addValour(player, CombatConfig.VALOUR.perfect)
	Remotes.Notify:FireClient(player, StateNames.Notify.PERFECT, "")
	RunEvents.deed.fire(player, "perfects", 1)
end

-- Hits a knight, troop or the princess with an invader's blow. `attacker` is
-- the invader who struck. Returns the damage done: 0 if the blow was dodged.
function CombatService.damageDefender(unit: Unit, base: number, attacker: Unit?): number
	if not CombatService.alive(unit) then
		return 0
	end
	local player = unit.player
	local now = os.clock()
	if now < unit.invulnerableUntil then
		if player then
			missed(player, unit, now)
		end
		return 0
	end
	local amount = Combat.mitigate(base, unit.armor)
	local humanoid = unit.humanoid
	local knight = if player then knights[player] else nil
	if not player or not knight then
		humanoid:TakeDamage(amount)
		return amount
	end

	local stats = KnightStats.get(player)
	if amount >= humanoid.Health and stats.secondWind > 0 and not knight.windUsed then
		knight.windUsed = true
		humanoid.Health = humanoid.MaxHealth * Stats.SECOND_WIND_HEALTH
		feedback(player, unit.root.Position + Vector3.new(0, 3, 0), humanoid.Health, "heal")
		Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, "Second Wind! You fight on.")
	else
		humanoid:TakeDamage(amount)
	end
	feedback(player, unit.root.Position + Vector3.new(0, 2, 0), amount, "hurt")
	RunEvents.knightHurt.fire(player, amount)
	if attacker and stats.thorns > 0 and CombatService.alive(attacker) then
		wound(attacker, math.max(1, math.floor(base * stats.thorns + 0.5)), "burn", player, nil, true)
	end
	return amount
end

local function stepBurns(now: number)
	for unit, burn in burning do
		if now >= burn.nextAt then
			burn.nextAt += BURN_TICK
			burn.bites -= 1
			if burn.bites <= 0 then
				burning[unit] = nil
			end
			if CombatService.alive(unit) then
				wound(unit, burn.damage, "burn", burn.player, nil, true)
			end
		end
	end
end

local function knightArmor(player: Player): number
	local worn = Progression.armorReduction(PlayerDataService.armorTier(player))
	return math.min(MAX_ARMOR, worn + KnightStats.get(player).armor)
end

-- Knights are defenders too: register each character while it lives.
local function trackCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root or character.Parent == nil then
		return
	end
	local unit = CombatService.newUnit({
		model = character,
		team = "defender",
		kind = "player",
		player = player,
		armor = knightArmor(player),
	})
	CombatService.register(unit)
	local armorChanged = player:GetAttributeChangedSignal(StateNames.ARMOR_TIER):Connect(function()
		unit.armor = knightArmor(player)
	end)
	local removed: RBXScriptConnection
	local function finish()
		if unit.dead then
			return
		end
		unit.dead = true
		CombatService.unregister(unit)
		armorChanged:Disconnect()
		removed:Disconnect()
		local knight = knights[player]
		if knight then
			knight.riposteUntil = 0
			endStreak(player, knight)
		end
	end
	-- A respawn or leaving may only unparent the old character, not destroy it.
	removed = character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			finish()
		end
	end);
	(humanoid :: Humanoid).Died:Once(finish)
	character.Destroying:Once(finish)
end

local function onPlayerAdded(player: Player)
	knights[player] = {
		streak = 0,
		streakEndsAt = 0,
		rolledAt = 0,
		perfect = false,
		riposteUntil = 0,
		windUsed = false,
	}
	player:SetAttribute(StateNames.VALOUR, 0)
	player:SetAttribute(StateNames.STREAK, 0)
	player:SetAttribute(StateNames.STREAK_ENDS_AT, 0)
	player.CharacterAdded:Connect(function(character)
		trackCharacter(player, character)
	end)
	if player.Character then
		task.spawn(trackCharacter, player, player.Character)
	end
end

function CombatService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		knights[player] = nil
	end)
	-- New boons can change what a knight's armour blocks.
	KnightStats.onChanged(function(player)
		local unit = player.Character and byModel[player.Character]
		if unit then
			unit.armor = knightArmor(player)
		end
	end)
	RunEvents.runStarted.connect(function()
		for player, knight in knights do
			player:SetAttribute(StateNames.VALOUR, 0)
			knight.riposteUntil = 0
			endStreak(player, knight)
		end
	end)
	RunEvents.waveStarted.connect(function()
		for _, knight in knights do
			knight.windUsed = false
		end
	end)
end

function CombatService.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < STEP then
			return
		end
		elapsed = 0
		local now = os.clock()
		stepBurns(now)
		for player, knight in knights do
			if knight.streak > 0 and now > knight.streakEndsAt then
				endStreak(player, knight)
			end
		end
	end)
end

return CombatService
