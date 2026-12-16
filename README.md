<img src="assets/icon.svg" width="64" height="64" alt="">

# Roblox Game

A Roblox game built by George, his cousin, and coding agents. You describe what
you want in a chat (T3 Code / Claude Code); the agent edits Luau files here;
Rojo syncs them into Roblox Studio, where you play the result.

Where things are:

- `docs/game.md`: what the game is and how to see the current build.
- `docs/progress.md`: what was done, newest first, each with "How to see it".
- `docs/backlog.md`: what is in progress and what is next.
- `docs/decisions.md`: settled choices and why. `docs/research/` holds the background.
- `AGENTS.md`: the rules every agent follows. `CLAUDE.md` adds Claude's workflow.
- `src/`: the game code. `tests/`: tests for pure logic. `.lune/`: task scripts.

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
4. **Your DEV place.** In Studio: New > Baseplate. In the Explorer select
   Workspace, and in Properties set `UseNewLuauTypeSolver` to Enabled.
   Then File > Publish to Roblox as a private game named `DEV - <your name>`.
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

1. In a terminal in this repo: `git pull`, then `rojo serve`. Leave it running.
2. In Studio: open your DEV place, then Rojo panel > Connect.
3. Put Studio beside the chat. (Studio slows down when hidden, and agent
   screenshots go blank when it is minimised.)
4. In a chat, ask for what you want in player terms, e.g. "add a shop where
   coins buy a speed boost". The agent plans, decides on subagents, builds,
   checks, playtests through Studio, and tells you how to see it.

Studio shows whatever is checked out in this folder, so after an agent finishes
on a branch you are already looking at its work.

## Reviewing progress yourself

1. Read the agent's final message, or the newest entry in `docs/progress.md`:
   what changed, how to see it, and what was not verified.
2. Press F5 in Studio and follow "How to see it". Shift+F5 stops.
3. For anything multiplayer: Test > Clients and Servers with 2 players.
4. If it is right, merge the branch (or ask the agent to open a pull request for
   your cousin to review). If not, say what is wrong in the same chat.

## Sharing the game with testers

Testers play the published game in the Roblox app. They get no repo access and
need no Studio or setup, only a Roblox account and the Roblox app (see
`docs/decisions.md`). Publishing is always done by a human.

Once:

1. Publish your DEV place as a private game (setup step 4). A newly published
   game is playable only by you and people you give access to. Roblox may ask
   you for an age check first.
2. Give them access, one of two ways (Roblox docs, checked 2026-12-16):
   - **Early tester** (simplest if they are your Roblox friend): File > Invite
     early testers > search their name > Invite. Up to 10 friends of a similar
     age. They see a "preview" watermark.
   - **Play access** (no friendship needed): Collaborate (top right) > search
     their Roblox username > set **Play** > Save. Then on Creator Hub: your game >
     Publish settings > Manage Audience > Manage access > Playtest tab > turn on
     **Playtesters** > Save Changes.
3. On Creator Hub, fill in the game's content questionnaire (Maturity &
   Compliance). Testers under 16 cannot preview a game rated above what their
   parent allows.
4. Send them the game's link from its Creator Hub page.

Each time there is something new to show:

1. Check out `main` and let Rojo sync. Studio shows whatever branch this folder
   is on, so publishing from an agent's branch ships unfinished work.
2. File > Publish to Roblox. Testers rejoin to get the new version.
3. Join their server to play together. This is also the two-player check for
   anything multiplayer.

Testers send feedback however suits them (texts, screenshots, clips). Paste it
into a chat and ask the agent to add it to `docs/backlog.md`.

## Commands

- `lune run check`: format check, lint, strict type check, tests. CI runs the same.
- `lune run format`: fix formatting.
- `lune run test`: just the Lune tests.
- `rojo serve`: live-sync `src/` into Studio.
