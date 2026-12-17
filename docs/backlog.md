# Backlog: the workshop

Work that belongs to no single game: tools, checks, agent rules, machines and
accounts. Each game's own tasks are in `games/<name>/docs/backlog.md`.

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

## Next

- [ ] Push this repo to GitHub: the remote exists but is empty, so there is no backup and CI has never run [George]
- [ ] Decide who owns the Roblox group and the revenue split, in writing, before releasing any game publicly (the private test copy of Bullseye Bay is on George's account) [George + cousin]
- [ ] Decide whether to build the story-video pipeline. The plan is in `docs/research/Viral Roblox story videos plan.md`. If yes, first decide which game folder it lives in (its own, or an existing game's) and record that in `docs/decisions.md`; then do the plan's step 1 (test what Studio MCP `video_capture` records) [George + cousin]
- [ ] Check the Studio tool names in `.claude/settings.json` against what the Studio MCP server offers now: `skill` seems to have become `list_roblox_skills` and `get_roblox_skill`, and the deny on `multi_edit` only works if that is still the tool's name

## Later (when a game needs it)

- [ ] Cousin's machine set up per README "Setup on a new machine", once they start building rather than only playtesting [cousin]
- [ ] Decide on Roblox's Server Authority mode (Workspace.AuthorityMode = Server) before building movement or combat in any game; Roblox now recommends it over custom anti-cheat
- [ ] Engine-level tests (jest-roblox-cli or Open Cloud Luau Execution) once there is engine-dependent logic worth regression-testing

## Done

- [x] One repo for every game: `games/<name>/`, `lune run new-game`, checks and rules that cover all games (2026-12-16)
- [x] First Studio connection: Rojo connected, MCP enabled, `studio-playtester` passes a scenario (2026-12-14)
- [x] Repo scaffold: Rojo, Rokit toolchain, `lune run check`, CI, agent rules, subagents (2026-12-14)
