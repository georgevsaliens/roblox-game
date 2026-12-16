# Decisions

Settled choices and why. Reopen one only with a new reason, and record the
change here. Background research: `docs/research/`.

## 2026-12-14: Rojo (partially managed), not Studio Script Sync

Git is the only place two people and several agents can merge work, so code
must have Git as its source of truth. Rojo makes disk authoritative, has a
project file agents can read, and can build a place headlessly for CI. Script
Sync makes the place authoritative, and merging a branch does not update anyone
else's place. "Partially managed" means Rojo owns only `src/` folders
(`$ignoreUnknownInstances` everywhere else), and the map lives in the place.
Revisit when Roblox ships place branching (planned for early 2027).

## 2026-12-14: Each person syncs into their own place

Two people syncing scripts into one Team Create session overwrite each other.
Each person runs Rojo against a personal copy of the DEV place. Building the
world together happens in Team Create in the shared DEV place.

## 2026-12-14: Strict Luau with the new type solver

Strict types turn an invented API into an immediate error the agent fixes on
its own. luau-lsp 1.71 checks with the new solver; Studio uses the old one for
strict scripts unless the place sets Workspace > `UseNewLuauTypeSolver` =
Enabled. Every place we use must have that set, so the terminal and Studio
report the same errors.

## 2026-12-14: No framework; services and controllers with Init/Start

Knit is archived. Plain ModuleScripts listed explicitly in `main.server.luau`
and `main.client.luau` keep every dependency visible to the type checker and
to agents.

## 2026-12-14: Four test layers

1. Post-edit hook: selene and luau-lsp on each edited file.
2. `lune run check`: format, lint, types, and Lune tests of pure logic.
3. (Later) engine-level tests, only when needed.
4. A playtest through Studio MCP by `studio-playtester`, then a human F5,
   and two clients for anything multiplayer. No agent tool tests multiplayer yet.

## 2026-12-14: One agent drives Studio

Studio holds one place per window, and Rojo serves one folder. Parallel agents
work in Git worktrees on Studio-free parts and verify with `lune run check`;
only `studio-playtester` starts or stops play.

## 2026-12-14: Studio MCP configured in the repo

`.mcp.json` registers Roblox's built-in Studio MCP server as `Roblox_Studio`
with the macOS path, so every Mac clone gets it. A Windows user overrides it
locally under the same name (see README). `.claude/settings.json` denies
`multi_edit` (Studio's script editor tool) so agents can only edit scripts as
files.

## 2026-12-14: Project memory and tasks live in the repo

Anything another person or a future session needs goes in `docs/` or
`AGENTS.md`, not in chat or a personal agent memory. Tasks live in
`docs/backlog.md` rather than GitHub Issues, so they travel with the code and
any agent can read them offline.

## 2026-12-16: Testers play a published build; they do not get the repo

People who only playtest and give ideas (for now, George's cousin) get Play
access to the private published DEV place, not access to the GitHub repo. They
need only a Roblox account and the Roblox app; the code stays private and
nothing on their machine needs setting up. Play access needs no Roblox
friendship (only Edit does; Roblox's Collaboration docs, checked 2026-12-16).
Someone who starts building gets the repo and the full README setup instead.
Steps: README, "Sharing the game with testers".

## 2026-12-16: The Bullseye Bay map is generated in code

This changes the 2026-12-14 Rojo decision's "the map lives in the place" for
this game. `MapService` builds the terrain, lighting and every area from
`src/server/maps/` when the server starts, so the map is in Git: agents can read
and change it, branches can be merged, and any empty Baseplate becomes the full
game once Rojo syncs. The cost: the map is edited as code, not with Studio's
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

## 2026-12-16: selene knows Luau's newer `math` functions

selene 0.33's Roblox standard library lacks `math.isfinite` (and `isnan`,
`isinf`), which AGENTS.md requires for checking remote arguments.
`luau_extra.yml` declares them and `selene.toml` uses
`std = "roblox+luau_extra"`. Remove it once selene's own list has them.

## Deferred until needed

- Wally (packages): add with the first dependency, likely ProfileStore.
- Blink or Zap (typed networking): consider once there are many remotes.
- UI library (Vide or react-lua): consider once UI outgrows a few labels.
