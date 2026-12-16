# Sync code with Rojo, playtest through MCP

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

## Recommendation: one repo, one Studio driver, four test layers

A few facts about this machine shape the details. As of today, Roblox Studio, Rokit and Rojo are not installed; Homebrew, Git, `gh` and Node are. More importantly, **T3 Code's Claude Code sessions read their configuration from `~/.claude2`** (the `CLAUDE_CONFIG_DIR` environment variable). A plain `claude` command in Ghostty uses `~/.claude.json` instead; only the `claude2` alias in `.zshrc` points at the config T3 Code uses. Studio's Quick connect toggle has no way to know about that alias. So register the MCP server by hand through `claude2`, and confirm it with `/mcp` inside a T3 Code thread.

For the same reason, `rojo serve` should run in its own Ghostty tab, started by George, not as a background process of an agent session. A background process dies with its session. Two sessions would also fight over the port. And whether the agent's sandbox can open a local port for Studio is untested.

### The repository keeps code in Git and the world in the place

The layout follows Rojo's convention and the agent-ready templates:

- **`src/server`** becomes a `Server` folder in ServerScriptService.
- **`src/client`** becomes a `Client` folder in StarterPlayerScripts.
- **`src/shared`** becomes a `Shared` folder in ReplicatedStorage, visible to both sides.

Inside `src/shared`, `logic/` holds pure rules that Lune can test, and `config/` holds data tables such as item prices. Remotes are declared once in `Remotes.luau`.

On the server, each system is a service module in `services/` that exposes `Init()` and `Start()`. A single `main.server.luau` requires every service, calls all the `Init` functions, then all the `Start` functions. The client mirrors this with controllers and `main.client.luau`.

Everything else at the root is configuration:

- the Rojo project file
- the Rokit tool pins
- strict mode
- lint and format settings
- the agent rules
- Lune task scripts in `.lune/`, used by both the hook and CI
- Claude Code's hook, permissions and two subagents in `.claude/`
- `docs/game.md`, a short description of the game and its current state, so a cold session can resume

Tasks live in GitHub Issues, which the cousin can reach from any OS with no extra install.

```text
roblox-game/
  AGENTS.md                   rules for any agent (Claude Code, Codex, Cursor)
  CLAUDE.md                   imports AGENTS.md, adds Claude-only notes
  README.md                   human setup steps for a new machine
  default.project.json        Rojo: which folders map where; allowed places
  rokit.toml                  pinned tool versions
  .luaurc                     strict mode
  selene.toml                 std = "roblox"
  stylua.toml                 defaults
  .gitignore  .gitattributes
  .claude/settings.json       post-edit hook, MCP permissions
  .claude/agents/studio-playtester.md
  .claude/agents/luau-reviewer.md
  .lune/check.luau            sourcemap, stylua --check, selene, luau-lsp analyze, tests
  .lune/test.luau             runs every tests/*.spec.luau
  .lune/post-edit.luau        hook: lint and type-check the edited file
  .github/workflows/ci.yml    lune run check + rojo build on every PR
  docs/game.md                what the game is; current state
  src/server/main.server.luau
  src/server/services/
  src/client/main.client.luau
  src/client/controllers/
  src/shared/logic/           pure rules, no Roblox APIs
  src/shared/config/
  src/shared/Remotes.luau
  tests/                      Lune specs for src/shared/logic
```

The Rojo project file maps the three folders. It sets `$ignoreUnknownInstances` on every service, so Rojo never deletes what someone built in Studio. Once the places exist, add a top-level `"servePlaceIds": [DEV, George's place, cousin's place]`. Rojo will then refuse to sync into any other place, which includes the eventual public one.

```json
{
  "name": "roblox-game",
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "$ignoreUnknownInstances": true,
      "Shared": { "$path": "src/shared" }
    },
    "ServerScriptService": {
      "$ignoreUnknownInstances": true,
      "Server": { "$path": "src/server" }
    },
    "StarterPlayer": {
      "$ignoreUnknownInstances": true,
      "StarterPlayerScripts": {
        "$ignoreUnknownInstances": true,
        "Client": { "$path": "src/client" }
      }
    }
  }
}
```

