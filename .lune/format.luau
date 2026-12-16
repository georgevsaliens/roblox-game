--!strict
-- Formats all Luau in the repo: `lune run format`.

local process = require("@lune/process")

local result = process.exec("stylua", { "src", "tests", ".lune" }, { stdio = "forward" })
process.exit(result.code)
