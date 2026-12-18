--!strict
-- Knights' weapons. Every owned weapon is a Tool in the backpack, given again
-- on each respawn, with the best melee weapon in hand. A melee swing is
-- decided here on Tool.Activated: it hits up to `maxTargets` invaders in an arc
-- in front of the knight (the client turns the knight to face the mouse
-- cursor). A bow or crossbow fires on Remotes.Shoot: with an aim point (the
-- mouse) the arrow flies along that line; without one (touch, gamepad) it aims
-- itself at the invader the knight faces, or the nearest one with a clear shot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Aim = require(ReplicatedStorage.Shared.logic.Aim)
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
local DRAW_HEIGHT = 1.5 -- arrows leave this far above the root (the shoulder)
local LEAN_MAX = 12 -- or up to this far out (a knight at the back of the walk), leaning over a parapet
local LEAN_PAST = 3.5 -- that far past where the parapet first blocks the line (its depth)
local ARROW_WIDTH = 2.5 -- an aimed arrow hits an invader its line passes this near (plus the body)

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

local function aimPoint(unit: CombatService.Unit): Vector3
	return unit.root.Position + Vector3.new(0, 0.5, 0)
end

-- Where an arrow toward `toward` leaves: the shoulder or, when something
-- solid within LEAN_MAX blocks that line but the way straight ahead at
-- shoulder height is open (a crenel, with the parapet below it), from just
-- past the obstacle at shoulder height: the knight leans over the parapet.
-- From the wall walk this is what lets a knight shoot down at the field.
local function shotOrigin(root: BasePart, toward: Vector3): Vector3
	local shoulder = root.Position + Vector3.new(0, DRAW_HEIGHT, 0)
	local offset = toward - shoulder
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude < 0.1 then
		return shoulder
	end
	local block = CombatService.shotHit(shoulder, offset.Unit * math.min(offset.Magnitude, LEAN_MAX * 2))
	if not block then
		return shoulder
	end
	local out = Vector3.new(block.Position.X - shoulder.X, 0, block.Position.Z - shoulder.Z).Magnitude + LEAN_PAST
	if out > LEAN_MAX or out >= flat.Magnitude then
		return shoulder
	end
	local lean = flat.Unit * out
	if CombatService.shotHit(shoulder, lean) then
		return shoulder
	end
	return shoulder + lean
end

-- The invader a bow aims itself at: the one most nearly ahead, then the
-- nearest, skipping any with no clear line from where the arrow would leave.
local function pickRangedTarget(root: BasePart, reach: number): CombatService.Unit?
	local function clear(unit: CombatService.Unit): boolean
		local mark = aimPoint(unit)
		return CombatService.clearShot(shotOrigin(root, mark), mark)
	end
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
					if score < bestScore and clear(unit) then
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
	local nearest = CombatService.nearest(CombatService.enemies(), origin, NEAR_FALLBACK, clear)
	return nearest
end

-- Where an arrow from `from` toward `aim` stops, within `reach`: the first
-- invader its line passes near, else the first solid part of the world, else
-- full reach. Returns the invader hit, if any, and the stopping point.
local function traceShot(from: Vector3, aim: Vector3, reach: number): (CombatService.Unit?, Vector3)
	local offset = aim - from
	if offset.Magnitude < 0.1 then
		return nil, from
	end
	local direction = offset.Unit
	local length = reach
	local wall = CombatService.shotHit(from, direction * reach)
	if wall then
		length = wall.Distance
	end
	local hit: CombatService.Unit? = nil
	for unit in CombatService.enemies() do
		if CombatService.alive(unit) then
			local p = unit.root.Position
			local t, distance =
				Aim.alongLine(from.X, from.Y, from.Z, direction.X, direction.Y, direction.Z, length, p.X, p.Y, p.Z)
			if t > 0 and t < length and distance <= ARROW_WIDTH + unit.radius then
				hit = unit
				length = t
			end
		end
	end
	return hit, from + direction * length
end

-- Shoots toward `aim`, or with no aim at the invader the bow picks itself.
local function rangedShot(player: Player, weapon: Weapons.Weapon, root: BasePart, aim: Vector3?)
	local from: Vector3
	local target: CombatService.Unit?
	local to: Vector3
	if aim then
		from = shotOrigin(root, aim)
		target, to = traceShot(from, aim, weapon.reach)
		if to == from then
			return
		end
	else
		target = pickRangedTarget(root, weapon.reach)
		if not target then
			local now = os.clock()
			if now - (lastNoTarget[player] or 0) > NO_TARGET_TOAST_INTERVAL then
				lastNoTarget[player] = now
				Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, "No invader in range")
			end
			return
		end
		to = aimPoint(target)
		from = shotOrigin(root, to)
	end
	local speed = if weapon.id == "crossbow" then 170 else 140
	local duration = (to - from).Magnitude / speed
	Remotes.Projectile:FireAllClients(if weapon.id == "crossbow" then "bolt" else "arrow", from, to, duration)
	if not target then
		return
	end
	local struck: CombatService.Unit = target
	local level = PlayerDataService.level(player)
	task.delay(duration, function()
		CombatService.damageEnemy(struck, weapon.damage, weapon.armorPierce, player, nil, level, from, weapon.knockback)
	end)
end

local function weaponOf(tool: Tool): Weapons.Weapon?
	local id = tool:GetAttribute("WeaponId")
	return if type(id) == "string" then byId[id] else nil
end

-- The knight's root if they are alive and holding `tool`, and their weapon is
-- off cooldown (which this starts again).
local function ready(player: Player, tool: Tool, weapon: Weapons.Weapon): BasePart?
	local character = player.Character
	if not character or tool.Parent ~= character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	local now = os.clock()
	if now - (lastSwing[player] or 0) < weapon.cooldown * 0.9 then
		return nil
	end
	lastSwing[player] = now
	return root
end

-- Melee only: bows and crossbows fire on Remotes.Shoot, which carries the aim.
local function onActivated(player: Player, tool: Tool)
	local weapon = weaponOf(tool)
	if not weapon or weapon.kind ~= "melee" then
		return
	end
	local root = ready(player, tool, weapon)
	if root then
		meleeSwing(player, weapon, root)
	end
end

-- A request to shoot the bow or crossbow in hand, toward `aim` or (nil) auto-aimed.
local function onShoot(player: Player, aim: unknown)
	if aim ~= nil and typeof(aim) ~= "Vector3" then
		return
	end
	-- Only the direction counts (an arrow flies the weapon's reach at most), so
	-- any finite point will do, however far.
	if typeof(aim) == "Vector3" and not (math.isfinite(aim.X) and math.isfinite(aim.Y) and math.isfinite(aim.Z)) then
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local weapon = if tool then weaponOf(tool) else nil
	if not tool or not weapon or weapon.kind ~= "ranged" then
		return
	end
	local root = ready(player, tool, weapon)
	if not root then
		return
	end
	rangedShot(player, weapon, root, if typeof(aim) == "Vector3" then aim else nil)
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
	Remotes.Shoot.OnServerEvent:Connect(onShoot)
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
