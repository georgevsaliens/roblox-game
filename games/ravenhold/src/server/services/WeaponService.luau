--!strict
-- Knights' weapons. Every owned weapon is a Tool in the backpack, given again
-- on each respawn, with the best melee weapon in hand. Swings are decided
-- here on Tool.Activated: a melee weapon hits up to `maxTargets` invaders in
-- an arc in front of the knight; a bow or crossbow aims itself at the invader
-- the knight faces (or the nearest one) so nobody has to aim precisely.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Weapons = require(ReplicatedStorage.Shared.config.Weapons)
local CombatService = require(script.Parent.CombatService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local WeaponModels = require(script.Parent.Parent.weapons.WeaponModels)

local AIM_CONE = math.rad(40) -- ranged weapons prefer invaders within this angle of the facing
local NEAR_FALLBACK = 60 -- otherwise they shoot the nearest invader this close
local SAME_LEVEL = 8 -- melee reaches invaders within this height
local NO_TARGET_TOAST_INTERVAL = 3

local WeaponService = {}

local byId: { [string]: Weapons.Weapon } = {}
for _, weapon in Weapons do
	byId[weapon.id] = weapon
end

local lastSwing: { [Player]: number } = {}
local lastNoTarget: { [Player]: number } = {}

-- The invaders a melee swing from `origin` toward `look` reaches, nearest first.
local function meleeHits(
	weapon: Weapons.Weapon,
	origin: Vector3,
	look: Vector3
): { { unit: CombatService.Unit, distance: number } }
	local hits: { { unit: CombatService.Unit, distance: number } } = {}
	for unit in CombatService.enemies() do
		if CombatService.alive(unit) then
			local position = unit.root.Position
			if
				math.abs(position.Y - origin.Y) <= SAME_LEVEL + unit.radius
				and Combat.inArc(
					origin.X,
					origin.Z,
					look.X,
					look.Z,
					position.X,
					position.Z,
					weapon.reach,
					weapon.arc,
					unit.radius
				)
			then
				local entry: { unit: CombatService.Unit, distance: number } =
					{ unit = unit, distance = (position - origin).Magnitude }
				table.insert(hits, entry)
			end
		end
	end
	table.sort(
		hits,
		function(
			a: { unit: CombatService.Unit, distance: number },
			b: { unit: CombatService.Unit, distance: number }
		): boolean
			return a.distance < b.distance
		end
	)
	return hits
end

-- Strikes what is in front of the knight; if nothing is, the swing goes at the
-- nearest invader in reach instead (the client turns the knight to face it).
local function meleeSwing(player: Player, weapon: Weapons.Weapon, root: BasePart)
	local origin = root.Position
	local hits = meleeHits(weapon, origin, root.CFrame.LookVector)
	if #hits == 0 then
		local nearest = CombatService.nearest(CombatService.enemies(), origin, weapon.reach, function(unit)
			return math.abs(unit.root.Position.Y - origin.Y) <= SAME_LEVEL + unit.radius
		end)
		if nearest then
			hits = meleeHits(weapon, origin, nearest.root.Position - origin)
		end
	end
	local level = PlayerDataService.level(player)
	for i = 1, math.min(#hits, weapon.maxTargets) do
		CombatService.damageEnemy(
			hits[i].unit,
			weapon.damage,
			weapon.armorPierce,
			player,
			nil,
			level,
			origin,
			weapon.knockback
		)
	end
end

local function pickRangedTarget(root: BasePart, reach: number): CombatService.Unit?
	local origin = root.Position
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	end
	flatLook = flatLook.Unit
	local best: CombatService.Unit? = nil
	local bestScore = math.huge
	for unit in CombatService.enemies() do
		if CombatService.alive(unit) then
			local offset = unit.root.Position - origin
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local distance = flat.Magnitude
			if distance <= reach and distance > 0.1 then
				local angle = math.acos(math.clamp(flat.Unit:Dot(flatLook), -1, 1))
				if angle <= AIM_CONE then
					-- Prefer what is straight ahead, then what is close.
					local score = angle * 60 + distance
					if score < bestScore then
						best = unit
						bestScore = score
					end
				end
			end
		end
	end
	if best then
		return best
	end
	local nearest = CombatService.nearest(CombatService.enemies(), origin, NEAR_FALLBACK)
	return nearest
end

local function rangedShot(player: Player, weapon: Weapons.Weapon, root: BasePart, tool: Tool)
	local target = pickRangedTarget(root, weapon.reach)
	if not target then
		local now = os.clock()
		if now - (lastNoTarget[player] or 0) > NO_TARGET_TOAST_INTERVAL then
			lastNoTarget[player] = now
			Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, "No invader in range")
		end
		return
	end
	local handle = tool:FindFirstChild("Handle")
	local from = if handle and handle:IsA("BasePart") then handle.Position else root.Position + Vector3.new(0, 1.5, 0)
	local to = target.root.Position + Vector3.new(0, 0.5, 0)
	local speed = if weapon.id == "crossbow" then 170 else 140
	local duration = (to - from).Magnitude / speed
	Remotes.Projectile:FireAllClients(if weapon.id == "crossbow" then "bolt" else "arrow", from, to, duration)
	local level = PlayerDataService.level(player)
	task.delay(duration, function()
		CombatService.damageEnemy(target, weapon.damage, weapon.armorPierce, player, nil, level, from, weapon.knockback)
	end)
end

local function onActivated(player: Player, tool: Tool)
	local id = tool:GetAttribute("WeaponId")
	local weapon = if type(id) == "string" then byId[id] else nil
	if not weapon then
		return
	end
	local character = player.Character
	if not character or tool.Parent ~= character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end
	local now = os.clock()
	if now - (lastSwing[player] or 0) < weapon.cooldown * 0.9 then
		return
	end
	lastSwing[player] = now
	if weapon.kind == "ranged" then
		rangedShot(player, weapon, root, tool)
	else
		meleeSwing(player, weapon, root)
	end
end

local function makeTool(player: Player, weapon: Weapons.Weapon): Tool
	local tool = WeaponModels.tool(weapon.id, weapon.name, weapon.blurb)
	tool.Activated:Connect(function()
		onActivated(player, tool)
	end)
	return tool
end

-- The owned melee weapon with the highest damage.
local function bestMelee(owned: { [string]: boolean }): Weapons.Weapon?
	local best: Weapons.Weapon? = nil
	for _, weapon in Weapons do
		if owned[weapon.id] and weapon.kind == "melee" and (best == nil or weapon.damage > best.damage) then
			best = weapon
		end
	end
	return best
end

local function equip(player: Player, name: string)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	local tool = backpack and backpack:FindFirstChild(name)
	if humanoid and tool and tool:IsA("Tool") then
		humanoid:EquipTool(tool)
	end
end

-- Gives a knight a newly bought weapon and puts it in their hand.
function WeaponService.give(player: Player, id: string)
	local weapon = byId[id]
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not weapon or not backpack then
		return
	end
	makeTool(player, weapon).Parent = backpack
	equip(player, weapon.name)
end

local function arm(player: Player)
	local backpack = player:WaitForChild("Backpack", 10)
	if not backpack then
		return
	end
	for _, child in backpack:GetChildren() do
		if child:IsA("Tool") then
			child:Destroy()
		end
	end
	local owned = PlayerDataService.ownedWeapons(player)
	for _, weapon in Weapons do
		if owned[weapon.id] then
			makeTool(player, weapon).Parent = backpack
		end
	end
	local best = bestMelee(owned)
	if best then
		equip(player, best.name)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		task.defer(arm, player)
	end)
	if player.Character then
		task.defer(arm, player)
	end
end

function WeaponService.Init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastSwing[player] = nil
		lastNoTarget[player] = nil
	end)
end

function WeaponService.Start() end

return WeaponService
