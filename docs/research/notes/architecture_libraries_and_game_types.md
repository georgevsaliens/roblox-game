# Roblox game architecture, libraries and game types for AI-agent development (state as of December 2026)

Note on method: library maintenance status below was taken directly from the GitHub API on 2026-12-13 (archived flag, last push date, latest release tag). DevForum opinions are community views, not official Roblox guidance. Chart and player figures come mostly from third-party trackers, and their numbers differ.

## 1. Architecture frameworks: Knit, module loaders, ECS, services/controllers

### Takeaway
Knit is archived (since 31 July 2024) and should not be used for a new project. The 2025-2026 community default is "no framework": plain ModuleScripts arranged as server "services" and client "controllers", started by a small loader you write yourself with lifecycle methods such as Init and Start. ECS (jecs) is actively maintained but is an advanced pattern, not a beginner default. Matter has had no commits since December 2024.

### Cited Findings
- Knit's GitHub repo is archived and read-only ("archived by the owner on Jul 31, 2024"). The README carries a "No Longer Maintained" warning and says Knit will receive no further updates — [Sleitnick/Knit README](https://github.com/Sleitnick/Knit/blob/main/README.md). The GitHub API confirms archived=true, last push 2024-07-31 — [GitHub Sleitnick/Knit](https://github.com/Sleitnick/Knit)
- DevForum tutorial "Life after Knit" (arbitiu, 14 April 2025). It says Knit "will **not** stop working anytime soon" because many top games use it, but it is outdated now that Luau autocomplete and intellisense exist (fully released around early 2022). It also says parallel Luau does not fit Knit's design, and "if you don't care about autocomplete, feel free to use Knit". The recommended replacement is plain ModuleScripts: they are cached after the first `require()`, so a service module can keep its data private and expose validated functions. Each service is bound to a networking library (Net, Comm, Warp, ByteNet, Red) and started by a loader that runs lifecycle methods, e.g. `Loader.SpawnAll(Loader.LoadDescendants(MyModules), "OnStart")` — [DevForum: Life after Knit](https://devforum.roblox.com/t/life-after-knit-should-i-use-it-is-it-outdated-how-to-move-on/3605691)
- The same post mentions Axis, a dependency-free loader by Knit's author that uses "Providers". Its repo was last pushed 2023-12-29 and has 14 stars, so it is effectively dormant — [GitHub Sleitnick/Axis](https://github.com/Sleitnick/Axis)
- DevForum consensus threads: "most games on here do NOT require any sort of 'framework' and do well with just case-to-case scripts and modules". Others advise writing your own module loader with lifetime functions such as start() and heartbeat(). Knit-inspired replacements exist (OwlKnit, Knight, Lumin, Deity), but none is a clear standard — [DevForum framework tag](https://devforum.roblox.com/tag/framework); [OwlKnit](https://devforum.roblox.com/t/owlknit-a-modern-and-knit-inspired-framework-v112/4761632); [Should I use a framework or make my own](https://devforum.roblox.com/t/should-i-use-a-framework-engine-or-make-my-own/3708074)
- Single-script architecture (SSA, where one Script and one LocalScript require every module) is itself debated on the DevForum, e.g. the thread "My Problem with SSA frameworks (notably Knit)" — [DevForum framework tag](https://devforum.roblox.com/tag/framework)
- jecs is "a fast, portable Entity Component System for Luau". Latest release v1.0.15 (2026-12-02), last push 2026-12-04, about 490 stars, actively maintained — [GitHub Ukendio/jecs](https://github.com/Ukendio/jecs). It offers first-class entity relationships for scene hierarchies and joints — [DevForum jecs scene graphs](https://devforum.roblox.com/t/jecs-optimizing-declarative-scene-graphs-with-ecs/3263203)
- Matter (matter-ecs/matter) is not archived, but its last push was 2024-12-31 (121 stars) — [GitHub matter-ecs/matter](https://github.com/matter-ecs/matter). Developers who switched report that jecs "works relatively similar to Matter" and is faster and more portable, but drops Matter's loop and debugger features — [DevForum jecs thread](https://devforum.roblox.com/t/jecs-optimizing-declarative-scene-graphs-with-ecs/3263203); [GitHub Pyseph/jecs mirror](https://github.com/Pyseph/jecs)
- Actively maintained utility building blocks that replace Knit's bundled utilities: Sleitnick/RbxUtil (Signal, Trove, Comm and others; last push 2026-11-21) and howmanysmall/Janitor (cleanup, last push 2026-07-28) — [GitHub RbxUtil](https://github.com/Sleitnick/RbxUtil); [GitHub Janitor](https://github.com/howmanysmall/Janitor). evaera/roblox-lua-promise was last pushed 2024-08-06 — [GitHub roblox-lua-promise](https://github.com/evaera/roblox-lua-promise)
- State management: littensy/charm ("atomic state management for Roblox") is active, with 0.12.0-alpha.0 released 2026-11-27 — [GitHub littensy/charm](https://github.com/littensy/charm)

### Inferences
- For an AI agent, a small hand-written loader plus typed service modules is the best fit. Each service is an explicit `require` with a typed public table, so luau-lsp and the type checker can follow every call. Knit's string-based `Knit.GetService("X")` lookup hides those types, which is the same autocomplete objection the community raises.
- ECS adds a conceptual layer (systems, queries, components) that beginners and agents both find harder to debug. Reserve jecs for games with many similar simulated entities (crowds, projectiles). A tycoon, obby or simulator does not need it.
- Recommended shape for a beginner team: `src/server/services/*.luau` (each exporting Init and Start), `src/client/controllers/*.luau`, `src/shared/` (types, config, network definitions), one bootstrap Script and one bootstrap LocalScript. This is a convention, not a library, so there is nothing to become deprecated.

### Gaps
- No authoritative 2026 survey shows what share of top games use Knit, a DIY loader or ECS. The evidence is DevForum opinion.
- I did not check whether OwlKnit, Lumin, Knight or Deity are still maintained.

## 2. Networking: RemoteEvents, security and libraries (Blink, Zap, ByteNet, Packet, Red)

### Takeaway
Server authority with server-side validation and rate limiting is non-negotiable, and Roblox's official docs now spell it out (validate types, reject NaN, check Instance ancestry, use a token-bucket rate limiter). Among libraries, Blink (IDL to generated Luau, actively developed, v1.0.0 pre-releases in November 2026) and Zap (similar IDL, v0.6.29, June 2026) lead on performance. They also suit agents well, because the network contract lives in one schema file. ByteNet has had no release since March 2024. Red's companion utility repo is archived.

### Cited Findings
- Official Roblox guidance: "Every piece of data sent from a client must be validated by the server before it's used." For relaying client-to-client effects, "the server must be a gatekeeper, not just a relay." — [Roblox Creator Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- The same page gives concrete validation rules:
  - Check argument types with `typeof`. Attackers may send tables where Instances are expected.
  - Verify Instance class and location, e.g. `item:IsDescendantOf(itemDataFolder)`. Avoid remotes that accept arbitrary paths or instance references.
  - Reject non-finite numbers with `math.isfinite()`. NaN passes `typeof(x)=="number"` and silently passes range checks; the page's trading example shows a NaN gold offer bypassing every check.
  - Cap string length and check `utf8.len()` before saving to DataStores.
  - Check distance, ownership, cooldowns and state on the server.

  — [Roblox Creator Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Rate limiting: "never rely solely on a client-sided rate limit". The recommended pattern is a per-player token bucket (`:allow(userId)` before protected logic), with bucket data cleared on `PlayerRemoving` to avoid memory leaks — [Roblox Creator Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- ProximityPrompt, ClickDetector and DragDetector events can be fired by exploiters regardless of `Enabled` or distance; only ProximityPrompt `Triggered` has a server-side distance check. Purchases must be granted in `ProcessReceipt`, not on the client signal `PromptProductPurchaseFinished` — [Roblox Creator Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Blink: "An IDL compiler written in Luau for ROBLOX buffer networking". It claims less bandwidth and CPU than general solutions and validates client-sent data on the receiving side before it reaches game code. MIT license, Studio plugin included, docs at 1axen.github.io/blink — [GitHub 1Axen/blink](https://github.com/1Axen/blink). Latest release v1.0.0-pre.12 (2026-11-19), last push 2026-12-11 — [GitHub API, 1Axen/blink](https://github.com/1Axen/blink/releases)
- Zap (red-blox/zap): "A lightning fast networking solution for roblox", latest release v0.6.29 (2026-06-23). Blink credits its range and array syntax to Zap — [GitHub red-blox/zap](https://github.com/red-blox/zap); [GitHub 1Axen/blink](https://github.com/1Axen/blink)
- ByteNet: last release v0.4.3 (2024-03-10), last push 2025-08-01 — [GitHub ffrostfall/ByteNet](https://github.com/ffrostfall/ByteNet). red-blox/Util is archived (last push 2024-07-25) — [GitHub red-blox/Util](https://github.com/red-blox/Util)
- Community benchmarks (self-reported, version-dependent): "Blink and zap comparable in performance, with Blink probably slightly better, and both better than Packet". A Warp thread's table has Blink v0.18.6 ahead of Zap v0.6.28 on most tests. Packet beat ByteNet, NetRay and plain Roblox remotes but not Blink or Zap — [DevForum: Best Network library](https://devforum.roblox.com/t/best-network-library/3667044/37); [DevForum: Zap or ByteNet](https://devforum.roblox.com/t/zap-or-bytenet-performance-security/2888968); [DevForum: Packet](https://devforum.roblox.com/t/packet-networking-library/3573907/90)
- Security caveat raised in the Packet thread: exploiters can "spam a very large buffer" to buffer-based libraries and crash a server. Another commenter argues sanity checks are enough — [DevForum: Packet](https://devforum.roblox.com/t/packet-networking-library/3573907/90). Packet's author highlights compact CFrame encoding (12-18 bytes against Roblox's 20 and ByteNet's 24) — [DevForum: Packet](https://devforum.roblox.com/t/packet-networking-library/3573907)
- A newer entrant, BlinkBlox (built on Blink), markets itself as "buffer networking that checks everything a client sends". Its benchmarks are the author's own — [DevForum: BlinkBlox](https://devforum.roblox.com/t/blinkblox-buffer-networking-that-checks-everything-a-client-sends/4898948)

### Inferences
- IDL code generation (Blink or Zap) suits agents particularly well. The whole client-server contract sits in one declarative `.blink` or `.zap` file. The generated Luau is typed, so a mismatched argument becomes a type error rather than a runtime bug. And the schema's type and range constraints do a first layer of validation the agent cannot forget. Gameplay validation (distance, ownership, cooldown) still has to be hand-written on the server.
- The trade-off is a code-generation step: someone must re-run the compiler after editing the schema. That belongs in a script or `rokit`-managed tool and should be written into AGENTS.md or CLAUDE.md, so the agent knows to regenerate.
- For a beginner game with low traffic (a tycoon or obby), bandwidth is not the bottleneck. Plain RemoteEvents declared in one shared module are acceptable. The deciding factor is typing and one-place declaration, not speed.

### Gaps
- I did not fetch Blink's or Zap's docs, so the IDL syntax, the exact generated-file layout and whether Blink enforces a maximum incoming buffer size are unverified.
- No independent (non-author) benchmark from 2026 was found.

## 3. Data persistence: ProfileStore, DataStore limits, session locking, Studio testing

### Takeaway
ProfileStore (loleris/MadStudio) is the standard player-data wrapper and the successor to ProfileService. It adds session locking and auto-save, and it is player-data-only by design. DataStore budgets are generous for small games. The critical Studio gotcha is that "Enable Studio Access to API Services" must be turned on, or writes fail with error 403, and Studio uses separate, lower static limits.

### Cited Findings
- ProfileStore README: "a Roblox DataStore wrapper that streamlines auto-saving, session locking". Its source runs in a single ModuleScript. Session locking prevents item "dupes" in games with trading. It is "primarily player-data-oriented", "not ideal for quick writing from several game servers", and "not designed (and never will be) for in-game leaderboards or any kind of global state". Methods ending in `Async` yield (e.g. `:StartSessionAsync()`). It is distributed on the Roblox Creator Store (asset 109379033046155) with docs at madstudioroblox.github.io/ProfileStore — [GitHub MadStudioRoblox/ProfileStore](https://github.com/MadStudioRoblox/ProfileStore)
- Repo status: ProfileStore last pushed 2025-07-31 (380 stars, no GitHub releases; distributed through the Creator Store). The older ProfileService was last pushed 2024-10-13 — [GitHub ProfileStore](https://github.com/MadStudioRoblox/ProfileStore); [GitHub ProfileService](https://github.com/MadStudioRoblox/ProfileService)
- ProfileStore resolves session conflicts in a single UpdateAsync call and uses MessagingService, so it can auto-save less often while still reacting when another server requests the lock. Profiles are backwards-compatible with ProfileService — [DevForum: ProfileStore](https://devforum.roblox.com/t/profilestore-save-your-player-data-easy-datastore-module/3190543/)
- Plain DataStoreService has no built-in session locking, which is why ProfileService-style modules exist — [DevForum: DataStoreService vs ProfileService](https://devforum.roblox.com/t/datastoreservice-vs-profileservice-which-should-you-use-for-your-game/3582901)
- Current official limits:
  - Value size: 4,194,304 characters per key, serialized (error 105).
  - Per-key throughput: 25 MB/min read, 4 MB/min write.
  - Storage: "500 MB + 1 MB × lifetime user count".
  - Experience-wide budget per minute: read 300 + concurrentUsers×40, write 300 + concurrentUsers×20.
  - Default per-server budget per minute: read and write 60 + numPlayers×40.
  - Queues hold 30 requests; when full, requests fail with errors 301-306.

  — [Roblox Creator Docs: Data store error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Studio: "Writes from Studio require API access to be enabled", otherwise they fail with error 403. DataStore requests in Studio Run mode follow separate static limits that may be lower. The docs recommend Team Create for testing rate limits — [Roblox Creator Docs: Data store error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

### Inferences
- For agents: keep a single `PlayerDataService` that owns ProfileStore and exposes typed getters and mutators. Define the data template as a typed table in `shared/` so any schema change is visible in one file. Agents should never call DataStoreService directly from feature code.
- Testing against live DataStores from Studio pollutes real data. Use a separate test place or a store-name suffix, or ProfileStore's mock or offline mode (the wiki documents mock stores, though I did not verify the API name). Unit tests run under Lune cannot reach DataStores at all, so the persistence layer should sit behind an interface that can be faked.
- Leaderboards and global state (e.g. a global "garden market") need OrderedDataStore or MemoryStoreService, not ProfileStore.

### Gaps
- I did not verify ProfileStore's mock-store API name or a current version number, since it has no GitHub releases.
- No 2026 Roblox announcement of new DataStore features (e.g. beyond the storage quota) was found in this pass.

## 4. UI: Fusion, react-lua, Vide, or plain instances

### Takeaway
All three code-first UI libraries work, but maintenance has diverged. Vide is actively released (0.4.1, July 2026) and fully typecheckable. Fusion's latest tagged release is still v0.3-beta (August 2024), though the repo saw commits in February 2026. react-lua (jsdotlua) last released v17.2.1 in December 2024 but has the largest body of documentation and LLM training data, since it mirrors React. Code-defined UI is far more agent-friendly than Studio-editor UI, because the agent can read and diff it.

### Cited Findings
- Vide: "A reactive Luau library for creating UI", latest release 0.4.1 (2026-07-11), last push 2026-10-26, 376 stars — [GitHub centau/vide](https://github.com/centau/vide). It is inspired by Solid and fully Luau typecheckable, and a roblox-ts extension adds JSX — [GitHub littensy/vide fork](https://github.com/littensy/vide)
- Fusion: latest GitHub release v0.3-beta (2024-08-30), last push 2026-02-02, 836 stars, MIT license — [GitHub dphfox/Fusion](https://github.com/dphfox/Fusion)
- react-lua: "A comprehensive, but not exhaustive, translation of upstream ReactJS 17.x into Lua". Latest release v17.2.1 (2024-12-04), last push 2025-05-23, 587 stars — [GitHub jsdotlua/react-lua](https://github.com/jsdotlua/react-lua). A forum reply recommends it for long-term projects because of its maturity and the "lots of docs, tutorials, videos" from web React. Another post notes that the react-lua repo hosted on Roblox's GitHub has dead links because it mirrors Roblox's internal branch — [DevForum: Fusion vs React-lua](https://devforum.roblox.com/t/fusion-vs-react-lua-which-one-to-use-for-long-term-development/2781328/2); [DevForum: Looking for advice on react-lua](https://devforum.roblox.com/t/looking-for-advice-on-react-lua-roact/2783057)
- Roact (the predecessor) is deprecated — [DevForum: Roact crash course (Deprecated)](https://devforum.roblox.com/t/roact-ui-framework-crash-course-deprecated/796618)
- Community opinion: Fusion is "much more simpler than react-lua" — [DevForum: Fusion vs React-lua](https://devforum.roblox.com/t/fusion-vs-react-lua-which-one-to-use-for-long-term-development/2781328)
- Agent-oriented templates differ on this choice: atdasu/rojo ships a Vide UI kit, Lordgrimz/roblox-game-template uses React-Lua, and SSuzuka/luau_temp uses "reactive UI" — [GitHub atdasu/rojo](https://github.com/atdasu/rojo); [GitHub Lordgrimz template](https://github.com/Lordgrimz/roblox-game-template); [GitHub SSuzuka/luau_temp](https://github.com/SSuzuka/luau_temp)
- Animation library: littensy/ripple ("An elegant motion library for Roblox", last push 2026-07-18) — [GitHub littensy/ripple](https://github.com/littensy/ripple)

### Inferences
- React-lua is the most "LLM-native" choice. Models have seen enormous amounts of React, so hooks, components and props come out mostly right. The risks are web-React idioms that don't exist in Roblox (DOM props, CSS) and a slow-moving upstream.
- Vide is the best-maintained and most type-friendly. It is less represented in training data, so the agent needs the docs or examples available (e.g. a skill file or vendored examples).
- Fusion's long-unreleased 0.3-beta and API churn between 0.2 and 0.3 make it riskier: an agent may mix versions' APIs.
- UI built in Studio's editor is stored inside the place file (binary .rbxl, or as .rbxm/.rbxmx models via Rojo). The agent cannot easily read or diff it, and the code that references it by path (`PlayerGui.Main.Frame.Button`) breaks silently when a designer renames something. Building UI in code, or keeping Studio-built UI as checked-in model files with paths centralised in one module, keeps it agent-visible. The Studio MCP server (section 5) partially bridges this, since an agent can inspect instances and take screenshots.
- A simple, legitimate alternative for very small UIs is plain `Instance.new` code in a controller. This avoids a library entirely, at the cost of manual state wiring.

### Gaps
- No 2025-2026 head-to-head comparison or download statistics for Fusion, Vide and react-lua were found.
- Whether Fusion 0.3 has shipped a stable (non-beta) release outside GitHub releases was not verified.

## 5. Typed Luau and the agent toolchain (type solver, Rojo, Script Sync, Studio MCP)

### Takeaway
Roblox's New Type Solver went to general release on 20 November 2025, with nonstrict mode as the new default. Strict-mode scripts stay on the old solver unless the place opts in via `Workspace.UseNewLuauTypeSolver`. The old engine is kept "through 2026". Code-on-disk tooling (Rojo, luau-lsp, StyLua, selene, Rokit, Wally/pesde, Lune) is all actively maintained. Roblox Studio now ships a built-in MCP server with a Claude Code quick-connect, which replaces the archived standalone `studio-rust-mcp-server`.

### Cited Findings
- New Type Solver general release (DevForum, 20 November 2025):
  - It moved out of Studio Beta. It is enabled for all nocheck and nonstrict users, and "nonstrict mode is enabled by default".
  - Strict-mode users are "opted out of the New Type Solver by default" but can opt in.
  - New Workspace properties: `UseNewLuauTypeSolver` (kept "for at least one year") and `LuauTypeCheckMode`. Roblox templates start in Nonstrict.
  - The Beta toggle was removed on 7 January 2026.
  - Known issues: more verbose errors, slowness and memory use in some cases, and some "blocked type" or "inference failed" errors.
  - Roblox will "keep the old type inference engine available through 2026". The type system runs only at edit time, not in live games.

  — [DevForum: General Release: Luau's New Type Solver](https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991)
- Tool status (GitHub API, December 2026):
  - Rojo v7.7.1 (2026-10-02)
  - luau-lsp, last push 2026-12-13
  - StyLua, last push 2026-12-13
  - selene, last push 2026-11-30
  - Wally, last push 2026-10-12
  - Rokit, last push 2026-09-27
  - pesde, last push 2026-11-28
  - Lune (standalone Luau runtime), last push 2026-11-30
  - Roblox/jest-roblox, last push 2026-12-08; jsdotlua/jest-lua, last push 2024-12-23

  — [Rojo](https://github.com/rojo-rbx/rojo); [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp); [StyLua](https://github.com/JohnnyMorganz/StyLua); [selene](https://github.com/Kampfkarren/selene); [Wally](https://github.com/UpliftGames/wally); [Rokit](https://github.com/rojo-rbx/rokit); [pesde](https://github.com/pesde-pkg/pesde); [Lune](https://github.com/lune-org/lune); [jest-roblox](https://github.com/Roblox/jest-roblox); [jest-lua](https://github.com/jsdotlua/jest-lua)
- Studio's built-in MCP server works over stdio. Quick connect covers Claude Code, Claude Desktop, Codex CLI, Cursor, Gemini CLI, VS Code and Antigravity. Its tools:
  - Scripts: script_read, multi_edit, script_search, script_grep
  - Data model: search_game_tree, inspect_instance
  - Luau execution: execute_luau
  - Playtesting: start_stop_play, get_console_output, screen_capture, get_studio_state
  - Input simulation: character_navigation, user_keyboard_input, user_mouse_input
  - Asset generation: generate_mesh, generate_material, generate_animation, generate_procedural_model, generate_avatar
  - Assets: search_asset, insert_asset
  - Places: list_place, open_place, save_place, close_place

  — [Roblox Creator Docs: Connect to the Roblox Studio MCP server](https://create.roblox.com/docs/studio/mcp)
- MCP caveats: clients can read and modify any place you can open; one place per Studio instance; a place must be saved manually once before the agent can save it; save_place never publishes; the feedback tool can send reports to Roblox without asking first — [Roblox Creator Docs: Studio MCP](https://create.roblox.com/docs/studio/mcp)
- The standalone Roblox/studio-rust-mcp-server is archived ("no longer being actively developed"), and Roblox now recommends the built-in server — [GitHub Roblox/studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server)
- Setup path: Studio, then Assistant, then … > Settings > MCP Servers, then "Enable Studio as MCP server", then toggle Claude Code under Quick connect — [rocode.app guide](https://www.rocode.app/guides/claude-code-roblox-studio); [aigamer.gg guide](https://www.aigamer.gg/guides/roblox-ai-studio-assistant-mcp)
- Third-party guides suggest the split "Rojo for code, MCP for everything else" — [vi3w.in: Studio MCP vs Rojo](https://vi3w.in/guides/roblox-mcp-vs-rojo)
- Roblox's first-party Script Sync (beta) syncs script instances bidirectionally with local `.luau` files. It ignores attributes and tags on synced scripts, which can cause data loss. Roblox's docs say that for version-controlling the whole project, "third-party tools like Rojo are a better choice" — [Roblox Creator Docs: Script Sync](https://create.roblox.com/docs/scripting/sync); [DevForum: Script Sync beta](https://devforum.roblox.com/t/studio-script-sync-now-in-beta/4065468)
- Pesto is a community alternative to Rojo aiming at full instance sync (v2.7.2 per its DevForum title) — [DevForum: Pesto](https://devforum.roblox.com/t/272-pesto-vs-code-%E2%86%94%EF%B8%8F-roblox-studio-sync-tool/4130334)
- Roblox's Assistant gained a planning mode, procedural model and mesh generation, and "self-correcting loops" of plan, execute, test and refine in April 2026. Developers review and approve the plan first — [The Next Web, 16 April 2026](https://thenextweb.com/news/roblox-ai-assistant-agentic-tools-planning-procedural-models)

### Inferences
- Use `--!strict` in every file (or `languageMode = "strict"` in `.luaurc`) and run luau-lsp's `analyze` in CI or a pre-commit hook. For agents, strict types turn hallucinated fields and wrong argument orders into immediate, machine-readable errors the agent can fix in its own loop. That is the single biggest quality lever.
- Because strict-mode places default to the old solver, the team must make an explicit choice: set `UseNewLuauTypeSolver` to Enabled in Studio and use luau-lsp's matching solver setting, so that CLI analysis and Studio agree. Mismatched solvers between the agent's CLI and Studio will produce confusing diffs in errors.
- The best agent loop in late 2026 combines Rojo (files on disk, git, CI) with the Studio MCP server (start a playtest, read the console, take screenshots, inspect instances). Claude Code edits files, Rojo syncs them into Studio, and MCP lets the agent verify at runtime. Without MCP, the agent cannot see runtime errors, which is the main "hidden Studio-only dependency".
- Agents should be told not to edit scripts via MCP `multi_edit` when Rojo is syncing, since Rojo's file system is the source of truth and the next sync would overwrite the edit.

### Gaps
- I did not check whether luau-lsp's default solver in December 2026 is the new or the old one.
- No official Roblox statement on whether the old solver will be removed in 2027 was found.

## 6. Common bugs in AI-generated Roblox code, and linters that catch them

### Takeaway
The recurring failure modes are:
- deprecated globals (`wait`, `spawn`, `delay` instead of `task.*`)
- trusting the client (granting currency or items from RemoteEvent arguments, client-side purchase grants)
- confusing Script and LocalScript placement
- hallucinated APIs
- leaked connections and per-player tables

Strict typing plus Luau's built-in lints (DeprecatedGlobal, DeprecatedApi, UnknownGlobal), selene and a cleanup library (Trove or Janitor) catch most of them. No systematic study of AI error rates exists.

### Cited Findings
- The legacy `wait()`, `spawn()` and `delay()` "have been superseded by the task library. You should be using task.wait(), task.spawn(), and task.defer()" — [DevForum: Common scripting mistakes](https://devforum.roblox.com/t/tutorial-common-scripting-mistakes-in-roblox-studio-and-how-to-fix-them/3994024)
- A vendor article (an interested party) claims generic AI tools hallucinate Roblox-specific APIs, confuse LocalScript and Script placement, suggest deprecated methods, and generate networking code that trusts client values without server checks — [nilo.io: Vibe coding pain points on Roblox](https://nilo.io/articles/vibe-coding-pain-points-roblox)
- A public Hugging Face dataset of Luau model transcripts shows Claude-style outputs that sometimes still use `spawn` or `wait()`, while other entries switch to `task.wait`. These are raw transcripts, not a controlled test — [Hugging Face: Pinkstack/luaucoder-instructions-v3-SFT](https://huggingface.co/datasets/Pinkstack/luaucoder-instructions-v3-SFT/viewer/default/train?p=6)
- Exploiters can log and fire RemoteFunctions, RemoteEvents and BindableFunctions, and they have access to the debug library (so client-side "secret keys" and handshakes do not work) — [DevForum: Secure communication client-server](https://devforum.roblox.com/t/secure-communication-script-between-client-and-server/2577166/14); [DevForum: Securing your anticheat](https://devforum.roblox.com/t/securing-your-anticheat-common-bad-practices-and-how-powerful-are-exploiters-guide-on-handshakes/2519952)
- Official pitfalls catalogue: NaN bypassing range checks, tables sent where Instances are expected, unvalidated strings saved to DataStores, ClickDetector and DragDetector firing regardless of `Enabled` or distance, and granting purchases outside `ProcessReceipt` — [Roblox Creator Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Memory leak pattern: per-player rate-limiter (or other) tables must be cleared on `PlayerRemoving` — [Roblox Creator Docs: Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Luau's built-in lints that matter for AI output:
  - UnknownGlobal (typos or hallucinated globals; active only in nocheck mode)
  - DeprecatedGlobal ("compatibility globals whose use is discouraged, mostly those introduced by Roblox")
  - DeprecatedApi (deprecated methods or fields)
  - UnknownType (invalid strings in `typeof` comparisons and `Instance.new`)
  - LocalShadow, ImplicitReturn, UnbalancedAssignment, MisleadingAndOr (`a and b or c` where b may be false or nil), ComparisonPrecedence (`not X == Y`), UninitializedLocal, TableOperations

  — [Luau docs: Linting](https://luau.org/lint)
- Cleanup libraries for connections and instances: Trove (in RbxUtil, active 2026) and Janitor (active 2026) — [GitHub RbxUtil](https://github.com/Sleitnick/RbxUtil); [GitHub Janitor](https://github.com/howmanysmall/Janitor)

### Inferences
- Write the rules into CLAUDE.md or AGENTS.md as checkable statements:
  - "All RemoteEvent handlers live in server services and validate with a shared `validate` module (typeof, math.isfinite, IsDescendantOf, rate limiter)."
  - "Never use wait, spawn or delay."
  - "Every `:Connect` in a controller is added to a Trove."
  - "No yields inside `PlayerRemoving` without ProfileStore's session end."
- Then enforce the deterministic ones with selene or luau-lsp in a hook. Per George's own rule, a gate only counts once it has been seen catching a planted defect.
- Yield pitfalls worth listing for agents:
  - `WaitForChild` without a timeout on the server
  - yielding inside a RemoteFunction handler
  - DataStore calls without pcall
  - `game:BindToClose` not waiting for saves (ProfileStore handles this internally)
- Planting a known-bad pattern (a `wait(1)`, or a remote that grants coins from an argument) and checking the linter or the review agent flags it is a cheap end-to-end test.

### Gaps
- I did not verify which specific globals DeprecatedGlobal flags in Roblox (the page doesn't list them), nor selene's exact `roblox` std deprecated rules.
- No independent, quantitative study of AI-generated Luau defects was found. All evidence is anecdotal or from vendors.

## 7. Game types: what is popular in 2025-2026 and what a 2-person team with AI can build

### Takeaway
2025 was dominated by simple, collect-and-grow or collect-and-steal "simulator" loops (Grow a Garden, Steal a Brainrot) and co-op survival (99 Nights in the Forest), often built by tiny teams in days. By November 2026 the top chart churns fast (40 of the top 100 created in Oct-Nov 2026), "Simulation" holds about 42% of players, and ragdoll-physics games are the newest trend. Roblox says two top-20 games in Q3 2026 were "created almost entirely with AI". The mechanics are code-light. Success depends on art and theme, viral timing, monetisation tuning and live-ops update cadence.

### Cited Findings
- Grow a Garden was built by a teenager "in like three days" and hit 8.9 million concurrent players at a time when Steam peaked at 11.5 million across all games — [PC Gamer](https://www.pcgamer.com/games/survival-crafting/a-roblox-farming-game-made-by-a-teenager-in-like-three-days-had-8-9-million-players-online-at-the-same-time-steam-peaked-at-11-5-million-across-all-games-on-the-same-day). Janzen "Jandel" Madsen later acquired part of it and expanded it with a team — [GamesBeat interview](https://gamesbeat.com/janzen-madsen-interview/); [YPulse](https://www.ypulse.com/newsfeed/2025/06/12/a-teen-allegedly-created-the-viral-grow-a-garden-game-on-roblox-and-young-gamers-are-loving-it/)
- Grow a Garden peaked around 21.6-22.3 million concurrent players (mid-2025; sources differ on the figure and month). Steal a Brainrot took the record in September 2025 at about 25.2-25.4 million. Newzoo put Steal a Brainrot at 26.4 billion Q3 visits and 99 Nights in the Forest past 10 billion visits in 2025 — [Newzoo via GameDevReports](https://gamedevreports.substack.com/p/newzoo-top-roblox-games-in-2025); [Outlook Respawn](https://respawn.outlookindia.com/gaming/gaming-news/robloxs-steal-a-brainrot-breaks-all-time-player-record); [GamesRadar](https://www.gamesradar.com/games/mmo/with-21-million-concurrent-players-roblox-hit-grow-a-garden-is-bigger-than-half-of-steam-combined-but-players-are-already-flooding-another-far-weirder-competitor)
- Steal a Brainrot was developed by SpyderSammy and is owned by DoBig Studios — [Wikiwand: Steal a Brainrot](https://www.wikiwand.com/en/articles/Steal_a_Brainrot)
- Decay: by December 2025 Grow a Garden had dropped out of the top 10, and Steal a Brainrot had lost about 30% of monthly visits from its August peak — [games.gg: Roblox top games and trends December 2025](https://games.gg/news/roblox-top-games-and-trends-december-2025/)
- November 2026 (ROLearn, average concurrent players):
  - Steal An Egg: 791,406, down from 1,334,643 in October
  - Brookhaven RP: 355,697
  - Blox Fruits: 275,839
  - Adopt Me!: 229,983
  - Throw Food For Animals: 220,869 (created September 2026)
  - Murder Mystery 2: 202,416
  - Steal a Brainrot: fell to 67,098

  — [ROLearn: Roblox market report 2026-11](https://rolearn.dev/trend-reports/roblox-market-report-2026-11/)
- November 2026 genre share of players: Simulation 41.7%, Survival 13.5%, Roleplay and avatar sim 9.2%, Action 7.9%, RPG 4.5%, Obby and platformer 4.4% — [ROLearn](https://rolearn.dev/trend-reports/roblox-market-report-2026-11/)
- Ragdoll physics is the newest theme: 121 "ragdoll" games drew players, 385 new ones were created since 1 September 2026, and Hyper Realistic Ragdoll (created 29 October 2026) averaged 90,147 — [ROLearn](https://rolearn.dev/trend-reports/roblox-market-report-2026-11/)
- Churn: 40 of the top 100 games in November 2026 were created in October or November 2026. A separate check found 30 of 99 games on the Top Playing Now chart (18 November) didn't exist before 1 October. Steal An Egg peaked at 5.93 million concurrent players on 14 November 2026 — [ROLearn](https://rolearn.dev/trend-reports/roblox-market-report-2026-11/); [GG Recon](https://www.ggrecon.com/articles/roblox-top-games-didnt-exist-before-october/)
- Retention of breakouts: the median breakout game since 17 August 2026 kept 26% of its flag-day players after 30 days; 21% kept at least 80%. Of the top 100, 90 were made by groups and 10 by single users — [ROLearn](https://rolearn.dev/trend-reports/roblox-market-report-2026-11/)
- Roblox's Q3 2026 shareholder letter: "Break and Steal an Egg and Huss Valley were both created almost entirely with AI and both broke into the Roblox top 20 (ranked by concurrent players)". More than 80% of the top 100 games by hours engaged used AI tools. Over 500,000 users have tried "Build" (prompt-to-game) and published over 70,000 games since its alpha — [GuruGamer](https://gurugamer.com/pc-console/roblox-shareholder-letter-highlights-massive-ai-adoption-in-top-games-27517); [FourWeekMBA](https://fourweekmba.com/ai-roblox-ai-tool-build-made-70000-games-as-users-fell-9/); [MediaPost](https://www.mediapost.com/publications/article/419134/q3-roblox-boosts-revenue-bets-on-ai-game-creatio.html). The same quarter's bookings were $1.7B (down 12% YoY) and DAUs 138M (down 9%) — [GamesBeat Q3](https://gamesbeat.com/roblox-grows-revenues-in-q3-by-16-but-stock-falls-in-after-hours-trading/). An analyst notes that most of Roblox's AI numbers measure input, not results — [FourWeekMBA](https://fourweekmba.com/ai-roblox-ai-tool-build-made-70000-games-as-users-fell-9/)

### Inferences
- How feasible each genre is for a 2-person hobby team with Claude Code:
  - Obby: easiest code (checkpoints, kill bricks, timers), but almost all the work is level building, which AI does poorly. Best as a learning project.
  - Tycoon or "steal-a" or "grow-a" simulator: the core loop is all code that agents handle well. It is plotted bases, a timer-driven economy, purchases, rebirths, ProfileStore data, and possibly stealing or trading (which needs session locking against dupes). Art can be stylised and low-poly from the Creator Store or Cube. This is the best fit.
  - Round-based (murder mystery, minigames): moderate code (round state machine, teleporting, teams). It is very testable with MCP playtests.
  - Ragdoll physics: leans on Roblox physics constraints plus character manipulation. Agents can write it, but tuning is visual and iterative, so it needs MCP screenshots.
  - Social hangout or roleplay: little code but heavy on map and asset quality. Hard to stand out.
  - Survival or horror (99 Nights-style): heavier on AI NPC behaviour, atmosphere, lighting and audio. These are the parts agents do worst.
- Trend-chasing is a moving target. The median breakout keeps about a quarter of its players after 30 days, and copies of each hit flood in within weeks. For a hobby team, picking a simulator or tycoon loop with a distinctive theme is more realistic than timing a viral wave.
- The code-versus-content ratio in "steal or grow" games is low. The ongoing work is content updates (new items, events, admin-abuse events), which are config tables an agent can generate, plus models and icons it cannot.

### Gaps
- No source quantified the code-versus-art share of effort for any genre. The above is inference.
- No team-size data for Steal a Brainrot, 99 Nights in the Forest or Steal An Egg was found.
- I did not find out what "Break and Steal an Egg" and "Huss Valley" used for AI (Roblox Assistant, external agents or Build).

## 8. What AI does poorly (3D building, art, animation) and the tools for it

### Takeaway
Code is the part agents handle well. 3D modelling, level layout, art and animation remain weak spots, but Roblox's own generative stack (Cube 3D and 4D, mesh, material, animation and avatar generation) is now exposed to external agents through the Studio MCP server. The Creator Store and Blender remain the fallbacks for quality.

### Cited Findings
- Roblox Cube, introduced in March 2025, is Roblox's "core generative AI system for 3D and 4D" — [Roblox: Introducing Roblox Cube](https://corp.roblox.com/newsroom/2025/03/introducing-roblox-cube)
- 4D generation entered beta in February 2026. It adds functional behaviour to generated objects, first in-experience with two schemas, with an open schema planned. Players generated over 160,000 objects in early access. The Wish Master developer reported about 64% more play time among users of the feature (developer-reported) — [Roblox newsroom, Feb 2026](https://about.roblox.com/newsroom/2026/02/accelerating-creation-powered-roblox-cube-foundation-model). Press coverage was sceptical of output quality ("looks about as good as you'd expect") — [PCGamesN](https://www.pcgamesn.com/roblox/4d-generative-ai-model-update)
- The Studio MCP server exposes generate_mesh, generate_material, generate_animation, generate_procedural_model, generate_avatar, search_asset and insert_asset (by numeric ID), plus upload_image and store_image — [Roblox Creator Docs: Studio MCP](https://create.roblox.com/docs/studio/mcp)
- Roblox Assistant (April 2026) added procedural 3D model generation and mesh generation alongside planning mode. Roblox's stated long-term aim, not yet shipped, is generating full scenes, assets, code and animation from prompts — [The Next Web](https://thenextweb.com/news/roblox-ai-assistant-agentic-tools-planning-procedural-models)
- The freelancer market already sells "viral brainrot game like Steal a Brainrot" builds, i.e. the template loop is commoditised — [Fiverr listing](https://fiverr.com/lysanderwren/do-roblox-full-game-creation-game-map-roblox-game-development)

### Inferences
- Practical split for a 2-person team:
  - The agent writes all Luau, config tables and UI code.
  - Humans lay out maps in Studio (with MCP screenshots for agent feedback).
  - Assets come from the Creator Store (inserting free models has its own risk of embedded malicious scripts, so agents should scan inserted models for Scripts) or Cube generation for props.
  - Hero assets and icons are made in Blender or by hand.
- Store inserted assets as `.rbxm` files in the repo via Rojo, or keep them only in the place file. Either way, document asset IDs in a config module so the agent can reference them without guessing paths.

### Gaps
- I found no independent quality evaluation of Cube mesh generation or of `generate_animation` output.
- I did not research the risk of malicious scripts in free Creator Store models (a known community concern), and no source is cited for it here.

## 9. Example open-source games and templates an agent could learn from

### Takeaway
No official Roblox reference game with a modern Rojo and strict-Luau architecture turned up in this search. A wave of community "AI-agent-ready" templates appeared in September to December 2026, combining Rojo, strict Luau, Wally or pesde, ProfileStore, typed networking (Packet, Zap or Blink), tests and an AGENTS.md or CLAUDE.md. Most have zero stars and are days or weeks old, so treat them as examples to read, not dependencies to adopt.

### Cited Findings
- frrazer/roblox-game-boilerplate: "Roblox game boilerplate for AI agents: Rojo, Wally, typed Packet networking, ProfileStore data, strict Luau and an AGENTS.md". Created 2026-09-24, 124 stars, last push 2026-11-10. Top-level files include AGENTS.md, CLAUDE.md, .luaurc, .stylua.toml, aftman.toml, default.project.json, wally.toml and vendor/ — [GitHub frrazer/roblox-game-boilerplate](https://github.com/frrazer/roblox-game-boilerplate/tree/master). (It still uses aftman.toml. Rokit is the newer toolchain manager from the Rojo org — [GitHub rojo-rbx/rokit](https://github.com/rojo-rbx/rokit).)
- Lordgrimz/roblox-game-template: Rojo, strict Luau, Wally, React-Lua UI, ProfileStore, Jest-Lua tests, GitHub Actions CI, plus agent skills for Claude Code, Codex and Cursor. Created 2026-12-07, 0 stars — [GitHub Lordgrimz/roblox-game-template](https://github.com/Lordgrimz/roblox-game-template)
- Nashei-Studios/roblox-game-template: strict Luau, Rojo, "ports and adapters", Zap remotes, tests, CI, Rokit-pinned toolchain. Created 2026-11-03 — [GitHub Nashei-Studios/roblox-game-template](https://github.com/Nashei-Studios/roblox-game-template)
- atdasu/rojo: Luau, Rojo, Wally, Rokit, Lune offline tests, Vide UI kit, CI; strict mode via root `.luaurc` — [GitHub atdasu/rojo](https://github.com/atdasu/rojo)
- MathisHeriveau/roblox-game: "Code-first Roblox game foundation: Rojo, Luau strict, Lune+TestEZ tests, CI, Claude Code agent harness" — [GitHub MathisHeriveau/roblox-game](https://github.com/MathisHeriveau/roblox-game)
- omarcoaraujo/roblox-template: Rojo, pesde, Blink, ProfileStore, Jest — [GitHub omarcoaraujo/roblox-template](https://github.com/omarcoaraujo/roblox-template)
- Distracted-Games/RobloxProjectTemplate: pre-configured Rojo, Selene, StyLua, luau-lsp — [GitHub Distracted-Games/RobloxProjectTemplate](https://github.com/Distracted-Games/RobloxProjectTemplate)
- Roblox's creator docs are open source (Roblox/creator-docs, last push 2026-12-12) and can be vendored or grepped by an agent as reference — [GitHub Roblox/creator-docs](https://github.com/Roblox/creator-docs)

### Inferences
- The convergent "agent-ready" stack across independent templates is: Rojo + Rokit (toolchain pinning) + Wally or pesde + strict `.luaurc` + StyLua, selene and luau-lsp + Lune-based offline tests + ProfileStore + an IDL networking layer (Zap or Blink) or typed Packet + Vide or React-Lua UI + AGENTS.md or CLAUDE.md. Independent convergence is a reasonable signal that this is the 2026 default.
- For a beginner team, the frrazer boilerplate (most stars, explicitly agent-oriented) is the most credible starting point to read. Its stack choices (Packet over Blink, aftman over Rokit) are slightly behind the curve and could be swapped.
- Offline tests under Lune cannot exercise Roblox services (DataStores, Players, physics). So game logic should be written as pure modules (economy math, inventory operations) with thin service wrappers, both for testability and so the agent can verify changes without Studio.

### Gaps
- I did not read the contents of any template's AGENTS.md or CLAUDE.md, or its test setup, so their quality is unverified.
- No open-source, shipped and popular Roblox game with a modern architecture was found. Older well-known open-source examples (e.g. Roblox's own sample places) were not checked in this pass.
