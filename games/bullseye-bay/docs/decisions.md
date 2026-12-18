# Decisions: Bullseye Bay

Settled choices about this game and why. Reopen one only with a new reason, and
record the change here. Choices that hold for every game are in the repo's root
`docs/decisions.md`.

## 2026-12-16: The Bullseye Bay map is generated in code

This is the exception to the root Rojo decision (2026-12-14), where the map
lives in the place. `MapService` builds the terrain, lighting and every area from
`src/server/maps/` when the server starts, so the map is in Git: agents can read
and change it, branches can be merged, and any empty Baseplate becomes the full
game once its place ID is in `servePlaceIds` and Rojo syncs. The cost: the map is edited as code, not with Studio's
drag tools, and is only visible during play. Hand-built models can still be
added to the place later; generated parts go in `Workspace.Map`.

## 2026-12-16: A new map every round, one map in the world at a time

Players asked for the scenery to change after each round. Maps rotate in a fixed
order (`MAPS` in `MapService`), and each map is a folder `src/server/maps/<Name>/`
whose `Map.luau` returns a `Build.MapDef`: its lighting, plus a build function that
makes its terrain and parts and returns target spots and spawn points. Between
rounds the old map is destroyed and terrain cleared, the next one is built in the
same place, and everyone respawns on it. We rebuild rather than keep every map
built side by side far apart, so phones only ever hold one map's parts
(about 6,000). The cost: a short server hitch while a map builds during the
intermission. Every map's ground is flat terrain at y 0 (`Build.flatGround`),
and players stay inside x, z ±200.

## 2026-12-16: Three-round matches; points add up

George asked for the game to stop after three rounds and rank everyone by their
total. A match is `Round.ROUNDS_PER_MATCH` (3) rounds, one per map in `MAPS`
order, so every match plays all three maps. leaderstats "Score" is the match
total (the per-round "Best" stat is gone). After the final standings the server
starts a new match by itself rather than stopping, so a server never sits idle
and a player who joins late gets a fresh match within minutes.

## 2026-12-16: Each target counts once per round, per player

So that players explore the whole map instead of camping the nearest targets,
each player can score each target once a round. A target you hit stays down on
your screen only; other players still see it and can hit it. The server keeps
the record (`logic/RoundHits`) and rejects repeats; targets no longer respawn
during a round.
