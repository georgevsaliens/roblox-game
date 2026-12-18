---
description: Why every game lives in this one repo under games/, each self-contained and sharing no code; do not propose a separate repo per game
type: decision
---

George started this project (2026-12-14) to try out many Roblox games in one
place; it has held every game since 2026-12-16. Each game has its own `src/`, `tests/`, `docs/` and Rojo project
file; the tools, checks and rules at the root serve all of them. On Roblox each
game is its own experience, and `servePlaceIds` stops one game syncing into
another's place, which is why `lune run new-game` needs a place ID. The `games/`
folder is the only list of games.

Games share no code. Wait until a second game really needs something the first one
has, then decide where the shared copy lives. Cost: a branch covers the whole
repo, and anyone with the repo sees every game.
