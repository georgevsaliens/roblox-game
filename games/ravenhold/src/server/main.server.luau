--!strict
-- Server entry point (ServerScriptService.Server.main).
-- Every service is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

type Service = { Init: () -> (), Start: () -> () }

local services: { Service } = {}

for _, service in services do
	service.Init()
end
for _, service in services do
	service.Start()
end

print("[server] started")
