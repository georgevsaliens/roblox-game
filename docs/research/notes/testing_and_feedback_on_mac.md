# Viewing, playtesting and automatically testing a Roblox game on macOS, with agent-drivable feedback loops (state as of Dec 2026)

## 1. Roblox Studio on macOS: install, performance, testing modes, shortcuts, hot-reload, Mac-specific limits

### Takeaway
Studio runs natively on Apple Silicon and offers four local test modes: Test/Play (F5), Test Here, Run (F8), and Server & Clients (F7, up to 8 simulated clients). Stop is Shift+F5. Mac-specific differences are small: Option replaces Alt, VR testing is Windows-only, and there is a Mac-only `--background` launch flag. I found no documented guarantee that Rojo or Script Sync edits reach scripts that are already running in a playtest. Assume a change needs a stop and restart (Shift+F5, then F5).

### Cited Findings
- **Testing modes (official docs):**
  - **Test (F5)** puts your avatar at a SpawnLocation, or near (0, 100, 0) if there is none.
  - **Test Here** puts your avatar at the camera's position.
  - **Run (F8)** simulates the game with no avatar, using Studio camera controls.
  - **Server & Clients (F7)** opens one Studio session as the server and one or more as clients: "Usually 1–2 clients is sufficient, although you can simulate up to eight."
  - **Stop (Shift+F5)** resets objects to their pre-playtest state. In multi-client mode, **End Session** closes every simulated client and the server.

  Source: [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes). The current doc calls the first two modes "Test" and "Test Here"; older material and users say "Play" and "Play Here".
- In Test and Test Here you can switch between the client and server simulations. Client view has a blue viewport border, and server output is labelled green in Output. Pause/Resume pauses physics and animation, and Step Forward advances 1/60 s. Scripts keep running while paused, and some RunService callbacks (PreRender, Heartbeat, RenderStepped) keep firing — [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes)
- **Device Simulator** previews screen size, pixel density, the on-screen keyboard and touch input. **Controller Emulator** covers gamepads, VR controllers, handhelds and TV remotes. Studio also has a **Network Simulator** (latency, jitter, packet loss), a **Player Emulator** (locale and region, including pseudolocalization) and a **Party Simulator** — [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes)
- **Scripted testing:** "StudioDeviceSimulatorService, StudioTestService, and VirtualInput let plugins or build pipelines drive testing. They do nothing in published experiences." — [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes)
- **Mac-specific behaviour:**
  - Testing in VR is "only supported on Windows".
  - Shortcuts that use Alt on Windows use Option on Mac (for example Option+1 locks the mouse in VR emulation).

  Source: [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes)
