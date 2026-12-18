---
description: selene's Roblox standard library lacks math.isfinite, isnan and isinf; luau_extra.yml declares them
type: gotcha
---

selene 0.33's Roblox standard library lacks `math.isfinite` (and `isnan`,
`isinf`), which the checks on remote arguments need. `luau_extra.yml` declares them
and `selene.toml` uses `std = "roblox+luau_extra"`. Delete both once selene's own
list has them.
