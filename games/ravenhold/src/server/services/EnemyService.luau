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
--
-- Every melee blow has a wind-up during which the invader stands still, so a
-- knight can step away or dodge; heavy blows and slams are marked on the ground
-- (Remotes.Telegraph) and strike everyone in the mark. Champions carry a trait
-- (config/Champions). An omen's paymaster fights nobody: he walks to the gate,
-- then runs for the camp with the gold.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Balance = require(ReplicatedStorage.Shared.config.Balance)
local ChampionConfig = require(ReplicatedStorage.Shared.config.Champions)
local Champions = require(ReplicatedStorage.Shared.logic.Champions)
local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local CombatConfig = require(ReplicatedStorage.Shared.config.Combat)
local Enemies = require(ReplicatedStorage.Shared.config.Enemies)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Waves = require(ReplicatedStorage.Shared.logic.Waves)
local CombatService = require(script.Parent.CombatService)
local GateService = require(script.Parent.GateService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local PrincessService = require(script.Parent.PrincessService)
local Npc = require(script.Parent.Parent.npc.Npc)
local Rigs = require(script.Parent.Parent.npc.Rigs)
local State = require(script.Parent.Parent.State)

local TICK = 0.1
local ARROW_SPEED = 110 -- studs per second
local BOW_HEIGHT = 1.5 -- arrows leave this far above the root, and aim this far above the target's
-- (head and shoulders: what shows of a defender over a crenel sill)
local SCAN_INTERVAL = 0.5 -- an archer with no clear shot looks for another this often
local WINDUP_ATTRIBUTE = "Windup" -- on an invader's model: server time at which its blow lands
local SWING_STRIKES_AT = 0.5 -- how far into the swing animations the blade comes down
local REACH_SLACK = 1 -- a blow still lands on someone this far beyond reach
local MAX_STRIKERS = 3 -- ordinary invaders swinging at one knight at the same moment
local STRIKER_REST = 0.35 -- seconds after its blow before an invader's place is free
local CIRCLE_STEP = 0.6 -- radians around the knight that a waiting invader walks toward
local CIRCLE_SPEED = 0.5 -- times its ordinary speed
local SLAM_FROM = 0.75 -- a boss slams when its target is within this share of the slam's radius
local LEASH = 1.8 -- drop a target this many times the aggro range away
local WAYPOINT_RADIUS = 4
local DOUBLE_TIME_UNTIL_Z = -190 -- invaders hurry until they reach the bridge road
local DOUBLE_TIME = 2
local MARCH_SPEED_MIN, MARCH_SPEED_MAX = 16, 30 -- on the road beyond the bridge
-- With no more than STRAGGLERS invaders on the field, the next group starts
-- from the MUSTER on its road rather than the camp, unless a knight is near
-- enough to see it appear. It leaves about 8 s of walking to the bridge.
local STRAGGLERS = 2
local MUSTER: { [string]: Vector3 } = {
	west = Vector3.new(-120, 0, -233),
	east = Vector3.new(120, 0, -233),
}
local MUSTER_NEXT = 3 -- the road's waypoint after the muster
local MUSTER_HIDDEN = 100 -- studs
local HURRY = 1.5 -- the last STRAGGLERS of a wave walk this much faster
local LAST_SHOT = 30 -- and their archers come this close to shoot, or knights would wait on one across the river
local CLIMB_SECONDS = 3.5
local STUCK_JUMP_AFTER = 1.5
local STUCK_AFTER = 5 -- no nearer its goal for this long: moved along the road
local STUCK_STRAGGLER_AFTER = 3
local GIVE_UP_CHASE = 6 -- after a chase that got stuck, picks nobody for this long
local COME_DOWN = 8 -- nor that knight again until they move this far from there, or stand within its reach
local RAM_LINGER = 15 -- a ram whose gate is already down falls apart after this long
local FLEE_SPEED = 17 -- the paymaster running off; a knight runs at 20
local SAME_LEVEL = 7 -- melee needs targets within this height
local RAM_STAND = Vector3.new(0, 0, MapLayout.WALL.minZ - 3.5) -- where a ram's log meets the doors

type Mode = "march" | "gate" | "breach" | "ladder" | "climb" | "walltop" | "inside" | "flee"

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
	goal: Vector3?, -- the point it is walking to, and the nearest it has come
	nearest: number,
	ignoreUntil: number, -- picks no one to fight until then
	outOfReach: { unit: CombatService.Unit, at: Vector3 }?, -- whom it could not get at, and where
	tween: Tween?,
	trait: Champions.Trait?,
	rally: number, -- bonus from a banner-bearer near by
	blows: number,
	busyUntil: number, -- winding up a blow, standing still
	strikes: CombatService.Unit?, -- whom its last blow was at, holding a place until strikesUntil
	strikesUntil: number,
	nextSlam: number,
	turn: number, -- which way it circles: 1 or -1
	doneAt: number?, -- a ram: when it found the gate already down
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
local thisWave = { wave = 1, knightDamage = 1, speed = 1, damage = 1, gold = 1 } -- from the wave's plan
local bannerBearers: { Invader } = {} -- champions who drive on those near them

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
-- A ladder squad keeps to the road until it is over the bridge.
local function ladderRoad(side: string): { MapLayout.Point }
	local points: { MapLayout.Point } = {}
	local ladder = LADDER_ROUTES[side]
	for _, point in ROUTES[side] do
		if point.z < ladder[1].z then
			table.insert(points, point)
		end
	end
	for _, point in ladder do
		table.insert(points, point)
	end
	return points
end
local CAMPS: { [string]: MapLayout.Point } = {
	west = MapLayout.ENEMY_SPAWNS.west,
	east = MapLayout.ENEMY_SPAWNS.east,
}
local GATE_FRONT = v(MapLayout.GATE_FRONT)
local BREACH = route(MapLayout.BREACH_ROUTE)
local FLEE = { Vector3.new(0, 0, -118), Vector3.new(0, 0, -170), Vector3.new(0, 0, -186), Vector3.new(-90, 0, -215) }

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

type Candidate = { unit: CombatService.Unit, distance: number }

local function announce(kind: string, text: string)
	Remotes.Notify:FireAllClients(kind, text)
end

-- Starts a blow that lands `seconds` from now: the invader stands still, the
-- swing is timed so the blade comes down then, and `land` runs if it still lives.
local function windUp(invader: Invader, seconds: number, land: () -> ())
	local npc = invader.npc
	local model = invader.unit.model
	invader.busyUntil = os.clock() + seconds
	model:SetAttribute(WINDUP_ATTRIBUTE, workspace:GetServerTimeNow() + seconds)
	Npc.stop(npc)
	Npc.swing(npc)
	local track = if npc.swing % 3 == 0 then npc.tracks.lunge else npc.tracks.slash -- as Npc.swing picks
	if track.Length > 0 then
		track:AdjustSpeed(track.Length * SWING_STRIKES_AT / seconds)
	end
	task.delay(seconds, function()
		model:SetAttribute(WINDUP_ATTRIBUTE, nil)
		if CombatService.alive(invader.unit) then
			track:AdjustSpeed(1)
			land()
		end
	end)
end

-- One blow landing on one defender. `share` is 1 for an ordinary blow.
local function strike(invader: Invader, target: CombatService.Unit, share: number)
	local trait = invader.trait
	local damage = invader.def.damage * thisWave.damage * (1 + invader.rally) * share
	if trait then
		damage *= trait.damage
	end
	if target.player then
		damage *= thisWave.knightDamage
	end
	local done = CombatService.damageDefender(target, damage, invader.unit)
	if trait and trait.leech > 0 and done > 0 and CombatService.alive(invader.unit) then
		local humanoid = invader.unit.humanoid
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + done * trait.leech)
	end
