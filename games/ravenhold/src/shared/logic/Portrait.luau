--!strict
-- The head is modelled about the centre of the cranium. All face features,
-- hair and helmet plates share the Head bone. The skin and hair surfaces
-- carry relative colours so a single mesh fits the whole range of NPCs.
local F = require("./MeshForm")
local Portrait = {}
local loft, oval, cord = F.loft, F.oval, F.cord
local HEAD = "Head"
local BRASS, EDGE = 0xc49a56, 0x989791

-- Each horizontal cut carries the width, depth, sagittal offset,
-- projection of the bridge/tip of the nose and width of that projection.
-- Sample the same surface for skin, lips, lids and brows.
local profile = {
	{ 1.15, 0.01, 0.019, -0.179, 0, 0.05 },
	{ 1.164, 0.081, 0.111, -0.175, 0, 0.05 },
	{ 1.186, 0.127, 0.162, -0.15, 0, 0.05 },
	{ 1.213, 0.178, 0.211, -0.116, 0, 0.05 },
	{ 1.238, 0.209, 0.242, -0.085, 0, 0.05 },
	{ 1.262, 0.228, 0.255, -0.062, 0, 0.05 },
	{ 1.287, 0.244, 0.266, -0.05, 0, 0.05 },
	{ 1.31, 0.254, 0.278, -0.039, 0, 0.05 },
	{ 1.333, 0.264, 0.287, -0.029, 0, 0.05 },
	{ 1.356, 0.271, 0.295, -0.02, 0.004, 0.045 },
	{ 1.375, 0.278, 0.302, -0.014, 0.009, 0.034 },
	{ 1.388, 0.282, 0.306, -0.012, 0.021, 0.025 },
	{ 1.4, 0.285, 0.311, -0.008, 0.042, 0.029 },
	{ 1.41, 0.287, 0.315, -0.006, 0.068, 0.035 },
	{ 1.424, 0.29, 0.321, -0.002, 0.084, 0.043 },
	{ 1.437, 0.293, 0.324, 0.001, 0.086, 0.047 },
	{ 1.45, 0.296, 0.328, 0.004, 0.078, 0.046 },
	{ 1.47, 0.301, 0.333, 0.008, 0.062, 0.041 },
	{ 1.493, 0.305, 0.338, 0.015, 0.051, 0.037 },
	{ 1.511, 0.308, 0.341, 0.02, 0.043, 0.036 },
	{ 1.529, 0.308, 0.339, 0.023, 0.038, 0.035 },
	{ 1.548, 0.309, 0.336, 0.024, 0.035, 0.036 },
	{ 1.565, 0.309, 0.336, 0.024, 0.028, 0.04 },
	{ 1.58, 0.309, 0.339, 0.023, 0.021, 0.046 },
	{ 1.598, 0.311, 0.343, 0.022, 0.016, 0.055 },
	{ 1.62, 0.312, 0.35, 0.019, 0.01, 0.059 },
	{ 1.645, 0.313, 0.354, 0.017, 0.006, 0.062 },
	{ 1.679, 0.314, 0.357, 0.017, 0, 0.05 },
	{ 1.72, 0.314, 0.36, 0.022, 0, 0.05 },
	{ 1.81, 0.301, 0.342, 0.039, 0, 0.05 },
	{ 1.9, 0.261, 0.288, 0.04, 0, 0.05 },
	{ 1.971, 0.152, 0.19, 0.04, 0, 0.05 },
	{ 1.994, 0.009, 0.011, 0.04, 0, 0.05 },
}

local function bell(x: number, width: number): number
	return math.exp(-(x * x) / (width * width))
end

