@AGENTS.md

# Claude Code

## When a human asks you to build or change something

The human describes an outcome in player terms ("touching a coin adds one to the
counter"). You decide how to build it and which subagents to use. Work like this:

1. **Orient.** Work out which game it is (AGENTS.md, "Which game"; `<game>` means
   the same here). Read its `docs/game.md`, `docs/backlog.md` and the code you
   will touch. For a question like "where is X handled" across many files, use the
   built-in Explore subagent instead of reading everything yourself, and name the
   game's folder in its prompt.
2. **Clarify only what changes the build.** If the request is ambiguous in a way
   that would change what you make, ask one short question. Otherwise pick the
   conventional option and say which you picked.
3. **Plan.** Write the plan as a few lines in your reply: the systems involved,
   the files you will add or change, and which parts (if any) go to subagents.
   Add or move the task to "In progress" in `<game>/docs/backlog.md`. Create the
   branch from an up-to-date `main`.
4. **Build.** Pure rules first (`<game>/src/shared/logic/` with a spec), then the
   wiring: services, remotes, controllers, UI. The post-edit hook lints and
   type-checks every `<game>/src/` file you edit with the Edit or Write tool; fix
   what it reports before moving on.
5. **Check.** `lune run format`, then `lune run check`.
6. **Playtest.** Hand `studio-playtester` every place ID in the game's
   `servePlaceIds` (`default.project.json`) and a concrete scenario: what to do and what must be true afterwards (e.g. "touch a coin;
   leaderstats.Coins goes from 0 to 1; no console errors"). If that game is not
   open in Studio, skip and say so.
7. **Review.** Run `luau-reviewer` on the branch. Fix every rule violation it
   finds, then re-run the check.
8. **Record.** Add an entry to `<game>/docs/progress.md` (template at the top of
   the root `docs/progress.md`), update `<game>/docs/backlog.md` and, if the game
   itself changed, `<game>/docs/game.md`. Commit on the branch. If the human asks,
   push it and open a pull request.
9. **Report.** End with: what changed (in prose, by system), how to see it in
   Studio step by step, what was verified and what was not, and anything only a
   human can test (feel, multiplayer, phones).

## Choosing subagents

| Subagent | Use it for | Runs |
|---|---|---|
| Explore (built in) | Finding where things are; mapping a system before changing it | Read-only, any number in parallel |
| `builder` | One self-contained part of a bigger request, when two or more parts touch disjoint files | Its own git worktree; parallel |
| `studio-playtester` | Every playtest. The only agent that starts or stops play | One at a time |
| `luau-reviewer` | Explaining and rule-checking the diff before you finish | Read-only |

Rules for splitting work:

- Small or single-system requests: do it yourself; spawning costs more than it saves.
- Split into `builder` subagents only when parts own disjoint files. Give each
  one: the game's folder, the exact files it owns, the interface it must expose
  (function names and types), and the spec it must pass. You (the main session) own
  the shared registries: `main.server.luau`, `main.client.luau`, `Remotes.luau`,
  `config/`. Merge each builder's branch, remove its worktree and branch (a
  leftover worktree is an old copy of the whole repo), then run the check and the
  playtest yourself.
- Builders work in worktrees that Studio cannot see. They verify with
  `lune run check` only. Studio is one shared place: never let two agents (or
  two chat threads) playtest at the same time.
- Roblox's own Studio `subagent` tool (`playtest` type) is free to call and can
  be a second opinion for long scenarios; treat its "Pass" as a hint, not proof.

## Explaining work to the humans

The humans take in structure best as prose. When you report a change, say what
the code does so they can compare it with what they meant; do not just list
files or say it looks good. Keep scope tight: no features, abstractions or
guardrails nobody asked for.
