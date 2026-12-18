---
description: Bullseye Bay's maps are generated in code by MapService, not built in the place: the exception to the root Rojo decision
type: decision
---

`MapService` builds the terrain, lighting and every area from `src/server/maps/`
when the server starts (2026-12-16). So the map is in Git: agents can read and
change it, branches merge, and any empty Baseplate becomes the full game once its
place ID is in `servePlaceIds` and Rojo syncs. The cost: the map is edited as
code, not with Studio's drag tools, and is visible only during play. Hand-built
models can still be added to the place later; generated parts go in
`Workspace.Map`.
