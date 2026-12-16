# Progress log

Newest first. One entry per finished task, written by whoever (or whichever
agent) finished it. This is where a human looks to review progress without
reading code.

Template:

```markdown
## YYYY-MM-DD: <title> (branch `feat/...`)

What changed: <prose, by system: what a player sees, what the server decides>

How to see it: <numbered steps in Studio>

Verified: <lune run check / playtest scenario and result>
Not verified: <e.g. multiplayer, phones, feel>
```

## 2026-12-14: Coins spin and bob; server checks reach (not committed yet)

What changed: Each player's client now spins every coin half a turn per second
and bobs it half a stud up and down; the server never moves the coins. The
server stores each coin's resting position as an attribute, and the client
animates around it. The first version cached that position in a weak table
keyed by the coin; Roblox dropped those keys, so the coins slowly sank (found by
the playtest; rule added to AGENTS.md). The review then found that a touch is
reported by the player's own client, so the server now only credits a coin when
the character is within 8 studs of it.

How to see it:
1. With Rojo connected, press F5. The six coins spin and bob.
2. Walk into one: the counter goes to 1 and the coin disappears for 5 seconds.

Verified: `lune run check` (8 tests). Three playtests via `studio-playtester`:
coin height stayed between 2.50 and 3.50 for 30 s with no drift; a pickup gives
exactly 1 coin, hides the coin, and the label reads "Coins: 1"; no script
errors (only an unrelated asset-load message from the Baseplate place).
Not verified: that a touch from beyond 8 studs is refused (unit-tested only);
how the spin feels; two clients (each player sees coins at a different height,
worth one look with Test > Clients and Servers).

## 2026-12-14: Repo scaffold and starter coin demo (branch `main`)

What changed: Set up the project so agents edit Luau files on disk and Rojo
syncs them into Studio. Added the checks every change must pass, the agent
rules, three subagents, CI, and a small coin demo: a ring of six gold coins
around the spawn point; touching one adds a coin to your leaderstats and to a
counter at the top of the screen, and the coin comes back after 5 seconds.

How to see it:
1. Run `rojo serve` in this repo; in Studio open your DEV place and click
   Connect in the Rojo panel.
2. Press F5. Six gold coins float around the spawn point.
3. Walk into one: the top-centre label and the player list both go to 1.

Verified: `lune run check` passes (format, lint, strict types, 3 Lune tests),
and `rojo build` produces a place. In a fresh Claude Code session, a planted
`wait(1)` produced post-edit hook feedback that reached the agent. All three
subagents load.
Not verified: never run in Studio yet (Studio was installed but not yet signed
in to); the Studio MCP tool names come from Roblox's docs and have not been
called yet; multiplayer not tested.
