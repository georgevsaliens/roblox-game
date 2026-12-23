--!strict
-- Holds a new build against the baseline and the targets of
-- docs/measurements/README.md (groups C, D and E3), which were set beforehand:
--   lune run games/ravenhold/tools/sim/compare.luau <baseline.json> <new.json>

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local old = serde.decode("json", fs.readFile(process.args[1]))
local new = serde.decode("json", fs.readFile(process.args[2]))

local function estimate(e: any, unit: string): string
	if e == nil then
		return "none"
	end
	local scale = if unit == "%" then 100 else 1
	local digits = if unit == "%" then "%.1f%% (%.1f to %.1f)" else "%.2f (%.2f to %.2f)"
	return string.format(digits, e.value * scale, e.low * scale, e.high * scale)
end

print(`Baseline {old.folder}: {old.runs} runs of each kind, seed {old.seed}`)
print(`New      {new.folder}: {new.runs} runs of each kind, seed {new.seed}`)
for name, value in new.settings do
	print(`         with {name} = {value}`)
end
print('Solo knights. In brackets: 95% interval. "close": the interval crosses the target.\n')
print(string.format("%-3s %-41s %-24s %-24s %-26s %s", "", "", "Baseline", "New", "Target", ""))

-- `low` and `high` bound the new value (high alone, low alone or both).
local function row(
	id: string,
	what: string,
	before: any,
	after: any,
	unit: string,
	target: string,
	low: number?,
	high: number?
)
	local verdict = "MISS"
	if after then
		local function inside(value: number): boolean
			return (low == nil or value >= low) and (high == nil or value <= high)
		end
		verdict = if inside(after.value) then "pass" else "MISS"
		if inside(after.low) ~= inside(after.value) or inside(after.high) ~= inside(after.value) then
			verdict ..= ", close"
		end
	end
	local columns = "%-3s %-41s %-24s %-24s %-26s %s"
	print(string.format(columns, id, what, estimate(before, unit), estimate(after, unit), target, verdict))
end

local was, is = old.players["1"], new.players["1"]
local decisions = was.average.decisions.value
row(
	"C1",
	"Decisions a run, average player *",
	was.average.decisions,
	is.average.decisions,
	"",
	string.format(">= %.1f (1.5 x) must", 1.5 * decisions),
	1.5 * decisions
)
row("C2", "Difference between two runs' line-ups", old.variety.lineUps, new.variety.lineUps, "", ">= 0.15 must", 0.15)
row(
	"C3",
	"Evenness of boon builds",
	old.builds and old.builds.picks,
	new.builds and new.builds.picks,
	"%",
	">= 80%",
	0.8
)
row(
	"C4",
	"Best boon over the average boon",
	old.boons and old.boons.bestOverAverage,
	new.boons and new.boons.bestOverAverage,
	"%",
	"<= +20%",
	nil,
	0.2
)
row(
	"D1",
	"Newcomers lost in waves 1 or 2",
	was.newcomer.earlyLosses,
	is.newcomer.earlyLosses,
	"%",
	"<= 5% must",
	nil,
	0.05
)
row("D2", "Median wave a newcomer reaches", was.newcomer.medianReached, is.newcomer.medianReached, "", "4 to 9", 4, 9)
row("D3", "Experts who win", was.expert.wins, is.expert.wins, "%", "25% to 70%", 0.25, 0.7)
local worst = math.min(0.35, was.average.worstShare.value)
row(
	"D4",
	"Worst wave's share of average players",
	was.average.worstShare,
	is.average.worstShare,
	"%",
	string.format("<= %.1f%% must", worst * 100),
	nil,
	worst
)
row(
	"D5",
	"Waves reached, experts / newcomers",
	old.gap.ratio,
	new.gap.ratio,
	"",
	string.format("> %.2f must", old.gap.ratio.value),
	old.gap.ratio.value
)
row(
	"E3",
	"Runs to unlock everything (every boon) **",
	old.unlocks and old.unlocks.everyBoon,
	new.unlocks and new.unlocks.everyBoon,
	"",
	"25 to 100",
	25,
	100
)

print("\n*  The same with a visit to the shop counted once, and by the clock:")
row(
	"",
	"   one per shop visit",
	was.average.visits,
	is.average.visits,
	"",
	"(1.5 x, for reference)",
	1.5 * was.average.visits.value
)
row(
	"",
	"   per 10 minutes",
	was.average.decisionsPer10Minutes,
	is.average.decisionsPer10Minutes,
	"",
	"(1.5 x, for reference)",
	1.5 * was.average.decisionsPer10Minutes.value
)
if new.unlocks then
	print(`** The last title (rank {new.unlocks.lastRank}) takes {estimate(new.unlocks.everyRank, "")} runs.`)
end
