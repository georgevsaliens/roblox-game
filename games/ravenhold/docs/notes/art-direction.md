---
description: Ravenhold's look is a real 13th-century stone castle on a mild day; what made earlier builds read as a child's drawing, and the scale, form, colour and light rules every world and character builder follows
type: decision
---

# Art direction

The goal is a castle that looks like a photograph of a real one: grey coursed
stone, dark slate, weathered oak, muted cloth, soft daylight. Detail comes
from structure at human scale, not from colour. After the first graphics pass
(December 2026) the owner said it "looks like a child's drawing" and "it's not
the shaders, the design looks stupid".

## What made it look childish

Seen in the round-2 screenshots:

1. **Colour noise.** Stones were separate parts with random tints, and there
   were black "hole" stones and bright green moss tufts, so walls read as a
   checkerboard.
2. **Cartoon textures.** The generated ashlar, flagstone, beam, roof and dirt
   variants had moss and black outlines painted in. They are replaced in
   `Surfaces.luau`, which explains which colours suit the replacements.
3. **Saturated hues.** Navy-blue roofs, orange glow on every surface,
   near-black banners and lime moss.
4. **Toy proportions.** Squat towers barely taller than the walls, a
   gatehouse no taller than the curtain, merlons as big as doors, and props
   scattered thinly over huge flat ground.
5. **Empty, flat ground.** Large uniform floors and bare dirt discs with
   nothing breaking them up.

## Rules

- **Scale.** 1 stud is about 0.28 m, and a person is about 5.5 studs tall.
  - Doors are 7–8 studs tall, and a storey is 10–12 studs.
  - Merlons are 5–6 studs wide and about 3 studs above the crenel sill.
  - Crenels are 2.5–3 studs wide, with sills 3 studs above the walk (Y 25 on
    the curtain). Arrows leave a knight's shoulder (root + 1.5, about Y 26.5)
    and invaders aim there, so a higher sill stops every shot from the walk;
    the playtest found a 24.8 sill already caught shots from the hand. Even at
    25 the corbelled parapet (0.9 to 3 studs out) blocks shots at the near
    field, so WeaponService starts the arrow just past it (see
    ranged-and-aim.md).
  - Walls are 7–10 studs thick.
  - Towers rise at least one storey (12+ studs) above the wall walk, and their
    roofs are steep: about twice as tall as they are wide.
  - The gatehouse is the tallest part of the curtain.
- **Gameplay geometry is fixed.** Do not move or resize anything gameplay
  reads from `MapLayout`: the wall walk at Y 22, the pads, the gate opening and
  doors (GateService), the stairs, the sally port, the ladder gaps, roads, the
  breach route and spawns. Build around them.
- **Fewer, larger forms.** A wall face is one or a few large textured parts,
  never a part per stone. Put detail where the eye expects it:
  - a battered (sloped) plinth;
  - string courses;
  - corbels and machicolations or timber hoardings under the parapet;
  - crenellations with copings;
  - arrow loops with splayed reveals;
  - quoins at corners (the same stone, 5–8% lighter);
  - drip moulds over openings;
  - a few putlog holes;
  - door frames with iron strap hinges and studs;
  - worn steps;
  - gutters and drains.
- **People.** The client fits `Raiment` meshes to the animated R15 joints.
  Keep boots at the foot sole, hands on the grip attachments and the upper
  rim of each coif under its helmet. Check both sides of a moving figure.
  Skin and hair vary by NPC. The server keeps `Gear.face` and the dressed rig
  as a fallback. Reserve `SKINS[1]` and `HAIRS[1]` for the correct pieces
  because `Rigs.make` swaps them by exact colour.
- **Colour.** Keep the range muted and narrow.
  - Match stone tones by rendered value. Rubble stays within ±6% of its base.
    Use roughly (84, 80, 74) on cut sandstone. On bare Cobblestone the
    same tint as the textured wall gives a white stripe across the footings.
    Use (60, 57, 52) there and (73, 70, 65) in the loop reveals.
    Keep wall repairs in the same rubble material or they show up as white rectangles.
  - Roofs are dark grey slate, about rgb(84, 86, 90), or weathered lead.
  - Timber is weathered grey-brown, about rgb(80, 64, 50), never orange.
  - Plaster is warm off-white, about rgb(196, 188, 170); Roblox's Plaster
    needs darker colours.
  - Cloth uses period dyes:
    - madder red (120, 40, 34);
    - woad blue (52, 64, 92);
    - ochre (160, 120, 60);
    - undyed wool (170, 160, 140).
  - Never pure black (stay above 25), pure white or saturated green. Grime is
    a darker band of the same hue at the foot of a wall, never a green patch.
- **Light.** Daylight does the work. Warm lights only where a fire or lamp
  really is, at believable brightness, so no orange wash by day. At most about
  100 lights on the map, with no more than 10 casting shadows.
- **Ground.** Break up big flat areas with worn paths, edge transitions,
  drainage, low walls, scattered stones and clutter. Put it densely near
  buildings and doors, and sparsely in the open.
- **Performance.** The owner retired the 20,000-part target in December 2026.
  Spend detail where it changes a view at player height. Check build time,
  frame pacing in a large wave, memory and phone performance. Count BaseParts
  under `workspace.Map` after it appears. The build log omits some saved
  models and the number varies with the chosen tree meshes.
- **Motion and light.** SceneryController bends nearby pennants at their seams
  and flickers nearby sconces on the client. The server sets the sky and
  switches the tagged casements at 17.45. Keep the clear great hall windows
  transparent so players can see the fire through them. Compare both
  15.2 and 18.3 in Play, then restore daylight to check the next siege.

## Checking a look

After merging, one Studio QA agent takes
screenshots from these fixed views, so rounds can be compared. Positions are
camera, then look-at:

| View | Camera | Look at |
|---|---|---|
| Castle from the road | (0, 25, -175) | (0, 22, -40) |
| Gatehouse close | (14, 9, -82) | (0, 16, -52) |
| Wall walk | (-40, 27, -47) | (40, 25, -47) |
| Courtyard | (0, 42, -44) | (0, 8, 28) |
| Keep | (24, 16, -6) | (0, 30, 42) |
| West war camp | (-190, 55, -250) | (-260, 0, -330) |
| Field and forest | (90, 30, -120) | (200, 10, -260) |

The QA agent also takes a close shot of the knight, a soldier and an invader
in daylight.
