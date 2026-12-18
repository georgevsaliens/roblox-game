--!strict
-- Registers the collision groups in config/CollisionGroups and which of them
-- collide. It is the first service to Init, so the groups exist before any
-- part is put in one.

local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollisionGroups = require(ReplicatedStorage.Shared.config.CollisionGroups)

local DEFENDERS = CollisionGroups.DEFENDERS
local ENEMIES = CollisionGroups.ENEMIES
local BARRIER = CollisionGroups.ENEMY_BARRIER
local DEBRIS = CollisionGroups.DEBRIS

local CollisionService = {}

-- Puts every part of a model (and parts added to it later) in a group.
-- Returns the connection that keeps new parts in the group; it ends when the
-- model is destroyed.
function CollisionService.setGroup(model: Instance, group: string): RBXScriptConnection
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = group
		end
	end
	return model.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = group
		end
	end)
end

function CollisionService.Init()
	for _, group in { DEFENDERS, ENEMIES, BARRIER, DEBRIS } do
		PhysicsService:RegisterCollisionGroup(group)
	end
	-- Knights and troops walk through the sally port barrier; invaders cannot.
	PhysicsService:CollisionGroupSetCollidable(DEFENDERS, BARRIER, false)
	-- Knights and troops do not shove each other; invaders do not jam in a crowd.
	PhysicsService:CollisionGroupSetCollidable(DEFENDERS, DEFENDERS, false)
	PhysicsService:CollisionGroupSetCollidable(ENEMIES, ENEMIES, false)
	-- Bodies and broken planks rest on the world and get in nobody's way.
	for _, group in { DEFENDERS, ENEMIES, BARRIER, DEBRIS } do
		PhysicsService:CollisionGroupSetCollidable(DEBRIS, group, false)
	end
end

function CollisionService.Start() end

return CollisionService
