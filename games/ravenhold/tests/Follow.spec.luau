--!strict
local Follow = require("../src/shared/logic/Follow")
local MapLayout = require("../src/shared/config/MapLayout")

local function situation(overrides: { [string]: any }): Follow.Situation
	local s: Follow.Situation = {
		knightDistance = 20,
		stuckFor = 0,
		clear = true,
		flatDistance = 20,
		rise = 0,
	}
	for key, value in overrides do
		(s :: any)[key] = value
	end
	return s
end

local function p(x: number, y: number, z: number): MapLayout.Point
	return { x = x, y = y, z = z }
end

local function same(a: MapLayout.Point?, b: MapLayout.Point): boolean
	return a ~= nil and a.x == b.x and a.y == b.y and a.z == b.z
end

local INSIDE = MapLayout.SALLY_PORT_INSIDE
local OUTSIDE = MapLayout.SALLY_PORT_OUTSIDE

return {
	["a clear, level line is walked straight"] = function()
		assert(Follow.decide(situation({})) == "direct")
		-- a gentle hill still counts as level
		assert(Follow.decide(situation({ flatDistance = 40, rise = 10 })) == "direct")
	end,
	["a blocked line or a climb needs a path"] = function()
		assert(Follow.decide(situation({ clear = false })) == "path")
		-- stairs up to the wall walk: 22 up over 24 along
		assert(Follow.decide(situation({ flatDistance = 24, rise = 22 })) == "path")
	end,
	["very close to the goal, walk straight even if the line looks blocked"] = function()
		assert(Follow.decide(situation({ clear = false, flatDistance = 3, rise = 1 })) == "direct")
		assert(Follow.decide(situation({ clear = false, flatDistance = 3, rise = 10 })) == "path")
	end,
	["far from the knight or stuck means catch up"] = function()
		assert(Follow.decide(situation({ knightDistance = 121 })) == "catchup")
		assert(Follow.decide(situation({ knightDistance = 119 })) == "direct")
		assert(Follow.decide(situation({ stuckFor = 4 })) == "catchup")
		assert(Follow.decide(situation({ stuckFor = 3.9 })) == "direct")
	end,
	["with the knight dead nobody catches up"] = function()
		local s = situation({ stuckFor = 10, clear = false })
		s.knightDistance = nil
		assert(Follow.decide(s) == "path")
	end,
	["a path is recomputed only when needed and not too often"] = function()
		assert(Follow.shouldRepath({ now = 0, computedAt = nil, goalMoved = nil, blocked = false, finished = false }))
		-- too soon, whatever happened
		assert(not Follow.shouldRepath({ now = 1, computedAt = 0, goalMoved = 50, blocked = true, finished = true }))
		-- goal barely moved
		assert(not Follow.shouldRepath({ now = 5, computedAt = 0, goalMoved = 7, blocked = false, finished = false }))
		assert(Follow.shouldRepath({ now = 5, computedAt = 0, goalMoved = 9, blocked = false, finished = false }))
		assert(Follow.shouldRepath({ now = 1.5, computedAt = 0, goalMoved = 1, blocked = true, finished = false }))
		assert(Follow.shouldRepath({ now = 2, computedAt = 0, goalMoved = 1, blocked = false, finished = true }))
	end,
	["sides of the wall"] = function()
		assert(Follow.side(p(0, 3, 0)) == "in")
		assert(Follow.side(p(0, 3, -100)) == "out")
		assert(Follow.side(p(80, 3, 0)) == "out")
		assert(Follow.side(p(-60, 25, -48)) == "wall")
		assert(Follow.side(p(-34, 3, -48)) == "port")
		-- the main gate's passage is part of the courtyard
		assert(Follow.side(p(0, 3, -48)) == "in")
	end,
	["going out goes through the sally port"] = function()
		local knight = p(0, 3, -100)
		assert(same(Follow.sallyWaypoint(p(0, 3, 0), knight), INSIDE))
		assert(same(Follow.sallyWaypoint(p(-33, 3, -37), knight), OUTSIDE))
		assert(same(Follow.sallyWaypoint(p(-34, 3, -48), knight), OUTSIDE))
		assert(Follow.sallyWaypoint(p(-34, 3, -62), knight) == nil)
	end,
	["coming in goes through the sally port"] = function()
		local knight = p(0, 3, 0)
		assert(same(Follow.sallyWaypoint(p(20, 3, -100), knight), OUTSIDE))
		assert(same(Follow.sallyWaypoint(p(-34, 3, -59), knight), INSIDE))
		assert(same(Follow.sallyWaypoint(p(-34, 3, -48), knight), INSIDE))
		assert(Follow.sallyWaypoint(p(-34, 3, -35), knight) == nil)
	end,
	["the wall walk counts as inside"] = function()
		local walk = p(-60, 25, -48)
		assert(same(Follow.sallyWaypoint(p(0, 3, -100), walk), OUTSIDE))
		assert(Follow.sallyWaypoint(p(0, 3, 0), walk) == nil)
		-- from the walk to the field: down to the inner end first, even standing above it
		assert(same(Follow.sallyWaypoint(p(-34, 25, -38), p(0, 3, -100)), INSIDE))
	end,
	["no detour on the same side"] = function()
		assert(Follow.sallyWaypoint(p(0, 3, 0), p(30, 3, 30)) == nil)
		assert(Follow.sallyWaypoint(p(0, 3, -100), p(0, 3, -150)) == nil)
	end,
}
