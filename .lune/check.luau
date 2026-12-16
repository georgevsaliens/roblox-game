--!strict
-- The one gate. Run it before every commit: `lune run check`.
-- It checks every game and the template. CI runs exactly this, so a pass here
-- means a pass there.

local process = require("@lune/process")
local stdio = require("@lune/stdio")
local tools = require("./lib/tools")

tools.ensureDefinitions()

local folders = tools.gameFolders()
local failed: { string } = {}

local function step(name: string, run: () -> boolean)
	print(stdio.style("bold") .. `== {name}` .. stdio.style("reset"))
	if not run() then
		table.insert(failed, name)
	end
end

local function forward(program: string, args: { string }): boolean
	return process.exec(program, args, { stdio = "forward" }).ok
end

step("format (stylua)", function()
	return forward("stylua", { "--check", "games", tools.TEMPLATE, ".lune" })
end)

step("lint (selene)", function()
	local sources: { string } = {}
	for _, folder in folders do
		table.insert(sources, `{folder}/src`)
	end
	return forward("selene", sources)
end)

for _, folder in folders do
	step(`types (luau-lsp) {folder}`, function()
		local result = tools.analyze(folder, "src")
		if not result.ok then
			print(tools.diagnostics(result))
		end
		return result.ok
	end)
end

step("tests (lune)", function()
	return forward("lune", { "run", "test" })
end)

if #failed > 0 then
	print(stdio.color("red") .. `FAILED: {table.concat(failed, ", ")}` .. stdio.color("reset"))
	if table.find(failed, "format (stylua)") then
		print("Fix formatting with: lune run format")
	end
	process.exit(1)
end
print(stdio.color("green") .. "All checks passed." .. stdio.color("reset"))
