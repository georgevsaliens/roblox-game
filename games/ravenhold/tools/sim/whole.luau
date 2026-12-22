--!strict
-- The playtest bot in whole sieges, simulated, to hold against its long runs in Studio:
--   lune run games/ravenhold/tools/sim/whole.luau <gameFolder> [runs]

local process = require("@lune/process")

local Build = require("./Build")
local Siege = require("./Siege")

local build = Build.load(process.args[1])
local runs = tonumber(process.args[2]) or 40

for _, skill in { 0.15, 0.5, 0.95 } do
	local reached: { number } = {}
	local wins, seconds, taken, deaths = 0, 0, 0, 0
	for seed = 1, runs do
		local run = Siege.run(build, { kind = "average", bot = skill, seed = seed, knights = 1 })
		table.insert(reached, run.reached)
		wins += if run.won then 1 else 0
		seconds += run.seconds
		taken += run.log.damageTaken or 0
		deaths += run.log.deaths or 0
	end
	table.sort(reached)
	print(
		`skill {skill}: wins {wins} of {runs}; wave reached, lowest {reached[1]}, quarter {reached[runs // 4]}, median {reached[runs // 2]}; `
			.. `mean {math.floor(seconds / runs)} s, damage taken {math.floor(taken / runs)}, deaths {string.format(
				"%.1f",
				deaths / runs
			)}`
	)
end
