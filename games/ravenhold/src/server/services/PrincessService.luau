--!strict
-- Princess Elara, who stands on the dais before the keep. If she falls, the
-- siege is lost. Her health lives on the GameState folder (PrincessHealth,
-- PrincessMaxHealth); GameService sets PrincessService.onDefeated.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.config.Balance)
local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)
local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local CombatService = require(script.Parent.CombatService)
local Npc = require(script.Parent.Parent.npc.Npc)
local Rigs = require(script.Parent.Parent.npc.Rigs)
local State = require(script.Parent.Parent.State)

local ALERT_INTERVAL = 10 -- seconds between "under attack" warnings
local REACH_RADIUS = 4 -- attackers reach her from the edge of the dais

local PrincessService = {}

PrincessService.onDefeated = nil :: (() -> ())?

local unit: CombatService.Unit? = nil
local lastAlert = -math.huge
local connections: { RBXScriptConnection } = {}

local function disconnectAll()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

local function spawnPrincess()
	disconnectAll()
	if unit then
		CombatService.unregister(unit)
		unit.model:Destroy()
		unit = nil
	end
	Rigs.waitUntilReady()
	local rig = Rigs.make("princess", true)
	rig.Name = "Princess Elara"
	local humanoid = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart
	local spot = MapLayout.PRINCESS
	local height = humanoid.HipHeight + root.Size.Y / 2
	local position = Vector3.new(spot.x, spot.y + height, spot.z)
	rig:PivotTo(CFrame.lookAt(position, position + Vector3.new(0, 0, -1)))
	root.Anchored = true
	humanoid.DisplayName = "Princess Elara"
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.NameDisplayDistance = 80
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	humanoid.MaxHealth = Balance.PRINCESS_HEALTH
	humanoid.Health = Balance.PRINCESS_HEALTH
	rig.Parent = workspace
	Npc.setup(rig, CollisionGroups.DEFENDERS, 0)

	local newUnit = CombatService.newUnit({
		model = rig,
		team = "defender",
		kind = "princess",
		radius = REACH_RADIUS,
		knockbackResist = 1,
	})
	CombatService.register(newUnit)
	unit = newUnit

	State:SetAttribute(StateNames.PRINCESS_MAX_HEALTH, humanoid.MaxHealth)
	State:SetAttribute(StateNames.PRINCESS_HEALTH, humanoid.Health)
	local lastHealth = humanoid.Health
	table.insert(
		connections,
		humanoid.HealthChanged:Connect(function(newHealth)
			State:SetAttribute(StateNames.PRINCESS_HEALTH, math.max(0, math.floor(newHealth + 0.5)))
			if newHealth < lastHealth then
				local now = os.clock()
				if now - lastAlert > ALERT_INTERVAL then
					lastAlert = now
					Remotes.Notify:FireAllClients(StateNames.Notify.ALERT, "The Princess is under attack!")
				end
			end
			lastHealth = newHealth
		end)
	)
	table.insert(
		connections,
		humanoid.Died:Connect(function()
			newUnit.dead = true
			CombatService.unregister(newUnit)
			if PrincessService.onDefeated then
				PrincessService.onDefeated()
			end
		end)
	)
end

function PrincessService.unit(): CombatService.Unit?
	return unit
end

function PrincessService.isAlive(): boolean
	return unit ~= nil and CombatService.alive(unit)
end

-- Heals her by a share of her maximum health.
function PrincessService.heal(fraction: number)
	if unit and CombatService.alive(unit) then
		local humanoid = unit.humanoid
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * fraction)
	end
end

-- A new siege: she stands again at full health. Yields until her rig is ready.
function PrincessService.reset()
	if unit and CombatService.alive(unit) then
		unit.humanoid.Health = unit.humanoid.MaxHealth
	else
		spawnPrincess()
	end
end

function PrincessService.Init()
	State:SetAttribute(StateNames.PRINCESS_MAX_HEALTH, Balance.PRINCESS_HEALTH)
	State:SetAttribute(StateNames.PRINCESS_HEALTH, Balance.PRINCESS_HEALTH)
end

-- She first appears when GameService resets the siege for the first knight.
function PrincessService.Start() end

return PrincessService
