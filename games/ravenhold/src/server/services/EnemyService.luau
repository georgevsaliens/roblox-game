--!strict
-- The Black Banner: spawns each wave's invaders at the war camps and runs
-- their minds ten times a second.
--
-- An invader marches its road to the gate, turning to fight any defender who
-- comes within reach of its senses (on its own side of the walls). At the
-- gate it batters the doors; once they break it goes through the courtyard
-- for the princess. Ladder squads take a road around a corner tower, climb a
-- ladder they raise against a side wall, drop into the courtyard and go for
-- the princess. Rams only ever go for the gate. Archers stop to shoot only
-- at a defender they have a clear shot at, and their arrows can miss.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Aim = require(ReplicatedStorage.Shared.logic.Aim)
local Balance = require(ReplicatedStorage.Shared.config.Balance)
local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local Enemies = require(ReplicatedStorage.Shared.config.Enemies)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Waves = require(ReplicatedStorage.Shared.logic.Waves)
local CombatService = require(script.Parent.CombatService)
local GateService = require(script.Parent.GateService)
local PrincessService = require(script.Parent.PrincessService)
local Npc = require(script.Parent.Parent.npc.Npc)
local Rigs = require(script.Parent.Parent.npc.Rigs)
local State = require(script.Parent.Parent.State)

local TICK = 0.1
local ARROW_SPEED = 110 -- studs per second
local BOW_HEIGHT = 1.5 -- arrows leave this far above the root
local SCAN_INTERVAL = 0.5 -- an archer with no clear shot looks for another this often
local MISS_OVERSHOOT = 6 -- a missed arrow flies this far past its mark looking for ground
local MELEE_WINDUP = 0.25 -- seconds from swing to hit
local LEASH = 1.8 -- drop a target this many times the aggro range away
local WAYPOINT_RADIUS = 4
local DOUBLE_TIME_UNTIL_Z = -190 -- invaders hurry until they reach the bridge road
local DOUBLE_TIME = 1.5
local CLIMB_SECONDS = 3.5
local STUCK_JUMP_AFTER = 4
local STUCK_TELEPORT_AFTER = 12
local SAME_LEVEL = 7 -- melee needs targets within this height
local RAM_STAND = Vector3.new(0, 0, MapLayout.WALL.minZ - 3.5) -- where a ram's log meets the doors

type Mode = "march" | "gate" | "breach" | "ladder" | "climb" | "walltop" | "inside"

type Invader = {
	unit: CombatService.Unit,
	npc: Npc.Npc,
	def: Enemies.Enemy,
	side: string,
	route: { Vector3 },
	waypoint: number,
	mode: Mode,
	target: CombatService.Unit?,
	nextAttack: number,
	nextScan: number, -- archers: when to look again for a target in sight
	spread: Vector3,
	progressAt: number,
	progressPos: Vector3,
	tween: Tween?,
}

local EnemyService = {}

local byId: { [string]: Enemies.Enemy } = {}
for _, enemy in Enemies do
	byId[enemy.id] = enemy
end

local invaders: { [Invader]: boolean } = {}
local aliveCount = 0
local toSpawn = 0
local spawnThread: thread? = nil
local onCleared: (() -> ())? = nil
local ladders: { [string]: Model } = {}
local folder: Folder
local knightDamage = 1 -- this wave's share of a blow that lands on a knight

local function v(point: MapLayout.Point): Vector3
	return Vector3.new(point.x, point.y, point.z)
end

local function route(points: { MapLayout.Point }): { Vector3 }
	local list: { Vector3 } = {}
	for _, point in points do
		table.insert(list, v(point))
	end
	return list
end

local ROUTES: { [string]: { MapLayout.Point } } = {
	west = MapLayout.ROUTES.west,
	east = MapLayout.ROUTES.east,
}
local LADDER_ROUTES: { [string]: { MapLayout.Point } } = {
	west = MapLayout.LADDER_ROUTES.west,
	east = MapLayout.LADDER_ROUTES.east,
}
local CAMPS: { [string]: MapLayout.Point } = {
	west = MapLayout.ENEMY_SPAWNS.west,
	east = MapLayout.ENEMY_SPAWNS.east,
}
local GATE_FRONT = v(MapLayout.GATE_FRONT)
local BREACH = route(MapLayout.BREACH_ROUTE)