The tool pins use the versions Roblox's docs and the release pages showed this month. Create the file with `rokit add` for each tool, so Rokit writes the current selene release itself. Add Wally, with a `Packages` folder mapped under ReplicatedStorage, the day you need your first third-party library, which is likely ProfileStore when player data arrives. Then commit `wally.toml` and `wally.lock` and gitignore `Packages/` ([Roblox Docs: External tools](https://create.roblox.com/docs/projects/external-tools.md)).

```toml
[tools]
rojo = "rojo-rbx/rojo@7.7.1"
lune = "lune-org/lune@0.10.4"
stylua = "JohnnyMorganz/StyLua@2.5.2"
luau-lsp = "JohnnyMorganz/luau-lsp@1.71.0"
# selene: added by `rokit add Kampfkarren/selene`, which pins the current release
```

The remaining small files:

- **`.luaurc`** contains `{ "languageMode": "strict" }`.
- **`selene.toml`** contains `std = "roblox"`.
- **`.gitattributes`** contains `* text=auto eol=lf`.
- **`.gitignore`** lists `sourcemap.json`, `*.rbxl`, `*.rbxlx`, `*.rbxl.lock`, `*.rbxlx.lock` and `Packages/`.

Rojo's own repository ignores the same generated and place files ([Rojo .gitignore](https://docs.rs/crate/rojo/latest/source/.gitignore)).

`.claude/settings.json` does two things. First, it **denies `multi_edit`**, Studio's script-editing tool. That turns the rule "edit scripts only as files" into something Claude Code enforces; a line of prose would only ask the model to comply. Second, it pre-approves the read-only Studio tools that a community guide marks safe ([RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio)). The remaining Studio tools stay at Claude Code's default of asking. The hook runs `.lune/post-edit.luau` after every Edit or Write. That script reads the hook's JSON from stdin and ignores files that aren't `.luau`. It runs selene and `luau-lsp analyze` on the edited file and exits with code 2, so its error output is fed back to Claude. It is a Lune script rather than a shell script so it also runs on Windows.

```json
{
  "permissions": {
    "allow": [
      "mcp__Roblox_Studio__list_roblox_studios",
      "mcp__Roblox_Studio__get_studio_state",
      "mcp__Roblox_Studio__search_game_tree",
      "mcp__Roblox_Studio__inspect_instance",
      "mcp__Roblox_Studio__script_read",
      "mcp__Roblox_Studio__script_search",
      "mcp__Roblox_Studio__script_grep",
      "mcp__Roblox_Studio__get_console_output",
      "Bash(lune run:*)",
      "Bash(rojo sourcemap:*)",
      "Bash(rojo build:*)"
    ],
    "deny": ["mcp__Roblox_Studio__multi_edit"]
  },
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [{ "type": "command", "command": "lune run post-edit" }]
      }
    ]
  }
}
```

### AGENTS.md states only rules that can be checked

AGENTS.md is the shared contract, so it stays short. Each line is something a reviewer, a linter or a playtest can confirm. It covers four things:

- how code reaches Studio, including the Rojo suffix meanings
- where things go, so the agent extends existing systems instead of writing duplicates
- the Luau rules behind the documented failure modes
- what "done" means

The line about `execute_luau` in the Edit context is there because changes made that way persist in the saved place, and Claude Code's `/rewind` cannot undo anything done in Studio ([RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio)).

