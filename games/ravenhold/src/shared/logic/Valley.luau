--!strict
-- The abbey overlooks the fork. A winding trail climbs between the
-- two invasion roads. Both banks of the mill bridge meet dry land.
local Valley = {}
Valley.ABBEY_Y = 52
Valley.ABBEY_Z = -344
Valley.MILL_X = 158

local function blend(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

function Valley.trailX(z: number): number
	local t = math.clamp((-z - 207) / 106, 0, 1)
	return 8 * (1 - t) + 14 * math.sin(2 * math.pi * t)
end

function Valley.onPath(x: number, z: number): boolean
	return (z <= -198 and z >= -317 and math.abs(x - Valley.trailX(z)) < 4.6)
		or (x > 113 and x < 162 and math.abs(z + 115 + 0.14 * (x - 113)) < 4)
		or (x < -126 and x > -226 and math.abs(z + 121) < 4)
end

-- Reserve a wider corridor than the actual trail to clear branches.
function Valley.reserved(x: number, z: number): boolean
	return (math.abs(x) < 40 and math.abs(z - Valley.ABBEY_Z) < 43)
		or (z <= -198 and z >= -316 and math.abs(x - Valley.trailX(z)) < 11)
		or (x > 127 and x < 213 and z < -78 and z > -174)
		or (x < -131 and x > -245 and z < -85 and z > -164)
end

-- Sculpt only beyond the flat siege corridors. Side escarpments frame
-- the castle while the meadow shelves continue all the way to the water.
function Valley.height(x: number, z: number, open: number, base: number): number
	if open <= 0 then
		return base
	end
	if x > 125 and x < 230 and z < -65 and z >= -126 then
		return base * blend(math.max(math.abs(x - 171) - 34, z + 89) / 18)
	end
	if math.abs(x) < 130 and z < -198 and z > -466 then
		local dz = math.abs(z - Valley.ABBEY_Z)
		local width = math.abs(x) + 0.12 * dz
		local crown = (1 - blend((width - 42) / 82)) * (1 - blend((-z + Valley.ABBEY_Z - 38) / 84))
		local rise = math.clamp((-z - 207) / 99, 0, 1)
		local shoulder = blend((math.abs(x - Valley.trailX(z)) - 8) / 27)
		local hill = Valley.ABBEY_Y * rise * crown
		local terrain = hill + base * (1 - crown) * math.max(shoulder, blend((-z - 384) / 30))
		return base + (terrain - base) * blend(open / 5)
	end
	if x < -130 and x > -315 and z > -126 and z < 66 then
		local bluff = (1 - blend((math.abs(x + 209) - 18) / 66)) * (1 - blend((z + 48) / 110))
		return base + bluff * blend((-x - 130) / 30) * blend((z + 117) / 11) * (56 + base * 0.4)
	end
	return base
end
return Valley
