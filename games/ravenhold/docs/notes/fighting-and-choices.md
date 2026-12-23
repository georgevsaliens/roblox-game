---
description: Why Ravenhold's fighting, boons, omens and lessons work the way they do (the fun round), what earns Valour, which keys are taken, and what was left out on purpose
type: decision
---

Decided in the fun round (2026-12-22). What was measured, and the targets, are
in `docs/measurements/README.md`. Numbers live in `config/Combat`, `Boons`,
`Omens`, `Champions`, `Renown` and `Oaths`.

- **Reward doing it well, not being loud.** Research on action games found that
  feedback tied to success motivates and merely amplified feedback does the
  opposite (Kao et al., CHI 2024). So ordinary hits look and sound as before;
  only finishers, ripostes, crits and Fury are bigger, and hit stop pauses the
  knight's own swing, never the camera or the feet.
- **The server owns the chain.** A finisher is the third swing that connects. A
  miss neither builds nor breaks it. The client reads `Combo` to show the right
  swing.
- **Valour** comes from hits, finishers, kills, champions, perfect dodges and
  raising knights (once a wave for each). Fury's own hits earn none, or it would pay for the next one.
  Valour survives death; streaks, chains and ripostes do not.
- **A roll passes through invaders** so a surrounded knight can escape, but not
  through walls or the gate: it is a force, not a teleport. Only the first blow
  a roll avoids is a perfect dodge.
- **Boons add, not multiply:** two +15% boons make 1.30. Caps keep a whole build
  sane (attack speed 1.5, run speed 1.25, extra crit 0.4, extra armour 0.3,
  lifesteal 0.12). Every offer mixes at least two kinds, so the choice is about
  a plan. Drafts wait until used; rejoining the siege gives them back.
- **Every heavy blow is marked** on the ground first, and invaders stand still
  while they wind up. At most three ordinary ones swing at one knight at once.
- **A wave always ends by itself.** Progress is ground gained toward the goal
  (hopping does not count); an invader without any for 5 s is moved along the
  road, 3 s for the last two. A ram whose gate is down falls apart after 15 s.
  Before this a wave could stall for good.
- **Scouts and reinforcements** may start from a point near the bridge instead of
  the camp when two or fewer invaders are left, unless a knight is within 100
  studs of it, so nobody sees them appear.
- **ReviveService does every respawn** (`CharacterAutoLoads` is off). Anything
  that needs a new character calls `ReviveService.respawn`.
- **Keys taken:** hold click or R2 attack, Q or L2 dodge, R or D-pad up Fury
  (in a wave; in a break D-pad up votes), C or D-pad left boons, 1 2 3 pick a
  boon while the cards are open, B or Y shop, V vote, E/X and F/B prompts, Left
  Alt cursor.
- **Left out on purpose,** because teenagers play this: anything random for
  money, daily streaks that can be lost, rewards that expire unseen, invented
  near misses. Boons and Renown are never sold.
