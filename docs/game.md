# The game

## Concept

Not decided yet. George and his cousin will pick it; see `docs/backlog.md`.
Until then the repo holds a small starter demo that proves the pipeline works
from a prompt to something visible in Studio.

## What exists now

**Starter coin demo** (delete it once the real game starts):

- When the server starts, six gold coins appear in a ring 16 studs around the
  world origin, 3 studs off the ground. Each spins half a turn per second and
  bobs half a stud up and down (drawn by each player's client only).
- Touching a coin adds 1 to your "Coins" stat (shown in the player list at the
  top right) and hides the coin for 5 seconds. The server only counts a touch
  if your character is within 8 studs of the coin. Standing on a coin's spot
  collects it again each time it respawns.
- A label at the top centre of the screen shows "Coins: N".
- Coins are not saved: every new session starts at 0.

Code: `src/server/services/CoinService.luau` (coins, leaderstats, reach check),
`src/client/controllers/CoinSpinController.luau` (spin and bob),
`src/client/controllers/HudController.luau` (the label),
`src/shared/logic/Coins.luau` (ring layout, respawn and reach rules) and
`src/shared/logic/CoinMotion.luau` (spin and bob maths), tested in `tests/`.

## How to see the current build

1. `rojo serve` running in a terminal in this repo, and Studio connected to it
   (Rojo panel > Connect), with your DEV place open.
2. Press F5 (Test > Play). On a MacBook, F-keys may need the Fn key.
3. Walk into a coin. Press Shift+F5 to stop.
