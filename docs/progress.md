# Progress log

Newest first. One entry per finished task, written by whoever (or whichever
agent) finished it. This is where a human looks to review progress without
reading code.

Template:

```markdown
## YYYY-MM-DD: <title> (branch `feat/...`)

What changed: <prose, by system: what a player sees, what the server decides>

How to see it: <numbered steps in Studio>

Verified: <lune run check / playtest scenario and result>
Not verified: <e.g. multiplayer, phones, feel>
```

## 2026-12-16: Merged to main and published privately (branch `chore/publish-setup`)

What changed: `feat/bullseye-bay`, `feat/map-rotation` and `feat/match-totals`
were merged into `main`. George published the place from Studio as a private
game, "First Game Test" (place 93495668449364,
https://www.roblox.com/games/93495668449364). `default.project.json` now has
`servePlaceIds`, so `rojo serve` syncs only into that place and cannot overwrite
any other place that happens to be open.

How to see it: open the link while signed in as George and press Play. Anyone
else needs access first (README "Sharing the game with testers").

Verified: before publishing, Studio held exactly `main`'s 52 scripts and no
others. After publishing, Studio reports place 93495668449364 with the same 52
scripts. `lune run check` passes.
Not verified: joining from another account (the cousin is the first test), and
two players in one server.

## 2026-12-16: Three-round matches with a final leaderboard (branch `feat/match-totals`)

What changed, from George's second playtest note ("stop it after 3 rounds and
add all three scores up for a final leaderboard"):

- **Rounds and matches.** The server now plays 3-round matches: Bullseye Bay,
  then Snowglobe Village, then Tumbleweed Canyon. The round number picks the
  map, so every match plays all three. After round 3, "MATCH OVER!" pops up and
  the final standings stay up for 15 s (a round's results stay 5 s). Then a new
  match starts on Bullseye Bay with everyone back to 0. The server starts the
  next match by itself, so a late joiner never waits long.
- **Scores add up.** "Score" in the player list and the top bar is your match
  total and no longer resets each round. The per-round "Best" stat is gone. The
  server also keeps what you scored in the round just played, for the results.
- **Screen.** The top bar reads "ROUND 2/3" while playing, and "ROUND 3 IN" or
  "NEW MATCH IN" between rounds. The results panel is titled "ROUND 1 OF 3" and
  shows the top three by total plus "This round +40 · Total 120 · #2". After
  round 3 it is titled "FINAL RESULTS", with "You won with N points!", "Tied for
  first…", "You placed #k…" or, when playing alone, "Your total: N points!".
- `RoundOver` now carries `(standings, round)`, and a new ReplicatedStorage
  attribute `RoundNumber` holds the round being played or the next one. The
  match rules (`isFinal`, `nextRound`, `resultsSeconds`) are in `logic/Round`
  with spec tests.
- README "Sharing the game with testers" now matches Roblox's current docs:
  you can add a tester as an early tester or give them Play access, and Play
  access needs the Playtesters switch turned on.

How to see it:

1. `rojo serve` running and Studio connected; press F5.
2. Hit a few targets in round 1. When time runs out, the panel says
   "ROUND 1 OF 3" with "This round +N · Total N".
3. On Snowglobe Village your score starts where it left off. Score again.
4. After round 3 on Tumbleweed Canyon (about 5½ minutes in), "MATCH OVER!" and
   "FINAL RESULTS" show your total for 15 s. Then Bullseye Bay loads and your
   score is 0 again, with "ROUND 1/3" at the top.

Verified: `lune run check` passes (25 tests). `studio-playtester` played one
full match solo: the score went 20, 40, 60 across the three rounds without
resetting; the titles were "ROUND 1 OF 3", "ROUND 2 OF 3" and "FINAL RESULTS"
with "Your total: 60 points!"; the final panel stayed up 15.2 s; then Bullseye
Bay loaded with the score at 0 and "ROUND 1/3". No script errors or warnings.
`luau-reviewer` found no rule violations in the code. Its findings were fixed:
the tie wording, an unused return value and these docs.

Not verified: two or more players. The standings with several names, ties and
"You placed #2" have never been on screen; test with Test > Clients and
Servers, 2 players. Whether 15 s is the right length for the final screen is a
question of feel.

## 2026-12-16: A new map every round, once-a-round targets, working pads (branch `feat/map-rotation`)

What changed, from George's first playtest notes:

- **Launch pads work when you walk onto them.** They used to wait for a touch
  event that fires only when parts overlap, and a character walking onto a pad
  stands on top of it without overlapping. Now each player's screen checks every
  frame whether you are standing on a pad.
- **A new map every round.** Maps rotate Bullseye Bay → Snowglobe Village →
  Tumbleweed Canyon. Five seconds into the intermission the old map is
  destroyed, the next is built in its place, its name pops up, and everyone
  respawns on it with 9 s to look around (intermission is now 14 s). Each map
  is a folder under `src/server/maps/` with its own lighting; two builder
  subagents made the new maps in parallel. If a map's code ever errors, the
  server falls back to Bullseye Bay instead of freezing.
- **Each target counts once per round, per player.** The server records who hit
  what (`logic/RoundHits`, with a spec) and ignores repeats. A target you hit
  tips over and stays down on your screen only; other players still see it up
  and can hit it. Targets no longer respawn mid-round. Under the clock,
  "TARGETS 3 / 50" counts the ones you have found.
- **Harder golden target:** smaller (radius 1.6, was 2.6) and on a wider, faster
  circle (85 studs, 16 s a lap, at height 58 on Bullseye Bay).
- **Softer light:** Bullseye Bay's brightness, bloom, saturation and glare are
  turned down; the new maps were built to the same softer limits.

How to see it:
1. `rojo serve` running and Studio connected, then F5.
2. Walk onto the green pad by the bakery (east of the fountain): you fly up.
3. When the round starts, shoot a target, then shoot it again: the second hit
   scores nothing, and "TARGETS" under the clock goes up once.
4. Look up for the small gold target sweeping a wide circle overhead.
5. Wait for 0:00. After the results, "SNOWGLOBE VILLAGE" pops up and you
   respawn in the snow; the round after that is "TUMBLEWEED CANYON".
6. On a new map, walk onto a pad and hold W toward the roof or mesa next to it.

Verified: `lune run check` (format, lint, strict types, 23 Lune tests).
`luau-reviewer` on the framework; four of its findings fixed (map build
fallback, posts ignoring players, downed targets no longer catching your shots,
respawn errors). Four `studio-playtester` runs:
- Walking onto pads launches you 28-39 studs high.
- A second hit on the same target scores nothing; the server still has the
  target up while the shooter sees it flat; the next round it scores again.
- All three maps load in rotation with no errors from our scripts: 54, 50 and
  50 targets; the banner shows each name; the player respawns on a spawn pad.
- Steering in the air from pads lands on the workshop roof and fort tower
  (Snowglobe) and on two mesas (Tumbleweed). The ski slope and the mine mesa
  ramp can be walked up, and a fort ladder climbed.
- No target disc inside a solid part (the first Tumbleweed run found a stone
  and a barrel in the way; both fixed).
- Wide and first-person screenshots: edges of the world are mountains or
  cliffs, nothing glaring.

Two problems found in play and fixed: `Terrain:SetMaterialColor` rejects Water
(the desert map failed to build; the fallback kept the game running), and the
map-name banner cannot show when the same map loads twice in a row (it never
does with three maps).

Not verified:
- **Two players:** never tested. That covers someone else still seeing a target
  you hit, and the counter. Use Test > Clients and Servers, 2 players.
- **Phones:** not tested on either new map (about 4,500-5,500 parts each).
- **Feel:** whether the golden target is now too hard, and whether 9 s is
  enough to look around a new map.
- **The new maps up close:** only some areas were screenshotted; a few targets
  may be awkward to reach.

## 2026-12-16: Bullseye Bay, first playable (branch `feat/bullseye-bay`)

What changed: The starter coin demo is gone. In its place is a first-person
target shooter on a small cartoon island (`docs/game.md` has the full
description).

- **Rounds:** the server runs them forever: 10 s intermission, 3-2-1, then 90 s
  of play.
- **Targets:** 54 targets in four tiers (10/20/35/75 points; a bullseye doubles
  it) stand up when a round starts. A hit target tips over in confetti and
  comes back a few seconds later. Some slide, bob or circle; each player's
  screen animates them from a shared clock, and the server judges hits with the
  same maths.
- **Blaster:** holding fire shoots about six lasers a second. The server checks
  each shot (alive, from your head, nothing in the way, really on the target,
  not too fast) before scoring it.
- **Screen and sound:** clock, score, countdown, hit popups, results, sounds.
- **Launch pads:** five pads throw players 20-40 studs up onto roofs and towers.
- **The map:** generated in code at server start (new decision in
  `docs/decisions.md`): Town square, Farm, Fort, Lookout hill, Beach with a
  dock, and wooded corners. Four builder subagents made the areas in parallel.

Two Studio surprises are now written into the code's comments.

- **Terrain:** terrain fills don't land where you aim. Cylinders round up to whole
  4-stud voxels, so the island's top layer is written voxel by voxel to put the
  ground at exactly y 0.
- **Properties:** a script may not set `Terrain.Decoration` or `GrassLength`;
  either one crashed the server. The island uses LeafyGrass instead, which has no
  tall blades.

How to see it:
1. `rojo serve` running and Studio connected (Rojo > Connect), then F5.
2. You spawn in the town square in first person. Wait for 3-2-1-GO!.
3. Hold left click to blast targets; watch the score at the top, the "+20"
   popups and the confetti. Gold popups mean a bullseye.
4. Step on a glowing pad (by the bakery, east of the town square) to launch.
5. At 0:00 the results panel shows; a new round starts 10 s later.

Verified: `lune run check` (format, lint, strict types, 19 Lune tests). Two
`luau-reviewer` passes, with every bug they found fixed. `studio-playtester`
runs, the last one on the final map:
- No errors from our scripts.
- 54 targets placed.
- Terrain at y 0.00 everywhere it should be. Spawns and pads sit on the ground.
- No target is buried or inside a part.
- A scripted shot and a real held mouse click both scored (0 to 20, 20 to 40).
  The hit target went down and came back up.
- All five pads launch: 23-39 studs high after the fix.
- The Lookout ramps can be walked up to the plateau, and the silo and
  lifeguard-tower ladders can be climbed.
- First-person screenshots of every area look right.

Not verified:
- **Two players:** never tested. That covers other players' pink lasers and the
  blaster in their hand. Use Test > Clients and Servers, 2 players.
- **Phones:** the FIRE button is untested.
- **Fort tower jump:** whether a running jump from the Fort pad lands on the
  tower deck. The playtester's input was too slow to cross.
- **Feel:** how the blaster feels, and whether 90 s rounds are the right length.
- **Sounds:** they load, but nobody has listened to them.

## 2026-12-14: Coins spin and bob; server checks reach (not committed yet)

What changed: Each player's client now spins every coin half a turn per second
and bobs it half a stud up and down; the server never moves the coins. The
server stores each coin's resting position as an attribute, and the client
animates around it. The first version cached that position in a weak table
keyed by the coin; Roblox dropped those keys, so the coins slowly sank (found by
the playtest; rule added to AGENTS.md). The review then found that a touch is
reported by the player's own client, so the server now only credits a coin when
the character is within 8 studs of it.

How to see it:
1. With Rojo connected, press F5. The six coins spin and bob.
2. Walk into one: the counter goes to 1 and the coin disappears for 5 seconds.

Verified: `lune run check` (8 tests). Three playtests via `studio-playtester`:
coin height stayed between 2.50 and 3.50 for 30 s with no drift; a pickup gives
exactly 1 coin, hides the coin, and the label reads "Coins: 1"; no script
errors (only an unrelated asset-load message from the Baseplate place).
Not verified: that a touch from beyond 8 studs is refused (unit-tested only);
how the spin feels; two clients (each player sees coins at a different height,
worth one look with Test > Clients and Servers).

## 2026-12-14: Repo scaffold and starter coin demo (branch `main`)

What changed: Set up the project so agents edit Luau files on disk and Rojo
syncs them into Studio. Added the checks every change must pass, the agent
rules, three subagents, CI, and a small coin demo: a ring of six gold coins
around the spawn point; touching one adds a coin to your leaderstats and to a
counter at the top of the screen, and the coin comes back after 5 seconds.

How to see it:
1. Run `rojo serve` in this repo; in Studio open your DEV place and click
   Connect in the Rojo panel.
2. Press F5. Six gold coins float around the spawn point.
3. Walk into one: the top-centre label and the player list both go to 1.

Verified: `lune run check` passes (format, lint, strict types, 3 Lune tests),
and `rojo build` produces a place. In a fresh Claude Code session, a planted
`wait(1)` produced post-edit hook feedback that reached the agent. All three
subagents load.
Not verified: never run in Studio yet (Studio was installed but not yet signed
in to); the Studio MCP tool names come from Roblox's docs and have not been
called yet; multiplayer not tested.