```markdown
# Agent rules

Roblox game in Luau (not Lua 5.1, not JavaScript, not roblox-ts).
Read docs/game.md first: what the game is and where it stands.

## How code reaches Studio
- Git is the source of truth for code. Rojo syncs src/ into Studio.
  The map, terrain and hand-built models live in the Roblox place, not in Git.
- A human runs `rojo serve` in a separate terminal. Never start or stop it.
- Rojo suffixes: `x.server.luau` = Script, `x.client.luau` = LocalScript,
  any other `x.luau` = ModuleScript, `init.*.luau` turns its folder into that
  script. These are Rojo's meanings, not Script Sync's.
- src/server -> ServerScriptService.Server; src/client ->
  StarterPlayer.StarterPlayerScripts.Client; src/shared -> ReplicatedStorage.Shared.
- Edit scripts only as files, never through Studio MCP or in Studio.

## Where things go
- Server systems: src/server/services/<Name>Service.luau, returning a table
  with Init() and Start(). main.server.luau requires them all. Client: the same
  in src/client/controllers/.
- Pure rules (no `game`, no Instances, no services): src/shared/logic/, each
  with a Lune spec in tests/.
- Every RemoteEvent and RemoteFunction is declared in src/shared/Remotes.luau.
- Player data only through src/server/services/PlayerDataService.luau.
- Search src/ before adding a system. Never create a second data, currency or
  inventory module. Ask before adding a dependency.

## Luau rules
- `--!strict` on line 1 of every file.
- task.wait / task.spawn / task.delay / task.defer; never wait, spawn, delay.
- The server decides. A client message is a request: check every argument with
  typeof, reject non-finite numbers with math.isfinite, check Instances with
  IsDescendantOf, and check distance, ownership and cooldown on the server.
- Grant purchases only in MarketplaceService.ProcessReceipt.
- A ModuleScript required by server and client is two separate copies; it
  never shares state between them.
- Disconnect every connection that can outlive its owner. Clear per-player
  tables on Players.PlayerRemoving.
- Unsure whether an API exists or is current? Check
  https://create.roblox.com/docs/reference/engine/llms.txt and
  https://create.roblox.com/docs/reference/engine/deprecated.md. Never guess.
- No API keys, webhook URLs or other secrets in any file.

## Studio MCP
- Call list_roblox_studios first and use its studio_id.
- MCP is for looking and testing: read the instance tree, run playtests, read
  the console, take screenshots, run Luau in Server or Client context during play.
- execute_luau in Edit context changes the saved place: read only, unless asked.
- Stop any playtest before editing files.
- Never call insert_asset, upload_image, generate_* or save_place unless asked.
  Ask before deleting an instance you did not create.

## Done means checked
- `lune run check` passes.
- Gameplay changes: a playtest with no errors or warnings in the console.
- Changes to remotes or anything players see of each other: say so, so a human
  tests with Server & Clients (F7, two clients). Never claim multiplayer works
  untested.

## Git
- One branch per GitHub issue; PR into main; never push to main.
- Never commit sourcemap.json, *.rbxl, *.rbxlx or Packages/.
- Never publish. Allowed places are servePlaceIds in default.project.json.
```

CLAUDE.md imports this file and adds only what is specific to Claude Code:

```markdown
@AGENTS.md

## Claude Code
- studio-playtester is the only agent that starts or stops play. Hand it a
  scenario; do not run playtests yourself while subagents are working.
- Before every PR, run luau-reviewer and show me its explanation.
- Subagents that write code in parallel use worktrees and do only work that
  needs no Studio (src/shared/logic, config, tests). The main session merges
  and playtests.
- The post-edit hook prints selene and luau-lsp errors. Fix them before moving on.
- At the end of a session, update the GitHub issue with what is done and what
  is next.
```

The two subagents carry the Studio and review roles. The playtester's tool list holds only Studio's observing and driving tools; it can't edit files or the place's scripts.

```markdown
---
name: studio-playtester
description: Runs one playtest in the open Roblox Studio and reports what happened. Use after any gameplay change. The only agent allowed to start or stop play.
tools: mcp__Roblox_Studio__list_roblox_studios, mcp__Roblox_Studio__get_studio_state, mcp__Roblox_Studio__start_stop_play, mcp__Roblox_Studio__get_console_output, mcp__Roblox_Studio__execute_luau, mcp__Roblox_Studio__screen_capture, mcp__Roblox_Studio__character_navigation, mcp__Roblox_Studio__user_keyboard_input, mcp__Roblox_Studio__user_mouse_input, mcp__Roblox_Studio__search_game_tree, mcp__Roblox_Studio__inspect_instance
---
You test; you never change files or the place. Get the studio_id, make sure
Studio is in Edit mode, start play, carry out the scenario you were given
(execute_luau in Server or Client context to check state, input tools to act),
read the console, take one screenshot only if the scenario is about UI or
visuals, then stop play. Report PASS or FAIL for each check, every error and
warning line from the console word for word, and anything you could not verify.
```

