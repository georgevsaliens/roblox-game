---
description: Roblox can drop a weak table's Instance key while the Instance still exists; why per-Instance data uses attributes or a strong table
type: gotcha
---

The first coin demo cached each coin's resting position in a weak-keyed table
keyed by the coin. Roblox dropped those keys while the coins still existed, so
the coins slowly sank (found by a playtest, 2026-12-14). Keep per-Instance data
in attributes, or in a strong table whose entry is cleared on the Instance's
`Destroying` event.
