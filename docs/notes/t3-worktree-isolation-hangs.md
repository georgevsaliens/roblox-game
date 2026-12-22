---
description: T3 Code's delegate_task with isolation "worktree" can hang in "preparing" for ever (seen 2026-12-21, T3 Code 0.1.16); check that builders really started
type: gotcha
---

- Seven delegates in a row made their worktree and then sat in status
  `preparing` ("Starting setup script") without ever starting, for up to 95
  minutes, and nothing reported an error. Delegates with `isolation: "shared"`
  started at once.
- After launching builders, check within a minute that they are running
  (`t3_thread_wait` shows the status; a branch or commit appears), not only that
  the launch succeeded.
- What worked instead: Claude Code's own `builder` subagents with
  `isolation: "worktree"`, and shared delegates that each own different files
  and commit only their own paths.
