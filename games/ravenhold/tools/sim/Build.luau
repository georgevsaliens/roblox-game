--!strict
-- Loads one build of Ravenhold for the simulator: its config and pure rules as
-- they are, and the numbers that sit at the top of its services, read from their
-- source (services need Roblox and cannot be required here). A feature exists
-- when its module does, so the same simulator runs on any commit.

local fs = require("@lune/fs")
local process = require("@lune/process")

export type Build = {
	folder: string,
	config: { [string]: any },
	logic: { [string]: any },
	enemies: { [string]: any },
	weapons: { [string]: any },
	constants: { [string]: number },
	features: { [string]: boolean },
	missing: { string }, -- constants not found in the source: the default was used
}

local Build = {}

-- Numbers from the services, with the baseline's value as the fallback.
-- `since` marks one the baseline does not have, so its absence is no surprise.
type Constant = { service: string, name: string, default: number, since: boolean? }
local CONSTANTS: { Constant } = {
	{ service = "EnemyService", name = "MELEE_WINDUP", default = 0.25 },
	{ service = "EnemyService", name = "DOUBLE_TIME", default = 1.5 },
	{ service = "EnemyService", name = "DOUBLE_TIME_UNTIL_Z", default = -190 },
	{ service = "EnemyService", name = "LEASH", default = 1.8 },
	{ service = "EnemyService", name = "CLIMB_SECONDS", default = 3.5 },
	{ service = "EnemyService", name = "ARROW_SPEED", default = 110 },
	{ service = "EnemyService", name = "REACH_SLACK", default = 2, since = true },
	{ service = "EnemyService", name = "MAX_STRIKERS", default = 3, since = true },
	{ service = "EnemyService", name = "STRIKER_REST", default = 0.35, since = true },
	{ service = "EnemyService", name = "MARCH_SPEED_MIN", default = 16, since = true },
	{ service = "EnemyService", name = "MARCH_SPEED_MAX", default = 30, since = true },
	{ service = "EnemyService", name = "STRAGGLERS", default = 2, since = true },
	{ service = "EnemyService", name = "HURRY", default = 1.5, since = true },
	{ service = "EnemyService", name = "RAM_LINGER", default = 15, since = true },
	{ service = "EnemyService", name = "FLEE_SPEED", default = 17, since = true },
	{ service = "GameService", name = "PRINCESS_HEAL_BETWEEN_WAVES", default = 0.3 },
	{ service = "GameService", name = "GATE_MEND_BETWEEN_WAVES", default = 0.3 },
	{ service = "GameService", name = "CLEARED_PAUSE", default = 4 },
	{ service = "PlayerDataService", name = "SHARED_XP", default = 0.25 },
	{ service = "TroopService", name = "GUARD_RADIUS", default = 30 },
	{ service = "DefenseService", name = "BALLISTA_SPLASH", default = 6 },
}

-- An absolute path without "." or "..".
function Build.absolute(path: string): string
	if string.sub(path, 1, 1) ~= "/" then
		path = `{process.cwd}/{path}`
	end
	local parts: { string } = {}
	for part in string.gmatch(path, "[^/]+") do
		if part == ".." then
			table.remove(parts)
		elseif part ~= "." then
			table.insert(parts, part)
		end
	end
	return "/" .. table.concat(parts, "/")
end

-- This folder. Lune names a chunk by its path.
Build.HERE = (string.gsub(Build.absolute(debug.info(1, "s")), "/[^/]*$", ""))

-- Requires a module by absolute path (`require` itself takes relative ones only).
local function load(path: string): any
	local up = string.gsub(string.sub(Build.HERE, 2), "[^/]+", "..")
	return (require :: any)(`{up}{path}`)
end

-- The numbers a source file declares at its top level: "local A = 1.5",
-- "local A: number = 1.5" and "local A, B = 1, 2".
local function numbers(source: string): { [string]: number }
	local found: { [string]: number } = {}
	for names, values in string.gmatch(`\n{source}`, "\nlocal ([%w_,: ]+) = ([%-%d%., ]+)") do
		local list = string.split(values, ",")
		for i, name in string.split(names, ",") do
			local bare = string.match(name, "[%w_]+")
			local value = tonumber(string.match(list[i] or "", "%-?%d[%d%.]*"))
			if bare and value then
				found[bare] = value
			end
		end
	end
	return found
end

local function byId(list: any): { [string]: any }
	local map: { [string]: any } = {}
	for _, item in list do
		map[item.id] = item
	end
	return map
end

