---
description: Why code syncs into Studio with Rojo from Git, and why Rojo owns only each game's src/ while the map stays in the place
type: decision
---

Git is the only place several people and agents can merge work, so code has Git
as its source of truth. Rojo makes the disk authoritative, has a project file
agents can read, and builds a place headlessly for CI. Studio's Script Sync makes
the place authoritative instead, and merging a branch would not update anyone
else's place.

Rojo is "partially managed": it owns only a game's `src/` folders
(`$ignoreUnknownInstances` everywhere else). The map lives in the place unless the
game's notes say it is generated in code. Revisit if Roblox ships place branching
(announced in 2026 for early 2027).
