# Backlog

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] Bullseye Bay first playable: map, targets, blaster, rounds, HUD (branch `feat/bullseye-bay`) [George + Claude]
- [ ] Playtest feedback round 1 (branch `feat/map-rotation`, stacked on `feat/bullseye-bay`): launch pads work when walked onto; each target counts once per round per player; harder golden target; softer lighting; a new map each round (Snowglobe Village, Tumbleweed Canyon) [George + Claude]
- [ ] Playtest feedback round 2 (branch `feat/match-totals`, stacked on `feat/map-rotation`): a match is 3 rounds, one per map; scores add up; final leaderboard after round 3, then a new match [George + Claude]

## Next

- [ ] Play Bullseye Bay with two clients (Test > Clients and Servers) and on a phone (Device emulator, then a real phone): check other players' lasers and held blasters, the FIRE button, and the HUD layout on a small screen [George]
- [ ] Play all three maps with two clients and judge: is "each target once a round" more fun, is the golden target too hard, is any map too bright or too dark, does any target sit somewhere unreachable? [George + cousin]
- [ ] Listen to every sound in `config/Sounds` and swap any that sound wrong [George]
- [ ] Get the cousin's verdict on Bullseye Bay and turn it into backlog items [George + cousin]
- [ ] Keep the open Baseplate ("Place1", unsaved) as the DEV place: select Workspace, set `UseNewLuauTypeSolver` = Enabled, then File > Publish to Roblox as a private game [George]
- [ ] Add `servePlaceIds` to `default.project.json` once the DEV place has an ID, so Rojo can only sync into our own places [George]
- [ ] Decide who owns the Roblox group and the revenue split, in writing, before publishing anything [George + cousin]
- [ ] Share a playable build with cousin per README "Sharing the game with testers" (after the DEV place is published) [George]
- [ ] Decide whether to build the story-video pipeline. The plan is in `docs/research/Viral Roblox story videos plan.md`. If yes, start with its step 1 (test what Studio MCP `video_capture` records) and approve the new `src/shared/scenes/` and `video/` folders in `docs/decisions.md` [George + cousin]

## Later (when the game needs it)

- [ ] Bullseye Bay ideas, untested on players: hit streaks or combo multiplier; practice targets during the intermission; more Legendary targets or a bonus round

- [ ] Cousin's machine set up per README "Setup on a new machine", once he starts building rather than only playtesting [cousin]

- [ ] Save player data with ProfileStore (via Wally) instead of starting at 0 each session
- [ ] Decide on Roblox's Server Authority mode (Workspace.AuthorityMode = Server) before building movement or combat; Roblox now recommends it over custom anti-cheat
- [ ] Engine-level tests (jest-roblox-cli or Open Cloud Luau Execution) once there is engine-dependent logic worth regression-testing

## Done

- [x] Game concept picked: Bullseye Bay, a first-person target shooter on a small cartoon island (2026-12-16)

- [x] Coins spin and bob; the server only credits a coin when the player is within reach (2026-12-14)
- [x] First Studio connection: Rojo connected, MCP enabled, `studio-playtester` passes the coin scenario (2026-12-14)

- [x] Repo scaffold: Rojo, Rokit toolchain, `lune run check`, CI, agent rules, subagents, starter coin demo (2026-12-14)
