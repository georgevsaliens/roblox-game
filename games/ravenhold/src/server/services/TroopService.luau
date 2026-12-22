--!strict
-- Ravenhold's hired soldiers. Every soldier fights on foot and follows the
-- knight who hired them, keeping a place in a loose band behind them and
-- fighting any invader that comes near the knight. While the knight is dead
-- they hold where they stand. A soldier who falls is gone until another is
-- hired. Kills pay the knight who hired them.
--
-- Getting there (logic/Follow decides which): a soldier walks straight when
-- the line is clear and level, and otherwise follows a path from
-- PathfindingService (around buildings, up the wall stairs, over the bridge).
-- Paths are computed one at a time by a worker thread, a few per second in
-- all. A soldier on the other side of the north wall goes through the sally
-- port, whose barrier the navigation mesh would treat as solid. A soldier who
-- is stuck or falls far behind is moved next to the knight.

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Follow = require(ReplicatedStorage.Shared.logic.Follow)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.logic.Shop)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Troops = require(ReplicatedStorage.Shared.config.Troops)
local CombatService = require(script.Parent.CombatService)
local Npc = require(script.Parent.Parent.npc.Npc)
local Rigs = require(script.Parent.Parent.npc.Rigs)
local KnightStats = require(script.Parent.Parent.KnightStats)
local State = require(script.Parent.Parent.State)

local TICK = 0.1
local GUARD_RADIUS = 30 -- soldiers fight invaders this close to their knight
local LEASH = 45 -- and never chase farther than this from them
local SAME_LEVEL = 8 -- only invaders within this height of the knight
local REACH_RISE = 6 -- and a blow lands only on an invader within this height
local SLOT_SLACK = 3 -- a soldier this close to their place in the band stands still
local SLOT_RISE = 4 -- (and at about the same height)
local MELEE_WINDUP = 0.25
local PATH_GAP = 1 / 10 -- one path computed at a time, at most ten a second for all soldiers
local WAYPOINT_REACHED = 3 -- studs (on the ground plane) at which a waypoint counts as reached
local PROGRESS_STEP = 3 -- moving this far on the ground plane counts as progress for the stuck check
local PROBE_SPACING = 6 -- studs between ground checks along a straight line
local MAX_PROBES = 8
local DROP = 4 -- ground farther below the feet than this is a drop, not a walk
local CATCHUP_LEVEL = 4 -- a catch-up spot is on ground within this height of the knight's
-- The pathfinding agent: an R15 soldier is about 5 studs tall and 2 wide.
local AGENT = {
	AgentRadius = 2,
	AgentHeight = 5,
	AgentCanJump = true,
	AgentCanClimb = false,
	WaypointSpacing = 4,
	Costs = { Water = 20 }, -- swim only when there is no bridge
}
-- Where to try putting a soldier who catches up, after their own place in the
-- band: just behind the knight, then beside them.
local CATCHUP_OFFSETS = {
	Vector3.new(0, 0, 4),
	Vector3.new(-3, 0, 3),
	Vector3.new(3, 0, 3),
	Vector3.new(0, 0, 7),
	Vector3.new(-4, 0, 0),
	Vector3.new(4, 0, 0),
}
-- Places in the band, relative to the knight: x to the right, z behind.
local SLOTS = {
	Vector3.new(-4, 0, 4),
	Vector3.new(4, 0, 4),
	Vector3.new(0, 0, 6),
	Vector3.new(-8, 0, 7),
	Vector3.new(8, 0, 7),
	Vector3.new(-4, 0, 9),
	Vector3.new(4, 0, 9),
	Vector3.new(0, 0, 12),
	Vector3.new(-8, 0, 12),
	Vector3.new(8, 0, 12),
	Vector3.new(-4, 0, 15),
	Vector3.new(4, 0, 15),
}

type Soldier = {
	unit: CombatService.Unit,
	npc: Npc.Npc,
	def: Troops.Troop,
	slot: number,
	nextAttack: number,
	swingUntil: number,
	owner: Player,
	height: number, -- from the ground to the root part's centre
	-- Walking a computed path:
	path: Path,
	waypoints: { PathWaypoint }?, -- nil when there is no path to follow
	waypoint: number, -- index of the waypoint being walked to
	jumpedFor: number, -- the Jump waypoint already jumped for
	pathGoal: Vector3?, -- where the last path was computed to
	pathAt: number?, -- when it was computed
	blocked: boolean, -- Path.Blocked fired ahead of the soldier
	queued: boolean, -- waiting for the path worker
	wanted: Vector3?, -- where the worker should compute the next path to
	-- The stuck check:
	anchor: Vector3,
	progressAt: number,
}

