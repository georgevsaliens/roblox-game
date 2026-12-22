--!strict
-- Who is fighting, and what a blow does.
--
-- Every fighter is a Unit: invaders (team "enemy") and knights, hired troops
-- and the princess (team "defender"). The services that make fighters
-- register them here; everything that attacks finds targets here and deals
-- damage through damageEnemy or damageDefender, which apply armour, crits and
-- knockback, show hit numbers to the knight responsible, and pay for kills.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Aim = require(ReplicatedStorage.Shared.logic.Aim)
local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local Progression = require(ReplicatedStorage.Shared.logic.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local CollisionService = require(script.Parent.CollisionService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local BODY_SECONDS = 4 -- a fallen invader lies this long before it is removed
local KNIGHT_RADIUS = 1.5
local MISS_OVERSHOOT = 6 -- a missed shot flies this far past its mark looking for ground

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

local CombatService = {}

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
local killEnemy: (unit: Unit, killer: Player?, credit: Player?) -> ()

function CombatService.register(unit: Unit)
	if unit.team == "enemy" then
		enemies[unit] = true
		-- A death that did not come through damageEnemy (a fall, a script)
		-- still counts, unpaid, so a wave can never wait on a dead invader.
		unit.humanoid.Died:Once(function()
			if not unit.dead then
				killEnemy(unit, nil, nil)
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

function killEnemy(unit: Unit, killer: Player?, credit: Player?)
	unit.dead = true
	CombatService.unregister(unit)
	local paid = killer or credit
	if paid then
		feedback(paid, unit.root.Position + Vector3.new(0, 3, 0), unit.gold, "kill")
		if killer then
			PlayerDataService.rewardKill(killer, unit.gold, unit.xp)
		else
			PlayerDataService.rewardAssist(paid, unit.gold, unit.xp)
		end
	end
	if unit.onDied then
		unit.onDied(paid)
	end
	layToRest(unit)
end

-- Hits an invader. `attacker` is the knight who struck (gets the kill and the
-- hit numbers); `credit` is the owner of the troop or defence that struck
-- (paid for the kill, no kill count). `level` is the striker's level.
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
	unit.humanoid.Health = math.max(0, unit.humanoid.Health - amount)
	feedback(attacker, unit.root.Position + Vector3.new(0, 2.5, 0), amount, if crit then "crit" else "hit")
	if unit.humanoid.Health <= 0 then
		killEnemy(unit, attacker, credit)
		return amount
	end
	if knockFrom and knockback and knockback > 0 and unit.knockbackResist < 1 and not unit.root.Anchored then
		local away = unit.root.Position - knockFrom
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude > 0.01 then
			local speed = Combat.knockback(knockback, unit.armor) * (1 - unit.knockbackResist)
			unit.root:ApplyImpulse((away.Unit * speed + Vector3.new(0, speed * 0.25, 0)) * unit.root.AssemblyMass)
		end
	end
	return amount
end

-- Hits a knight, troop or the princess with an invader's blow. `attacker` is
-- the invader who struck. Returns the damage done: 0 if the blow was dodged.
function CombatService.damageDefender(unit: Unit, base: number, _attacker: Unit?): number
	if not CombatService.alive(unit) then
		return 0
	end
	local amount = Combat.mitigate(base, unit.armor)
	unit.humanoid:TakeDamage(amount)
	feedback(unit.player, unit.root.Position + Vector3.new(0, 2, 0), amount, "hurt")
	return amount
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
		armor = Progression.armorReduction(PlayerDataService.armorTier(player)),
	})
	CombatService.register(unit)
	local armorChanged = player:GetAttributeChangedSignal(StateNames.ARMOR_TIER):Connect(function()
		unit.armor = Progression.armorReduction(PlayerDataService.armorTier(player))
	end)
	local removed: RBXScriptConnection
	local function finish()
		unit.dead = true
		CombatService.unregister(unit)
		armorChanged:Disconnect()
		removed:Disconnect()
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
end

function CombatService.Start() end

return CombatService
