# Backlog

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] Share the game with cousin: published privately as "First Game Test" (https://www.roblox.com/games/93495668449364). Waiting on his Roblox username; then add him per README "Sharing the game with testers" and send the link [George]

## Next

- [ ] In First Game Test, select Workspace and set `UseNewLuauTypeSolver` = Enabled, then publish [George]
- [ ] Play Bullseye Bay with two clients (Test > Clients and Servers) and on a phone (Device emulator, then a real phone): check other players' lasers and held blasters, the FIRE button, and the HUD layout on a small screen [George]
- [ ] Play all three maps with two clients and judge: is "each target once a round" more fun, is the golden target too hard, is any map too bright or too dark, does any target sit somewhere unreachable? [George + cousin]
- [ ] Listen to every sound in `config/Sounds` and swap any that sound wrong [George]
- [ ] Get the cousin's verdict on Bullseye Bay and turn it into backlog items [George + cousin]
- [ ] Decide who owns the Roblox group and the revenue split, in writing, before releasing the game publicly (the private test copy is on George's account) [George + cousin]
- [ ] Decide whether to build the story-video pipeline. The plan is in `docs/research/Viral Roblox story videos plan.md`. If yes, start with its step 1 (test what Studio MCP `video_capture` records) and approve the new `src/shared/scenes/` and `video/` folders in `docs/decisions.md` [George + cousin]

## Later (when the game needs it)

- [ ] Bullseye Bay ideas, untested on players: hit streaks or combo multiplier; practice targets during the intermission; more Legendary targets or a bonus round

- [ ] Cousin's machine set up per README "Setup on a new machine", once he starts building rather than only playtesting [cousin]

- [ ] Save player data with ProfileStore (via Wally) instead of starting at 0 each session
- [ ] Decide on Roblox's Server Authority mode (Workspace.AuthorityMode = Server) before building movement or combat; Roblox now recommends it over custom anti-cheat
- [ ] Engine-level tests (jest-roblox-cli or Open Cloud Luau Execution) once there is engine-dependent logic worth regression-testing

## Done

- [x] Published privately as "First Game Test" (place 93495668449364); `servePlaceIds` in `default.project.json` limits Rojo to it (2026-12-16)
- [x] Merged into `main`: Bullseye Bay, playtest feedback round 1 (map rotation, once-a-round targets, pads, lighting), round 2 (three-round matches with totals) (2026-12-16)
- [x] Game concept picked: Bullseye Bay, a first-person target shooter on a small cartoon island (2026-12-16)

- [x] Coins spin and bob; the server only credits a coin when the player is within reach (2026-12-14)
- [x] First Studio connection: Rojo connected, MCP enabled, `studio-playtester` passes the coin scenario (2026-12-14)

- [x] Repo scaffold: Rojo, Rokit toolchain, `lune run check`, CI, agent rules, subagents, starter coin demo (2026-12-14)