local TroopService = {}

local soldiers: { [Soldier]: boolean } = {}
local folder: Folder
local pathQueue: { Soldier } = {}

-- Ground checks see what a knight would stand on: Debris collides only with the
-- world, and RespectCanCollide skips pass-through scenery.
local probeParams = RaycastParams.new()
probeParams.CollisionGroup = CollisionGroups.DEBRIS
probeParams.RespectCanCollide = true
-- Room checks for a catch-up spot see what would block a soldier.
local roomParams = OverlapParams.new()
roomParams.CollisionGroup = CollisionGroups.DEFENDERS
roomParams.RespectCanCollide = true

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function point(v: Vector3): MapLayout.Point
	return { x = v.X, y = v.Y, z = v.Z }
end

-- The knight's frame with the tilt taken out (a falling or jumping knight).
local function flatFrame(knight: BasePart): CFrame
	local look = knight.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(knight.Position, knight.Position + flat)
end

-- The height of dry ground under a point, within `depth` studs, or nil (a drop or water).
local function groundBelow(from: Vector3, depth: number): number?
	local hit = workspace:Raycast(from, Vector3.new(0, -depth, 0), probeParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

-- Whether a soldier can walk straight from `from` to `to` (both at root
-- height): nothing solid in the way, and dry ground all along the line.
local function lineClear(from: Vector3, to: Vector3, height: number): boolean
	if not CombatService.clearShot(from, to) then
		return false
	end
	local offset = to - from
	local probes = math.min(MAX_PROBES, math.floor(flatDistance(from, to) / PROBE_SPACING))
	for i = 1, probes do
		if not groundBelow(from + offset * (i / (probes + 1)), height + DROP) then
			return false
		end
	end
	return true
end

-- Whether a soldier standing with their root at `spot` would be inside nothing solid.
local function roomAt(spot: Vector3, height: number): boolean
	local feet = spot.Y - height
	local parts = workspace:GetPartBoundsInBox(CFrame.new(spot.X, feet + 3, spot.Z), Vector3.new(2, 4.4, 2), roomParams)
	for _, part in parts do
		if not part:IsA("Terrain") then
			return false
		end
	end
	return true
end

local function count(): number
	local n = 0
	for _ in soldiers do
		n += 1
	end
	return n
end

local function updateCounts()
	State:SetAttribute(StateNames.MELEE_TROOPS, count())
end

local function findTroop(id: string): Troops.Troop?
	for _, troop in Troops do
		if troop.id == id then
			return troop
		end
	end
	return nil
end

-- The first place in the band not taken by another of this knight's soldiers.
local function freeSlot(owner: Player): number
	local taken: { [number]: boolean } = {}
	for soldier in soldiers do
		if soldier.owner == owner then
			taken[soldier.slot] = true
		end
	end
	for i = 1, #SLOTS do
		if not taken[i] then
			return i
		end
	end
	return #SLOTS
end

-- The knight's root part, if they are alive.
local function ownerRoot(owner: Player): BasePart?
	local character = owner.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function remove(soldier: Soldier)
	if not soldiers[soldier] then
		return
	end
	soldiers[soldier] = nil
	soldier.unit.dead = true
	CombatService.unregister(soldier.unit)
	soldier.path:Destroy()
	updateCounts()
end

-- A free spot for a soldier's root near the knight: their place in the band,
-- else just behind or beside the knight; on ground at the knight's level, in
-- plain sight of them (so never inside or beyond a wall), with room to stand.
-- Falls back to the knight's own spot (soldiers and knights pass through each other).
local function spotNear(knight: BasePart, slot: number, height: number): Vector3
	local frame = flatFrame(knight)
	local knightGround = groundBelow(knight.Position, height + 8) or knight.Position.Y - height
	local offsets = { SLOTS[slot] }
	for _, offset in CATCHUP_OFFSETS do
		table.insert(offsets, offset)
	end
	for _, offset in offsets do
		local place = (frame * CFrame.new(offset)).Position
		if CombatService.clearShot(knight.Position, place) then
			local ground = groundBelow(place + Vector3.new(0, 2, 0), height + 2 + DROP + CATCHUP_LEVEL)
			if ground and math.abs(ground - knightGround) <= CATCHUP_LEVEL then
				local spot = Vector3.new(place.X, ground + height + 0.2, place.Z)
				if roomAt(spot, height) then
					return spot
				end
			end
		end
	end
	return Vector3.new(knight.Position.X, knightGround + height + 0.2, knight.Position.Z)
end

local function dropPath(soldier: Soldier)
	soldier.waypoints = nil
	soldier.blocked = false
end

-- Asks the path worker for a path to `goal` (it uses the latest goal asked for).
local function requestPath(soldier: Soldier, goal: Vector3)
	soldier.wanted = goal
	if not soldier.queued then
		soldier.queued = true
		table.insert(pathQueue, soldier)
	end
end

-- Computes the path a soldier asked for. Yields (ComputeAsync); runs only on the path worker.
local function computePath(soldier: Soldier)
	soldier.queued = false
	local goal = soldier.wanted
	if not soldiers[soldier] or not goal or not CombatService.alive(soldier.unit) then
		return
	end
	local path = soldier.path
	local ok, err = pcall(function()
		path:ComputeAsync(soldier.unit.root.Position, goal)
	end)
	if not soldiers[soldier] then
		return
	end
	soldier.pathAt = os.clock()
	soldier.pathGoal = goal
	soldier.blocked = false
	if ok and path.Status == Enum.PathStatus.Success then
		soldier.waypoints = path:GetWaypoints()
		soldier.waypoint = 2 -- the first waypoint is where the soldier stood
		soldier.jumpedFor = 0
	else
		soldier.waypoints = nil
		if not ok then
			warn(`[TroopService] path for {soldier.def.id}: {err}`)
		end
	end
end

-- Walks the soldier along their path. Returns false when there is no path
-- left to walk.
local function followPath(soldier: Soldier, position: Vector3): boolean
	local waypoints = soldier.waypoints
	if not waypoints then
		return false
	end
	while true do
		local waypoint = waypoints[soldier.waypoint]
		if not waypoint then
			return false
		end
		local target = waypoint.Position
		local reached = flatDistance(position, target) < WAYPOINT_REACHED
			and math.abs(position.Y - soldier.height - target.Y) < SLOT_RISE
		if not reached then
			if waypoint.Action == Enum.PathWaypointAction.Jump and soldier.jumpedFor ~= soldier.waypoint then
				soldier.jumpedFor = soldier.waypoint
				soldier.npc.humanoid.Jump = true
			end
			Npc.moveTo(soldier.npc, target)
			return true
		end
		soldier.waypoint += 1
	end
end

-- Moves a stuck or far-behind soldier to a free spot near the knight.
local function catchUp(soldier: Soldier, knight: BasePart)
	local spot = spotNear(knight, soldier.slot, soldier.height)
	local look = flatFrame(knight).LookVector
	soldier.unit.model:PivotTo(CFrame.lookAt(spot, spot + look))
	soldier.unit.root.AssemblyLinearVelocity = Vector3.zero
	Npc.stop(soldier.npc)
	dropPath(soldier)
	soldier.anchor = spot
	soldier.progressAt = os.clock()
	Remotes.Effect:FireAllClients("hire", spot)
end

-- Hires a troop for a knight. Returns whether it worked and a message.
function TroopService.hire(player: Player, id: string): (boolean, string)
	local def = findTroop(id)
	if not def then
		return false, "Unknown troop"
	end
	if not Rigs.isReady() then
		return false, "The barracks are not ready yet"
	end
	local rig = Rigs.make(def.id)
	rig.Name = def.name
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local height = humanoid.HipHeight + root.Size.Y / 2
	-- A new soldier reports beside the knight (or at the castle spawn while the knight is dead).
	local slot = freeSlot(player)
	local root0 = ownerRoot(player)
	local spawn = MapLayout.PLAYER_SPAWN
	local position = if root0
		then spotNear(root0, slot, height)
		else Vector3.new(spawn.x, spawn.y + height + 0.3, spawn.z)
	local facing = if root0 then flatFrame(root0).LookVector else Vector3.new(0, 0, -1)
	rig:PivotTo(CFrame.lookAt(position, position + Vector3.new(facing.X, 0, facing.Z)))
	humanoid.MaxHealth = math.floor(def.health * KnightStats.get(player).troopHealth)
	humanoid.Health = humanoid.MaxHealth
	humanoid.DisplayName = def.name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.NameDisplayDistance = 0
	humanoid.HealthDisplayDistance = 40
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	rig.Parent = folder
	local npc = Npc.setup(rig, CollisionGroups.DEFENDERS, def.speed)
	local unit = CombatService.newUnit({
		model = rig,
		team = "defender",
		kind = def.id,
		armor = def.armor,
		owner = player,
	})
	local soldier: Soldier = {
		unit = unit,
		npc = npc,
		def = def,
		slot = slot,
		nextAttack = 0,
		swingUntil = 0,
		owner = player,
		height = height,
		path = PathfindingService:CreatePath(AGENT),
		waypoints = nil,
		waypoint = 1,
		jumpedFor = 0,
		pathGoal = nil,
		pathAt = nil,
		blocked = false,
		queued = false,
		wanted = nil,
		anchor = position,
		progressAt = os.clock(),
	}
	-- A path blocked ahead of the soldier (not behind) is recomputed.
	soldier.path.Blocked:Connect(function(index: number)
		if soldier.waypoints and index >= soldier.waypoint then
			soldier.blocked = true
		end
	end)
	CombatService.register(unit)
	soldiers[soldier] = true
	humanoid.Died:Once(function()
		remove(soldier)
		if player.Parent == Players then
			Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, `Your {def.name} has fallen`)
		end
		task.delay(3, function()
			rig:Destroy()
		end)
	end)
	Remotes.Effect:FireAllClients("hire", position)
	updateCounts()
	return true, `{def.name} hired! They will follow you.`
