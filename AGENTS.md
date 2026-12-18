# Agent rules

This repo holds several separate Roblox games, written in strict Luau (not Lua
5.1, JavaScript or roblox-ts) by a few people and their coding agents. This file
holds instructions only. What past sessions learned and decided is in notes (see
Memory). People start with `CONTRIBUTING.md`.

## Which game

Each folder in `games/` is one game and one Roblox experience; `<game>` below means
that folder. Work out which game a request is about, and ask if it could be more
than one. Stay inside that folder: never edit or require another game's code, and
ask before copying anything between games. A request about the tools, checks or
these rules belongs to no game: use the root `docs/` wherever this says
`<game>/docs/`.

## Memory

- `<game>/docs/game.md`: what the game is now and how to see it. Read it first.
- `<game>/docs/backlog.md`: what is in progress and what is next.
- Notes, one topic per file: `docs/notes/` for the whole repo, `<game>/docs/notes/`
  for one game. Each starts with a `description:` line and a `type:` (`decision` or
  `gotcha`). List them with `grep -r "^description:" docs/notes <game>/docs/notes`
  and read only the ones that bear on your task.
- A `decision` is settled. Reopen one only for a new reason, and then update its note.
- Before you finish, write down what a later session would otherwise have to
  rediscover: a decision and why, or a gotcha and its fix. Update or delete any
  note your change made untrue; keep one note per topic.
- Nothing worth keeping lives only in chat or in your tool's private memory.
- `docs/research/` is dated background reading, not instructions.

## Workflow

1. Read `game.md`, `backlog.md`, the relevant notes and the code you will touch.
2. Ask one short question only if the answer changes what you build; otherwise
   pick the conventional option and say which.
3. Plan in a few lines. Branch from an up-to-date `main` (`git switch main && git
   pull`) as `feat/<game>-<topic>`, `fix/<game>-<topic>` or `chore/<topic>`; to
   continue a task, use its branch. Move its backlog item to In progress.
4. Build the pure rules first (`src/shared/logic/` with a spec), then the wiring.
5. Run `lune run format`, then `lune run check`, until it passes.
6. Playtest every gameplay change in Studio with a concrete scenario: what to do
   and what must be true afterwards. If the game is not open, say it was not
   playtested.
7. Update `game.md` (if the game changed), `backlog.md` and notes. Commit.
8. Report, and reuse the report as the pull request description when asked to
   push and open one: what changed, in prose, by system; how to see it in Studio,
   step by step; what was verified and what was not; and what only a human can
   test (feel, phones, and two clients for remotes or anything one player sees of
   another).

In Claude Code: `studio-playtester` runs step 6 (no other agent starts or stops
play) and `luau-reviewer` reviews the branch before step 7; fix what it finds. Use
`builder` subagents only for parts that own disjoint files. The main session keeps
`main.server.luau`, `main.client.luau`, `Remotes.luau` and `config/`, merges each
builder's branch, and removes its worktree. The post-edit hook reports lint and
type errors in each file you edit; fix them before moving on.

## Code layout (inside `<game>/`)

- `default.project.json` maps `src/` into the place. Its `servePlaceIds` lists the
  only places the game may sync into: never remove it or list one place in two games.
- Server systems: `src/server/services/<Name>Service.luau`, a table with `Init()`
  and `Start()`, listed in `src/server/main.server.luau`. Client systems:
  `src/client/controllers/<Name>Controller.luau`, listed in
  `src/client/main.client.luau`. `Start()` must not yield.
- Pure rules (no `game`, Instances or services): `src/shared/logic/<Name>.luau`,
  with a Lune spec in `tests/<Name>.spec.luau`. They require each other only by
  relative path (`require("../config/Items")`); other code requires by instance
  path.
- Data shared by several systems: `src/shared/config/`. A constant used by one
  module goes at its top, in CAPS.
- All remotes are declared in `src/shared/Remotes.luau`. UI is built in code, in a
  client controller.
- `.server.luau` is a Script, `.client.luau` a LocalScript, any other `.luau` a
  ModuleScript. No `init.luau`.
- Search `src/` before adding a system; never add a second data, currency or
  inventory module. Ask before adding a dependency.

## Luau rules

- `--!strict` on line 1. Use `task.wait`, `task.spawn`, `task.delay`,
  `task.defer`, never `wait`, `spawn`, `delay`. No deprecated APIs.
- Never guess an API: check Roblox's documentation.
- The server decides. A client message is a request: check each argument with
  `typeof`, reject non-finite numbers with `math.isfinite`, check Instances with
  `IsDescendantOf`, and check distance, ownership and cooldowns on the server.
- Grant purchases only in `MarketplaceService.ProcessReceipt`.
- A module required by both server and client is two copies that share no state.
- Disconnect connections that can outlive their owner. Clear per-player tables on
  `Players.PlayerRemoving`. Never key per-Instance data in a weak table: use
  attributes, or a strong table cleared on `Destroying`.
- No API keys, webhook URLs or other secrets in any file.

## Studio

- Code reaches Studio only through Rojo, which a human runs (`rojo serve
  games/<game>`); never start or stop it. Edit scripts only as files, never in
  Studio or through MCP.
- Studio MCP is for looking and testing. Use only the Studio window whose place ID
  is in the game's `servePlaceIds`; if none is open, skip the playtest and say so.
  One agent playtests at a time. Stop any running playtest before editing files.
- Running Luau in Edit mode changes the saved place with no undo: only read there.
  Never save, publish, open or close places, insert assets, generate content or
  delete instances you did not create, unless a human asked.
- Studio's own skills and best-practice tools are the current word on Roblox APIs.
  On how this repo works, this file and the notes win.

## Git

- Never commit to `main`. Work reaches it only through a pull request, merged by a
  human once CI passes. Push and open the pull request only when asked.
- Never commit `sourcemap.json`, place files (`*.rbxl`, `*.rbxlx`) or `Packages/`.
- Never publish a game to Roblox; that is a human action.
