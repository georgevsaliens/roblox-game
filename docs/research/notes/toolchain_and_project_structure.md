# File-based (outside-Studio) Roblox development toolchain and project structure, as of December 2026

Research date: 2026-12-13. Scope: how to write Roblox code on disk (so an agent like Claude Code can edit it) and get it into Studio live; sync tools, toolchain and package managers, Luau tooling, canonical layouts, templates, and macOS specifics.

## Q1. Sync tools: Rojo, Roblox's first-party Script Sync, Argon and others. Which is most used, which is best for an AI agent, and how are non-script instances and maps handled?

### Takeaway
There are now two mainstream routes. **Rojo 7.7.1** (released Oct 1, 2026) is the community standard and is Roblox's documented recommendation when the filesystem or Git is the source of truth. **Studio Script Sync** is Roblox's own feature (full release June 17, 2026). It syncs scripts and folders both ways between Studio and disk with no config file, but it handles only Script, LocalScript, ModuleScript and Folder. For an AI agent working in a new, code-first repo, Rojo ("partially managed": code in Git, map in the place) is the better fit. Script Sync suits an existing, Studio-native place.

### Cited Findings

**Roblox Studio Script Sync (first-party)**
- Timeline:
  - Early preview: Nov 2024.
  - Public beta: Nov 12, 2025. It added "Open in External Editor".
  - Full release: announced on the DevForum on June 17, 2026. The release added a conflict-resolution dialog, safer deletion, a simpler workflow and Team Create sync indicators. — [DevForum: Full Release](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454); [DevForum: Beta](https://devforum.roblox.com/t/studio-script-sync-now-in-beta/4065468); [DevForum: Early Preview](https://devforum.roblox.com/t/early-preview-studio-script-sync/3257548); [RoUtility on X](https://x.com/RoUtilityNews/status/2067322619272343974)
- Enabling it:
  - In Explorer, right-click a folder and choose **Script Sync ⟩ Sync with Directory…**, then pick a directory. The forum post words the menu item as "Sync to…".
  - **Reveal in Finder** (on macOS) opens the directory. You can also right-click a single script and choose **Open in External Editor**.
  - Syncs resume automatically when the place is reopened. — [Creator Docs: scripting/sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)
- Naming convention on disk, from the official docs table:

  | File | Instance |
  |---|---|
  | `name.luau` | ModuleScript |
  | `name.server.luau` | Script, RunContext Server |
  | `name.client.luau` | Script, RunContext Client |
  | `name.local.luau` | LocalScript |
  | `name.legacy.luau` | Script, RunContext Legacy |
  | `name.plugin.luau` | Script, RunContext Plugin |
  | `name/` | Folder |
  | `name/init.*.luau` | Script instance with children |

  A Studio setting ("File extension") controls the extension. — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)
- Scope and limits:
  - **Only Script, LocalScript, ModuleScript and Folder sync.** All other instances in a synced folder are ignored.
  - Packages sync, but the PackageLink is not written to disk.
  - **Scripts with attributes or tags are not handled correctly, and the docs warn this "can lead to data loss".**
  - Limits are 10,000 scripts per top-level synced instance and 128 top-level synced instances.
  - The Studio debugger can't be driven from an external editor.
  - Duplicate or filesystem-invalid names stop sync until fixed. — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)
- Conflicts and Team Create:
  - On start or resume, a dialog lists the differences, and you choose **Keep Studio** or **Keep Disk**. The choice is all-or-nothing, and users have asked for per-file choice.
  - Works with Team Create, which shows an icon on instances a collaborator is syncing.
  - Roblox advises against two people syncing the same script at once.
  - Merging a Git branch doesn't update the place for the rest of the team. — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md); [DevForum: Full Release](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)
- Configuration lives only in Studio settings (open with ⌥S on Mac); there is no project file:
  - "Auto resume sync on place open"
  - "Resume conflicted sync on place open" (default: Do not resume)
  - "Keep local files/directories after sync"
  - "File extension"
  — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)