local function isInside(position: Vector3): boolean
	local wall = MapLayout.WALL
	return position.X > wall.minX and position.X < wall.maxX and position.Z > wall.minZ and position.Z < wall.maxZ
end

local function onWall(position: Vector3): boolean
	return position.Y > MapLayout.WALKWAY_Y - 5
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function updateLeft()
	State:SetAttribute(StateNames.ENEMIES_LEFT, aliveCount + toSpawn)
end

local function checkCleared()
	if aliveCount <= 0 and toSpawn <= 0 and spawnThread == nil and onCleared then
		local callback = onCleared
		onCleared = nil
		callback()
	end
end

-- Whether an invader may pick this defender as its target.
local function canTarget(invader: Invader, target: CombatService.Unit): boolean
	if target.kind == "princess" then
		return invader.mode == "breach" or invader.mode == "inside"
	end
	local from = invader.unit.root.Position
	local to = target.root.Position
	local sameSide = isInside(from) == isInside(to)
	if invader.def.ranged then
		-- Archers shoot defenders on their own side, or up at the walls.
		return sameSide or onWall(to) or GateService.isBroken()
	end
	if math.abs(to.Y - from.Y) > SAME_LEVEL then
		return false
	end
	return sameSide or (GateService.isBroken() and not onWall(to))
end

-- Raycasts as CombatService.clearShot does: only solid world parts (and the
-- terrain) stop an arrow, never a fighter or pass-through scenery.
local shotParams = RaycastParams.new()
shotParams.CollisionGroup = CollisionGroups.DEBRIS
shotParams.RespectCanCollide = true

type Candidate = { unit: CombatService.Unit, distance: number }

-- Where a missed arrow strikes: aimed at the ground a few studs beside and
-- past the target's feet, it stops at the first wall or ground on the way.
local function missPoint(from: Vector3, target: CombatService.Unit): Vector3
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
	local hit = workspace:Raycast(from, offset * ((length + MISS_OVERSHOOT) / length), shotParams)
	return if hit then hit.Position else mark
end

local function attackDefender(invader: Invader, target: CombatService.Unit)
	local def = invader.def
	invader.nextAttack = os.clock() + def.cooldown * (0.85 + math.random() * 0.3)
	Npc.face(invader.npc, target.root.Position)
	Npc.swing(invader.npc)
	local damage = if target.player then def.damage * knightDamage else def.damage
	if def.ranged then
		local from = invader.unit.root.Position + Vector3.new(0, BOW_HEIGHT, 0)
		local torso = target.root.Position
		local chance = Combat.hitChance(Balance.ENEMY_ARCHER_ACCURACY, flatDistance(from, torso), def.reach)
		if math.random() < chance then
			local duration = (torso - from).Magnitude / ARROW_SPEED
			Remotes.Projectile:FireAllClients("arrow", from, torso, duration)
			task.delay(duration, function()
				CombatService.damageDefender(target, damage)
			end)
		else
			local to = missPoint(from, target)
			Remotes.Projectile:FireAllClients("arrow", from, to, (to - from).Magnitude / ARROW_SPEED)
		end
	else
		task.delay(MELEE_WINDUP, function()
			if CombatService.alive(invader.unit) and CombatService.alive(target) then
				local distance = flatDistance(invader.unit.root.Position, target.root.Position) - target.radius
				if distance <= def.reach + 2 then
					CombatService.damageDefender(target, damage)
				end
			end
		end)
	end
end

