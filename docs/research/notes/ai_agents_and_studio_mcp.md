# AI coding agents and Roblox Studio MCP: tools and workflows (as of December 2026)

Research date: 2026-12-13. Most sources are dated in 2026. Official Roblox sources are the DevForum announcements, create.roblox.com docs, the about.roblox.com newsroom and github.com/Roblox. Everything else is community material and is marked as such. The archived open-source server and community claims about it are flagged where they appear.

## 1. Roblox's official Studio MCP server: the archived open-source server and the built-in Studio server

### Takeaway
The open-source `Roblox/studio-rust-mcp-server` was archived on 3 April 2026 and is deprecated. Since 5 March 2026, Roblox Studio has its own built-in MCP server. It is enabled from Assistant, uses stdio only, and runs through a binary bundled with Studio. On macOS that binary is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. It exposes about 35 tools: script read and edit, running Luau in Edit, Client or Server contexts, game-tree search, playtest start and stop, console output, screenshots and video, simulated input, asset generation, place open and save, and `explore` and `playtest` subagents. It is the recommended route for Claude Code.

### Cited Findings

**Timeline and versions**
- 21 Feb 2026 (updated 25 Feb): Roblox added playtest tools to the open-source server. These were `get_console_output`, `start_stop_play`, `run_script_in_play_mode` and `get_studio_mode`. The 25 Feb update, v0.2.365, made agents verify state before entering Play mode and hard-reset when the state is unexpected, because agents "could fall out of sync or get stuck in loops". It also fixed auto-stop failures. `run_script_in_play_mode` can only be called in Edit mode. The same post said Roblox intended to build the MCP server into Studio. — [DevForum: Studio MCP Server Updates and External LLM Support](https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631)
- 5 Mar 2026: Roblox announced the built-in MCP server ("no additional setup required"). Every MCP tool available in Assistant is exposed through it. Named tools at launch were `list_roblox_studios`, `set_active_studio`, `start_stop_play`, `get_console_output`, `user_mouse_input`, `user_keyboard_input` and `character_navigation`. Multi-instance support was described as experimental, and `character_navigation` moves the character with pathfinding rather than simulating real input. Roblox gave no timeline for open-sourcing the built-in server, and a reply says it is written in Rust. — [DevForum: Studio Built-in MCP Server and Playtest Automation](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)
- 19 Mar 2026: four tools were added: `insert_from_creator_store`, `generate_mesh`, `generate_material` and `screen_capture` (captures the viewport in play mode). Screenshots first exceeded Claude's 1 MB MCP tool-result limit, so Roblox rolled out JPEG encoding at about one third of PNG size. One user reported Claude lowering in-game graphics settings to get under the limit. — [DevForum: Mesh Generation, New MCP Server Tools, Screenshot Tool](https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258)
- 3 Apr 2026: `Roblox/studio-rust-mcp-server` was archived and made read-only. Its README says "This MCP Server is no longer being actively developed" and recommends the built-in server. Its tools were `run_code`, `insert_model`, `get_console_output`, `start_stop_play`, `run_script_in_play_mode` and `get_studio_mode`. Its macOS binary was `/Applications/RobloxStudioMCP.app/Contents/MacOS/rbx-studio-mcp`, and its installer configured only Claude Desktop and Cursor. — [GitHub: Roblox/studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server)
- To migrate off the old server, delete `MCPStudioPlugin.rbxm` from the Studio Plugins folder and remove the old server from the AI app's config. — [Greenlit Books field notes, 23 Sep 2026 (community)](https://greenlitbooks.com/field-notes/should-you-still-use-roblox-studio-mcp)

