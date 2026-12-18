description: In Ravenhold's world code, Build's `decor = true` does not make a part pass-through; only `collide = false` or `Kit.settle` does, and each kit's "decor" word means something different.
type: gotcha

# `decor` still collides

Invaders walk in straight lines with no pathfinding (`src/server/npc/Npc.luau`),
so a colliding part left on a route stops them with no error. Hired soldiers
pathfind (TroopService), but a colliding part in a narrow gap still makes
them fall back on the catch-up teleport.

- `Build.Spec.decor = true` only turns off shadows, Touched and queries. The
  part still collides, and while CanCollide is on Roblox ignores CanQuery, so
  raycasts still hit it. `PropsKit.block(..., decor = true)` is the same.
- Only `collide = false` (Build), or `Kit.settle(model)` (PropsKit, used by
  `Props.build`) lets people through.
- The kits' own mode words differ: in `OutsideKit` (and the bridge, field and camp files that
  use it) `"decor"` means pass-through with no shadow; in `CastleKit`,
  `"trim"` and `"decor"` are pass-through, `"ledge"` and `"solid"` collide.
- Before placing anything on a road, the breach corridor, a ladder strip, the
  sally port or a troop post, check which of these it ends up as.