end

local function strike(soldier: Soldier, target: CombatService.Unit)
	local def = soldier.def
	soldier.swingUntil = os.clock() + MELEE_WINDUP
	soldier.nextAttack = os.clock() + def.cooldown * (0.9 + math.random() * 0.2)
	Npc.face(soldier.npc, target.root.Position)
	Npc.swing(soldier.npc)
	task.delay(MELEE_WINDUP, function()
		if CombatService.alive(soldier.unit) and CombatService.alive(target) then
			local from, to = soldier.unit.root.Position, target.root.Position
			local distance = flatDistance(from, to) - target.radius
			if distance <= def.reach + 2 and math.abs(to.Y - from.Y) <= REACH_RISE then
				local damage = def.damage * KnightStats.troopDamageMult(soldier.owner)
				CombatService.damageEnemy(target, damage, 0.1, nil, soldier.owner, 1, soldier.unit.root.Position, 8)
			end
		end
	end)
end

-- The soldier's place in the band behind the knight, or the knight's own spot
-- when that place is behind a wall or over a drop (the knight's back to a
-- wall, or on the wall walk).
local function bandPlace(soldier: Soldier, knight: BasePart): Vector3
	local place = (flatFrame(knight) * CFrame.new(SLOTS[soldier.slot])).Position
	if CombatService.clearShot(knight.Position, place) and groundBelow(place, soldier.height + DROP) then
		return place
	end
	return knight.Position
