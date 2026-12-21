--!strict
-- The head is modelled about the centre of the cranium. All face features,
-- hair and helmet plates share the Head bone. The skin and hair surfaces
-- carry relative colours so a single mesh fits the whole range of NPCs.
local F = require("./MeshForm")
local Portrait = {}
local loft, oval, cord = F.loft, F.oval, F.cord
local HEAD = "Head"
local BRASS, EDGE = 0xc49a56, 0x989791

local function face(m: F.Mesh, lady: boolean, beard: boolean)
	local skin = F.surface(m, "Skin")
	local hair = F.surface(m, "Hair")
	local features = F.surface(m, "Detail")
	local jaw = if lady then 0.9 else 1
	-- Chin, jaw, cheekbone, orbital shelf, brow, temples and vault.
	loft(skin, HEAD, 0xfff8f1, 40, {
		{ 1.166, 0.077, 0.108, -0.182, 0.59 },
		{ 1.195, 0.142, 0.185, -0.135, 0.89 },
		{ 1.238, 0.201 * jaw, 0.235, -0.083, 0.97 },
		{ 1.31, 0.247 * jaw, 0.273, -0.042, 0.94 },
		{ 1.385, 0.274 * jaw, 0.302, -0.013, 0.98 },
		{ 1.46, 0.29, 0.329, 0.006, 0.99 },
		{ 1.514, 0.3, 0.34, 0.024, 1 },
		{ 1.56, 0.299, 0.329, 0.027, 0.86 },
		{ 1.6, 0.304, 0.341, 0.02, 0.96 },
		{ 1.648, 0.305, 0.357, 0.012, 1 },
		{ 1.72, 0.31, 0.358, 0.02, 0.96 },
		{ 1.81, 0.301, 0.342, 0.039, 0.91 },
		{ 1.9, 0.261, 0.288, 0.04, 0.86 },
		{ 1.971, 0.152, 0.19, 0.04, 0.85 },
		{ 1.99, 0.06, 0.09, 0.04, 0.8 },
	}, function(x, y, z, a)
		local side = math.abs(x)
		local front = math.max(0, math.cos(a))
		local cheek = math.exp(-((side - 0.168) ^ 2 / 0.004 + (y - 1.475) ^ 2 / 0.005))
		local orbit = math.exp(-((side - 0.127) ^ 2 / 0.003 + (y - 1.56) ^ 2 / 0.002))
		local lip = math.exp(-(x * x / 0.009 + (y - 1.32) ^ 2 / 0.002))
		return x, y, z - front * (0.036 * cheek - 0.017 * orbit + 0.016 * lip), 1 - 0.13 * orbit - 0.035 * cheek
	end)
	local nose = if lady then 0.88 else 1
	loft(skin, HEAD, 0xffeee4, 12, {
		{ 1.387, 0.026, 0.021, -0.319, 0.62 },
		{ 1.41, 0.055, 0.049 * nose, -0.334, 0.89 },
		{ 1.44, 0.046, 0.066 * nose, -0.336, 1 },
		{ 1.487, 0.033, 0.048 * nose, -0.328, 0.98 },
		{ 1.57, 0.036, 0.032, -0.311, 0.91 },
		{ 1.63, 0.046, 0.02, -0.317, 0.92 },
	})
	for _, s in { -1, 1 } do
		oval(skin, HEAD, 0xf9ded0, s * 0.289, 1.466, 0.012, 0.052, 0.098, 0.068)
		oval(skin, HEAD, 0xcaa69c, s * 0.324, 1.463, -0.016, 0.018, 0.054, 0.024, 8)
		oval(skin, HEAD, 0xffe2cf, s * 0.043, 1.412, -0.333, 0.034, 0.023, 0.028, 8)
		oval(features, HEAD, 0x54362d, s * 0.037, 1.401, -0.358, 0.016, 0.008, 0.008, 7)
		-- Eyelids have a shallow almond-shaped opening. The outer
		-- corners turn back with the cheek, clear of the temples.
		local function lid(t: number, upper: boolean): F.Point
			local x = 0.061 + t * 0.133
			local bulge = math.max(0.05, math.sin(math.pi * t))
			return {
				s * x,
				1.541 + 0.01 * t + (if upper then 0.024 else -0.016) * bulge,
				-0.309 + 0.067 * t - 0.026 * bulge,
			}
		end
		F.grid(features, HEAD, 10, 2, false, function(u, i)
			local p = lid(if s == 1 then u else 1 - u, i == 2)
			return p[1], p[2], p[3], 0xc6b9a6
		end)
		oval(features, HEAD, if lady then 0x415c58 else 0x503e2b, s * 0.124, 1.548, -0.303, 0.021, 0.021, 0.011, 10)
		oval(features, HEAD, 0x211d1c, s * 0.124, 1.548, -0.312, 0.011, 0.014, 0.005, 8)
		oval(features, HEAD, 0xf6edda, s * 0.124 - 0.006, 1.554, -0.317, 0.004, 0.004, 0.003, 6)
		for i = 0, 4 do
			cord(features, HEAD, 0x53382f, lid(i / 5, true), lid((i + 1) / 5, true), 0.006, 0.005, 5)
		end
		local h = if lady then 0.012 else 0.021
		cord(
			hair,
			HEAD,
			0x9e8773,
			{ s * 0.045, 1.603, -0.327 },
			{ s * 0.144, if lady then 1.614 else 1.624, -0.3 },
			h,
			h * 0.9
		)
		cord(
			hair,
			HEAD,
			0x9e8773,
			{ s * 0.144, if lady then 1.614 else 1.624, -0.3 },
			{ s * 0.224, 1.603, -0.232 },
			h * 0.9,
			0.003
		)
		cord(
			skin,
			HEAD,
			if lady then 0xea928c else 0xe0bcae,
			{ 0, 1.331, -0.335 },
			{ s * 0.041, 1.338, -0.33 },
			0.012,
			0.013
		)
		cord(
			skin,
			HEAD,
			if lady then 0xe29587 else 0xe0bcae,
			{ s * 0.041, 1.338, -0.33 },
			{ s * 0.105, if lady then 1.337 else 1.321, -0.301 },
			0.014,
			0.004
		)
		cord(
			features,
			HEAD,
			0x683f38,
			{ 0, 1.322, -0.343 },
			{ s * 0.104, if lady then 1.337 else 1.321, -0.304 },
			0.005,
			0.003
		)
	end
	oval(skin, HEAD, if lady then 0xf6b2aa else 0xe0bcae, 0, 1.307, -0.322, 0.078, 0.014, 0.018)
	if beard then
		loft(hair, HEAD, 0xad9983, 28, {
			{ 1.058, 0.064, 0.07, -0.217, 0.64 },
			{ 1.129, 0.169, 0.152, -0.178, 0.84 },
			{ 1.24, 0.243, 0.228, -0.11, 1 },
			{ 1.305, 0.267, 0.267, -0.049, 0.93 },
			{ 1.366, 0.272, 0.289, -0.008, 0.95 },
		}, function(x, y, z, a)
			local ridge = math.sin(19 * a + y * 6)
			return x, y + 0.064 * math.abs(math.sin(a)) + 0.014 * ridge, z + 0.008 * ridge, 1 + 0.13 * ridge
		end)
		for _, s in { -1, 1 } do
			cord(hair, HEAD, 0xe2ceb4, { s * 0.012, 1.365, -0.334 }, { s * 0.149, 1.319, -0.292 }, 0.029, 0.046)
			cord(hair, HEAD, 0xc7ad93, { s * 0.149, 1.32, -0.292 }, { s * 0.185, 1.201, -0.243 }, 0.045, 0.009)
		end
	end