local function attackGate(invader: Invader)
	invader.nextAttack = os.clock() + invader.def.cooldown * (0.85 + math.random() * 0.3)
	Npc.face(invader.npc, Vector3.new(invader.unit.root.Position.X, 0, MapLayout.WALL.minZ + 5))
	Npc.swing(invader.npc)
	local damage = invader.def.gateDamage
	task.delay(MELEE_WINDUP, function()
		if CombatService.alive(invader.unit) then
			GateService.damage(damage)
		end
	end)
end

-- Raises (once per side per wave) a timber ladder against a side wall.
local function raiseLadder(side: string)
	if ladders[side] then
		return
	end
	local info = MapLayout.LADDERS[side]
	local base = v(info.base)
	local outward = if base.X < 0 then -1 else 1
	local wallFace = Vector3.new(outward * (MapLayout.WALL.maxX + 0.6), MapLayout.WALKWAY_Y + 2, info.base.z)
	local foot = Vector3.new(base.X, 0, base.Z)
	local length = (wallFace - foot).Magnitude
	local ladder = Instance.new("Model")
	ladder.Name = "Ladder_" .. side
	local frame = CFrame.lookAt((foot + wallFace) / 2, wallFace)
	local wood = Color3.fromRGB(96, 68, 40)
	for _, offset in { -1.1, 1.1 } do
		local rail = Instance.new("Part")
		rail.Anchored = true
		rail.CanCollide = false
		rail.Size = Vector3.new(0.35, 0.35, length)
		rail.CFrame = frame * CFrame.new(offset, 0, 0)
		rail.Color = wood
		rail.Material = Enum.Material.Wood
		rail.Parent = ladder
	end
	local rungs = math.floor(length / 1.4)
	for i = 1, rungs do
		local rung = Instance.new("Part")
		rung.Anchored = true
		rung.CanCollide = false
		rung.CastShadow = false
		rung.Size = Vector3.new(2.2, 0.22, 0.22)
		rung.CFrame = frame * CFrame.new(0, 0, length / 2 - i * 1.4)
		rung.Color = wood
		rung.Material = Enum.Material.Wood
		rung.Parent = ladder
	end
	ladder.Parent = folder
	ladders[side] = ladder
	Remotes.Notify:FireAllClients(StateNames.Notify.ALERT, `Ladders on the {side} wall! Guard the walls!`)
end

local function climb(invader: Invader)
	invader.mode = "climb"
	local info = MapLayout.LADDERS[invader.side]
	raiseLadder(invader.side)
	local root = invader.unit.root
	local humanoid = invader.unit.humanoid
	local height = humanoid.HipHeight + root.Size.Y / 2
	local outward = if info.base.x < 0 then -1 else 1
	local inward = Vector3.new(-outward, 0, 0)
	local bottom = Vector3.new(info.base.x + inward.X * 1.5, height, info.base.z)
	local lip = Vector3.new(outward * (MapLayout.WALL.maxX - 0.5), MapLayout.WALKWAY_Y + height + 0.5, info.base.z)
	local top = Vector3.new(info.top.x, MapLayout.WALKWAY_Y + height, info.top.z)
	root.Anchored = true
	root.CFrame = CFrame.lookAt(bottom, bottom + inward)
	invader.npc.tracks.climb:Play(0.1)
	task.spawn(function()
		local stages: { { cframe: CFrame, seconds: number } } = {
			{ cframe = CFrame.lookAt(lip, lip + inward), seconds = CLIMB_SECONDS },
			{ cframe = CFrame.lookAt(top, top + inward), seconds = 0.6 },
		}
		for _, stage in stages do
			if not CombatService.alive(invader.unit) then
				return
			end
			local tween = TweenService:Create(
				root,
				TweenInfo.new(stage.seconds, Enum.EasingStyle.Linear),
				{ CFrame = stage.cframe }
			)
			invader.tween = tween
			tween:Play()
			tween.Completed:Wait()
		end
		invader.tween = nil
		if not CombatService.alive(invader.unit) then
			return
		end
		invader.npc.tracks.climb:Stop(0.2)
		root.Anchored = false
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
		invader.mode = "walltop"
		invader.route = { v(info.drop) }
		invader.waypoint = 1
		invader.progressAt = os.clock()
	end)
