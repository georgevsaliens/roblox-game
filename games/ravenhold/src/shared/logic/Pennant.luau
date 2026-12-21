--!strict
-- Hinges, not offsets: a travelling fold can take up slack but cannot stretch
-- the cloth. The prevailing wind blows east and slightly south (Sky).
local Pennant = {}

Pennant.PANELS = 7

-- Horizontal angle from east towards south. The hoist follows the prevailing
-- wind while gusts lift and curl the loose end.
function Pennant.bearing(panel: number, seconds: number, phase: number): number
	local u = (panel - 1) / (Pennant.PANELS - 1)
	local wave = 5.4 * seconds - 7.6 * u + phase
	local gust = math.sin(1.37 * seconds + phase)
	return 0.21 + u * (0.19 * gust + (0.47 - 0.14 * gust) * math.sin(wave) + 0.13 * math.sin(1.9 * wave))
end

return Pennant