end

local function braids(m: F.Mesh)
	local hair, metal = F.surface(m, "Hair"), F.surface(m, "Metal")
	loft(hair, HEAD, 0xe8c09a, 36, {
		{ 1.01, 0.3, 0.19, 0.223, 0.55 },
		{ 1.255, 0.355, 0.27, 0.162, 0.72 },
		{ 1.54, 0.341, 0.345, 0.092, 0.83 },
		{ 1.8, 0.346, 0.39, 0.036, 0.94 },
		{ 1.936, 0.295, 0.301, 0.052, 0.94 },
		{ 2.013, 0.139, 0.168, 0.063, 0.95 },
		{ 2.032, 0.04, 0.052, 0.057, 0.9 },
	}, function(x, y, z, a, i)
		local hairline = math.max(0, math.cos(a)) ^ 1.3
		return x,
			y + math.max(0, 1.79 - y) * hairline,
			z - (if i < 4 then 0.23 * hairline else 0),
			1 + 0.1 * math.sin(17 * a + 4 * y)
	end)
	for _, s in { -1, 1 } do
		for j = 0, 2 do
			local function p(i: number): F.Point
				local phase = i * 1.33 + j * math.pi * 2 / 3
				return {
					s * (0.322 + 0.026 * math.cos(phase) + 0.043 * math.sin(i * 0.22)),
					1.76 - 0.061 * i,
					0.008 + 0.036 * math.sin(phase) + 0.011 * i,
				}
			end
			for i = 0, 17 do
				cord(
					hair,
					HEAD,
					if j == 1 then 0xffdfbd else 0xc5a487,
					p(i),
					p(i + 1),
					0.061 - i * 0.0019,
					0.06 - i * 0.0019
				)
			end
		end
	end
	loft(metal, HEAD, BRASS, 36, {
		{ 1.71, 0.386, 0.424, 0.036, 0.68 },
		{ 1.724, 0.398, 0.434, 0.036, 1.18 },
		{ 1.774, 0.398, 0.434, 0.036, 1 },
		{
			1.79,
			0.389,
			0.426,
			0.036,
			0.75,
		},
	})
	oval(metal, HEAD, BRASS, 0, 1.725, -0.402, 0.064, 0.079, 0.036)
	oval(metal, HEAD, 0x234c61, 0, 1.725, -0.43, 0.043, 0.055, 0.019)
