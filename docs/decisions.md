# Decisions: the workshop

Settled choices that hold for every game, and why. Reopen one only with a new
reason, and record the change here. Choices about a single game are in
`games/<name>/docs/decisions.md`. Background research: `docs/research/`.

## 2026-12-14: Rojo (partially managed), not Studio Script Sync

Git is the only place two people and several agents can merge work, so code
must have Git as its source of truth. Rojo makes disk authoritative, has a
project file agents can read, and can build a place headlessly for CI. Script
Sync makes the place authoritative, and merging a branch does not update anyone
else's place. "Partially managed" means Rojo owns only a game's `src/` folders
(`$ignoreUnknownInstances` everywhere else), and the map lives in the place
unless the game's own decisions say it is generated in code.
Revisit when Roblox ships place branching (planned for early 2027).

## 2026-12-14: Each person syncs into their own place

Two people syncing scripts into one Team Create session overwrite each other.
Each person runs Rojo against a personal copy of the game's place, whose ID they
add to that game's `servePlaceIds`. Building the world together happens in Team
Create in the game's shared place.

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

Studio holds one place per window, and `rojo serve` syncs one game. Parallel agents
work in Git worktrees on Studio-free parts and verify with `lune run check`;
only `studio-playtester` starts or stops play.

## 2026-12-14: Studio MCP configured in the repo

`.mcp.json` registers Roblox's built-in Studio MCP server as `Roblox_Studio`
with the macOS path, so every Mac clone gets it. A Windows user overrides it
locally under the same name (see CONTRIBUTING.md). `.claude/settings.json` denies
`multi_edit` (Studio's script editor tool) so agents can only edit scripts as
files.

## 2026-12-14: Project memory and tasks live in the repo

Anything another person or a future session needs goes in a tracked `docs/`
folder or `AGENTS.md`, not in chat or a personal agent memory. Tasks live in
`backlog.md` files rather than GitHub Issues, so they travel with the code and
any agent can read them offline.

## 2026-12-16: Testers play a published build; they do not get the repo

People who only playtest and give ideas are added as early testers of a game's
private published place; they do not get the GitHub repo.
They need only an age-checked Roblox account and the Roblox app; the code stays
private and nothing on their machine needs setting up. Plain Play access does not
work until the game has a content rating (Roblox's early-testers announcement, read
2026-12-17).
Someone who starts building gets the repo and the setup in `CONTRIBUTING.md`
instead (George's cousin, from 2026-12-17).
Steps: `CONTRIBUTING.md`, "Sharing a game with testers".

## 2026-12-16: selene knows Luau's newer `math` functions

selene 0.33's Roblox standard library lacks `math.isfinite` (and `isnan`,
`isinf`), which AGENTS.md requires for checking remote arguments.
`luau_extra.yml` declares them and `selene.toml` uses
`std = "roblox+luau_extra"`. Remove it once selene's own list has them.

## 2026-12-16: One repo holds every game

George started this project to try out many Roblox games in one place, so every
game lives here, in its own folder under `games/`. Do not propose a separate repo
for a new game. (Until this date the repo held only Bullseye Bay, at its root.)

- A game is self-contained: its own `src/`, `tests/`, `docs/` and Rojo project
  file. The tools, checks, agents and rules at the root serve all of them.
- On Roblox each game is its own published experience. Its project file lists the
  only place IDs Rojo may sync it into, so one game cannot overwrite another's
  place. `lune run new-game` needs a place ID for that reason.
- The list of games is the `games/` folder itself. No document repeats it, so
  none can go out of date.
- Games do not share code. Wait until a second game really needs something the
  first one has, then decide here where the shared copy lives.

The costs: a branch covers the whole repo, so two chats working at once need a
worktree each, and anyone given the repo sees every game.

## 2026-12-17: Work reaches `main` through pull requests on GitHub

Two people now work in one repo on separate machines. Merging on GitHub keeps a
single `main` that both pull, and CI runs `lune run check` on every pull request,
so a failing check shows before anything lands. (GitHub Free cannot make a private
repo's checks block a merge; merge only when the check is green.) (Until now branches were merged locally and nothing was pushed.) Tasks
still live in `backlog.md` files, not GitHub Issues (2026-12-14). Steps:
`CONTRIBUTING.md`, "Working together".

## Deferred until needed

- Wally (packages): add with the first dependency, likely ProfileStore.
- Blink or Zap (typed networking): consider once there are many remotes.
- UI library (Vide or react-lua): consider once UI outgrows a few labels.
