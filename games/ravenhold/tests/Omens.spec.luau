--!strict
local Config = require("../src/shared/config/Omens")
local Omens = require("../src/shared/logic/Omens")

local function seeded(seed: number): () -> number
	local state = seed * 7919 % 2147483647 + 1
	return function()
		state = state * 48271 % 2147483647
		return state / 2147483647
	end
end

return {
	["byId finds every omen and nothing else"] = function()
		for _, omen in Config do
			assert(Omens.byId(omen.id) == omen)
		end
		assert(Omens.byId("nonsense") == nil)
	end,

	["omens keep to their waves and never come twice running"] = function()
		for seed = 1, 300 do
			local schedule = Omens.schedule(20, seeded(seed))
			assert(schedule[1] == nil and schedule[10] == nil and schedule[20] == nil)
			local last: string? = nil
			for wave = 1, 20 do
				local id = schedule[wave]
				if id then
					local omen = Omens.byId(id)
					assert(omen and omen.firstWave <= wave, `{id} on wave {wave}`)
					assert(id ~= last, `{id} twice running`)
					last = id
				end
			end
		end
	end,

	["about half the waves have one, and every omen is drawn"] = function()
		local n = 0
		local seen: { [string]: boolean } = {}
		for seed = 1, 300 do
			for _, id in Omens.schedule(20, seeded(seed)) do
				n += 1
				seen[id] = true
			end
		end
		local each = n / 300
		assert(each > 7.5 and each < 11.5, `{each} omens a siege`)
		for _, omen in Config do
			assert(seen[omen.id], `{omen.id} never came`)
		end
	end,

	["the same seed gives the same siege, another seed another"] = function()
		local function text(seed: number): string
			local schedule = Omens.schedule(20, seeded(seed))
			local parts = {}
			for wave = 1, 20 do
				table.insert(parts, schedule[wave] or "-")
			end
			return table.concat(parts, " ")
		end
		assert(text(3) == text(3))
		assert(text(3) ~= text(4))
	end,
}
