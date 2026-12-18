# Bullseye Bay

Paths in this game's docs are relative to `games/bullseye-bay/`.

## Concept

A bright, cartoony first-person target-shooting game. You run around a small map
with a toy laser blaster and knock down targets for points in 90-second rounds.
Each target counts once per round, so you have to explore the whole map to find
them all. One button: shoot. Everyone on the server plays the same round. A match
is three rounds, one on each map; your points add up, and the best total wins.
There is no fighting between players.

The style (bright colours, chunky shapes, sunny scenery) is our own. It borrows
no names, characters, places, art or music from any other game.

## What exists now

**Rounds and matches** (`RoundService`, `logic/Round`): the server loops forever
through 3-round matches: round 1 on Bullseye Bay, round 2 on Snowglobe Village,
round 3 on Tumbleweed Canyon. Each round is Intermission, Countdown (3, 2, 1) and
Playing (90 s). The intermission shows the standings so far (or "Get ready"
before the first round) for 5 s; then the next map loads, its name pops up on
screen and everyone respawns on it with 9 s to look around. Targets stand up
when Playing starts and all fall when time runs out. "Score" in the player list
is your total for the match and keeps growing across the three rounds. After
round 3, "MATCH OVER!" pops up and the final standings stay up for 15 s; then a
new match starts on Bullseye Bay with everyone back to 0. Nothing is saved
between sessions.

**Targets** (`TargetService`, `TargetController`, `config/Targets`,
`logic/TargetMotion`, `TargetPose`): round discs with coloured rings and a
yellow bullseye, on wooden posts or hanging from buildings, spread across the
map (54 on Bullseye Bay: 32 Common, 11 Rare, 10 Epic, 1 Legendary). Four tiers:

| Tier | Colour | Points | Size (radius) |
|---|---|---|---|
| Common | red | 10 | 2.5 |
| Rare | blue | 20 | 2.2 |
| Epic | purple | 35 | 1.7 |
| Legendary | glowing gold | 75 | 1.6 |

A hit in the yellow centre (the inner 30% of the radius) is a bullseye and
scores double. Some targets slide side to side, bob up and down or circle; each
map's single Legendary target is small and sweeps a wide, fast circle high
above the middle, turning edge-on as it spins. Each player can hit each target
once per round (`logic/RoundHits`, checked on the server): a target you hit
tips over in a burst of confetti and stays down on your screen until the next
round, while other players still see it standing and can hit it. Targets move only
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
bullseye); a top bar with "ROUND 2/3", the clock (red in the last 10 seconds) and
your match total, and under it "TARGETS 12 / 54" (how many of this map's targets
you have hit this round); big 3-2-1-GO!, TIME'S UP!, MATCH OVER! and
next-map-name text; "+20" or "BULLSEYE! +40" floating up from the target; the
results panel between rounds ("ROUND 1 OF 3": the top three by total, and your
"This round +40 · Total 120"; after round 3, "FINAL RESULTS" with your final
place); and a one-line controls hint that matches your device.

**Sounds** (`SoundController`, `config/Sounds`): laser, hit ding (higher for a
bullseye), countdown beeps, end-of-round sting and launch-pad whoosh. Free
Creator Store sounds, chosen by name; swap any that sound wrong in
`config/Sounds`.

**Launch pads** (`LaunchPadController`, `Build.launchPad`): glowing pads with
chevrons throw you 20 to 40 studs into the air (each pad has its own power). Your
screen checks every frame whether you are standing on one. On Bullseye Bay there
are five, onto the bakery roof, the lifeguard tower, the barn, the Fort's spiral
tower and the Lookout plateau. Landing back on a pad
bounces you again; run onto it to carry your speed across.

**Maps** (`MapService`, `src/server/maps/`): generated in code, one at a time, a
new one every round, in a fixed order (see `docs/notes/map-rotation.md`). Each map is a
folder whose `Map.luau` returns a `Build.MapDef` with its own lighting (kept soft:
an earlier version was too bright in places). All fit inside ±200 studs.

**Bullseye Bay** (`maps/BullseyeBay/`): a grass island about 300 studs across with
a sand beach and sea around it, and sunny cartoon lighting. The ground is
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

**Snowglobe Village** (`maps/SnowglobeVillage/`, 50 targets, about 5,500 parts):
a snowy valley ringed by mountains, under grey winter light with light snowfall.
Players spawn around a huge decorated pine in the cobbled square (market stalls,
presents). North: a lane of snow-roofed cottages (three you can enter) leading
to a toy workshop with a clock tower. East: a frozen pond with a gazebo, a
skating hut and a creek with a wooden bridge. West: a ski hill you can walk up,
with a chairlift, a lodge on top and a ski jump. South-west: an ice fort with
towers you can climb by ladder. Pine forests, a rock arch, a lookout, a
treehouse and a lumber camp fill the corners. Four launch pads: workshop roof,
gazebo roof, fort tower, treehouse.

**Tumbleweed Canyon** (`maps/TumbleweedCanyon/`, 50 targets, about 4,500 parts):
a desert canyon in warm late-afternoon light, walled in by layered red mesas.
Players spawn on the main street of a small frontier town (sheriff's office,
general store, bank with a roof ramp, water tower, windmill). North: a mine
whose tunnel runs through a mesa, with a ramp to its top. West: two mesas joined
by a rope bridge. East: a mesa with a tethered hot-air balloon. South: an oasis
pool with palms, a dinosaur dig site and a railway station with a parked steam
train. Four launch pads throw you up next to mesas about 22 studs high: hold
forward in the air to land on top.

## How to see the current build

The private test copy is published as "First Game Test" on George's account:
https://www.roblox.com/games/93495668449364 (only people given access can join;
see `CONTRIBUTING.md`, "Sharing a game with testers").

1. Run `rojo serve games/bullseye-bay` in a terminal at the repo root. In Studio,
   open First Game Test (or your own copy of it), then Rojo panel > Connect.
2. Press F5 (Test > Play). On a MacBook, F-keys may need the Fn key.
3. You spawn in the town square in first person. Wait for 3-2-1-GO!, then
   click (hold) to blast targets. Watch the score at the top.
4. Walk onto a green pad to launch. Shoot a target, then shoot it again: the
   second hit scores nothing, and "TARGETS" under the clock counts up once.
5. When the clock hits 0:00 the results show ("ROUND 1 OF 3"); 5 seconds later
   the next map's name pops up and you respawn on it. Your score carries over.
6. After round 3 (about 5½ minutes in), "FINAL RESULTS" shows your total for
   15 s, then a new match starts on Bullseye Bay at 0. Press Shift+F5 to stop.
7. Two players: Test > Clients and Servers, 2 players, Start.
