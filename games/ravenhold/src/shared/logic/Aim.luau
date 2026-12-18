--!strict
-- Aiming with the mouse: which way the knight turns to face a point, how fast,
-- where the mouse ray meets the ground, whether a client's aim point is
-- acceptable, and how near a line passes a target. Pure: numbers only, no game
-- or Instances.

local Aim = {}

-- The yaw (radians, about +Y) of CFrame.Angles(0, yaw, 0) whose LookVector
-- points along (dx, dz). That LookVector is (-sin yaw, 0, -cos yaw).
function Aim.yawToward(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Turns from `current` toward `target` yaw by the shorter way, closing a share
-- 1 - e^(-rate * dt) of the gap: quick, smooth and frame-rate independent.
function Aim.turn(current: number, target: number, dt: number, rate: number): number
	local gap = (target - current + math.pi) % (2 * math.pi) - math.pi
	return current + gap * (1 - math.exp(-rate * dt))
end

-- Where a ray from (ox, oy, oz) along (dx, dy, dz) meets the level plane at
-- height `planeY`, or nil if it never comes down to it.
function Aim.groundPoint(
	ox: number,
	oy: number,
	oz: number,
	dx: number,
	dy: number,
	dz: number,
	planeY: number
): (number?, number?, number?)
	if dy > -1e-4 then
		return nil, nil, nil
	end
	local t = (planeY - oy) / dy
	if t < 0 then
		return nil, nil, nil
	end
	return ox + dx * t, planeY, oz + dz * t
end

-- Whether an aim point from a client is usable: finite, and within
-- `maxDistance` of the knight at (ox, oy, oz).
function Aim.validPoint(
	x: number,
	y: number,
	z: number,
	ox: number,
	oy: number,
	oz: number,
	maxDistance: number
): boolean
	if not (math.isfinite(x) and math.isfinite(y) and math.isfinite(z)) then
		return false
	end
	local dx, dy, dz = x - ox, y - oy, z - oz
	return dx * dx + dy * dy + dz * dz <= maxDistance * maxDistance
end

-- How far along a line from (ox, oy, oz) in the unit direction (ux, uy, uz),
-- between 0 and `length`, the line comes closest to (px, py, pz), and how
-- close it comes there.
function Aim.alongLine(
	ox: number,
	oy: number,
	oz: number,
	ux: number,
	uy: number,
	uz: number,
	length: number,
	px: number,
	py: number,
	pz: number
): (number, number)
	local wx, wy, wz = px - ox, py - oy, pz - oz
	local t = math.clamp(wx * ux + wy * uy + wz * uz, 0, length)
	local cx, cy, cz = wx - ux * t, wy - uy * t, wz - uz * t
	return t, math.sqrt(cx * cx + cy * cy + cz * cz)
end

return Aim
