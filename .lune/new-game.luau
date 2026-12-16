--!strict
-- Creates a blank game from template/: `lune run new-game <name> <placeId>`.
-- Publish a Baseplate from Studio first: its place ID is what stops Rojo from
-- syncing this game into another game's place.

local fs = require("@lune/fs")
local process = require("@lune/process")
local tools = require("./lib/tools")

local name, placeId = process.args[1], process.args[2]
if not name or not placeId or not string.match(name, "^%l[%l%d%-]*$") or not string.match(placeId, "^[1-9]%d*$") then
	print("Usage: lune run new-game <name> <placeId>")
	print("  <name>     lowercase words joined by hyphens, e.g. coin-rush")
	print("  <placeId>  the number in the published place's URL")
	process.exit(1)
end

local folder = `games/{name}`
if fs.isDir(folder) then
	print(`{folder} already exists.`)
	process.exit(1)
end

-- Copy only what Git tracks, so generated files (sourcemap.json) stay behind.
local tracked = process.exec("git", { "ls-files", tools.TEMPLATE })
assert(tracked.ok, tracked.stderr)
for path in string.gmatch(tracked.stdout, "[^\n]+") do
	local target = folder .. string.sub(path, #tools.TEMPLATE + 1)
	fs.writeDir(string.match(target, "^(.+)/") :: string)
	local contents = string.gsub(fs.readFile(path), "GAME_NAME", name)
	contents = string.gsub(contents, `"servePlaceIds": %[%]`, `"servePlaceIds": [{placeId}]`)
	fs.writeFile(target, contents)
end

print(`Created {folder}, synced only into place {placeId}.`)
print(`Next: write what the game is in {folder}/docs/game.md, then run: rojo serve {folder}`)
