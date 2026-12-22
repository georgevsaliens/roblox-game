--!strict
-- Knights' weapons. Every owned weapon is a Tool in the backpack, given again
-- on each respawn, with the best melee weapon in hand. The client asks for each
-- attack with Remotes.Shoot, and this decides whether the weapon in hand is
-- ready and what it hits.
--
-- A melee swing hits up to `maxTargets` invaders in an arc in front of the
-- knight (the client turns the knight to face the mouse cursor). Swings that
-- connect build a chain, kept here, whose third is a finisher (logic/Combo).
-- A bow or crossbow with an aim point (the mouse) sends the arrow along that
-- line; without one (touch, gamepad) it aims itself at the invader the knight
-- faces, or the nearest one with a clear shot.
--
-- A knight's boons change a weapon's pace and reach. Each Tool carries its
-- current "Cooldown" and "Reach" as attributes for the client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Aim = require(ReplicatedStorage.Shared.logic.Aim)
local Combat = require(ReplicatedStorage.Shared.logic.Combat)
local CombatConfig = require(ReplicatedStorage.Shared.config.Combat)
local Combo = require(ReplicatedStorage.Shared.logic.Combo)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local Stats = require(ReplicatedStorage.Shared.logic.Stats)
local Weapons = require(ReplicatedStorage.Shared.config.Weapons)
local CombatService = require(script.Parent.CombatService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local KnightStats = require(script.Parent.Parent.KnightStats)
local RunEvents = require(script.Parent.Parent.RunEvents)
local WeaponModels = require(script.Parent.Parent.weapons.WeaponModels)

local AIM_CONE = math.rad(40) -- ranged weapons prefer invaders within this angle of the facing
local NEAR_FALLBACK = 60 -- otherwise they shoot the nearest invader this close
local SAME_LEVEL = 8 -- melee reaches invaders within this height
local NO_TARGET_TOAST_INTERVAL = 3
local DRAW_HEIGHT = 1.5 -- arrows leave this far above the root (the shoulder)
local LEAN_MAX = 12 -- or up to this far out (a knight at the back of the walk), leaning over a parapet
local LEAN_PAST = 3.5 -- that far past where the parapet first blocks the line (its depth)
local PACE_SLACK = 0.25 -- an attack may arrive this share of its cooldown early (lag bunches them up)
local SPLIT_CONE = math.rad(35) -- extra arrows find foes within this angle of the first
local ARROW_WIDTH = 2.5 -- an aimed arrow hits an invader its line passes this near (plus the body)

local WeaponService = {}

local byId: { [string]: Weapons.Weapon } = {}
for _, weapon in Weapons do
	byId[weapon.id] = weapon
end

local readyAt: { [Player]: number } = {} -- os.clock() when the knight's next attack is due
local chains: { [Player]: Combo.Chain } = {}
local lastNoTarget: { [Player]: number } = {}

local function cooldownOf(player: Player, weapon: Weapons.Weapon): number
	return weapon.cooldown / math.max(0.1, KnightStats.get(player).attackSpeed)
end

-- The invaders a melee swing from `origin` toward `look` reaches, nearest first.
local function meleeHits(
	reach: number,
	arc: number,
	origin: Vector3,
	look: Vector3
): { { unit: CombatService.Unit, distance: number } }
	local hits: { { unit: CombatService.Unit, distance: number } } = {}
	for unit in CombatService.enemies() do
		if CombatService.alive(unit) then
			local position = unit.root.Position
			if
				math.abs(position.Y - origin.Y) <= SAME_LEVEL + unit.radius
				and Combat.inArc(origin.X, origin.Z, look.X, look.Z, position.X, position.Z, reach, arc, unit.radius)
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

local function setChain(player: Player, chain: Combo.Chain)
	chains[player] = chain
	player:SetAttribute(Combo.ATTRIBUTE, chain.hits)
end

-- Strikes what is in front of the knight; if nothing is, the swing goes at the
-- nearest invader in reach instead (the client turns the knight to face it).
local function meleeSwing(player: Player, weapon: Weapons.Weapon, root: BasePart)
	local now = os.clock()
	local chain = chains[player] or Combo.newChain()
	local finisher = Combo.isFinisher(chain, now)
	local riposte = CombatService.riposteReady(player)
	local swing = Combo.swing(weapon, KnightStats.get(player), finisher, riposte)

	local origin = root.Position
	local hits = meleeHits(swing.reach, weapon.arc, origin, root.CFrame.LookVector)
	if #hits == 0 then
		local nearest = CombatService.nearest(CombatService.enemies(), origin, swing.reach, function(unit)
			return math.abs(unit.root.Position.Y - origin.Y) <= SAME_LEVEL + unit.radius
		end)
		if nearest then
			hits = meleeHits(swing.reach, weapon.arc, origin, nearest.root.Position - origin)
		end
	end
	setChain(player, Combo.swung(chain, now, cooldownOf(player, weapon), #hits > 0))
	if #hits == 0 then
		return
	end
	if riposte then
		CombatService.spendRiposte(player)
	end
	if finisher then
		CombatService.addValour(player, CombatConfig.VALOUR.finisher)
		RunEvents.deed.fire(player, "finishers", 1)
	end

	local blow: CombatService.Blow = {
		kind = if finisher then "finisher" else "swing",
		damage = swing.damage,
		pierce = weapon.armorPierce,
		knockback = swing.knockback,
		from = origin,
		riposte = riposte,
	}
	local struck: { [CombatService.Unit]: boolean } = {}
	for i = 1, math.min(#hits, swing.targets) do
		struck[hits[i].unit] = true
		CombatService.strike(player, hits[i].unit, blow)
	end
	if swing.splash > 0 then
		local splash = table.clone(blow)
		splash.kind = "splash"
		splash.damage *= swing.splash
		for _, unit in CombatService.within(CombatService.enemies(), origin, Stats.SPLASH_RADIUS) do
			if not struck[unit] then
				CombatService.strike(player, unit, splash)
			end
		end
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

-- Up to `count` more invaders for a split shot: those nearest the line of the
-- first arrow, each with a clear shot from the shoulder.
local function splitTargets(
	root: BasePart,
	first: CombatService.Unit?,
	direction: Vector3,
	reach: number,
	count: number
): { CombatService.Unit }
	local candidates: { { unit: CombatService.Unit, angle: number } } = {}
	for unit in CombatService.enemies() do
		local offset = aimPoint(unit) - root.Position
		if unit ~= first and CombatService.alive(unit) and offset.Magnitude > 0.1 and offset.Magnitude <= reach then
			local angle = math.acos(math.clamp(offset.Unit:Dot(direction), -1, 1))
			if angle <= SPLIT_CONE then
				table.insert(candidates, { unit = unit, angle = angle })
			end
		end
	end
	table.sort(
		candidates,
		function(
			a: { unit: CombatService.Unit, angle: number },
			b: { unit: CombatService.Unit, angle: number }
		): boolean
			return a.angle < b.angle
		end
	)
	local chosen: { CombatService.Unit } = {}
	for _, candidate in candidates do
		if #chosen >= count then
			break
		end
		local mark = aimPoint(candidate.unit)
		if CombatService.clearShot(shotOrigin(root, mark), mark) then
			table.insert(chosen, candidate.unit)
		end
	end
	return chosen
end

-- One arrow from `from` to `to`, striking `target` (if any) when it lands.
local function loose(
	player: Player,
	weapon: Weapons.Weapon,
	from: Vector3,
	to: Vector3,
	target: CombatService.Unit?,
	damage: number,
	riposte: boolean
)
	local speed = if weapon.id == "crossbow" then 170 else 140
	local duration = (to - from).Magnitude / speed
	Remotes.Projectile:FireAllClients(if weapon.id == "crossbow" then "bolt" else "arrow", from, to, duration)
	if not target then
		return
	end
	local struck: CombatService.Unit = target
	task.delay(duration, function()
		if player.Parent ~= Players then
			return
		end
		CombatService.strike(player, struck, {
			kind = "arrow",
			damage = damage,
			pierce = weapon.armorPierce,
			knockback = weapon.knockback,
			from = from,
			riposte = riposte,
		})
	end)
end

-- Shoots toward `aim`, or with no aim at the invader the bow picks itself.
local function rangedShot(player: Player, weapon: Weapons.Weapon, root: BasePart, aim: Vector3?)
	local stats = KnightStats.get(player)
	local reach = weapon.reach + stats.reach
	local from: Vector3
	local target: CombatService.Unit?
	local to: Vector3
	if aim then
		from = shotOrigin(root, aim)
		target, to = traceShot(from, aim, reach)
		if to == from then
			return
		end
	else
		target = pickRangedTarget(root, reach)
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
	local riposte = target ~= nil and CombatService.riposteReady(player)
	local damage = weapon.damage
	if riposte then
		CombatService.spendRiposte(player)
		damage *= Combo.riposte(stats)
	end
	loose(player, weapon, from, to, target, damage, riposte)
	if stats.arrows > 0 and (to - from).Magnitude > 0.1 then
		for _, other in splitTargets(root, target, (to - from).Unit, reach, stats.arrows) do
			local mark = aimPoint(other)
			loose(player, weapon, shotOrigin(root, mark), mark, other, damage, riposte)
		end
	end
end

local function weaponOf(tool: Tool): Weapons.Weapon?
	local id = tool:GetAttribute("WeaponId")
	return if type(id) == "string" then byId[id] else nil
end

-- The knight's root if they are alive and their weapon is off cooldown (which
-- this starts again).
local function ready(player: Player, character: Model, weapon: Weapons.Weapon): BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	local cooldown = cooldownOf(player, weapon)
	local allowed, nextAt = Combat.paced(readyAt[player] or 0, os.clock(), cooldown, cooldown * PACE_SLACK)
	readyAt[player] = nextAt
	return if allowed then root else nil
end

-- A request to use the weapon in hand: to swing it, or to shoot it toward `aim`
-- or (nil) auto-aimed.
local function onAttack(player: Player, aim: unknown)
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
	if not character or not weapon then
		return
	end
	local root = ready(player, character, weapon)
	if not root then
		return
	end
	if weapon.kind == "melee" then
		meleeSwing(player, weapon, root)
	else
		rangedShot(player, weapon, root, if typeof(aim) == "Vector3" then aim else nil)
	end
end

-- Tells the client a weapon's pace and reach with the knight's boons.
local function describe(player: Player, tool: Tool, weapon: Weapons.Weapon)
	tool:SetAttribute("Cooldown", cooldownOf(player, weapon))
	tool:SetAttribute("Reach", weapon.reach + KnightStats.get(player).reach)
end

local function onStatsChanged(player: Player)
	for _, holder in { player.Character :: Instance?, player:FindFirstChildOfClass("Backpack") :: Instance? } do
		for _, child in holder:GetChildren() do
			local weapon = if child:IsA("Tool") then weaponOf(child) else nil
			if weapon and child:IsA("Tool") then
				describe(player, child, weapon)
			end
		end
	end
end

local function makeTool(player: Player, weapon: Weapons.Weapon): Tool
	local tool = WeaponModels.tool(weapon.id, weapon.name, weapon.blurb)
	describe(player, tool, weapon)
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
	setChain(player, Combo.newChain())
	player.CharacterAdded:Connect(function(character)
		readyAt[player] = nil
		setChain(player, Combo.newChain())
		character:WaitForChild("Humanoid", 10)
		task.defer(arm, player)
	end)
	if player.Character then
		task.defer(arm, player)
	end
end

function WeaponService.Init()
	Remotes.Shoot.OnServerEvent:Connect(onAttack)
	KnightStats.onChanged(onStatsChanged)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
		chains[player] = nil
		lastNoTarget[player] = nil
	end)
end

function WeaponService.Start() end

return WeaponService