- Roblox's own positioning: Rojo is a better choice if you want the whole project in version control or the filesystem as the source of truth. Script Sync is "focused on interoperability". — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md); [DevForum: Full Release FAQ](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)
- Feedback in the release thread:
  - Some developers say it helps AI coding, cuts token use and "works well with parallel AI agents".
  - Complaints: package scripts nested under scripts are deleted on resync from disk; there's no option to make the disk the only direction of change; no whole-place sync; no Rojo-style project mapping for Wally.
  - Type info for external editors requires the Luau Language Server Companion Studio plugin. — [DevForum: Full Release](https://devforum.roblox.com/t/full-release-studio-script-sync/4688454)

**Rojo**
- Versions:
  - Latest release is **7.7.1** (Oct 1, 2026). The Rojo download page gives Oct 1 and the GitHub PR shows a merge on Oct 2.
  - 7.7.0 was released July 1, 2026, after 7.7.0-rc.1 on Nov 27, 2025.
  - 7.6.1: Nov 6, 2025. 7.6.0: Oct 10, 2025. 7.5.0/7.5.1: Apr 25, 2025.
  - No 8.0 exists. — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md); [PR #1330](https://github.com/rojo-rbx/rojo/pull/1330); [docs.rs rojo 7.7.1](https://docs.rs/crate/rojo/latest)
- 7.7.0 headline changes:
  - **`rojo syncback [project] --input [file]`** pulls instances from a .rbxl/.rbxm into the right project files, controlled by `syncbackRules` (`ignoreTrees`, `ignorePaths`, `ignoreProperties`, `syncCurrentCamera`=false, `syncUnscriptable`=true).
  - The server and plugin now talk over WebSockets instead of long polling.
  - `.jsonc` project, meta and model files are supported.
  - `init.plugin.luau` is supported.
  - gitignore-style negation works in `globIgnorePaths`.
  - Actors and Remote/Bindable variants sync back as JSON.
  - `rojo serve` validates Host/Origin headers against DNS rebinding (extend the allowed hosts with `--allowed-hosts` or `serveAllowedHosts`). — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- 7.7.1 changes: Windows path fixes for `rojo serve` and `rojo sourcemap`. The plugin now disables "Check for Updates" when api.github.com is blocked. — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- Unreleased on master:
  - `rojo upload` moves to new endpoints with new API key scopes (`universe:publish`, `universe-places:write`, `asset:write`), accepts kebab-case flags and no longer requires `--universe-id`.
  - Fix for a crash when a directory is removed before its contents. — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- The Rojo repo added an AI policy and an `AGENTS.md` (PR #1280) after 7.7.0. — [search summary of rojo-rbx/rojo commits](https://github.com/rojo-rbx/rojo/commits)
- Earlier features still relevant:
  - 7.6.0: `.yml`/`.yaml` support; fallback sync that deletes and recreates instances that can't sync normally, which enables MeshPart and Union syncing but may break references; `rojo sourcemap --absolute`.
  - 7.6.1: JSON comments allowed in project files; `sourcemap.json` added to the default .gitignore.
  - 7.5.0:
    - `syncRules` glob mapping
    - `$schema` support
    - `blockedPlaceIds`
    - `.plugin.lua(u)` run context
    - Ref linking via `Rojo_Target` attributes
    - Content values use `ContentId` (breaking) — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- **Two-way sync** (Studio → disk, live) is still an optional, experimental plugin setting. Changelogs call it experimental (6.x: "very early feature, very broken"; 7.2.0: "improved experimental two-way sync"). No 2026 release makes it stable. Syncback is a one-shot CLI import, not live two-way sync. — [Roblox docs: Rojo Syncback](https://create.roblox.com/docs/projects/rojo/syncback); [rojo 7.2.0 changelog](https://docs.rs/crate/rojo/7.2.0/source/CHANGELOG.md); [rojo 6.0.0-rc.4 changelog](https://docs.rs/crate/rojo/6.0.0-rc.4/source/CHANGELOG.md)
- Official Roblox Rojo guide:
  - Install via Rokit (example `rokit.toml` below). Install the plugin from the Creator Store or with `rojo plugin install`.
  - `rojo init my-new-experience` → `rojo build -o my-new-experience.rbxl` → `rojo serve` → open the place in Studio and connect the plugin.
  - Two modes:
    - **Partially managed:** Rojo manages code and Git is the source of truth for it, while places and assets stay on Roblox and are edited in Team Create. Recommended for most teams.
    - **Fully managed:** Rojo manages everything, including models and images, and CI builds and publishes. — [Creator Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
  ```toml
  # rokit.toml (Roblox Creator Docs example)
  [tools]
  rojo = "rojo-rbx/rojo@7.7.1"
  wally = "upliftgames/wally@0.3.2"
  lune = "lune-org/lune@0.10.4"
  ```

**Non-script instances as files (Rojo's file-to-instance mapping)**

| File or directory | Becomes |
|---|---|
| Directory | Folder |
| `*.server.lua` | Script |
| `*.client.lua` | LocalScript |
| `*.lua` | ModuleScript |
| `init.lua` / `init.server.lua` / `init.client.lua` | The parent folder becomes that script type (one per folder) |
| `*.rbxm` / `*.rbxmx` | Binary or XML model |
| `*.csv` | LocalizationTable |
| `*.txt` | StringValue |
| `*.json` / `*.toml` | ModuleScript returning a table |
| `*.model.json` | Hand-written instance tree, "useful for instances like RemoteEvent" |
| `*.meta.json` | Properties or `ignoreUnknownInstances` for a sibling file. `init.meta.json` with `className` turns a folder into, for example, a Tool |
| `*.project.json` | Nested project |

Some properties can't live-sync because of plugin API limits: binary data such as Terrain and CSG parts, `MeshPart.MeshId` and `HttpService.HttpEnabled`. For these, build a place file instead. — [rojo.space sync details](https://rojo.space/docs/v7/sync-details/)

**Maps and builds versus code in Git**

Roblox's "Compare file-based workflows" page defines three models:

| | Studio-native | Partially managed | Fully managed |
|---|---|---|---|
| Source of truth | The place, for everything; Script Sync copies scripts to Git | Git for code; the place for models, terrain and UI | Git for everything; places are CI build output |
| Good fit | Fewer than 5 creators, one place | Several programmers, multi-place games | Teams needing review and history on every asset |
| Fully managed tooling | | | Rojo builds; Tarmac uploads images; the Assets API; rbx-merge for readable diffs and property-level merges |

- Most teams don't need fully managed. Start simple.
- Use separate games (not places) under one group for each environment (dev, staging, prod), so DataStores stay separate. — [Creator Docs: file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)

**Argon**
- Alive but niche:
  - Repo argon-rbx/argon: not archived, ~158 stars, 682 commits, 9 open issues and 12 open PRs at time of fetch.
  - Advertises "two-way sync of code and other instances with their properties" and building to binary or XML.
  - Has a VS Code extension that wraps the CLI. — [GitHub argon-rbx/argon](https://github.com/argon-rbx/argon)
- The developer claims "almost 100% Rojo-compatible". Argon 2 was a rewrite that changed `.source` files to `.src`. A user reported 2.0.22 needing a newer GLIBC on Debian. — [DevForum Argon thread](https://devforum.roblox.com/t/argon-full-featured-tool-for-roblox-development/2021776)

**Other or emerging tools (unverified maturity)**
- RbxSync advertises "true two-way sync" plus an MCP server. — [github.com/devmarissa/rbxsync](https://github.com/devmarissa/rbxsync); [glama.ai RbxSync MCP](https://glama.ai/mcp/servers/Smokestack-Games/rbxsync)
- "Yeet" does bidirectional sync between Studio and VS Code or Antigravity. — [DevForum: Yeet](https://devforum.roblox.com/t/yeet-%E2%80%94-bidirectional-sync-between-roblox-studio-and-vs-code-antigravity/4622547)
- Pesde is a package manager, not a sync tool (see Q3).

**Roblox Studio MCP server (agent ↔ live Studio bridge, adjacent to sync)**
- Built into Studio. Enable it via **… ⟩ Manage MCP Servers ⟩ Enable Studio as MCP server**. Claude Code is a listed quick-connect client.
- Its tools include `execute_luau`, with `datamodel_type` set to Edit, Client or Server.
- Roblox warns that clients can read and modify open places.
- The older `Roblox/studio-rust-mcp-server` is superseded by the built-in server. — [Creator Docs: Studio MCP](https://create.roblox.com/docs/studio/mcp); [GitHub Roblox/studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server)
- In April 2026 Roblox announced "Studio going agentic", including parallel agents and long-running cloud agent workflows. — [Roblox newsroom Apr 2026](https://about.roblox.com/en-au/newsroom/2026/04/roblox-studio-going-agentic); [The Next Web](https://thenextweb.com/news/roblox-ai-assistant-agentic-tools-planning-procedural-models)

### Inferences
- **Most used:** Rojo remains the de facto community standard for Git-based development. Roblox's docs build around it, and Rokit, Wally, templates and luau-lsp sourcemaps all assume it. Script Sync is newer and likely the most common route for Studio-first developers who just want an external editor. I found no usage statistics comparing them.
- **Best for an AI agent such as Claude Code:**
  - Rojo in partially managed mode is the stronger default for a new project:
    - Disk is authoritative and Rojo pushes changes live, so the agent never fights a Studio-side conflict dialog.
    - `default.project.json` makes the Studio mapping explicit and readable.
    - `rojo sourcemap` feeds luau-lsp for headless type checking.
    - `rojo build` gives a reproducible `.rbxl`.
    - Remotes and other small instances can be authored as `.model.json` or `.meta.json`, which are text an agent can edit.
  - Script Sync fits better when the game already lives in Studio. It needs no config, and the two-way flow means agent edits appear in Studio immediately. But it ignores non-script instances, mishandles tagged or attributed scripts (a data-loss risk), and its Keep Studio / Keep Disk prompt is all-or-nothing.
  - Pairing either one with the built-in Studio MCP server lets the agent inspect the DataModel and run Luau in Edit or Server or Client context to verify behaviour.
- **Naming clash:** In Script Sync, `.client.luau` means a Script with RunContext Client and `.local.luau` means a LocalScript. Rojo's documented default maps `.client.lua` to LocalScript. Don't assume a repo is portable between the two tools without checking the run-context semantics.
- **Maps:** The practical pattern for one developer plus an agent:
  - Keep terrain, builds and UI in the published place.
  - Rojo owns only named code folders: set `$ignoreUnknownInstances` so Rojo doesn't delete Studio-made content.
  - Use `rojo syncback` once to import an existing place's scripts.
  - Optionally export key models as `.rbxm` into Git.

### Gaps
- No adoption numbers for Rojo against Script Sync against Argon.
- The Script Sync default file extension (`.luau` or `.lua`) isn't stated in the docs page as fetched.
- Whether Rojo and Script Sync can safely run at the same time on the same tree isn't documented. The FAQ doesn't say.
- Argon's latest version number and date weren't visible (the Releases section didn't render).
- The current state of Rojo's `emitLegacyScripts` project option, which changes how `.client` files map to RunContext, wasn't verified in this session.
- RbxSync and Yeet maturity are unverified.

## Q2. Toolchain managers: Rokit, Aftman or Foreman, and installing on macOS

### Takeaway
**Rokit** (rojo-rbx/rokit) is current and is the one Roblox's Creator Docs recommend. It reads `rokit.toml` and also legacy `aftman.toml` and `foreman.toml` files. Foreman is Roblox-internal-oriented and Aftman is effectively legacy. On macOS, install Rokit with its curl script or with `cargo install rokit --locked`. Homebrew ships Rojo itself (7.7.1, with Apple Silicon bottles) but not Rokit.

### Cited Findings
- Roblox's external-tools page recommends Rokit as the toolchain manager, describing it as "like nvm, not npm". A `rokit.toml` lists tools and versions, and `rokit install` sets them up on every machine. The stated goal: clone, install Rokit, run a few commands, and match the team's environment. — [Creator Docs: external tools](https://create.roblox.com/docs/projects/external-tools.md)
- Rokit's README:
  - Foreman "is maintained by Roblox itself and has angled itself towards internal uses at Roblox".
  - Aftman is "maintained by a third party that is no longer interested in Roblox".
  - Rokit works in projects using `foreman.toml` or `aftman.toml`, which are mutually incompatible with each other.
  - Commands: `init`, `add`, `install`, `list`, `update`, `authenticate`, `self-install`, `self-update`.
  - Stats at fetch: MIT, ~546 stars, 393 commits. — [GitHub rojo-rbx/rokit](https://github.com/rojo-rbx/rokit)
- macOS install: `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash`, or `cargo install rokit --locked` followed by `rokit self-install`. — [GitHub rojo-rbx/rokit](https://github.com/rojo-rbx/rokit)
- The highest Rokit version seen on docs.rs is 1.1.0. — [docs.rs rokit 1.1.0](https://docs.rs/crate/rokit/1.1.0/source/README.md)
- Aftman added `aftman trust` in 0.2.6. It's a general-purpose CLI tool installer. — [docs.rs aftman 0.2.6](https://docs.rs/crate/aftman/0.2.6/source/README.md); [GitHub LPGhatguy/aftman](https://github.com/LPGhatguy/aftman)
- Homebrew's `rojo` formula is at 7.7.1, with Apple Silicon bottles for macOS Tahoe, Sequoia and "golden gate". The Homebrew page lists no Rokit, StyLua, Selene, luau-lsp, Lune or Wally formulae. — [formulae.brew.sh/formula/rojo](https://formulae.brew.sh/formula/rojo)
- StyLua is packaged in MacPorts. — [MacPorts stylua](https://ports.macports.org/port/stylua/stats/)

### Inferences
- For an agent, Rokit is the best choice because it pins exact versions in a text file the agent can read and edit, and the same versions reproduce in CI. Avoid mixing Homebrew's Rojo with Rokit's Rojo: two binaries on PATH could cause version-mismatch confusion with the plugin.
- Typical pinned set for a Rojo project: rojo, wally (or pesde), lune, stylua, selene, luau-lsp and wally-package-types. The atdasu template pins exactly this set (Q7).

### Gaps
- Rokit's latest release and date weren't visible on GitHub. The 1.1.0 figure comes from docs.rs and may not be the newest.
- Rokit's exact PATH setup on macOS (the shell profile it edits and its bin directory) wasn't confirmed.
- Foreman's current release activity wasn't checked.

## Q3. Package managers: Wally or Pesde, and popular packages

### Takeaway
**Wally** (0.3.2) is still the package manager Roblox's own docs use. Its known pain point is that its link modules break type resolution unless you run `wally-package-types`. **Pesde** (0.7.3) is the newer, multi-runtime (Roblox plus Lune) alternative. It has its own registry and can also pull Wally and Git dependencies. Wally remains the default for Roblox game projects. Newer entrants such as Forest and Cealshell exist but are marginal.

### Cited Findings
- Roblox's docs:
  - Use `wally init`, add dependencies to `wally.toml`, then `wally install`, which creates `Packages/`.
  - Map `Packages` in `default.project.json`, for example under ReplicatedStorage.
  - The docs' example (below) also shows `react-roblox = "jsdotlua/react-roblox@17.2.1"`. — [Creator Docs: external tools](https://create.roblox.com/docs/projects/external-tools.md)
  ```toml
  [package]
  name = "my-home-directory/my-new-experience"
  version = "0.1.0"
  registry = "https://github.com/UpliftGames/wally-index"
  realm = "shared"

  [dependencies]
  react = "jsdotlua/react@17.2.1"
  cryo = "phalanxia/cryo@1.0.3"
  ```
- The Roblox Rojo guide's `rokit.toml` pins `upliftgames/wally@0.3.2`. — [Creator Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
- Wally generates link modules that break type resolution unless you run `wally-package-types` after each install. — [DevForum: Why you should use Wally](https://devforum.roblox.com/t/why-you-should-use-wally-a-package-manager-for-roblox/1977617) (search summary)
- Pesde:
  - A Luau package manager supporting multiple runtimes (Roblox, Lune), inspired by npm, pnpm, Wally and Cargo.
  - Has its own registry and can use Wally and Git sources.
  - Latest on docs.rs is 0.7.3. — [docs.rs pesde latest](https://docs.rs/crate/pesde/latest); [lib.rs pesde](https://www.lib.rs/crates/pesde)
- Forest is a new package manager and registry promoted on the DevForum. Its thread calls pesde "well-built", and one commenter there disputes pesde's registry claims; this is low-reliability, partisan discussion. — [DevForum: Forest](https://devforum.roblox.com/t/forest-package-manager-the-modern-package-platform-for-roblox/4766024)
- Cealshell is a registry-less package manager that runs inside Studio. — [DevForum: Cealshell](https://devforum.roblox.com/t/cealshell-a-registry-less-package-manager-for-roblox-studio/4685819)
- Packages commonly seen in 2026 templates:

  | Package | Purpose | Source |
  |---|---|---|
  | React-Lua (jsdotlua/react, react-roblox) | UI | [Creator Docs](https://create.roblox.com/docs/projects/external-tools.md); [Lordgrimz template](https://github.com/Lordgrimz/roblox-game-template) |
  | Vide | UI | [atdasu/rojo](https://github.com/atdasu/rojo) |
  | ProfileStore | Player data | [Lordgrimz template](https://github.com/Lordgrimz/roblox-game-template); [frrazer boilerplate](https://github.com/frrazer/roblox-game-boilerplate/tree/master) |
  | Replica | Replicated state | [LucyKitsune19/roblox-framework](https://github.com/LucyKitsune19/roblox-framework) |
  | Packet | Typed networking | [frrazer boilerplate](https://github.com/frrazer/roblox-game-boilerplate/tree/master) |
  | Jest-Lua | Tests | [Lordgrimz template](https://github.com/Lordgrimz/roblox-game-template) |
  | Cryo | Immutable tables | [Creator Docs](https://create.roblox.com/docs/projects/external-tools.md) |

  A DevForum reply in July 2026 also cites React-Luau, a port of React 17, as evidence the declarative UI ecosystem has matured. — [DevForum: Luau vs roblox-ts](https://devforum.roblox.com/t/luau-vs-typescript-roblox-ts-for-production-roblox-games/4757257)

### Inferences
- For a solo project driven by an agent: use Wally, plus `wally-package-types` in Rokit, run after `wally install`. Commit `wally.toml` and `wally.lock`, and gitignore `Packages/` (the atdasu template commits `wally.lock`). This matches Roblox's docs and most templates, so the agent finds more examples to imitate.
- Pesde is worth it mainly if you also write standalone Lune tooling and want one manager for both.

### Gaps
- No download or usage statistics for Wally against Pesde.
- Wally's maintenance cadence in 2026 (last release date) wasn't verified.
- Pesde's latest release date wasn't verified.
- No authoritative "most popular packages" ranking was found. The list above comes from templates and docs.

## Q4. Luau tooling: luau-lsp, StyLua, Selene, strict mode and the new type solver, darklua, Lune

### Takeaway
**luau-lsp 1.71.0** (Dec 13, 2026) is the language server and headless checker. As of 1.71.0, `luau-lsp analyze` **uses the new type solver by default**. Roblox's docs recommend it, together with the "Luau Language Server Companion" Studio plugin, as the VS Code language server, including for Script Sync users. StyLua is at 2.5.2 and handles formatting. Selene handles linting. Lune (0.10.4 in Roblox's example) is the standalone Luau runtime for scripts and offline tests. In Studio, the new type solver is generally released for nonstrict code, but strict-mode projects stay on the old solver unless they opt in. That creates a possible mismatch with luau-lsp's new default.

### Cited Findings
- luau-lsp releases (2026):

  | Version | Date | Luau | Notes |
  |---|---|---|---|
  | **1.71.0** | Dec 13 | 0.750 | **Breaking:** `luau-lsp analyze` uses the new solver by default; opt out with `--flag:LuauSolverV2=false`. `.jsonc` module requires, matching Rojo. |
  | 1.70.1 | Sep 27 | 0.740 | |
  | 1.70.0 | Sep 20 | 0.739 | `nearestAbsolute` auto-import style; setting to ignore `.lua` files |
  | 1.69.0 | Jul 18 | 0.729 | Fix for use-after-free crashes after sourcemap updates; Studio plugin encoder fix |
  | 1.67.0 | May 10 | 0.720 | Server/client boundary filtering for auto-imports; fixed `analyze` string requires with a sourcemap |
  | 1.66.0 | Apr 11 | 0.716 | Studio plugin settings renamed to `luau-lsp.studioPlugin.*`; minimum VS Code 1.82.0 |
  | 1.65.0 | Apr 6 | 0.715 | Sourcemap-aware Roblox string requires; built-in `@game` alias; experimental Luau-based source transform plugins |

  — [GitHub luau-lsp releases](https://github.com/JohnnyMorganz/luau-lsp/releases)
- luau-lsp settings include `luau-lsp.sourcemap.enabled` and `luau-lsp.sourcemap.autogenerate`; the extension can autogenerate the Rojo sourcemap. — [luau-lsp docs via search](https://docsearch.algolia.com/mcp/docs/repo/johnnymorganz/luau-lsp)
- Rojo provides `rojo sourcemap` (with `--absolute` since 7.6.0), and `sourcemap.json` is in Rojo's default .gitignore (7.6.1). — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- The Script Sync docs recommend the VS Code "Roblox Luau LSP" extension plus the "Luau Language Server Companion" Studio plugin, plus selene and StyLua (community-maintained). — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)
- Roblox's external-tools page lists selene as the linter, StyLua as the formatter, luau-lsp as the language server, Lune as the standalone runtime, Tarmac for asset upload, and rbx-merge for place/model diffs. — [Creator Docs: external tools](https://create.roblox.com/docs/projects/external-tools.md)
- New type solver:
  - General release announced Nov 20, 2025. It is on by default for **nocheck/nonstrict** code.
  - **Strict-mode projects stay on the old solver by default.** Opt in with the workspace property `UseNewLuauTypeSolver` = Enabled.
  - The Studio Beta toggle was removed Jan 7, 2026. The old solver remains available "through 2026".
  - A new `LuauTypeCheckMode` workspace property sets the default mode for files without a directive. Roblox templates default to Nonstrict.
  - Caveats: slower in some cases with high memory use, more verbose errors, and some "blocked type" errors. — [DevForum: General Release, new type solver](https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991)
- StyLua latest is **v2.5.2**. v2.5.0 (2026-05-16) added Luau `const` variable support; 2.5.1 and 2.5.2 were npm publishing fixes. — [newreleases.io StyLua v2.5.0](https://newreleases.io/project/github/JohnnyMorganz/StyLua/release/v2.5.0); [v2.5.2](https://newreleases.io/project/github/JohnnyMorganz/StyLua/release/v2.5.2); [docs.rs stylua](https://docs.rs/crate/stylua/latest)
- Lune is pinned at `lune-org/lune@0.10.4` in Roblox's Rojo guide. — [Creator Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
- Offline-test pattern (atdasu template):
  - `tests/*.luau` are Lune scripts that require `../src` modules with hand-made fakes.
  - `lune run test` runs the tests; `lune run check` runs format, lint, type-check and tests.
  - Strict mode is set through the root `.luaurc`. — [GitHub atdasu/rojo](https://github.com/atdasu/rojo)
- darklua appears in templates. In dabcow/RobloxTemplate, darklua plus Rojo's sourcemap resolve Luau requires for a code graph. — [GitHub dabcow/RobloxTemplate](https://github.com/dabcow/RobloxTemplate) (search snippet)
- An agent-kit template runs selene and luau-lsp in a Claude Code hook after every Luau edit. — [GitHub JashanMaan28/roblox-agent-kit](https://github.com/JashanMaan28/roblox-agent-kit) (search snippet)

### Inferences
- The agent's verification loop, entirely headless with no Studio needed:
  1. `rojo sourcemap -o sourcemap.json`
  2. `luau-lsp analyze` with the sourcemap and Roblox definitions
  3. `selene src`
  4. `stylua --check src`
  5. `lune run test`
  These are fast, deterministic checks a hook or CI can enforce.
- If the repo uses `--!strict` and luau-lsp 1.71+, the CLI will check with the new solver while Studio (strict, default) may still use the old one. Either set `UseNewLuauTypeSolver = Enabled` in the place or pass `--flag:LuauSolverV2=false` to the CLI, so the agent and Studio agree.
- Prefer `.luau` over `.lua`:
  - Script Sync's naming table uses `.luau`.
  - Rojo has supported `.luau` since 7.2.0 and generates `init.luau` since 7.4.0 (per the changelog summary).
  - luau-lsp can now ignore `.lua` files.

### Gaps
- Selene's latest version and maintenance status weren't found. The search returned nothing.
- Lune's newest version beyond the 0.10.4 pin in Roblox's docs is unverified.
- darklua's version and current role weren't verified beyond the template snippet.
- The exact current `luau-lsp analyze` flags weren't fetched. From prior knowledge, and unverified for 1.71: `luau-lsp analyze --sourcemap=sourcemap.json --definitions=<roblox globalTypes.d.luau> --base-luaurc=.luaurc src`.
- Whether the old solver is actually retired in Studio at the start of 2027 isn't announced in what I found.

## Q5. roblox-ts as a TypeScript alternative: pros and cons for AI agents

### Takeaway
roblox-ts is still a viable workflow choice, and some studios report AI tools do better in TypeScript. But that claim is anecdotal; no benchmark compares LLM output in TypeScript and Luau. Luau's new type solver has narrowed the type-safety gap. The main costs are a compile step, stack traces that point at compiled Luau, and a smaller, separate (npm `@rbxts`) ecosystem.

### Cited Findings
- Last Level Studios (March 2026 blog) switched to roblox-ts and claims "even AI coding tools perform significantly better with TypeScript". This is their own experience, not a benchmark. — [Last Level: Why We Use TypeScript Instead of Luau](https://lastlevel.pages.dev/blog/why-we-use-typescript-instead-of-luau)
- A 2026 overview argues for stricter types: `FindFirstChild` is typed `Instance | undefined` and the compiler forces nil handling. It also notes runtime errors point at compiled Luau, which makes debugging harder. — [RoWatcher: roblox-ts in 2026](https://rowatcher.com/news/roblox-ts-in-2026-typescript-for-serious-roblox-dev)
- A DevForum thread from July 26, 2026 reached these points:
  - roblox-ts is a workflow and maintainability choice with no noticeable runtime gap.
  - Most major frameworks have `@rbxts` npm equivalents.
  - One reply argues the modern Luau type solver gives "near feature parity" with TypeScript.
  - The thread didn't actually address AI assistance. — [DevForum: Luau vs roblox-ts](https://devforum.roblox.com/t/luau-vs-typescript-roblox-ts-for-production-roblox-games/4757257)
- Roblox's OpenGameEval (Dec 2025) is an open-source benchmark for LLM assistants in Studio. No TypeScript-vs-Luau comparison was found in it. — [Roblox newsroom: OpenGameEval](https://about.roblox.com/newsroom/2025/12/opengameeval-benchmark-agentic-ai-assistants-roblox-studio)

### Inferences
- Pros for agents:
  - LLMs have far more TypeScript in training data.
  - `tsc` gives a strict, well-understood error signal.
- Cons for agents:
  - Most Roblox examples, docs, DevForum answers and templates (including every AI-agent template found in Q7) are Luau, and so is Roblox's own tooling: Script Sync, the Studio MCP `execute_luau` tool and Roblox Assistant.
  - Compiled output is what runs in Studio, so runtime errors and MCP-driven debugging happen in Luau anyway.
- For a single developer whose agent also needs to read and debug in Studio, plain strict Luau with luau-lsp is the lower-friction default. roblox-ts makes sense mainly when the developer is already a TypeScript expert.

### Gaps
- roblox-ts's current version, release cadence and maintenance status weren't found.
- No quantitative LLM benchmark compares TypeScript and Luau for Roblox.

## Q6. Canonical folder layout and naming conventions

### Takeaway
The de facto layout puts `src/server` in ServerScriptService, `src/client` in StarterPlayer.StarterPlayerScripts and `src/shared` in ReplicatedStorage, with Wally's `Packages` under ReplicatedStorage. Use `.luau` files with `.server`/`.client` suffixes, and `init.luau` to make a folder into a script.

### Cited Findings
- Roblox's docs show `default.project.json` mapping `ReplicatedStorage.Shared` → `src/shared` and `ReplicatedStorage.Packages` → `Packages`. Packages can also go under ServerScriptService or StarterPlayerScripts. — [Creator Docs: external tools](https://create.roblox.com/docs/projects/external-tools.md)
- A 2026 agent-oriented template's `default.project.json` maps:

  | Disk | Studio |
  |---|---|
  | `src/shared` | `ReplicatedStorage.Shared` |
  | `src/server` | `ServerScriptService.Server` |
  | `src/client` | `StarterPlayer.StarterPlayerScripts.Client` |
  | `libraries/*` | `ReplicatedStorage.InternalLibraries` |
  | `Packages` | `ReplicatedStorage.Packages` |
  | `ServerPackages` | `ServerStorage.ServerPackages` |

  Every service sets `$ignoreUnknownInstances`, so Rojo "owns only those named folders". — [GitHub atdasu/rojo](https://github.com/atdasu/rojo)
- Rojo mapping: `*.server.lua(u)` → Script; `*.client.lua(u)` → LocalScript; other `*.lua(u)` → ModuleScript; `init.*` makes the parent directory that script type. — [rojo.space sync details](https://rojo.space/docs/v7/sync-details/)
- Rojo 7.5.0 added the `.plugin.lua(u)` run context and `syncRules` for custom suffix mapping (`serverScript`, `clientScript`, `moduleScript`, `json`, `toml`, `rbxm`, `ignore`, and more). — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)
- Script Sync naming uses `.luau`, `.server.luau`, `.client.luau` (RunContext Client), `.local.luau` (LocalScript), `.legacy.luau`, `.plugin.luau` and `init.*.luau`. — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)

### Inferences
- A minimal `default.project.json`, combining the cited mappings (illustrative, not copied from one source):
  ```json
  {
    "name": "my-game",
    "tree": {
      "$className": "DataModel",
      "ReplicatedStorage": {
        "$ignoreUnknownInstances": true,
        "Shared": { "$path": "src/shared" },
        "Packages": { "$path": "Packages" }
      },
      "ServerScriptService": {
        "$ignoreUnknownInstances": true,
        "Server": { "$path": "src/server" }
      },
      "StarterPlayer": {
        "StarterPlayerScripts": {
          "$ignoreUnknownInstances": true,
          "Client": { "$path": "src/client" }
        }
      }
    }
  }
  ```
- Typical repo root: `default.project.json`, `rokit.toml`, `wally.toml`, `wally.lock`, `selene.toml`, `stylua.toml`, `.luaurc` (strict mode and aliases), `src/`, `tests/` (Lune), `.lune/` (Lune scripts), plus `AGENTS.md`/`CLAUDE.md`. Gitignore `Packages/`, `sourcemap.json` and `*.rbxl`. This is based on atdasu/rojo and Rojo's defaults.

### Gaps
- `rojo init`'s exact default output in 7.7.x wasn't fetched in this session. It historically creates `src/{server,client,shared}`; this is unverified for 7.7.
- No official Roblox "canonical layout" page beyond the partial example.

## Q7. Starter templates, including ones designed for AI agents (CLAUDE.md or AGENTS.md)

### Takeaway
By late 2026 a cluster of GitHub templates explicitly target AI agents. They pair Rojo, Rokit, Wally and strict Luau with AGENTS.md/CLAUDE.md, `.claude/skills` or rules, and hooks that run selene and luau-lsp. All are small, low-star repos, so treat them as patterns to copy rather than vetted standards.

### Cited Findings
- **atdasu/rojo**:
  - Stack: Luau, Rojo, Wally, Rokit and Lune, with offline Lune tests, a Vide UI kit and CI. Pins rojo, wally, lune, stylua, selene, luau-lsp and wally-package-types.
  - `AGENTS.md` is a short routing table pointing to `.ai/` docs. `CLAUDE.md` just imports `AGENTS.md`. `.claude/rules/` holds path-scoped rules.
  - CI runs lint, test and build jobs. Actions are SHA-pinned. The release workflow attaches the built place file.
  - Very new: 0 stars, 4 commits. — [GitHub atdasu/rojo](https://github.com/atdasu/rojo)
- **Lordgrimz/roblox-game-template**: Rojo, strict Luau, Wally, React-Lua, ProfileStore, Jest-Lua and GitHub Actions. `AGENTS.md` plus 8 skills in `.claude/skills/` covering server authority, remote validation and Robux purchases. Usable from Claude Code, Codex or Cursor. — [GitHub Lordgrimz/roblox-game-template](https://github.com/Lordgrimz/roblox-game-template)
- **dabcow/RobloxTemplate**: `AGENTS.md` and `CLAUDE.md`; an optional "graphify" code graph built with darklua and Rojo's sourcemap. — [GitHub dabcow/RobloxTemplate](https://github.com/dabcow/RobloxTemplate)
- **JashanMaan28/roblox-agent-kit**: uses Rokit to pin rojo, wally, luau-lsp, selene, StyLua and Lune. A hook runs selene and luau-lsp after every Luau edit, and there is a read-only reviewer agent. — [GitHub JashanMaan28/roblox-agent-kit](https://github.com/JashanMaan28/roblox-agent-kit)
- **rodrigo-guerraa/roblox-hub**: a Rojo template with pinned tooling and a starter `CLAUDE.md`. It includes drop-in systems (saving, monetization, live-ops, a UI kit) and agent skills. — [GitHub rodrigo-guerraa/roblox-hub](https://github.com/rodrigo-guerraa/roblox-hub)
- **frrazer/roblox-game-boilerplate**: "for AI agents". Rojo, Wally, typed Packet networking, ProfileStore, strict Luau and `AGENTS.md`. Forks exist: Samgith2025 and LouisGauvrit. — [GitHub frrazer/roblox-game-boilerplate](https://github.com/frrazer/roblox-game-boilerplate/tree/master)
- **LucyKitsune19/roblox-framework**: a Claude Code plugin providing a Luau starter framework (loaders, Services/Controllers, ProfileStore with Replica, and a style checker). — [GitHub LucyKitsune19/roblox-framework](https://github.com/LucyKitsune19/roblox-framework)
- Rojo's own repo now has an `AGENTS.md` and an AI policy (PR #1280). — [rojo-rbx/rojo commits](https://github.com/rojo-rbx/rojo/commits)

### Inferences
- The recurring shape of an agent-ready repo:
  - Rokit-pinned toolchain
  - Rojo with `$ignoreUnknownInstances`
  - Strict `.luaurc`
  - Offline Lune tests with dependency injection
  - One `check` command (format, lint, typecheck, test)
  - A post-edit hook that runs selene and luau-lsp
  - `AGENTS.md` as the index, with `CLAUDE.md` importing it
- This matches the user's own preference for gates tested end to end. A planted type error should show up in hook output.
- Most details above come from search snippets or README fetches, not from cloning and running the templates.

### Gaps
- No well-known, high-star, community-endorsed AI template was identified. Star counts weren't available for most of these repos.
- The classic non-AI Rojo starter templates (for example older Knit-based ones) weren't surveyed for current maintenance.

## Q8. macOS and Apple Silicon gotchas

### Takeaway
The whole toolchain runs natively on Apple Silicon: Studio, Rojo (since 7.1.1) and Homebrew bottles. `rojo plugin install` finds the Studio plugins folder automatically. Script Sync uses "Reveal in Finder", and Studio settings open with ⌥S. The main gotchas are PATH conflicts between Homebrew and Rokit binaries, and finding the plugins folder for manual `.rbxm` installs.

### Cited Findings
- Roblox and Roblox Studio have native Apple Silicon builds. — [DevForum: Native Support for Apple Silicon](https://devforum.roblox.com/t/native-support-for-apple-silicon-better-performance-and-improved-battery-life/2478678); [DevForum: native version for Apple Silicon](https://devforum.roblox.com/t/how-to-get-the-native-version-of-roblox-roblox-studio-for-apple-silicon/2459091)
- Rojo 7.1.1 was the first release supporting Apple Silicon, with `-macos-aarch64` artifacts. — [newreleases.io rojo v7.1.1](https://newreleases.io/project/github/rojo-rbx/rojo/release/v7.1.1)
- Homebrew's rojo 7.7.1 has Apple Silicon bottles for Tahoe and Sequoia. — [formulae.brew.sh/formula/rojo](https://formulae.brew.sh/formula/rojo)
- `rojo plugin install` locates Studio's plugins folder and writes `RojoManagedPlugin.rbxm`. The alternatives are the Creator Store, or dropping the release `.rbxm` into the plugins folder (found via Studio's "Plugins Folder" button). — [docs.rs rojo plugin.rs](https://docs.rs/rojo/7.6.1/src/librojo/cli/plugin.rs.html); [rojo.space v6 install docs](https://rojo.space/docs/v6/getting-started/installation/); [Creator Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
- On macOS the local plugins folder is `~/Documents/Roblox/Plugins/` according to a third-party tool's docs, not an official Rojo or Roblox source. — [RbxSync docs](https://docs.rbxsync.dev/plugin/installation)
- Some Mac users have reported "Unable to create plugin file" errors installing plugins. — [DevForum: Plugins not installing](https://devforum.roblox.com/t/plugins-not-installing-plugins-not-loading-into-folder/2527991)
- Script Sync on macOS uses **Script Sync ⟩ Reveal in Finder**, and Studio Settings open with ⌥S. — [Creator Docs: sync.md](https://github.com/Roblox/creator-docs/blob/main/content/en-us/scripting/sync.md)
- Rojo 7.7.0's `rojo serve` validates Host and Origin and warns when bound to a network-reachable address. Remote access (for example from another machine) needs `--allowed-hosts` or `serveAllowedHosts`. — [Rojo CHANGELOG](https://github.com/rojo-rbx/rojo/blob/master/CHANGELOG.md)

### Inferences
- On Apple Silicon, install Rokit with the curl script, keep Rojo only in `rokit.toml` (not also via brew), then run `rojo plugin install` so the Studio plugin version matches the CLI.
- If Claude Code runs inside a sandbox (such as the T3 Code app), `rojo serve` on localhost:34872 must be reachable from Studio. Running it as a background process from the agent's shell works only if the sandbox allows binding local ports. This is untested here.
- Plugin-folder writes could hit macOS file-permission prompts for `~/Documents` when the command is run from a sandboxed app. This is plausible but unverified.

### Gaps
- No official Roblox or Rojo source was found that states the macOS plugins folder path.
- No source was found on macOS-specific Script Sync bugs.
- Rojo's default port (34872) comes from prior knowledge and wasn't re-verified in this session.