local function face(m: F.Mesh, id: string, beard: boolean)
	local skin, hair, features = F.surface(m, "Skin"), F.surface(m, "Hair"), F.surface(m, "Detail")
	local lady = id == "princess"
	local broad = id == "bare" or id == "nasal"
	local nose = if lady then 0.84 elseif broad then 1.1 else 1
	local function width(row: F.Section): number
		return row[2] * (1 + (if lady then -0.118 elseif broad then 0.064 else -0.01) * bell(row[1] - 1.25, 0.177))
	end
	local function sculpt(x: number, front: number, row: F.Section): (number, number)
		local y = row[1]
		local z = row[4] - row[3] * front
		if front <= 0 then
			return z, 0xe6d2c1
		end
		local side = math.abs(x)
		local bridge = bell(x, row[6]) * row[5]
		local ala = bell(side - 0.043, 0.024) * bell(y - 1.415, 0.023)
		local cheek = bell(side - 0.169, 0.08) * bell(y - 1.473, 0.052)
		local socket = bell(side - 0.124, 0.076) * bell(y - 1.553, 0.041)
		local brow = bell(side - 0.119, 0.102) * bell(y - 1.604, 0.033)
		local mouth = bell(side, 0.111) * bell(y - 1.334, 0.062)
		local furrow = bell(side - 0.014, 0.011) * bell(y - 1.369, 0.023)
		local plane = bell(side - 0.155, 0.087) * bell(y - 1.38, 0.065)
		local relief = nose * (bridge + ala * 0.038)
			+ cheek * 0.041
			- socket * 0.019
			+ brow * (if lady then 0.012 else 0.021)
			+ mouth * 0.023
			+ furrow * 0.004
			- plane * (if lady then 0.003 else 0.011)
		local jaw = math.clamp((1.4 - y) * 6, 0, 1)
		local stubble = if lady then 0 else jaw * 0.116
		local shade = 0.909
			- 0.41 * socket
			- 0.249 * bell(y - 1.391, 0.021) * bell(x, 0.06)
			- 0.089 * plane
			- stubble
			- 0.339 * bell(y - 1.168, 0.066)
			- 0.1 * bell(y - 1.281, 0.014) * bell(x, 0.077)
			- (if lady then 0.39 else 0.48) * math.clamp((y - 1.604) * 9, 0, 1)
		local flush = math.clamp(cheek * 0.94 + bridge * 8 + ala * 0.3, 0, 1)
		local color = 0xff0000 + math.floor(244 - 31 * flush) * 256 + math.floor(232 - 20 * flush)
		return z - relief * front, F.tint(color, shade)
	end
	local function depth(x: number, y: number): number
		local i = 2
		while i < #profile and profile[i][1] < y do
			i += 1
		end
		local a, b = profile[i - 1], profile[i]
		local t = (y - a[1]) / (b[1] - a[1])
		local function at(row: F.Section): number
			local c = math.sqrt(math.max(0, 1 - (x / width(row)) ^ 2))
			local z = sculpt(x, c, row)
			return z
		end
		return at(a) * (1 - t) + at(b) * t
	end

	-- Denser samples across the features than behind the ears.
	F.grid(skin, HEAD, 84, #profile, true, function(u, i)
		local a = 2 * math.pi * u
		a -= 0.56 * math.sin(a)
		local row = profile[i]
		local x = width(row) * math.sin(a)
		local z, dye = sculpt(x, math.cos(a), row)
		return x, row[1], z, dye
	end)

	for _, s in { -1, 1 } do
		oval(skin, HEAD, 0xe4b9ac, s * 0.294, 1.475, 0.009, 0.047, 0.097, 0.061)
		oval(skin, HEAD, 0xb58272, s * 0.324, 1.482, -0.014, 0.014, 0.057, 0.028, 8)
		oval(skin, HEAD, 0x8c5544, s * 0.037, 1.403, depth(0.037, 1.403), 0.015, 0.006, 0.006, 8)
		local function eye(t: number, h: number): (number, number, number)
			local x = s * (0.063 + t * 0.129)
			local bulge = math.max(0.035, math.sin(t * math.pi)) ^ 0.73
			local y = 1.535 + 0.01 * t + (0.034 * h - 0.014) * bulge
			return x, y, depth(x, y) - 0.005 - bulge * (0.014 + 0.004 * math.sin(h * math.pi))
		end
		-- Iris and pupil lie within the aperture. The tear line and upper
		-- lid overlap the sclera, so there is no white orb in profile.
		F.grid(features, HEAD, 32, 13, false, function(u, i)
			local t = if s == 1 then u else 1 - u
			local x, y, z = eye(t, (i - 1) / 12)
			local r = math.sqrt((x - s * 0.12) ^ 2 + (y - 1.544) ^ 2)
			local c = if r < 0.012
				then 0x191818
				elseif r < 0.022 then (if lady then 0x4a655a else 0x694931)
				elseif r < 0.026 then 0x292323
				else 0x958d81
			if math.abs(x - s * 0.12 + 0.007) < 0.003 and math.abs(y - 1.553) < 0.003 then
				c = 0xfff5df
			end
			return x, y, z, F.tint(c, 1 - 0.42 * ((i - 1) / 12) ^ 4 - 0.19 * math.abs(2 * t - 1))
		end)
		for _, upper in { false, true } do
			-- Weight the lash line most, pinning the crease and tear ducts.
			local function lid(x: number, y: number): (string, string, number)
				local t = math.clamp((math.abs(x) - 0.063) / 0.129, 0, 1)
				local _, top = eye(t, 1)
				local fall = math.sin(t * math.pi)
				return HEAD, "Lids", math.clamp(fall ^ 0.73 - (y - top) / 0.034, 0, 1)
			end
			F.grid(skin, if upper then lid else HEAD, 16, 5, false, function(u, i)
				local t = if s == 1 then u else 1 - u
				local h = if upper then (i - 1) / 4 else (5 - i) / 4
				local x, y, z = eye(t, if upper then 1 else 0)
				local fall = 0.16 + 0.84 * math.sin(t * math.pi)
				y += h * fall * (if upper then 0.034 else -0.026)
				local c = if upper
					then ({ 0x573933, 0xd3a18c, 0xba8677, 0x996e5e, 0xe3c5ad })[i]
					else ({ 0xedcebe, 0xd9ae9e, 0xf2d5c6, 0xffe2cb, 0x996b56 })[i]
				return x, y, z * (1 - h) + depth(x, y) * h - 0.002 - 0.003 * math.sin(h * math.pi), F.tint(c, 0.91)
			end)
		end
		F.grid(hair, HEAD, 18, 4, false, function(u, i)
			local t = if s == 1 then u else 1 - u
			local x = s * (0.052 + t * 0.179)
			local thick = (if lady then 0.019 else 0.032) * (1 - t ^ 3)
			local y = 1.599 + 0.025 * math.sin(t * math.pi * 0.9) - 0.012 * t ^ 4 + (i - 2.5) * (thick + 0.001) / 3
			if not lady then
				y -= 0.015 * (1 - t)
			end
			return x, y, depth(x, y) - 0.005, F.tint(0xcfbba6, 0.86 + 0.11 * math.sin(31 * t + i))
		end)
	end

	-- Continuous cupid's bow and lower lip with a recessed mouth line.
	local lipDyes = if lady
		then { 0xe6afa0, 0xe49792, 0xefaaa2, 0x94524a, 0x683e35, 0xc07970, 0xc57971, 0xe5ad9f }
		else { 0xd0a796, 0xce9f8e, 0xe2b4a1, 0x8b594b, 0x573b31, 0xb17e6c, 0xc39785, 0xe3bdab }
	F.grid(skin, HEAD, 30, #lipDyes, false, function(t, i)
		local u = 2 * t - 1
		local x = u * (if lady then 0.103 else 0.114)
		local d = math.max(0.04, 1 - u * u)
		local h = ({ -0.025, -0.019, -0.012, -0.002, 0.002, 0.008, 0.014, 0.02 })[i]
		if i > 5 then
			h += 0.007 * bell(math.abs(u) - 0.31, 0.18)
		end
		local y = 1.324 + (if lady then 0.01 else -0.003) * u * u + h * d
		local protrusion = ({ 0, 0.009, 0.013, 0.008, 0.009, 0.015, 0.011, 0 })[i] * d
		return x, y, depth(x, y) - 0.002 - protrusion, lipDyes[i]
	end)
	if beard then
		local drop = if id == "redHood" then 0.086 elseif id == "kettle" then -0.038 else 0.024
		loft(hair, HEAD, 0xc1ae97, 64, {
			{ 1.058, 0.064, 0.07, -0.217, 0.64 },
			{ 1.129, 0.169, 0.152, -0.178, 0.84 },
			{ 1.24, 0.243, 0.228, -0.11, 1 },
			{ 1.305, 0.267, 0.267, -0.049, 0.93 },
			{ 1.366, 0.272, 0.289, -0.008, 0.95 },
		}, function(x, y, z, a)
			local ridge = math.sin(19 * a + y * 6)
			local taper = math.clamp((1.266 - y) / 0.208, 0, 1)
			return x,
				y + 0.064 * math.abs(math.sin(a)) + 0.014 * ridge - drop * taper,
				z + 0.008 * ridge - 0.01 * taper,
				1 + 0.19 * ridge
		end)
		for _, s in { -1, 1 } do
			-- Sweep the moustache away from the philtrum, tapering
			-- into the beard on either side of the mouth.
			F.grid(hair, HEAD, 10, 16, true, function(t, i)
				local u = (16 - i) / 15
				local a = t * math.pi * 2
				local size = 0.009 + 0.03 * math.sin(u * math.pi) ^ 0.73
				return s * (0.003 + 0.186 * math.sin(u * 1.45)) + size * math.sin(a),
					1.364 - 0.043 * u - 0.094 * u ^ 4,
					-0.327 + 0.087 * u ^ 2 - size * math.cos(a),
					F.tint(0xd9c1a4, 0.91 + 0.13 * math.cos(3 * a + u * 2.4))
			end)
		end
	end
