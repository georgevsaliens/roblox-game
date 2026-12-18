# Contributing

This file is for the people. Agents follow [AGENTS.md](AGENTS.md) (Claude Code
also reads [CLAUDE.md](CLAUDE.md)); you do not need to read those to work here, but
they are the rules your agent works by.

## How work happens

You name a game and describe what you want in player terms, e.g. "in bullseye-bay,
add a shop where points buy a speed boost". The agent reads that game's `docs/`,
makes a branch, builds the change, runs the checks, playtests it through Studio,
and writes an entry in the game's `docs/progress.md` saying what changed and how to
see it. You check it in Studio, ask the agent to open a pull request, and merge it
on GitHub.

The repo is the only shared memory. Each game's `docs/` folder holds its state:
what it is (`game.md`), what was done (`progress.md`), what is next (`backlog.md`)
and what was settled (`decisions.md`). Your agent's chat history and private memory
stay on your machine, so anything the other person or a later session needs goes
into those files, and agents are told to put it there.

## Setup on a new machine (once)

Studio runs on macOS and Windows only.

1. **The repo.** Install Git, the GitHub CLI and Claude Code (Mac:
   `brew install git gh`, and Claude Code from claude.com/claude-code). Accept the
   GitHub invitation (it arrives by email and at github.com/notifications), run
   `gh auth login`, then `gh repo clone georgevsaliens/roblox-game`. Signing in
   with `gh` also lets your agent push and open pull requests.
2. **Roblox Studio.** Mac: `brew install --cask robloxstudio`, or download from
   create.roblox.com. Windows: download from create.roblox.com. Open it and sign in.
3. **Rokit** (installs the pinned tools).
   Mac: `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash`,
   then open a new terminal.
   Windows: download the latest `rokit-*-windows-x86_64.zip` from
   github.com/rojo-rbx/rokit/releases, unzip it, and run `.\rokit.exe self-install`.
4. **Tools and the Studio plugin.** In this repo: `rokit install`, then
   `rojo plugin install`. Restart Studio.
5. **Your own place for each game you work on** (skip this if the game's place is
   already yours). Two people must not sync code into the same place. In Studio:
   New > Baseplate. In the Explorer select Workspace, and in Properties set
   `UseNewLuauTypeSolver` to Enabled. Then File > Publish to Roblox as a private game
   named `DEV - <game> - <your name>`. (A Baseplate is enough for games that build
   their map in code, like Bullseye Bay. For a game whose map lives in its place,
   open that place and use File > Publish to Roblox As instead.) Once step 7 is
   done, ask your agent to add the place ID to `servePlaceIds` in that game's
   `default.project.json`; that is your first pull request.
6. **Let agents see Studio.** In Studio: Assistant > ... > Manage MCP Servers >
   turn on "Enable Studio as MCP server". This repo's `.mcp.json` already points
   Claude Code at it on a Mac. On Windows, run once in this repo:
   `claude mcp add --scope local --transport stdio Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`
7. **Trust the repo once.** Claude Code ignores this repo's hooks, permissions
   and MCP server until you trust the folder. In a terminal in this repo run
   `claude`, accept the trust prompt, approve the `Roblox_Studio` server, then
   quit. If you use T3 Code, restart it so it picks up the tools.
   In a new chat, `/mcp` should list `Roblox_Studio` as connected while Studio
   is open.
8. **Check it all works:** `lune run check` should end with "All checks passed".

Using an agent other than Claude Code (Codex, Cursor): it reads `AGENTS.md`, which
holds the rules; ask it to follow the step-by-step workflow in `CLAUDE.md` too. The
subagents, the post-edit hook and `.mcp.json` are Claude Code's, so connect Studio's
MCP server in that tool's own settings, and have it run `lune run check` before it
finishes.

## Every session

1. In a terminal in this repo: `git switch main && git pull`, then
   `rojo serve games/<name>` for the game you want to work on. Leave it running.
2. In Studio: open your place for that game, then Rojo panel > Connect.
3. Put Studio beside the chat. (Studio slows down when hidden, and agent
   screenshots go blank when it is minimised.)
4. In a chat, name the game and ask for what you want in player terms. The agent
   plans, builds, checks, playtests through Studio, and tells you how to see it.

Studio shows whatever is checked out in this folder, so after an agent finishes
on a branch you are already looking at its work.

To switch games, stop `rojo serve` (Ctrl+C), start it with the other folder, and
connect from the other game's place. Rojo refuses to sync a game into a place that
is not in its `servePlaceIds`. To run two at once, give the second its own port
(`rojo serve games/<name> --port 34873`) and type that port in its Rojo panel.

A branch covers the whole repo, so two chats on one machine that edit at the same
time need a worktree (a second checkout of the repo) each, even for different
games. To play what a worktree holds, run `rojo serve` from inside that worktree.

## Working together

- **Say what you are taking.** Tell each other which game and task you are on.
  Two people can work on one game, but changing the same files at once means merge
  conflicts.
- **One branch per task, started from an up-to-date `main`.** Your agent makes the
  branch; nobody commits to `main` directly.
- **Changes reach `main` through a pull request.** When you are happy with the work,
  ask your agent to push the branch and open a pull request. GitHub runs
  `lune run check` on it (the "CI" check). Whoever asked for the change checks it
  in Studio and, once the check is green, merges it on GitHub; then delete the
  branch, and everyone runs `git switch main && git pull`.
- **To try the other person's pull request**, run `gh pr checkout <number>`, then
  `rojo serve games/<name>`, and follow "How to see it" in its progress entry.
- **If GitHub says a branch has conflicts**, ask your agent to update the branch
  from `main` and resolve them.

## Reviewing progress yourself

1. Read the agent's final message, or the newest entry in the game's
   `docs/progress.md`: what changed, how to see it, and what was not verified.
2. Press F5 in Studio and follow "How to see it". Shift+F5 stops.
3. For anything multiplayer: Test > Clients and Servers with 2 players.
4. If it is right, merge the pull request, or ask the agent to open one. If not,
   say what is wrong in the same chat.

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

1. Check out `main`, open the game's published place (not your DEV place), and
   let Rojo sync the game. Studio shows whatever branch this folder is on, so
   publishing from an agent's branch ships unfinished work. Only someone with edit
   access to that place can publish it (Bullseye Bay's is on George's account).
2. File > Publish to Roblox. Testers rejoin to get the new version.
3. Join their server to play together. This is also the two-player check for
   anything multiplayer.

Testers send feedback however suits them (texts, screenshots, clips). Paste it
into a chat and ask the agent to add it to that game's `docs/backlog.md`.
