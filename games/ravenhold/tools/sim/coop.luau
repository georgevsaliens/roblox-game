--!strict
-- How groups of knights fare, one row for each setting.
--   lune run games/ravenhold/tools/sim/coop.luau <gameFolder> <runs> <seed> <setting,setting...> ...
local fs = require("@lune/fs")
local process = require("@lune/process")
local Build = require("./Build")
local Crew = require("./Crew")

local COPIES = Build.absolute(`{Build.HERE}/../../../../.cache/sim`) -- not in git
local args = process.args
print("wins of newcomers / average / experts, and the newcomers' mean wave, for 2, 4 and 8 knights")
for i = 4, #args do
	local settings: { [string]: number } = {}
	for _, part in string.split(args[i], ",") do
		local name, value = string.match(part, "^([%w_%.]+)=(%-?[%d%.]+)$")
		if name and value then
			settings[name] = assert(tonumber(value))
		end
	end
	local copy = `{COPIES}/coop-{args[3]}-{i}-{math.floor(os.clock() * 1e6)}`
	local place, rest = Build.patched(args[1], settings, copy)
	local build = Build.load(place, rest)
	local groups: { Crew.Group } = {}
	for _, knights in { 2, 4, 8 } do
		for _, kind in { "newcomer", "average", "expert" } do
			table.insert(groups, {
				key = `{knights}{kind}`,
				runs = assert(tonumber(args[2])),
				options = { kind = kind, knights = knights },
			})
		end
	end
	local rows = Crew.play(place, rest, assert(tonumber(args[3])), groups)
	local maxWave = build.config.Balance.MAX_WAVE
	local cells: { string } = {}
	for _, knights in { 2, 4, 8 } do
		local newcomerMean = 0
		for _, kind in { "newcomer", "average", "expert" } do
			local won, sum = 0, 0
			for _, row: any in rows[`{knights}{kind}`] do
				won += if row.won then 1 else 0
				sum += row.reached or maxWave
			end
			local n = #rows[`{knights}{kind}`]
			if kind == "newcomer" then
				newcomerMean = sum / n
			end
			table.insert(cells, string.format("%4.0f", 100 * won / n))
		end
		table.insert(cells, string.format("(%4.1f)  ", newcomerMean))
	end
	print(table.concat(cells) .. "  " .. args[i])
	if place == copy then
		fs.removeDir(copy)
	end
end
