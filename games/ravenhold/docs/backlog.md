# Backlog: ravenhold

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] First version on `feat/ravenhold-core`: playtests by agents, fixes, Creator Hub title, description and thumbnail, pull request

## Next

- [ ] A human listens to every sound and the music and swaps any that sound wrong (IDs at the top of `EffectsController.luau`)
- [ ] A human plays on a phone: tutorial card, top bars and shop on a small screen
- [ ] Two-client test: horde scaling, shared wave rewards, skip votes, late-join catch-up gold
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
