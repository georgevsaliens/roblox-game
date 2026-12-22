# Ravenhold

Paths in this game's docs are relative to `games/ravenhold/`.

## Concept

A co-op medieval castle defence. The Black Banner horde marches on Ravenhold
in 20 waves; the knights (players) must keep Princess Elara alive. Between
waves they spend gold on better weapons and armour, hire soldiers who fight
beside them, and build defences on the walls. During waves they fight in
person: out through the sally port onto the field, or from the walls.

Easy to start: click to swing, walk to brass-marked pads and press E to build, one
SHOP button for everything else. The challenge is in the choices: what to buy,
where to build, when to repair the gate, and who guards the side walls once
ladder squads appear. More knights on the server means a bigger, tougher horde.

## What exists now

A complete 20-wave run, playable solo or in co-op. Built in code: the world
(`WorldService`), every system (`src/server/services/`) and all UI
(`src/client/controllers/`).

- **World:** a stone castle with a gatehouse, corner towers, wall walkways and
  stairs, a sally port, a keep where Princess Elara stands, a market courtyard, a
  moat bridge, an open field and forest, and two war camps beyond the river to
  the north (negative Z), where the invaders come from. The sun sinks from mid-afternoon at wave 1 to sunset at wave 20.
- **Look:** realistic rather than blocky. Surfaces use PBR materials, and
  trees, rocks and props are detailed models (both saved in the place; see
  `docs/notes/graphics-assets.md`). Cut sandstone frames the openings in smaller-scale rubble masonry. The curtain walls stand on sloped plinths
  with machicolated parapets on corbels, arrow loops and a wide embrasure at
  every ballista pad; round corner towers (slate cones on the south pair, open
  battlements on the north), a D-shaped tower on each side wall, and a
  gatehouse of two D-shaped towers over a pointed arch, murder holes and a
  raised portcullis. Its oak doors scorch and splinter as the gate loses
  health, then burst into debris when it breaks. The keep is a Norman great tower with corner turrets,
  a forebuilding with a stone stair into a furnished great hall, a walkable east gallery and a slate
  roof with twin ridges, chimney stacks and louvred stair turrets. The courtyard has two-storey barracks and
  bakehouse (stone below, jettied timber framing above), a stone smithy, lean-to
  sheds and a market on packed earth with worn cobbled paths and stone drains.
  Timber galleries on stone piers frame the gate above a dyer and shield
  merchant. Outside are a pine and oak forest, farmland walled and hedged
  into fields with a farmstead and a windmill, a three-span stone arch bridge,
  and two war camps with linen tents along curved lanes, a commander's
  pavilion, a siege yard, horse lines and a stockade. The sky is pale and hazy and
  the colours muted. Flags ripple in the wind and chimney smoke drifts east.
  At dusk the torchlight grows stronger and windows light up over the gate
  and market. The terrain is one height map
  (`src/server/world/Ground.luau`) of forest hills, crags and snow-capped
  ranges. Knights wear the same gold raven as the castle banners. Armour
  ranges from a gambeson and kettle hat to articulated plate with a plumed
  great helm. Plate has recessed eye slits, punched vents, overlapping
  shoulders and finger plates. Open faces blink. Elara wears plaits, a
  jewelled circlet, earrings and a fitted gown. The lined cloaks lift at
  speed and settle as their wearers stop.
  Each client builds skinned meshes for knights, troops, invaders and Elara.
  They follow the R15 body and use a Ravenhold face in place of the avatar
  face during play. The original equipped rig remains visible if a costume
  cannot load. Weapons still follow the original hand grips. The ram keeps
  its timber model.
  Courtyard clutter, market stalls, market galleries and ground detail are pass-through;
  buildings, sheds, camp tents, field walls, rocks, the shrine and tree
  trunks collide. Extra hillside trees and low thickets are pass-through. On the castle, walls,
  towers, parapets, merlons, plinths, embrasure ledges and stair rails collide;
  corbels, string courses, loop reveals and the portcullis are pass-through.
- **The run:** a 12 s Intermission, then for each wave a Prepare break (50 s
  before wave 1, 22 s after; everyone pressing START WAVE skips it), then the
  attack. Clearing a wave pays every knight 30 + 8 x wave gold, heals the
  princess 30% and mends the gate 30%. The princess dying means Defeat;
  surviving wave 20 means Victory. A summary screen follows either, then a new
  run.
- **Invaders:** Raider, Footman, Archer, Spearman, Berserker and Black Knight;
  Battering Rams from wave 5; ladder squads that climb the side walls from
  wave 8; the champion Grimwald Ironhand at wave 10 and Warlord Vorgath at
  wave 20. They come from the west camp only in wave 1, then from both. The
  first three waves come two, three and four at a time, and invaders hit
  knights softer in waves 1 and 2.
