--!strict
-- Claude Code PostToolUse hook (wired up in .claude/settings.json).
-- After the agent edits a .luau file in a game's src/, lint and type-check that file.
-- Exit code 2 sends the problems back to the agent, which must fix them.

local process = require("@lune/process")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local tools = require("./lib/tools")

local ok, payload = pcall(serde.decode, "json", stdio.readToEnd())
if not ok or type(payload) ~= "table" then
	process.exit(0)
end

local toolInput = payload.tool_input
local path = if type(toolInput) == "table" then toolInput.file_path else nil
if type(path) ~= "string" then
	process.exit(0)
end

-- Make the path relative to the repo root (the hook runs from there).
path = string.gsub(path, "\\", "/")
local root = string.gsub(process.cwd, "\\", "/")
if string.sub(root, -1) ~= "/" then
	root ..= "/"
end
if string.sub(path, 1, #root) == root then
	path = string.sub(path, #root + 1)
end

if not string.match(path, "%.luau$") then
	process.exit(0)
end

-- The repo once held a single game at its root. Code written there now reaches no game.
if string.match(path, "^src/") or string.match(path, "^tests/") then
	stdio.ewrite(`{path} is outside every game, so Rojo never syncs it. Put it in games/<name>/{path}.`)
	process.exit(2)
end

local folder, file = string.match(path, "^(games/[^/]+)/(src/.+)$")
if not folder then
	folder, file = string.match(path, `^({tools.TEMPLATE})/(src/.+)$`)
end
if not folder or not file then
	process.exit(0)
end

tools.ensureDefinitions()

local problems: { string } = {}

local lint = process.exec("selene", { "--display-style=quiet", path })
if not lint.ok then
	table.insert(problems, "selene:\n" .. lint.stdout .. lint.stderr)
end

local types = tools.analyze(folder, file)
if not types.ok then
	table.insert(problems, "luau-lsp:\n" .. tools.diagnostics(types))
end

if #problems > 0 then
	stdio.ewrite(`Problems in {path} (fix before moving on):\n` .. table.concat(problems, "\n"))
	process.exit(2)
end
process.exit(0)
