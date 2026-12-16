--!strict
-- Runs every game's tests/*.spec.luau in Lune: `lune run test`.
-- A spec file returns { [test name]: () -> () }. A test fails by erroring (assert).
-- Only pure modules (src/shared/logic) can be tested here: Lune has no `game`.

local fs = require("@lune/fs")
local process = require("@lune/process")
local stdio = require("@lune/stdio")
local tools = require("./lib/tools")

local passed, failed = 0, 0

local function runSpec(folder: string, name: string)
	local spec = (require :: any)(`../{folder}/tests/{name}`) :: { [string]: () -> () }
	local testNames = {}
	for testName in spec do
		table.insert(testNames, testName)
	end
	table.sort(testNames)
	for _, testName in testNames do
		local ok, err = pcall(spec[testName])
		if ok then
			passed += 1
			print(`  pass  {folder} {name}: {testName}`)
		else
			failed += 1
			print(stdio.color("red") .. `  FAIL  {folder} {name}: {testName}\n        {err}` .. stdio.color("reset"))
		end
	end
end

for _, folder in tools.gameFolders() do
	-- A new game has no tests folder until it has its first pure rule.
	if fs.isDir(`{folder}/tests`) then
		local files = fs.readDir(`{folder}/tests`)
		table.sort(files)
		for _, file in files do
			local name = string.match(file, "^(.+%.spec)%.luau$")
			if name then
				runSpec(folder, name)
			end
		end
	end
end

print(`{passed} passed, {failed} failed`)
process.exit(if failed > 0 then 1 else 0)