end

-- The ground under a fighter, who may be in the air.
local function groundUnder(root: BasePart): Vector3
	local hit = CombatService.shotHit(root.Position, Vector3.new(0, -30, 0))
	return if hit then hit.Position else root.Position - Vector3.new(0, 3, 0)
end

-- A blow marked on the ground that strikes every defender still in the mark.
local function markedBlow(invader: Invader, centre: Vector3, radius: number, share: number, seconds: number)
	Remotes.Telegraph:FireAllClients(centre, radius, seconds)
	windUp(invader, seconds, function()
		local struck: { CombatService.Unit } = {}
		for unit in CombatService.defenders() do
			local position = unit.root.Position
			local reach = radius + (if unit.kind == "princess" then unit.radius else 0)
			if flatDistance(position, centre) <= reach and math.abs(position.Y - centre.Y) <= SAME_LEVEL + 3 then
				table.insert(struck, unit)
			end
		end
		for _, unit in struck do
			strike(invader, unit, share)
		end
	end)
end

local function slam(invader: Invader, now: number)
	invader.nextSlam = now + CombatConfig.SLAM_WINDUP + CombatConfig.SLAM_COOLDOWN
	invader.nextAttack = now + CombatConfig.SLAM_WINDUP + invader.def.cooldown / 2
	markedBlow(
		invader,
		groundUnder(invader.unit.root),
		CombatConfig.SLAM_RADIUS,
		CombatConfig.SLAM_DAMAGE,
		CombatConfig.SLAM_WINDUP
	)
