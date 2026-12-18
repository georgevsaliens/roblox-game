--!strict
-- Shared helpers for the .lune/ task scripts. They run from the repo root.

local fs = require("@lune/fs")
local net = require("@lune/net")
local process = require("@lune/process")

local tools = {}

local DEFINITIONS_URL = "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau"
local DEFINITIONS = ".cache/globalTypes.d.luau"

-- The blank game that `lune run new-game` copies. Checked like a real game, so it cannot rot.
tools.TEMPLATE = "template"

-- Every folder that holds a game: "games/<name>" for each one, then the template.
function tools.gameFolders(): { string }
	local folders: { string } = {}
	for _, name in fs.readDir("games") do
		if fs.isDir(`games/{name}`) then
			table.insert(folders, `games/{name}`)
		end
	end
	table.sort(folders)
	table.insert(folders, tools.TEMPLATE)
	return folders
end

-- Roblox API type definitions for luau-lsp. Downloaded once, then cached (gitignored).
function tools.ensureDefinitions()
	if fs.isFile(DEFINITIONS) then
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
	fs.writeFile(DEFINITIONS, response.body)
end

-- Type-checks `path` (relative to the game's folder) with luau-lsp. Rebuilds the
-- game's sourcemap first, so luau-lsp knows where each file lives in the DataModel.
-- Generated files stay out of games/: one left there would keep a game's folder alive
-- after switching to a branch without that game.
function tools.analyze(folder: string, path: string): process.ExecResult
	local root = string.gsub(process.cwd, "[/\\]$", "")
	local sourcemap = `{root}/.cache/{string.gsub(folder, "/", "-")}.sourcemap.json`
	local built = process.exec("rojo", { "sourcemap", folder, "--output", sourcemap })
	if not built.ok then
		return built
	end
	return process.exec("luau-lsp", {
		"analyze",
		"--platform=roblox",
		`--sourcemap={sourcemap}`,
		`--definitions=@roblox={root}/{DEFINITIONS}`,
		`--base-luaurc={root}/.luaurc`,
		path,
	}, { cwd = `{root}/{folder}` })
end

-- luau-lsp's diagnostics without its startup chatter.
function tools.diagnostics(result: process.ExecResult): string
	local lines: { string } = {}
	for line in string.gmatch(result.stdout .. result.stderr, "[^\n]+") do
		if not string.match(line, "^%[INFO%]") and not string.match(line, "^%[WARN%] client does not allow") then
			table.insert(lines, line)
		end
	end
	return table.concat(lines, "\n")
end

return tools
