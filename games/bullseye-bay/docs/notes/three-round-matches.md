---
description: A match is three rounds, one per map; leaderstats Score is the match total, and a new match starts by itself
type: decision
---

George asked for the game to stop after three rounds and rank everyone by their
total (2026-12-16). A match is `Round.ROUNDS_PER_MATCH` (3) rounds, one per map in
`MAPS` order, so every match plays all three maps. leaderstats "Score" is the
match total. After the final standings the server starts a new match by itself
rather than stopping, so a server never sits idle and a late joiner gets a fresh
match within minutes.
