---
description: Sources for Ravenhold’s saved surfaces and props, and how runtime character meshes fit the editable memory budget
type: decision
---

The map is still built in code (see world-built-in-code.md), but two kinds of
content live only in the saved place, because they are uploaded assets:

- **Surfaces:** `MaterialService.RavenholdMaterials` holds 17 generated PBR
  MaterialVariants named `RH_*` (the names in `src/server/world/Surfaces.luau`),
  each with three alternates (`RH_AshlarStone1` to `3`, and so on). Tiling is set
  per surface: armour 1.5–3 studs, wood and roofs 6, stone and ground 8–10.
  Most surfaces use the plain name. Wall masonry selects its alternate in code.
  Round 3 dropped six of them from `Surfaces.luau` (RH_AshlarStone,
  RH_Flagstone, RH_OakBeam, RH_SlateRoof, RH_Dirt, and RH_Thatch is on notice):
  side by side in Play they read as cartoon textures, and Roblox's own
  Cobblestone, Slate, Wood, RoofShingles and Ground looked real. Wall stone uses
  `RH_RubbleStone3` with a runtime tile of 3.75 studs. In the gate and
  keep views this produced finer, less contrasty courses beside a knight.
  Fall back to `RH_RubbleStone` or bare Cobblestone. The bridge deck
  and courtyard paths use bare Cobblestone because `RH_Cobbles` looked wet
  in full daylight. Keep upright cylinder textures
  off the gatehouse front because they turn the courses vertical. Flat facing
  panels carry the courses horizontally around the towers and turrets as well. The unused variants stay in the place, harmless.
  For world objects and weapons, `steel` in Surfaces uses Roblox's own Metal with no
  variant, because every generated `RH_Steel` alternate rendered near-black on
  armour and blades, at any part colour and with or without its metalness map.
- **Models:** `ServerStorage.RavenholdAssets`, read by `src/server/world/Assets.luau`.
  A Folder holds variants of one model, and `Assets.place` picks one at random.
  Every template's pivot is upright at its bottom centre, and scripts, sounds and
  invisible parts are stripped.

Studio's `generate_mesh` makes stylised, cartoon-like models, so trees, bushes,
rocks and market props come from free Creator Store packs. Generated meshes are
used only where the pack search found nothing realistic:

| Name | Source |
|---|---|
| PineTree (4) | Ponderosa Pine Trees Pack, asset 89823509493818 (Letaij) |
| OakTree (6) | (PBR) Realistic Oak Trees Pack, asset 98950444096614 (Letaij) |
| Bush | Realistic Nature PBR Plant Bush, asset 106219688090496 |
| Boulder (3), RockSmall (2) | Realistic Rock Pack, asset 9262569938 (Necta Developments) |
| Barrel, Crate (2), MarketStall (3) | Medieval Market Pack, asset 12499666054 (Infinite Vision) |
| Campfire | PBX High Quality Camp Fire, asset 128640448276543 (GameHounds Interactive), with its fire, light and sound removed so world code adds its own |
| SackPile, WeaponRack, HayBale, HandCart, Well, Anvil | Generated with `generate_mesh`; only the camps and field still use them (the courtyard builds these from parts since round 3) |

The saved Barrel reads as a stack of black tyres at camp distances, so the
camps build their barrels from parts (`OutsideCampKit`); the courtyard still
uses the model, where it looks right up close.

There is no Tent: the generated one was a spotless white round pavilion that
looked cartoonish in screenshots, so the camps use their part-built weathered
ridge tents. There is no Catapult: neither the generator nor the store had a realistic one,
so world code builds its own from parts.

If the place loses these (a new place, or a reset), the world still builds:
the main forest and props have part-built fallbacks. Optional undergrowth
and hillside stands are omitted. An unknown `MaterialVariant` name renders
as the plain base material.

## Character meshes

`Raiment`, `Portrait` and `Accoutrements` generate indexed, vertex-coloured
geometry with up to two joint influences per vertex. The rest pose faces
negative Z, with the soles 3.12 studs below the origin. `Fitting` uses each
rig’s height, attachments and actual limb frames. Keep custom parts out of
the server rig so they cannot change physics, paths or combat queries.

Keep **Allow Mesh / Image APIs** enabled in Experience Settings → Security.
Each client builds a pattern once per look and clones it for subsequent
characters. Even retaining fixed-size EditableMeshes exhausted the Studio
client budget in a mixed lineup. `Costume` builds one surface at a time,
calls `CreateDataModelContentAsync` and releases the EditableMesh before
creating the MeshPart. The content lasts for the session. There is no
asset upload. Each copy has independent Bones. Hide the original rig
locally only after all layers bind. Incomplete rigs and unavailable mesh
APIs keep the equipped R15 fallback.

The torso and head share the cowl. Its lining winds inwards to hide the
background through open hoods. The lash line has a second influence named
`Lids` bound to the head. The cloak corners use `LeftDrape` and `RightDrape`
bound to the chest. Apply the velocity-dependent rotation around the
shoulders in torso space, before transforming to the mesh frame. Keep real
hand grips for everyone except the unarmed princess.

### Finishes

The fitted meshes use vertex dyes. Adding a SurfaceAppearance colour map
in the Studio test turned the entire helmet and all trim white. The saved
steel colour maps made them almost black. Keep the original Ravenhold
normal, roughness and metalness textures in
`src/client/characters/Finishes.model.json` without a colour map. The Rojo
model carries the properties because Studio assistant code can write
`ColorMap` during a test but ordinary LocalScripts lack that capability.
`Costume` clones the variants into MaterialService once on the client.

- `RH_Plate` uses the maps from `RH_Steel` at 0.68 studs per tile.
- `RH_Twill` uses `RH_Wool` at 0.31 studs per tile on clothes and hair.
  At the original scale the fibres obscured the raven.
- `RH_Matte` uses the same roughness and metalness without the weave
  normal map for faces and small details.
- `Surfaces` scales the saved `RH_Chainmail` to 0.62 studs per tile.

Give the client a few seconds for the texture detail to appear before
comparing the gate close-ups. Studio reported missing representations for
TexturePack IDs 82317944658975 and 90292428105349 during the December 21
tests. These are distinct from the individual image IDs in the model.
The final close-ups showed the wear and weave. Recheck on a cold start.
