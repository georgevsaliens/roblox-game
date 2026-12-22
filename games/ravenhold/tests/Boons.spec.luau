--!strict
local Boons = require("../src/shared/logic/Boons")
local Catalogue = require("../src/shared/config/Boons")
local Stats = require("../src/shared/logic/Stats")

-- A repeatable stream of numbers from 0 to 1.
local function seeded(seed: number): () -> number
	local state = seed
	return function()
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

local function full(): { [string]: number }
	local held: { [string]: number } = {}
	for _, boon in Catalogue do
		held[boon.id] = boon.max
	end
	return held
end

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Kinds of boon still open to a knight.
local function openKinds(held: { [string]: number }, rank: number): number
	local kinds: { [string]: boolean } = {}
	local count = 0
	for _, boon in Catalogue do
		local kind = Boons.kind(boon)
		if rank >= boon.rank and (held[boon.id] or 0) < boon.max and not kinds[kind] then
			kinds[kind] = true
			count += 1
		end
	end
	return count
end

return {
	["every boon in the catalogue is well formed"] = function()
		local neutral = Stats.neutral() :: any
		local seen: { [string]: boolean } = {}
		for _, boon in Catalogue do
			assert(not seen[boon.id], `{boon.id} is listed twice`)
			seen[boon.id] = true
			assert(string.match(boon.id, "^[%w_]+$"), `{boon.id} would not survive encoding`)
			assert(boon.max >= 1 and boon.rank >= 1, boon.id)
			assert(next(boon.effects) ~= nil, `{boon.id} does nothing`)
			for effect in boon.effects do
				assert(neutral[effect] ~= nil, `{boon.id} has an effect Stats does not know: {effect}`)
			end
		end
	end,

	["every stat belongs to a kind"] = function()
		for effect in Stats.neutral() :: any do
			Boons.kind({
				id = "x",
				name = "x",
				blurb = "",
				rarity = "common",
				max = 1,
				rank = 1,
				effects = { [effect] = 1 },
			}) -- an effect without a kind is an error
		end
	end,

	["a boon's kind comes from what it helps with"] = function()
		local function kind(id: string): string
			return Boons.kind(assert(Boons.byId(id), id))
		end
		assert(kind("keen_edge") == "fighting")
		assert(kind("glass_blade") == "fighting") -- its armour penalty is no help
		assert(kind("blood_oath") == "living")
		assert(kind("bannerman") == "castle")
		assert(kind("kings_ransom") == "castle")
	end,

	["whole drafts keep the rules: three, different, open, below max, two kinds"] = function()
		for seed = 1, 300 do
			local random = seeded(seed)
			local rank = 1 + seed % 10
			local held: { [string]: number } = {}
			for _ = 1, 20 do
				local ids = Boons.offer(held, rank, random)
				assert(#ids == 3, `offered {#ids}`)
				local seen: { [string]: boolean } = {}
				local kinds: { [string]: boolean } = {}
				local kindCount = 0
				for _, id in ids do
					local boon = assert(Boons.byId(id), id)
					assert(not seen[id], `{id} twice in one offer`)
					seen[id] = true
					assert(boon.rank <= rank, `{id} above rank {rank}`)
					assert((held[id] or 0) < boon.max, `{id} is already full`)
					if not kinds[Boons.kind(boon)] then
						kinds[Boons.kind(boon)] = true
						kindCount += 1
					end
				end
				assert(kindCount >= math.min(2, openKinds(held, rank)), table.concat(ids, " "))
				local pick = ids[math.min(3, 1 + math.floor(random() * 3))]
				held[pick] = (held[pick] or 0) + 1
			end
		end
	end,

	["offers what is left when little is"] = function()
		local held = full()
		assert(#Boons.offer(held, 40, seeded(1)) == 0)
		held.keen_edge = 4
		held.swift_hands = 0
		local ids = Boons.offer(held, 40, seeded(1))
		assert(#ids == 2 and ids[1] ~= ids[2], table.concat(ids, " "))
	end,

	["a roll of exactly 0 or 1 still draws three"] = function()
		assert(#Boons.offer({}, 40, function()
			return 0
		end) == 3)
		assert(#Boons.offer({}, 40, function()
			return 1
		end) == 3)
	end,

	["commoner boons come up more often"] = function()
		local random = seeded(7)
		local counts: { [string]: number } = {}
		for _ = 1, 6000 do
			for _, id in Boons.offer({}, 40, random) do
				counts[id] = (counts[id] or 0) + 1
			end
		end
		-- The same kind, so only the rarity differs.
		assert(counts.keen_edge > counts.hawk_eye and counts.hawk_eye > counts.glass_blade)
		for _, boon in Catalogue do
			assert((counts[boon.id] or 0) > 0, `{boon.id} never comes up`)
		end
	end,

	["no boons change nothing"] = function()
		local stats = Boons.stats({}) :: any
		for field, value in Stats.neutral() :: any do
			assert(stats[field] == value, field)
		end
	end,

	["stacks add up"] = function()
		local stats = Boons.stats({ keen_edge = 2, kings_ransom = 1, stout_heart = 3, blood_oath = 1 })
		assert(near(stats.damage, 1.45), `{stats.damage}`)
		assert(near(stats.goldGain, 1.4), `{stats.goldGain}`)
		assert(stats.maxHealth == 120, `{stats.maxHealth}`)
		assert(near(stats.lifesteal, 0.06), `{stats.lifesteal}`)
		assert(near(Boons.stats({ glass_blade = 1 }).armor, -0.25))
	end,

	["even every boon at once stays below absurd"] = function()
		local stats = Boons.stats(full())
		assert(stats.damage <= 2.5, `{stats.damage}`)
		assert(stats.attackSpeed <= 1.5, `{stats.attackSpeed}`)
		assert(stats.moveSpeed <= 1.25, `{stats.moveSpeed}`)
		assert(stats.critChance <= 0.4, `{stats.critChance}`)
		assert(stats.armor <= 0.3, `{stats.armor}`)
		assert(stats.lifesteal <= 0.12, `{stats.lifesteal}`)
		-- The caps hold whatever is added to the catalogue.
		local silly = Boons.stats({ swift_hands = 50, hawk_eye = 50, thorned_mail = 50 })
		assert(silly.attackSpeed == 1.5 and silly.critChance == 0.4 and silly.armor == 0.3)
	end,

	["encodes and decodes what a knight holds"] = function()
		assert(Boons.encode({}) == "")
		assert(next(Boons.decode("")) == nil)
		local text = Boons.encode({ hawk_eye = 2, keen_edge = 1, plunder = 0 })
		assert(text == "keen_edge:1,hawk_eye:2", text)
		local held = Boons.decode(text)
		assert(held.keen_edge == 1 and held.hawk_eye == 2 and held.plunder == nil)
		local odd = Boons.decode("keen_edge,nonsense:3,hawk_eye:0,plunder:x,riposte:1")
		assert(odd.riposte == 1 and odd.keen_edge == nil and odd.nonsense == nil and odd.hawk_eye == nil)
	end,
}
