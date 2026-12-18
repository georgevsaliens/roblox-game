# Backlog: Bullseye Bay

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] Share the game with cousin: published privately as "First Game Test" (https://www.roblox.com/games/93495668449364). George added the cousin and one more person, but the link does not open for them (2026-12-17). The game is unrated, so they must be on the Early testers list, not just have Play access; `CONTRIBUTING.md`, "Sharing a game with testers" has the checklist [George]

## Next

- [ ] In First Game Test, select Workspace and set `UseNewLuauTypeSolver` = Enabled, then publish [George]
- [ ] Play Bullseye Bay with two clients (Test > Clients and Servers) and on a phone (Device emulator, then a real phone): check other players' lasers and held blasters, the FIRE button, and the HUD layout on a small screen [George]
- [ ] Play all three maps with two clients and judge: is "each target once a round" more fun, is the golden target too hard, is any map too bright or too dark, does any target sit somewhere unreachable? Are 90 s rounds, the 15 s final screen and 9 s to look around a new map the right lengths? Can a running jump from the Fort pad land on the tower deck? [George + cousin]
- [ ] Listen to every sound in `config/Sounds` and swap any that sound wrong [George]
- [ ] Get the cousin's verdict on Bullseye Bay and turn it into backlog items [George + cousin]

## Later (when the game needs it)

- [ ] Ideas, untested on players: hit streaks or combo multiplier; practice targets during the intermission; more Legendary targets or a bonus round
- [ ] Save player data with ProfileStore (via Wally) instead of starting at 0 each session

## Done

- [x] Published privately as "First Game Test" (place 93495668449364); `servePlaceIds` in `default.project.json` limits Rojo to it (2026-12-16)
- [x] Merged into `main`: Bullseye Bay, playtest feedback round 1 (map rotation, once-a-round targets, pads, lighting), round 2 (three-round matches with totals) (2026-12-16)
- [x] Game concept picked: Bullseye Bay, a first-person target shooter on a small cartoon island (2026-12-16)
