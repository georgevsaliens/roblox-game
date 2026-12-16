# The game

## Concept: Bullseye Bay

A bright, cartoony first-person target-shooting game on a small island. You run
around with a toy laser blaster and knock down targets for points in 90-second
rounds. One button: shoot. Everyone on the server plays the same round, and the
best score wins. There is no fighting between players.

The style (bright colours, chunky shapes, sunny island) is our own. It borrows
no names, characters, places, art or music from any other game.

## What exists now

**Rounds** (`RoundService`, `logic/Round`): the server loops forever through
Intermission (10 s: last round's results, or "Get ready" before the first),
Countdown (3, 2, 1) and Playing (90 s). Targets stand up when Playing starts and
all fall when time runs out. Scores reset at the start of each round. Your best
round this session is kept in "Best". Nothing is saved between sessions.

**Targets** (`TargetService`, `TargetController`, `config/Targets`,
`logic/TargetMotion`, `TargetPose`): round discs with coloured rings and a
yellow bullseye, on wooden posts or hanging from buildings, spread across the
map: 54 in all (32 Common, 11 Rare, 10 Epic, 1 Legendary). Four tiers:

| Tier | Colour | Points | Size (radius) | Back up after |
|---|---|---|---|---|
| Common | red | 10 | 2.5 | 4 s |
| Rare | blue | 20 | 2.2 | 5 s |
| Epic | purple | 35 | 1.7 | 7 s |
| Legendary | glowing gold | 75 | 2.6 | 15 s |

A hit in the yellow centre (the inner 30% of the radius) is a bullseye and
scores double. Some targets slide side to side, bob up and down or circle; the
single Legendary target circles high above the town. A hit target tips over
backwards in a burst of confetti and springs back up later. Targets move only
on each player's screen, from a shared clock; the server never moves them but
uses the same maths to judge hits.

**Blaster** (`BlasterController`, `ShootingService`, `logic/ShotRules`,
`config/Blaster`): first-person only. Hold left mouse, the right trigger, or the
round FIRE button on phones to shoot about six lasers a second. Each laser goes
where the crosshair points. Your screen draws it at once and asks the server to
score it. The server checks that you are alive, that the shot starts at your
head and that nothing solid is in the way. It also checks that the point really
lies on the target's face at that moment, and that you are not firing faster
than the blaster allows. Other players see your laser in pink, coming from a
small blaster in your hand.

**Screen** (`HudController`): crosshair; a hitmarker on a hit (gold for a
bullseye); a top bar with the clock (red in the last 10 seconds) and your score;
big 3-2-1-GO! and TIME'S UP! text; "+20" or "BULLSEYE! +40" floating up from the
target; the results panel between rounds; and a one-line controls hint that
matches your device.

**Sounds** (`SoundController`, `config/Sounds`): laser, hit ding (higher for a
bullseye), countdown beeps, end-of-round sting and launch-pad whoosh. Free
Creator Store sounds, chosen by name; swap any that sound wrong in
`config/Sounds`.

**Launch pads** (`LaunchPadController`, `Build.launchPad`): five glowing pads
with chevrons, one per area except Nature, throw you 20 to 40 studs into the air
(each pad has its own power), onto the bakery roof, the lifeguard tower, the
barn, the Fort's spiral tower and the Lookout plateau. Landing back on a pad
bounces you again; run onto it to carry your speed across.

**The map** (`MapService`, `src/server/map/`): generated in code when the server
starts (see `docs/decisions.md`). A grass island about 300 studs across with a
sand beach and sea around it, and sunny cartoon lighting. The ground is
LeafyGrass terrain rather than Grass, because Grass grows tall animated blades
through floors and only a human can switch that off in Studio. Six player spawns ring
the town square. Areas:

- **Town** (centre): the square where everyone spawns.
- **Farm** (north): red barn, silo, crop field, farmhouse, tractor, wind pump,
  chicken coop and duck pond.
- **Fort** (west): wooden fort and construction yard.
- **Lookout** (east): a hill with a watchtower.
- **Beach** (south): snack shack, lifeguard tower, umbrellas and sandcastles,
  and a dock out over the sea with a boathouse and sailboat.
- **Nature** (the corners between areas): trees, rocks, bushes and flowers.

## How to see the current build

1. `rojo serve` running in a terminal in this repo, and Studio connected to it
   (Rojo panel > Connect), with your DEV place open.
2. Press F5 (Test > Play). On a MacBook, F-keys may need the Fn key.
3. You spawn in the town square in first person. Wait for 3-2-1-GO!, then
   click (hold) to blast targets. Watch the score at the top.
4. Step on a green pad to launch. When the clock hits 0:00 the results show and
   a new round starts 10 seconds later. Press Shift+F5 to stop.
5. Two players: Test > Clients and Servers, 2 players, Start.
