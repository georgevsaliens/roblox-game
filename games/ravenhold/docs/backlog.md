# Backlog: ravenhold

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] First version on `feat/ravenhold-core`: playtests by agents, fixes, Creator Hub title, description and thumbnail, pull request
- [ ] Graphics pass on `feat/ravenhold-core`: PBR materials and models saved in the place (see `docs/notes/graphics-assets.md`). Merged and screenshot-checked: terrain and lighting, characters/weapons/defences, keep/courtyard/props, outside and bridge, visible armour tiers, worn courtyard ground, denser forest. Still to merge: walls and gates (`t3/ravenhold-castle-walls-gates`), round-2 war camps, round-2 courtyard life. Then a final screenshot pass, thumbnail, review and PR

## Next

- [ ] A human listens to every sound and the music and swaps any that sound wrong (IDs at the top of `EffectsController.luau`)
- [ ] A human plays on a phone: tutorial card, top bars and shop on a small screen
- [ ] Two-client test: horde scaling, shared wave rewards, skip votes, late-join catch-up gold
- [ ] Gamepad test: X builds or repairs, B is the second pad option and gate reinforce, Y opens the shop
- [ ] Build-pad labels in a client controller (they are made on the server now), so they can say BUILD only when the knight can afford it
- [ ] Set `Lighting.Technology` to Future in the place and save it

## Later (when the game needs it)

- [ ] Save progress between sessions (DataStore) if players ask for it
- [ ] Sounds for troops and invaders fighting each other (only the knight's own hits make sound now)

## Done

- [x] Write the concept in `docs/game.md`
- [x] Pure rules with specs: waves, combat, progression, shop
- [x] World built in code
- [x] Server systems: waves, invaders, troops, defences, gate, princess, weapons, shop
- [x] Client UI (HUD, shop, notices, tutorial, end screen), effects and swings
