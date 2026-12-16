--!strict
-- Claude Code PostToolUse hook (wired up in .claude/settings.json).
-- After the agent edits a .luau file under src/, lint and type-check that file.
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

-- Make the path relative to the project root (the hook runs from there).
path = string.gsub(path, "\\", "/")
local root = string.gsub(process.cwd, "\\", "/")
if string.sub(root, -1) ~= "/" then
	root ..= "/"
end
if string.sub(path, 1, #root) == root then
	path = string.sub(path, #root + 1)
end

if not (string.match(path, "^src/") and string.match(path, "%.luau$")) then
	process.exit(0)
end

tools.ensureDefinitions()
tools.sourcemap() -- picks up new files so requires resolve

local problems: { string } = {}

local lint = process.exec("selene", { "--display-style=quiet", path })
if not lint.ok then
	table.insert(problems, "selene:\n" .. lint.stdout .. lint.stderr)
end

local types = process.exec("luau-lsp", tools.analyzeArgs({ path }))
if not types.ok then
	-- Keep the diagnostics, drop luau-lsp's startup chatter.
	local lines: { string } = {}
	for line in string.gmatch(types.stdout .. types.stderr, "[^\n]+") do
		if not string.match(line, "^%[INFO%]") and not string.match(line, "^%[WARN%] client does not allow") then
			table.insert(lines, line)
		end
	end
	table.insert(problems, "luau-lsp:\n" .. table.concat(lines, "\n"))
end

if #problems > 0 then
	stdio.ewrite(`Problems in {path} (fix before moving on):\n` .. table.concat(problems, "\n"))
	process.exit(2)
end
process.exit(0)
