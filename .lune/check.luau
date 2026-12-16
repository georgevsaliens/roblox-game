--!strict
-- The one gate. Run it before every commit: `lune run check`.
-- CI runs exactly this, so a pass here means a pass there.

local process = require("@lune/process")
local stdio = require("@lune/stdio")
local tools = require("./lib/tools")

tools.ensureDefinitions()

type Step = { name: string, program: string, args: { string } }

local steps: { Step } = {
	{
		name = "sourcemap",
		program = "rojo",
		args = { "sourcemap", "default.project.json", "--output", "sourcemap.json" },
	},
	{ name = "format (stylua)", program = "stylua", args = { "--check", "src", "tests", ".lune" } },
	{ name = "lint (selene)", program = "selene", args = { "src" } },
	{ name = "types (luau-lsp)", program = "luau-lsp", args = tools.analyzeArgs({ "src" }) },
	{ name = "tests (lune)", program = "lune", args = { "run", "test" } },
}

local failed: { string } = {}
for _, step in steps do
	print(stdio.style("bold") .. `== {step.name}` .. stdio.style("reset"))
	local result = process.exec(step.program, step.args, { stdio = "forward" })
	if not result.ok then
		table.insert(failed, step.name)
	end
end

if #failed > 0 then
	print(stdio.color("red") .. `FAILED: {table.concat(failed, ", ")}` .. stdio.color("reset"))
	if table.find(failed, "format (stylua)") then
		print("Fix formatting with: lune run format")
	end
	process.exit(1)
end
print(stdio.color("green") .. "All checks passed." .. stdio.color("reset"))
