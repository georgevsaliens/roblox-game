--!strict
-- Ravenhold's hired soldiers. Melee troops march out of the sally port to a
-- post in front of the gate and hold it, fighting invaders who come near;
-- crossbowmen take a post on the north wall and shoot. A troop who falls is
-- gone until another is hired. Kills pay the knight who hired them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Troops = require(ReplicatedStorage.Shared.config.Troops)
local CombatService = require(script.Parent.CombatService)
local Npc = require(script.Parent.Parent.npc.Npc)
local Rigs = require(script.Parent.Parent.npc.Rigs)
local State = require(script.Parent.Parent.State)

local TICK = 0.1
local GUARD_RADIUS = 30 -- melee troops engage invaders this close to their post
local LEASH = 42 -- and never chase farther than this from it
local BOLT_SPEED = 150
local MELEE_WINDUP = 0.25

type Soldier = {
	unit: CombatService.Unit,
	npc: Npc.Npc,
	def: Troops.Troop,
	post: Vector3,
	postIndex: number,
	nextAttack: number,
	owner: Player,
}

local TroopService = {}

local soldiers: { [Soldier]: boolean } = {}
local meleePosts: { [number]: Soldier? } = {}
local rangedPosts: { [number]: Soldier? } = {}
local folder: Folder

local function v(point: MapLayout.Point): Vector3
	return Vector3.new(point.x, point.y, point.z)
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function countRole(role: string): number
	local n = 0
	for soldier in soldiers do
		if soldier.def.role == role then
			n += 1
		end
	end
	return n
end

local function updateCounts()
	State:SetAttribute(StateNames.MELEE_TROOPS, countRole("melee"))
	State:SetAttribute(StateNames.RANGED_TROOPS, countRole("ranged"))
end

local function findTroop(id: string): Troops.Troop?
	for _, troop in Troops do
		if troop.id == id then
			return troop
		end
	end
	return nil
end

local function freePost(role: string): number?
	local posts = if role == "melee" then MapLayout.MELEE_POSTS else MapLayout.RANGED_POSTS
	local taken = if role == "melee" then meleePosts else rangedPosts
	for i = 1, #posts do
		if not taken[i] then
			return i
		end
	end
	return nil
end

local function remove(soldier: Soldier)
	if not soldiers[soldier] then
		return
	end
	soldiers[soldier] = nil
	local taken = if soldier.def.role == "melee" then meleePosts else rangedPosts
	if taken[soldier.postIndex] == soldier then
		taken[soldier.postIndex] = nil
	end
	soldier.unit.dead = true
	CombatService.unregister(soldier.unit)
	updateCounts()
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
	local postIndex = freePost(def.role)
	if not postIndex then
		return false, if def.role == "melee" then "No room for more soldiers" else "Every wall post is manned"
	end
	local posts = if def.role == "melee" then MapLayout.MELEE_POSTS else MapLayout.RANGED_POSTS
	local post = v(posts[postIndex])
	local rig = Rigs.make(def.id)
	rig.Name = def.name
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local height = humanoid.HipHeight + root.Size.Y / 2
	-- Melee troops come out of the sally port; crossbowmen appear at their post on the wall.
	local start = if def.role == "melee" then v(MapLayout.TROOP_SPAWN_OUTSIDE) else post
	local position = start + Vector3.new(0, height + 0.3, 0)
	rig:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, -1)))
	humanoid.MaxHealth = def.health
	humanoid.Health = def.health
	humanoid.DisplayName = def.name
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.NameDisplayDistance = 0
	humanoid.HealthDisplayDistance = 40
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	rig.Parent = folder
	local npc = Npc.setup(rig, CollisionGroups.DEFENDERS, def.speed)
	if def.role == "ranged" then
		-- Crossbowmen hold their post on the walkway.
		humanoid.WalkSpeed = 0
	end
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
		post = post,
		postIndex = postIndex,
		nextAttack = 0,
		owner = player,
	}
	CombatService.register(unit)
	soldiers[soldier] = true
	if def.role == "melee" then
		meleePosts[postIndex] = soldier
	else
		rangedPosts[postIndex] = soldier
	end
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
	return true, `{def.name} hired! They will hold the line.`
end

local function strike(soldier: Soldier, target: CombatService.Unit)
	local def = soldier.def
	soldier.nextAttack = os.clock() + def.cooldown * (0.9 + math.random() * 0.2)
	Npc.face(soldier.npc, target.root.Position)
	if def.role == "ranged" then
		local from = soldier.unit.root.Position + Vector3.new(0, 1.2, 0)
		local to = target.root.Position
		local duration = (to - from).Magnitude / BOLT_SPEED
		Remotes.Projectile:FireAllClients("bolt", from, to, duration)
		task.delay(duration, function()
			CombatService.damageEnemy(target, def.damage, 0.3, nil, soldier.owner, 1, nil, nil)
		end)
	else
		Npc.swing(soldier.npc)
		task.delay(MELEE_WINDUP, function()
			if CombatService.alive(soldier.unit) and CombatService.alive(target) then
				local distance = flatDistance(soldier.unit.root.Position, target.root.Position) - target.radius
				if distance <= def.reach + 2 then
					CombatService.damageEnemy(
						target,
						def.damage,
						0.1,
						nil,
						soldier.owner,
						1,
						soldier.unit.root.Position,
						8
					)
				end
			end
		end)
	end
end

local function think(soldier: Soldier, now: number)
	local position = soldier.unit.root.Position
	local def = soldier.def
	if def.role == "ranged" then
		local target = CombatService.nearest(CombatService.enemies(), position, def.reach)
		if target and now >= soldier.nextAttack then
			strike(soldier, target)
		end
		Npc.animate(soldier.npc)
		return
	end
	-- Melee: fight invaders near the post, otherwise go back to it.
	-- Only invaders on the ground outside the walls, where the posts are.
	local wall = MapLayout.WALL
	local target = CombatService.nearest(CombatService.enemies(), soldier.post, GUARD_RADIUS, function(enemy)
		local at = enemy.root.Position
		return at.Y < MapLayout.WALKWAY_Y - 5 and at.Z < wall.minZ
	end)
	if target and flatDistance(position, soldier.post) > LEASH then
		target = nil
	end
	if target then
		local distance = flatDistance(position, target.root.Position) - target.radius
		if distance <= def.reach then
			Npc.stop(soldier.npc)
			if now >= soldier.nextAttack then
				strike(soldier, target)
			end
		else
			Npc.moveTo(soldier.npc, target.root.Position)
		end
	elseif flatDistance(position, soldier.post) > 2 then
		Npc.moveTo(soldier.npc, soldier.post)
	else
		Npc.stop(soldier.npc)
	end
	Npc.animate(soldier.npc)
end

-- Heals every troop to full and sends them back to their posts (between waves).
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
	table.clear(meleePosts)
	table.clear(rangedPosts)
	updateCounts()
end

function TroopService.counts(): (number, number)
	return countRole("melee"), countRole("ranged")
end

function TroopService.Init()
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
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local now = os.clock()
		for soldier in soldiers do
			if CombatService.alive(soldier.unit) then
				local ok, err = pcall(think, soldier, now)
				if not ok then
					warn(`[TroopService] {soldier.def.id}: {err}`)
				end
			end
		end
	end)
end

return TroopService
