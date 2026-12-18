description: Ravenhold's map is built by WorldService at server start, not saved in the place; it deletes the place's Baseplate and SpawnLocations.
type: decision

# The world is built in code

Ravenhold is the exception the repo note `git-and-rojo.md` allows: the whole map
(terrain, castle, courtyard, bridge, field, forest, war camps) is built by
`WorldService` at server start from `config/MapLayout`, with scenery placement
checked by `logic/WorldPlan`. Nothing of the map is saved in the place.

- **Why:** the map is large and generated (about 12,800 parts in 3.6 s, plus
  the terrain height map that `Ground.luau` writes), and the
  gameplay rules (roads, pads, posts, the breach route) read the same layout
  table, so building both from one table keeps them in step and reviewable as
  text.
- **What it removes:** at start it deletes the place's `Baseplate` and every
  `SpawnLocation`, then adds one invisible spawn at `MapLayout.PLAYER_SPAWN`.
  Anything placed by hand in Studio is not part of the game.
- **Seeing it:** the map exists only in a playtest, so screenshots and
  thumbnails must be taken in Play (Client view), not in Edit.
- **Courtyard clutter:** each cluster added in round 2 stands inside its own
  ground box listed in `src/server/world/CourtyardPlan.luau`, checked by hand
  against `WorldPlan.COURTYARD_KEEP_CLEAR` and the buildings. Add new clutter
  as a new box there, clear of the others.
