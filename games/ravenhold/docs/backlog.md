# Backlog: ravenhold

Each item is either done or not. Put an owner in brackets when someone takes it.
Agents move items between sections as they work; humans reorder "Next".

## In progress

- [ ] The fun round (owner's request, December 2026), now part of pull request #3: make the game more fun and prove it against `82cf55e`. Targets, methods and results are in `docs/measurements/README.md`. The owner played it on 2026-12-22: a bit too easy, but good enough to share with early testers. A real phone, a gamepad and two clients are still untested.
- [ ] First version on `feat/ravenhold-core`: pull request #3 open, waiting for a human to merge it
- [ ] Round 3 on `feat/ravenhold-core` (owner's feedback, December 2026): archers too strong and shooting through walls, ground troops only, mouse aim, graphics "like a child's drawing". Done and merged: soldiers follow their knight with pathfinding; Archer Post and Crossbowman removed; misses and line of sight for invader archers and ballistas; face-the-cursor mouse aim; redesigns of the keep, courtyard, outside and bridge, sky and terrain, characters and weapons; first gameplay playtest (follow, fight, mouse aim, bow, ballista pass; fixes: bow shoots from the shoulder, archers aim at head height, a soldier jumping in place now counts as stuck). Also merged: walls and gatehouse redesign (crenel sills at walk + 3, embrasures at the pads; N2 and N3 moved to x +-26); fixed the world failing to build (Sky wrote LightingStyle); review fixes (any finite aim point, arrows lean over parapets, faster path worker). Fixed world views and close-ups of the soldier and invader checked in Studio. The bow and archers on the wall walk still need a playtest.

## Next

- [ ] Make it harder: the owner found it a bit too easy (2026-12-22), and the robot won two whole sieges out of three, one without dying. Hear from the early testers first, then turn the numbers in `config/Balance` and `config/Enemies`, and check newcomers with `tools/sim/` so that waves 1 to 3 stay gentle.
- [ ] Before publishing: register the data store key pattern `User_{UserId}` for automated deletion requests in Creator Hub (a human; see `docs/notes/saving-renown.md`), and check in the published game that Renown is kept.
- [ ] Verify close camera fading on touch and gamepad, then check a large wave on a phone and on two clients.

- [ ] Check militia following up both keep stairs and two knights fighting side by side with hired troops. Solo player traversal passed, but generic no-jump paths did not find both stairs.

- [ ] Physical mouse check of shoulder camera sensitivity, zoom and bow aim, including close to a wall
- [ ] Check Studio texture pack warnings 82317944658975 and 90292428105349 on a fresh client. The steel and weave appeared after the initial load in the Studio tests.
- [ ] Trace the pre-existing Studio asset type mismatch for 203785492 (Pop Close Sound), also present before the camera and castle pass

- [ ] A human listens to every sound and the music and swaps any that sound wrong (IDs at the top of `EffectsController.luau`)
- [ ] A human plays on a phone: tutorial card, top bars and shop on a small screen
- [ ] Two-client test: horde scaling, shared wave rewards, skip votes, late-join catch-up gold
- [ ] Gamepad test: X builds or repairs, B is the second pad option and gate reinforce, Y opens the shop
- [ ] Build-pad labels in a client controller (they are made on the server now), so they can say BUILD only when the knight can afford it

## Later (when the game needs it)

- [ ] When a wave brings a new kind of invader, its tip and the "WAVE N" banner come at once and overlap by a few pixels (as before the fun round). Send the tip once the banner has gone.
- [ ] An invader whose chase got stuck picks nobody for 6 s (`GIVE_UP_CHASE`), even someone within its reach. Let it strike those, if players notice.
- [ ] A knight who falls in the river gets out by jumping, not by walking: the banks are too steep. Unchanged from before the fun round.
- [ ] Sounds for troops and invaders fighting each other (only the knight's own hits make sound now)

## Done

- [x] [Codex] Reworked faces, eyelids, hoods, plate, gloves, shields, Elara’s gown and moving cloaks. Inspected staged troops and the player camera in Studio. Checked purchases through royal plate, a hired knight, running, respawn and camera fade.

- [x] [Codex] Built skinned character meshes for the four armour tiers, three troop types, eight invaders and Elara. Checked the lineup, shop swaps, hiring and respawn in Studio. Refined shields, weapons, masonry, courtyard flags, candles and dusk grass.

- [x] [Codex] Reworked Ravenhold’s stonework, light, flags, market, terrain, armour, weapons and build markers. Compared fixed cameras, daylight and dusk in Studio. Verified all four armour tiers, hiring, the sally port and a wave 11 respawn. Check phone performance in a large wave and appearance to a second client before release.

- [x] Redesign the valley, open the great hall, rebuild the square and spread soldiers across fights

- [x] [Codex] Castle, lighting, bridge, fields and camps. Desktop mouse look, UI cursor release, V vote and quieter HUD. Studio and two reviews completed.

- [x] Write the concept in `docs/game.md`
- [x] Pure rules with specs: waves, combat, progression, shop
- [x] World built in code
- [x] Server systems: waves, invaders, troops, defences, gate, princess, weapons, shop
- [x] Client UI (HUD, shop, notices, tutorial, end screen), effects and swings
- [x] Agent playtests, fixes, Creator Hub title, description and thumbnail
- [x] Graphics pass: PBR materials and saved models (see `docs/notes/graphics-assets.md`), sky and terrain, characters and armour tiers, keep and courtyard, castle walls and a gate that breaks into debris, outside world and bridge, forest, war camps
