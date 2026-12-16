# Collaboration, Ownership and Publishing for a Two-Person, AI-Assisted Roblox Team (state as of December 2026)

Scope: how two hobbyists (possibly on different OSes) should share one Roblox game where most code is written by AI coding agents. Covers Team Create, groups/communities, ownership and revenue, places/environments and publishing, git workflow with Rojo/Script Sync, assets, platform policy (age checks, publishing requirements, DevEx, AI rules), and coordination tools. Research done 2026-12-13. Most Creator Hub doc pages carry no "last updated" date (only "(c)2026 Roblox Corporation"), so they are treated as current as of the fetch date. DevForum announcements carry explicit dates and are cited with them.

Big-picture changes since 2024-2025 that make older tutorials stale:
- Roblox now publishes its own official guidance on Git/Rojo team workflows (Script Sync, "partially managed" and "fully managed" Rojo, environment layout) and says it is "working toward first-party, file-based workflows" ([Roblox: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)).
- Team Create with other people now requires an age check (announced Nov 18, 2025; enforced early 2026) ([DevForum, Nov 2025](https://devforum.roblox.com/t/age-checks-to-access-chat-studio-team-create-and-links-on-roblox/4079702)).
- Publishing public games became gated: first in Dec 2025 (ID verification or real-money purchase), then replaced by a tiered system rolled out from May 19, 2026 (age check for 16+ audiences; ID verification + 2FA + Plus/Premium or a 1,000 Robux refundable fee + evaluation for all-ages audiences) ([DevForum, Dec 2025](https://devforum.roblox.com/t/new-requirements-to-publish-and-update-public-experiences/4143953); [DevForum, Apr 2026](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)).
- Groups were rebranded "Communities" for players (Nov 2024); Creator Hub still says "Groups"; from June 16, 2026 ownership is a property of the Community, not a rank-255 role ([DevForum, June 2026](https://devforum.roblox.com/t/community-ownership-is-now-managed-at-the-community-level/4687884)).
- Mantle (infra-as-code deploy tool) is no longer maintained ([Mantle README](https://github.com/blake-mealey/mantle)).

---

## 1. Team Create / Collaborative Editing: how it works today, drafts, conflicts with Rojo-synced scripts, recommended practice

### Takeaway
Team Create is still Roblox's real-time shared-place editor (live scripting on by default, optional Drafts mode, comments, script history), but it now requires an age check to collaborate with others and it handles code poorly when two people sync the same scripts from disk. Roblox's own docs now recommend exactly the "code in git, world in Team Create" split ("partially managed Rojo") for teams using Git, with each programmer syncing code into a personal dev place rather than into the shared Team Create place.

### Cited Findings
**How Team Create works**
- Permission levels are Owner, Edit (includes Play), Play, No Access. Using "Manage Collaborators" turns Team Create on automatically; you open the session via Creator Dashboard > game tile > "Edit in Studio" — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- User-owned games: you can grant Play to any user or group, but Edit only to Roblox friends (connections) — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Group-owned games: edit rights come from group roles ("Edit experiences" permission grants editing across all group games); individual non-role collaborators can be added to group games only with Play access — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Since May 30, 2025, group owners can grant per-experience permissions to roles: "Play this experience", "Edit this experience", "Edit and publish this experience", "View analytics for this experience" — [DevForum: Grant publish access to specific experiences (May 30, 2025)](https://devforum.roblox.com/t/grant-publish-access-to-specific-experiences-and-more/3670862). A commenter on that thread reported per-experience editors could not upload animations without "Edit all group experiences" (user report, not confirmed) — same source.
- Live collaboration: a Live Collaborators window shows status (inactive after >5 minutes idle); selections/cursors shown in each person's color; "Join" jumps to a collaborator's location or script line; part-anchored comments with @mentions and email digests — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Saving: a collaborative session auto-saves to the cloud every four minutes (the same page also says live-script edits auto-save "every 5 minutes"; the page does not reconcile the two) — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Only the game owner can revert other editors' changes; Roblox warns that people still editing may auto-save over a revert, so disable collaboration first. Activity History logs key setting changes — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)

**Scripts: live editing vs Drafts mode**
- Live Scripting is on by default: multiple people edit one script simultaneously; saved versions appear in Script History — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Drafts mode is off by default; enable via File > Experience Settings > Enable Drafts Mode, and all collaborators must exit the session for it to take effect. Drafts are stored on your local file system and persist across Studio sessions on that machine. You select scripts and click Commit to push them to the shared version — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Drafts conflict handling: a green icon appears if someone else commits a script you are editing; "Compare With Server" shows a diff; "Merge From Server" lets you pick Draft/Server/Other per hunk. Deleted-while-editing scripts can be restored ("Restore Script") — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)

**Age-check requirement (new, 2025-2026)**
- Announced Nov 18, 2025: an age check becomes "a requirement to use the Team Create collaboration feature with other creators early next year"; "All creators will still be able to create in Studio and use Team Create alone." Existing collaborators stay listed but "will be blocked from editing the experience until they complete the requirements." Revenue sharing "will not be impacted" — [DevForum: Age checks for Chat, Team Create, Links (Nov 18, 2025)](https://devforum.roblox.com/t/age-checks-to-access-chat-studio-team-create-and-links-on-roblox/4079702)
- Current docs: you must complete an age check (ID verification or facial age estimation); "Group or game owners must complete this to let collaborators join." By default you can only collaborate with compatible age groups (e.g., 16-17 can collaborate with 13+, but not with under-13). To cross age groups, on first join you must either be a Trusted Friend (Trusted Connection) of every collaborator who has already accessed the game, or have permission from a linked parent account. Blocked collaborators keep Edit permission for Save As, Open Cloud APIs and Creator Hub metadata — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)

**Script Sync (Roblox's built-in disk sync) and Team Create**
- Script Sync two-way syncs Script/LocalScript/ModuleScript/Folder instances with `.luau` files on disk (naming: `name.server.luau`, `name.client.luau`, `name.luau` for ModuleScript, `init.*.luau` for scripts with children). Limits: 10,000 scripts per top-level synced instance, 128 top-level synced instances. It ignores attributes and tags on scripts (risk of data loss) and does not store models/parts — [Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync)
- Script Sync "works with Team Create"; Explorer shows an icon on instances a collaborator is syncing. Roblox advises against multiple people syncing and editing the same script at once: sync keeps working but people "can overwrite each other's changes." "Merging a Git branch doesn't update the place for the rest of the team." Recommended team pattern: Team Create for the shared place, each programmer syncs script folders into their own local Git repo — [Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync)
- Script Sync history: first announced at RDC 2023, re-launched as an opt-in "[Early Preview] Studio Script Sync" (Nov 2024) — [DevForum: Early Preview Studio Script Sync](https://devforum.roblox.com/t/early-preview-studio-script-sync/3257548). The current docs page does not say whether it is beta or GA — [Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync)

**Rojo-synced scripts vs Team Create (official guidance)**
- Roblox's comparison page: when two people sync the same scripts into one Team Create session they can overwrite each other; the fix is for "each programmer to sync code into a personal dev place and merge through Git" — [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)
- Partially managed Rojo ("recommended for most teams that use Git"): Git owns code and config; places and assets stay on Roblox where artists edit via Team Create and packages — [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
- In partially managed Rojo, "Team Create is used only in Dev, and only for art and layout"; code is not edited in a shared Team Create place; "Never hand-edit a Rojo-managed script or ManagedContent in Studio" — [Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)
- Use `$ignoreUnknownInstances: true` on folders/services that both Rojo and builders touch, otherwise "Rojo deleted artist-added content"; use `servePlaceIds` in the project file so Rojo only syncs to listed places — [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
- Team-size guidance: Studio-native (Script Sync) for "teams of fewer than five creators on a single-place game"; partially managed for "several programmers and multi-place games"; fully managed only for teams that need review/history for every instance. "Most teams don't need fully managed Rojo." No tool locks you in — [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)

### Inferences
- For two cousins, the "code in Git, world in Team Create" split is now the officially endorsed pattern, not just folklore. The simplest viable variant: one shared Dev place (Team Create, for building the map/UI together), plus one personal place each where that person's Rojo (or Script Sync) session pushes code from their branch. Never point two live code-sync sessions at the same Team Create place.
- Drafts mode is a Studio-only substitute for source control; if code lives in Git it adds little and can confuse AI-agent edits coming from disk. Leaving Drafts off and keeping Live Scripting off-limits for synced code (by convention) is the lower-friction choice.
- Since Roblox's own team-size table puts "<5 creators, single place" in the Script Sync tier, a two-person team can legitimately start with Script Sync and move to Rojo later; but agents that create non-script instances or need attributes/tags in files will push toward Rojo.
- The age-check gate is the first practical blocker: both cousins must age-check, and if their ages fall in incompatible bands (e.g., one under 13, or one 13-15 vs an adult), they need Trusted Connection status or parental permission before Team Create will work.

### Gaps
- Exact date Team Create age checks were enforced in "early 2026" was not found.
- Whether Script Sync is formally GA as of Dec 2026 is not stated on the docs page.
- Argon (Rojo alternative with two-way sync) was not researched; no 2026 source collected on its Team Create behavior.

---

## 2. Game ownership: personal account vs Group/Community, roles, revenue splits, what happens if one person leaves

### Takeaway
Group ("Community" to players, still "Group" in Creator Hub) ownership is the standard for multi-person projects: it gives role-based edit/publish permissions, shared asset ownership and automatic percentage revenue splits. But every group has exactly one owner (no co-owners), Roblox will not arbitrate disputes, games can move user-to-group but not back to a user, and the group owner alone must meet the stricter publishing requirements. Two cousins should decide up front who owns the group and write down the split.

### Cited Findings
**Groups vs Communities naming**
- Roblox rebranded Groups as Communities on Nov 21, 2024 (per Roblox corporate timeline and DevForum "Introducing Roblox Communities") — [DevForum: Introducing Roblox Communities](https://devforum.roblox.com/t/introducing-roblox-communities/3268307); a staff reply says on Creator Hub and creator features like DevEx "we refer to them as Groups" (search excerpt) — [DevForum: terminology thread](https://devforum.roblox.com/t/documentation-terminology-update-group-should-be-community-%F0%9F%A4%AE%F0%9F%90%81/3926078)
- Group walls became read-only Dec 1, 2025 and slated for removal early 2026; Guilded sunset end of 2025 (search excerpts) — [DevForum: Update on Guilded and Communities](https://devforum.roblox.com/t/update-on-guilded-and-communities/3966775)
- Roles and permissions were unified across Communities and Creator Hub ("[Live] Unified Roles & Permissions", search excerpt; date not captured) — [DevForum: Unified Roles & Permissions](https://devforum.roblox.com/t/live-unified-roles-permissions-for-communities-and-creator-hub/4861700)

**Group basics, roles, safety**
- Groups let multiple creators work on the same game, share assets and profits; creating a group costs 100 Robux. "If a conflict arises within a group, Roblox cannot help arbitrate or resolve disagreements." — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- Roles are hierarchical; permissions grouped into General, Creation (playtest, edit, publish, monetization, secrets, revenue, API keys, data stores, webhooks...) and Community. Two-step verification is required to grant Manage roles, Assign/remove roles, Manage access to group resources, Manage and spend group revenue, or Delete Data Stores — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- Members who can edit all group games can enable Place Copying; Roblox recommends confirming role permissions and disabling Place Copying before adding private assets — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)

**Ownership model (June 2026 change)**
- Posted June 17, 2026: "Community ownership will belong to the Community itself, not to the legacy rank 255 Owner role"; Owner "will only exist as a property of the Community"; owners "still automatically have all permissions." Co-owners are not supported; staff said it was considered but the page would still show "By [singular name]" — [DevForum: Community Ownership Is Now Managed at the Community Level (June 17, 2026)](https://devforum.roblox.com/t/community-ownership-is-now-managed-at-the-community-level/4687884)

**Revenue splits / payouts**
- Payouts page (Finances) is available to the owner or members with Group Revenue permission; some groups may not have it unlocked initially, e.g., due to "the age of the group or insufficient funds" — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- One-time payouts: batch payouts with set amounts (CSV with `userId`, `payoutInRobux`), with 2FA and eligibility checks — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- Recurring percentage splits: group-wide or per-game; each member gets a percentage of game revenue, remainder flows to the group-level split, remainder after that stays in the group balance (worked example: 1,000 Robux split 40/30/10 pays 400/300/100, remaining 200 goes to the group split) — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- Payouts cannot be shared for games that charge paid access in local currency — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- Group payouts count as Earned Robux for DevEx only if "the group funds are composed of bona fide earnings"; Roblox checks group funds for validity — [Roblox Docs: Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange)

**Transferring a game into a group; leaving**
- You can transfer "games to groups you have publish access to" (user to group). Game ID, place ID and URL are retained. Requirements: verified email; upload private ModuleScripts/InsertService assets to the receiving group; recreate user-owned packages as group-owned. Once accepted, Roblox makes the game private and closes all servers; credit card info is removed; Open Cloud API keys' permissions follow the user who generated them and may need re-creating. Transfer requests expire after 7 days; after receiving a game you must wait 30 days before transferring again — [Roblox Docs: Game ownership transfer](https://create.roblox.com/docs/projects/experience-ownership-transfer)
- Existing private server subscription revenue goes to the group and "does not respect any group or game revenue splitting"; new subscriptions do — [Roblox Docs: Game ownership transfer](https://create.roblox.com/docs/projects/experience-ownership-transfer)
- Group-to-user transfer is not supported; a staff reply said Roblox was "not planning on support group -> user so far" and there were "no plans" for transfer to an individual (search excerpts) — [DevForum: Feedback on experience ownership transfer](https://devforum.roblox.com/t/feedback-on-experience-ownership-transfer/4316500); [DevForum: Transfer Experiences to Groups](https://devforum.roblox.com/t/transfer-experiences-to-groups-track-group-activity/3299360)

**Ownership and publishing eligibility**
- From May 19, 2026, for group games "the group owner must meet the requirements" for publishing tiers; only the group owner needs active Plus to share with under-16 users; authorized members must have 2FA enabled to publish — [DevForum: New Publishing Requirements & Evaluation (Apr 13, 2026)](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)
- Conflicting older rule: the Dec 2025 requirements said "Only the person publishing will be required to meet the criteria" for group publishing — [DevForum: New Requirements to Publish and Update Public Experiences (Dec 11, 2025)](https://devforum.roblox.com/t/new-requirements-to-publish-and-update-public-experiences/4143953). The April 2026 post appears to supersede this.

### Inferences
- Recommended structure for the cousins: create one group (100 Robux), owned by whichever cousin is age-checked/ID-verified with 2FA and willing to hold Plus (or pay the fee) — because publishing eligibility now attaches to the group owner. Give the other cousin a role with edit + publish (and ideally revenue-view) permission, and set a per-game recurring split (e.g., 50/50) from day one.
- "If one person leaves": the owner holds everything (game, group-owned assets, revenue balance). If the non-owner leaves, the owner just removes their role. If the owner leaves/quits Roblox, the other has no recourse through Roblox ("cannot help arbitrate"), and the game cannot be transferred back to an individual. A short written agreement between the two is the only real protection.
- Starting in a personal account and transferring later is possible but disruptive (servers closed, game goes private, user-owned packages and API keys must be redone), so starting in the group avoids rework.

### Gaps
- Exact group-ownership transfer procedure (handing the group itself to the other cousin) and whether it still requires the recipient to be a member for some period was not found in 2026 sources.
- Specific eligibility checks for one-time payouts (e.g., minimum membership duration) are not spelled out in the docs.
- Whether group-to-group game transfer launched in 2026 is unconfirmed.

---

## 3. Places and environments; publishing via Studio vs Rojo build + Open Cloud; Mantle, rbxcloud, Asphalt; API keys and scopes

### Takeaway
Roblox now recommends separate games (not just separate places) per environment under one group, so data stores stay isolated, and publishing from CI via the Open Cloud place-publishing endpoint with a user-owned API key scoped to `universe:publish`. `rbxcloud` and plain `curl` are the live tooling options; Mantle is unmaintained.

### Cited Findings
**Environment layout**
- Roblox recommends "making each environment a separate game under the same group rather than a separate place in one game," because data stores and other cloud services are scoped to the game. Suggested environments: Personal dev (per creator), Shared dev, Assets (canonical packages), Stable (CI only, periodic snapshot), Production (copied from stable after approval). Naming like `DEV - ProjectName` is suggested — [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)
- Partially managed workflow: each engineer creates a User place by publishing a copy of Dev to the group, named `USER / [Name] - [Project] - [Level]`; "Publish Dev over your User place" to refresh art/layout; after PR merge, someone runs `git checkout main && git pull`, opens Dev, runs `rojo serve`, connects. Changes needing place data (attributes, placeholder assets) must be added to Dev manually: "Rojo only syncs code and ManagedContent" — [Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)
- Stable deploy: a suggested Lune script downloads Dev, strips PackageLinks, publishes to Stable via Open Cloud; Prod is copied from Stable by the release owner with approval — [Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)
- Fully managed CI table: every PR runs `rojo build`, `stylua --check`, `selene`; merge to main builds `build/place.rbxl` and publishes to Dev; release tag publishes to Stable; approved release publishes the same build to Prod. "Never edit Dev or Stable by hand. The next CI publish overwrites them." — [Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed)

**Open Cloud place publishing API**
- Endpoint: `PATCH https://apis.roblox.com/assets/v1/assets/{placeId}` with `x-api-key` header; form fields `request` (JSON with `assetId`, `assetType: "Place"`, `published`) and `fileContent` (`.rbxl` as `application/octet-stream` or `.rbxlx` as `application/xml`). It returns an async operation; poll `GET .../assets/v1/operations/{operationId}` until `done`, which returns `revisionId` and `isPublished` — [Roblox Docs: Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)
- Scopes: `universe:publish` to publish; `universe-places:write` to save without publishing; both are scoped to the universe — [Roblox Docs: Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)
- Group games: create the key under your user account; "group-owned API keys can't be granted the publish permission" — [Roblox Docs: Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing); repeated in [Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed)
- Limitation: places containing EditableImage, EditableMesh, PartOperation (unions/CSG), SurfaceAppearance or BaseWrap cannot be updated through this API; publish those from Studio — [Roblox Docs: Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)
- Open Cloud publishing is subject to the same creator eligibility criteria as Studio publishing ("creators who publish experiences using the Open Cloud API will need to meet these eligibility criteria", Dec 2025) — [DevForum: New Requirements to Publish (Dec 11, 2025)](https://devforum.roblox.com/t/new-requirements-to-publish-and-update-public-experiences/4143953)

**API key management**
- Keys unused or not updated for 60 days automatically expire; setting expiration dates is discouraged for long-running automation without a rotation process; keys can be IP-restricted with CIDR (don't IP-restrict keys used inside Roblox places); choose minimum scopes and restrict to specific games where the scope allows; `POST api-keys/v1/introspect` checks a key (search excerpts of the API keys page) — [Roblox Docs: Manage API keys](https://create.roblox.com/docs/cloud/auth/api-keys)
- After a game transfer, a key's effective permissions follow the access of the user who last generated it — [Roblox Docs: Game ownership transfer](https://create.roblox.com/docs/projects/experience-ownership-transfer)

**Tooling**
- `rbxcloud` (Sleitnick, Rust CLI + SDK; latest seen 0.17.0): `rbxcloud experience publish -f place.rbxl -p <placeId> -u <universeId> -t published -a <key>` (key can come from `RBXCLOUD_API_KEY`); docs include a GitHub Actions example assuming Aftman (search excerpts; flag names changed across versions) — [rbxcloud docs](https://sleitnick.github.io/rbxcloud/cli/cli-experience); [docs.rs rbxcloud](https://docs.rs/crate/rbxcloud/latest)
- Mantle: "Mantle is no longer maintained. Do not expect responses to tickets, bug fixes, or new features." — [Mantle GitHub](https://github.com/blake-mealey/mantle)
- Toolchain pinning: Roblox's Rojo page recommends Rokit with a `rokit.toml` (example pins `rojo-rbx/rojo@7.7.1`, `upliftgames/wally@0.3.2`, `lune-org/lune@0.10.4`); different Rojo/plugin versions across machines are listed as a cause of sync failures — [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)

### Inferences
- For two hobbyists, a pragmatic subset: three games in the group — `DEV` (Team Create, shared building, code synced from main), `USER - <name>` copies only if both code at once, and `PROD` (public). Skip Stable until there is an audience.
- Because publish-capable keys must be user-owned, the CI publish key effectively belongs to one cousin's account; if that person leaves or the key idles 60 days, deploys break. Document whose key it is in the repo README/task file and set a reminder or a scheduled workflow that uses it.
- Unions/CSG and SurfaceAppearance in a place block API publishing, so a map built with CSG in Team Create must be published from Studio. That fits "world in Team Create, publish from Studio" for small teams; CI publishing is most useful under fully managed Rojo.
- rbxcloud docs still reference Aftman, while Roblox now recommends Rokit; Rokit can install the same GitHub-release tools, but the rbxcloud CI sample will need adapting.

### Gaps
- No 2026-dated source on Open Cloud place file size limits.
- No confirmation of whether `rbxcloud` had 2026 releases beyond 0.17.0.
- Luau Execution API (running tests from CI) is referenced by Roblox docs but its details were not fetched.

---

## 4. Git workflow for 2 people + AI agents: branching, PRs, CI checks, binary files/LFS, .gitignore, sourcemap.json, running Rojo per person

### Takeaway
Keep code (Luau, project JSON, tool config, small `.rbxmx`/`.model.json` config) in Git; keep the map in the Roblox place (partially managed). Use short-lived branches off main, PR review by the other cousin, and a CI job that runs `rojo build` + StyLua + selene. Gitignore `sourcemap.json` and built `.rbxl` files; use Git LFS with locking only if you move to fully managed and store binary art.

### Cited Findings
- Partially managed flow from Roblox docs: branch off main; refresh your User place from Dev; develop with `rojo serve`; run StyLua and selene before opening a PR; get approval; merge; sync Dev from main — [Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)
- What to commit (partially managed): code under `src/`, `ManagedContent/` files (`.luau`, `.model.json`, `.rbxmx`), project and tooling config; export Studio-built config as `.rbxmx` "since XML gives readable diffs"; art and levels stay in the place — [Roblox Docs: Partially managed Rojo](https://create.roblox.com/docs/projects/rojo/partially-managed)
- Rojo setup: `rojo init`, `rojo build -o <name>.rbxl`, `rojo serve`, connect plugin; plugin via Creator Store or `rojo plugin install`; `rojo syncback` (Rojo 7.7+) converts an existing place into project files — [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo); [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)
- CI on every PR (fully managed): `rojo build`, `stylua --check`, `selene`; "Fail the PR if any fail" — [Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed)
- Binary art: source art (FBX, PSD, textures) in Git LFS or Perforce; "Use LFS file locking (git lfs lock) or Perforce exclusive checkout so that only one person edits a file at a time." Art/levels as one `.rbxm` per asset or area ("Binary files are much smaller than XML when they contain meshes"); Terrain is binary, can't live-sync, keep in its own file; syncback doesn't decode terrain as of Rojo 7.7.1 — [Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed)
- `rbx-merge`: a Git diff/merge driver for place and model files that merges non-conflicting property changes instance by instance (`rbx-merge install --write-gitattributes` once per repo; `rbx-merge install` + `rbx-merge doctor` per clone) — [Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed); [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)
- Rojo live sync can't set some properties (e.g., MeshPart.MeshId, terrain, CSG parts), while `rojo build` writes them directly (search excerpt of the comparison page) — [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)
- `.gitignore`: Rojo's own repo ignores `sourcemap.json` (generated for intellisense), `.rbxlx`, and Studio lock files `.rbxl.lock`/`.rbxlx.lock` (search excerpt) — [Rojo repo .gitignore via docs.rs](https://docs.rs/crate/rojo/latest/source/.gitignore). Luau LSP docs advise gitignoring `sourcemap.json` because it is generated on the fly by `rojo sourcemap --watch default.project.json --output sourcemap.json` (search excerpt) — [luau-lsp docs](https://docs.rbxsync.dev/vscode/luau-lsp)
- Editor tooling: Luau Language Server (VS Code) plus its Studio companion plugin; selene (lint) and StyLua (format) are community-maintained — [Roblox Docs: Script Sync](https://create.roblox.com/docs/scripting/sync)
- Cross-machine consistency: pin versions in `rokit.toml` and run `rokit install` — [Roblox Docs: Rojo](https://create.roblox.com/docs/projects/rojo)
- Cross-OS: Roblox Studio runs on Windows (min Windows 10) and macOS (min 10.14, recommended 14+); Linux is not listed — [Roblox Docs: Studio setup](https://create.roblox.com/docs/studio/setup)
- Community pain points: rebuilding scenes to match feature branches is tedious; mixed workflows where CI combines a "Building Place" with Rojo code were hard to track (search excerpts) — [DevForum: Partially managed Rojo git workflow in teams](https://devforum.roblox.com/t/partially-managed-rojo-git-workflow-in-teams/1381762); [DevForum: Proper workflow to use Rojo in a team](https://devforum.roblox.com/t/proper-workflow-to-use-rojo-in-a-team-and-to-manage-all-assets/4006787)

### Inferences
- Each cousin runs `rojo serve` locally on their own machine, connected to their own Studio instance and (ideally) their own User place; `servePlaceIds` in the project file prevents an agent or a person from accidentally syncing a branch into DEV or PROD.
- Rojo, Rokit, StyLua, selene and luau-lsp are cross-platform binaries, so a Mac/Windows split is fine; a Linux cousin could write code and run CI but could not run Studio. Add a `.gitattributes` with `* text=auto eol=lf` to avoid CRLF diffs across Windows and macOS (standard Git practice; not from a Roblox source).
- With AI agents generating most code, the PR is where the human checks intent: require PRs into main, let CI (build + lint + format, optionally luau-lsp analyze) gate merges, and have the other cousin skim each PR. Agents should never commit built `.rbxl` files or `sourcemap.json`.
- Git LFS is unnecessary under partially managed (no binary art in Git); add it only if committing `.rbxm` art or source art.

### Gaps
- No official Roblox `.gitignore` template was found; the doc pages do not give ignore rules.
- No 2026 source compared GitHub Actions templates specifically for Roblox (e.g., setup-rokit actions).
- Argon's 2026 status and team suitability were not researched.

---

## 5. Asset workflow: images/meshes/audio, Asset Manager, Open Cloud Assets API, Asphalt/Tarmac, Creator Store, licensing/moderation

### Takeaway
Upload assets under the group, not personal accounts, because asset privacy now defaults images/meshes/decals to "Restricted" and they only load in games the uploader (or the group) can edit. Asphalt is the maintained Tarmac successor for scripted uploads with a committed lockfile and generated Luau ID modules.

### Cited Findings
- Asset privacy covers Images, Decals and Meshes: when on, newly created ones are "Restricted"; a game can use a restricted asset only if the game is editable by you or by a group in which you have "Edit all group experiences"; for group-owned assets, group members with edit access can use them in that group's games; restricted assets are permission-checked at load time (search excerpts) — [Roblox Docs: Asset privacy](https://create.roblox.com/docs/projects/assets/privacy)
- "[Full Release] Privacy for Newly-Created Image, Mesh, and Decal Assets" was announced on DevForum (date not captured) — [DevForum: Full Release Privacy for Image, Mesh, Decal](https://devforum.roblox.com/t/full-release-privacy-for-newly-created-image-mesh-and-decal-assets/4620416)
- May 2025: sharing expanded so images, decals, meshes, mesh parts and models can be shared with friends and groups; sharing a group asset requires "Manage development item permissions" (search excerpts) — [DevForum: Expanded Sharing for Assets](https://devforum.roblox.com/t/expanded-sharing-for-assets/3641687)
- A DevForum user reported images uploaded from a personal account failing to load in a group-owned game (anecdotal) — [DevForum: Images not appearing in Group Game](https://devforum.roblox.com/t/images-not-appearing-in-group-game/3801819)
- A DevForum thread reports inability to upload assets as a group without "Edit all group experiences" (title only; unverified) — [DevForum thread](https://devforum.roblox.com/t/inability-to-upload-assets-as-group-without-edit-all-group-experiences-permission/4094324)
- Asphalt: "a modern alternative to Tarmac"; syncs images, sounds, videos, animations, models; generates Luau or TypeScript; uploads as `user` or `group` creator (set in `asphalt.toml`); API key needs `asset:read` and `asset:write` and must belong under the configured creator; writes `asphalt.lock.toml`, which you should commit; `asphalt sync cloud --dry-run` exits non-zero if hashes changed (useful in CI). For 3D models it recommends Roblox's 3D Importer instead — [Asphalt GitHub](https://github.com/jackTabsCode/asphalt)
- Fully managed guidance: import source art with Studio's 3D Importer uploading to the project group; re-uploading a changed mesh/texture gives a new asset ID — [Roblox Docs: Fully managed Rojo](https://create.roblox.com/docs/projects/rojo/fully-managed)
- Tarmac uploads images and generates a path-to-asset-ID module (listed as a community tool) — [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)
- Transfer caveat: user-owned packages must be recreated as group-owned when moving a game to a group — [Roblox Docs: Game ownership transfer](https://create.roblox.com/docs/projects/experience-ownership-transfer)
- Roblox is reviewing how uncopylocked games are shared on Creator Store, no timeline — [Roblox Docs: Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)
- Generative-AI policy: "you are responsible for the content delivered to users, even if it is AI-generated" (applies to AI-generated art too) — [Roblox Docs: Generative AI](https://create.roblox.com/docs/generative-AI)

### Inferences
- Configure Asphalt with `creator.type = "group"` and a group-scoped key (asset read/write), commit `asphalt.lock.toml` and the generated Luau module, and add the generated file to StyLua/selene ignore lists. This avoids the "works on my account, broken in the group game" privacy trap.
- For a two-person hobby team, Studio's Asset Manager / 3D Importer (uploading to the group) is fine for meshes; Asphalt pays off mainly for many images/sounds referenced from code.

### Gaps
- Open Cloud Assets API quotas/limits and audio upload limits as of 2026 were not fetched.
- Creator Store licensing terms for free models (attribution, reuse rights) were not researched; no 2026 source collected.
- Asset moderation timelines for new uploads not found.

---

## 6. Platform rules: age/ID verification, publishing requirements, maturity labels, AI-generated content, DevEx, 2025-2026 changes

### Takeaway
2025-2026 brought the biggest gating changes in Roblox's history: age checks for Team Create collaboration, tiered publishing requirements from May 19, 2026 (anyone can publish for personal use; age check for 16+ audiences; ID verification + 2FA + Plus/Premium or a refundable 1,000 Robux fee + an evaluation of 100 unique plays from "highly engaged" players within 60 days for all-ages/Kids/Select), and a mandatory content-maturity questionnaire. There is no rule against AI-written code; creators are responsible for AI output. DevEx stays at 13+, 30,000 Earned Robux, 0.0038 USD/Robux (since Sept 5, 2025).

### Cited Findings
**Publishing requirements timeline**
- Dec 11, 2025 (live Dec 17, 2025): to publish or update a public experience, meet one of: ID verification; a real-money/gift-card purchase since Jan 1, 2025; edit access to a game with 100+ playtime hours Nov 9-Dec 10, 2025; or a completed DevEx in the prior 12 months. Applies to Open Cloud publishing too. Private experiences remain usable and playtestable with teammates. Public experiences need a content maturity label — [DevForum: New Requirements to Publish and Update Public Experiences](https://devforum.roblox.com/t/new-requirements-to-publish-and-update-public-experiences/4143953)
- Apr 13, 2026 (rollout from May 19, 2026): three tiers — (1) "Anyone on Roblox can continue to publish games for personal use"; (2) 16+ and Trusted Friends: age check, account in good standing, at least 2 days old; (3) all ages incl. Roblox Kids and Select: tier 2 plus ID verification, 2FA, active Roblox Plus or Premium, and passing evaluation. May 11, 2026 update added a "one-time, refundable publishing fee of 1,000 Robux per game" as an alternative to the subscription and removed the earlier "Robux Spent" requirement. For group games the group owner must meet requirements; authorized members need 2FA. About 100,000 existing creators got 6 months of free Plus — [DevForum: New Publishing Requirements & Evaluation Process (Apr 13, 2026)](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)
- Kids and Select docs: audiences Kids (5-8), Select (9-15), Roblox (16+). For Kids/Select: age-checked + verified creator account (facial age estimation if under 18, government ID if 18+), 2FA, fee or subscription (Plus/Premium for "2 consecutive months" or the refundable fee), content rating Minimal/Mild/Moderate, and evaluation: "100 unique plays" from highly engaged players within a 60-day window (engagement = account tenure, playtime, and a minimum purchase anywhere on Roblox in the last 60 days; free-to-play games can qualify). Fee refunded 90 days after eligibility (or 90 days after payment if never eligible), not refunded if the game is removed for severe violations. Expedited review: refundable 50,000 Robux. For the 16+ audience, answering "No" to the first age-restricted content question gives a "Content May Vary" rating and release only to age-checked 16+ users; reaching Kids/Select requires the full questionnaire — [Roblox Docs: Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)
- The April 2026 post notes new games "may take longer to grow and to finish evaluation" and games aimed purely at younger users may take longer to pass — [DevForum: New Publishing Requirements (Apr 13, 2026)](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)
- Roblox Plus launched April 30, 2026 at $4.99/month and replaces Premium for new subscribers (search excerpts) — [Roblox Newsroom: Introducing Roblox Plus (Apr 2026)](https://about.roblox.com/newsroom/2026/04/introducing-roblox-plus-subscription); [PCGamesN](https://www.pcgamesn.com/roblox/plus-subscription). Active Premium (incl. Lifetime) meets the Plus publishing requirement — [DevForum: New Publishing Requirements](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)

**Age checks for collaboration and chat**
- Team Create with others requires an age check (see Section 1). Age-check-to-chat started in Australia, New Zealand and the Netherlands Dec 3, 2025 and went global Jan 7, 2026 — [DevForum: Age checks (Nov 18, 2025, updated)](https://devforum.roblox.com/t/age-checks-to-access-chat-studio-team-create-and-links-on-roblox/4079702)

**AI-generated content**
- "All content, including content created by or using generative AI, must adhere to Roblox's Community Standards"; with third-party tools "you are responsible for the content delivered to users, even if it is AI-generated." Games where players interact with a generative AI model must disclose it in the Content Ratings Questionnaire and show an in-game AI notice; extended/chatbot-style or cross-session-memory AI interactions require a Restricted rating (18+) — [Roblox Docs: Generative AI](https://create.roblox.com/docs/generative-AI)
- The generative AI page states no restriction on AI-written code and does not address coding assistants during development — [Roblox Docs: Generative AI](https://create.roblox.com/docs/generative-AI)
- April 2026 Terms of Use update clarified AI tool use and moved AI Features terms into the User and Creator Terms (search excerpt) — [DevForum: Updates to the Roblox Terms of Use (April 2026)](https://devforum.roblox.com/t/updates-to-the-roblox-terms-of-use-april-2026/4548394)

**DevEx**
- Eligibility: at least 13; minimum 30,000 Earned Robux; Roblox-verified email; full compliance with ToS and Community Standards; W-9 or W-8 on file; valid DevEx portal (Tipalti) account, with payment method and tax form provided within one week of the registration link. ID verification and Premium/Plus are not listed as requirements — [Roblox Docs: Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange)
- Rates: 0.0038 USD per Earned Robux ($114 for 30,000); Earned Robux from before Sept 5, 2025 10am PT cash out at 0.0035 and must be cashed out first; a higher 0.0054 rate applies to certain purchases by U.S. players verified 18+ in eligible games — [Roblox Docs: Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange); [Roblox Docs: U.S. 18+ rate](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate)
- Opening a Roblox Wallet caps old-rate Earned Robux at 60,000 (search excerpt) — [Roblox Docs: Wallet](https://create.roblox.com/docs/production/monetization/wallet)
- Third-party sites still quoting 0.0035 or a 100,000 Robux threshold appear out of date or wrong vs the official page — [RoLearn](https://rolearn.dev/guidance/roblox-devex-requirements-2026) contradicted by [Roblox Docs: Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange)

### Inferences
- Practical path for a new two-person team: build and playtest privately (no requirements), then publish to the 16+ tier (age check only) to get early players; pursue all-ages/Kids/Select later if the target audience is young, at which point the group owner needs ID verification, 2FA, and Plus or the 1,000 Robux refundable fee, and the game must clear 100 engaged unique plays.
- Since the group owner carries the all-ages requirements, the cousin who is 18+ (if either is) is the natural owner: under-18s verify by facial age estimation rather than government ID, which is allowed, but DevEx tax forms and payment accounts are simpler for an adult.
- Using Claude or other coding agents to write game code is not restricted by any Roblox rule found; responsibility for what ships is the creators'. In-game AI features (NPC chat via LLMs) carry real policy cost (disclosure, possibly 18+ Restricted).

### Gaps
- No official statement found on whether AI-generated art/assets must be labeled; none found.
- Exact enforcement date of Team Create age checks not found.
- DevEx minimum age for under-18s with tax/payment accounts (parent involvement) not researched.

---

## 7. Communication/planning tools and coordinating with AI agents

### Takeaway
No authoritative 2026 source prescribes a toolset for small Roblox teams. Roblox's own collaboration surface is in-Studio comments plus group forums (walls removed in 2026; Guilded shut down end of 2025), so external tools (Discord, GitHub Issues/Projects) fill the gap. For AI agents, the repo is the coordination layer.

### Cited Findings
- In-Studio comments with @mentions and email digests exist for Team Create — [Roblox Docs: Collaboration](https://create.roblox.com/docs/projects/collaboration)
- Group forums are live for all community owners; walls became read-only Dec 1, 2025 and were slated for removal early 2026; Guilded was sunset end of 2025 (search excerpts) — [DevForum: Forums Are Now Live for All Community Owners](https://devforum.roblox.com/t/forums-are-now-live-for-all-community-owners/3892463); [DevForum: Update on Guilded and Communities](https://devforum.roblox.com/t/update-on-guilded-and-communities/3966775)
- Audit logs (Activity History) show who changed what in group games — [Roblox Docs: Groups](https://create.roblox.com/docs/projects/groups)
- Roblox's docs name the toolchain an agent will need to run locally: Rokit, Rojo, Wally, Lune, selene, StyLua, Luau Language Server — [Roblox Docs: Compare file-based workflows](https://create.roblox.com/docs/projects/file-based-workflows)

### Inferences
- A minimal stack for two cousins: one Discord server (voice + a channel fed by GitHub webhooks for PRs/CI), GitHub Issues (or a Projects board) as the shared task list, and a shared `CLAUDE.md`/`AGENTS.md` at repo root describing the workflow rules (never edit Rojo-managed code in Studio, run `stylua`/`selene` before PR, never commit `.rbxl`/`sourcemap.json`, which place IDs are dev vs prod). Because both cousins' agents read the same file, rules stay consistent across machines.
- Agent-specific risk: an agent with an Open Cloud key in its environment could publish to PROD. Keep publish keys only in GitHub Actions secrets and give local agents no publish-capable key; use `servePlaceIds` so local syncs can only target personal/dev places.
- One-task-per-branch with an issue link gives each agent session a cold-start record, which matters when two people run agents in parallel on the same repo.

### Gaps
- No reliable 2026 survey or Roblox doc on which planning tools hobby teams use; r/robloxgamedev searches returned nothing usable on Discord/Trello practices.
- Roblox's own AI tooling for Studio (Assistant, official Studio MCP server) was not researched here and may be covered by another research thread.