end

local function braids(m: F.Mesh)
	local hair, metal = F.surface(m, "Hair"), F.surface(m, "Metal")
	loft(hair, HEAD, 0xe8c09a, 112, {
		{ 1.01, 0.3, 0.19, 0.223, 0.55 },
		{ 1.255, 0.355, 0.27, 0.162, 0.72 },
		{ 1.54, 0.341, 0.345, 0.092, 0.83 },
		{ 1.8, 0.346, 0.39, 0.036, 0.94 },
		{ 1.936, 0.295, 0.301, 0.052, 0.94 },
		{ 2.013, 0.139, 0.168, 0.063, 0.95 },
		{ 2.032, 0.04, 0.052, 0.057, 0.9 },
	}, function(x, y, z, a, i)
		local hairline = math.max(0, math.cos(a)) ^ 1.3
		-- Pull the fringe inside the ellipse of the circlet before adding strands.
		local h = y + math.max(0, 1.656 + 0.032 * i - y) * hairline
		local front = z - (if i < 4 then math.max(0, 0.296 + 0.02 * i + z) * hairline else 0)
		local radius = math.max(1, math.sqrt((x / 0.347) ^ 2 + ((front - 0.031) / 0.38) ^ 2))
		local lock = math.sin(29 * a + 8 * h) + 0.42 * math.sin(43 * a - 6 * h)
		return x / radius, h, 0.031 + (front - 0.031) / radius, 0.98 + 0.138 * lock
	end)
	-- Sweep each plait continuously so light follows its twists instead
	-- of breaking at the joints between short lengths of hair.
	for _, s in { -1, 1 } do
		for j = 0, 2 do
			F.grid(hair, HEAD, 10, 50, true, function(t, i)
				local u = (50 - i) / 49
				local phase = u * 21.6 + j * math.pi * 2 / 3
				local a = t * math.pi * 2
				local radius = 0.048 - u * 0.021
				local arc = math.sin(u * math.pi)
				return s * (0.307 + 0.04 * math.cos(phase) + 0.049 * arc) + radius * math.sin(a),
					1.673 - 0.943 * u,
					0.007 + 0.034 * math.sin(phase) + 0.198 * u - radius * math.cos(a),
					F.tint(if j == 1 then 0xf2cda6 else 0xd5ae8a, 0.86 + 0.122 * math.sin(a * 3 + phase))
			end)
		end
	end
	-- A chased band with rolled edges and a cabochon in a raised bezel.
	loft(metal, HEAD, BRASS, 56, {
		{ 1.702, 0.345, 0.384, 0.031, 0.56 },
		{ 1.711, 0.367, 0.401, 0.031, 1.21 },
		{ 1.72, 0.367, 0.401, 0.031, 0.95 },
		{ 1.725, 0.362, 0.395, 0.031, 0.63 },
		{ 1.748, 0.362, 0.395, 0.031, 0.85 },
		{ 1.751, 0.367, 0.401, 0.031, 1.18 },
		{ 1.76, 0.367, 0.401, 0.031, 1 },
		{ 1.765, 0.348, 0.386, 0.031, 0.7 },
	})
	for j = -11, 11 do
		local a = j * math.pi / 12
		oval(metal, HEAD, 0xe4c485, 0.362 * math.sin(a), 1.736, 0.031 - 0.395 * math.cos(a), 0.011, 0.012, 0.011, 6)
	end
	oval(metal, HEAD, BRASS, 0, 1.721, -0.372, 0.052, 0.066, 0.023)
	oval(metal, HEAD, 0x21495a, 0, 1.721, -0.393, 0.037, 0.051, 0.014)
	for _, s in { -1, 1 } do
		cord(metal, HEAD, BRASS, { s * 0.304, 1.436, -0.071 }, { s * 0.316, 1.364, -0.095 }, 0.009, 0.006)
		oval(metal, HEAD, BRASS, s * 0.304, 1.436, -0.071, 0.018, 0.018, 0.017, 8)
		oval(metal, HEAD, 0xe5d7b3, s * 0.316, 1.349, -0.095, 0.018, 0.027, 0.018, 8)
	end
