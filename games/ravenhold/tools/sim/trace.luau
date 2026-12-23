--!strict
-- Plays one siege and prints what happened, to see that it makes sense:
--   lune run games/ravenhold/tools/sim/trace.luau <gameFolder> <kind> <seed> [knights]
-- `bot` as the kind is the playtest bot at skill 0.5.

local process = require("@lune/process")

local Build = require("./Build")
local Siege = require("./Siege")

local folder, kind, seed, knights = process.args[1], process.args[2], process.args[3], process.args[4]
local build = Build.load(folder)
local began = os.clock()
local run = Siege.run(build, {
	kind = if kind == "bot" then "average" else kind,
	bot = if kind == "bot" then 0.5 else nil,
	stopAt = if kind == "bot" then 600 else nil,
	seed = tonumber(seed) or 1,
	knights = tonumber(knights) or 1,
	trace = true,
})
for _, line in run.trace do
	print(line)
end
print(
	`reached {run.reached} won {run.won} in {math.floor(run.seconds)} s ({string.format("%.2f", os.clock() - began)} s to simulate)`
)
local names: { string } = {}
for name in run.log do
	table.insert(names, name)
end
table.sort(names)
for _, name in names do
	print(`  {name} {math.floor(run.log[name])}`)
end
print(`  boons: {table.concat(run.boons, ", ")}`)