- **Knights (players):** click to swing. On desktop, moving the mouse turns the
  shoulder camera and the knight follows its heading. Scroll to zoom. The
  pointer returns for the shop, summary, Roblox menu and text entry. Hold
  Left Alt for HUD buttons and press V to vote during Prepare. A swing hits up to
  its target count in an arc in front (or, with nothing there, the nearest
  invader in reach), and an arrow flies toward the centre reticle, stopping at the first
  invader or wall it meets. On touch and gamepad a swing
  turns to the nearest invader in reach and a bow aims itself. A
  knight who falls sees "You fell!" and a countdown to the respawn.
  Kills give gold and XP; levels raise damage and health. Weapons: Arming Sword
  (free), Flanged Mace, Longbow, Longsword, Bearded Axe, Arbalest, Halberd, War
  Hammer, Ravenhold Greatsword. Armour: Gambeson (free), Mail Hauberk, Plate
  Harness, Royal Guard Plate, each shown on the knight.
- **Soldiers** (shop): Militia Spearman, Man-at-Arms and Royal Knight, all on
  foot. Each follows the knight who hired them. Within 30 studs of that knight,
  soldiers spread across enemies, leaving each knight's likely melee opponent
  alone while other targets remain. They flank on clear ground when helping.
  While the knight is dead they hold where they stand.
  They find their way through the sally port, up the wall stairs and around
  buildings, and one who is stuck for 4 s or 120 studs behind reappears beside
  the knight.
- **Defences** (stone pads labelled "BUILD" with the cheapest price, or the
  wave they open at; press E): Ballista on the walls, Boiling Oil over the
  gate, Caltrops on the road. Each upgrades to level 3. Ranged shots (ballista
  bolts, invader arrows, the knight's bow) need a clear line, so walls stop
  them; ballista bolts and invader arrows also miss more often the farther they
  fly. A knight's arrow leaves from the shoulder, leaning out over a parapet
  in front, so from the wall walk a knight shoots down at the field between the
  merlons. Invader archers aim at the head and shoulders, so they can hit a
  knight on the wall walk from farther out (about 55 studs and more).
- **Gate:** at the gate's inner face, E repairs it (60 gold, +35%) and F
  reinforces it (300 and 700 gold, more health). A broken gate can only be
  rebuilt between waves.
- **More knights, harder horde:** each extra knight adds 50% more invaders and
  12% more health (the HUD shows "Horde x1.5").
- **HUD:** gold, level and XP, kills, wave, countdown, princess and gate bars, a
  boss bar, the knight count and horde size, a SHOP button (B or gamepad Y), and
  a START WAVE button under it during breaks, and a tutorial card during the
  first waves that points at what to do next (a gold beam leads out of the sally
  port, then to the bridge to wait for wave 1).
- **Effects:** arrows and bolts in flight, floating damage and gold numbers,
  splinters and camera shake when the gate is hit, burning oil, music that
  follows the phase, and sounds through the Audio API.

Rules settled so far are in `docs/notes/siege-rules.md`; sound in
`docs/notes/audio.md`.

## How to see the current build

1. Run `rojo serve games/ravenhold` in a terminal at the repo root. In Studio,
   open this game's place, then Rojo panel > Connect.
2. The place must have `Lighting.LightingStyle` = Realistic (and
   PrioritizeLightingQuality on) saved in it; scripts cannot set it. It is set
   in the published place. For fitted costumes, keep **Allow Mesh / Image APIs**
   enabled under Experience Settings → Security.
3. Press F5. The Output window shows "[WorldService] built N parts", then
   "[server] started" and "[client] started".
4. Move the mouse without holding a button, then press B. The pointer should
   be free in the shop. Close it and the centre reticle should return.
5. Follow the tutorial card: go out through the sally port and fight, lay
   Caltrops on a road pad, open the SHOP and hire a soldier.

6. Turn south at spawn, climb the keep stair beside the dais and enter the
   hall. Take the interior stair to look down from the east gallery.
7. Outside the sally port, go west along the river for the walk behind Veil
   Falls or east for the mill footbridge. Across the central bridge, follow
   the lamps uphill from the fork to the ruined abbey. Climb the west
   belfry for a view back over the siege.

## Checking fitted costumes

1. Inspect the kettle hat, sword hand and boots while walking out of spawn.
   Turn back to see Elara on the dais. Watch her eyelids for five seconds.
   In the client Explorer, look for
   `Workspace.RavenholdCostumes` and a single model per visible character.
2. Use the shortcuts below to start at wave 11 and give the knight gold.
   Buy mail, plate and royal plate in order. Hire a Royal Knight, then
   swing, run and respawn. Check the visor, shield, cloak and sword during
   movement and confirm the old costume disappears on each swap. Look
   behind the royal knight as you run towards the bridge. The hem should
   lift clear of the legs while the cloak stays fixed at the shoulders.
3. Compare the same knight on another client. Check frame pacing, especially
   on a phone as a mixed wave first appears. Watch Output for mesh warnings.

## Testing shortcuts (Studio only)

- In the Server view, `workspace:SetAttribute("RavenholdStartWave", 8)` during
  the Intermission makes the next run start at wave 8. The attribute stays set
  until cleared.
- Setting a player's `Gold` attribute in the Server view gives them gold.
- Killing an invader with `Humanoid.Health = 0` counts (unpaid). Teleport your
  character from the Client view; server writes get overwritten.