end

local function removeInvader(invader: Invader)
	if not invaders[invader] then
		return
	end
	invaders[invader] = nil
	aliveCount -= 1
	if invader.tween then
		invader.tween:Cancel()
	end
	if invader.unit.root.Anchored and invader.mode == "climb" then
		invader.unit.root.Anchored = false
	end
	if invader.def.boss then
		State:SetAttribute(StateNames.BOSS_NAME, "")
	end
	updateLeft()
	checkCleared()
end

local function spawnInvader(entry: Waves.Spawn, healthMultiplier: number)
	local def = byId[entry.enemy]
	if not def then
		return
	end
	local rig = Rigs.make(def.id)
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local points = if entry.route == "ladder" then LADDER_ROUTES[entry.side] else ROUTES[entry.side]
	local path = route(points)
	local camp = v(CAMPS[entry.side])
	local angle = math.random() * math.pi * 2
	local start = camp + Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random() * 10
	local height = humanoid.HipHeight + root.Size.Y / 2
	local position = Vector3.new(start.X, height + 0.5, start.Z)
	rig:PivotTo(CFrame.lookAt(position, Vector3.new(path[2].X, position.Y, path[2].Z)))
	humanoid.MaxHealth = math.floor(def.health * healthMultiplier)
	humanoid.Health = humanoid.MaxHealth
	rig.Parent = folder
	local npc = Npc.setup(rig, CollisionGroups.ENEMIES, def.speed)

	local scale = rig:GetScale()
	local unit = CombatService.newUnit({
		model = rig,
		team = "enemy",
		kind = def.id,
		armor = def.armor,
		radius = if def.gateOnly then 5 else 1.5 * scale,
		boss = def.boss,
		gold = def.gold,
		xp = def.xp,
		knockbackResist = if def.gateOnly then 1 elseif def.boss then 0.9 else math.clamp(def.armor, 0, 0.6),
	})
	local invader: Invader = {
		unit = unit,
		npc = npc,
		def = def,
		side = entry.side,
		route = path,
		waypoint = 2,
		mode = if entry.route == "ladder" then "ladder" else "march",
		target = nil,
		nextAttack = 0,
		nextScan = 0,
		spread = Vector3.new((math.random() - 0.5) * 16, 0, (math.random() - 0.5) * 6),
		progressAt = os.clock(),
		progressPos = position,
		tween = nil,
	}
	unit.onDied = function()
		if def.boss then
			Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, `{def.name} has fallen!|Ravenhold cheers`)
		end
		removeInvader(invader)
	end
	CombatService.register(unit)
	invaders[invader] = true
	aliveCount += 1

	if def.boss then
		State:SetAttribute(StateNames.BOSS_NAME, def.name)
		State:SetAttribute(StateNames.BOSS_MAX_HEALTH, humanoid.MaxHealth)
		State:SetAttribute(StateNames.BOSS_HEALTH, humanoid.MaxHealth)
		humanoid.HealthChanged:Connect(function(newHealth)
			State:SetAttribute(StateNames.BOSS_HEALTH, math.max(0, math.floor(newHealth)))
		end)
		Remotes.Notify:FireAllClients(StateNames.Notify.BANNER, `{def.name}|has come for the Princess!`)
		Remotes.Effect:FireAllClients("boss", position)
	end
end

-- Takes an invader out without reward (fell off the world, or the wave was cleared).
local function discard(invader: Invader)
	invader.unit.dead = true
	CombatService.unregister(invader.unit)
	removeInvader(invader)
	invader.unit.model:Destroy()
end

local function goal(invader: Invader): Vector3?
	local mode = invader.mode
	if mode == "gate" then
		if invader.def.gateOnly then
			return RAM_STAND
		end
		return GATE_FRONT + invader.spread
	end
	local waypoint = invader.route[invader.waypoint]
	if waypoint then
		if mode == "march" or mode == "ladder" then
			return waypoint + Vector3.new(invader.spread.X * 0.4, 0, 0)
		end
		return waypoint
	end
	local princess = PrincessService.unit()
	if princess and CombatService.alive(princess) then
		return princess.root.Position
	end
	return nil