end

local function cooldown(invader: Invader): number
	return invader.def.cooldown * (0.85 + math.random() * 0.3)
end

local function shoot(invader: Invader, target: CombatService.Unit)
	local def = invader.def
	invader.nextAttack = os.clock() + cooldown(invader)
	Npc.face(invader.npc, target.root.Position)
	Npc.swing(invader.npc)
	local from = invader.unit.root.Position + Vector3.new(0, BOW_HEIGHT, 0)
	local mark = target.root.Position + Vector3.new(0, BOW_HEIGHT, 0)
	local chance = Combat.hitChance(Balance.ENEMY_ARCHER_ACCURACY, flatDistance(from, mark), def.reach)
	if math.random() < chance then
		local duration = (mark - from).Magnitude / ARROW_SPEED
		local model = invader.unit.model
		model:SetAttribute(WINDUP_ATTRIBUTE, workspace:GetServerTimeNow() + duration)
		Remotes.Projectile:FireAllClients("arrow", from, mark, duration)
		task.delay(duration, function()
			model:SetAttribute(WINDUP_ATTRIBUTE, nil)
			strike(invader, target, 1)
		end)
	else
		local to = CombatService.missPoint(from, target)
		Remotes.Projectile:FireAllClients("arrow", from, to, (to - from).Magnitude / ARROW_SPEED)
	end
end

local function attackDefender(invader: Invader, target: CombatService.Unit)
	local def = invader.def
	local now = os.clock()
	invader.blows += 1
	Npc.face(invader.npc, target.root.Position)
	local heavy = (def.heavy or invader.trait ~= nil) and invader.blows % CombatConfig.HEAVY_EVERY == 0
	local seconds = if heavy then CombatConfig.HEAVY_WINDUP else CombatConfig.WINDUP
	invader.nextAttack = now + math.max(cooldown(invader), seconds) + (if heavy then CombatConfig.WINDUP else 0)
	invader.strikes = target
	invader.strikesUntil = now + seconds + STRIKER_REST
	if heavy then
		markedBlow(
			invader,
			groundUnder(target.root),
			CombatConfig.HEAVY_RADIUS,
			CombatConfig.HEAVY_DAMAGE,
			CombatConfig.HEAVY_WINDUP
		)
		return
	end
	windUp(invader, seconds, function()
		if CombatService.alive(target) then
			local from, to = invader.unit.root.Position, target.root.Position
			local distance = flatDistance(from, to) - target.radius
			if distance <= def.reach + REACH_SLACK and math.abs(to.Y - from.Y) <= SAME_LEVEL + 3 then
				strike(invader, target, 1)
			end
		end
	end)