end

-- Moves the soldier toward a goal (at root height): straight, along a path,
-- or by catching up with the knight.
local function travel(soldier: Soldier, goal: Vector3, knight: BasePart?, now: number)
	local position = soldier.unit.root.Position
	-- Across the ground only: a soldier jumping in place against a ledge is stuck.
	if flatDistance(position, soldier.anchor) >= PROGRESS_STEP then
		soldier.anchor = position
		soldier.progressAt = now
	end
	-- Through the sally port first when the goal is on the other side of the wall.
	local heading = goal
	local detour = Follow.sallyWaypoint(point(position), point(goal))
	if detour then
		heading = Vector3.new(detour.x, detour.y + soldier.height, detour.z)
	end
	local mode = Follow.decide({
		knightDistance = if knight then (knight.Position - position).Magnitude else nil,
		stuckFor = now - soldier.progressAt,
		clear = lineClear(position, heading, soldier.height),
		flatDistance = flatDistance(position, heading),
		rise = math.abs(heading.Y - position.Y),
	})
	if mode == "catchup" and knight then
		catchUp(soldier, knight)
	elseif mode == "direct" then
		dropPath(soldier)
		Npc.moveTo(soldier.npc, heading)
	else
		local waypoints = soldier.waypoints
		local pathGoal = soldier.pathGoal
		local repath = Follow.shouldRepath({
			now = now,
			computedAt = soldier.pathAt,
			goalMoved = if pathGoal then (heading - pathGoal).Magnitude else nil,
			blocked = soldier.blocked,
			finished = waypoints == nil or waypoints[soldier.waypoint] == nil,
		})
		if repath then
			requestPath(soldier, heading)
		end
		-- Until a path comes (or when none can be found), head straight for it.
		if not followPath(soldier, position) then
			Npc.moveTo(soldier.npc, heading)
		end
	end