end

-- Moves an invader along its road and changes mode at the end of each leg.
local function advance(invader: Invader, position: Vector3)
	local waypoint = invader.route[invader.waypoint]
	if waypoint and flatDistance(position, waypoint) < WAYPOINT_RADIUS then
		invader.waypoint += 1
		invader.progressAt = os.clock()
		if invader.waypoint > #invader.route then
			if invader.mode == "march" then
				invader.mode = "gate"
			elseif invader.mode == "ladder" then
				climb(invader)
			end
		end
	end
	if invader.mode == "gate" and GateService.isBroken() and not invader.def.gateOnly then
		invader.mode = "breach"
		invader.route = BREACH
		invader.waypoint = 2
	end
	if invader.mode == "walltop" and position.Y < MapLayout.WALKWAY_Y - 8 then
		invader.mode = "inside"
		invader.route = { v(MapLayout.PRINCESS_FRONT) }
		invader.waypoint = 1
	end
end

-- An archer's target: a defender within its reach that it has a clear shot
-- at from bow height. It keeps its target while it can still hit it;
-- otherwise it takes the nearest it can see, looking at most every
-- SCAN_INTERVAL. With none, it walks on, so it never stands behind a wall.
local function archerTarget(invader: Invader, position: Vector3, now: number): CombatService.Unit?
	local reach = invader.def.reach
	local from = position + Vector3.new(0, BOW_HEIGHT, 0)
	local function inReach(unit: CombatService.Unit): boolean
		return flatDistance(position, unit.root.Position) - unit.radius <= reach
	end
	local current = invader.target
	if
		current
		and CombatService.alive(current)
		and inReach(current)
		and canTarget(invader, current)
		and CombatService.clearShot(from, current.root.Position)
	then
		return current
	end
	if now < invader.nextScan then
		return nil
	end
	invader.nextScan = now + SCAN_INTERVAL
	local candidates: { Candidate } = {}
	for unit in CombatService.defenders() do
		if unit ~= current and CombatService.alive(unit) and inReach(unit) and canTarget(invader, unit) then
			table.insert(candidates, { unit = unit, distance = flatDistance(position, unit.root.Position) })
		end
	end
	table.sort(candidates, function(a: Candidate, b: Candidate)
		return a.distance < b.distance
	end)
	for _, candidate in candidates do
		if CombatService.clearShot(from, candidate.unit.root.Position) then
			return candidate.unit
		end
	end
	return nil
end

