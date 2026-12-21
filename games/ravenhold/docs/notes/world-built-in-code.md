description: Ravenhold's map is built by WorldService at server start, not saved in the place; it deletes the place's Baseplate and SpawnLocations.
type: decision

# The world is built in code

Ravenhold is the exception the repo note `git-and-rojo.md` allows: the whole map
(terrain, castle, courtyard, bridge, field, forest, war camps) is built by
`WorldService` at server start from `config/MapLayout`, with scenery placement
checked by `logic/WorldPlan`. Nothing of the map is saved in the place.

- **Why.** The height map and gameplay rules share the same layout for
  roads, pads, posts and the breach route. Building them together keeps
  them in step and reviewable as text.
- **Startup.** Leave the template floor in place until `Ground.build()`
  finishes. A player can join during the yielding terrain build and fall
  through the world if the baseplate is removed first. WorldService then
  removes the template baseplate and spawns and adds one invisible spawn
  at `MapLayout.PLAYER_SPAWN`.
- **Seeing it:** the map exists only in a playtest, so screenshots and
  thumbnails must be taken in Play (Client view), not in Edit.
- **Courtyard clutter:** each cluster added in round 2 stands inside its own
  ground box listed in `src/server/world/CourtyardPlan.luau`, checked by hand
  against `WorldPlan.COURTYARD_KEEP_CLEAR` and the buildings. Add new clutter
  as a new box there, clear of the others.
- **Courtyard floor:** `CourtyardGround.luau` lays one packed-earth floor over
  the whole bailey (hiding the terrain) with worn cobbles, broken setts,
  matte drains and shallow puddles. These layers are pass-through. The barracks and bakehouse are
  `CourtyardKit.house`s on the old footprints; the training-yard fences are two
  more `CourtyardPlan` boxes.
- **Colliding sheds:** the six lean-tos in `CourtyardSheds.luau` collide and
  were also checked by hand, with tight margins: the Store is 1 stud from the
  west ladder drop strip, the Woodshed 2.1 studs from the sally port's
  keep-clear area, the GuardShelter 4 studs from the breach corridor. Moving a
  path, ladder or the sally port means re-checking them.
- **War camps:** every camp piece is plain numbers in
  `src/server/world/OutsideCampLayout.luau`, in a camp-local frame (origin on
  the spawn point, the road leaving down -Z); the east camp is the west one
  mirrored. Since round 3 a camp is rings round the spawn circle: two companies
  of tents facing across curved lanes, the commander's pavilion, kitchen and
  smithy at the back, the siege yard and horse lines by the way in, inside a
  closed stockade. `OutsideCamp` checks each piece's footprint against WorldPlan
  (clear of the spawn circle, inside the camp, off every road) and skips one
  that fails with a warning. Only tent canvas collides (the pavilion is the marquee in code).
  The camps draw from their own random stream, so changing them does not move
  the forest.
- **Farmland:** `OutsideKit.farmland` is the one test for the farmland band
  between the river and the hills. Forest trees and rocks are kept out of it
  (apart from a few hedgerow oaks placed by `OutsideField`), so the fields,
  walls and hedges read as open country. Change the band there, not in the tree
  or field code. The extra hillside stands use a separate seed and no
  colliders. Keep them off steep rock faces. Large boulders placed halfway
  up a cliff looked like floating shelves from the bridge.

- **Exploration routes.** Keep the siege corridors flat. Valley.height shapes
  the abbey hill, mill bank and waterfall outside the combat roads. Valley.reserved
  keeps the main tree and rock scatter away from the walks. Test the trail,
  footbridge and boardwalk with a radius-two, no-jump path. For the two keep
  stairs use actual knight movement too. Studio found no generic no-jump path
  for those stairs even though the knight walked up both.
