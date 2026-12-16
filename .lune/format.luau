--!strict
-- Formats all Luau in the repo: `lune run format`.

local process = require("@lune/process")
local tools = require("./lib/tools")

local result = process.exec("stylua", { "games", tools.TEMPLATE, ".lune" }, { stdio = "forward" })
process.exit(result.code)