end

-- Whether there is room to swing at a target: a crowd takes turns on a knight,
-- but bosses and champions wait for nobody.
local function mayStrike(invader: Invader, target: CombatService.Unit, now: number): boolean
	if not target.player or invader.def.boss or invader.trait then
		return true
	end
	local striking = 0
	for other in invaders do
		if other ~= invader and other.strikes == target and other.strikesUntil > now then
			striking += 1
		end
	end
	return striking < MAX_STRIKERS
end

-- Waiting for a turn: walks slowly around the target, or stands on the bridge.
local function circle(invader: Invader, target: CombatService.Unit, position: Vector3)
	local bridge = MapLayout.BRIDGE
	local centre = target.root.Position
	local offset = Vector3.new(position.X - centre.X, 0, position.Z - centre.Z)
	if offset.Magnitude < 0.5 or (centre.Z > bridge.minZ - 10 and centre.Z < bridge.maxZ + 10) then
		Npc.stop(invader.npc)
		return
	end
	invader.unit.humanoid.WalkSpeed *= CIRCLE_SPEED
	local around = CFrame.Angles(0, CIRCLE_STEP * invader.turn, 0):VectorToWorldSpace(offset.Unit)
	Npc.moveTo(invader.npc, centre + around * math.max(3, invader.def.reach - 1))
end

