description: How Ravenhold decides who can shoot whom: raycasts in the Debris group, the knight's shoulder and lean-out, archers aiming at head height, mouse aim and what the server trusts, and the soldiers' path worker
type: decision

# Ranged shots, mouse aim and following (round 3)

- **Line of sight is one raycast.** `CombatService.shotHit` casts in the
  Debris collision group with `RespectCanCollide`, so it meets only solid world
  parts and terrain, never bodies, gear or gate debris. `clearShot` and
  `missPoint` use it, and so do invader archers, ballistas and the knight's bow.
  Anything that should stop arrows must collide; anything that must not (trim,
  corbels, loop reveals) must be pass-through.
- **Knight's arrows** leave from the shoulder (root + 1.5), not the bow in the
  hand. When something solid blocks the line to the target close in front but
  the way straight ahead at shoulder height is open (a crenel), the arrow
  leaves from 3.5 studs past the obstacle, at most 12 studs out: the knight
  leans over the parapet. Without this the corbelled parapet blocked every
  shot at targets nearer than about 58 studs (a first version with a fixed
  5-stud lean fell short of the parapet from mid-walk). It applies anywhere (a
  low field wall too); a merlon or a full-height wall blocks the lean.
- **Invader archers** aim at a defender's head and shoulders (root + 1.5).
  From the ground they can reach a knight on the curtain walk only from about
  55 studs out; nearer, the parapet covers the knight. They never shoot
  through walls; with no target in sight they walk on.
- **Misses**: archers and ballistas roll `Combat.hitChance` (accuracy, halving
  at full reach). The knight's aimed shots never roll; they hit whatever their
  line meets first.
- **Mouse aim** turns the knight on the client (AutoRotate off) with the camera
  heading. The aim ray runs through the viewport centre after camera shake.
  The shoulder camera casts a sphere in the Debris group to ignore crowds and
  the invisible sally-port barrier. Aim still tests invaders separately.
  Left Alt frees the cursor for HUD actions, and V votes during Prepare.
  Studio MCP moveTo reported zero relative delta under LockCenter, so test
  physical mouse movement by hand. The server takes the aim point from `Remotes.Shoot` as a direction
  only (any finite point; reach caps the shot) and uses the replicated facing
  for melee arcs. A client can therefore choose where to shoot, never from
  where, how far or how often.
- **Ballista pads N2 and N3** sit at x = +-26, clear of the gatehouse towers
  (x +-9 to 19.5, fronts at z -63.75); at +-20 the towers hid the road.
- **Soldiers' paths**: one worker computes PathfindingService paths for every
  soldier, ten a second. A soldier waiting for a path walks straight; one
  that makes no progress across the ground for 4 s (jumping in place does not
  count) or falls 120 studs behind reappears beside the knight.

- **Sharing melee targets.** At each soldier tick reserve one likely opponent
  per living knight with a melee weapon, including knights without hires.
  Pick the least assigned nearby enemy outside those duels, then break ties
  by distance. If everyone is dueling, split assistance the same way. Measure
  flank slots from one shared direction per enemy so different owners cannot
  rotate their soldiers onto the same spot. Recheck ground and line of sight
  before taking a flank.