end

local function hood(m: F.Mesh, color: number, open: boolean, cap: boolean, mail: boolean)
	local cloth = F.surface(m, if mail then "Mail" else "Cloth")
	local rows = {
		{ 0.92, 0.485, 0.446, 0.035, 0.68, 0.29 },
		{ 1.085, 0.448, 0.414, 0.032, 0.84, 0.32 },
		{ 1.27, 0.38, 0.419, 0.037, 0.97, 0.78 },
		{ 1.53, 0.359, 0.415, 0.034, 0.95, 0.875 },
		{ 1.709, 0.356, 0.413, 0.018, 0.88, 0.74 },
		{ 1.761, 0.363, 0.446, 0.02, 0.99, 0.295 },
	}
	-- End the coif inside the steel, including the back of the helmet.
	if not open then
		rows[3] = { 1.248, 0.314, 0.338, 0.043, 0.69, 0 }
	elseif not cap then
		rows[5] = { 1.627, 0.323, 0.368, 0.028, 0.74, 0.86 }
	end
	F.grid(cloth, HEAD, 28, if cap then #rows elseif open then 5 else 3, not open, function(t, i)
		local row = rows[i]
		local endAngle = if open then row[6] else 0
		local a = endAngle + t * (math.pi * 2 - endAngle * 2)
		local fold = math.sin(a * 13 + i * 0.7)
		return row[2] * math.sin(a),
			row[1],
			row[4] - (row[3] + 0.012 * fold) * math.cos(a),
			F.tint(color, row[5] + 0.07 * fold)
	end)
	if cap then
		loft(cloth, HEAD, color, 32, {
			{ 1.723, 0.365, 0.45, 0.02, 0.73 },
			{ 1.777, 0.371, 0.46, 0.02, 1 },
			{ 1.896, 0.33, 0.377, 0.045, 1 },
			{ 2.016, 0.205, 0.22, 0.047, 0.93 },
			{ 2.057, 0.052, 0.06, 0.024, 0.82 },
		})
	end
end

