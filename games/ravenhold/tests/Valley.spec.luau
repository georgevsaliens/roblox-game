--!strict
local Plan = require("../src/shared/logic/WorldPlan")
local Valley = require("../src/shared/logic/Valley")
local Layout = require("../src/shared/config/MapLayout")
return {
	["the abbey approach rises continuously from the fork, clear of trees"] = function()
		local last = 0
		for z = -207, -310, -1 do
			local x = Valley.trailX(z)
			local h = Valley.height(x, z, Plan.openDistance(x, z), 0)
			assert(h >= last and h - last < 0.65, `steep grade at {z}`)
			assert(Valley.reserved(x, z) and Valley.onPath(x, z))
			last = h
		end
		assert(last == Valley.ABBEY_Y)
	end,
	["the nave and mill have level foundations off all invasion routes"] = function()
		for _, site in { { 0, Valley.ABBEY_Z, 30, Valley.ABBEY_Y }, { 174, -109, 15, 0 } } do
			for x = site[1] - site[3], site[1] + site[3], 2 do
				for z = site[2] - site[3], site[2] + site[3], 2 do
					local open = Plan.openDistance(x, z)
					assert(Plan.distanceToRoads(x, z) > Plan.ROAD_HALF_WIDTH)
					assert(Valley.reserved(x, z))
					assert(Valley.height(x, z, open, if open > 0 then 8 else 0) == site[4], `{x}, {z}`)
				end
			end
		end
		assert(Valley.MILL_X > Layout.FIELD.maxX)
	end,
	["sculpting never lifts a siege route or its clear margin"] = function()
		for _, routes in { Layout.ROUTES, Layout.LADDER_ROUTES } do
			for _, route in routes do
				for _, p in route do
					assert(Valley.height(p.x, p.z, Plan.openDistance(p.x, p.z), 0) == 0)
				end
			end
		end
	end,
}
