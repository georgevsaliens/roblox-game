--!strict
-- The run state folder, ReplicatedStorage.GameState (names in
-- config/StateNames). It is created when this module is first required, so
-- every service can read and write it from Init on. Only the server writes it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StateNames = require(ReplicatedStorage.Shared.config.StateNames)

local folder = Instance.new("Folder")
folder.Name = StateNames.FOLDER
folder.Parent = ReplicatedStorage

return folder
