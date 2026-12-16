# Sync code with Rojo, playtest through MCP

> **Background only, researched 2026-12-13; not instructions.** The rules in force
> are `AGENTS.md` and `docs/decisions.md`, and they win wherever this differs. The
> report's last section, a setup plan for a repo holding one game, was carried out
> on 2026-12-14 and then removed here because its layout, rules and commands no
> longer match the repo.

As of December 2026, most people building Roblox games with coding agents use the same two-part setup. **Game scripts live as `.luau` files on disk.** The agent edits them with its ordinary file tools, and a sync tool pushes them into Studio. That tool is either the community standard, Rojo 7.7.1, or Roblox's own Script Sync, fully released in June 2026. **Studio's built-in MCP server, shipped in March 2026, does everything else.** Through it the agent can start and stop playtests, read the Output window, run Luau inside the live server or client, simulate input and take screenshots.

For George, running Claude Code locally inside T3 Code on an Apple Silicon Mac, the right setup has these parts:

- **Rojo in Roblox's "partially managed" mode.** Git owns the code and the Roblox place owns the map.
- **A Rokit-pinned toolchain** of StyLua, selene, luau-lsp and Lune, with strict Luau throughout.
- **The built-in MCP server, registered by hand.** On this machine, T3 Code's Claude Code keeps its config in `~/.claude2`, so Studio's one-click connect can't be trusted to reach it.
- **A short AGENTS.md** that CLAUDE.md imports.

Testing should come in layers so that most checks never touch Studio. A lint and type-check hook runs after each edit, Lune unit tests cover pure game rules, and the agent then runs one playtest through MCP. George's own F5 and two-client F7 sessions are for game feel and multiplayer replication, which is where AI-built games most often break. Subagents are worth using for reading, reviewing and logic that doesn't need Studio. But Studio holds a single shared state, so only one agent at a time should drive it.

The cousins should share three things: a Roblox group, a GitHub repo with PR review and CI, and a Team Create place where they build the world together. Each of them syncs code only into their own personal place. A cousin on Windows can copy the setup exactly; a cousin on Linux can't run Studio at all. Roblox's 2026 age checks gate Team Create, and whoever owns the group must meet the publishing requirements, so settle both first.

## Agentic Roblox work settled on files for code and MCP for everything else

The biggest change of 2026 is that Roblox opened Studio to outside agents itself. **Studio gained a built-in MCP server on 5 March 2026** ([DevForum: Built-in MCP server](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)). In April Roblox archived its open-source `studio-rust-mcp-server`, whose README now points to the built-in one ([GitHub: Roblox/studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server)). The built-in server talks over stdio only and ships inside Studio; on a Mac it is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. It offers one-click "Quick connect" for Claude Code, Codex CLI, Cursor, Gemini CLI and others. It exposes **about 35 tools**, which:

- read, search and edit scripts
- walk and inspect the instance tree
- run Luau in the Edit, Server or Client data model
- start and stop playtests and read the console
- take screenshots and video
- simulate keyboard, mouse and character movement
- call Roblox's mesh, material, animation and avatar generators
- run two built-in subagents, `explore` and `playtest`

