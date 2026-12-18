--!strict
-- The shop: answers Remotes.BuyItem. The server checks every purchase with
-- logic/Shop, takes the gold, then hands over the weapon, armour or troop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Shop = require(ReplicatedStorage.Shared.logic.Shop)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local PlayerDataService = require(script.Parent.PlayerDataService)
local TroopService = require(script.Parent.TroopService)
local WeaponService = require(script.Parent.WeaponService)
local State = require(script.Parent.Parent.State)

local MIN_INTERVAL = 0.2 -- seconds between purchases from one knight
local MAX_ID_LENGTH = 40

local ShopService = {}

local lastPurchase: { [Player]: number } = {}

local function buy(player: Player, category: unknown, id: unknown): (boolean, string)
	if typeof(category) ~= "string" or typeof(id) ~= "string" or #id > MAX_ID_LENGTH then
		return false, "Unknown item"
	end
	local now = os.clock()
	if now - (lastPurchase[player] or 0) < MIN_INTERVAL then
		return false, "One at a time!"
	end
	lastPurchase[player] = now

	local melee, ranged = TroopService.counts()
	local wave = State:GetAttribute(StateNames.WAVE)
	local buyer: Shop.Buyer = {
		gold = PlayerDataService.gold(player),
		wave = if type(wave) == "number" then wave else 0,
		ownedWeapons = PlayerDataService.ownedWeapons(player),
		armorTier = PlayerDataService.armorTier(player),
		meleeTroops = melee,
		rangedTroops = ranged,
	}
	local ok, message, price = Shop.check(category, id, buyer)
	if not ok then
		return false, message
	end
	if not PlayerDataService.trySpend(player, price) then
		return false, "Not enough gold"
	end
	if category == "weapon" then
		PlayerDataService.addWeapon(player, id)
		WeaponService.give(player, id)
	elseif category == "armor" then
		local armor = Shop.findArmor(id)
		if armor then
			PlayerDataService.setArmorTier(player, armor.tier)
		end
	elseif category == "troop" then
		local called, hired, hireMessage = pcall(TroopService.hire, player, id)
		if not called or not hired then
			if not called then
				warn(`[ShopService] hiring {id} failed: {hired}`)
				hireMessage = "Could not hire right now"
			end
			PlayerDataService.addGold(player, price) -- refund
			return false, hireMessage
		end
		return true, hireMessage
	end
	return true, message
end

function ShopService.Init()
	Remotes.BuyItem.OnServerInvoke = function(player: Player, category: unknown, id: unknown)
		local ok, result, message = pcall(buy, player, category, id)
		if not ok then
			warn(`[ShopService] {player.Name} buying {category} {id}: {result}`)
			return false, "Something went wrong"
		end
		return result, message
	end
	Players.PlayerRemoving:Connect(function(player)
		lastPurchase[player] = nil
	end)
end

function ShopService.Start() end

return ShopService