- Only one Team Test session can run at a time. `LogService:GetLogHistoryAsync()` reads collaborators' logs, but only during a Team Test — [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes)
- **Apple Silicon:**
  - Roblox announced native Apple Silicon builds of the client and Studio, rolling out from release 582 (2023), with better performance, battery life and build speed — [DevForum – Native Support for Apple Silicon](https://devforum.roblox.com/t/native-support-for-apple-silicon-better-performance-and-improved-battery-life/2478678)
  - User reports at the time were mixed. Some said the native build was less stable than Rosetta; others said the main gain was battery life — [same thread](https://devforum.roblox.com/t/native-support-for-apple-silicon-better-performance-and-improved-battery-life/2478678?page=2)
- A DevForum bug report says the **Studio installer** on Apple Silicon still requires Rosetta 2, even though Studio itself is native — [DevForum – installer requires Rosetta 2](https://devforum.roblox.com/t/roblox-studio-installer-on-apple-silicon-requires-rosetta-2-despite-native-apple-silicon-support-within-studio/3789309)
- **Mac binary paths:**
  - Studio: `/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio` — [Roblox Docs – Studio CLI](https://create.roblox.com/docs/en-us/studio/command-line-interface)
  - Built-in MCP server: `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP` — [Roblox Docs – Studio MCP](https://create.roblox.com/docs/en-us/studio/mcp)
- **`--background` (Mac only):** "Launches Studio without bringing its window to the foreground." — [Roblox Docs – Studio CLI](https://create.roblox.com/docs/en-us/studio/command-line-interface)
- **Rendering when Studio is not in front:** Studio drops to about 15 fps in the background. A minimized window or a sleeping display stops rendering, so screenshots can fail. The tool that captures screenshots needs the macOS Screen Recording permission — [Ilm-Alan/roblox-cli README](https://github.com/Ilm-Alan/roblox-cli)
- **Built-in Script Sync** is Roblox's own file sync, an alternative to Rojo:
  - Enable it by right-clicking a folder in Explorer and choosing Script Sync > Sync with Directory…
  - File names map to script types: `.server.luau`, `.client.luau` and `.local.luau` are scripts with the matching RunContext; a plain `.luau` is a ModuleScript.
  - It syncs only Script, LocalScript, ModuleScript and Folder instances. Scripts that carry attributes or tags can lose data.
  - For "the file system as the source of truth", the docs recommend Rojo instead.
  - The page says nothing about how edits behave during a playtest.

  Source: [Roblox Docs – Script Sync](https://create.roblox.com/docs/en-us/scripting/sync). A beta announcement thread also exists: [DevForum – Studio Script Sync now in beta](https://devforum.roblox.com/t/studio-script-sync-now-in-beta/4065468)
- **Rojo and playtests:**
  - Rojo 7.5.0 (25 Apr 2025) "Added experimental setting for Auto Connect in playtests" (#840).
  - Rojo 7.6.0 (10 Oct 2025) "Fixed `Auto Connect Playtest Server` no longer functioning due to Roblox change".
  - The latest release is 7.7.1 (dated 1 Oct 2026 on the changelog).

  Source: [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- One user reported that Rojo edits sometimes did not carry into playtests, and that syncing slowed from near-instant to about a minute. Reinstalling the stable plugin from Rojo's GitHub releases fixed it — [DevForum – Rojo slow syncing](https://devforum.roblox.com/t/2580915)

### Inferences
- The Rojo "Auto Connect Playtest Server" setting suggests the plugin can reconnect inside the playtest server's DataModel, so file edits could update script Source mid-play. Already-running scripts would not re-execute, though; only newly required or cloned scripts would pick up the change. In practice the reliable agent loop is: edit file, Rojo syncs to the edit DataModel, then stop (Shift+F5) and start (F5) again.
- On a MacBook, F5, F7 and F8 may need the Fn key unless "Use F1, F2, etc. keys as standard function keys" is turned on in macOS settings. This is general macOS behaviour, not from a Roblox source.
- For agent-driven screenshots and video, keep Studio's window visible and stop the display from sleeping (for example with `caffeinate -d`). Background throttling and the paused rendering when minimized are what break captures.

### Gaps
- No official Roblox statement on whether Rojo, Argon or Script Sync edits hot-reload into a running playtest. Argon's playtest behaviour was not researched.
- No 2026 benchmarks of Studio on M1–M4 Macs; the performance evidence is from 2023.
- The docs give no keyboard shortcut for Test Here or for opening the Device Simulator.

## 2. Unit testing frameworks: Jest-Lua, TestEZ, others

### Takeaway
Jest Lua (`jsdotlua/jest-lua`, a Luau port of Jest 27.4.7, used inside Roblox) is the current standard. TestEZ is legacy, and both Roblox and the community document migrating away from it. Jest Lua runs only inside a Roblox engine: Studio, the Studio CLI, or Open Cloud Luau Execution. Pure-logic tests can run outside Roblox in Lune or Lute, with community frameworks such as LuneTest.

### Cited Findings
- **Jest Lua basics:**
  - It "can currently only run inside of Roblox", is used internally by Roblox, and "should be considered battle-tested and ready for production use".
  - It is aligned to Jest v27.4.7. Wally example: `JestGlobals = "jsdotlua/jest-globals@3.10.0"`.
  - The README asks for help porting it to Lune or Luvit (issue #2).
  - Docs site: https://jsdotlua.github.io/jest-lua/

  Source: [jsdotlua/jest-lua](https://github.com/jsdotlua/jest-lua)
- **Jest Lua v3 changes:**
  - Globals are not injected; `describe`, `it` and `expect` must be required from JestGlobals.
  - `Jest.runCLI` replaces `TestEZ.TestBootstrap:run`, and a `jest.config.lua` is required.
  - It needs the `EnableLoadModule` fast flag.

  Sources: [Jest Lua – upgrading to Jest 3](https://jsdotlua.github.io/jest-lua/upgrading-to-jest3), [Jest Lua – TestEZ migration](https://jsdotlua.github.io/jest-lua/testez-migration). The flag requirement comes from a search summary of these pages; I did not read it on the page myself.
- **Matcher changes from TestEZ:**
  - `.to.equal` becomes `.toBe`.
  - `.toEqual` is a deep comparison.
  - `.to.be.ok()` becomes `.never.toBeNil()`.

  Source: [Jest Lua – TestEZ migration](https://jsdotlua.github.io/jest-lua/testez-migration)
- **TestEZ status:** A DevForum post says TestEZ is archived and that Roblox moved to its Luau Jest port. No official archive announcement was found — [DevForum – "You, yes you, need more tests"](https://devforum.roblox.com/t/you-yes-you-need-more-tests/3622442); repo: [Roblox/TestEZ](https://github.com/Roblox/TestEZ)
- **Fast Flag allowlist:** Roblox added an allowlist that limits which flags `ClientAppSettings.json` can set locally. A flag not on the list may have no effect — [DevForum – Allowlist for local client configuration via Fast Flags](https://devforum.roblox.com/t/allowlist-for-local-client-configuration-via-fast-flags/3966569). Roblox clears the ClientSettings folder on every update — [DevForum – FFlag file locations](https://devforum.roblox.com/t/fast-flags-clientappsettingsjson-folder-locations-for-most-os-eg-windows-macos-android-and-ios/3180597)
- **For roblox-ts:**
  - `@isentinel/jest-roblox` runs roblox-ts and pure Luau Jest tests inside Roblox, maps Luau errors back to `.ts` lines, and expects `@rbxts/jest` or `roblox/jest` in the place — [christopher-buss/jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)
  - A legacy `@rbxts/testez` package also exists — [npm @rbxts/testez](https://npmjs.com/package/@rbxts/testez)
- **LuneTest** (DevForum, 4 Oct 2026) is a testing framework for Rojo projects:
  - Unit specs run in Lune against the Rojo-built place, without Studio.
  - `LuneTest.network` runs client and server code together in Lune to test RemoteEvents and RemoteFunctions.
  - End-to-end specs are tried in Lune first. Only the failures are re-run in a real Studio Play session, which is started in the background and closed afterwards.
  - Cloud mode runs on Roblox servers through Open Cloud Luau Execution.
  - It is "tested mostly on macOS".

  Source: [DevForum – LuneTest](https://devforum.roblox.com/t/lunetest-test-your-roblox-game-from-the-terminal/4914875)
- A reply to the LuneTest post warns that "Lune's Luau differs noticeably from Roblox's" and suggests LuneBlox, a standalone runtime that aims to run Luau the way Roblox does — [same thread](https://devforum.roblox.com/t/lunetest-test-your-roblox-game-from-the-terminal/4914875)
- Nexus Unit Testing is an older Studio-plugin UI for running tests — [DevForum – Nexus Unit Testing](https://devforum.roblox.com/t/nexus-unit-testing-automation-testing-user-interface-for-roblox-studio/468645)

### Inferences
- For a new project in late 2026, use Jest Lua for anything that touches Roblox APIs, and keep pure game rules in plain ModuleScripts with no service calls, so the same specs (or a lightweight runner) can also run under Lune for sub-second feedback.
- Because the Fast Flag allowlist exists and updates wipe `ClientSettings`, the `EnableLoadModule` requirement is a known friction point for running Jest Lua in local Studio on Mac. Tools such as jest-roblox-cli and LuneTest probably handle this, but that is unverified.

### Gaps
- Whether `FFlagEnableLoadModule` is on the local Fast Flag allowlist, and the exact `ClientAppSettings.json` path for Studio on Mac (likely inside `RobloxStudio.app/Contents/MacOS/ClientSettings/`; not confirmed).
- No release tag or date was visible on the jest-lua GitHub page. The latest Wally version beyond 3.10.0 was not confirmed.

## 3. Running tests headlessly or from a terminal: Studio CLI, run-in-roblox, Open Cloud Luau Execution, Lune, roblox-ts

### Takeaway
There are three viable routes in 2026:
- **Studio's own CLI**, which works on Mac: `RobloxStudio --task RunScript --localPlaceFile … --runScriptFile … --outputFile … --quitAfterExecution`, optionally with `--background`.
- **Open Cloud Luau Execution**, which needs no Studio: POST a script, poll the task, read the logs. Limits are 5 task creations per minute, 5-minute runs, and no physics or auto-running scripts.
- **Lune or Lute** for pure logic.

jest-roblox-cli wraps the first two behind one command with agent-friendly output and exit codes. run-in-roblox looks effectively superseded.

### Cited Findings
- **Studio CLI `RunScript`:**
  - Runs a Luau script after the place loads, "at the same permission level as the command bar".
  - Flags: `--runScriptFile <abs path>` (required); `--placeId` and `--universeId`, or `--localPlaceFile` (optional); `--outputFile <path>`; `--quitAfterExecution`. With no place given, it opens the empty Baseplate.
  - Example: `RobloxStudio.exe --task RunScript --placeId 74265016723074 --universeId 7127583708 --runScriptFile smokeTest.luau --outputFile out.log --quitAfterExecution`
  - The Mac binary is `/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio`.
  - Arguments use a double dash and are case-insensitive.
  - When launched from the command line, Studio "pipes verbose logs to `stdout`".
  - Other tasks: `EditPlace`, `EditPlaceRevision`, `EditFile --localPlaceFile`, `TryAsset`. `--api`, `--fullApi` and `--apiV2` dump the API surface as JSON.

  Source: [Roblox Docs – Studio command-line interface](https://create.roblox.com/docs/en-us/studio/command-line-interface)
- A third-party agent-skill write-up reports two things about `--task RunScript` on macOS: the launch can hand off to an already-open Studio, and the exit code is 0 even when the script errors, so a wrapper must parse the output for a pass/fail marker. The write-up says its live macOS CI run was still pending — [scenario-labs/skills – Roblox tooling procedures](https://github.com/scenario-labs/skills/blob/main/skills/game-engines/roblox/scenario-roblox-tooling/references/procedures.md)
- `Gravemind1142/roblox-studio-run` runs Studio headless with a `--script` flag on a hidden Windows desktop. A script "passes" if it does not throw, and syntax errors give exit 1 with no line number. No macOS support was found — [roblox-studio-run](https://github.com/Gravemind1142/roblox-studio-run)
- **run-in-roblox:**
  - Usage: `run-in-roblox --place MyPlace.rbxlx --script starter-script.lua`; install with `cargo install run-in-roblox` or Foreman (`version = "0.3.0"`).
  - The repo is not marked archived, but it has only 27 commits, 14 open issues, no visible releases, and no stated platform support.

  Source: [rojo-rbx/run-in-roblox](https://github.com/rojo-rbx/run-in-roblox)
- **Open Cloud Luau Execution: endpoints.** Base `https://apis.roblox.com`, all marked Stable:
  - `POST /cloud/v2/universes/{universe_id}/places/{place_id}/luau-execution-session-tasks` (runs against the current place version)
  - `POST /cloud/v2/universes/{universe_id}/places/{place_id}/versions/{version_id}/luau-execution-session-tasks`
  - `GET …/versions/{version_id}/luau-execution-sessions/{session_id}/tasks/{task_id}` (poll; `view=BASIC|FULL`)
  - `GET …/tasks/{task_id}/logs` (`view=FLAT|STRUCTURED`, `maxPageSize` ≤ 10000, `pageToken`)
  - `POST /cloud/v2/universes/{universe_id}/luau-execution-session-task-binary-inputs`

  Source: [Roblox Docs – Luau Execution (Open Cloud)](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- **Open Cloud Luau Execution: auth and request.**
  - Header `x-api-key`. Scopes: `universe.place.luau-execution-session:write` to create tasks; `:read` or `:write` to get tasks and logs.
  - Body: `script`; `timeout` (default and maximum 5 min); optional `binaryInput`; optional `enableBinaryOutput`.
  - `state` is one of `QUEUED`, `PROCESSING`, `CANCELLED`, `COMPLETE`, `FAILED`.
  - `output.results` holds the JSON-serialised return values; Instances come back as `null`.
  - `error.code` is one of `SCRIPT_ERROR`, `DEADLINE_EXCEEDED`, `OUTPUT_SIZE_LIMIT_EXCEEDED`, `INTERNAL_ERROR`.
  - Structured log entries carry `messageType` `OUTPUT`, `INFO`, `WARNING` or `ERROR`.

  Source: [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- **Open Cloud Luau Execution: limits.**
  - Script up to 4 MB; return values up to 4 MB of JSON.
  - 10 incomplete tasks per place; more gives HTTP 429.
  - Logs retained up to 450 KB, oldest dropped first. Task info kept 24 h.
  - Binary input up to 100 MiB; binary output up to 256 MiB.
  - Rate limits per API-key owner: **create task 5/min**, get task 200/min, list logs 45/min. Retry 429s with exponential backoff starting at 1 s.

  Source: [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- **Open Cloud Luau Execution: environment.**
  - "Physics simulation does not run."
  - "Server and local scripts do not run automatically."
  - DataModel changes are local to the task and are not persisted.
  - DataStores and other cloud-data APIs can be called ("Exercise caution").

  Source: [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- **Concurrency limit conflict:** Roblox's own `place-ci-cd-demo` README says Luau Execution is "limited to two concurrent requests per universe" and uses a GitHub Actions concurrency group to avoid failures. The current docs say 10 incomplete tasks per place. The README is probably out of date — [Roblox/place-ci-cd-demo](https://github.com/Roblox/place-ci-cd-demo); contradicted by [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- An older DevForum thread argued that Open Cloud script execution was "unworkable for most testing use cases". The example given was that a large React/jest-lua suite taking about 45 s locally was too slow through the API. I saw this only as a search snippet and did not open the post; it may predate the current limits — [DevForum – Open Cloud script execution is unworkable for most testing use cases](https://devforum.roblox.com/t/open-cloud-script-execution-is-unworkable-for-most-testing-use-cases/3357898)
- A DevForum thread confirms Jest runs through the Luau Execution API once a fix landed in `jsdotlua/jest-lua`, and others report running unit tests in CI this way — [DevForum – [Beta] Open Cloud Engine API for Executing Luau](https://devforum.roblox.com/t/beta-open-cloud-engine-api-for-executing-luau/3172185)
- **jest-roblox-cli (`@isentinel/jest-roblox`): install and backends.**
  - Install: `npm install -D @isentinel/jest-roblox` (Node 26+, `rojo` on PATH). A standalone binary for macOS Apple Silicon installs via `rokit add christopher-buss/jest-roblox-cli` or `mise use github:christopher-buss/jest-roblox-cli`.
  - Backends:
    - `studio-cli` starts a hidden Studio, runs the tests and quits; supports coverage.
    - `open-cloud` uploads the place and runs it as a Luau task.
    - `studio` attaches to an already-open Studio through the `JestRobloxRunner.rbxm` plugin; no coverage.
    - `auto` uses `studio-cli` if Studio is installed, otherwise `open-cloud`.

  Source: [christopher-buss/jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)
- **jest-roblox-cli: commands and output.**
  - Environment for Open Cloud: `ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_UNIVERSE_ID`, `ROBLOX_PLACE_ID`.
  - Commands: `jest-roblox`, `jest-roblox -t "should spawn"`, `jest-roblox related src/util.luau`, `jest-roblox --changed main`, `jest-roblox --coverage`, `jest-roblox --gameOutput game-logs.txt`.
  - Output modes: human-readable, an "AI agent" format, JSON, and GitHub Actions annotations. Each run is also written to `.jest-roblox/last-run.log`.
  - Exit codes: 0 pass; 1 test failure, timeout or coverage below threshold; 2 config, place or backend error; 3 Roblox failed to run the task.

  Source: [christopher-buss/jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)
- **Lune for pure logic:**
  - Lune's maintainers say running full Roblox games outside Roblox is not its purpose — [lune-org/lune](https://github.com/lune-org/lune)
  - An example repo keeps pure game logic under `src/shared` with no Roblox APIs, unit-tests it with `lune run test`, and runs every quality gate with `lune run check` — [dinoderek/rob](https://github.com/dinoderek/rob)
  - LuneTest commands: `lune run test`, `lune run test unit Economy`, `lune run test unit` (for CI), `lune run test --cloud` — [DevForum – LuneTest](https://devforum.roblox.com/t/lunetest-test-your-roblox-game-from-the-terminal/4914875)

### Inferences
- **Fastest local Mac route an agent can call, built from the documented flags (not tested here):**
  `rojo build default.project.json -o /tmp/test.rbxl && /Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio --task RunScript --localPlaceFile /tmp/test.rbxl --runScriptFile "$PWD/tests/run.luau" --outputFile /tmp/out.log --quitAfterExecution --background`
  The test script should print a clear pass/fail marker (for example `TESTS_PASSED` or `TESTS_FAILED n`) because the exit code may not reflect failures. RunScript runs in the edit DataModel at command-bar level, so it suits module and unit tests, not full client/server gameplay. jest-roblox-cli's `studio-cli` backend probably wraps this same mechanism.
- **Open Cloud's 5 creates per minute** caps an agent at about 5 remote test runs per minute per API-key owner. Each run also needs a place upload first. That fits CI or a "verify before commit" step, not a tight edit loop.
- **run-in-roblox** should be treated as legacy. The official `--task RunScript`, jest-roblox-cli and LuneTest cover its use case with current maintenance.

### Gaps
- The exact Open Cloud place-upload endpoint (Place Publishing API) was not fetched. The demo needs scope `universe.places:write`.
- Open Cloud Luau Execution pricing: the docs say nothing about cost. No source found; it appears to be free with the rate limits above, but that is unconfirmed.
- Whether `--task RunScript` on macOS reliably starts a separate Studio instance when one is already open, and what exit code it returns, is not verified by an official source.
- I did not open the full text of the older "unworkable" DevForum thread.

## 4. Getting runtime feedback to the agent: logs, MCP, screenshots, LogService, HTTP bridge

### Takeaway
The best agent feedback channel in late 2026 is the **official Studio MCP server**, built into Studio. Enable it in Assistant > Manage MCP Servers; on Mac, point the client at `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. It can start and stop playtests, read console output, run Luau in Edit, Server or Client contexts, take screenshots and video, and simulate player input. For a CLI-shaped alternative there is `roblox-cli`, a macOS-first daemon and plugin. Raw Studio logs live in `~/Library/Logs/Roblox`.

### Cited Findings
- **Official Studio MCP server: setup.**
  - It is built into Studio. Enable it under Assistant > … > Manage MCP Servers > "Enable Studio as MCP server"; a green indicator shows connected clients.
  - Transport is stdio. "Quick connect" supports Claude Code, Codex CLI, Cursor, Claude Desktop, Gemini CLI, VS Code and Antigravity.
  - Mac JSON config: `{"mcpServers":{"Roblox_Studio":{"command":"/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"}}}`

  Source: [Roblox Docs – Studio MCP server](https://create.roblox.com/docs/en-us/studio/mcp)
- **Official Studio MCP server: tools.**
  - Playtesting: `get_studio_state`, `start_stop_play`, `get_console_output`, `screen_capture` (screenshots by default; can record video during playtests).
  - Luau: `execute_luau` (requires `datamodel_type` Edit, Client or Server).
  - Player input: `character_navigation`, `user_keyboard_input`, `user_mouse_input`.
  - Scripts: `script_read`, `multi_edit`, `script_search`, `script_grep`.
  - DataModel: `search_game_tree`, `inspect_instance`, `subagent`.
  - Places: `list_place`, `open_place`, `save_place`, `close_place`.
  - Session: `list_roblox_studios`.
  - Also asset-generation tools and `submit_feedback`.

  Source: [Roblox Docs – Studio MCP server](https://create.roblox.com/docs/en-us/studio/mcp)
- **Official Studio MCP server: caveats.**
  - Every call needs a `studio_id`, which can change after a place is closed; call `list_roblox_studios` again.
  - MCP clients can read and modify any place you can open, not only the open one.
  - `save_place` never publishes.
  - `submit_feedback` can send reports without asking first, though the agent tells you each time.

  Source: [Roblox Docs – Studio MCP server](https://create.roblox.com/docs/en-us/studio/mcp)
- **Tool-name history:** In Feb 2026 Roblox added `get_console_output`, `start_stop_play`, `run_script_in_play_mode` (runs a script in play mode and auto-stops, returning logs, errors and duration) and `get_studio_mode` (v0.2.365, 25 Feb 2026). Fixes in that release addressed agents "falling out of sync, getting stuck in loops" — [DevForum – Studio MCP Server Updates](https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631). The current docs list `get_studio_state` and `screen_capture` but not `run_script_in_play_mode` or `get_studio_mode`, so the names have changed since February.
- The older open-source `Roblox/studio-rust-mcp-server` is retired. Its README says investment moved to the built-in server — [Roblox/studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server)
- **`roblox-cli`** (Ilm-Alan) is a "developer-first command line for driving live Roblox Studio on macOS and Windows" for LLM agents. It has a persistent TypeScript daemon on loopback with authentication, and a generated Studio plugin that dials out to it.
  - Commands: `roblox setup`, `roblox daemon start`, `roblox open`, `roblox eval` (edit DataModel or a server/client peer), `roblox logs --follow/--tail/--cursor` (NDJSON with a resumable `next_cursor`; 1 MiB buffer per peer), `roblox screenshot --crop viewport --out …`, `roblox test play --players N --record --detach`, `roblox test stop`, `roblox test status`.
  - Native window capture needs macOS and the Screen Recording permission. Recording needs macOS 15+.

  Source: [Ilm-Alan/roblox-cli](https://github.com/Ilm-Alan/roblox-cli)
- **Log files on Mac:** `~/Library/Logs/Roblox`. Sort by Last Modified and take the newest `log_xxxxx_x.txt`. Logs can contain sensitive information — [DevForum – How to post a Bug Report](https://devforum.roblox.com/t/how-to-post-a-bug-report/24388/12); [Roblox Help – Uninstall/Reinstall](https://en.help.roblox.com/hc/en-us/articles/203312990)
- Studio launched from the CLI pipes verbose logs to stdout, and `--outputFile` captures the RunScript output — [Roblox Docs – Studio CLI](https://create.roblox.com/docs/en-us/studio/command-line-interface)
- Open Cloud Luau Execution returns each `print()` as one log line (FLAT view) or as typed entries (STRUCTURED view) — [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- jest-roblox-cli `--gameOutput game-logs.txt` saves the game's print, warn and error output — [jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)
- **HTTP bridge to localhost:**
  - HttpService must be enabled under File > Experience Settings > Security > Allow HTTP Requests — [Roblox Docs – In-game HTTP requests](https://create.roblox.com/docs/en-us/cloud-services/http-service)
  - Requests to localhost work from Studio because Studio runs on your machine; they cannot work from live servers — [DevForum – How to access localhost using HttpService in Studio](https://devforum.roblox.com/t/how-to-access-localhost-using-httpservice-in-roblox-studio/1496085)
  - Reports conflict: one user hit "Trust check failed" on localhost — [DevForum – Can't make HTTP request on localhost](https://devforum.roblox.com/t/cant-make-http-request-on-localhost-in-studio/1288931)
  - Plugins can reach localhost or 127.0.0.1, with a per-domain permission prompt — [Roblox Docs – HttpService](https://create.roblox.com/docs/cloud-services/http-service)
- Script Sync docs: "It is currently not possible to control Roblox Studio's debugger from an external development environment." — [Roblox Docs – Script Sync](https://create.roblox.com/docs/en-us/scripting/sync)

### Inferences
- **For Claude Code on Mac**, the simplest setup is the Studio quick-connect toggle, or `claude mcp add Roblox_Studio -- /Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`. That command is built from the documented binary path and Claude Code's standard syntax; it is not in Roblox's docs.
- **A home-made bridge** is a fallback for when MCP is unavailable or flaky. A Studio-only module hooks `LogService.MessageOut` and POSTs batches to a small local HTTP server that the agent tails. Guard it with `RunService:IsStudio()`. The plugin route (roblox-cli's design) avoids the game-side HttpService permission problems.
- **Screenshots** have three routes, in order of preference: MCP `screen_capture`, then `roblox screenshot`, then macOS `screencapture -l <windowid>`. All of them need Studio visible and not minimized.

### Gaps
- The exact log-file naming scheme for Studio versus the client in `~/Library/Logs/Roblox`, and whether Output-window prints appear verbatim there, were not confirmed by an official source.
- No official latency figures for `get_console_output` or `start_stop_play` round-trips.

## 5. CI on GitHub Actions: Selene, StyLua, luau-lsp, tests via Open Cloud

### Takeaway
Roblox's reference pipeline (`Roblox/place-ci-cd-demo`) runs Selene, then StyLua, then a Rojo build, uploads the place to a test place, and runs the tests through Luau Execution. Add `luau-lsp analyze` for type checking, and pin tool versions with Rokit (or Foreman, which the demo uses). jest-roblox-cli can produce GitHub Actions annotations directly.

### Cited Findings
- **`Roblox/place-ci-cd-demo`:**
  - Workflow `.github/workflows/cicd.yml` plus Python and shell scripts in `/scripts`; the Python Open Cloud wrappers are "not intended as clients for general use".
  - Stages: Selene lint (`selene.toml`), StyLua format check, Rojo build, upload to a test place, Luau Execution tests, Rojo deploy.
  - Secret `ROBLOX_API_KEY`; variables `ROBLOX_{PRODUCTION,TEST}_{UNIVERSE,PLACE}_ID`.
  - Scopes `universe.places:write` and `universe.place.luau-execution-session:write`. Uses a concurrency group, and Foreman (`foreman.toml`).
  - The `production` branch deploys on every commit; PRs run the checks. The README says it is "not battle tested".

  Source: [Roblox/place-ci-cd-demo](https://github.com/Roblox/place-ci-cd-demo)
- The Luau Execution docs list "automated testing against specific place versions in CI/CD" as a use case and point to the same demo — [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- A community GitHub Actions job for Rojo, Wally and TestEZ calls the API with a concurrency group named `luau-execution` — [DevForum – CI/CD Setup with Rojo + Wally + TestEZ?](https://devforum.roblox.com/t/cicd-setup-with-rojo-wally-testez/3610450)
- `luau-lsp analyze` runs luau-lsp standalone for type and lint warnings in CI, with Rojo sourcemap resolution and Roblox API types — [JohnnyMorganz/luau-lsp releases](https://github.com/JohnnyMorganz/luau-lsp/releases)
- `stylua-action` installs StyLua from prebuilt release binaries, which is faster than `cargo install` — [StyLua CI](https://docs.rs/crate/stylua/latest). Selene is configured in `selene.toml` and is commonly paired with StyLua — [DevForum – Selene, StyLua, and Roblox LSP](https://devforum.roblox.com/t/selene-stylua-and-roblox-lsp-what-they-do-why-you-should-use-them/1977666)
- A Rokit-based CI guide (10 Dec 2025) installs and caches tools with `rokit install`, then runs format and lint checks — [spxnso – Rokit and Lute CI](https://spxnso.vercel.app/blog/rokit-and-lute-ci)
- jest-roblox-cli emits GitHub Actions annotations and uses distinct exit codes 0, 1, 2 and 3 — [jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)
- `lune run test unit` is LuneTest's recommended CI command for unit specs — [DevForum – LuneTest](https://devforum.roblox.com/t/lunetest-test-your-roblox-game-from-the-terminal/4914875)

### Inferences
- **A minimal hobbyist workflow** (assembled from the sources; I found no single published example combining all of these):
  1. `rokit install` (pins rojo, selene, stylua, luau-lsp, lune and optionally jest-roblox).
  2. `stylua --check src`
  3. `selene src`
  4. `rojo sourcemap default.project.json -o sourcemap.json && luau-lsp analyze --sourcemap=sourcemap.json --defs=globalTypes.d.luau src`. The flag names are from memory of the luau-lsp README; check them against `luau-lsp analyze --help`.
  5. `lune run test` for pure logic.
  6. On main or on PRs only: `jest-roblox --backend open-cloud` with the env vars as secrets, inside a `concurrency:` group because of the per-owner rate limit of 5 creates/min.
- **Use a separate blank test place**, never the production place, for Luau Execution. Both the demo (test versus production IDs) and the LuneTest author recommend this.

### Gaps
- The full YAML of `place-ci-cd-demo` was not visible in the fetched page.
- The exact `luau-lsp analyze` flags were not verified in this session.

## 6. Testing on real devices: private or test places, phones, friends, Team Test, Experience Betas

### Takeaway
To test on a phone or with friends, publish to a separate **test place or test experience** kept **Private**. Grant access through a Community "Tester" role, or the "Playtest all group experiences" permission, and play it from the Roblox app on the device. Since Dec 2025, **Experience Betas** let you open a game to link-holders without it appearing in recommendation sorts. Team Test is for collaborators inside Studio, one session at a time.

### Cited Findings
- **Real hardware:** Developers say the only reliable route is to publish to a private game and play it on the phone, which some find cumbersome — [DevForum – Testing on mobile?](https://devforum.roblox.com/t/testing-on-mobile/3820570). Roblox's guidance is to test on actual phone hardware, not only emulated resolutions — [Roblox Docs – Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware)
- **Publishing to the main place** changes its "last updated" tag. The alternative is to publish to a separate test place — [DevForum – How to test Mobile Support?](https://devforum.roblox.com/t/how-to-test-mobile-support/807775)
- **Private mode** limits access to members of the owning Community with the "Tester" role, or a role with "Playtest all group experiences" — [DevForum – Experience Betas](https://devforum.roblox.com/t/a-new-way-to-test-before-launch-experience-betas/4144485); [Roblox Docs – Beta testing experiences](https://create.roblox.com/docs/education/developer/beta-testing-experiences)
- **Experience Betas** (announced 11 Dec 2025):
  - Dashboard > Settings > Privacy "Public" > "Enable beta mode".
  - Requires the Maturity & Compliance Questionnaire. Use "File > Publish to Roblox", because "Save to Roblox" may leave the game unplayable.
  - Beta games are "accessible, searchable, and linkable" but kept out of recommendation sorts. Mode can be re-enabled only "once every 10 minutes".

  Source: [DevForum – A new way to test before launch: Experience Betas](https://devforum.roblox.com/t/a-new-way-to-test-before-launch-experience-betas/4144485)
- Roblox's phone-first **Build** tool can share a game privately with up to 10 friends through a playtest link before publishing. Testers need an account and must be 9 or older — [Roblox Docs – Create games with Build](https://create.roblox.com/docs/en-us/ai/build)
- **Team Test** opens a shared session; collaborators join by pressing Play; "Only one team test session can run at any given time." — [Roblox Docs – Testing modes](https://create.roblox.com/docs/studio/testing-modes)
- A feature request asks Roblox to allow testing on mobile directly from the app, which suggests there is no live Studio-to-phone link — [DevForum – Make it possible to test mobile devices directly from the Lua App](https://devforum.roblox.com/t/make-it-possible-to-test-mobile-devices-directly-from-the-lua-app/3662086)

### Inferences
- **Practical hobbyist setup:** one experience for the real game, plus a second Private experience (or a second place) for device and friend testing. Publish to it with `rojo build` and an Open Cloud place upload, or with File > Publish to Roblox. The phone plays it from the Roblox app while logged into an account with access.
- **Use the Device Simulator for layout**; keep real devices for performance and touch feel.

### Gaps
- Exact current Creator Dashboard menu names for adding a single named friend to a Private experience that is not owned by a Community, and whether user-owned games still support per-user access, were not confirmed.
- Private servers (VIP servers) as a testing tool were not researched; no source found in this session.

## 7. An efficient day-to-day loop on a Mac, agent-driven

### Takeaway
No source gives authoritative timings, but the sources agree on a layered loop:
1. Pure logic in plain ModuleScripts, tested by Lune in seconds.
2. Engine-dependent tests through jest-roblox-cli or `--task RunScript`.
3. Interactive checks via the Studio MCP server: start the playtest, read the console, take a screenshot.
4. Open Cloud tests and device playtests only at checkpoints.

The agent should read machine-readable outputs (exit codes, `.jest-roblox/last-run.log`, NDJSON logs) rather than scrape screenshots.

### Cited Findings
- LuneTest's design is unit specs in Lune first, then only the failing end-to-end specs re-run in a background Studio Play session that closes itself — [DevForum – LuneTest](https://devforum.roblox.com/t/lunetest-test-your-roblox-game-from-the-terminal/4914875)
- A layout that keeps "pure game logic (no Roblox APIs; unit-tested under Lune)" in `src/shared` uses `lune run check` as the single quality gate before anything touches a Roblox server — [dinoderek/rob](https://github.com/dinoderek/rob)
- jest-roblox-cli supports `related <file>` and `--changed main` to run only the affected tests, an agent-oriented output format, and a persisted `.jest-roblox/last-run.log` — [jest-roblox-cli](https://github.com/christopher-buss/jest-roblox-cli)
- The Studio MCP server's `start_stop_play`, `get_console_output`, `execute_luau` (Server or Client) and `screen_capture` let an agent run a playtest and read results without a human pressing F5 — [Roblox Docs – Studio MCP](https://create.roblox.com/docs/en-us/studio/mcp). Roblox describes the goal as agents that "iteratively plan, write, test, and modify code and data" — [DevForum – Studio MCP Server Updates](https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631)
- Normal Rojo sync is described as near-instant. Slowdowns to about a minute were a plugin bug, fixed by reinstalling the stable plugin — [DevForum – Rojo slow syncing](https://devforum.roblox.com/t/2580915)
- Studio throttles to about 15 fps in the background and stops rendering when minimized, so keep it visible for screenshot-based checks — [roblox-cli README](https://github.com/Ilm-Alan/roblox-cli)
- Open Cloud task creation is limited to 5 per minute per API-key owner, so cloud runs belong in CI or pre-commit checks — [Roblox Docs – Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)

### Inferences
- **Concrete agent loop** (synthesis; the timings are rough guesses, not measured):
  - (a) The agent edits `.luau` files while `rojo serve` runs and the Studio plugin is connected; sync is near-instant.
  - (b) `lune run test` for pure modules, which should take seconds.
  - (c) `jest-roblox related <changed file>` with the `studio` backend, attached to the already-open Studio, or `studio-cli`. Studio cold start makes `studio-cli` slower than attaching.
  - (d) For gameplay: MCP `start_stop_play` (start), wait, `get_console_output`, optionally `screen_capture`, then `start_stop_play` (stop). This replaces "press F5, read Output".
  - (e) Before commit: `stylua --check`, `selene`, `luau-lsp analyze`.
  - (f) CI: the same steps plus `jest-roblox --backend open-cloud` on a test place.
  - (g) Occasionally: publish to the Private test experience and play on a phone.
- **Make output machine-readable** for the agent: print structured markers (`[TEST] PASS name`, or one JSON line per event) from game code in Studio. Then MCP `get_console_output`, `roblox logs --follow` or `--outputFile` can be grepped. Screenshots are for UI and visual checks only.
- **Choose one sync tool.** Use Rojo (files are the source of truth, which suits agents and git) rather than mixing it with built-in Script Sync. The Script Sync docs themselves point full-repo workflows to Rojo.

### Gaps
- No published, measured timings from experienced developers (seconds per F5 cycle, Studio cold start on Apple Silicon, Open Cloud task latency) were found.
- No Reddit r/robloxgamedev threads on Mac agent workflows were retrieved in this session.
- How reliable the MCP `start_stop_play` / `get_console_output` loop is in December 2026, after the February fixes for "agents falling out of sync, getting stuck in loops", is undocumented beyond those release notes.
