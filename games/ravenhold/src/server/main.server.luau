--!strict
-- Server entry point (ServerScriptService.Server.main).
-- Every service is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

local folder = script.Parent.services

type Service = { Init: () -> (), Start: () -> () }

-- Order matters: collision groups before the world uses them, the world
-- before anything stands in it, player data and combat before the systems
-- that pay rewards and deal damage, saves before the boons and Renown that ask
-- for them, and GameService last because it runs the siege with all of them.
local services: { Service } = {
	require(folder.CollisionService),
	require(folder.WorldService),
	require(folder.PlayerDataService),
	require(folder.SaveService),
	require(folder.BoonService),
	require(folder.TelemetryService),
	require(folder.RenownService),
	require(folder.CombatService),
	require(folder.GateService),
	require(folder.PrincessService),
	require(folder.EnemyService),
	require(folder.TroopService),
	require(folder.DefenseService),
	require(folder.WeaponService),
	require(folder.AbilityService),
	require(folder.ReviveService),
	require(folder.ShopService),
	require(folder.GameService),
}

for _, service in services do
	service.Init()
end
for _, service in services do
	service.Start()
end

print("[server] started")
