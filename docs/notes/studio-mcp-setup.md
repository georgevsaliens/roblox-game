---
description: How agents reach Studio's MCP server (.mcp.json with the Mac path, a local override on Windows) and why multi_edit is denied
type: decision
---

`.mcp.json` registers Roblox's built-in Studio MCP server as `Roblox_Studio` with
the macOS path, so every Mac clone gets it once the folder is trusted in Claude
Code. On Windows each person adds a local override under the same name
(`CONTRIBUTING.md`, setup). `.claude/settings.json` allows the read-only and
playtest tools without a prompt, and denies `multi_edit` (Studio's script editor
tool) so that agents edit scripts only as files. Whether `multi_edit` is still that
tool's name is unchecked (root backlog).
