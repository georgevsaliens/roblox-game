--!strict
-- Builds the whole static world at server start: light, terrain, the castle,
-- the courtyard, the bridge, the field, the forest and the war camps, all under
-- workspace.Map, plus the one SpawnLocation at PLAYER_SPAWN. Init yields
-- often while it builds, so the server never freezes. Coordinates come
-- from config/MapLayout; where scenery may stand comes from logic/WorldPlan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)

local world = ServerScriptService.Server.world
local Bridge = require(world.Bridge)
local Build = require(world.Build)
local Courtyard = require(world.Courtyard)
local Gates = require(world.Gates)
local Ground = require(world.Ground)
local Keep = require(world.Keep)
local Outside = require(world.Outside)
local Sky = require(world.Sky)
local Walls = require(world.Walls)

local WorldService = {}

-- Remove the template baseplate and spawn points a new place comes with.
local function clearTemplate()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, item in workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			item:Destroy()
		end
	end
end

local function spawnLocation(map: Folder)
	local spawn = MapLayout.PLAYER_SPAWN
	local location = Instance.new("SpawnLocation")
	location.Name = "PlayerSpawn"
	location.Anchored = true
	location.Size = Vector3.new(10, 1, 10)
	-- Its top sits just above the cobbles; players face north toward the gate.
	location.CFrame = CFrame.new(spawn.x, spawn.y - 0.4, spawn.z)
	location.Neutral = true
	location.Duration = 0
	location.Transparency = 1
	location.CanCollide = false
	location.CastShadow = false
	location.Parent = map
end

function WorldService.Init()
	local started = os.clock()
	-- Built unparented, so nothing replicates or simulates until it is whole.
	local map = Instance.new("Folder")
	map.Name = "Map"
	Sky.build()
	Ground.build()
	-- A joining knight can spawn during the yielding terrain build. Leave
	-- the template floor under them until the courtyard has solid ground.
	clearTemplate()
	task.wait()
	Walls.build(map)
	Gates.build(map)
	Keep.build(map)
	Courtyard.build(map)
	Bridge.build(map)
	Outside.build(map)
	spawnLocation(map)
	map.Parent = workspace
	print(string.format("[WorldService] built %d parts in %.1f s", Build.count, os.clock() - started))
end

function WorldService.Start() end

return WorldService
