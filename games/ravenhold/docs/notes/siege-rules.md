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
- **More knights, harder horde:** each extra knight adds 60% more invaders and 25%
  more health. The count reaches its cap (3x) at 5 knights; past that, extra
  knights add health instead (`Waves.playerMultipliers`). Groups also grow with the
  count and their invaders follow each other sooner. Before (50%, 12%, and groups
  the same size for any crew) four knights of any skill won nearly every siege in
  `tools/sim`; now a crew of four newcomers wins about 7 in 10.
- **Difficulty is set with `tools/sim`,** not by feel alone. Invaders get 23.5%
  tougher each wave. That widens the gap between good and new knights, while
  harder blows or tougher bosses only pile the losses up in waves 10, 15 and 20,
  and more invaders make a siege easier, since they pay. Bosses grow with the wave
  too, so their numbers in `config/Enemies` look small.
- **Gentle start:** for one knight, waves 1 to 3 come in groups of 2, 3 and 4 with a 5 s pause
  between groups (6 from wave 4, growing to 12), which ends at once when the field
  is empty, and invaders' blows on knights do 50% in wave 1
  and 75% in wave 2 (`Waves.groupSize`, `Waves.knightDamage`). The first-time
  player test lost wave 1 when all 8 raiders reached the knight together and
  killed them in about 3 s.
- **Swings aim themselves:** a melee swing with nothing in its arc goes at the
  nearest invader in reach, because young players click at enemies beside them.
  On touch and gamepad the client turns the knight to face it; with a mouse the
  knight keeps facing the cursor and the swing still lands (kept on purpose in
  round 3, though it can hit an invader behind the knight).
- **No safe spots:** an invader that cannot get at a knight goes back to the road,
  and leaves that knight alone until they move 8 studs or are within its reach, so standing on a ledge
  costs the gate instead of holding up the wave.
- **Rejoining** in the same run gives back the gold a knight left with, not a
  fresh purse, so leaving cannot refill gold.
- **Between waves:** the princess heals 30% and the gate mends 30% of its maximum
  for free. A broken gate stays broken: rebuilding costs 120 gold, only between
  waves, and brings it back to 50%. Mending was added after the first playtest,
  where a gate left at 51/1500 after wave 1 fell in seconds in wave 2.
- **At most 8 knights per server**, set in the place (Open Cloud `serverSize`, 2026-12-18;
  it was 50). Past 5 knights the horde only gets tougher, and with 50 knights
  invaders would have had about 58 times their health.
- **Late joiners** get 60% of the wave-clear gold paid so far. Other knights get
  25% of each kill's XP.
- **Every invader death counts**, including ones from a fall or a script:
  CombatService listens to `Humanoid.Died`, so a wave never waits on a dead
  invader. Kills only pay gold when they come through `damageEnemy`.
- **Stuck invaders:** see `fighting-and-choices.md`. They are discarded below
  y -30 or beyond 1200 studs.
- Invaders march at twice their speed until the bridge road (z < -190), kept
  between 16 and 30 studs a second, so the long walk from the camps doesn't drag.
- **Starting early pays:** when everyone votes, each knight gets 2 gold for every
  second of the break given up. The end screen can be voted away too.
