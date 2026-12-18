<img src="assets/icon.svg" width="64" height="64" alt="">

# Roblox games

Every Roblox game made by George, his cousin and their coding agents, in one repo.
You describe what you want in a chat (Claude Code, or T3 Code on top of it); the
agent edits Luau files here; Rojo syncs them into Roblox Studio, where you play the
result.

- **People:** read [CONTRIBUTING.md](CONTRIBUTING.md) for setup, a normal session,
  and how two people work here without getting in each other's way.
- **Agents:** [AGENTS.md](AGENTS.md) has the rules; Claude Code also reads
  [CLAUDE.md](CLAUDE.md).

## What is where

Each folder in `games/` is one game, published on Roblox as its own experience,
with everything about it inside:

- `docs/game.md`: what the game is and how to see the current build.
- `docs/progress.md`: what was done, newest first, each with "How to see it".
- `docs/backlog.md`: what is in progress and what is next.
- `docs/decisions.md`: settled choices about that game, and why.
- `src/`: the game code. `tests/`: tests for its pure logic.
- `default.project.json`: tells Rojo what to sync, and which Roblox places it may
  sync into.

Shared by every game, at the top:

- `docs/`: the same progress, backlog and decisions files, for the tools and the
  repo itself. `docs/research/` holds dated background reading.
- `template/`: the blank game that new games start from.
- `.lune/`: the task scripts behind the commands below.
- `.claude/`: Claude Code's subagents, permissions, and a hook that lints and
  type-checks every Luau file an agent edits in a game's `src/`. `.mcp.json`
  connects it to Studio.
- `rokit.toml` pins the tool versions; `selene.toml`, `luau_extra.yml`,
  `stylua.toml` and `.luaurc` configure the linter, formatter and type checker.

## Commands

- `lune run check`: format check, lint, strict type check and tests, for every
  game. CI runs the same on every pull request.
- `lune run format`: fix formatting.
- `lune run test`: just the Lune tests.
- `lune run new-game <name> <placeId>`: create a blank game in `games/<name>/`.
- `rojo serve games/<name>`: live-sync that game's code into Studio.
