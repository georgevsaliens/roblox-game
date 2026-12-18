--!strict
-- Ravenhold's hired soldiers. Every soldier fights on foot and follows the
-- knight who hired them, keeping a place in a loose band behind them and
-- fighting any invader that comes near the knight. While the knight is dead
-- they hold where they stand. A soldier who falls is gone until another is
-- hired. Kills pay the knight who hired them.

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
local GUARD_RADIUS = 30 -- soldiers fight invaders this close to their knight
local LEASH = 45 -- and never chase farther than this from them
local SAME_LEVEL = 8 -- only invaders within this height of the soldier
local SLOT_SLACK = 3 -- a soldier this close to their place in the band stands still
local MELEE_WINDUP = 0.25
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
	owner: Player,
}

local TroopService = {}

local soldiers: { [Soldier]: boolean } = {}
local folder: Folder

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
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
		then (root0.CFrame * CFrame.new(SLOTS[slot])).Position + Vector3.new(0, 0.5, 0)
		else Vector3.new(spawn.x, spawn.y + height + 0.3, spawn.z)
	local facing = if root0 then root0.CFrame.LookVector else Vector3.new(0, 0, -1)
	rig:PivotTo(CFrame.lookAt(position, position + Vector3.new(facing.X, 0, facing.Z)))
	humanoid.MaxHealth = def.health
	humanoid.Health = def.health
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
		owner = player,
	}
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
	soldier.nextAttack = os.clock() + def.cooldown * (0.9 + math.random() * 0.2)
	Npc.face(soldier.npc, target.root.Position)
	Npc.swing(soldier.npc)
	task.delay(MELEE_WINDUP, function()
		if CombatService.alive(soldier.unit) and CombatService.alive(target) then
			local distance = flatDistance(soldier.unit.root.Position, target.root.Position) - target.radius
			if distance <= def.reach + 2 then
				CombatService.damageEnemy(target, def.damage, 0.1, nil, soldier.owner, 1, soldier.unit.root.Position, 8)
			end
		end
	end)
end

local function think(soldier: Soldier, now: number)
	local position = soldier.unit.root.Position
	local def = soldier.def
	local knight = ownerRoot(soldier.owner)
	-- Fight invaders near the knight (near the soldier while the knight is dead).
	local centre = if knight then knight.Position else position
	local target = CombatService.nearest(CombatService.enemies(), centre, GUARD_RADIUS, function(enemy)
		return math.abs(enemy.root.Position.Y - position.Y) <= SAME_LEVEL
	end)
	if target and knight and flatDistance(position, knight.Position) > LEASH then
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
	elseif knight then
		local place = (knight.CFrame * CFrame.new(SLOTS[soldier.slot])).Position
		if flatDistance(position, place) > SLOT_SLACK then
			Npc.moveTo(soldier.npc, place)
		else
			Npc.stop(soldier.npc)
		end
	else
		Npc.stop(soldier.npc)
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