local function attackGate(invader: Invader)
	invader.nextAttack = os.clock() + math.max(cooldown(invader), CombatConfig.WINDUP)
	Npc.face(invader.npc, Vector3.new(invader.unit.root.Position.X, 0, MapLayout.WALL.minZ + 5))
	windUp(invader, CombatConfig.WINDUP, function()
		GateService.damage(invader.def.gateDamage)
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
	local bearer = table.find(bannerBearers, invader)
	if bearer then
		table.remove(bannerBearers, bearer)
	end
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

-- A champion's or the paymaster's name over his head. Walls hide it.
local function nameplate(root: BasePart, scale: number, title: string, hint: string)
	root:SetAttribute(StateNames.Nameplate.TITLE, title)
	root:SetAttribute(StateNames.Nameplate.HINT, hint)
	root:SetAttribute(StateNames.Nameplate.HEIGHT, 4.2 * scale)
	root:SetAttribute(StateNames.Nameplate.RANGE, 80)
	CollectionService:AddTag(root, StateNames.Nameplate.TAG)
end

-- Pays every knight for a champion or the paymaster. The one who struck him
-- down has had the gold, and the ordinary experience, from CombatService.
local function payEveryone(killer: Player, gold: number, xp: number)
	for _, player in Players:GetPlayers() do
		if player ~= killer then
			PlayerDataService.addGold(player, gold)
			Remotes.Notify:FireClient(player, StateNames.Notify.GOLD, `+{gold}`)
		end
		PlayerDataService.addXp(player, xp)
	end
end

local function spawnInvader(entry: Waves.Spawn, healthMultiplier: number, fromMuster: boolean)
	local def = byId[entry.enemy]
	if not def then
		return
	end
	local champion = entry.champion
	local trait = if champion then Champions.trait(champion.trait) else nil
	local rig = Rigs.make(def.look or def.id)
	if def.look then
		rig:ScaleTo(def.scale)
	end
	if trait then
		rig:ScaleTo(rig:GetScale() * ChampionConfig.SCALE)
	end
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local points = if entry.route == "ladder" then ladderRoad(entry.side) else ROUTES[entry.side]
	local path = route(points)
	local from = if fromMuster then MUSTER[entry.side] else v(CAMPS[entry.side])
	local waypoint = if fromMuster then MUSTER_NEXT else 2
	local angle = math.random() * math.pi * 2
	local start = from
		+ Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.random() * (if fromMuster then 6 else 10)
	local height = humanoid.HipHeight + root.Size.Y / 2
	local position = Vector3.new(start.X, height + 0.5, start.Z)
	rig:PivotTo(CFrame.lookAt(position, Vector3.new(path[waypoint].X, position.Y, path[waypoint].Z)))
	humanoid.MaxHealth = math.floor(def.health * healthMultiplier * (if trait then trait.health else 1))
	humanoid.Health = humanoid.MaxHealth
	rig.Parent = folder
	local npc = Npc.setup(rig, CollisionGroups.ENEMIES, def.speed)

	local scale = rig:GetScale()
	local armor = if trait then math.min(0.8, def.armor + trait.armor) else def.armor
	local pay = if def.guest
		then Waves.purse(thisWave.wave)
		elseif trait then def.gold * ChampionConfig.GOLD
		else def.gold
	local gold = math.floor(pay * thisWave.gold + 0.5)
	local unit = CombatService.newUnit({
		model = rig,
		team = "enemy",
		kind = def.id,
		armor = armor,
		radius = if def.gateOnly then 5 else 1.5 * scale,
		boss = def.boss,
		champion = trait ~= nil,
		gold = gold,
		xp = def.xp,
		knockbackResist = if def.gateOnly
			then 1
			elseif def.boss then 0.9
			elseif trait then 0.6
			else math.clamp(armor, 0, 0.6),
	})
	local invader: Invader = {
		unit = unit,
		npc = npc,
		def = def,
		side = entry.side,
		route = path,
		waypoint = waypoint,
		mode = if entry.route == "ladder" then "ladder" else "march",
		target = nil,
		nextAttack = 0,
		nextScan = 0,
		spread = Vector3.new((math.random() - 0.5) * 16, 0, (math.random() - 0.5) * 6),
		progressAt = os.clock(),
		progressPos = position,
		goal = nil,
		nearest = math.huge,
		ignoreUntil = 0,
		tween = nil,
		trait = trait,
		rally = 0,
		blows = 0,
		busyUntil = 0,
		strikes = nil,
		strikesUntil = 0,
		nextSlam = 0,
		turn = if math.random() < 0.5 then 1 else -1,
		doneAt = nil,
	}
	local title = if champion and trait then `{champion.name} {trait.title}` else def.name
	if trait then
		nameplate(root, scale, title, trait.hint)
		if trait.rally > 0 then
			table.insert(bannerBearers, invader)
		end
	elseif def.guest then
		nameplate(root, scale, title, "Carries the horde's pay. Catch him!")
	end
	unit.onDied = function(killer: Player?)
		CollectionService:RemoveTag(root, StateNames.Nameplate.TAG)
		if killer and (trait or def.guest) then
			payEveryone(killer, gold, if trait then def.xp * (ChampionConfig.XP - 1) else 0)
			announce(StateNames.Notify.TOAST, `{title} has fallen! +{gold} gold for every knight`)
		end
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

-- The paymaster turns for home, from the first point of the way back that is
-- still ahead of him.
local function flee(invader: Invader, position: Vector3)
	invader.mode = "flee"
	invader.route = FLEE
	invader.waypoint = 1
	while FLEE[invader.waypoint] and FLEE[invader.waypoint].Z > position.Z do
		invader.waypoint += 1
	end
	announce(StateNames.Notify.ALERT, "The paymaster is running! Catch him before he is over the bridge!")
end

local function hasArrived(invader: Invader, position: Vector3, waypoint: Vector3): boolean
	if flatDistance(position, waypoint) < WAYPOINT_RADIUS then
		return true
	end
	-- Its own spot beside the waypoint: MoveTo stops about a stud short of it,
	-- which can be more than WAYPOINT_RADIUS from the waypoint itself.
	local own = goal(invader)
	if own and flatDistance(position, own) < WAYPOINT_RADIUS then
		return true
	end
	-- Already past it on the straight road over the bridge (after a fight, say).
	return (invader.mode == "march" or invader.mode == "ladder")
		and waypoint.X == 0
		and math.abs(position.X) < MapLayout.BRIDGE.maxX - 2
		and position.Z > waypoint.Z
end

-- Moves an invader along its road and changes mode at the end of each leg.
local function advance(invader: Invader, position: Vector3)
	local waypoint = invader.route[invader.waypoint]
	if waypoint and hasArrived(invader, position, waypoint) then
		invader.waypoint += 1
		if invader.waypoint > #invader.route then
			if invader.mode == "march" then
				if invader.def.guest then
					flee(invader, position)
				else
					invader.mode = "gate"
				end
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

-- An archer's target: a defender within its reach whose head and shoulders it
-- has a clear shot at from bow height. It keeps its target while it can still hit it;
-- otherwise it takes the nearest it can see, looking at most every
-- SCAN_INTERVAL. With none, it walks on, so it never stands behind a wall.
local function archerTarget(invader: Invader, position: Vector3, now: number, straggler: boolean): CombatService.Unit?
	local reach = if straggler then math.min(LAST_SHOT, invader.def.reach) else invader.def.reach
	local up = Vector3.new(0, BOW_HEIGHT, 0)
	local from = position + up
	local function inReach(unit: CombatService.Unit): boolean
		return flatDistance(position, unit.root.Position) - unit.radius <= reach
	end
	local current = invader.target
	if
		current
		and CombatService.alive(current)
		and inReach(current)
		and canTarget(invader, current)
		and CombatService.clearShot(from, current.root.Position + up)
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
		if CombatService.clearShot(from, candidate.unit.root.Position + up) then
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

	if invader.busyUntil > now then
		Npc.animate(npc)
		return
	end

	invader.rally = 0
	for _, bearer in bannerBearers do
		if
			bearer ~= invader
			and bearer.trait
			and flatDistance(position, bearer.unit.root.Position) <= ChampionConfig.RALLY_RADIUS
		then
			invader.rally = math.max(invader.rally, bearer.trait.rally)
		end
	end
	local straggler = toSpawn <= 0 and aliveCount <= STRAGGLERS

	-- Keep, drop or pick a target.
	local target = invader.target
	if def.ranged then
		target = archerTarget(invader, position, now, straggler)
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
	if not target and not def.gateOnly and not def.guest and not def.ranged and now >= invader.ignoreUntil then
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
				local missed = invader.outOfReach
				return canTarget(invader, candidate)
					and not (
						missed
						and missed.unit == candidate
						and flatDistance(position, candidate.root.Position) - candidate.radius > def.reach
						and (candidate.root.Position - missed.at).Magnitude < COME_DOWN
					)
			end)
		end
	end
	invader.target = target

	local speed = def.speed * thisWave.speed * (1 + invader.rally) * (if invader.trait then invader.trait.speed else 1)
	if invader.mode == "flee" then
		speed = FLEE_SPEED
	elseif not target then
		if position.Z < DOUBLE_TIME_UNTIL_Z then
			speed = math.clamp(speed * DOUBLE_TIME, MARCH_SPEED_MIN, MARCH_SPEED_MAX)
		elseif straggler then
			speed *= HURRY
		end
	end
	if unit.slowUntil > now then
		speed *= 1 - unit.slow
	end
	unit.humanoid.WalkSpeed = speed

	if target then
		invader.goal = nil
		local distance = flatDistance(position, target.root.Position) - target.radius
		if def.slam and now >= invader.nextSlam and distance <= CombatConfig.SLAM_RADIUS * SLAM_FROM then
			invader.progressAt = now
			slam(invader, now)
		elseif distance <= def.reach then
			invader.progressAt = now
			if now < invader.nextAttack then
				Npc.stop(npc)
			elseif def.ranged then
				Npc.stop(npc)
				shoot(invader, target)
			elseif mayStrike(invader, target, now) then
				attackDefender(invader, target)
			else
				circle(invader, target, position)
			end
		else
			Npc.moveTo(npc, target.root.Position)
		end
		-- A chase gets on as long as the invader covers ground; hopping does not count.
		if flatDistance(position, invader.progressPos) > 3 then
			invader.progressPos = position
			invader.progressAt = now
		end
	else
		advance(invader, position)
		if invader.mode == "climb" then
			return
		end
		if invader.mode == "flee" and not invader.route[invader.waypoint] then
			announce(StateNames.Notify.TOAST, "The paymaster got away with the gold")
			discard(invader)
			return
		end
		if def.guest and straggler and invader.mode == "march" and position.Z > FLEE[1].Z then
			flee(invader, position)
		end
		local destination = goal(invader)
		if destination then
			-- On the road it gets on only by coming nearer its goal than ever before.
			local away = flatDistance(position, destination)
			if invader.goal ~= destination then
				invader.goal = destination
				invader.nearest = away
				invader.progressAt = now
			elseif away < invader.nearest - 1 then
				invader.nearest = away
				invader.progressAt = now
			end
			if invader.mode == "gate" and away < (if def.gateOnly then 2.5 else 4) then
				invader.progressAt = now
				Npc.stop(npc)
				if def.gateOnly and GateService.isBroken() then
					-- Nothing left to batter, and a wave must not wait on it.
					local doneAt = invader.doneAt or now
					invader.doneAt = doneAt
					if now - doneAt > RAM_LINGER then
						unit.humanoid.Health = 0
						return
					end
				elseif now >= invader.nextAttack then
					attackGate(invader)
				end
			else
				Npc.moveTo(npc, destination)
			end
		end
	end
	Npc.animate(npc)

	local stuckFor = now - invader.progressAt
	if stuckFor > (if straggler then STUCK_STRAGGLER_AFTER else STUCK_AFTER) then
		invader.progressAt = now
		if target then
			-- It cannot get at this one: back to the road, and on to the gate.
			invader.outOfReach = { unit = target, at = target.root.Position }
			invader.target = nil
			invader.ignoreUntil = now + GIVE_UP_CHASE
		else
			-- Set down on the road itself, not on its own spot beside it, which may be the snag.
			invader.spread = Vector3.zero
			local destination = goal(invader)
			if destination then
				local height = unit.humanoid.HipHeight + unit.root.Size.Y / 2
				unit.root.AssemblyLinearVelocity = Vector3.zero
				unit.root.CFrame = CFrame.new(destination + Vector3.new(0, height + 1, 0)) * unit.root.CFrame.Rotation
			end
		end
	elseif stuckFor > STUCK_JUMP_AFTER then
		unit.humanoid.Jump = true
	end
