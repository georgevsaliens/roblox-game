--!strict
-- Client entry point (StarterPlayerScripts.Client.main, a LocalScript).
-- Every controller is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

local BlasterController = require(script.Parent.controllers.BlasterController)
local HudController = require(script.Parent.controllers.HudController)
local LaunchPadController = require(script.Parent.controllers.LaunchPadController)
local SoundController = require(script.Parent.controllers.SoundController)
local TargetController = require(script.Parent.controllers.TargetController)

local controllers = {
	SoundController,
	TargetController,
	BlasterController,
	HudController,
	LaunchPadController,
}

for _, controller in controllers do
	controller.Init()
end
for _, controller in controllers do
	controller.Start()
end

print("[client] started")
