--!strict
-- Server entry point (ServerScriptService.Server.main).
-- Every service is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

local CoinService = require(script.Parent.services.CoinService)

local services = {
	CoinService,
}

for _, service in services do
	service.Init()
end
for _, service in services do
	service.Start()
end

print("[server] started")
