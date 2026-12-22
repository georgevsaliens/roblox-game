--!strict
-- Each knight's run: gold, level and experience, kills, armour and owned
-- weapons, kept as attributes on the Player (names in config/StateNames).
-- Nothing is saved: every siege starts fresh. Also sets each character's
-- health, speed, collision group and armour look.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Armor = require(ReplicatedStorage.Shared.config.Armor)
local Balance = require(ReplicatedStorage.Shared.config.Balance)
local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local Progression = require(ReplicatedStorage.Shared.logic.Progression)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local CollisionService = require(script.Parent.CollisionService)
local Gear = require(script.Parent.Parent.npc.Gear)
local KnightStats = require(script.Parent.Parent.KnightStats)
local State = require(script.Parent.Parent.State)

local CATCH_UP_SHARE = 0.6 -- a knight joining mid-siege gets this share of the wave gold so far
local SHARED_XP = 0.25 -- other knights get this share of the experience for a kill

local MIN_HEALTH = 60 -- boons that cost health never take a knight below this

local PlayerDataService = {}

-- Extra starting gold for a knight; RenownService sets it from their rank.
PlayerDataService.startingBonus = nil :: ((player: Player) -> number)?

-- Gold a knight had when they left, by UserId, for this run only: rejoining
-- gives it back instead of a fresh purse, so leaving cannot refill gold.
local leftWith: { [number]: number } = {}

