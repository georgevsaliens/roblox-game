--!strict
-- Shared helpers for the .lune/ task scripts.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")

local tools = {}

local DEFINITIONS_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau"
tools.DEFINITIONS = ".cache/globalTypes.d.luau"

-- Roblox API type definitions for luau-lsp. Downloaded once, then cached (gitignored).
function tools.ensureDefinitions()
	if fs.isFile(tools.DEFINITIONS) then
		return
	end
	print("Downloading Roblox type definitions for luau-lsp...")
	local response = net.request(DEFINITIONS_URL)
	if not response.ok then
		error(`Could not download {DEFINITIONS_URL}: HTTP {response.statusCode}`)
	end
	if not fs.isDir(".cache") then
		fs.writeDir(".cache")
	end
	fs.writeFile(tools.DEFINITIONS, response.body)
end

-- Rebuilds sourcemap.json so luau-lsp knows where each file lives in the DataModel.
function tools.sourcemap(): process.ExecResult
	return process.exec("rojo", { "sourcemap", "default.project.json", "--output", "sourcemap.json" })
end

-- Arguments for `luau-lsp analyze` on the given files or folders.
function tools.analyzeArgs(paths: { string }): { string }
	local args = {
		"analyze",
		"--platform=roblox",
		"--sourcemap=sourcemap.json",
		`--definitions=@roblox={tools.DEFINITIONS}`,
		"--base-luaurc=.luaurc",
	}
	for _, path in paths do
		table.insert(args, path)
	end
	return args
end

return tools
