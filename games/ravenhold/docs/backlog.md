# Backlog: ravenhold

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] First version on `feat/ravenhold-core`: pull request #3 open, waiting for a human to play it and merge

## Next

- [ ] A human listens to every sound and the music and swaps any that sound wrong (IDs at the top of `EffectsController.luau`)
- [ ] A human plays on a phone: tutorial card, top bars and shop on a small screen
- [ ] Two-client test: horde scaling, shared wave rewards, skip votes, late-join catch-up gold
- [ ] Gamepad test: X builds or repairs, B is the second pad option and gate reinforce, Y opens the shop
- [ ] Build-pad labels in a client controller (they are made on the server now), so they can say BUILD only when the knight can afford it
- [ ] Set `Lighting.LightingStyle` to Realistic in the place and save it

## Later (when the game needs it)

- [ ] Save progress between sessions (DataStore) if players ask for it
- [ ] Sounds for troops and invaders fighting each other (only the knight's own hits make sound now)

## Done

- [x] Write the concept in `docs/game.md`
- [x] Pure rules with specs: waves, combat, progression, shop
- [x] World built in code
- [x] Server systems: waves, invaders, troops, defences, gate, princess, weapons, shop
- [x] Client UI (HUD, shop, notices, tutorial, end screen), effects and swings
- [x] Agent playtests, fixes, Creator Hub title, description and thumbnail
- [x] Graphics pass: PBR materials and saved models (see `docs/notes/graphics-assets.md`), sky and terrain, characters and armour tiers, keep and courtyard, castle walls and a gate that breaks into debris, outside world and bridge, forest, war camps
