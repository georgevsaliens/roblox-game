--!strict
-- Plays many sieges at once in several Lune processes. Every siege has its own
-- seed, so the results do not depend on how the work is shared out.

local process = require("@lune/process")
local serde = require("@lune/serde")
local task = require("@lune/task")

local Build = require("./Build")
local Measure = require("./Measure")
local Siege = require("./Siege")

local WORKERS = 8
local CHUNK = 20 -- sieges in one piece of work

-- `runs` sieges with the same options, seeded seed * 100000 + 1, 2, 3 ...
export type Group = {
	key: string,
	runs: number,
	options: { [string]: any }, -- Siege.Options without the seed
	folder: string?, -- another build than the crew's own, with its settings
	settings: { [string]: number }?,
}

local Crew = {}

-- The body of a worker process.
function Crew.work(text: string)
	local job = serde.decode("json", text)
	local build = Build.load(job.folder, job.settings)
	local rows: { Measure.Row } = {}
	for i = job.from, job.to do
		local options = table.clone(job.options)
		options.seed = job.seed * 100000 + i
		local run = Siege.run(build, options)
		table.insert(rows, {
			reached = run.reached,
			won = run.won,
			stalled = run.stalled,
			seconds = run.seconds,
			boons = run.boons,
			level = run.level,
			log = run.log,
		})
	end
	print(serde.encode("json", rows))
end

function Crew.play(
	folder: string,
	settings: { [string]: number },
	seed: number,
	groups: { Group }
): {
	[string]: { Measure.Row },
}
	local jobs: { any } = {}
	local pieces: { [string]: { { Measure.Row } } } = {}
	for _, group in groups do
		pieces[group.key] = {}
		for from = 1, group.runs, CHUNK do
			table.insert(jobs, {
				key = group.key,
				piece = (from - 1) // CHUNK + 1,
				folder = group.folder or folder,
				settings = group.settings or settings,
				seed = seed,
				from = from,
				to = math.min(group.runs, from + CHUNK - 1),
				options = group.options,
			})
		end
	end
	local nextJob, running = 1, WORKERS
	local failure: string? = nil
	for _ = 1, WORKERS do
		task.spawn(function()
			while nextJob <= #jobs and not failure do
				local job = jobs[nextJob]
				nextJob += 1
				local result =
					process.exec("lune", { "run", `{Build.HERE}/run.luau`, "work", serde.encode("json", job) })
				if result.ok then
					pieces[job.key][job.piece] = serde.decode("json", result.stdout)
				else
					failure = result.stderr
				end
			end
			running -= 1
		end)
	end
	while running > 0 do
		task.wait(0.05)
	end
	if failure then
		error(failure, 0)
	end
	local rows: { [string]: { Measure.Row } } = {}
	for key, list in pieces do
		rows[key] = {}
		for _, piece in list do
			table.move(piece, 1, #piece, #rows[key] + 1, rows[key])
		end
	end
	return rows
end

return Crew