```markdown
---
name: luau-reviewer
description: Explains and checks the current branch's diff against AGENTS.md before a PR. Read-only.
tools: Read, Grep, Glob, Bash
---
Run `git diff main...HEAD`. First, explain in plain prose what the change does,
system by system, so a human can compare it with what they meant. Then list
every place it breaks a rule in AGENTS.md, as file:line plus the rule, and any
new module that duplicates an existing system. Do not edit anything.
```

The reviewer opens with a prose explanation on purpose. A list of verdicts would make George read the diff himself; an explanation lets him compare the change with what he meant.

### The daily loop runs from issue to playtest to pull request

A session starts outside the agent:

1. In Ghostty, George pulls `main`, and runs `rokit install` if `rokit.toml` changed.
2. He starts `rojo serve` in a tab he leaves open.
3. In Studio, he opens his personal place and clicks Connect in the Rojo panel.
4. He tiles Studio beside T3 Code so it keeps rendering.

Then he picks a GitHub issue and opens a T3 Code thread for it. The prompt names the issue and the outcome he wants in player terms, such as "touching a coin adds one to the coin counter and the coin respawns after ten seconds". The implementation is left to the agent.

Claude creates a branch and reads `docs/game.md` and the code it will touch. If the area is large, it sends a read-only explore subagent instead. It writes the pure rule first, with a Lune spec, and then the wiring: a service, a remote and a controller. Every file edit fires the hook, so a deprecated global or a type error comes back within seconds. Rojo pushes each saved file into Studio almost at once.

When `lune run check` passes, Claude hands the playtester a short scenario. For example: join, teleport the character onto the coin, check that `leaderstats.Coins` went from 0 to 1, and confirm the console has no errors. The playtester starts play, carries out the scenario, reads the console, stops, and returns a verdict.

Then George plays it himself. He presses F5 for feel, and F7 with two clients for anything that touches remotes, because that is the class of bug no agent tool checks yet. Before the PR, the reviewer explains the diff. George reads the explanation rather than the diff, checks it against what he meant, and opens the PR. CI runs the same `lune run check` plus `rojo build`, and fails the PR if either fails; Roblox's docs prescribe the same build, format and lint gate ([Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed)).

The session ends with Claude updating the issue with what's done and what's next, and `docs/game.md` if the game itself changed. The next cold session can then pick up without the chat.

Three things happen only now and then:

- After merges, whoever is next pulls `main` and syncs it into the shared DEV place.
- At milestones, the group owner publishes to a private test game for phone sessions.
- jest-roblox-cli or Open Cloud tests get added only when engine-dependent logic grows enough to need regression tests.

### Subagents read and test; cousins each own whole features

Within one session, use three roles:

- **Parallel helpers that only read.** Use Claude Code's built-in Explore subagent for "where is X handled" questions, and the luau-reviewer before every PR.
- **Parallel writers in worktrees, but only for work that needs no Studio.** Examples are a batch of item config tables, or several pure-logic modules with their specs. Each is verified by `lune run check` inside its own worktree, then merged by the main session, which playtests the result.
- **One Studio driver: the playtester.**

Roblox's own `playtest` subagent, reached through MCP, is a reasonable second opinion for longer scenarios because it doesn't spend Claude tokens. Treat its "Pass" as a hint, not proof. Skip agent teams: they are experimental and give teammates no worktree isolation. Skip running several T3 Code threads against one Studio, for the reason given above.

Between the cousins, **split by feature, not by layer.** If George owned the server and the cousin owned the client, neither could finish or test anything alone. If George owns the coin economy end to end (logic module, service, controller, counter UI) and the cousin owns the shop end to end, each can build, playtest and open a PR independently. The only shared files are the registries, `Remotes.luau` and `config/`. Changes to those are one-line additions that merge cleanly.

