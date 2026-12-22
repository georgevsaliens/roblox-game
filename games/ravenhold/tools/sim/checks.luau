--!strict
-- Sanity checks of the simulator itself, on any build:
--   lune run games/ravenhold/tools/sim/checks.luau <gameFolder> [runs]
-- Tougher invaders and no defences must lower the wave reached, skill must raise
-- it, each by more than chance; and the same seed must give the same sieges.
-- Exits with 1 if any of it fails.

local process = require("@lune/process")
local serde = require("@lune/serde")

local Build = require("./Build")
local Crew = require("./Crew")

local folder = process.args[1]
local runs = tonumber(process.args[2]) or 200
local health = Build.load(folder).config.Balance.ENEMY_HEALTH_PER_WAVE

local average = { kind = "average", knights = 1 }
local groups: { Crew.Group } = {
	{ key = "average", runs = runs, options = average },
	{ key = "again", runs = runs, options = average },
	{ key = "newcomer", runs = runs, options = { kind = "newcomer", knights = 1 } },
	{ key = "expert", runs = runs, options = { kind = "expert", knights = 1 } },
	{ key = "tougher", runs = runs, options = average, settings = { ["Balance.ENEMY_HEALTH_PER_WAVE"] = health * 2 } },
	{ key = "undefended", runs = runs, options = { kind = "average", knights = 1, noDefences = true } },
}
local rows = Crew.play(folder, {}, 7, groups)

-- Mean wave reached and the variance of that mean.
local function reached(key: string): (number, number)
	local sum, squares = 0, 0
	for _, row in rows[key] do
		sum += row.reached
		squares += row.reached ^ 2
	end
	local mean = sum / runs
	return mean, (squares / runs - mean ^ 2) / runs
end

local failed = false
local function expect(ok: boolean, text: string)
	print(`{if ok then "ok  " else "FAIL"} {text}`)
	failed = failed or not ok
end

local function lower(less: string, more: string)
	local a, va = reached(less)
	local b, vb = reached(more)
	expect(b - a > 3 * math.sqrt(va + vb), string.format("%s %.2f < %s %.2f waves", less, a, more, b))
end

lower("tougher", "average")
lower("undefended", "average")
lower("newcomer", "average")
lower("average", "expert")
expect(serde.encode("json", rows.average) == serde.encode("json", rows.again), "same seed, same sieges")
local stalled = 0
for _, list in rows do
	for _, row in list do
		stalled += if row.stalled then 1 else 0
	end
end
expect(stalled == 0, `{stalled} sieges stalled`)
process.exit(if failed then 1 else 0)