end

local function hood(m: F.Mesh, color: number, open: boolean, cap: boolean, mail: boolean)
	local cloth = F.surface(m, if mail then "Mail" else "Cloth")
	local loose = cap and not mail
	-- The cowl gathers under the chin. Each course extends around the nape,
	-- leaving a shaped opening whose edges meet the lining and turned hem.
	local rows = {
		{ 0.765, 0.69, 0.507, 0.018, 0.56, 0.007 },
		{ 0.809, 0.671, 0.506, 0.027, 0.92, 0.014 },
		{ 0.937, 0.528, 0.451, 0.026, 0.79, 0.028 },
		{ 1.021, 0.446, 0.433, 0.032, 0.95, 0.045 },
		{ 1.048, 0.424, 0.403, 0.054, 0.54, 0.076 },
		{ 1.106, 0.446, 0.441, 0.052, 0.91, 0.194 },
		{ 1.194, 0.409, 0.425, 0.05, 0.79, 0.547 },
		{ 1.322, 0.36, 0.413, 0.051, 0.93, 0.776 },
		{ 1.541, 0.355, 0.419, 0.034, 0.82, 0.856 },
		{ 1.652, 0.359, 0.431, 0.036, 0.93, 0.659 },
		{ 1.71, 0.362, 0.431, 0.031, 0.9, 0.402 },
		{ 1.755, 0.363, 0.446, 0.02, 1, 0.013 },
	}
	local count = if not open then 7 elseif not cap then 10 else #rows
	if not open then
		rows[7] = { 1.257, 0.312, 0.337, 0.044, 0.56, 0 }
	elseif not cap then
		rows[10] = { 1.637, 0.326, 0.373, 0.019, 0.62, 0.78 }
	end
	local function section(t: number, i: number): (number, number, number, number)
		local row = rows[i]
		local endAngle = if open then row[6] else 0
		local a = endAngle + t * (math.pi * 2 - endAngle * 2)
		local fold = math.sin(a * 9 + row[1] * 5) + 0.54 * math.sin(16 * a - row[1] * 3)
		local front = math.max(0, math.cos(a))
		local brim = if loose then math.max(0, 1 - math.abs(row[1] - 1.72) * 2) else 0
		local drape = math.max(0, 1.33 - row[1])
		local r = (if loose then 0.022 else 0.009) * fold
		return (row[2] + r + 0.041 * brim) * math.sin(a),
			row[1] + drape * (0.094 * math.sin(a * 3 + row[1] * 6) - 0.177 * front ^ 4) - 0.044 * front * brim,
			row[4] - (row[3] + r + 0.099 * brim) * math.cos(a),
			F.tint(color, row[5] + 0.089 * fold - 0.21 * front * brim)
	end
	local function cowl(_: number, y: number): (string, string, number)
		return "UpperTorso", HEAD, math.clamp((y - 0.78) / 0.44, 0, 1)
	end
	F.grid(cloth, cowl, 40, count, not open, section)
	if open then
		-- A padded collar closes the gap under the chin.
		loft(cloth, cowl, F.tint(color, 0.58), 24, {
			{ 0.94, 0.305, 0.284 },
			{ 1.068, 0.291, 0.272 },
			{ 1.16, 0.259, 0.211, 0.016 },
		})
		-- Reverse the winding on the lining visible beside the jaw.
		F.grid(cloth, cowl, 40, count, false, function(t, i)
			local x, y, z = section(1 - t, i)
			return x * 0.974, y, z * 0.973, F.tint(color, 0.37)
		end)
		for _, edge in { 0, 1 } do
			local function at(i: number): F.Point
				local x, y, z = section(edge, i)
				return { x, y, z }
			end
			for i = 1, count - 1 do
				cord(cloth, cowl, F.tint(color, if i < 6 then 0.74 else 1.21), at(i), at(i + 1), 0.021, 0.022, 6)
			end
		end
	end
	if cap then
		loft(cloth, HEAD, color, 40, {
			{ 1.724, 0.361, 0.434, 0.026, 0.52 },
			{ 1.779, 0.371, 0.459, 0.031, 0.97 },
			{ 1.893, 0.338, 0.397, 0.044, 1 },
			{ 1.992, 0.242, 0.292, 0.053, 0.92 },
			{ 2.052, 0.107, 0.129, 0.061, 0.84 },
			{ 2.066, 0.036, 0.045, 0.057, 0.72 },
		}, function(x, y, z, a)
			if not loose then
				return x, y, z, 1
			end
			local hoodTop = math.clamp((y - 1.724) / 0.342, 0, 1)
			local fold = math.cos(a * 7 + hoodTop * 3)
			return x * (1.124 + 0.034 * fold),
				y + 0.058 * hoodTop - 0.04 * math.cos(a) * (1 - hoodTop),
				z * 1.205 + 0.261 * hoodTop ^ 3,
				1 + fold * 0.059
		end)
	end
