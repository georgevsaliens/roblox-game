# Backlog

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

## Next

- [ ] Pick the game concept and write it into `docs/game.md` [George + cousin]
- [ ] Keep the open Baseplate ("Place1", unsaved) as the DEV place: select Workspace, set `UseNewLuauTypeSolver` = Enabled, then File > Publish to Roblox as a private game [George]
- [ ] Add `servePlaceIds` to `default.project.json` once the DEV place has an ID, so Rojo can only sync into our own places [George]
- [ ] Decide who owns the Roblox group and the revenue split, in writing, before publishing anything [George + cousin]
- [ ] Share a playable build with cousin per README "Sharing the game with testers" (after the DEV place is published) [George]
- [ ] Decide whether to build the story-video pipeline. The plan is in `docs/research/Viral Roblox story videos plan.md`. If yes, start with its step 1 (test what Studio MCP `video_capture` records) and approve the new `src/shared/scenes/` and `video/` folders in `docs/decisions.md` [George + cousin]

## Later (when the game needs it)

- [ ] Cousin's machine set up per README "Setup on a new machine", once he starts building rather than only playtesting [cousin]

- [ ] Save player data with ProfileStore (via Wally) instead of starting at 0 each session
- [ ] Remove the starter coin demo: CoinService, CoinSpinController, HudController, logic/Coins, logic/CoinMotion and their specs
- [ ] Decide on Roblox's Server Authority mode (Workspace.AuthorityMode = Server) before building movement or combat; Roblox now recommends it over custom anti-cheat
- [ ] Engine-level tests (jest-roblox-cli or Open Cloud Luau Execution) once there is engine-dependent logic worth regression-testing

## Done

- [x] Coins spin and bob; the server only credits a coin when the player is within reach (2026-12-14)
- [x] First Studio connection: Rojo connected, MCP enabled, `studio-playtester` passes the coin scenario (2026-12-14)

- [x] Repo scaffold: Rojo, Rokit toolchain, `lune run check`, CI, agent rules, subagents, starter coin demo (2026-12-14)