Building the world is the other natural split. Map, lighting and hand-placed models are human work, done together in the shared DEV place in Team Create. Developers judge Roblox's AI mesh generation good for greyboxing (rough placeholder geometry) but not final art ([DevForum, 19 Mar 2026](https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258)). That also argues for a first game whose core loop is mostly code. A tycoon or simulator fits, and simulation games held 41.7% of players in November 2026 ([ROLearn market report](https://rolearn.dev/trend-reports/roblox-market-report-2026-11/)).

Each change follows the same review path. One issue gets one branch and one PR. The other cousin checks out the branch, syncs it into their own place, and plays it before approving. CI is the neutral judge between a Mac and a Windows machine.

**The cousin's onboarding** mirrors George's setup with one difference:

1. Clone the repo.
2. Install Studio and Rokit.
3. Run `rokit install` and `rojo plugin install`.
4. Enable Studio's MCP server.
5. Register it under the same name, `Roblox_Studio`. On Windows the command is `claude mcp add --transport stdio --scope user Roblox_Studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`; this is that platform's documented command in Claude Code's standard syntax.
6. Publish a copy of DEV as their own personal place, named the way Roblox suggests, for example `USER - <name> - <game>` ([Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)).
7. Add that place's ID to `servePlaceIds` in their first PR.

If the cousin uses Codex instead, the same AGENTS.md applies. Disable Codex's own "agent" tool in its MCP settings, which is Roblox's documented fix for the playtest-subagent timeout ([DevForum: Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)). Publish keys never go into either cousin's local environment. If publishing is ever automated, the key lives only in GitHub Actions secrets.

### First steps, one action each

The first twelve steps get George's solo loop working and proven. The last two open it to the cousin.

1. Install Roblox Studio from create.roblox.com. If the installer asks for Rosetta 2, let it install; Studio itself runs natively.
2. In Ghostty, run `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash` to install Rokit.
3. In a T3 Code thread in this repo, send Claude: "Scaffold this repo exactly as the Recommendation section of `reports/Agentic Roblox game development.md` describes. That means the folders, config files, AGENTS.md, CLAUDE.md, `.claude/settings.json`, both subagents, the three Lune scripts and CI, plus a `main.server.luau` that prints a greeting. Pin the tools with `rokit add`, run `rokit install` and `lune run check`, and show me the output."
4. In Ghostty, run `rojo plugin install` in the repo folder, so the Studio plugin matches the pinned CLI.
5. In Studio, open a new Baseplate, select Workspace, and set `UseNewLuauTypeSolver` to Enabled in Properties.
6. In Studio, choose File > Publish to Roblox and publish the place as a private game named `DEV - <game name>`. This also gives it the one manual save that MCP's `save_place` requires.
7. In a Ghostty tab you leave open, run `rojo serve` in the repo folder.
8. In Studio's Rojo panel, click Connect.
9. In Studio, open Assistant > … > Manage MCP Servers and turn on "Enable Studio as MCP server".
10. In Ghostty, run `claude2 mcp add --transport stdio --scope user Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. The command follows the community guide and Claude Code's documented syntax ([RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio); [Claude Code docs: MCP](https://code.claude.com/docs/en/mcp)).
11. In a new T3 Code thread, send: "Change the greeting in `src/server/main.server.luau`, then have studio-playtester start a playtest and quote the greeting from the console." When it comes back, you have seen a file edit travel through Rojo into Studio and back to the agent through MCP.
12. In the same thread, send: "Add `wait(1)` to the top of `main.server.luau`, show me exactly what the post-edit hook reported, then revert it." The hook counts as a gate only once its output is seen reaching the agent.
13. Ask Claude to commit the scaffold and run `gh repo create roblox-game --private --source . --push`, then invite your cousin on GitHub.
14. Agree with your cousin, in writing, who will own the Roblox group and how revenue will split. Then the owner creates the group and transfers the DEV game into it while it is still private and empty.

Each step is either done or not. After step 12, the loop described above works on this Mac. After step 14, the collaboration rules above have a place to apply.