end

-- A folded sheet with a recessed ocularium and punched breaths. Coordinates
-- on the sheet run from the nasal ridge out to the hinge, mirrored for each side.
local function visor(metal: F.Surface, steel: number, rim: number, great: boolean)
	local inside = 0x181818
	local function plate(x: number, y: number, depth: number): (number, number, number)
		local u = math.abs(x) / 0.39
		local point = if great then 0.486 else 0.558 - 0.512 * math.abs(y - 1.41)
		local z = -point + 0.154 * u + (point - 0.152) * u ^ 4
		local chin = math.clamp((1.5 - y) / 0.374, 0, 1)
		return x * (1 - 0.084 * chin ^ 2), y + u * u * (0.024 + 0.094 * chin), z + depth + 0.031 * chin ^ 3
	end
	for _, side in { -1, 1 } do
		local function strip(
			x0: number,
			x1: number,
			y0: number,
			y1: number,
			z0: number,
			z1: number,
			c0: number,
			c1: number,
			n: number
		)
			F.grid(metal, HEAD, n, 2, false, function(t, i)
				local x = if side > 0 then x0 + (x1 - x0) * t else x1 - (x1 - x0) * t
				local a, b, c = plate(side * x, if i == 1 then y0 else y1, if i == 1 then z0 else z1)
				return a, b, c, if i == 1 then c0 else c1
			end)
		end
		-- Fold the side return under the hinge, overlapping the back bowl.
		local levels = { 1.106, 1.127, 1.143, 1.238, 1.442, 1.494, 1.612, 1.695 }
		F.grid(metal, HEAD, 6, #levels, false, function(t, i)
			local u = if side == 1 then t else 1 - t
			local x, y, z = plate(side * 0.39, levels[i], -0.001)
			return x - side * (0.058 * u * u - 0.008 * math.sin(math.pi * u)),
				y,
				z + u * 0.166,
				F.tint(steel, if i == 1 or i == 3 or u == 1 then 0.61 elseif i == 2 then 1.173 else 0.964)
		end)
		local shade = F.tint(steel, 0.65)
		local edge = F.tint(steel, 1.31)
		-- Rolled chin and cheek plates.
		strip(0, 0.39, 1.106, 1.127, 0.019, -0.009, shade, edge, 14)
		strip(0, 0.39, 1.127, 1.143, -0.009, 0, edge, shade, 14)
		strip(0, 0.39, 1.143, 1.238, 0, 0, shade, steel, 14)
		strip(0, 0.056, 1.238, 1.442, 0, 0, steel, steel, 2)
		strip(0.272, 0.39, 1.238, 1.442, 0, 0, steel, steel, 7)
		strip(0.056, 0.272, 1.238, 1.442, 0.028, 0.028, inside, inside, 8)
		-- Each octagonal hole has a cut wall, a burnished lip and an
		-- outer square meeting its neighbours without overlapping faces.
		for j = 0, 3 do
			for k = 0, 2 do
				F.grid(metal, HEAD, 8, 3, true, function(t, i)
					local a = t * 2 * math.pi
					local dx, dy = math.sin(a) * side, math.cos(a)
					local scale = if i == 3
						then 1 / math.max(math.abs(dx), math.abs(dy))
						elseif i == 2 then 0.542
						else 0.481
					local x, y, z = plate(
						side * (0.083 + j * 0.054 + 0.027 * scale * dx),
						1.272 + 0.068 * k + 0.034 * scale * dy,
						if i == 1 then 0.021 elseif i == 2 then -0.002 else 0
					)
					return x, y, z, if i == 1 then inside elseif i == 2 then F.tint(steel, 0.88 - 0.384 * dy) else steel
				end)
			end
		end
		strip(0, 0.39, 1.442, 1.499, 0, 0, steel, edge, 14)
		strip(0, 0.39, 1.499, 1.512, 0, 0.032, shade, inside, 14)
		strip(0, 0.39, 1.512, 1.562, 0.032, 0.032, inside, inside, 14)
		strip(0, 0.39, 1.562, 1.583, 0.032, -0.014, inside, shade, 14)
		strip(0, 0.39, 1.583, 1.609, -0.014, 0, edge, steel, 14)
		strip(0, 0.39, 1.609, 1.695, 0, 0, steel, shade, 14)
		strip(0, 0.39, 1.695, 1.721, 0, 0.089, shade, edge, 14)
		strip(0.277, 0.39, 1.494, 1.612, -0.003, -0.004, shade, steel, 7)
		strip(0, 0.042, 1.49, 1.611, -0.003, -0.004, shade, steel, 2)
		-- The raised cross ferrule reinforces the bridge and brow.
		strip(0, 0.282, 1.591, 1.61, -0.019, -0.011, rim, F.tint(rim, 0.71), 9)
		local ys = { 1.121, 1.176, 1.41, 1.494, 1.586, 1.674, 1.704 }
		local half = if great then 0.031 else 0.019
		for i = 2, #ys do
			strip(0, half, ys[i - 1], ys[i], -0.022, -0.022, rim, F.tint(rim, 0.89), 2)
			F.grid(metal, HEAD, 1, 2, false, function(t, j)
				local u = if side == 1 then t else 1 - t
				local x, y, z = plate(side * (half + 0.006 * u), ys[i + j - 2], -0.022 + 0.029 * u)
				return x, y, z, F.tint(rim, 1.08 - 0.61 * u)
			end)
		end
		for _, u in { 0.064, 0.198, 0.302 } do
			local x, y, z = plate(u * side, 1.184, -0.003)
			oval(metal, HEAD, rim, x, y, z, 0.014, 0.014, 0.013, 6)
		end
		oval(metal, HEAD, shade, 0.377 * side, 1.564, 0.009, 0.031, 0.081, 0.081)
		oval(metal, HEAD, rim, 0.399 * side, 1.564, 0.009, 0.019, 0.054, 0.054, 8)
		oval(metal, HEAD, edge, 0.416 * side, 1.564, 0.009, 0.009, 0.024, 0.024, 6)
	end
	loft(metal, HEAD, steel, 32, {
		{ 1.173, 0.321, 0.276, 0.118, 0.56 },
		{ 1.202, 0.351, 0.303, 0.109, 1.14 },
		{ 1.233, 0.358, 0.307, 0.109, 0.79 },
		{ 1.39, 0.38, 0.328, 0.091, 1 },
		{ 1.662, 0.374, 0.327, 0.077, 0.88 },
	})