**Current built-in server, from the official docs**
- Enable it in Assistant: **… > Manage MCP Servers**, then turn on **Enable Studio as MCP server**. A green indicator shows how many clients are connected. — [Roblox docs: Connect to the Studio MCP server](https://create.roblox.com/docs/studio/mcp)
- Quick connect supports Antigravity, Codex CLI, Claude Code, Claude Desktop, Cursor, Gemini CLI and VS Code. If a client is missing from the list, install it and restart Studio. — [Roblox docs](https://create.roblox.com/docs/studio/mcp)
- The macOS command is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. The Windows equivalent is `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`. The JSON entry name is `Roblox_Studio`. Transport is stdio only. The only version requirement is "latest Studio". — [Roblox docs](https://create.roblox.com/docs/studio/mcp)
- Full tool list in the official docs, by category:
  - **Scripts:** `script_read`, `multi_edit` (creates the script if the path is missing), `script_search` (up to 10 results), `script_grep` (up to 50 matches).
  - **Generation and assets:** `generate_animation` (R15, up to 10 s), `generate_mesh`, `generate_material`, `generate_procedural_model`, `wait_job_finished`, `generate_avatar`, `search_asset`, `insert_asset`, `upload_image`, `store_image`.
  - **Data model:** `subagent` (`explore` or `playtest`), `search_game_tree`, `inspect_instance`.
  - **Luau:** `execute_luau`, which runs in Edit, Client or Server datamodel contexts.
  - **Playtest:** `get_studio_state`, `start_stop_play`, `get_console_output`, `screen_capture` (viewport capture with an optional custom camera, and video recording during playtests).
  - **Input:** `character_navigation`, `user_keyboard_input`, `user_mouse_input`.
  - **Docs:** `http_get`, which fetches allowed Roblox docs URLs, and `skill`.
  - **Places:** `list_place`, `open_place`, `save_place` (never publishes), `close_place`.
  - **Session:** `list_roblox_studios`.
  - **Feedback:** `submit_feedback`.
  - — [Roblox docs](https://create.roblox.com/docs/studio/mcp)
- Multiple Studio instances: every tool call takes a `studio_id`, found with `list_roblox_studios`. An instance can get a new ID after its place closes. Each instance holds one open place, and opening another closes the current one. — [Roblox docs](https://create.roblox.com/docs/studio/mcp)
- Further limits in the docs:
  - A place that has never been saved must be saved once by hand before `save_place` works.
  - `close_place` waits up to 60 s for the save prompt.
  - Changes don't reach players until you publish.
  - Playtest automation works across teleports within the same experience.
  - — [Roblox docs](https://create.roblox.com/docs/studio/mcp)
- Security: "MCP clients can read and modify any place you can open in Studio, not just the open place." The agent may also send feedback reports without asking, though it tells you each time. — [Roblox docs](https://create.roblox.com/docs/studio/mcp)
- A community guide also lists an `open_cloud_invoke` tool among the tools that need approval. This tool is not in the official docs tool list, so treat it as unverified. — [RoCode guide, updated 14 Nov 2026 (community)](https://www.rocode.app/guides/claude-code-roblox-studio)

**Claude Code on macOS: concrete setup**
- In Studio: **Assistant > … > Settings > MCP Servers**, turn on **Enable Studio as MCP server**, then switch on **Claude Code** under Quick connect. — [RoCode guide (community)](https://www.rocode.app/guides/claude-code-roblox-studio)
- Manual command for all projects: `claude mcp add --transport stdio --scope user Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. — [RoCode guide (community)](https://www.rocode.app/guides/claude-code-roblox-studio)
  - The same form, without `--scope`, appears in [luismori.dev (published 18 Mar 2026, updated 30 Oct 2026)](https://luismori.dev/article/roblox-game-development-with-mcp/).
  - The syntax matches Anthropic's documented form, `claude mcp add [options] <name> -- <command> [args...]`. The scopes are `local` (the default, stored in `~/.claude.json` under the project), `project` (stored in `.mcp.json`) and `user` (stored in `~/.claude.json`). — [Claude Code docs: MCP](https://code.claude.com/docs/en/mcp)
- Verify with `claude mcp list`, `claude mcp get Roblox_Studio` and `/mcp`. — [RoCode guide (community)](https://www.rocode.app/guides/claude-code-roblox-studio)
- Common fixes from the same guide (community):
  - A server added without `--scope` loads only in the folder where it was added.
  - "Pending approval" means you need to run `claude` in the folder that has `.mcp.json` and accept the trust dialog.
  - For "Failed to connect", read the `Issue:` line from `claude mcp get Roblox_Studio`.
  - A failed entry for the other operating system in `/mcp` is expected with Roblox's plugin.
  - **Cloud sessions can't reach Studio's local server.** Use a local terminal, the editor extension or the desktop app.
  - `/rewind` doesn't undo changes made in Studio, so save a version first.
  - — [RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio)
- Recommended permissions (community):
  - **Allow:** `list_roblox_studios`, `get_studio_state`, `search_game_tree`, `inspect_instance`, `script_read`, `script_search`, `script_grep`, `get_console_output`.
  - **Ask:** `multi_edit`, `execute_luau`, `start_stop_play`, `subagent`, `insert_asset`, `upload_image`, `generate_*`, `save_place`.
  - Back up CLAUDE.md rules with permission rules, because "permission rules are enforced by Claude Code, not by the model".
  - Since Claude Code v2.1.283, sessions start in auto mode where it is available.
  - Turn on "Enable Studio Access to API Services" only in a test copy, because it uses live data stores.
  - — [RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio)
- Claude Code output limits:
  - A warning appears when MCP output exceeds 10,000 tokens. The default `MAX_MCP_OUTPUT_TOKENS` is 25,000, and image results are still subject to it.
  - Text results over 50,000 characters are saved to a file.
  - Image results (PNG, JPEG, GIF, WebP) are shown inline and may be downscaled. Saving the original image to a `tool-results` file requires v2.1.283 or later.
  - Tool timeouts are set with `MCP_TOOL_TIMEOUT` or a per-server `timeout`. Long calls move to the background after 2 minutes by default (`CLAUDE_CODE_MCP_AUTO_BACKGROUND_MS`).
  - — [Claude Code docs: MCP](https://code.claude.com/docs/en/mcp)
- Undo is unreliable for agent edits, so work on a copy or rely on version history. luismori.dev calls the playtest subagent "a cheap first QA pass", not a replacement for playing the game yourself. — [luismori.dev (community)](https://luismori.dev/article/roblox-game-development-with-mcp/)

### Inferences
- For this user, the setup is: Studio's built-in server, added at user scope, with Claude Code running as a **local** session inside T3 Code. Studio's MCP is a local stdio binary, so a cloud or remote Claude session cannot reach it.
- The screenshot tool combined with Claude Code's inline image support lets the user "see" the result through Claude. The user can also simply look at Studio. Large screenshots or videos may hit `MAX_MCP_OUTPUT_TOKENS`, so raise it if `screen_capture` results are truncated. The 1 MB problem from March 2026 should be mitigated by the JPEG encoding.
- Any tutorial that names `run_code`, `insert_model`, `RobloxStudioMCP.app` or `rbx-studio-mcp` describes the deprecated server from before April 2026.

### Gaps
- No exact Studio version number for the built-in server's GA, and no changelog of its tools after March 2026 were found. The docs say only "latest Studio".
- The official docs don't give a literal `claude mcp add` line. The command above comes from community guides, though it matches the documented binary path and Anthropic's syntax.
- Whether the built-in server ever supports HTTP transport is not stated. The docs say stdio only.

## 2. Roblox Assistant and Roblox's own AI features

### Takeaway
Roblox Assistant is now an agent inside Studio. It has a planning mode, tasks spanning multiple steps, a playtest subagent, mesh, material, animation, avatar and procedural-model generation, chat history, and creator-authored skills. It can run on your own Anthropic, OpenAI or Gemini API key. External agents get the same tools through the built-in MCP server, which is how Assistant connects to external agents. Cube 4D is in beta and focused on in-experience generation. No 2026 update to "Code Assist" (inline completion) was found.

### Cited Findings
- 21 Feb 2026: Assistant gained "bring your own key" support for Anthropic, OpenAI and Google Gemini through **Manage API Keys**. Developers asked for local models, OpenRouter and Claude Code or Codex subscriptions because API costs are high. Roblox also planned to let Assistant use third-party MCP servers such as Blender and Figma. — [DevForum, 21 Feb 2026](https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631)
- 15 Apr 2026, "Roblox Studio is Going Agentic" (Nick Tornow, SVP Engineering):
  - **Adoption:** 44% of the top 1,000 creators used Assistant or third-party AI tools through MCP between 6 Mar and 7 Apr 2026.
  - **Planning Mode:** Assistant analyses code and the DataModel, asks clarifying questions and produces an editable plan, kept as a per-session task manifest.
  - **Playtesting Agent beta:** uses the player character as a QA tester.
  - **External tools:** "creators can use Claude, Cursor, Codex, and other third-party tools" through the MCP server.
  - **Planned, without dates:** parallel agent runs, long-form cloud agent workflows, smarter NPCs, and a node graph for AI workflows.
  - — [Roblox newsroom](https://about.roblox.com/newsroom/2026/04/roblox-studio-going-agentic)
- 9 Apr 2026, Playtest Agent (Studio Beta):
  - **Enable:** File > Beta Features > "Playtest Agent".
  - **What it does:** spawns a test character, runs scenarios in its own context and returns Pass, Fail, Inconclusive or Error with a report.
  - **Cost:** runs on a separate model, "so it doesn't use your tokens".
  - **Limits:** false passes, a daily cap, 50-turn abort, loop detection, and no real-time reflexes for steering or hard combat.
  - **Codex conflict:** Codex users saw Codex subagents call the Studio subagent and time out. Roblox suggested disabling the "agent" tool in Codex's MCP settings.
  - **Tester verdict:** one tester called it "gimmicky" because the agent failed at role-select UI and camera tilt.
  - **Planned:** multiplayer and multi-agent testing.
  - — [DevForum Studio Beta: Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)
- 19 Mar 2026, mesh generation:
  - Uses `GenerateModelAsync`, through the `/generate` command or plain chat. Generated assets are saved to the creator's inventory.
  - Bounding box: select a Part before prompting.
  - Triangle cap is optional, with a default of 10,000.
  - OpenGameEval added 30 debug evals.
  - Developers called the output good for greyboxing and prototyping, not final art. One developer (PeZsmistic) said routing work through MCP costs about 4x more than syncing script files directly, so they use a hybrid of the two.
  - — [DevForum, 19 Mar 2026](https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258)
- 18 Sep 2026, Creator Roadmap Fall Update:
  - **Shipped:** "Better Assistant Scripting", "Studio Luau file sync (script sync)", "Assistant chat history", "Assistant NPC subagent (MCP playtest agent)", "MeshGen in Studio", and "Assistant skills and docs (creator-authored skills)".
  - **Late 2026:** analytics agent, scene generation, new texture generation, and "Unified control over what Assistant, MCP, Plugins, and OCALE can access and do".
  - **Early 2027:** branch and merge for place files with property- and script-level conflict resolution, and serverless Luau "Compute functions".
  - **Delayed:** "Open Cloud APIs for AI tools" moved from mid-2026 to late 2026. "Expand Creator Hub APIs to MCP" moved from mid-2026 to early 2027. "4D generation behavior libraries" moved to late 2026.
  - — [DevForum: Creator Roadmap 2026 Fall Update](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208)
- RDC 2026 (coverage dated 11 Sep 2026):
  - **Claimed:** whole games generated from a single prompt in 10 to 15 minutes, AI-powered testing without real players, AI NPC dialogue, and speech-to-text. No release timelines were given for the AI tools.
  - **Source quality:** this is press coverage. No official RDC 2026 press release was found.
  - — [PCGamesN](https://www.pcgamesn.com/roblox/rdc-2026)
  - Other outlets report a playtesting agent and an analytics agent for professional creators. Their details vary. — [TheBloxLine](https://www.thebloxline.com/articles/here-are-the-biggest-roblox-announcements-from-rdc-2026)
- Cube and 4D:
  - Cube 3D was introduced in March 2025. — [Roblox newsroom: Introducing Cube](https://about.roblox.com/newsroom/2025/03/introducing-roblox-cube)
  - The 4D generation beta (Feb 2026) focuses on in-experience creation. Players generated more than 160,000 objects with it in the game "Wish Master" during early access. — [Roblox newsroom, Feb 2026](https://about.roblox.com/newsroom/2026/02/accelerating-creation-powered-roblox-cube-foundation-model)
- The MCP docs list `generate_procedural_model`, `generate_avatar` and `generate_animation`. This implies procedural models, which the April 2026 newsroom post called "coming soon", have shipped. — [Roblox docs: MCP](https://create.roblox.com/docs/studio/mcp)
- OpenGameEval is Roblox's open benchmark for agentic Studio tasks.
  - It started in Dec 2025 with 47 test cases and was expanded to 87 evals plus 30 debug evals. — [Roblox newsroom, Dec 2025](https://about.roblox.com/newsroom/2025/12/opengameeval-benchmark-agentic-ai-assistants-roblox-studio)
  - On the current leaderboard, Claude Fable 5 ranks first on both tables: 50.34% on the expanded set (first column) and 64.67% on debug.
  - The expanded set continues with Claude Opus 4.6 at 48.05%, Gemini 3.5 Flash at 48.05%, Claude Opus 4.7 at 43.45% and GPT-5.5 (medium reasoning) at 40.69%.
  - Caveat: the page gives seven column headers but each row has five values, so it is unclear which metric each number is. No update date is given.
  - — [GitHub: Roblox/open-game-eval LLM_LEADERBOARD.md](https://github.com/Roblox/open-game-eval/blob/main/LLM_LEADERBOARD.md)
- Code Assist: the latest data found is from June 2024 (535M characters of suggestions accepted). No 2026 update was found. — search summary of Roblox's 2024 post; treat as stale.

### Inferences
- Assistant and Claude Code are not competitors. They are two clients of the same tool surface. Claude Code with the built-in MCP gets Roblox's generation tools (mesh, material, animation, avatar, procedural models) and the playtest subagent "for free", without spending the user's own tokens.
- For a Claude Code user, the playtest subagent is the closest thing to a ready-made "playtester agent". Expect false passes, so pair it with `get_console_output` assertions and your own playtesting.

### Gaps
- The exact RDC 2026 dates and an official keynote recap were not found. Only press and fan coverage was.
- No public detail was found on which model powers the playtest subagent, or on the size of its daily cap.
- No 2026 information on Code Assist (inline completion) was found.

## 3. Community MCP servers for Roblox Studio, compared

### Takeaway
Since mid-2026 the community servers are mostly redundant with the built-in server for normal work. The best-known one, boshyxd/robloxstudio-mcp, was archived in June 2026. Its maintained fork, Chrrxs/robloxstudio-mcp, adds things the built-in server lacks: breakpoints, multi-client playtests, profiler captures, memory analysis, bulk `set_properties` and Open Cloud monetization management. Paid bridges such as Hawknet and WEPPY Pro exist, but they have drawn security and quality criticism.

### Cited Findings
- **boshyxd/robloxstudio-mcp**
  - Archived 6 Jun 2026; the author points users to the Chrrxs fork. Latest version v2.7.0-next.6, 507 stars.
  - Install: `claude mcp add robloxstudio -- npx -y robloxstudio-mcp@latest`. It needs a Studio plugin and "Allow HTTP Requests" enabled.
  - Two editions: a full one with 43 tools and a read-only Inspector with 31 tools. Inspector tools include `get_output_log`, `get_playtest_output`, `capture_screenshot`, `grep_scripts` and `get_instance_properties`.
  - — [GitHub: boshyxd/robloxstudio-mcp](https://github.com/boshyxd/robloxstudio-mcp)
- **Chrrxs/robloxstudio-mcp** (fork, 428 stars, MIT, no release tags; based on boshyxd v2.7.0)
  - Install: `claude mcp add robloxstudio -- npx -y @chrrxs/robloxstudio-mcp@latest --auto-install-plugin`, then restart Studio fully.
  - **Runtime:** `eval_server_runtime`, `eval_client_runtime`, `breakpoints`, `get_runtime_logs`.
  - **Playtests:** `solo_playtest`, `multiplayer_playtest`.
  - **Profiling:** `capture_script_profiler`, `capture_micro_profiler`, `get_memory_breakdown`.
  - **Editing:** `execute_luau`, `set_properties`, `find_and_replace_in_scripts`.
  - **Capture:** `capture_screenshot`, `capture_video` (Windows or WSL with FFmpeg 8+ only).
  - **Open Cloud:** `manage_monetization`, `manage_experience`, which need an API key.
  - **Docs:** `get_roblox_docs`, `get_roblox_skills`.
  - — [GitHub: Chrrxs/robloxstudio-mcp](https://github.com/Chrrxs/robloxstudio-mcp)
- A comparison dated 15 Nov 2026 lists, with stars counted that day:
  - The built-in server is active.
  - boshyxd is archived, at 499 stars.
  - Chrrxs is active, at 371 stars.
  - WEPPY is free Basic with a paid Pro, at 78 stars. It offers Luau syntax validation after writes, automated playtests, and two-way sync plus multi-place on Pro.
  - Tufan-Blox-Bridge is MIT with 87 tools: snapshot and restore, two-way script sync, git tools and a backdoor scanner. It leaves playtests and screenshots to the built-in server and is tested on Windows only.
  - Caveat: the comparison is written by Tufan's own site, so it is vendor-affiliated.
  - — [TufanStudio comparison](https://www.tufanstudio.net/roblox-studio-mcp/best-servers)
  - Star counts conflict with GitHub (boshyxd 507 vs 499; Chrrxs 428 vs 371), most likely because they were taken on different dates.
- Hawknet is a paid MCP bridge at $7.99/month. It claims 31 tools, auto-playtesting, Luau LSP checks, Rojo and Argon sync, undo snapshots and "multi-agent file locking". DevForum users flagged three problems:
  - obfuscated plugin code using `loadstring` and `getfenv`
  - an unsigned `.exe`
  - OAuth client credentials in the code, which the author says were rotated.
  - Other users reported connection failures with Codex. — [DevForum, 29 Jan 2026](https://devforum.roblox.com/t/we-built-a-full-game-with-2-people-using-ai-in-studio-heres-the-tool/4308613)
- EL4CTEO/roblox-devforum-mcp is an MCP server that searches DevForum posts and the official docs, to check known bugs and verify APIs before writing Luau. — [GitHub: EL4CTEO/roblox-devforum-mcp](https://github.com/EL4CTEO/roblox-devforum-mcp)
- A DevForum user had boshyxd's plugin showing "connected" while Claude Code saw no tools. The config was in `.cursor/mcp.json`, and the thread has no resolution. A reply recommends Rojo, Argon or Azul for script editing, with MCP used for reading paths and properties. — [DevForum robloxstudio-mcp thread p.4](https://devforum.roblox.com/t/v260-roblox-studio-mcp-speed-up-your-workflow-by-letting-ai-read-paths-and-properties/3707071?page=4)

**Capability comparison**

| Capability | Built-in | Chrrxs fork | Archived Rust server |
|---|---|---|---|
| Read DataModel | yes (`search_game_tree`, `inspect_instance`) | yes | via `run_code` only |
| Write scripts | yes (`multi_edit`) | yes | via `run_code` |
| Start or stop playtest | yes | yes (solo and multiplayer) | yes |
| Read Output | yes | yes | yes |
| Screenshots | yes (plus video) | yes (video Windows-only) | no |
| Simulate input | yes | yes | no |
| Breakpoints and profiler | no | yes | no |

— Sources: [Roblox docs](https://create.roblox.com/docs/studio/mcp), [Chrrxs](https://github.com/Chrrxs/robloxstudio-mcp), [Rust server](https://github.com/Roblox/studio-rust-mcp-server)

### Inferences
- Start with the built-in server alone. Add Chrrxs only if breakpoints, profiling or multi-client tests are needed. Running both doubles the tool count, and the two have overlapping, confusingly named tools (`execute_luau` in both, for example). That can waste context and confuse tool choice.
- Avoid closed-source paid bridges that inject obfuscated runtime code into Studio.

### Gaps
- No independent benchmark compares community servers against the built-in one on reliability or token cost.
- Whether WEPPY and Tufan work well on macOS is not documented. Tufan says it was tested on Windows only.

## 4. Community workflows: file sync with Claude Code and Studio MCP, CLAUDE.md conventions, skills, docs for LLMs, and Luau failure modes

### Takeaway
The workflow Roblox and the community converge on is a hybrid. **Scripts live as files.** They are synced by Roblox's native **Script Sync** (official, Studio-centric) or by **Rojo** (filesystem as source of truth). Claude Code edits them with normal file tools, which is cheaper than MCP. **The MCP server is used for everything else:** the DataModel, UI objects, playtests, Output and screenshots. A short CLAUDE.md pins Luau conventions. Roblox publishes `llms.txt`, a deprecated-API list and `best-practices.json` for agents. The common LLM failures are:
- deprecated globals and properties
- client-trusted RemoteEvents
- ModuleScripts used as shared memory across the client/server boundary
- leaked connections
- invented APIs
- duplicate systems across sessions.

### Cited Findings

**Roblox's official recommended setup ("Build with a coding harness")**
- Prerequisites: Cursor, or VS Code with Claude Code; Studio; Git (`brew install git` on macOS).
- Steps:
  1. Save the place as `.rbxlx` inside the repo folder.
  2. Enable Script Sync (File > Beta Features).
  3. Right-click ServerScriptService, ReplicatedStorage and StarterPlayerScripts and choose Script Sync > Sync to, pointing at the repo folder.
  4. Enable MCP and quick-connect the editor.
  5. Verify by creating `ServerScriptService/Test.server.luau` and reading the Workspace tree through MCP.
  6. Commit.
- The repo `.gitignore` excludes `.rbxlx`. A Markdown context file such as `WAVE_SURVIVAL.md` gives the agent context.
- Division of labour: MCP "covers what Script Sync cannot, such as StarterGui and StarterPack".
- Sync status can be checked with `game:GetService("InstanceFileSyncService"):GetStatus(instance)`.
- — [Roblox docs: Build with a coding harness](https://create.roblox.com/docs/ai/coding-harness)

**Script Sync details**
- Syncs only Script, LocalScript, ModuleScript and Folder instances, so models, parts, attributes and tags are not stored in git.
- File naming:
  - `.luau` is a ModuleScript.
  - `.server.luau` is a Script with Server RunContext.
  - `.client.luau` is a Script with **Client RunContext**.
  - `.local.luau` is a LocalScript.
  - `.legacy.luau` and `.plugin.luau` are Scripts with Legacy and Plugin RunContext.
- Limits: 10,000 scripts per top-level synced instance and 128 top-level instances. The debugger can't be controlled from an external editor. Avoid concurrent edits to the same synced script.
- The docs recommend Rojo when you want the whole project in version control. Script Sync works with Team Create, which third-party tools often don't.
- — [Roblox docs: Script Sync](https://create.roblox.com/docs/scripting/sync)
- **Status conflict:**
  - The coding-harness page says Script Sync is a beta you enable in Beta Features. — [Roblox docs](https://create.roblox.com/docs/ai/coding-harness)
  - The Fall 2026 roadmap lists "Studio Luau file sync (script sync)" as shipped. — [Creator Roadmap Fall 2026](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208)
  - The beta announcement thread is [DevForum: Studio Script Sync now in Beta](https://devforum.roblox.com/t/studio-script-sync-now-in-beta/4065468).
- **Suffix trap:** `.client` means a LocalScript in Rojo but a Script with Client RunContext in Script Sync. — [RoCode guide (community)](https://www.rocode.app/guides/claude-code-roblox-studio)

**Rojo**
- Install with Rokit: `rokit add rojo-rbx/rojo`, then `rokit install`, then `rojo plugin install`, then `rojo serve`. Connect from the plugin. — [RoCode guide (community)](https://www.rocode.app/guides/claude-code-roblox-studio)
- Pin the CLI and plugin to the same major version (Rojo 7), and re-run `rojo plugin install` after upgrading. — [buildwithclaude roblox-rojo skill (community)](https://buildwithclaude.com/skill/roblox-rojo)
- DevForum user reports, Apr to Jun 2026:
  - Rojo plus Claude Code means edits apply with no button press.
  - One user said Rojo deleted scripts he wasn't working on.
  - Users alternate Claude Code and Codex subscriptions at about $40/month.
  - — [DevForum: Vibe Code City thread](https://devforum.roblox.com/t/vibe-code-city-a-plugin-for-professional-vibe-coders/4571091)

**CLAUDE.md conventions (community)**
- Keep it under 200 lines with checkable rules. Suggested rules:
  - Call `list_roblox_studios` first.
  - Edit synced scripts as files, not through MCP.
  - Don't use `insert_asset`, `upload_image` or `generate_*` unless asked.
  - Ask before deleting instances the session didn't create.
  - Use the `task` library.
  - Keep the server authoritative and validate remote arguments.
  - Wrap DataStore calls in `pcall`.
  - Clean up player data on `PlayerRemoving`.
  - Keep API keys and webhook URLs out of scripts.
  - — [RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio)
- Claude Code also reads `AGENTS.md`. — [RoCode guide](https://www.rocode.app/guides/claude-code-roblox-studio)
- Claude defaults to JavaScript or vanilla Lua patterns, so state "This project uses Luau (not Lua, not JavaScript)" and map the file suffixes to script types. — [Roxlit guide via search summary](https://roxlit.dev/blog/how-to-use-claude-code-with-roblox)
- Context-file approach, from a DEV post dated Nov 2026: keep a short `luau-patterns.md` with six rules plus a `status.md` for the current game. Have the agent read both first, and never mark a task done without a playtest. The author sells a related product. — [DEV: Luau patterns I keep re-explaining](https://dev.to/kelvaro/luau-patterns-i-keep-re-explaining-to-my-ai-assistant-and-how-i-stopped-3a8k)
- One DevForum user suggested an `@AIContext` tag or module describing intended game behaviour, to reduce false bug reports from MCP tools. — [DevForum, 19 Mar 2026](https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258)

**Claude Code skills and plugins for Roblox (all community; no official Roblox plugin found)**
- EL4CTEO/roblox-skills:
  - 23 skills, including roblox-luau, -security, -networking, -data-stores, -ui, -physics, -testing, -studio-mcp and -code-review.
  - Install: `/plugin marketplace add EL4CTEO/roblox-skills` then `/plugin install roblox-skills@roblox-skills`.
  - APIs checked against "Studio 0.748, November 2026". CI type-checks examples in strict mode and flags deprecated APIs weekly. 235 stars.
  - — [GitHub: EL4CTEO/roblox-skills](https://github.com/el4cteo/roblox-skills)
- Other packs:
  - ivar-anon/roblox-dev and its fork lmennela/roblox-dev: skills plus a reviewer agent.
  - RoDesignerAI/roblox-skills and JoCoding-Inc/roblox-skills: UI, effects, Blender export.
  - mvvthw/roblox-claude-skills: ProfileStore DataStore and economy.
  - zilibobi/roblox-skills: a docs lookup skill.
  - schmusch/roblox-ai-workflow: TDD with TestEZ or Jest-Roblox, and build fixes across Rojo, Wally, Selene, StyLua and luau-lsp.
  - — [GitHub search results: ivar-anon](https://github.com/ivar-anon/roblox-dev), [lmennela](https://github.com/lmennela/roblox-dev), [RoDesignerAI](https://github.com/RoDesignerAI/roblox-skills), [mvvthw](https://github.com/mvvthw/roblox-claude-skills), [schmusch](https://github.com/schmusch/roblox-ai-workflow/blob/main/CLAUDE.md)
- One third-party aggregator claims an "official Roblox Claude plugin" exists. No Roblox-owned source was found. **Unverified.** — [Skillselion](https://skillselion.com/game-dev/roblox)

**Luau docs and context for LLMs (official)**
- `https://create.roblox.com/docs/llms.txt` opens with a "For Code Agents: Start Here" section that routes to two sub-indexes:
  - Engine API: `/docs/reference/engine/llms.txt`
  - Open Cloud: `/docs/cloud/llms.txt`
- It also links:
  - `/docs/reference/engine/deprecated.md`
  - `/docs/best-practices.json`, with the rule "Never use the APIs of a feature with `"status": "deprecated"`"
  - `/docs/api/search?q=...`
- It warns: "Do not fetch /docs/llms-full.txt unless you can stream it" (tens of MB).
- — [Roblox docs llms.txt](https://create.roblox.com/docs/llms.txt)
- The built-in MCP's `http_get` and `skill` tools also give agents access to Roblox docs and skills. — [Roblox docs: MCP](https://create.roblox.com/docs/studio/mcp)

**Official deprecations relevant to LLM output**
- Global `wait`, `spawn` and `delay` are replaced by `task.wait`, `task.spawn` and `task.delay`.
- `BasePart.Velocity` and `RotVelocity` are replaced by `AssemblyLinearVelocity` and `AssemblyAngularVelocity`.
- `FindPartOnRay*` is replaced by `WorldRoot:Raycast` with `RaycastParams`.
- `Humanoid:LoadAnimation` is replaced by `Animator:LoadAnimation`.
- `Workspace.FilteringEnabled` is discontinued.
- `Mouse` events such as `KeyDown` point to `UserInputService`.
- Body movers (`BodyVelocity` and the rest): the deprecated list itself only deprecates their lowercase properties.
- — [Roblox deprecated.md](https://create.roblox.com/docs/reference/engine/deprecated.md)
- A DevForum answer recommends `LinearVelocity` or `VectorForce` over `BodyVelocity`, and EL4CTEO's skills treat `BodyVelocity` as something to avoid. — [DevForum](https://devforum.roblox.com/t/bodyvelocity-wont-disconnect/4090452), [EL4CTEO](https://github.com/el4cteo/roblox-skills)

**Common LLM failure modes (community reports)**
- Client-authoritative shops and damage. The rule to give agents is "client input is a request" that the server validates.
- ModuleScripts assumed to share state between client and server, when each side gets its own copy.
- `wait`, `spawn` and `delay`.
- Undisconnected `Humanoid.Died` and `RenderStepped` connections.
- Invented APIs, or working calls "modernized" to different names.
- Duplicate DataStore wrappers or inventory systems written in a later session.
- — [DEV/kelvaro, Nov 2026](https://dev.to/kelvaro/luau-patterns-i-keep-re-explaining-to-my-ai-assistant-and-how-i-stopped-3a8k)
- Multiplayer sync was the main failure in a game built only with Assistant. The code looked plausible, but players saw different states, with towers visible on one client and missing on the other. Fixing it required the author to learn RemoteEvents: "shifts the skill, it doesn't remove it". — [Cognito Coding, 29 Jun 2026](https://cognitocoding.com/blog/vibe-coding-a-roblox-game-with-ai)
- An agent-like tool reported updated code while Studio still showed the old version. — [DevForum Vibe Code City thread](https://devforum.roblox.com/t/vibe-code-city-a-plugin-for-professional-vibe-coders/4571091)
- AI-inserted Creator Store models should be checked for scripts before publishing, because free models can carry backdoors. — [Greenlit Books (community)](https://greenlitbooks.com/field-notes/should-you-still-use-roblox-studio-mcp)

### Inferences
- For a Claude Code user on macOS, the sensible default is:
  - **Script Sync**, if they want to stay Studio-first and keep UI and parts in Studio, or **Rojo**, if they want everything in git.
  - The built-in MCP for playtests, Output, screenshots, the DataModel and UI.
  - A CLAUDE.md that states the suffix mapping for whichever sync tool is used, plus server authority, the `task` library and the deprecated-API rules.
  - The `llms.txt` and `deprecated.md` URLs referenced in CLAUDE.md.
- Script edits over MCP (`multi_edit`) are reported to cost about 4x more than file sync. That supports keeping scripts as files.

### Gaps
- No primary source was found for luau-lsp or Selene behaviour with Script Sync's suffixes.
- Whether any CLAUDE.md template measurably reduced errors is anecdotal only.

## 5. Subagent and multi-agent patterns for Roblox game dev

### Takeaway
Roblox ships one agent pattern ready-made: the `explore` and `playtest` subagents inside the MCP server. The playtest subagent runs on Roblox's model, outside your context. Claude Code's general tools apply on top: subagents, worktrees, agent teams and `/batch`. **The bottleneck is that Studio is one shared, mutable state:**
- one place per Studio instance
- one synced folder per place
- no branch and merge until "early 2027".

So parallel agents work only if each owns separate files or a separate Studio instance, and playtesting is serialized. No Roblox-specific multi-agent case study was found.

### Cited Findings
- Claude Code options:
  - **Subagents:** their own context, returning summaries.
  - **Agent view** (`claude agents`): a research preview.
  - **Agent teams:** experimental, disabled by default. They have **no** worktree isolation, so "partition the work so each teammate owns a different set of files".
  - **Dynamic workflows.**
  - **Worktrees:** a separate checkout per session or subagent.
  - **`/batch`:** splits a change into 5 to 30 subagents, each isolated in its own worktree.
  - Running several sessions multiplies token usage.
  - — [Claude Code docs: Run agents in parallel](https://code.claude.com/docs/en/agents)
- Subagents can be pinned to a worktree with `isolation: worktree` in agent frontmatter. — [Boris Cherny on Threads](https://www.threads.com/@boris_cherny/post/DVAAruogVK4/custom-agents-support-git-worktrees-you-can-also-make-subagents-always-run-in)
- Agent files can declare MCP servers inline, scoped to that subagent. Project agent files load them only after the folder is trusted. — [Claude Code docs: MCP](https://code.claude.com/docs/en/mcp)
- Roblox's playtest subagent:
  - Isolates context: "each playtest reduces to your instructions and the returned report".
  - Runs on a separate model.
  - Codex subagents calling it timed out.
  - Multiplayer and multi-agent tests are on the roadmap.
  - — [DevForum Playtest Agent](https://devforum.roblox.com/t/studio-beta-studio-assistant-mcp-playtest-agent/4566767)
- Roblox's planned features:
  - "parallel agent runs" and "long-form cloud agent workflows" (Apr 2026, no dates). — [Roblox newsroom](https://about.roblox.com/newsroom/2026/04/roblox-studio-going-agentic)
  - "Branch and merge place files" with property- and script-level conflict resolution (early 2027). — [Creator Roadmap Fall 2026](https://devforum.roblox.com/t/creator-roadmap-2026-fall-update/4880208)
- Built-in MCP multi-Studio: every call carries `studio_id`, and multi-instance support was experimental at launch. — [Roblox docs](https://create.roblox.com/docs/studio/mcp), [DevForum 5 Mar 2026](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)
- Script Sync warns against several editors changing the same synced script at the same time. — [Roblox docs: Script Sync](https://create.roblox.com/docs/scripting/sync)
- Hawknet, a paid tool, advertises "multi-agent file locking", which signals that conflicting concurrent edits are a known problem. This is a vendor claim. — [DevForum, Jan 2026](https://devforum.roblox.com/t/we-built-a-full-game-with-2-people-using-ai-in-studio-heres-the-tool/4308613)
- A general (non-Roblox) anecdote: 79 Claude Code subagents shared one checkout without worktrees and needed locks to avoid collisions. — [DEV: rulestack](https://dev.to/rulestack/79-claude-code-subagents-shared-one-git-checkout-with-no-worktrees-two-mkdir-locks-queued-the-39hd)

### Inferences
**Patterns likely to work:**
- **Split by system into folders** (combat, UI, data, each its own ModuleScript tree), with one agent owning each folder in the same checkout, because Script Sync or Rojo point at one folder.
- **Read-only helpers** that use only the read tools: an "explorer" that maps the DataModel, a reviewer that checks diffs against security and deprecation rules, and a docs-lookup agent.
- **One playtester:** a single agent or Roblox's playtest subagent that owns `start_stop_play`, `get_console_output` and `screen_capture`, run after each change.

**Pitfalls:**
- Git worktrees only help if each worktree has its own synced Studio instance (`rojo serve` on a different port, or a separate Studio window and place file). Otherwise only the main checkout reaches Studio.
- Two agents calling `start_stop_play` on the same Studio will collide.
- MCP-driven DataModel edits such as parts and UI aren't in git with Script Sync, so they can't be merged across worktrees.

### Gaps
- No documented Roblox-specific case of parallel Claude Code agents with worktrees and Rojo or Script Sync was found. The patterns above are inferred, not reported.
- No data was found on context-window pressure from MCP tool lists in Roblox projects.

## 6. Notable examples and case studies of AI-built Roblox games

### Takeaway
Reports exist, but they are thin, mostly anecdotal and often promotional. No well-documented commercially successful Roblox game "built mostly by Claude Code" was found. The consistent lesson: single-player logic comes quickly; multiplayer replication, UI interaction and security are where agents fail; and the human must understand client/server architecture to steer.

### Cited Findings
- **"Lane Clash"** (29 Jun 2026): a 1v1 to 3v3 tower defence game built with Roblox Studio Assistant only (not Claude Code) and no hand-written Luau, in 16 phases.
  - **Worked:** solo logic was fast.
  - **Failed:** multiplayer sync.
  - **Lesson:** "vibe coding shifts the skill, it doesn't remove it".
  - — [Cognito Coding](https://cognitocoding.com/blog/vibe-coding-a-roblox-game-with-ai)
- **White Hawk studio** (2-person team, Jan 2026): claims a "full game" with combat, skill trees, datastores and UI, built with their paid Hawknet MCP bridge across Claude Code, Codex and Cursor.
  - **Unnamed game:** the game is never named, and one commenter called it a "watered down" copy of Rogue Lineage.
  - **Weak demo:** the demo showed "a single-line problem".
  - **Security flags:** obfuscated code, an unsigned exe and leaked OAuth credentials.
  - — [DevForum](https://devforum.roblox.com/t/we-built-a-full-game-with-2-people-using-ai-in-studio-heres-the-tool/4308613)
- **xQc:** an X post claims the streamer spent about $2,000 using "Claude Fable 5.2" on a vibe-coded Roblox game that is still unfinished. This is a single social post and is **unverified**. — [X: @konemuted](https://x.com/konemuted/status/2130925887369728459)
- **YouTube:** "I Fully Vibe Coded a Roblox Game Then Let Testers Break It". Its content was not reviewed. — [YouTube](https://www.youtube.com/watch?v=U29_vHPp92c)
- **luismori.dev:** worked examples of a coin pickup, a leaderboard, a 10-stage obby, a deprecated-API rewrite with `multi_edit` and an NPC state machine, all via Claude Code and the built-in MCP. No finished game or outcomes are reported. — [luismori.dev](https://luismori.dev/article/roblox-game-development-with-mcp/)
- **Slate** (Apr 2026) vibe-coded a video game with Claude Code and called the result "weird". It is not confirmed to be Roblox. — [Slate](https://slate.com/technology/2026/04/ai-vibe-coding-video-game.html)
- **Community sentiment on DevForum:** many replies criticise "AI slop" and worry that beginners won't learn. Some praise playtest automation for QA. Several want humans to stay involved at each step. — [DevForum 21 Feb 2026](https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631), [DevForum 5 Mar 2026](https://devforum.roblox.com/t/assistant-updates-studio-built-in-mcp-server-and-playtest-automation/4474643)
- **Adoption scale:** 44% of the top 1,000 creators used Assistant or MCP tools between March and April 2026. This shows professional uptake, not AI-built games. — [Roblox newsroom](https://about.roblox.com/newsroom/2026/04/roblox-studio-going-agentic)

### Inferences
- The realistic expectation for a solo developer with Claude Code: fast prototyping of mechanics and UI scaffolding, with heavy human attention needed on replication (RemoteEvents), DataStores and game feel. A "playtest, read logs, fix" loop through MCP is the main productivity gain.

### Gaps
- Searches found no r/robloxgamedev threads or Hacker News discussions on this topic (the search engine returned none). Reddit and HN sentiment is therefore not represented.
- No verified revenue or player-count data was found for any game built mostly by an AI agent.
