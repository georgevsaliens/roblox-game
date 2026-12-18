# Progress log: the workshop

Newest first. Finished work on the tools, checks, agent rules and repo itself.
Work on a game is logged in `games/<name>/docs/progress.md`, using the same
template. One entry per finished task, written by whoever (or whichever agent)
finished it. This is where a human looks to review progress without reading code.

Template:

```markdown
## YYYY-MM-DD: <title> (branch `feat/...`)

What changed: <prose, by system: what a player sees, what the server decides>

How to see it: <numbered steps in Studio>

Verified: <lune run check / playtest scenario and result>
Not verified: <e.g. multiplayer, phones, feel>
```

## 2026-12-17: Ready to share with the cousin (branch `chore/share-repo`)

What changed: the repo is pushed to GitHub (private) so the cousin can build in it,
not only playtest.

- **Docs for people.** `README.md` is now a short landing page: what the repo is,
  what is where, and the commands. Everything a person does (setup, a normal
  session, reviewing, starting a game, sharing with testers) moved to a new
  `CONTRIBUTING.md`, which adds getting the repo from GitHub, a note for agents
  other than Claude Code, and "Working together": one branch per task from an
  up-to-date `main`, merged through a pull request.
- **Rules.** `AGENTS.md` and `CLAUDE.md` now say to branch from an up-to-date
  `main` and that work reaches `main` only through a pull request, opened when the
  human asks. Recorded in `docs/decisions.md`; the testers decision now says the
  cousin builds and has the repo.
- **Less to dig through.** The raw research notes behind the two reports in
  `docs/research/` are gone. They stay in Git history:
  `git log --oneline -- docs/research/notes` shows the commits that hold them.
- **Studio tool permissions.** `.claude/settings.json` allowed a Studio MCP tool
  called `skill` that no longer exists; it now allows `list_roblox_skills`,
  `get_roblox_skill` and `get_best_practices`, which Studio tells every agent to
  call first.

How to see it: open github.com/georgevsaliens/roblox-game while signed in as
George. The front page shows the README; `CONTRIBUTING.md` sits beside it.

Verified: `lune run check` passes. No code changed. CI ran for the first time and
passed on both pull requests (#1 `chore/many-games`, #2 this branch).
Not verified: that the cousin can follow `CONTRIBUTING.md` from a fresh machine.

## 2026-12-16: One repo for every game (branch `chore/many-games`)

What changed: the repo used to be one game. Now each game is a folder in `games/`
with its own code, tests, docs and Rojo project file, and the tools and rules at
the top serve all of them.

- **Bullseye Bay** moved to `games/bullseye-bay/`. Its code did not change. Its
  progress log, backlog and decisions moved with it; what is left in the root
  `docs/` is about the tools and the repo.
- **Scripts.** `lune run check`, `format` and `test`, the post-edit hook and CI now
  cover every game. The hook also stops an agent that writes code to the old
  `src/` or `tests/` at the root, where Rojo would never pick it up.
- **New games.** `lune run new-game <name> <placeId>` copies `template/`, a blank
  game that the checks cover too.
- **Rules.** `AGENTS.md`, `CLAUDE.md`, the subagents and the README first ask which
  game a request is about. The playtester only uses the Studio window whose place
  ID it was given.
- **Stale copies removed.** Five leftover agent worktrees and eleven merged
  branches (each an old copy of the repo); and the setup plan at the end of
  `docs/research/Agentic Roblox game development.md`, which held an outdated copy of
  the rules and an instruction to scaffold the repo that way. Both research reports
  now say at the top that they are background, not instructions.

How to see it:

1. In a terminal in this repo: `rojo serve games/bullseye-bay`. (Plain `rojo serve`
   now fails with "no project file was found".)
2. In Studio, with First Game Test open: Rojo panel > Connect, then F5. Bullseye Bay
   plays as before.

Verified: `lune run check` passes (25 tests). A place built before and after the
move holds the same 52 scripts with identical source. A type error, a deprecated
call and a failing test, planted one at a time, each failed the check, in the
template as well as the game. Through the Edit and Write tools, a planted `wait(1)`
and a file written to the root `src/` both produced hook feedback that reached the
agent. A scratch game made with `new-game` passed the check and built, and left
nothing in `games/` after switching to a branch without it. `new-game` refuses a
place ID another game uses. `luau-reviewer` found the leftover-folder bug and several
stale lines in the docs; all were fixed.
Not verified: syncing from the new folder into Studio (a human runs `rojo serve`),
and CI, which has never run because nothing has been pushed to GitHub.

## 2026-12-14: Coins spin and bob; server checks reach

(The coin demo no longer exists; Bullseye Bay replaced it on 2026-12-16.)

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

(The repo held one game at its root then. Both that layout and the demo are gone.)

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