end

local function plume(m: F.Mesh, steel: number, crest: number)
	local metal, cloth = F.surface(m, "Metal"), F.surface(m, "Cloth")
	loft(metal, HEAD, steel, 16, {
		{ 2.016, 0.131, 0.125, 0.042, 0.58 },
		{ 2.061, 0.116, 0.104, 0.042, 1.16 },
		{ 2.085, 0.084, 0.076, 0.042, 0.81 },
		{ 2.137, 0.067, 0.071, 0.042, 0.97 },
	})
	loft(metal, HEAD, BRASS, 16, { { 2.103, 0.079, 0.079, 0.042, 0.64 }, { 2.127, 0.083, 0.083, 0.042, 1 } })
	-- Separate curved, flattened feathers fan out from the socket.
	for j = -4, 4 do
		local spread = j * 0.25
		local height = 1.24 - 0.32 * spread ^ 2 + 0.081 * math.sin(j * 7)
		local length = 0.944 - 0.17 * spread ^ 2 + 0.088 * math.sin(j * 4)
		F.grid(cloth, HEAD, 8, 15, true, function(u, i)
			local t = (i - 1) / 14
			local a = u * math.pi * 2
			local width = 0.007 + 0.071 * math.sin(t * math.pi) ^ 0.74
			local axisY = height - 3.19 * t
			local axisZ = 1.56 * t * length + 0.22
			local offset = width * 0.53 * math.cos(a) / math.sqrt(axisY ^ 2 + axisZ ^ 2)
			local x = spread * (0.047 + 0.194 * t) + width * math.sin(a)
			local y = 2.113 + t * (height - 1.595 * t) + axisZ * offset
			local z = 0.046 + 0.78 * t * t * length + 0.22 * t - axisY * offset
			return x,
				y,
				z,
				F.tint(crest, 1 + 0.17 * math.sin(j * 11) + 0.15 * math.cos(2 * a) + 0.085 * math.cos(i * 2 + j))
		end)
	end