end

-- Whether no knight is near enough to see invaders appear at the musters.
local function musterHidden(): boolean
	for unit in CombatService.defenders() do
		if unit.player then
			for _, point in MUSTER do
				if flatDistance(unit.root.Position, point) < MUSTER_HIDDEN then
					return false
				end
			end
		end
	end
	return true
end

-- Runs a wave: spawns its plan over time and calls `cleared` once every
-- invader in it is dead.
function EnemyService.runWave(plan: Waves.Plan, cleared: () -> ())
	EnemyService.clear()
	onCleared = cleared
	thisWave = {
		wave = plan.wave,
		knightDamage = plan.knightDamage,
		speed = plan.speed,
		damage = plan.damage,
		gold = plan.gold,
	}
	toSpawn = #plan.spawns
	updateLeft()
	spawnThread = task.spawn(function()
		Rigs.waitUntilReady()
		local fromMuster = false
		for i, entry in plan.spawns do
			task.wait(if i == 1 then 0.5 else plan.spawnInterval)
			-- The pause before a group ends at once when the field is empty.
			local resumeAt = os.clock() + entry.pauseBefore
			while os.clock() < resumeAt and aliveCount > 0 do
				task.wait(0.2)
			end
			if i == 1 or entry.pauseBefore > 0 then
				fromMuster = aliveCount <= STRAGGLERS and musterHidden()
			end
			while aliveCount >= Balance.MAX_ENEMIES_ALIVE do
				task.wait(0.5)
			end
			local ok, err = pcall(spawnInvader, entry, plan.healthMultiplier, fromMuster)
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
	table.clear(bannerBearers)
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