local function think(invader: Invader, now: number)
	local unit = invader.unit
	local def = invader.def
	local npc = invader.npc
	local position = unit.root.Position

	if position.Y < -30 or position.Magnitude > 1200 then
		discard(invader)
		return
	end
	if invader.mode == "climb" then
		return
	end

	local speed = def.speed
	if position.Z < DOUBLE_TIME_UNTIL_Z then
		speed *= DOUBLE_TIME
	end
	if unit.slowUntil > now then
		speed *= 1 - unit.slow
	end
	unit.humanoid.WalkSpeed = speed

	-- Keep, drop or pick a target.
	local target = invader.target
	if def.ranged then
		target = archerTarget(invader, position, now)
	elseif target then
		local distance = flatDistance(position, target.root.Position)
		if
			not CombatService.alive(target)
			or distance > Balance.AGGRO_RANGE * LEASH
			or not canTarget(invader, target)
		then
			target = nil
		end
	end
	if not target and not def.gateOnly and not def.ranged then
		local princess = PrincessService.unit()
		if
			(invader.mode == "breach" or invader.mode == "inside")
			and princess
			and CombatService.alive(princess)
			and flatDistance(position, princess.root.Position) < 18
		then
			target = princess
		else
			target = CombatService.nearest(CombatService.defenders(), position, Balance.AGGRO_RANGE, function(candidate)
				return canTarget(invader, candidate)
			end)
		end
	end
	invader.target = target

	if target then
		local distance = flatDistance(position, target.root.Position) - target.radius
		if distance <= def.reach then
			Npc.stop(npc)
			invader.progressAt = now
			if now >= invader.nextAttack then
				attackDefender(invader, target)
			end
		else
			Npc.moveTo(npc, target.root.Position)
		end
	else
		advance(invader, position)
		if invader.mode == "climb" then
			return
		end
		local destination = goal(invader)
		if invader.mode == "gate" and destination then
			local close = flatDistance(position, destination) < (if def.gateOnly then 2.5 else 4)
			if close then
				Npc.stop(npc)
				invader.progressAt = now
				if now >= invader.nextAttack then
					attackGate(invader)
				end
			else
				Npc.moveTo(npc, destination)
			end
		elseif destination then
			Npc.moveTo(npc, destination)
		end
	end
	Npc.animate(npc)

	-- Unstick anyone who has not moved for a while.
	if (position - invader.progressPos).Magnitude > 3 then
		invader.progressPos = position
		invader.progressAt = now
	elseif now - invader.progressAt > STUCK_TELEPORT_AFTER then
		local destination = goal(invader)
		if destination then
			unit.root.CFrame = CFrame.new(destination + Vector3.new(0, 4, 0))
		end
		invader.progressAt = now
	elseif now - invader.progressAt > STUCK_JUMP_AFTER then
		unit.humanoid.Jump = true
	end
end

-- Runs a wave: spawns its plan over time and calls `cleared` once every
-- invader in it is dead.
function EnemyService.runWave(plan: Waves.Plan, cleared: () -> ())
	EnemyService.clear()
	onCleared = cleared
	knightDamage = plan.knightDamage
	toSpawn = #plan.spawns
	updateLeft()
	spawnThread = task.spawn(function()
		Rigs.waitUntilReady()
		for i, entry in plan.spawns do
			task.wait(if i == 1 then 0.5 else Balance.SPAWN_INTERVAL + entry.pauseBefore)
			while aliveCount >= Balance.MAX_ENEMIES_ALIVE do
				task.wait(0.5)
			end
			local ok, err = pcall(spawnInvader, entry, plan.healthMultiplier)
			if not ok then
				warn(`[EnemyService] could not spawn {entry.enemy}: {err}`)
			end
			toSpawn -= 1
			updateLeft()
		end
		spawnThread = nil
		checkCleared()
	end)
end

-- Removes every invader and ladder at once (a new siege, or a lost one).
function EnemyService.clear()
	onCleared = nil
	if spawnThread then
		task.cancel(spawnThread)
		spawnThread = nil
	end
	for invader in invaders do
		discard(invader)
	end
	table.clear(invaders)
	aliveCount = 0
	toSpawn = 0
	for side, ladder in ladders do
		ladder:Destroy()
		ladders[side] = nil
	end
	State:SetAttribute(StateNames.BOSS_NAME, "")
	updateLeft()
end

-- Takes down the ladders once a wave is over.
function EnemyService.removeLadders()
	for side, ladder in ladders do
		ladder:Destroy()
		ladders[side] = nil
	end
end

function EnemyService.aliveCount(): number
	return aliveCount
end

function EnemyService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Invaders"
	folder.Parent = workspace
	State:SetAttribute(StateNames.ENEMIES_LEFT, 0)
	State:SetAttribute(StateNames.BOSS_NAME, "")
	State:SetAttribute(StateNames.BOSS_HEALTH, 0)
	State:SetAttribute(StateNames.BOSS_MAX_HEALTH, 0)
	task.spawn(Rigs.load)
end

function EnemyService.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local now = os.clock()
		for invader in invaders do
			local ok, err = pcall(think, invader, now)
			if not ok then
				warn(`[EnemyService] {invader.def.id}: {err}`)
				discard(invader)
			end
		end
	end)
end

return EnemyService
