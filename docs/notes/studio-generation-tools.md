---
description: Studio MCP's generate_material and generate_mesh: run them in Edit, not during a playtest; generated variants come four at a time at 10 studs per tile
type: gotcha
---

- `generate_material` during a playtest writes into the focused DataModel (the
  Client), under `MaterialService.AssistantMaterials["Material: <id>"]`, and the
  variants vanish when play stops. Run it in Edit. If it already ran in play,
  read each variant's `ColorMap`, `NormalMap`, `RoughnessMap` and `MetalnessMap`
  in the Client and recreate the MaterialVariants in Edit with `execute_luau`:
  the maps are uploaded assets, so the IDs keep working.
- Each call makes four variants: `<id>` and `<id>1` to `<id>3`. Code uses
  `<id>`; keep the others to swap in if `<id>` looks worse.
- Generated variants come at `StudsPerTile = 10`, which suits castle walls but
  makes chainmail rings the size of a hand. Set it per surface: about 1.5–3
  for armour and cloth, 6 for wood and roofs, 8–10 for stone and ground.
- `generate_mesh` fails during a playtest with "Model generation should only be
  called from the server". Run it in Edit.