end

-- Stands still: in place, fighting, or holding while the knight is dead.
local function settle(soldier: Soldier, now: number)
	Npc.stop(soldier.npc)
	dropPath(soldier)
	soldier.anchor = soldier.unit.root.Position
	soldier.progressAt = now
end

type Assignments = { [CombatService.Unit]: Follow.Enemy }

local function meleeDuel(owner: Player, knight: BasePart): Follow.Duel?
	local character = owner.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = if tool then tool:GetAttribute("WeaponId") else nil
	local weapon = if type(id) == "string" then Shop.findWeapon(id) else nil
	if not weapon or weapon.kind ~= "melee" then
		return nil
	end
	return {
		position = point(knight.Position),
		look = point(knight.CFrame.LookVector),
		reach = weapon.reach,
		arc = weapon.arc,
	}
end

local function nearby(centre: Vector3, assigned: Assignments): Assignments
	local enemies: Assignments = {}
	for enemy, state in assigned do
		local at = enemy.root.Position
		if
			CombatService.alive(enemy)
			and math.abs(at.Y - centre.Y) <= SAME_LEVEL
			and flatDistance(centre, at) - enemy.radius <= GUARD_RADIUS
		then
			enemies[enemy] = state
		end
	end
	return enemies
end

-- Share duel reservations and a common flank direction across all owners.
local function assignDuels(): Assignments
	local assigned: Assignments = {}
	for enemy in CombatService.enemies() do
		if CombatService.alive(enemy) and not enemy.root.Anchored then
			assigned[enemy] = { position = point(enemy.root.Position), radius = enemy.radius, assigned = 0 }
		end
	end
	for _, player in Players:GetPlayers() do
		local knight = ownerRoot(player)
		if knight then
			local duel = meleeDuel(player, knight)
			if duel then
				local opponent = Follow.opponent(nearby(knight.Position, assigned), duel)
				if opponent then
					local state = assigned[opponent]
					state.dueling = true
					state.flankOrigin = state.flankOrigin or duel.position
				end
			end
		end
	end
	return assigned
end

local function chooseTarget(soldier: Soldier, knight: BasePart?, assigned: Assignments): CombatService.Unit?
	local position = soldier.unit.root.Position
	if knight and flatDistance(position, knight.Position) > LEASH then
		return nil
	end
	local centre = if knight then knight.Position else position
	return Follow.target(nearby(centre, assigned), point(position))
end

-- Step clear of the knight and other helpers when there is safe footing.
-- Leave the original pursuit and pathfinding alone on narrow or blocked ground.
local function flankPlace(soldier: Soldier, origin: Follow.Point, enemy: CombatService.Unit, index: number): Vector3?
	local at = enemy.root.Position
	local back = Vector3.new(origin.x - at.X, 0, origin.z - at.Z)
	if back.Magnitude < 0.1 then
		return nil
	end
	local angle = Follow.flank(index)
	local side = Vector3.new(-back.Z, 0, back.X)
	local radius = soldier.def.reach + enemy.radius - 2
	local place = at + (back * math.cos(angle) + side * math.sin(angle)) * (radius / back.Magnitude)
	local ground = groundBelow(place, soldier.height + DROP)
	if
		ground
		and math.abs(ground + soldier.height - at.Y) <= Follow.LEVEL_RISE
		and CombatService.clearShot(at, place)
		and lineClear(soldier.unit.root.Position, place, soldier.height)
	then
		return place
	end
	return nil