-- Sets one number of a loaded build: "Balance.ENEMY_HEALTH_PER_WAVE" or
-- "Enemies.raider.health" in a config, or "EnemyService.DOUBLE_TIME".
local function override(build: Build, name: string, value: number)
	local parts = string.split(name, ".")
	local node = build.config[parts[1]]
	if node == nil then
		assert(build.constants[name] ~= nil, `cannot sweep {name}: no such config or service number`)
		build.constants[name] = value
		return
	end
	for i = 2, #parts - 1 do
		local key = parts[i]
		local child = node[key] or node[tonumber(key) or key]
		if child == nil then
			for _, item in node do
				if type(item) == "table" and item.id == key then
					child = item
				end
			end
		end
		assert(child, `cannot sweep {name}: no {key}`)
		node = child
	end
	local last: any = parts[#parts]
	if node[last] == nil then
		last = tonumber(last) or last
	end
	assert(type(node[last]) == "number", `cannot sweep {name}: not a number in this build`)
	node[last] = value
end

function Build.load(folder: string, overrides: { [string]: number }?): Build
	local root = Build.absolute(folder)
	local shared = `{root}/src/shared`
	assert(fs.isFile(`{shared}/config/Balance.luau`), `{root} is not a Ravenhold game folder`)
	local build: Build = {
		folder = root,
		config = {},
		logic = {},
		enemies = {},
		weapons = {},
		constants = {},
		features = {},
		missing = {},
	}
	for _, name in
		{
			"Balance",
			"Enemies",
			"Armor",
			"Weapons",
			"Troops",
			"Defenses",
			"MapLayout",
			"Combat",
			"Boons",
			"Omens",
			"Champions",
			"Renown",
			"Oaths",
		}
	do
		if fs.isFile(`{shared}/config/{name}.luau`) then
			build.config[name] = load(`{shared}/config/{name}`)
		end
	end
	local sources: { [string]: { [string]: number } } = {}
	for _, constant in CONSTANTS do
		local name = `{constant.service}.{constant.name}`
		local file = `{root}/src/server/services/{constant.service}.luau`
		if not sources[file] then
			sources[file] = if fs.isFile(file) then numbers(fs.readFile(file)) else {}
		end
		local value = sources[file][constant.name]
		if constant.name == "MELEE_WINDUP" and value == nil and build.config.Combat then
			value = build.config.Combat.WINDUP -- where newer builds keep it
		end
		if value == nil and not constant.since then
			table.insert(build.missing, name)
		end
		build.constants[name] = value or constant.default
	end
	-- Before the rules load, in case one copies a number when it is required.
	for name, value in overrides or {} do
		override(build, name, value)
	end
	for _, name in
		{
			"Waves",
			"Combat",
			"Progression",
			"Stats",
			"Boons",
			"Omens",
			"Champions",
			"Renown",
			"Oaths",
			"Combo",
		}
	do
		if fs.isFile(`{shared}/logic/{name}.luau`) then
			build.logic[name] = load(`{shared}/logic/{name}`)
		end
	end
	build.enemies = byId(build.config.Enemies)
	build.weapons = byId(build.config.Weapons)
	local function has(name: string): boolean
		return build.logic[name] ~= nil
	end
	build.features = {
		combat = has("Combo"), -- finishers, dodge, Valour and Fury, streaks
		boons = has("Boons") and build.config.Boons ~= nil,
		omens = has("Omens"),
		champions = has("Champions"),
		renown = has("Renown"),
		oaths = has("Oaths") and build.config.Oaths ~= nil,
	}
	return build
end

-- Sets numbers that are locals of a rules module, such as
-- "Waves.LATE_HEALTH_PER_WAVE", by writing a copy of the build's source to
-- `copy`. Returns the folder to load and the settings still to be given to it.
-- Any setting at all makes a copy: a module is loaded once in a process, so two
-- builds loaded from one folder would share their settings.
function Build.patched(folder: string, settings: { [string]: number }, copy: string): (string, { [string]: number })
	local root = Build.absolute(folder)
	local rest: { [string]: number } = {}
	local edits: { [string]: { [string]: number } } = {}
	for name, value in settings do
		local module, constant = string.match(name, "^(%w+)%.([A-Z_]+)$")
		local file = `src/shared/logic/{module}.luau`
		local config = `{root}/src/shared/config/{module}.luau`
		local inConfig = module
			and fs.isFile(config)
			and string.find(fs.readFile(config), `\n{module}%.{constant}[ :]`) ~= nil
		if
			module
			and not inConfig
			and fs.isFile(`{root}/{file}`)
			and numbers(fs.readFile(`{root}/{file}`))[constant]
		then
			edits[file] = edits[file] or {}
			edits[file][constant] = value
		else
			rest[name] = value
		end
	end
	if next(settings) == nil then
		return root, rest
	end
	for _, part in { "src/shared/config", "src/shared/logic", "src/server/services" } do
		fs.writeDir(`{copy}/{part}`)
		for _, name in fs.readDir(`{root}/{part}`) do
			if string.match(name, "%.luau$") then
				local source = fs.readFile(`{root}/{part}/{name}`)
				for constant, value in edits[`{part}/{name}`] or {} do
					local count
					source, count = string.gsub(source, `(\nlocal {constant}[%w: ]* = )%-?%d[%d%.]*`, `%1{value}`)
					assert(count == 1, `cannot set {constant} in {name}`)
				end
				fs.writeFile(`{copy}/{part}/{name}`, source)
			end
		end
	end
	return copy, rest
end

return Build
