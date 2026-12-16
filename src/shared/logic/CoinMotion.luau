--!strict
-- Pure maths for how coins move on screen: a steady spin plus a gentle bob.
-- No Roblox APIs, so Lune can test this file: see tests/CoinMotion.spec.luau.

local CoinMotion = {}

CoinMotion.SPIN_SPEED = math.pi -- radians per second: half a turn each second
CoinMotion.BOB_HEIGHT = 0.5 -- studs above and below the resting height
CoinMotion.BOB_PERIOD = 2 -- seconds for one full up-and-down

-- Spin angle in radians at time `t` (seconds), kept between 0 and 2π.
function CoinMotion.angleAt(t: number): number
	return (t * CoinMotion.SPIN_SPEED) % (2 * math.pi)
end

-- Height offset in studs at time `t` (seconds).
function CoinMotion.bobAt(t: number): number
	return math.sin(t * 2 * math.pi / CoinMotion.BOB_PERIOD) * CoinMotion.BOB_HEIGHT
end

return CoinMotion
