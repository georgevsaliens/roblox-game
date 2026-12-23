--!strict
-- Client entry point (StarterPlayerScripts.Client.main, a LocalScript).
-- Every controller is listed here. Init runs for all of them first, then Start.
-- Start must not yield: spawn a thread for anything that waits.

local folder = script.Parent.controllers

type Controller = { Init: () -> (), Start: () -> () }

-- Shop needs Notify, Tutorial needs Shop, Boon needs Notify, Shop, Summary and
-- Effects, Weapon needs Effects and Aim.
local controllers: { Controller } = {
	require(folder.NotifyController),
	require(folder.HudController),
	require(folder.ShopController),
	require(folder.TutorialController),
	require(folder.SummaryController),
	require(folder.EffectsController),
	require(folder.TelegraphController),
	require(folder.NameplateController),
	require(folder.BoonController),
	require(folder.SceneryController),
	require(folder.CharacterMeshController),
	require(folder.AimController),
	require(folder.WeaponController),
	require(folder.AbilityController),
}

for _, controller in controllers do
	controller.Init()
end
for _, controller in controllers do
	controller.Start()
end

print("[client] started")