([Roblox Docs: Studio MCP](https://create.roblox.com/docs/studio/mcp)). Uptake was fast. **44% of the top 1,000 creators used Roblox Assistant or third-party tools through MCP** between 6 March and 7 April 2026 ([Roblox newsroom](https://about.roblox.com/newsroom/2026/04/roblox-studio-going-agentic)). Roblox's in-Studio Assistant and an outside agent such as Claude Code now use the same tools. Assistant adds a planning mode and a Playtest Agent that runs on a separate model "so it doesn't use your tokens" ([DevForum: Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)).

MCP did not replace files. Developers keep scripts as files on disk because that is cheaper and fits Git. One developer estimated that sending script edits through MCP costs **about four times** as much as syncing files ([DevForum, 19 Mar 2026](https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258)). Third-party guides boil the pattern down to "Rojo for code, MCP for everything else" ([vi3w.in](https://vi3w.in/guides/roblox-mcp-vs-rojo)).

Roblox's own "Build with a coding harness" page prescribes the same hybrid, using its first-party Script Sync. You save the place, sync ServerScriptService, ReplicatedStorage and StarterPlayerScripts to a repo folder, and connect the editor over MCP. MCP then covers "what Script Sync cannot, such as StarterGui and StarterPack" ([Roblox Docs: Build with a coding harness](https://create.roblox.com/docs/ai/coding-harness)). Two sync tools dominate:

- **Rojo 7.7.1** (1 October 2026) is the community standard, and Roblox's docs recommend it whenever Git is the source of truth ([Rojo changelog](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md); [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)).
- **Script Sync** reached full release on 17 June 2026 ([DevForum: Script Sync full release](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)).

Community MCP servers have become niche:

- The popular boshyxd server was archived in June 2026.
- Its Chrrxs fork survives by offering what the built-in server lacks: breakpoints, profiler captures and multi-client playtests ([GitHub: Chrrxs/robloxstudio-mcp](https://github.com/Chrrxs/robloxstudio-mcp)).
- A paid bridge, Hawknet, drew DevForum criticism for obfuscated plugin code, an unsigned executable and leaked OAuth credentials ([DevForum, Jan 2026](https://devforum.roblox.com/t/we-built-a-full-game-with-2-people-using-ai-in-studio-heres-the-tool/4308613)).

Around this core sits a fast-growing but immature kit. Several "agent-ready" GitHub templates appeared between September and December 2026, and they independently settle on the same stack. That stack is Rojo, a toolchain pinned with Rokit, strict Luau, StyLua, selene and luau-lsp, offline tests run in Lune, and an AGENTS.md that CLAUDE.md imports ([GitHub: atdasu/rojo](https://github.com/atdasu/rojo); [GitHub: frrazer/roblox-game-boilerplate](https://github.com/frrazer/roblox-game-boilerplate/tree/master)). One of them runs selene and luau-lsp in a Claude Code hook after every Luau edit, and ships a read-only reviewer agent ([GitHub: JashanMaan28/roblox-agent-kit](https://github.com/JashanMaan28/roblox-agent-kit)). The largest Claude Code skill pack, EL4CTEO/roblox-skills, has 23 skills checked against Studio 0.748 ([GitHub: EL4CTEO/roblox-skills](https://github.com/el4cteo/roblox-skills)). Roblox also publishes an `llms.txt` that opens with "For Code Agents: Start Here", plus a machine-readable list of deprecated APIs ([Roblox Docs: llms.txt](https://create.roblox.com/docs/llms.txt)). Most of these templates are weeks old and have few or no stars. Copy their patterns; don't depend on them.

The evidence on results points to one lesson: **checking the agent's work, not generating it, is the bottleneck.** Roblox's Q3 2026 shareholder letter says two top-20 games were "created almost entirely with AI" and that over 80% of the top 100 used AI tools ([GuruGamer](https://gurugamer.com/pc-console/roblox-shareholder-letter-highlights-massive-ai-adoption-in-top-games-27517)). An analyst notes that those figures measure inputs, not results ([FourWeekMBA](https://fourweekmba.com/ai-roblox-ai-tool-build-made-70000-games-as-users-fell-9/)). Roblox's own benchmark for agents working in Studio is OpenGameEval. Its top model, Claude Fable 5, scores **50.34% on the expanded task set and 64.67% on debugging**. That is first place, and it still fails about half the tasks; the leaderboard's column labels are also ambiguous ([GitHub: OpenGameEval leaderboard](https://github.com/Roblox/open-game-eval/blob/main/LLM_LEADERBOARD.md)).

The best-documented build is a tower-defence game made with Assistant alone. Its single-player logic came together fast, but multiplayer broke: towers showed up for one client and were missing for another. The author concluded that vibe coding "shifts the skill, it doesn't remove it" ([Cognito Coding](https://cognitocoding.com/blog/vibe-coding-a-roblox-game-with-ai)). Reports agree on the usual agent mistakes ([DEV: kelvaro](https://dev.to/kelvaro/luau-patterns-i-keep-re-explaining-to-my-ai-assistant-and-how-i-stopped-3a8k)):

- the deprecated `wait`, `spawn` and `delay`
- RemoteEvent handlers that trust the client
- ModuleScripts assumed to share state between client and server
- connections that are never disconnected (leaks)
- invented APIs
- a duplicate data or inventory system written in a later session

Roblox's security page adds subtler ones. For example, NaN passes a `typeof(x) == "number"` check and every range check after it ([Roblox Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)).

## Rojo beats Script Sync once Git and an agent share the code

Both sync tools put agent edits into Studio within moments. They differ in which side is authoritative, and that decides how they behave under Git.

| | Rojo 7.7.1, partially managed | Studio Script Sync |
|---|---|---|
| Source of truth for code | The files in Git | The place; the files are a synced copy |
| What syncs | Scripts, folders, and instances described in text (`.model.json`, `.meta.json`, `.rbxmx`) | Only Script, LocalScript, ModuleScript and Folder |
| Configuration | `default.project.json`, which the agent can read | Studio settings only |
| Conflicts | Disk wins; Studio-side edits to managed scripts get overwritten | One all-or-nothing "Keep Studio" or "Keep Disk" choice |
| Headless build for tests and CI | `rojo build`, `rojo sourcemap` | None |
| What `x.client.luau` becomes | LocalScript | Script with RunContext Client |
| Roblox's suggested fit | Several programmers merging through Git | Fewer than five creators, one place |

Sources: [Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync), [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows), [Rojo sync details](https://rojo.space/docs/v7/sync-details/), [RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio).

Script Sync has a real case. It needs no configuration, it works with Team Create, and it is what Roblox's own coding-harness page uses. A two-person team also falls inside Roblox's "fewer than five creators" tier. But three things tip a project that uses both Git and an agent toward Rojo.

**First, which side wins.** Under Rojo, disk is authoritative, so the agent never meets a Studio-side conflict dialog. Script Sync's Keep Studio / Keep Disk choice applies to everything at once. Its docs also warn that scripts carrying attributes or tags are mishandled in a way that "can lead to data loss" ([Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync)).

**Second, how merges spread.** Under Script Sync, "merging a Git branch doesn't update the place for the rest of the team" ([Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync)). That matters the first time the cousin merges a pull request. Under Rojo, whoever connects to a place pushes exactly the code they have checked out.

**Third, tooling.** `rojo sourcemap` lets luau-lsp type-check the whole project from a terminal, and `rojo build` produces the place file that headless test runners need. Roblox's own docs say Rojo is the better choice when the whole project should live in version control.

Rojo has costs too. It takes more setup. Its live Studio-to-disk sync is still experimental, so anything edited in Studio inside a Rojo-managed folder is lost at the next sync. One DevForum user reported Rojo deleting scripts he wasn't working on ([DevForum: Vibe Code City thread](https://devforum.roblox.com/t/vibe-code-city-a-plugin-for-professional-vibe-coders/4571091)).

The defence is Roblox's "partially managed" pattern. Rojo owns only named code folders, and each of them sets `$ignoreUnknownInstances` so Rojo never deletes content made in Studio. The map, terrain and hand-built models stay in the place ([Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo); [Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)). The suffix row in the table is a trap: an agent that has read the Script Sync docs will make a Script where Rojo expects a LocalScript. So the Rojo mapping goes into AGENTS.md.

For the toolchain, Roblox recommends Rokit, which pins exact tool versions in `rokit.toml` so every machine installs the same ones ([Roblox Docs: External tools](https://create.roblox.com/docs/projects/external-tools.md)). Homebrew ships Rojo but not Rokit. A second Rojo binary on PATH invites a mismatch between the CLI and Studio plugin versions, which Roblox lists as a cause of sync failures ([Homebrew: rojo](https://formulae.brew.sh/formula/rojo); [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)).

One timing detail matters this week. **luau-lsp 1.71.0, released 13 December 2026, makes `luau-lsp analyze` use Luau's new type solver by default** ([luau-lsp releases](https://github.com/JohnnyMorganz/luau-lsp/releases)). Studio, by contrast, keeps strict-mode scripts on the old solver unless the place sets `Workspace.UseNewLuauTypeSolver`, and Roblox has promised the old solver only "through 2026" ([DevForum: New Type Solver general release](https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991)). Turning the new solver on in the place makes the agent's terminal and Studio report the same errors.

Library choices follow one principle: keep everything visible to the type checker.

- **Framework: none.** Knit, long the default framework, has been archived since July 2024 ([GitHub: Knit](https://github.com/Sleitnick/Knit)). The community default is now plain ModuleScripts arranged as server "services" and client "controllers", started by a small hand-written loader ([DevForum: Life after Knit](https://devforum.roblox.com/t/life-after-knit-should-i-use-it-is-it-outdated-how-to-move-on/3605691)). luau-lsp can follow its explicit `require` calls.
- **Player data: ProfileStore.** It is the standard wrapper and adds session locking against item duplication ([GitHub: ProfileStore](https://github.com/MadStudioRoblox/ProfileStore)). Studio's DataStore writes fail with error 403 until API access is enabled for the place ([Roblox Docs: Data store limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)).
- **UI: written in code.** The agent can read and diff it, which it can't do with UI built in Studio. React-lua has the most training data behind it but last released in December 2024. Vide is the best maintained, at 0.4.1 in July 2026 ([GitHub: react-lua](https://github.com/jsdotlua/react-lua); [GitHub: Vide](https://github.com/centau/vide)).
- **Language: Luau, not TypeScript.** roblox-ts has advocates who say AI tools do better in TypeScript ([Last Level Studios](https://lastlevel.pages.dev/blog/why-we-use-typescript-instead-of-luau)). That is one studio's anecdote, and every Roblox-side surface the agent touches speaks Luau: MCP's `execute_luau`, Studio's error messages and the docs.

## Four test layers keep Studio out of most loops

Studio is the slowest and most stateful part of the loop. Nothing documents whether file edits reach scripts that are already running in a playtest. The safe assumption is to stop (Shift+F5) and start again (F5) after each change ([Roblox Docs: Testing modes](https://create.roblox.com/docs/studio/testing-modes)). So the efficient loop moves as many checks as possible to layers that never open Studio, and keeps Studio for what only Studio can show.

**Layer 1 is static checking, after every edit.**

- StyLua checks formatting.
- selene, set to Roblox's standard library, catches deprecated globals.
- `luau-lsp analyze` reads a Rojo sourcemap and reports strict type errors.

These run in seconds and return exit codes, so they suit a hook and CI. Luau's built-in lints include DeprecatedGlobal, DeprecatedApi and UnknownGlobal ([Luau docs: Linting](https://luau.org/lint)). Strict types turn a hallucinated property into an immediate error the agent fixes on its own.

**Layer 2 is pure logic tested in Lune.** Keep game rules in modules that never touch `game` or Instances: economy maths, inventory operations, a round state machine. Test them with `lune run test` ([GitHub: dinoderek/rob](https://github.com/dinoderek/rob); [GitHub: atdasu/rojo](https://github.com/atdasu/rojo)). The limit is real. Lune's Luau "differs noticeably from Roblox's" ([DevForum: LuneTest](https://devforum.roblox.com/t/lunetest-test-your-roblox-game-from-the-terminal/4914875)), and Lune's maintainers say running full games is not its purpose ([GitHub: Lune](https://github.com/lune-org/lune)). So this layer is only for code that has no Roblox dependency.

**Layer 3 tests engine-dependent code with no person at the keyboard.** Studio's own command-line mode works on a Mac: `RobloxStudio --task RunScript --localPlaceFile … --runScriptFile … --outputFile … --quitAfterExecution`, plus a Mac-only `--background` flag that keeps the window from taking focus ([Roblox Docs: Studio CLI](https://create.roblox.com/docs/en-us/studio/command-line-interface)). A third-party write-up reports that on macOS this returns exit code 0 even when the script errors. A test script should therefore print an explicit pass or fail marker ([scenario-labs: Roblox tooling procedures](https://github.com/scenario-labs/skills/blob/main/skills/game-engines/roblox/scenario-roblox-tooling/references/procedures.md)). jest-roblox-cli wraps this mechanism around Jest Lua, which is now the standard test framework. It can attach to an open Studio or launch a hidden one, has an output format meant for AI agents, and uses distinct exit codes 0 to 3 ([GitHub: jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)). Add this layer once the game has engine-dependent logic worth regression-testing, not on day one.

**Layer 4 is a live playtest through MCP.** The agent calls `start_stop_play` and reads `get_console_output`. It asserts state with `execute_luau` in the Server or Client context, moves the character with `character_navigation`, and uses `screen_capture` only when UI or visuals matter. That replaces pressing F5 and reading Output. Roblox's own playtest subagent takes a scenario and returns Pass, Fail, Inconclusive or Error with a report, at no token cost to you. It also produces false passes, has a daily cap, aborts at 50 turns and can't handle twitchy controls; one tester called it "gimmicky" ([DevForum: Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)). One practitioner calls it "a cheap first QA pass", not a substitute for playing ([luismori.dev](https://luismori.dev/article/roblox-game-development-with-mcp/)).

The important gap: **the built-in tools document no multi-client playtest, and Roblox lists multiplayer testing as planned** ([DevForum: Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)). The bug that broke the tower-defence game above is exactly the kind the agent can't yet test alone.

Viewing the game on this Mac is straightforward. Studio runs natively on Apple Silicon ([DevForum: Native Apple Silicon](https://devforum.roblox.com/t/native-support-for-apple-silicon-better-performance-and-improved-battery-life/2478678)), though its installer still asks for Rosetta 2 ([DevForum: installer requires Rosetta 2](https://devforum.roblox.com/t/roblox-studio-installer-on-apple-silicon-requires-rosetta-2-despite-native-apple-silicon-support-within-studio/3789309)). The useful modes are ([Roblox Docs: Testing modes](https://create.roblox.com/docs/studio/testing-modes)):

- **F5 (Test)** puts your avatar in the game.
- **F7 (Server & Clients)** runs a server plus up to eight simulated clients. One or two is usually enough.
- **Shift+F5** stops the test and resets the world.
- **Device Simulator** previews phone layouts, and **Network Simulator** adds latency.

On a MacBook the F-keys need Fn unless macOS is set to use them as standard function keys.

Three practical points:

- **Keep Studio visible.** Studio drops to about 15 fps in the background and stops rendering when minimized, which breaks screenshots ([GitHub: roblox-cli](https://github.com/Ilm-Alan/roblox-cli)). Tile it beside T3 Code.
- **Large screenshots can be cut off.** They count against Claude Code's MCP output cap, which defaults to 25,000 tokens (`MAX_MCP_OUTPUT_TOKENS`) ([Claude Code docs: MCP](https://code.claude.com/docs/en/mcp)).
- **Raw logs live in `~/Library/Logs/Roblox`** ([DevForum: How to post a bug report](https://devforum.roblox.com/t/how-to-post-a-bug-report/24388/12)).

Two slower checks belong at milestones, not in the inner loop:

- **Open Cloud Luau Execution** runs scripts on Roblox's servers without Studio. It is limited to five new tasks per minute, physics doesn't run, and scripts don't start on their own. That makes it a CI tool ([Roblox Docs: Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)).
- **Phones** need a published private test game, played from the Roblox app ([DevForum: Testing on mobile](https://devforum.roblox.com/t/testing-on-mobile/3820570)). Since December 2025, Experience Betas let anyone with the link play without the game appearing in recommendations ([DevForum: Experience Betas](https://devforum.roblox.com/t/a-new-way-to-test-before-launch-experience-betas/4144485)).

## Studio is one shared state, so only one agent should drive it

Claude Code offers several ways to run agents in parallel ([Claude Code docs: Run agents in parallel](https://code.claude.com/docs/en/agents)):

- **Subagents** each have their own context and return a summary.
- **Git worktrees** give each session or subagent its own checkout.
- **Agent teams** are experimental and have no worktree isolation, so each teammate must own different files.
- **`/batch`** splits a change across 5 to 30 subagents, each in its own worktree.

Every extra session multiplies token use. A custom subagent can be pinned to its own worktree with `isolation: worktree` ([Boris Cherny on Threads](https://www.threads.com/@boris_cherny/post/DVAAruogVK4/custom-agents-support-git-worktrees-you-can-also-make-subagents-always-run-in)). An agent file can also declare MCP servers that only that agent sees ([Claude Code docs: MCP](https://code.claude.com/docs/en/mcp)).

The limits are on Roblox's side. A Studio instance holds one place, opening another closes it, and every MCP call carries a `studio_id` ([Roblox Docs: Studio MCP](https://create.roblox.com/docs/studio/mcp)). Rojo serves one directory into one place. Branching and merging of place files isn't due until early 2027 ([DevForum: Creator Roadmap Fall 2026](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208)). Three things follow:

- **A worktree is invisible to Studio**, so an agent working in one can only verify its work headlessly.
- **Two agents calling `start_stop_play` against one Studio collide.**
- **Changes made to the place through MCP aren't in Git**, so they can't be merged.

Even nesting agents across tools fails: Codex subagents that called Studio's playtest subagent timed out ([DevForum: Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)). No Roblox-specific case study of parallel agents exists. The pattern below is therefore inferred from these constraints, not reported from practice.

That pattern has three roles:

- **Read-only helpers run in parallel freely.** Examples are an explorer that maps the code or the place, a reviewer that reads the diff, and a docs lookup.
- **Writers that don't need Studio run in worktrees.** They write pure logic with its tests, or config tables, and verify with Layers 1 and 2.
- **Exactly one agent drives Studio.**

Making that driver a dedicated subagent has a second benefit. Console dumps and screenshots are bulky, so a playtester subagent that returns only a verdict and the error lines keeps the main session's context clean. The same rule covers T3 Code threads: each thread is its own Claude Code session, and two threads playtesting against one Studio will collide just like two subagents.

## Cousins should share a group and a repo, never a sync session

Roblox now documents the team pattern. **Code lives in Git, the world lives in Team Create, and each programmer syncs code into a personal dev place**, merging through Git. The reason: two people syncing the same scripts into one Team Create session overwrite each other ([Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)). In partially managed Rojo, Team Create is used "only in Dev, and only for art and layout". Nobody hand-edits Rojo-managed scripts in Studio. Each person refreshes their personal place by publishing Dev over it ([Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)). Rojo's `servePlaceIds` setting limits which places a project may sync into ([Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)). Roblox also recommends separate games, not separate places, for each environment, because DataStores belong to a game ([Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)).

**A different operating system is fine if it is Windows and a blocker if it is Linux.** Studio supports Windows 10+ and macOS, and Linux isn't listed ([Roblox Docs: Studio setup](https://create.roblox.com/docs/studio/setup)). A Linux cousin could write code, run Lune tests and review PRs, but couldn't playtest. The tools themselves are cross-platform: Rojo, Rokit, StyLua, selene and luau-lsp. Rojo 7.7.1 specifically fixed Windows path bugs in `rojo serve` and `rojo sourcemap` ([Rojo changelog](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)).

The MCP command is the one thing that differs by OS. On Windows it is `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat` ([Roblox Docs: Studio MCP](https://create.roblox.com/docs/studio/mcp)). If both cousins register the server under Roblox's documented name `Roblox_Studio`, the tool names are identical on both machines, so the permission rules committed to the repo work for both.

Two small choices remove the remaining friction:

- A `.gitattributes` line, `* text=auto eol=lf`, stops line-ending noise in diffs.
- Writing the project's helper scripts in Lune rather than shell means `lune run check` behaves the same on Mac and Windows.

If the cousin uses Codex or Cursor rather than Claude Code, AGENTS.md is still the shared rulebook.

**The game should be owned by a Roblox group** (players now see groups called "Communities"). A group costs 100 Robux. It gives role-based edit and publish permissions and automatic percentage revenue splits per game ([Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)). Three limits come with it:

- **A group has exactly one owner.** Co-ownership isn't supported, and since June 2026 ownership belongs to the group itself rather than to a top rank ([DevForum: Community ownership](https://devforum.roblox.com/t/community-ownership-is-now-managed-at-the-community-level/4687884)).
- **Roblox won't settle disputes.** It "cannot help arbitrate" ([Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)).
- **Transfers are one-way.** Games can move from a user to a group but not back ([Roblox Docs: Ownership transfer](https://create.roblox.com/docs/projects/experience-ownership-transfer)).

**Team Create with anyone else requires an age check.** By default only compatible age bands may collaborate. Crossing bands needs Trusted Connection status or a parent's permission ([Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)).

**Publishing has been tiered since 19 May 2026** ([DevForum: New publishing requirements](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)):

- Anyone may publish for personal use.
- A 16+ audience needs an age check.
- All ages needs ID verification, two-factor authentication, and either Roblox Plus/Premium or a refundable 1,000 Robux fee. For group games it is the group owner who must qualify.

All-ages release also requires passing an evaluation: 100 unique plays from highly engaged players within 60 days ([Roblox Docs: Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)). Roblox doesn't restrict AI-written code; creators are responsible for what ships ([Roblox Docs: Generative AI](https://create.roblox.com/docs/generative-AI)).

Two traps remain:

- **Publish keys belong to a person.** API keys that can publish must be owned by a user, not a group ([Roblox Docs: Place publishing](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)). Keep them out of every agent's environment.
- **Upload assets under the group.** Images and meshes uploaded from a personal account are restricted to games that account can edit ([Roblox Docs: Asset privacy](https://create.roblox.com/docs/projects/assets/privacy)).

## Conclusion

In late 2026, what matters most in agentic Roblox development is how fast the model's mistakes surface, more than which model writes the code. The top model on Roblox's own benchmark fails about half the tasks. The failure that matters most for a multiplayer game, replication, is the one no built-in agent tool can test yet. That runs against a beginner's instinct. The payoff comes from the unglamorous layers: strict types, a lint hook proven with a planted defect, pure-logic tests and a two-client F7 session. More agents or longer prompts help less.

Parallel work happens in Git, not in Studio. Until place branching ships in early 2027, Studio can take only one writer at a time. When branching does arrive, Script Sync deserves another look, because the main reason to prefer Rojo (Git as the only place you can merge) may weaken.

For the cousins, the hardest constraints aren't technical. Age checks gate Team Create. A group has one owner and can't hand a game back to an individual. An all-ages release needs the owner's ID, two-factor authentication, a subscription or fee, and 100 engaged plays within 60 days. These take calendar time and a conversation, so deal with them when the project starts, not at launch.
