---
description: Only one agent drives Studio at a time; parallel agents work in Git worktrees and verify with lune run check only
type: decision
---

Studio holds one place per window, and `rojo serve` syncs one game. Parallel agents
work in Git worktrees on the parts that need no Studio, and verify with
`lune run check`; one agent starts and stops play. A branch covers the whole repo,
so two chats editing at once on one machine need a worktree each, even for
different games.
