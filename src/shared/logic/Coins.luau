--!strict
-- Pure rules for the starter coin demo. No Roblox APIs (no `game`, no Instances),
-- so Lune can test this file: see tests/Coins.spec.luau.

export type Point = { x: number, z: number }

local Coins = {}

Coins.VALUE = 1
Coins.RESPAWN_SECONDS = 5
-- Furthest a character's root can be from a coin's centre and still collect it, in
-- studs. Covers the coin's size, its bob and some network lag.
Coins.MAX_REACH = 8

-- True if a touch at `distance` studs is close enough to count. Rejects NaN.
function Coins.inReach(distance: number): boolean
	return distance <= Coins.MAX_REACH
end

-- `count` points evenly spaced on a circle of `radius` studs around the origin.
function Coins.ring(count: number, radius: number): { Point }
	local points: { Point } = {}
	for i = 0, count - 1 do
		local angle = (i / count) * 2 * math.pi
		table.insert(points, { x = math.cos(angle) * radius, z = math.sin(angle) * radius })
	end
	return points
end

-- A coin can be collected if nobody has collected it yet, or if it has had time to respawn.
function Coins.canCollect(collectedAt: number?, now: number): boolean
	return collectedAt == nil or now - collectedAt >= Coins.RESPAWN_SECONDS
end

return Coins