end

local function think(soldier: Soldier, now: number, assigned: Assignments)
	local position = soldier.unit.root.Position
	local def = soldier.def
	local knight = ownerRoot(soldier.owner)
	local target = chooseTarget(soldier, knight, assigned)
	if target then
		local state = assigned[target]
		local index = state.assigned
		state.assigned += 1
		local origin = state.flankOrigin or point(if knight then knight.Position else position)
		state.flankOrigin = origin
		local enemyAt = target.root.Position
		local distance = flatDistance(position, enemyAt) - target.radius
		local inReach = distance <= def.reach and math.abs(enemyAt.Y - position.Y) <= REACH_RISE
		if now < soldier.swingUntil then
			settle(soldier, now)
		elseif inReach and now >= soldier.nextAttack then
			settle(soldier, now)
			strike(soldier, target)
		else
			local flank: Vector3? = nil
			if
				knight
				and (state.dueling or index > 0 or flatDistance(knight.Position, enemyAt) <= def.reach + target.radius)
			then
				flank = flankPlace(soldier, origin, target, index)
			end
			if inReach and (not flank or flatDistance(position, flank) <= 2) then
				settle(soldier, now)
			else
				travel(soldier, flank or enemyAt, knight, now)
			end
		end
	elseif knight then
		local place = bandPlace(soldier, knight)
		if flatDistance(position, place) > SLOT_SLACK or math.abs(place.Y - position.Y) > SLOT_RISE then
			travel(soldier, place, knight, now)
		else
			settle(soldier, now)
		end
	else
		settle(soldier, now)
	end
	Npc.animate(soldier.npc)
end

-- Heals every troop to full (between waves).
function TroopService.restAll()
	for soldier in soldiers do
		if CombatService.alive(soldier.unit) then
			soldier.unit.humanoid.Health = soldier.unit.humanoid.MaxHealth
		end
	end
end

-- Dismisses every troop (a new siege).
function TroopService.clear()
	for soldier in soldiers do
		remove(soldier)
		soldier.unit.model:Destroy()
	end
	updateCounts()
end

function TroopService.count(): number
	return count()
end

-- A boon that toughens soldiers toughens those already hired.
local function onStatsChanged(player: Player)
	for soldier in soldiers do
		if soldier.owner == player and CombatService.alive(soldier.unit) then
			local humanoid = soldier.unit.humanoid
			local newMax = math.floor(soldier.def.health * KnightStats.get(player).troopHealth)
			local gain = math.max(0, newMax - humanoid.MaxHealth)
			humanoid.MaxHealth = newMax
			humanoid.Health = math.min(newMax, humanoid.Health + gain)
		end
	end
end

function TroopService.Init()
	KnightStats.onChanged(onStatsChanged)
	folder = Instance.new("Folder")
	folder.Name = "Troops"
	folder.Parent = workspace
	updateCounts()
	-- A knight who leaves takes their hired troops with them.
	Players.PlayerRemoving:Connect(function(player)
		for soldier in soldiers do
			if soldier.owner == player then
				remove(soldier)
				soldier.unit.model:Destroy()
			end
		end
	end)
end

function TroopService.Start()
	-- The path worker: one path at a time, PATH_GAP apart, off the Heartbeat
	-- loop because ComputeAsync yields.
	task.spawn(function()
		while true do
			task.wait(PATH_GAP)
			local soldier = table.remove(pathQueue, 1)
			if soldier then
				local ok, err = pcall(computePath, soldier)
				if not ok then
					warn(`[TroopService] path worker: {err}`)
				end
			end
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local now = os.clock()
		if next(soldiers) == nil then
			return
		end
		local assigned = assignDuels()
		for soldier in soldiers do
			if CombatService.alive(soldier.unit) then
				local ok, err = pcall(think, soldier, now, assigned)
				if not ok then
					warn(`[TroopService] {soldier.def.id}: {err}`)
				end
			end
		end
	end)
end

return TroopService
