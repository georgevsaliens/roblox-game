--!strict
local CoinMotion = require("../src/shared/logic/CoinMotion")

local tests = {}

tests["after one second the coin has turned SPIN_SPEED radians"] = function()
	local angle = CoinMotion.angleAt(1)
	assert(math.abs(angle - CoinMotion.SPIN_SPEED) < 1e-9, `angle was {angle}`)
end

tests["the spin angle stays between 0 and 2π however long the game runs"] = function()
	for _, t in { 0, 0.5, 7, 1234.5, 1e6 } do
		local angle = CoinMotion.angleAt(t)
		assert(angle >= 0 and angle < 2 * math.pi, `angle {angle} out of range at t={t}`)
	end
end

tests["the bob starts at rest and peaks at BOB_HEIGHT a quarter period later"] = function()
	assert(math.abs(CoinMotion.bobAt(0)) < 1e-9)
	local peak = CoinMotion.bobAt(CoinMotion.BOB_PERIOD / 4)
	assert(math.abs(peak - CoinMotion.BOB_HEIGHT) < 1e-9, `peak was {peak}`)
end

tests["the bob never goes further than BOB_HEIGHT from rest"] = function()
	for i = 0, 100 do
		local offset = CoinMotion.bobAt(i * 0.037)
		assert(math.abs(offset) <= CoinMotion.BOB_HEIGHT + 1e-9, `offset {offset} too large`)
	end
end

return tests
