--!strict
-- Server entry point (ServerScriptService.Server.main).
-- Every service is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

local MapService = require(script.Parent.services.MapService)
local RoundService = require(script.Parent.services.RoundService)
local ScoreService = require(script.Parent.services.ScoreService)
local ShootingService = require(script.Parent.services.ShootingService)
local TargetService = require(script.Parent.services.TargetService)

-- Order matters: the map is built before targets are placed on it.
local services = {
	MapService,
	ScoreService,
	TargetService,
	ShootingService,
	RoundService,
}

for _, service in services do
	service.Init()
end
for _, service in services do
	service.Start()
end

print("[server] started")
