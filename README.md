<img src="assets/icon.svg" width="64" height="64" alt="">

# Roblox games

Every Roblox game made by George, a cousin and their coding agents, in one repo.
You describe what you want in a chat (T3 Code / Claude Code); the agent edits Luau
files here; Rojo syncs them into Roblox Studio, where you play the result.

Each folder in `games/` is one game, with everything about it inside:

- `docs/game.md`: what the game is and how to see the current build.
- `docs/progress.md`: what was done, newest first, each with "How to see it".
- `docs/backlog.md`: what is in progress and what is next.
- `docs/decisions.md`: settled choices about that game, and why.
- `src/`: the game code. `tests/`: tests for its pure logic.
- `default.project.json`: tells Rojo what to sync, and which Roblox places it may
  sync into.

Shared by all of them, at the top:

- `AGENTS.md`: the rules every agent follows. `CLAUDE.md` adds Claude's workflow.
- `docs/`: the same progress, backlog and decisions files, for the tools and the
  repo itself. `docs/research/` holds dated background reading.
- `.lune/`: task scripts. `template/`: the blank game that new games start from.

## Start a new game

1. In Studio: New > Baseplate. In the Explorer select Workspace, and in Properties
   set `UseNewLuauTypeSolver` to Enabled. Then File > Publish to Roblox as a new,
   private game.
2. Copy its place ID: the number in the game's URL
   (`roblox.com/games/<place ID>/...`).
3. In a chat: "Start a new game called coin-rush, place ID 123456. The idea is ...".
   The agent runs `lune run new-game coin-rush 123456`, which creates
   `games/coin-rush/`, and writes the idea into its docs.
4. In a terminal in this repo: `rojo serve games/coin-rush`. In Studio: Rojo panel >
   Connect, then F5. The Output window shows "[server] started".

## Setup on a new machine (once)

Studio runs on macOS and Windows only.

1. **Roblox Studio.** Mac: `brew install --cask robloxstudio`, or download from
   create.roblox.com. Windows: download from create.roblox.com. Open it and sign in.
2. **Rokit** (installs the pinned tools).
   Mac: `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash`,
   then open a new terminal.
   Windows: download the latest `rokit-*-windows-x86_64.zip` from
   github.com/rojo-rbx/rokit/releases, unzip it, and run `.\rokit.exe self-install`.
3. **Tools and the Studio plugin.** In this repo: `rokit install`, then
   `rojo plugin install`. Restart Studio.
4. **Your own place for each game you work on** (skip this if the game's place is
   already yours). Two people must not sync code into the same place. In Studio:
   New > Baseplate, set `UseNewLuauTypeSolver` as above, then File > Publish to
   Roblox as a private game named `DEV - <game> - <your name>`. Add its place ID to
   `servePlaceIds` in that game's `default.project.json`.
5. **Let agents see Studio.** In Studio: Assistant > ... > Manage MCP Servers >
   turn on "Enable Studio as MCP server". This repo's `.mcp.json` already points
   Claude Code at it on a Mac. On Windows, run once in this repo:
   `claude mcp add --scope local --transport stdio Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`
6. **Trust the repo once.** Claude Code ignores this repo's hooks, permissions
   and MCP server until you trust the folder. In a terminal in this repo run
   `claude`, accept the trust prompt, approve the `Roblox_Studio` server, then
   quit. Restart T3 Code so it picks up the tools.
   In a new chat, `/mcp` should list `Roblox_Studio` as connected while Studio
   is open.
7. **Check it all works:** `lune run check` should end with "All checks passed".

## Every session

1. In a terminal in this repo: `git pull` (once the repo has been pushed to
   GitHub), then `rojo serve games/<name>` for the
   game you want to work on. Leave it running.
2. In Studio: open your place for that game, then Rojo panel > Connect.
3. Put Studio beside the chat. (Studio slows down when hidden, and agent
   screenshots go blank when it is minimised.)
4. In a chat, name the game and ask for what you want in player terms, e.g. "in
   bullseye-bay, add a shop where points buy a speed boost". The agent plans, decides on subagents, builds,
   checks, playtests through Studio, and tells you how to see it.

Studio shows whatever is checked out in this folder, so after an agent finishes
on a branch you are already looking at its work.

To switch games, stop `rojo serve` (Ctrl+C), start it with the other folder, and
connect from the other game's place. Rojo refuses to sync a game into a place that
is not in its `servePlaceIds`. To run two at once, give the second its own port
(`rojo serve games/<name> --port 34873`) and type that port in its Rojo panel.

A branch covers the whole repo, so two chats that edit at the same time need a
worktree (a second checkout of the repo) each, even for different games. To play
what a worktree holds, run `rojo serve` from inside that worktree.

## Reviewing progress yourself

1. Read the agent's final message, or the newest entry in the game's
   `docs/progress.md`: what changed, how to see it, and what was not verified.
2. Press F5 in Studio and follow "How to see it". Shift+F5 stops.
3. For anything multiplayer: Test > Clients and Servers with 2 players.
4. If it is right, merge the branch, or ask the agent to. If not, say what is wrong
   in the same chat.

## Sharing a game with testers

Testers play the published game in the Roblox app. They get no repo access and
need no Studio or setup, only a Roblox account and the Roblox app (see
`docs/decisions.md`). Publishing is always done by a human.

Once:

1. Publish the game's place, if it is not published yet ("Start a new game", step
   1). A newly published game is playable only by you and people you give access
   to. Roblox may ask you for an age check first.
2. Add them as **early testers**. This is the only way in while the game has no
   content rating. In Studio: Collaborate (top right) > **Early testers** tab > add
   them > Save > Copy link, and send them that link. Up to 10 people. Being on the
   Collaborators list with **Play** access is something else, and does not let
   anyone into an unrated game.
3. If the link does not work for them, check each of these (Roblox's list, read
   2026-12-17):
   - They are your Roblox friend. If you are 18 or over and they are under 16, you
     must be Trusted Friends.
   - You and they have both done Roblox's age check.
   - They are signed in to the account you added. To anyone signed out, the link
     shows a page called "Title Unavailable".
   - "Preview game" is on in their account settings, and their content settings or
     a parent are not blocking the game.

For more than 10 testers, or people who are not your friends, use **Play** access.
It also needs the content questionnaire finished on Creator Hub (your game >
Audience > Maturity & Compliance), and **Playtesters** turned on (Publish settings >
Manage Audience > Manage access > Playtest tab > Save Changes).

If File > Publish ever asks whether the game has age-restricted content, stop:
answering that and pressing Publish releases the game to the public.

Each time there is something new to show:

1. Check out `main` and let Rojo sync the game. Studio shows whatever branch this
   folder is on, so publishing from an agent's branch ships unfinished work.
2. File > Publish to Roblox. Testers rejoin to get the new version.
3. Join their server to play together. This is also the two-player check for
   anything multiplayer.

Testers send feedback however suits them (texts, screenshots, clips). Paste it
into a chat and ask the agent to add it to that game's `docs/backlog.md`.

## Commands

- `lune run check`: format check, lint, strict type check and tests, for every
  game. CI runs the same.
- `lune run format`: fix formatting.
- `lune run test`: just the Lune tests.
- `lune run new-game <name> <placeId>`: create a blank game in `games/<name>/`.
- `rojo serve games/<name>`: live-sync that game's code into Studio.