local function number(player: Player, name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function setFresh(player: Player)
	local wave = State:GetAttribute(StateNames.WAVE)
	local catchUp = 0
	if type(wave) == "number" then
		for w = 1, wave - 1 do
			catchUp += Progression.waveClearGold(w)
		end
	end
	local bonus = if PlayerDataService.startingBonus then PlayerDataService.startingBonus(player) else 0
	local gold = leftWith[player.UserId] or Balance.START_GOLD + bonus + math.floor(catchUp * CATCH_UP_SHARE)
	player:SetAttribute(StateNames.GOLD, gold)
	player:SetAttribute(StateNames.LEVEL, 1)
	player:SetAttribute(StateNames.XP, 0)
	player:SetAttribute(StateNames.XP_TO_NEXT, Progression.xpToNext(1))
	player:SetAttribute(StateNames.KILLS, 0)
	player:SetAttribute(StateNames.ARMOR_TIER, 0)
	player:SetAttribute(StateNames.OWNED_WEAPONS, "arming_sword")
end

function PlayerDataService.gold(player: Player): number
	return number(player, StateNames.GOLD)
end

function PlayerDataService.level(player: Player): number
	return math.max(1, number(player, StateNames.LEVEL))
end

function PlayerDataService.armorTier(player: Player): number
	return number(player, StateNames.ARMOR_TIER)
end

function PlayerDataService.addGold(player: Player, amount: number)
	player:SetAttribute(StateNames.GOLD, PlayerDataService.gold(player) + math.floor(amount))
end

-- Takes `price` gold if the knight has it. Returns whether it was taken.
function PlayerDataService.trySpend(player: Player, price: number): boolean
	local gold = PlayerDataService.gold(player)
	if gold < price then
		return false
	end
	player:SetAttribute(StateNames.GOLD, gold - price)
	return true
end

local function maxHealth(player: Player): number
	local health = Progression.maxHealth(PlayerDataService.level(player), PlayerDataService.armorTier(player))
	return math.max(MIN_HEALTH, health + KnightStats.get(player).maxHealth)
end

-- Raises the character's max health to match level and armour, healing the gain.
local function refreshHealth(player: Player, healFully: boolean)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local newMax = maxHealth(player)
	local gain = newMax - humanoid.MaxHealth
	humanoid.MaxHealth = newMax
	humanoid.Health = if healFully then newMax else math.min(newMax, humanoid.Health + math.max(0, gain))
end

function PlayerDataService.addXp(player: Player, amount: number)
	local level, xp, gained =
		Progression.addXp(PlayerDataService.level(player), number(player, StateNames.XP), math.floor(amount))
	player:SetAttribute(StateNames.LEVEL, level)
	player:SetAttribute(StateNames.XP, xp)
	player:SetAttribute(StateNames.XP_TO_NEXT, Progression.xpToNext(level))
	if gained > 0 then
		Remotes.Notify:FireClient(player, StateNames.Notify.LEVEL_UP, tostring(level))
		refreshHealth(player, true)
	end
end

-- Rewards a kill: gold and experience to the killer, some experience to everyone else.
function PlayerDataService.rewardKill(killer: Player, gold: number, xp: number)
	if killer.Parent ~= Players then
		return
	end
	PlayerDataService.addGold(killer, gold)
	PlayerDataService.addXp(killer, xp)
	killer:SetAttribute(StateNames.KILLS, number(killer, StateNames.KILLS) + 1)
	for _, other in Players:GetPlayers() do
		if other ~= killer then
			PlayerDataService.addXp(other, xp * SHARED_XP)
		end
	end
end

-- Rewards from a defence or troop the knight owns: gold and experience, no kill count.
function PlayerDataService.rewardAssist(owner: Player, gold: number, xp: number)
	if owner.Parent ~= Players then
		return
	end
	PlayerDataService.addGold(owner, gold)
	PlayerDataService.addXp(owner, xp)
end

function PlayerDataService.ownedWeapons(player: Player): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	local text = player:GetAttribute(StateNames.OWNED_WEAPONS)
	if type(text) == "string" then
		for id in string.gmatch(text, "[^,]+") do
			owned[id] = true
		end
	end
	return owned
end

function PlayerDataService.addWeapon(player: Player, id: string)
	local text = player:GetAttribute(StateNames.OWNED_WEAPONS)
	local list = if type(text) == "string" and text ~= "" then text .. "," .. id else id
	player:SetAttribute(StateNames.OWNED_WEAPONS, list)
end

-- Dresses a knight's character for their armour tier, under a Ravenhold
-- tabard: a gambeson and kettle hat at tier 0, mail and a coif at tier 1, steel plate and a
-- bascinet at tier 2, a plumed great helm and a royal cape at tier 3. Hats and
-- hair are hidden under the kettle hat, coif or helm.
local function dressCharacter(character: Model, tier: number)
	if not character:FindFirstChild("UpperTorso") then
		return -- not an R15 body; leave it as it is
	end
	for _, child in character:GetChildren() do
		if child.Name == "Gear" then
			child:Destroy()
		end
	end
	for _, child in character:GetChildren() do
		local handle = child:FindFirstChild("Handle")
		if child:IsA("Accessory") and handle and handle:IsA("BasePart") then
			local onHead = child.AccessoryType == Enum.AccessoryType.Hat
				or child.AccessoryType == Enum.AccessoryType.Hair
			if onHead then
				handle.Transparency = 1
			end
		end
	end
	local C = Gear.COLORS
	local ok, err = pcall(function()
		if tier >= 2 then
			Gear.fullPlate(character, C.STEEL)
		elseif tier == 1 then
			Gear.mail(character)
			Gear.coif(character)
		else
			Gear.gambeson(character, C.GAMBESON)
			Gear.helmet(character, C.DARK_STEEL, true)
			Gear.boots(character, C.DARK_LEATHER, "leather")
		end
		Gear.tabard(character, C.ROYAL_BLUE, C.GOLD) -- with its belt
		if tier == 0 then
			Gear.sash(character, C.LEATHER, "leather")
		elseif tier >= 3 then
			Gear.greatHelm(character, C.STEEL, C.ROYAL_BLUE)
			Gear.cape(character, C.ROYAL_BLUE, 3.6)
		elseif tier == 2 then
			Gear.bascinet(character, C.STEEL, true)
		end
	end)
	if ok then
		for _, armor in Armor do
			if armor.tier == tier then
				character:SetAttribute("RavenLook", armor.id)
				character:AddTag("RavenholdCharacter")
				break
			end
		end
	else
		warn(`[PlayerData] could not dress {character.Name}: {err}`)
	end
end

function PlayerDataService.setArmorTier(player: Player, tier: number)
	player:SetAttribute(StateNames.ARMOR_TIER, tier)
	refreshHealth(player, false)
	if player.Character then
		dressCharacter(player.Character, tier)
	end
end

-- Starts every knight's run over (a new siege).
function PlayerDataService.resetAll()
	table.clear(leftWith)
	for _, player in Players:GetPlayers() do
		setFresh(player)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	CollisionService.setGroup(character, CollisionGroups.DEFENDERS)
	humanoid.WalkSpeed = Balance.PLAYER_WALK_SPEED * KnightStats.get(player).moveSpeed
	humanoid.MaxHealth = maxHealth(player)
	humanoid.Health = humanoid.MaxHealth
	humanoid.BreakJointsOnDeath = false
	-- Accessories load in after CharacterAdded; dress once the body is there.
	task.defer(dressCharacter, character, PlayerDataService.armorTier(player))
end

-- Per-player signal connections, disconnected when the player leaves.
local connections: { [Player]: { RBXScriptConnection } } = {}

local function onPlayerAdded(player: Player)
	setFresh(player)
	connections[player] = {
		player.CharacterAdded:Connect(function(character)
			onCharacterAdded(player, character)
		end),
		-- Again once hats and hair have loaded, so a helm hides them.
		player.CharacterAppearanceLoaded:Connect(function(character)
			dressCharacter(character, PlayerDataService.armorTier(player))
		end),
	}
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

-- New boons can change a knight's health and speed.
local function onStatsChanged(player: Player)
	refreshHealth(player, false)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Balance.PLAYER_WALK_SPEED * KnightStats.get(player).moveSpeed
	end
end

function PlayerDataService.Init()
	KnightStats.onChanged(onStatsChanged)
	Players.RespawnTime = Balance.RESPAWN_SECONDS
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		leftWith[player.UserId] = number(player, StateNames.GOLD)
		for _, connection in connections[player] or {} do
			connection:Disconnect()
		end
		connections[player] = nil
	end)
end

function PlayerDataService.Start() end

return PlayerDataService
