---
description: Where project memory lives: AGENTS.md holds only instructions; game.md, backlog.md and notes hold state; the pull request holds the change report
type: decision
---

Anything another person or a later session needs goes into the repo, not into chat
or a personal agent memory, which nobody else can see.

- `AGENTS.md` holds only instructions that do not go out of date, so a fresh
  agent's context stays short and current.
- Each game's `game.md` says what exists now; `backlog.md` files hold tasks.
- Notes hold decisions and gotchas, one topic per file with a `description:` line,
  so an agent lists the descriptions and reads only what bears on its task.
- Tasks stay in `backlog.md` files rather than GitHub Issues, so they travel with
  the code.

Until 2026-12-17 every change also added an entry to a `progress.md` log. With two
people that file would conflict on every merge, and it repeated the pull request.
Now each commit message carries the change report, the pull request description
reuses it, and Git history is the log.
