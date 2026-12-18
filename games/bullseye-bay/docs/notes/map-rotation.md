---
description: A new map every round, one map in the world at a time: how maps are defined (Map.luau returns a Build.MapDef) and their limits
type: decision
---

Players asked for the scenery to change after each round (2026-12-16). Maps rotate
in a fixed order (`MAPS` in `MapService`). Each map is a folder
`src/server/maps/<Name>/` whose `Map.luau` returns a `Build.MapDef`: its lighting,
plus a build function that makes its terrain and parts and returns target spots
and spawn points.

Between rounds the old map is destroyed and the terrain cleared, the next map is
built in the same place, and everyone respawns on it. Rebuilding, rather than
keeping every map built far apart, means phones only ever hold one map's parts
(about 6,000). Costs: a short server hitch while a map builds during the
intermission, and the map-name banner cannot show if the same map loads twice in
a row (it never does with three maps). If a map's code errors, the server falls
back to the first map. Every map's ground is flat terrain at y 0
(`Build.flatGround`), and players stay inside x, z ±200.