local function helmet(m: F.Mesh, id: string, steel: number, crest: number)
	local metal = F.surface(m, "Metal")
	local great = id == "great" or id == "grimwald" or id == "vorgath"
	local closed = great or id == "visor"
	local rim = if great then BRASS else EDGE
	loft(metal, HEAD, steel, 32, {
		{ 1.589, 0.359, 0.394, 0.027, 0.6 },
		{ 1.62, 0.37, 0.407, 0.027, 0.97 },
		{ 1.753, 0.37, 0.408, 0.019, 1 },
		{ 1.905, 0.336, 0.359, 0.03, 1.04 },
		{ 2.018, if great then 0.304 else 0.205, if great then 0.342 else 0.223, 0.026, 0.95 },
		{ if great then 2.048 else 2.097, if great then 0.285 else 0.045, if great then 0.324 else 0.052, 0.02, 1.1 },
	})
	if closed then
		local reach = if great then 0.486 else 0.56
		local function plate(x: number, y: number): number
			return -reach + math.abs(x) * 0.403 + 0.45 * x * x + (if great then 0 else math.abs(y - 1.41) * 0.49)
		end
		local rows = { 1.135, 1.169, 1.304, 1.411, 1.503, 1.579, 1.658, 1.692 }
		F.grid(metal, HEAD, 32, #rows, false, function(t, i)
			local a = (t - 0.5) * math.pi
			local x, y = 0.373 * math.sin(a), rows[i]
			local z = plate(x, y) + 0.278 * (1 - math.cos(a)) ^ 4
			local tint = if i == 1 or i == 5 or i == 7 then 0.76 else 1
			return x, y + 0.081 * (1 - math.cos(a)), z, F.tint(steel, tint)
		end)
		loft(metal, HEAD, steel, 24, {
			{ 1.172, 0.314, 0.274, 0.118, 0.63 },
			{ 1.28, 0.379, 0.32, 0.094, 0.86 },
			{ 1.662, 0.37, 0.359, 0.049, 0.97 },
		})
		for _, s in { -1, 1 } do
			for i = 0, 5 do
				local x1, x2 = s * (0.043 + i * 0.039), s * (0.043 + (i + 1) * 0.039)
				for _, y in { 1.548, 1.61 } do
					local function p(x: number): F.Point
						return { x, y + 0.14 * x * x, plate(x, y) - 0.012 }
					end
					cord(metal, HEAD, if y < 1.6 then 0x100f10 else rim, p(x1), p(x2), if y < 1.6 then 0.026 else 0.015)
				end
			end
			for j = 0, 3 do
				local x = s * (0.085 + j * 0.051)
				for _, y in { 1.305, 1.361, 1.417 } do
					oval(metal, HEAD, 0x191717, x, y, plate(x, y) - 0.008, 0.013, 0.018, 0.014, 6)
				end
			end
			oval(metal, HEAD, rim, s * 0.372, 1.573, 0.008, 0.029, 0.071, 0.071)
		end
		for i = 1, #rows - 1 do
			local y, h = rows[i], rows[i + 1]
			cord(metal, HEAD, rim, { 0, y, plate(0, y) - 0.01 }, { 0, h, plate(0, h) - 0.01 }, 0.027, 0.027, 8)
		end
	elseif id == "kettle" then
		loft(metal, HEAD, steel, 36, {
			{ 1.57, 0.576, 0.612, 0.002, 0.49 },
			{ 1.605, 0.587, 0.623, 0.002, 1.05 },
			{ 1.734, 0.365, 0.415, 0.016, 0.94 },
		})
	else
		cord(metal, HEAD, steel, { 0, 1.678, -0.389 }, { 0, 1.367, -0.42 }, 0.043, 0.024)
	end
	loft(metal, HEAD, rim, 36, {
		{ 1.714, 0.37, 0.412, 0.019, 0.57 },
		{ 1.724, 0.383, 0.425, 0.019, 1 },
		{ 1.768, 0.381, 0.421, 0.019, 0.97 },
		{
			1.779,
			0.369,
			0.412,
			0.019,
			0.69,
		},
	})
	for i = 0, 11 do
		local a = i * math.pi / 6
		oval(metal, HEAD, BRASS, 0.381 * math.sin(a), 1.747, 0.019 - 0.422 * math.cos(a), 0.021, 0.021, 0.021, 6)
	end
	if id == "great" then
		local cloth = F.surface(m, "Cloth")
		for i = 0, 4 do
			local x = (i - 2) * 0.041
			local function tip(t: number): F.Point
				return { x * t * 1.7, 2.03 + 1.35 * t - 1.49 * t * t - 0.016 * i, t * 0.87 + 0.042 * i }
			end
			for j = 0, 8 do
				cord(
					cloth,
					HEAD,
					F.tint(crest, 1.22 - 0.095 * i),
					tip(j / 9),
					tip((j + 1) / 9),
					0.055 - j * 0.004,
					0.052 - j * 0.004
				)
			end
		end
	elseif id == "grimwald" then
		for _, s in { -1, 1 } do
			cord(metal, HEAD, 0xc5af85, { s * 0.28, 1.833, 0 }, { s * 0.64, 2.04, 0.05 }, 0.152, 0.084)
			cord(metal, HEAD, 0xbfa57c, { s * 0.64, 2.04, 0.05 }, { s * 0.75, 2.467, 0.153 }, 0.084, 0.009)
		end
	elseif id == "vorgath" then
		for i = 0, 7 do
			local a = i * math.pi / 4
			cord(
				metal,
				HEAD,
				BRASS,
				{ 0.352 * math.sin(a), 1.761, -0.39 * math.cos(a) },
				{ 0.391 * math.sin(a), 2.162, -0.439 * math.cos(a) },
				0.078,
				0.008
			)
		end
	end
end

function Portrait.build(m: F.Mesh, id: string, steel: number, crest: number, beard: boolean)
	local closed = id == "great" or id == "visor" or id == "vorgath" or id == "grimwald"
	if not closed then
		face(m, id == "princess", beard)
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
		hood(m, if id == "kettle" then 0x484545 else 0x838383, not closed, id == "coif", id ~= "kettle")
		if id ~= "coif" then
			helmet(m, id, steel, crest)
		end
	end
end
return Portrait