end

local function helmet(m: F.Mesh, id: string, steel: number, crest: number)
	local metal = F.surface(m, "Metal")
	local great = id == "great" or id == "grimwald" or id == "vorgath"
	local closed = great or id == "visor"
	local rim = if great then 0xab8950 else EDGE
	loft(metal, HEAD, steel, 40, {
		{ 1.589, 0.359, 0.394, 0.027, 0.6 },
		{ 1.62, 0.37, 0.407, 0.027, 0.97 },
		{ 1.753, 0.37, 0.408, 0.019, 1 },
		{ 1.789, 0.365, 0.404, 0.019, 0.74 },
		{ 1.816, 0.361, 0.4, 0.022, 0.96 },
		{ 1.905, 0.336, 0.359, 0.03, 1.04 },
		{ 2.012, if great then 0.31 else 0.205, if great then 0.342 else 0.223, 0.026, 0.97 },
		{ if great then 2.031 else 2.072, if great then 0.306 else 0.126, if great then 0.341 else 0.134, 0.02, 1.16 },
		{ if great then 2.048 else 2.104, if great then 0.28 else 0.039, if great then 0.324 else 0.052, 0.02, 0.91 },
	}, function(x, y, z, a)
		local ridge = math.max(0, math.cos(4 * a)) ^ 24
		return x, y, z - 0.008 * ridge * math.cos(a), 1 + ridge * 0.12
	end)
	if closed then
		visor(metal, steel, rim, great)
	elseif id == "kettle" then
		-- A turned lip, up slightly at the front to clear the eyes.
		loft(metal, HEAD, steel, 40, {
			{ 1.542, 0.552, 0.589, 0.02, 0.46 },
			{ 1.552, 0.578, 0.611, 0.02, 0.71 },
			{ 1.569, 0.584, 0.616, 0.02, 1.19 },
			{ 1.582, 0.565, 0.602, 0.02, 0.77 },
			{ 1.597, 0.544, 0.577, 0.02, 1.03 },
			{ 1.683, 0.404, 0.443, 0.02, 0.91 },
			{ 1.731, 0.364, 0.409, 0.017, 0.7 },
		}, function(x, y, z, a)
			return x, y + 0.105 * math.max(0, math.cos(a)) ^ 2 * math.clamp((1.73 - y) / 0.162, 0, 1), z, 1
		end)
	else
		loft(metal, HEAD, steel, 10, {
			{ 1.351, 0.023, 0.012, -0.419, 0.63 },
			{ 1.374, 0.035, 0.019, -0.423, 1.13 },
			{ 1.516, 0.027, 0.03, -0.401, 1 },
			{ 1.609, 0.039, 0.038, -0.379, 0.84 },
			{ 1.654, 0.071, 0.032, -0.37, 1 },
			{ 1.74, 0.094, 0.029, -0.353, 0.85 },
		})
	end
	loft(metal, HEAD, rim, 40, {
		{ 1.701, 0.376, 0.428, 0.014, 0.41 },
		{ 1.715, 0.389, 0.438, 0.014, 1.04 },
		{ 1.729, 0.385, 0.431, 0.014, 0.74 },
		{ 1.764, 0.383, 0.424, 0.018, 0.91 },
		{ 1.778, 0.385, 0.424, 0.019, 1.13 },
		{ 1.79, 0.368, 0.411, 0.019, 0.7 },
	})
	for i = 0, 11 do
		local a = i * math.pi / 6
		oval(
			metal,
			HEAD,
			if great then EDGE else BRASS,
			0.383 * math.sin(a),
			1.747,
			0.016 - 0.427 * math.cos(a),
			0.019,
			0.019,
			0.019,
			6
		)
	end
	if id == "great" then
		plume(m, steel, crest)
	elseif id == "grimwald" then
		for _, s in { -1, 1 } do
			oval(metal, HEAD, rim, s * 0.342, 1.853, 0.021, 0.117, 0.147, 0.154, 12)
			F.grid(metal, HEAD, 12, 16, true, function(t, i)
				local a, u = 2 * math.pi * t, (i - 1) / 15
				local radius = (0.128 - 0.122 * u) * (if i % 2 == 0 then 0.93 else 1)
				local x = s * (0.355 + 0.703 * u - 0.299 * u * u) + radius * math.sin(a)
				local y = 1.846 + 0.251 * u + 0.389 * u * u - s * radius * (1 - u) * math.sin(a)
				return x,
					y,
					0.024 + 0.157 * u * u - radius * math.cos(a),
					F.tint(0xbaaa8a, (0.61 + 0.38 * u) * (if i % 2 == 0 then 0.88 else 1))
			end)
		end
	elseif id == "vorgath" then
		-- One forged coronet, with tapered points rising from a shared band.
		local band = {
			{ 1.765, 0.391, 0.431, 0.68, 0 },
			{ 1.811, 0.389, 0.427, 1.1, 0 },
			{ 1.848, 0.384, 0.421, 0.84, 0.069 },
			{ 1.882, 0.394, 0.435, 1, 0.312 },
			{ 1.882, 0.368, 0.409, 1.15, 0.312 },
			{ 1.774, 0.366, 0.405, 0.57, 0 },
		}
		F.grid(metal, HEAD, 80, #band, true, function(t, i)
			local a = t * math.pi * 2
			local peak = (0.5 + 0.5 * math.cos(a * 8)) ^ 2
			local row = band[i]
			return row[2] * math.sin(a),
				row[1] + peak * row[5],
				0.019 - row[3] * math.cos(a),
				F.tint(rim, row[4] + 0.12 * peak)
		end)
		for i = 0, 7 do
			local a = i * math.pi / 4
			oval(metal, HEAD, 0x78382d, 0.39 * math.sin(a), 1.87, 0.019 - 0.431 * math.cos(a), 0.033, 0.054, 0.033, 8)
		end
	end
end

function Portrait.build(m: F.Mesh, id: string, steel: number, crest: number, beard: boolean)
	local closed = id == "great" or id == "visor" or id == "vorgath" or id == "grimwald"
	if not closed then
		face(m, id, beard)
	end
	if id == "princess" then
		braids(m)
	elseif id == "bare" then
		for _, s in { -1, 1 } do
			cord(
				F.surface(m, "Detail"),
				HEAD,
				0x842d28,
				{ s * 0.131, 1.481, -0.322 },
				{ s * 0.229, 1.424, -0.213 },
				0.016,
				0.009
			)
		end
		oval(F.surface(m, "Hair"), HEAD, 0xdab897, 0, 1.87, 0.095, 0.332, 0.213, 0.327)
		oval(F.surface(m, "Hair"), HEAD, 0xb89c82, 0, 2.074, 0.164, 0.135, 0.168, 0.132)
	elseif id == "hood" or id == "redHood" then
		hood(m, if id == "hood" then 0x372e29 else 0x742d2a, true, true, false)
	else
		hood(m, if id == "kettle" then 0x484545 else 0xb3b4b5, not closed, id == "coif", id ~= "kettle")
		if id ~= "coif" then
			helmet(m, id, steel, crest)
		end
	end
end
return Portrait
