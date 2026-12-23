---
description: The checks a change goes through (post-edit hook, lune run check and CI, Studio playtest, human F5, two clients) and what none of them cover
type: decision
---

1. Claude Code's post-edit hook runs selene and luau-lsp on each file edited in a
   game's `src/` with Write or Edit. A file changed from Bash skips it; run it by
   hand from the repo root with the JSON on stdin, or it waits forever:
   `lune run post-edit <<< '{"tool_input":{"file_path":"<absolute path>"}}'`.
2. `lune run check`: format, lint, strict types and Lune tests of pure logic, for
   every game. CI runs it on every pull request. Run `lune run format` first;
   it sometimes needs two passes before the format check is clean.
3. A playtest through Studio MCP, then a human pressing F5.
4. Two clients (Studio's Clients and Servers test) for anything multiplayer. No
   agent tool tests multiplayer.

Engine-level tests (jest-roblox-cli, or Open Cloud Luau Execution) wait until there
is engine-dependent logic worth regression-testing.
