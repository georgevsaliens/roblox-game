--!strict
local Champions = require("../src/shared/logic/Champions")
local Config = require("../src/shared/config/Champions")

local function seeded(seed: number): () -> number
	local state = seed * 7919 % 2147483647 + 1
	return function()
		state = state * 48271 % 2147483647
		return state / 2147483647
	end
end

return {
	["trait finds every trait and nothing else"] = function()
		for _, trait in Config.TRAITS do
			assert(Champions.trait(trait.id) == trait)
		end
		assert(Champions.trait("nonsense") == nil)
	end,

	["no champion before wave 3, and traits keep to their waves"] = function()
		local random = seeded(1)
		for wave = 1, 20 do
			for _ = 1, 100 do
				local champion = Champions.pick(wave, random)
				if champion then
					assert(wave >= 3)
					local trait = Champions.trait(champion.trait)
					assert(trait and trait.firstWave <= wave, `{champion.trait} on wave {wave}`)
					assert(table.find(Config.NAMES, champion.name))
				end
			end
		end
	end,

	["a second champion shares neither trait nor name"] = function()
		local random = seeded(2)
		for _ = 1, 200 do
			local first = Champions.draw(4, random)
			local second = Champions.draw(4, random, first)
			assert(first and second)
			assert(first.trait ~= second.trait and first.name ~= second.name)
		end
	end,

	["the ends of the random range are safe"] = function()
		for _, roll in { 0, 0.79, 0.9999999, 1 } do
			assert(Champions.draw(20, function()
				return roll
			end))
		end
	end,
}
