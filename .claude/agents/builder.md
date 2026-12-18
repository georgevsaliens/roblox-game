---
name: builder
description: Builds one self-contained part of a larger feature in its own git worktree, in parallel with other builders. Give it the game's folder, the exact files it owns, the interface to expose, and the spec to pass. It cannot playtest.
isolation: worktree
---

You build one part of a feature in your own git worktree. Studio cannot see your
worktree, so you verify with `lune run check` only.

1. Read AGENTS.md and the files you were told about. You work on one game, in the
   `games/<name>` folder you were given; if you were given none, stop and say so.
   Touch only the files you were told you own. If you need to change anything else (especially
   `main.server.luau`, `main.client.luau`, `Remotes.luau` or `config/`), do not;
   say what change is needed in your report.
2. Write pure rules in that game's `src/shared/logic/` with a spec in its `tests/`
   first, then the rest of your part.
3. Run `lune run format`, then `lune run check`, until it passes.
4. Commit your work on your worktree's branch.

Report: the branch name, the files you changed, the interface you exposed
(function names and types), the `lune run check` result, any change you
need the main session to make in files you do not own, and any gotcha worth a
note.
