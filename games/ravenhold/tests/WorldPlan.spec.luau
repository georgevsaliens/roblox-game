--!strict
-- WorldPlan: the scenery never lands where gameplay needs the ground clear.

local MapLayout = require("../src/shared/config/MapLayout")
local WorldPlan = require("../src/shared/logic/WorldPlan")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local ROUTES = {
	MapLayout.ROUTES.west,
	MapLayout.ROUTES.east,
	MapLayout.LADDER_ROUTES.west,
	MapLayout.LADDER_ROUTES.east,
}

return {
	["distance to a segment measures to its nearest point, ends included"] = function()
		local a = { x = 0, y = 0, z = 0 }
		local b = { x = 10, y = 0, z = 0 }
		assert(near(WorldPlan.distanceToSegment(5, 3, a, b), 3))
		assert(near(WorldPlan.distanceToSegment(-4, 3, a, b), 5))
		assert(near(WorldPlan.distanceToSegment(13, 4, a, b), 5))
		assert(near(WorldPlan.distanceToSegment(3, 4, a, a), 5))
	end,

	["the field, roads, castle, river and camps are open ground"] = function()
		assert(WorldPlan.openDistance(0, -90) == 0) -- field
		assert(WorldPlan.openDistance(0, 0) == 0) -- courtyard
		assert(WorldPlan.openDistance(300, -144) == 0) -- river
		assert(WorldPlan.openDistance(-180, -270) == 0) -- on the west road
		assert(WorldPlan.openDistance(260, -330) == 0) -- east camp
		assert(WorldPlan.openDistance(-96, -30) == 0) -- west ladder route
		assert(WorldPlan.openDistance(-350, 150) > 100) -- deep forest
	end,

	["the forest has 300 to 600 trees, none on open ground or a road"] = function()
		local trees = WorldPlan.treeSpots()
		assert(#trees >= 300 and #trees <= 600, `{#trees} trees`)
		for _, tree in trees do
			assert(WorldPlan.openDistance(tree.x, tree.z) > 6, `tree at {tree.x}, {tree.z}`)
			assert(WorldPlan.distanceToRoads(tree.x, tree.z) > WorldPlan.ROAD_HALF_WIDTH + 6)
			assert(WorldPlan.distanceToBox(tree.x, tree.z, MapLayout.FIELD) > 6)
		end
	end,

	["the forest is the same every time"] = function()
		local a, b = WorldPlan.treeSpots(), WorldPlan.treeSpots()
		assert(#a == #b)
		for i, tree in a do
			assert(tree.x == b[i].x and tree.z == b[i].z and tree.kind == b[i].kind)
		end
	end,

	["rocks stay off open ground"] = function()
		local rocks = WorldPlan.rockSpots()
		assert(#rocks >= 30)
		for _, rock in rocks do
			assert(WorldPlan.openDistance(rock.x, rock.z) > 4)
		end
	end,

	["every courtyard prop is clear of the gameplay zones"] = function()
		for _, prop in WorldPlan.COURTYARD_PROPS do
			local radius = WorldPlan.PROP_RADIUS[prop.kind]
			assert(radius ~= nil, `no radius for {prop.kind}`)
			assert(WorldPlan.courtyardClear(prop.x, prop.z, radius), `{prop.kind} at {prop.x}, {prop.z}`)
		end
	end,

	["the courtyard check rejects the breach corridor, spawn and ladder drops"] = function()
		assert(not WorldPlan.courtyardClear(0, -20, 1))
		assert(not WorldPlan.courtyardClear(-8, 4, 1))
		assert(not WorldPlan.courtyardClear(MapLayout.LADDERS.west.drop.x, 0, 1))
		assert(not WorldPlan.courtyardClear(-17, -16, 1)) -- the way to the sally port
		assert(not WorldPlan.courtyardClear(-66, 20, 1)) -- outside the courtyard
		assert(WorldPlan.courtyardClear(-26, 12, 4))
	end,

	["camp palisade stakes keep the spawn circle and every road clear"] = function()
		for _, name: "west" | "east" in { "west", "east" } do
			local centre = if name == "west" then MapLayout.ENEMY_SPAWNS.west else MapLayout.ENEMY_SPAWNS.east
			local props = WorldPlan.campProps(name)
			assert(#props > 15)
			for _, prop in props do
				local radius = WorldPlan.PROP_RADIUS[prop.kind]
				assert(radius ~= nil, `no radius for {prop.kind}`)
				local dx, dz = prop.x - centre.x, prop.z - centre.z
				assert(
					math.sqrt(dx * dx + dz * dz) > WorldPlan.SPAWN_CLEAR_RADIUS + radius,
					`{prop.kind} too near the spawn`
				)
				for _, route in ROUTES do
					assert(
						WorldPlan.distanceToPolyline(prop.x, prop.z, route) > WorldPlan.ROAD_HALF_WIDTH + radius,
						`{name} {prop.kind} at {prop.x}, {prop.z} is on a road`
					)
				end
			end
		end
	end,

	["field props stay at the edges, off roads, posts and pads"] = function()
		for _, prop in WorldPlan.FIELD_PROPS do
			local radius = if prop.kind == "stakes" then 5 else 2
			assert(WorldPlan.fieldClear(prop.x, prop.z, radius), `{prop.kind} at {prop.x}, {prop.z}`)
			assert(WorldPlan.distanceToBox(prop.x, prop.z, MapLayout.FIELD) == 0)
		end
	end,
}
