---
description: Ravenhold's settled siege rules: when items unlock, how the horde scales with players, what mends between waves, catch-up gold, and how deaths are counted
type: decision
---

Decided while building the first version (2026-12-18). Numbers live in
`src/shared/config/Balance.luau`, `src/shared/logic/Waves.luau` and the top of
`src/server/services/GameService.luau`.

- **Unlocks:** an item is locked while its `unlockWave` is greater than
  `max(Wave, 1)`. GameState `Wave` becomes the coming wave when its Prepare
  starts and is 0 in the Intermission, so wave 0 counts as wave 1. The shop UI
  (`ShopRules`) and the server (`Shop.check`, DefenseService) use the same rule.
- **More knights, harder horde:** each extra knight adds 50% more invaders and 12%
  more health. Past 3 extra knights the count stops growing and health grows
  instead (`Waves.playerMultipliers`).
- **Between waves:** the princess heals 30% and the gate mends 30% of its maximum
  for free. A broken gate stays broken: rebuilding costs 120 gold, only between
  waves, and brings it back to 50%. Mending was added after the first playtest,
  where a gate left at 51/1500 after wave 1 fell in seconds in wave 2.
- **At most 8 knights per server**, set in the place (Open Cloud `serverSize`, 2026-12-18;
  it was 50). Past 4 knights the horde only gets tougher, and with 50 knights
  invaders would have had about 58 times their health.
- **Late joiners** get 60% of the wave-clear gold paid so far. Other knights get
  25% of each kill's XP.
- **Every invader death counts**, including ones from a fall or a script:
  CombatService listens to `Humanoid.Died`, so a wave never waits on a dead
  invader. Kills only pay gold when they come through `damageEnemy`.
- **Stuck invaders:** they jump after 4 s without progress, teleport ahead after
  12 s, and are discarded below y -30 or beyond 1200 studs.
- Invaders march at 1.5x speed until the bridge road (z < -190), so the long walk
  from the camps doesn't drag.
