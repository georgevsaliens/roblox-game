# Backlog: the workshop

Work that belongs to no single game: tools, checks, agent rules, machines and
accounts. Each game's own tasks are in `games/<name>/docs/backlog.md`.

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] Share the repo with the cousin: merge pull request #1, then #2, then invite them with Write access (repo Settings > Collaborators) [George]

## Next

- [ ] Set up a machine per `CONTRIBUTING.md` "Setup on a new machine", including your own DEV place for each game you work on [cousin]
- [ ] Decide who owns the Roblox group and the revenue split, in writing, before releasing any game publicly (the private test copy of Bullseye Bay is on George's account) [George + cousin]
- [ ] Decide whether to build the story-video pipeline. The plan is in `docs/research/Viral Roblox story videos plan.md`. If yes, first decide which game folder it lives in (its own, or an existing game's) and record that as a note in `docs/notes/`; then do the plan's step 1 (test what Studio MCP `video_capture` records) [George + cousin]
- [ ] Check that `multi_edit` is still the name of Studio MCP's script-editing tool; the deny in `.claude/settings.json` does nothing otherwise. (`skill` became `list_roblox_skills`, `get_roblox_skill` and `get_best_practices`; the allowlist has those since 2026-12-17.)

## Later (when a game needs it)

- [ ] Decide on Roblox's Server Authority mode (Workspace.AuthorityMode = Server) before building movement or combat in any game; Roblox now recommends it over custom anti-cheat
- [ ] Engine-level tests (jest-roblox-cli or Open Cloud Luau Execution) once there is engine-dependent logic worth regression-testing

## Done

- [x] On GitHub, public, `main` protected; `CONTRIBUTING.md` for people; one `AGENTS.md` of instructions only; notes replace the decisions and progress files (2026-12-17)
- [x] One repo for every game: `games/<name>/`, `lune run new-game`, checks and rules that cover all games (2026-12-16)
- [x] First Studio connection: Rojo connected, MCP enabled, `studio-playtester` passes a scenario (2026-12-14)
- [x] Repo scaffold: Rojo, Rokit toolchain, `lune run check`, CI, agent rules, subagents (2026-12-14)
