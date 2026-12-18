--!strict
-- Reading the replicated run state (attributes on ReplicatedStorage.GameState)
-- and the local player's own attributes, with defaults for the moment after
-- joining when an attribute is still nil.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StateNames = require(ReplicatedStorage:WaitForChild("Shared").config.StateNames)

local State = {}

State.player = Players.LocalPlayer

-- Yields until the server has created the GameState folder. Call from a
-- spawned thread, never directly in Start.
function State.waitForFolder(): Instance
	return ReplicatedStorage:WaitForChild(StateNames.FOLDER)
end

function State.number(instance: Instance, name: string, default: number): number
	local value = instance:GetAttribute(name)
	if typeof(value) == "number" and value == value and math.abs(value) ~= math.huge then
		return value
	end
	return default
end

function State.string(instance: Instance, name: string, default: string): string
	local value = instance:GetAttribute(name)
	if typeof(value) == "string" then
		return value
	end
	return default
end

-- Calls `callback` whenever any of the named attributes changes. The returned
-- connections live as long as the instance unless disconnected.
function State.watch(instance: Instance, names: { string }, callback: () -> ()): { RBXScriptConnection }
	local connections = {}
	for _, name in names do
		table.insert(connections, instance:GetAttributeChangedSignal(name):Connect(callback))
	end
	return connections
end

return State
