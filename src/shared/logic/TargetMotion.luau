--!strict
-- Where a moving target is at time t, and how far a target has flipped down after a
-- hit. Both server and clients use the same synced clock (GetServerTimeNow), so they
-- agree on where a target is without the server moving any parts.
-- Pure: tested in tests/TargetMotion.spec.luau.

local TargetMotion = {}

-- Seconds for a target to fall flat after a hit, and to spring back up.
TargetMotion.FALL_SECONDS = 0.22
TargetMotion.RISE_SECONDS = 0.35
-- An orbiting target also spins about its vertical axis once every this many seconds.
TargetMotion.SPIN_PERIOD = 5

-- Offset (dx, dy, dz) in the spot's own space and a yaw (radians) at time t.
-- kind: "slide" moves along local X, "bob" along local Y, "orbit" circles in the
-- local XZ plane; anything else stays put. `phase` (0..1) staggers targets that share
-- a motion so they don't move in step.
function TargetMotion.offset(
	kind: string?,
	amount: number,
	period: number,
	phase: number,
	t: number
): (number, number, number, number)
	if period <= 0 then
		return 0, 0, 0, 0
	end
	local angle = 2 * math.pi * (t / period + phase)
	if kind == "slide" then
		return amount * math.sin(angle), 0, 0, 0
	elseif kind == "bob" then
		return 0, amount * math.sin(angle), 0, 0
	elseif kind == "orbit" then
		local spin = (2 * math.pi * t / TargetMotion.SPIN_PERIOD) % (2 * math.pi)
		return amount * math.cos(angle), 0, amount * math.sin(angle), spin
	end
	return 0, 0, 0, 0
end

local function easeOut(x: number): number
	local clamped = math.clamp(x, 0, 1)
	return 1 - (1 - clamped) * (1 - clamped)
end

-- How far the face has tipped back, in radians: 0 standing up, π/2 lying flat.
-- `changedAt` is when the target last went down or came up.
function TargetMotion.flipAngle(active: boolean, changedAt: number, now: number): number
	local elapsed = now - changedAt
	if active then
		return (math.pi / 2) * (1 - easeOut(elapsed / TargetMotion.RISE_SECONDS))
	end
	return (math.pi / 2) * easeOut(elapsed / TargetMotion.FALL_SECONDS)
end

-- True while the flip animation is still playing (clients only redraw then).
function TargetMotion.isFlipping(active: boolean, changedAt: number, now: number): boolean
	local duration = if active then TargetMotion.RISE_SECONDS else TargetMotion.FALL_SECONDS
	local elapsed = now - changedAt
	return elapsed >= 0 and elapsed < duration
end

-- A stable 0..1 phase for spot number `id`, so neighbouring targets move out of step.
function TargetMotion.phaseFor(id: number): number
	return (id * 0.618034) % 1
end

return TargetMotion
