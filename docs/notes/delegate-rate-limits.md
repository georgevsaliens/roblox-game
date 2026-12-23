description: A delegated builder reported as failed on a usage limit may still be running and resume after the reset; never start a retry in its worktree
type: gotcha

When a delegated builder hits its provider's usage limit, the orchestrator can
report the task as failed while the session itself is only paused. Once the
limit resets, it carries on in the same worktree and branch.

On 2026-12-18 two Ravenhold builders (castle walls, outside) were reported
failed, and retries were started in their worktrees. The originals were still
working, and one retry overwrote a file the original's other new files
depended on. Both retries noticed and stood down.

Before relaunching a builder that "failed":

1. Look at its worktree: `git -C <worktree> log -1` and `git -C <worktree> status`.
   Uncommitted edits with recent times mean it is probably still alive.
2. Read its thread. If it is busy, let it finish and start nothing.
3. If it really stopped, cancel the old task first, then start the retry,
   telling it to continue from the old branch and its uncommitted files.
