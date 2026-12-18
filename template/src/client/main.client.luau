--!strict
-- Client entry point (StarterPlayerScripts.Client.main, a LocalScript).
-- Every controller is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

type Controller = { Init: () -> (), Start: () -> () }

local controllers: { Controller } = {}

for _, controller in controllers do
	controller.Init()
end
for _, controller in controllers do
	controller.Start()
end

print("[client] started")
