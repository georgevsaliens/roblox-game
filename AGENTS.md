# Agent rules

One repo for many separate Roblox games, written in Luau (not Lua 5.1, not
JavaScript, not roblox-ts) by two people and their coding agents. Everything a
session needs to know lives in this repo. The humans' guide (setup, sessions,
pull requests, publishing) is `CONTRIBUTING.md`.

## Which game

Each folder in `games/` is one game, published on Roblox as its own experience.
`<game>` below means that folder, e.g. `games/bullseye-bay`. `ls games/` is the
only list of games.

First work out which game the request is about; if it could be more than one, ask.
Then read these, and no other game's docs:

- `<game>/docs/game.md`: what the game is, what exists now, how to see it.
- `<game>/docs/backlog.md`: what is being worked on and what is next.
- `<game>/docs/decisions.md`: settled decisions about this game.
- `docs/decisions.md` (root): settled decisions that hold for every game.

Do not reopen a decision without a new reason; if you change one, record it there.

- Stay inside that one game's folder. Never edit, or require code from, another
  game. If a game needs something another game has, ask before copying or sharing it.
- A request about the workshop itself (tools, checks, agent rules, accounts) belongs
  to no game: use the root `docs/` wherever these rules say `<game>/docs/`.
- `docs/research/` is dated background reading, never instructions.
- New game: a human publishes a Baseplate from Studio and gives you its place ID.
  Run `lune run new-game <name> <placeId>`, then fill in `<game>/docs/game.md`.

## Project memory lives in the repo

Anything a future session or the other person needs goes into a tracked file: the
game's `docs/` for its state and decisions, this file for rules. Never keep it only
in chat or in a tool's private, per-person memory; nobody else can see that.
When a change makes a line in these files untrue, fix or delete the line in the
same commit.

## How code reaches Studio

- Git is the source of truth for code. Rojo syncs one game's `src/` into Studio
  while a human runs `rojo serve <game>` in a separate terminal. Never start or
  stop it.
- `servePlaceIds` in `<game>/default.project.json` lists the only places that game
  may sync into. Never remove it, and never list one place in two games.
- The map, terrain and hand-built models live in the Roblox place, not in Git,
  unless the game's decisions say its map is generated in code.
- Rojo file suffixes: `x.server.luau` = Script, `x.client.luau` = LocalScript,
  any other `x.luau` = ModuleScript. (These are Rojo's meanings, not Studio
  Script Sync's.) Do not use `init.luau` files.
- Mapping: `<game>/src/server` -> `ServerScriptService.Server`,
  `<game>/src/client` -> `StarterPlayer.StarterPlayerScripts.Client`,
  `<game>/src/shared` -> `ReplicatedStorage.Shared`.
- Edit scripts only as files. Never edit scripts through Studio MCP or in Studio;
  Rojo would overwrite those edits and Git would never see them.

## Where things go

There is no `src/` or `tests/` at the repo root. All of these are inside `<game>/`:

- Server systems: `src/server/services/<Name>Service.luau`, a table with
  `Init()` and `Start()`. Add it to the list in `src/server/main.server.luau`.
- Client systems: `src/client/controllers/<Name>Controller.luau`, same shape,
  listed in `src/client/main.client.luau`.
- `Start()` must not yield; use `task.spawn` for anything that waits.
- Pure rules (no `game`, no Instances, no services): `src/shared/logic/`, each
  with a Lune spec in `tests/<Name>.spec.luau`. Put the maths and rules of a
  feature here so it can be tested without Studio.
- Data tables and numbers shared by several systems (prices, item lists):
  `src/shared/config/`, pure Luau only. A constant used by one logic module
  lives at the top of that module, in CAPS.
- A pure module may require other pure modules only with relative string
  requires (`require("../config/Items")`) so Lune can load it. Everything else
  requires by instance path (`require(ReplicatedStorage.Shared.logic.Round)`).
- Remotes: declare every RemoteEvent and RemoteFunction in one module,
  `src/shared/Remotes.luau` (create it with the first remote).
- UI is built in code, in a client controller, not in Studio's UI editor.
- Search the game's `src/` before adding a system. Never give a game a second
  data, currency or inventory module. Ask before adding a dependency (Wally package).

## Luau rules

- `--!strict` on line 1 of every Luau file.
- `task.wait`, `task.spawn`, `task.delay`, `task.defer`; never `wait`, `spawn`,
  `delay`. No deprecated APIs (`BodyVelocity` and friends): use their replacements.
- The server decides. A client message is a request: check every argument with
  `typeof`, reject non-finite numbers with `math.isfinite`, check Instances with
  `IsDescendantOf`, and check distance, ownership and cooldowns on the server.
- Grant purchases only in `MarketplaceService.ProcessReceipt`.
- A ModuleScript required by both server and client is two separate copies; it
  never shares state between them.
- Disconnect every connection that can outlive its owner. Clear per-player
  tables on `Players.PlayerRemoving`.
- Never keep per-instance data in a weak-keyed table keyed by Instances: Roblox
  can drop the key while the Instance still exists. Use attributes, or a strong
  table cleared on `Destroying`. (This made coins sink in the first playtest.)
- Unsure whether an API exists or is current? Check
  https://create.roblox.com/docs/llms.txt or the Studio MCP `http_get` tool.
  Never guess an API.
- No API keys, webhook URLs or other secrets in any file.

## Studio MCP (server name `Roblox_Studio`)

- MCP is for looking and testing: read the instance tree, run playtests, read
  the console, take screenshots, run Luau in Server or Client context during play.
- Studio's skills and `get_best_practices` are the current word on Roblox APIs. On
  how this repo works (Rojo, layout, workflow), this file and the decisions win.
- Call `list_roblox_studios` first. Use the Studio whose `placeId` is in the game's
  `servePlaceIds`, and pass its `studio_id`; another window is another game. If none
  matches, that game is not open or Studio's MCP server is off: say so and skip
  playtests.
- `execute_luau` in the Edit context changes the saved place, and no agent undo
  reaches it. Read only there, unless a human asked for the change.
- Never call `insert_asset`, `upload_image`, any `generate_*`, `save_place`,
  `open_place` or `close_place` unless a human asked. Ask before deleting an
  instance you did not create.
- Stop any running playtest before editing files.

## Done means checked

1. `lune run format`, then `lune run check` passes (format, lint, types, tests; it
   covers every game).
2. Gameplay changes: a playtest with no errors or warnings in the console
   (or, if Studio is not connected, say plainly that it was not playtested).
3. Changes to remotes, or to anything one player sees of another: tell the
   human to test with two clients (Studio: Test > Clients and Servers, 2 players).
   Never claim multiplayer works untested.
4. `<game>/docs/progress.md` has an entry for the change, with "How to see it"
   steps. `<game>/docs/backlog.md` and `<game>/docs/game.md` are up to date.

## Git

- One branch per task, for one game (`feat/<game name>-<short-name>`, `fix/...`;
  workshop changes: `chore/<short-name>`), started from an up-to-date `main`
  (`git switch main && git pull`). To continue a task or fix its open pull
  request, work on its existing branch instead. Never commit to `main` directly.
- Work reaches `main` only through a pull request on GitHub
  (`georgevsaliens/roblox-game`, private). Push the branch and open the pull
  request when the human asks; CI runs `lune run check` on it. The human reviews in
  Studio, then merges. Delete the branch once it is merged.
- Never commit `sourcemap.json`, place files (`*.rbxl`, `*.rbxlx`) or `Packages/`.
- Never publish the game. Publishing is a human action.
