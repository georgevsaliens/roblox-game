---
description: Each player can score each target once a round; a hit target stays down only on the shooter's screen
type: decision
---

So that players explore the whole map instead of camping the nearest targets
(2026-12-16), each player can score each target once a round. A target you hit
stays down on your screen only; other players still see it and can hit it. The
server keeps the record (`logic/RoundHits`) and rejects repeats; targets do not
respawn during a round.
