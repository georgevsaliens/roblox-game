--!strict
-- Shared facts about Tumbleweed Canyon: the rock palette, where the big landforms
-- are (so scatter never lands inside one) and where the launch pads go.
--
-- North is -z, east is +x. The main street runs east-west through the middle.
-- Mesas, from the street outwards: Spire A (-40,-78), Butte C (-105,-24), Table B
-- (105,64), Table D (60,150), the rope-bridge pair W1/W2 (-145, -50/50), the mine
-- mesa (30,-140), the balloon mesa (130,-90) and the great north-west mesa (-130,-135).

local Layout = {}

export type Rect = { x0: number, x1: number, z0: number, z1: number }

Layout.ROCK = {
	Color3.fromRGB(204, 108, 66),
	Color3.fromRGB(220, 130, 80),
	Color3.fromRGB(190, 92, 58),
	Color3.fromRGB(232, 160, 100),
	Color3.fromRGB(176, 84, 58),
	Color3.fromRGB(240, 184, 124),
	Color3.fromRGB(158, 76, 56),
}

Layout.PALE_ROCK = {
	Color3.fromRGB(226, 170, 112),
	Color3.fromRGB(214, 150, 98),
	Color3.fromRGB(238, 196, 140),
	Color3.fromRGB(200, 134, 92),
}

Layout.SAND_PATH = Color3.fromRGB(226, 190, 140)

Layout.POOL = { x = -80, z = 105, radius = 16 }

-- Launch pads: where the pad is, and the mesa it throws you onto.
Layout.PADS = {
	{ x = -40, z = -61, power = 110, face = Vector3.new(-40, 0, -78) },
	{ x = 105, z = 47, power = 110, face = Vector3.new(105, 0, 64) },
	{ x = -105, z = -7, power = 110, face = Vector3.new(-105, 0, -24) },
	{ x = 60, z = 133, power = 110, face = Vector3.new(60, 0, 150) },
}

-- Everything solid and large: scatter (cacti, rocks) stays out of these.
Layout.KEEP_OUT = {
	{ x0 = -96, x1 = 96, z0 = -44, z1 = 42 }, -- the town
	{ x0 = -12, x1 = 126, z0 = -172, z1 = -104 }, -- mine mesa and its ramp
	{ x0 = -182, x1 = -22, z0 = -162, z1 = -108 }, -- north-west mesa and its ramp
	{ x0 = -72, x1 = -18, z0 = -194, z1 = -148 },
	{ x0 = 56, x1 = 158, z0 = -112, z1 = -66 }, -- balloon mesa and its ramp
	{ x0 = 132, x1 = 196, z0 = -196, z1 = -128 },
	{ x0 = 165, x1 = 196, z0 = -28, z1 = 58 },
	{ x0 = 143, x1 = 196, z0 = 133, z1 = 196 },
	{ x0 = -196, x1 = -98, z0 = 133, z1 = 196 },
	{ x0 = -196, x1 = -170, z0 = -28, z1 = 28 },
	{ x0 = -42, x1 = 42, z0 = 172, z1 = 196 },
	{ x0 = -168, x1 = -78, z0 = -74, z1 = -26 }, -- bridge mesa W1 and its ramp
	{ x0 = -168, x1 = -78, z0 = 26, z1 = 74 }, -- W2
	{ x0 = -118, x1 = -92, z0 = -37, z1 = -11 }, -- butte C and its pad
	{ x0 = -118, x1 = -92, z0 = -11, z1 = -2 },
	{ x0 = -53, x1 = -27, z0 = -91, z1 = -55 }, -- spire A and its pad
	{ x0 = 92, x1 = 118, z0 = 41, z1 = 77 }, -- table B and its pad
	{ x0 = 47, x1 = 73, z0 = 127, z1 = 163 }, -- table D and its pad
	{ x0 = -116, x1 = -44, z0 = 71, z1 = 139 }, -- oasis
	{ x0 = -44, x1 = 52, z0 = 116, z1 = 172 }, -- dig site
	{ x0 = 22, x1 = 196, z0 = 76, z1 = 128 }, -- railway
	{ x0 = 112, x1 = 128, z0 = -40, z1 = -20 }, -- butte
	{ x0 = -38, x1 = -22, z0 = 72, z1 = 88 },
	{ x0 = 142, x1 = 158, z0 = 62, z1 = 78 },
	{ x0 = -138, x1 = -122, z0 = 97, z1 = 113 },
	{ x0 = 86, x1 = 104, z0 = -54, z1 = -38 },
	{ x0 = 115, x1 = 121, z0 = 5, z1 = 11 }, -- the two targets in the open (Desert.luau)
	{ x0 = -63, x1 = -57, z0 = -55, z1 = -49 },
} :: { Rect }

function Layout.isFree(x: number, z: number, margin: number?): boolean
	local m = margin or 0
	for _, r in Layout.KEEP_OUT do
		if x > r.x0 - m and x < r.x1 + m and z > r.z0 - m and z < r.z1 + m then
			return false
		end
	end
	return math.abs(x) < 192 and math.abs(z) < 192
end

return Layout
