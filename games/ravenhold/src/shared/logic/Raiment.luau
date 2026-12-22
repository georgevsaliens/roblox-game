--!strict
-- Ravenhold's fitted costumes. All looks share the same anatomical bind
-- pose. Soft tissue and cloth bridge the joints, rigid plates do not.
local F = require("./MeshForm")
local Equipment = require("./Accoutrements")
local Portrait = require("./Portrait")
local Raiment = {}
local loft, oval, cord = F.loft, F.oval, F.cord
local CHEST, HIPS = "UpperTorso", "LowerTorso"
local WOAD, GOLD, IRON, OAK, HIDE = 0x304366, 0xc39a56, 0x55585c, 0x70452d, 0x422f24
local CREAM, RED, BLACK = 0xad9e83, 0x842d28, 0x352f2b

type Kit = {
	head: string,
	coat: number,
	trim: number,
	plate: boolean?,
	mail: boolean?,
	cloak: number?,
	beard: boolean?,
	plain: boolean?,
}
local kits: { [string]: Kit } = {
	gambeson = { head = "kettle", coat = WOAD, trim = GOLD },
	mail = { head = "coif", coat = WOAD, trim = GOLD, mail = true },
	plate = { head = "visor", coat = WOAD, trim = GOLD, plate = true },
	royal_plate = { head = "great", coat = WOAD, trim = GOLD, plate = true, cloak = WOAD },
	militia = { head = "kettle", coat = WOAD, trim = CREAM, beard = true, plain = true },
	man_at_arms = { head = "nasal", coat = WOAD, trim = GOLD, mail = true, beard = true },
	raider = { head = "hood", coat = 0x5f4a39, trim = RED, beard = true, plain = true },
	archer = { head = "redHood", coat = 0x675039, trim = HIDE, beard = true, plain = true },
	spearman = { head = "nasal", coat = RED, trim = BLACK, beard = true, plain = true },
	footman = { head = "kettle", coat = BLACK, trim = RED, mail = true, beard = true },
	berserker = { head = "bare", coat = 0x73634f, trim = 0x4c3d2c, beard = true, plain = true },
	black_knight = { head = "great", plate = true, coat = RED, trim = BLACK },
	grimwald = { head = "grimwald", plate = true, coat = BLACK, trim = GOLD, cloak = RED },
	vorgath = { head = "vorgath", plate = true, coat = RED, trim = GOLD, cloak = RED },
	princess = { head = "princess", coat = 0x2d4063, trim = GOLD, cloak = CREAM },
}
kits.royal_knight = kits.royal_plate

local function spine(_: number, y: number): (string, string?, number)
	return HIPS, CHEST, math.clamp((y + 0.86) / 0.54, 0, 1)
end

local function skirt(x: number, y: number): (string, string?, number)
	return HIPS, if x < 0 then "LeftUpperLeg" else "RightUpperLeg", math.clamp((-y - 0.9) / 0.64, 0, 0.93)
end

local function seam(x: number, y: number, z: number, a: number): (number, number, number, number)
	local ripple = math.sin(14 * a + y * 0.93) + 0.44 * math.cos(23 * a - y * 2)
	local k = 1 + 0.038 * ripple
	return x * k, y, z * k, 1 + ripple * 0.106
end

local function mantle(m: F.Mesh, color: number, length: number, lady: boolean)
	local cloth, metal = F.surface(m, "Cloth"), F.surface(m, "Metal")
	local function drape(t: number, u: number, offset: number): (number, number, number, number)
		local a = t * 2 - 1
		local fold = math.cos(19 * a + u * 2) + 0.45 * math.cos(34 * a - 2 * u)
		return a * (0.888 + 0.28 * u),
			0.898 - length * u - 0.146 * math.abs(a) ^ 3 + 0.029 * fold,
			0.568 + 0.442 * u + 0.057 * fold - (0.48 - 0.25 * u) * a * a + offset,
			0.886 + fold * 0.136 - 0.16 * u ^ 6
	end
	-- Weight the upper folds to the shoulders. The two corners catch
	-- the wind independently, with a continuous blend across the hem.
	local function train(x: number, y: number): (string, string?, number)
		local u = math.clamp((0.68 - y) / length, 0, 1)
		return CHEST, if x < 0 then "LeftDrape" else "RightDrape", u * (2 - u)
	end
	for _, inside in { false, true } do
		F.grid(cloth, train, 52, 15, false, function(t, i)
			local u = (i - 1) / 14
			local x, y, z, k = drape(if inside then 1 - t else t, u, if inside then -0.009 else 0)
			local dye = if inside then F.tint(color, 0.54) elseif t == 0 or t == 1 then GOLD else color
			return x, y, z, F.tint(dye, k)
		end)
	end
	for _, edge in { 0.934, 0.973 } do
		F.grid(cloth, train, 52, 2, false, function(t, i)
			local x, y, z, k = drape(t, edge + 0.010 * (i - 1), 0.012)
			return x, y, z, F.tint(GOLD, k)
		end)
	end
	-- Roll the mantle over the shoulders to the gilt cloak pins.
	for _, s in { -1, 1 } do
		local rows = {
			{ 0.612, 0.636, -0.375, 0.123 },
			{ 0.661, 0.724, -0.327, 0.158 },
			{ 0.702, 0.909, -0.208, 0.191 },
			{ 0.682, 0.979, 0.014, 0.224 },
			{ 0.67, 0.936, 0.23, 0.22 },
			{ 0.657, 0.702, 0.358, 0.199 },
		}
		F.grid(cloth, CHEST, 14, #rows, false, function(t, i)
			local r = rows[i]
			local a = (t - 0.5) * 2
			local pleat = math.cos(10 * a + 0.4 * i)
			-- Gather the wool against the neck, inside the steel shoulder cap.
			local x = if lady then r[1] else 0.544
			local width = if lady then r[4] else r[4] * 0.48
			return s * x + a * width,
				r[2] + 0.017 * pleat - (if lady then 0.066 else 0.027) * a * a,
				r[3] + 0.047 * a * s,
				F.tint(if math.abs(a) > 0.94 then GOLD else color, 0.917 + 0.142 * pleat)
		end)
		oval(metal, CHEST, 0x795330, s * 0.581, 0.656, -0.394, 0.076, 0.076, 0.036, 14)
		oval(metal, CHEST, GOLD, s * 0.581, 0.656, -0.424, 0.062, 0.062, 0.025, 14)
		oval(metal, CHEST, 0x583828, s * 0.581, 0.656, -0.451, 0.029, 0.029, 0.012)
	end
end

local function surcoat(m: F.Mesh, k: Kit)
	local cloth, metal = F.surface(m, "Cloth"), F.surface(m, "Metal")
	local lady = k.head == "princess"
	local bare = k.head == "bare"

	local w = if lady then 0.766 else 1
	local rows = {
		{ -0.943, 0.637, 0.417, 0, 0.82 },
		{ -0.778, 0.602, 0.4, 0, 0.79 },
		{ -0.581, 0.557, 0.361, 0, 0.79 },
		{ -0.438, 0.531, 0.36, 0, 0.94 },
		{ -0.274, 0.565, 0.393, 0, 0.91 },
		{ -0.13, 0.586, 0.416, 0, 0.99 },
		{ 0.11, 0.651, 0.454, -0.013, 0.91 },
		{ 0.32, 0.69, 0.499, -0.027, 0.97 },
		{ 0.512, 0.725, 0.486, -0.022, 1.03 },
		{ 0.7, 0.771, 0.427, 0, 0.99 },
		{ 0.802, 0.69, 0.373, 0, 0.89 },
		{ 0.943, 0.343, 0.282, 0.02, 0.73 },
	}
	local function shape(a: number, i: number): (number, number, number, number)
		local row = rows[i]
		local ripple = math.cos(a * 16 + row[1] * 2.7) * 0.014 + math.cos(a * 9 - row[1] * 4) * 0.011
		local fold = if bare then 0 else ripple
		local x = (row[2] + fold) * (if lady then w + 0.135 * math.clamp(row[1] + 0.42, 0, 1) else w) * math.sin(a)
		local z = (row[4] or 0) - (row[3] + fold) * math.cos(a)
		if bare then
			local y = row[1]
			local front = math.max(0, math.cos(a))
			local sternum = math.exp(-x * x / 0.008)
			local chest = math.exp(-((math.abs(x) - 0.305) ^ 2 / 0.072 + (y - 0.404) ^ 2 / 0.043))
			local abdomen = math.exp(-((math.abs(x) - 0.142) ^ 2 / 0.018 + y * y / 0.13))
			local form = 0.091 * chest + 0.044 * abdomen - 0.034 * sternum
			return x, y, z - form * front, 0.937 + front * (form - 0.077 * sternum)
		end
		return x, row[1], z, (row[5] or 1) + fold * 4
	end
	loft(
		if bare then F.surface(m, "Skin") else cloth,
		spine,
		if bare then 0xf8eee6 else k.coat,
		40,
		rows,
		function(_, _, _, a, i)
			return shape(a, i)
		end
	)
	if not bare then
		for _, sign in { -1, 1 } do
			-- Continue the front piping down the back of the tabard.
			for _, angle in { 0.824, math.pi - 0.824 } do
				F.grid(cloth, spine, 2, #rows, false, function(t, i)
					local x, y, z, light = shape(sign * angle + (t - 0.5) * 0.054, i)
					return x * 1.026, y, z * 1.026, F.tint(k.trim, light)
				end)
			end
		end
	end
	if k == kits.gambeson or k == kits.archer or k == kits.raider then
		-- Follow the doublet from the belt up to the right shoulder. The
		-- stitch lines and brass slider face the following camera.
		local strap = F.surface(m, "Detail")
		local function back(t: number, i: number): F.Point
			local row = rows[i]
			local a = math.pi - 0.41 - row[1] * 1.05 + (t - 0.5) * 0.244
			local x, y, z = shape(a, i)
			return { x * 1.045, y, z * 1.045 + 0.012 }
		end
		F.grid(strap, spine, 6, 9, false, function(t, i)
			local p = back(t, i + 2)
			local dye = if k == kits.raider then RED else OAK
			return p[1], p[2], p[3], if t == 0 or t == 1 then HIDE else dye
		end)
		for _, edge in { 0, 1 } do
			for i = 3, 10 do
				cord(strap, spine, 0x9e7850, back(edge, i), back(edge, i + 1), 0.008)
			end
		end
		for i = 6, 7 do
			cord(metal, spine, GOLD, back(0, i), back(1, i), 0.019)
		end
		for _, edge in { 0, 1 } do
			cord(metal, spine, GOLD, back(edge, 6), back(edge, 7), 0.016)
		end
	end
	-- The chest device conforms to the curved surcoat rather than
	-- hanging from it on a rectangular patch.
	local function embroidery(x: number, y: number): F.Point
		local i = 2
		while i < #rows and rows[i][1] < y do
			i += 1
		end
		local function depth(j: number): number
			local _, _, z = shape(math.asin(math.clamp(x / (rows[j][2] * w), -1, 1)), j)
			return z
		end
		local t = (y - rows[i - 1][1]) / (rows[i][1] - rows[i - 1][1])
		return { x, y, depth(i - 1) * (1 - t) + depth(i) * t - 0.023 }
	end
	local function stitch(x: number, y: number, tx: number, ty: number, r: number, tip: number)
		cord(cloth, CHEST, k.trim, embroidery(x, y), embroidery(tx, ty), r, tip, 6)
	end
	if lady then
		for _, s in { -1, 1 } do
			stitch(s * 0.28, 0.76, s * 0.187, 0.571, 0.016, 0.017)
			stitch(s * 0.187, 0.571, 0, 0.439, 0.017, 0.022)
		end
		local p = embroidery(0, 0.43)
		oval(metal, CHEST, GOLD, 0, 0.43, p[3], 0.083, 0.111, 0.043)
		oval(metal, CHEST, 0x853131, 0, 0.43, p[3] - 0.039, 0.06, 0.079, 0.028)
	elseif not k.plain and k.coat == WOAD then
		oval(cloth, CHEST, GOLD, 0, 0.307, -0.551, 0.077, 0.158, 0.036)
		oval(cloth, CHEST, GOLD, -0.022, 0.466, -0.546, 0.075, 0.067, 0.031)
		stitch(-0.061, 0.469, -0.171, 0.45, 0.034, 0.005)
		for _, s in { -1, 1 } do
			stitch(0.01 * s, 0.326, 0.217 * s, 0.419, 0.076, 0.066)
			for j = 0, 3 do
				stitch(0.155 * s, 0.402 - 0.028 * j, s * (0.371 - 0.035 * j), 0.581 - 0.082 * j, 0.047, 0.008)
			end
			stitch(0.02 * s, 0.212, 0.091 * s, 0.035, 0.035, 0.054)
		end
	elseif not k.plain then
		-- Lay each arm of the saltire flat along the folds, with a narrow
		-- stitched border and a shadow below the crossing.
		for _, s in { -1, 1 } do
			F.grid(cloth, CHEST, 6, 23, false, function(t, i)
				local u = (i - 12) / 11
				local p = embroidery(s * 0.364 * u + 0.124 * (t - 0.5), 0.235 + 0.451 * u)
				local shade = if t == 0 or t == 1 then 0.62 else 0.954 + 0.084 * math.cos(u * 17)
				return p[1], p[2], p[3] - s * 0.004, F.tint(k.trim, shade)
			end)
		end
	end
	-- Fit the neckline under the coif. Only the gown has an exposed collar.
	local radius = if lady then 0.126 else 0.173
	loft(F.surface(m, "Skin"), CHEST, 0xe9d9ca, 20, {
		{ 0.79, radius * 1.46, 0.209 },
		{ 1.04, radius * 1.076, 0.173, 0.006, 0.93 },
		{ 1.181, radius, 0.146, 0.008, 0.65 },
		{ 1.378, radius, 0.174, 0.017, 0.6 },
	})
	if lady then
		local c = 0.878
		local trim = F.tint(k.coat, 0.79)
		loft(cloth, CHEST, trim, 32, {
			{ 0.752, 0.729 * c, 0.421, 0, 0.52 },
			{ 0.77, 0.734 * c, 0.423, 0, 1.22 },
			{ 0.802, 0.724 * c, 0.416, 0, 0.95 },
			{ 0.944, 0.398 * c, 0.316, 0.014, 0.86 },
			{ 0.979, 0.344 * c, 0.296, 0.012, 0.88 },
			{ 1.065, 0.297 * c, 0.29, 0.012, 0.97 },
		})
		loft(cloth, CHEST, k.trim, 32, { { 0.779, 0.74 * c, 0.43, 0, 0.84 }, { 0.798, 0.734 * c, 0.429 } })
		loft(
			cloth,
			CHEST,
			k.trim,
			32,
			{ { 1.032, 0.32 * c, 0.303, 0.012, 0.72 }, { 1.061, 0.31 * c, 0.302, 0.012, 1.04 } }
		)
	end
	if bare then
		-- A coarse mantle of overlapping locks over the shoulders.
		loft(cloth, CHEST, 0x544637, 36, {
			{ 0.614, 1.074, 0.503, 0, 0.64 },
			{ 0.772, 1.04, 0.544 },
			{ 0.967, 0.537, 0.41 },
			{ 1.047, 0.324, 0.328 },
		}, seam)
		for j = 1, 53 do
			local a = j * math.pi * 2 / 53
			local x, z = math.sin(a), -math.cos(a)
			local drop = 0.526 + 0.071 * math.sin(11 * a) + 0.093 * math.cos(23 * a)
			cord(
				cloth,
				CHEST,
				F.tint(0x82705a, 0.814 + math.sin(18 * a) * 0.196),
				{ 0.866 * x, 0.817, 0.47 * z },
				{ 1.119 * x, drop, 0.569 * z },
				0.106,
				0.008,
				6
			)
		end
	end
	if lady then
		loft(cloth, HIPS, k.coat, 56, {
			{ -3.126, 1.097, 0.933, 0.094, 0.68 },
			{ -3.05, 1.079, 0.928, 0.09, 0.88 },
			{ -2.966, 1.055, 0.902, 0.084, 0.94 },
			{ -2.34, 0.9, 0.718, 0.06 },
			{ -1.47, 0.673, 0.523, 0.02 },
			{ -0.952, 0.511, 0.434 },
			{ -0.551, 0.407, 0.336 },
		}, seam)
		loft(cloth, HIPS, GOLD, 56, { { -3.035, 1.093, 0.936, 0.088 }, { -2.971, 1.073, 0.924, 0.086 } }, seam)
	else
		loft(
			if k.mail or k.plate then F.surface(m, "Mail") else cloth,
			skirt,
			if k.mail or k.plate then 0xa6a7ae else k.coat,
			32,
			{
				{ -1.49, 0.83, 0.531, 0, 0.64 },
				{ -1.364, 0.805, 0.52 },
				{ -1.053, 0.732, 0.463 },
				{ -0.725, 0.612, 0.411 },
			},
			seam
		)
		for _, s in { -1, 1 } do
			local hems = { 0, 0.03, 0.046, 0.081, 0.101, 0.185, 0.31, 0.47, 0.69, 0.84, 1 }
			F.grid(cloth, skirt, 20, #hems, false, function(t, i)
				local u = hems[i]
				local a = (if s == 1 then t else t - 1) * 1.15 + s * (0.096 * (1 - u) + 0.008)
				local x = (0.862 - 0.234 * u) * math.sin(a)
				local y = -1.541 + u * 0.79 + 0.043 * math.cos(a * 12) * (1 - u)
				local z = -(0.605 - 0.162 * u) * math.cos(a)
				local px, py, pz, v = seam(x, y, z, a)
				return px, py, pz, F.tint(if i == 3 or i == 4 or t == 0 or t == 1 then k.trim else k.coat, v)
			end)
		end
	end
	local beltColor = if lady then GOLD else HIDE
	local belt = if lady then metal else F.surface(m, "Detail")
	loft(belt, spine, beltColor, 32, {
		{ -0.763, 0.653 * w, 0.459, 0, 0.54 },
		{ -0.735, 0.665 * w, 0.468 },
		{ -0.586, 0.623 * w, 0.449 },
		{
			-0.562,
			0.612 * w,
			0.435,
			0,
			0.74,
		},
	})
	for i = -5, 5 do
		local a = i * 0.266
		oval(metal, spine, GOLD, math.sin(a) * 0.649 * w, -0.66, -math.cos(a) * 0.463, 0.026, 0.027, 0.022, 6)
	end
	for _, s in { -1, 1 } do
		cord(metal, spine, GOLD, { -0.114, -0.661 + s * 0.089, -0.478 }, { 0.114, -0.661 + s * 0.089, -0.478 }, 0.016)
		cord(metal, spine, GOLD, { s * 0.114, -0.75, -0.478 }, { s * 0.114, -0.572, -0.478 }, 0.016)
	end
	if not lady then
		local leather = F.surface(m, "Detail")
		loft(leather, HIPS, OAK, 14, {
			{ -1.19, 0.119, 0.074, -0.286, 0.54, -0.587 },
			{ -1.142, 0.2, 0.135, -0.293, 0.82, -0.587 },
			{ -0.91, 0.206, 0.153, -0.306, 0.97, -0.587 },
			{ -0.726, 0.147, 0.089, -0.292, 0.73, -0.587 },
		})
		oval(leather, HIPS, HIDE, -0.587, -0.859, -0.421, 0.207, 0.129, 0.055)
		oval(metal, HIPS, GOLD, -0.587, -0.91, -0.47, 0.034, 0.034, 0.02)
	end
	if k.cloak then
		mantle(m, k.cloak, if lady then 3.86 else 3.08, lady)
	end
end

local BRONZE = 0x9f7844

-- Buckles face the outside of the limb. Bent metal frames sit over
-- the straps, with a narrow tongue and a darker leather keeper.
local function strap(m: F.Mesh, bind: F.Binding, x: number, y: number, width: number, depth: number, s: number)
	local hide, metal = F.surface(m, "Detail"), F.surface(m, "Metal")
	loft(hide, bind, HIDE, 16, {
		{ y - 0.036, width - 0.007, depth - 0.007, 0, 0.61, x },
		{ y - 0.027, width, depth, 0, 1.24, x },
		{ y + 0.029, width, depth, 0, 0.95, x },
		{ y + 0.035, width - 0.008, depth - 0.008, 0, 0.58, x },
	})
	local function at(dy: number, dz: number): F.Point
		local angle = 0.92 + dz / depth
		return { x + s * (width + 0.009) * math.sin(angle), y + dy, -(depth + 0.009) * math.cos(angle) }
	end
	for _, j in { -1, 1 } do
		cord(metal, bind, BRONZE, at(-0.044, j * 0.056), at(0.044, j * 0.056), 0.011, nil, 6)
		cord(metal, bind, BRONZE, at(j * 0.044, -0.056), at(j * 0.044, 0.056), 0.011, nil, 6)
	end
	cord(metal, bind, BRONZE, at(0, -0.055), at(0, 0.025), 0.009, 0.006, 6)
	cord(hide, bind, OAK, at(-0.038, 0.103), at(0.038, 0.103), 0.019)
end

local function handMesh(m: F.Mesh, k: Kit, s: number, hand: string, steel: number)
	local lady = k.head == "princess"
	local skin = lady or k.head == "bare"
	local glove = F.surface(m, if skin then "Skin" else "Detail")
	local dye = if skin then 0xffeee0 else 0x523529
	local metal = F.surface(m, "Metal")
	local x = 1.14 * s
	if lady then
		-- The palm rests against the skirt. Staggered fingertips turn
		-- a little inwards as each successive knuckle flexes.
		loft(glove, hand, dye, 12, {
			{ -1.297, 0.049, 0.112, 0, 0.91, x },
			{ -1.224, 0.073, 0.147, 0, 1, x },
			{ -1.133, 0.079, 0.136, 0, 0.98, x },
			{ -0.99, 0.097, 0.105, 0, 0.79, x },
		})
		for j, length in { 0.239, 0.271, 0.25, 0.193 } do
			local z = (j - 2.5) * 0.067
			local r = 0.04 - j * 0.002
			loft(glove, hand, dye, 8, {
				{ -1.25 - length, r * 0.59, r * 0.57, z * 1.17, 0.85, x - s * 0.062 },
				{ -1.228 - length, r * 0.83, r * 0.78, z * 1.17, 0.96, x - s * 0.053 },
				{ -1.25 - length * 0.55, r * 0.91, r * 0.91, z * 1.12, 1, x - s * 0.017 },
				{ -1.251, r, r, z, 0.95, x },
			})
		end
		cord(glove, hand, dye, { x, -1.13, -0.071 }, { x - 0.072 * s, -1.233, -0.151 }, 0.057, 0.039, 8)
		oval(glove, hand, dye, x - 0.082 * s, -1.266, -0.157, 0.033, 0.077, 0.036, 8)
		return
	end
	-- In hand coordinates the hilt runs along Z. Form a padded palm
	-- behind the grip, then wrap the fingers around to the thumb.
	loft(glove, hand, dye, 12, {
		{ -1.391, 0.055, 0.114, 0, 0.67, x + 0.069 * s },
		{ -1.316, 0.096, 0.172, 0, 0.87, x + 0.082 * s },
		{ -1.225, 0.102, 0.181, 0, 1, x + 0.078 * s },
		{ -1.093, 0.14, 0.153, 0, 0.96, x + 0.035 * s },
		{ -0.996, 0.151, 0.149, 0, 0.68, x },
	})
	for j = 0, 3 do
		local z = (j - 1.5) * 0.085
		local r = 0.053 - 0.003 * j
		local dark = F.tint(dye, 1 - j * 0.048)
		loft(glove, hand, dark, 8, {
			{ -1.41 + 0.008 * j, 0.064, r * 0.77, z, 0.62, x + s * 0.006 },
			{ -1.383 + 0.006 * j, 0.123, r, z, 0.92, x + s * 0.011 },
			{ -1.329, 0.156 - 0.009 * j, r, z, 1, x },
			{ -1.288, 0.127, r * 0.94, z, 0.78, x },
		})
		oval(glove, hand, dark, x - s * (0.117 - j * 0.005), -1.263 + j * 0.009, z, 0.046, 0.092, r, 8)
		if k.plate then
			oval(metal, hand, steel, x + s * 0.147, -1.316, z, 0.05, 0.059, r * 0.94, 7)
		end
	end
	cord(glove, hand, dye, { x - s * 0.064, -1.073, 0.075 }, { x - s * 0.14, -1.162, -0.072 }, 0.078, 0.062, 9)
	oval(glove, hand, dye, x - s * 0.134, -1.194, -0.083, 0.059, 0.086, 0.062, 8)
	if k.plate then
		loft(metal, hand, steel, 12, {
			{ -1.302, 0.05, 0.157, 0, 0.55, x + s * 0.139 },
			{ -1.277, 0.068, 0.177, 0, 1.19, x + s * 0.139 },
			{ -1.191, 0.072, 0.168, 0, 0.93, x + s * 0.132 },
			{ -1.071, 0.064, 0.129, 0, 0.7, x + s * 0.103 },
		})
	end
end

local function arms(m: F.Mesh, k: Kit, s: number)
	local side = if s > 0 then "Right" else "Left"
	local upper, lower, hand = side .. "UpperArm", side .. "LowerArm", side .. "Hand"
	local function sleeve(_: number, y: number): (string, string?, number)
		if y > 0.41 then
			return upper, CHEST, math.clamp((y - 0.41) * 1.49, 0, 0.76)
		end
		if y < -0.47 then
			return lower, hand, math.clamp((-y - 0.47) * 1.52, 0, 1)
		end
		return lower, upper, math.clamp((y + 0.416) / 0.45, 0, 1)
	end
	local metal, cloth = F.surface(m, "Metal"), F.surface(m, "Cloth")
	local lady = k.head == "princess"
	local bare = k.head == "bare"
	local dye = if bare then 0xffefe4 elseif k.plate or k.mail then 0xb6babe elseif k.coat == WOAD then CREAM else k.coat
	local w = if lady then 0.82 elseif k.plate then 0.9 else 1
	local rows = {
		{ -1.124, 0.153, 0.158, 0, 0.69, 1.139 * s },
		{ -0.973, 0.19, 0.194, 0, 0.97, 1.14 * s },
		{ -0.671, 0.226, 0.244, 0, 1, 1.124 * s },
		{ -0.476, 0.224, 0.243, 0, 0.91, 1.101 * s },
		{ -0.379, 0.203, 0.219, 0, 0.8, 1.094 * s },
		{ -0.278, 0.204, 0.22, 0, 0.71, 1.08 * s },
		{ -0.196, 0.22, 0.24, 0, 0.93, 1.067 * s },
		{ -0.114, 0.24, 0.23, 0, 0.83, 1.04 * s },
		{ 0.119, 0.263, 0.271, 0, 1, 1.005 * s },
		{ 0.346, 0.272, 0.287, 0, 0.81, 0.941 * s },
		{ 0.535, 0.304, 0.328, 0, 1, 0.855 * s },
		{ 0.712, 0.298, 0.313, 0, 0.95, 0.817 * s },
		{ 0.844, 0.211, 0.235, 0, 0.92, 0.772 * s },
		{ 0.88, 0.112, 0.146, 0, 0.77, 0.73 * s },
	}
	if bare then
		for _, row in rows do
			row[5] = math.max(row[5], 0.94)
		end
	end
	loft(
		if bare then F.surface(m, "Skin") elseif k.mail or k.plate then F.surface(m, "Mail") else cloth,
		sleeve,
		dye,
		16,
		rows,
		function(x, y, z, a, i)
			if k.plate then
				-- Keep the mail beneath the elbow cup even where the arm
				-- changes from upper-arm to forearm weights.
				local tuck = math.clamp((0.028 - y) / 0.193, 0, 1)
				x += (1.126 * s - x) * 0.30 * tuck
				z *= 1 - 0.29 * tuck
			end
			if not bare and y < -0.47 then
				local inset = math.clamp((-y - 0.47) * 10, 0, 1)
				x = x * (1 - 0.27 * inset) + s * 1.124 * 0.27 * inset
				z *= 1 - 0.27 * inset
			end
			if bare then
				return x, y, z, 1
			end
			local crease = 0.028 * math.cos(a * 8 + y * 4)
			return w * x + (1 - w) * s * 0.86, y, z * (w + crease), 1 + crease * 4 + 0.04 * math.cos(i * 1.7)
		end
	)
	local steel = if k.coat == WOAD then 0x71777d else IRON
	local x = 1.124 * s
	if lady then
		-- A full hanging oversleeve, drawn up around the wrist over
		-- a narrow linen cuff. Only the turned lining shows at the lip.
		loft(cloth, sleeve, k.coat, 24, {
			{ -0.953, 0.144, 0.15, 0, 0.70, x },
			{ -0.89, 0.174, 0.194, 0.023, 1, x },
			{ -0.735, 0.203, 0.242, 0.044, 0.9, x },
			{ -0.533, 0.211, 0.25, 0.051, 1, x },
			{ -0.358, 0.19, 0.221, 0.039, 0.96, x - 0.031 * s },
			{ -0.239, 0.143, 0.164, 0, 0.63, x - 0.059 * s },
		}, function(px, y, z, a, i)
			local fold = math.sin(a * 8 + y * 4)
			local drape = math.max(0, -math.cos(a)) ^ 3
			return px, y - drape * (0.168 - 0.019 * i), z + 0.054 * drape + 0.009 * fold, 1 + 0.087 * fold
		end)
		loft(cloth, sleeve, CREAM, 18, {
			{ -1.105, 0.129, 0.133, 0, 0.74, x },
			{ -1.079, 0.14, 0.149, 0, 1, x },
			{ -0.937, 0.151, 0.165, 0, 0.94, x },
			{ -0.893, 0.143, 0.14, 0, 0.5, x },
		})
		loft(metal, sleeve, BRONZE, 18, {
			{ -1.038, 0.144, 0.158, 0, 0.74, x },
			{ -1.026, 0.153, 0.162, 0, 1.33, x },
			{ -0.989, 0.151, 0.163, 0, 0.91, x },
			{ -0.981, 0.152, 0.165, 0, 1.23, x },
		})
		handMesh(m, k, s, hand, steel)
		return
	end
	if k.plate then
		-- Tuck the inner half of each lame up under the armpit.
		-- Paired sliding rivets run down the front and back.
		local function scallop(px: number, y: number, z: number, a: number): (number, number, number, number)
			local outer = s * math.sin(a)
			local cut = 0.102 * math.min(0, outer) ^ 2 - 0.031 * math.max(0, outer) ^ 3
			local inset = math.clamp((y - 0.48) * 8, 0, 1) * 0.13
			return px - (px - s * 0.855) * inset, y + cut, z * (1 - inset), 1 + 0.04 * math.cos(6 * a)
		end
		for j = 0, 2 do
			local y = 0.125 + j * 0.142
			local r = 0.278 + j * 0.031
			local cx = s * (0.986 - j * 0.038)
			loft(metal, upper, steel, 20, {
				{ y, r - 0.015, r * 1.06 - 0.016, 0, 0.36, cx },
				{ y + 0.016, r + 0.008, r * 1.06 + 0.009, 0, 1.26, cx },
				{ y + 0.039, r + 0.005, r * 1.06 + 0.008, 0, 0.81, cx },
				{ y + 0.051, r, r * 1.06, 0, 0.65, cx },
				{ y + 0.079, r, r * 1.06, 0, 1.04, cx },
				{ y + 0.209, r * 0.89, r * 0.97, 0, 0.58, cx },
			}, scallop)
			if j == 0 then
				-- Fine chased border on the exposed lower rim. Alternate
				-- catches of light mark the diagonal tool cuts.
				F.grid(metal, upper, 48, 2, false, function(t, i)
					local a = s * math.pi / 2 + (t - 0.5) * 2.86
					local px = cx + (r + 0.009) * math.sin(a)
					local z = -(r * 1.06 + 0.012) * math.cos(a)
					local _, py = scallop(px, y + 0.023 + (i - 1) * 0.018, z, a)
					return px, py, z, F.tint(BRONZE, 0.88 + 0.28 * math.cos(t * 48 * math.pi + (i - 1) * 1.7))
				end)
			end
			for _, sign in { -1, 1 } do
				oval(metal, upper, BRONZE, cx + s * r * 0.652, y + 0.078, sign * r * 0.806, 0.026, 0.026, 0.025, 6)
			end
		end
		loft(metal, CHEST, steel, 24, {
			{ 0.495, 0.395, 0.44, 0, 0.39, 0.873 * s },
			{ 0.514, 0.42, 0.46, 0, 1.21, 0.873 * s },
			{ 0.537, 0.415, 0.454, 0, 0.68, 0.872 * s },
			{ 0.558, 0.41, 0.451, 0, 0.92, 0.872 * s },
			{ 0.69, 0.389, 0.429, 0, 0.99, 0.854 * s },
			{ 0.808, 0.338, 0.359, 0, 1, 0.816 * s },
			{ 0.897, 0.248, 0.278, 0, 1.03, 0.774 * s },
			{ 0.925, 0.134, 0.163, 0, 0.8, 0.752 * s },
		}, scallop)
		-- Swept fan on the outside of the elbow.
		loft(metal, sleeve, steel, 16, {
			{ -0.497, 0.202, 0.217, 0, 0.63, x },
			{ -0.43, 0.239, 0.25, 0.021, 0.96, x },
			{ -0.325, 0.261, 0.295, 0.049, 0.86, x },
			{ -0.281, 0.282, 0.32, 0.06, 1.2, x },
			{ -0.224, 0.259, 0.275, 0.046, 0.96, x },
			{ -0.124, 0.235, 0.248, 0, 0.74, x - 0.041 * s },
		})
		oval(metal, sleeve, BRONZE, x + s * 0.272, -0.283, 0.06, 0.031, 0.037, 0.037, 7)
	end
	if not bare then
		local guard = if k.plate then metal else F.surface(m, "Detail")
		loft(guard, sleeve, if k.plate then steel else 0x62402b, 20, {
			{ -1.094, 0.174, 0.177, 0, 0.64, x },
			{ -1.06, 0.201, 0.21, 0, 1.18, x },
			{ -1.028, 0.186, 0.195, 0, 0.72, x },
			{ -0.958, 0.185, 0.2, 0, 1, x },
			{ -0.84, 0.198, 0.212, 0, 0.89, x },
			{ -0.668, 0.227, 0.248, 0, 0.98, x },
			{ -0.547, 0.244, 0.27, 0, 0.87, x },
			{ -0.522, 0.253, 0.282, 0, 1.16, x },
			{ -0.493, 0.239, 0.263, 0, 0.51, x },
		})
		strap(m, sleeve, x, -0.91, 0.208, 0.223, s)
		strap(m, sleeve, x, -0.606, 0.254, 0.281, s)
	end
	handMesh(m, k, s, hand, steel)
end

local function leg(m: F.Mesh, k: Kit, s: number)
	local side = if s > 0 then "Right" else "Left"
	local thigh, shin, foot = side .. "UpperLeg", side .. "LowerLeg", side .. "Foot"
	local function hose(_: number, y: number): (string, string?, number)
		return thigh, shin, math.clamp((-y - 1.73) / 0.48, 0, 1)
	end
	local leather, metal = F.surface(m, "Detail"), F.surface(m, "Metal")
	local x = 0.406 * s
	loft(F.surface(m, "Cloth"), hose, 0x4b4036, 18, {
		{ -2.256, 0.176, 0.186, 0, 0.71, x },
		{ -2.132, 0.226, 0.232, 0.01, 0.84, x },
		{ -2.001, 0.223, 0.263, -0.015, 0.95, x },
		{ -1.87, 0.246, 0.259, 0, 0.93, x },
		{ -1.49, 0.28, 0.31, 0, 1, 0.371 * s },
		{ -1.17, 0.325, 0.344, 0, 0.68, 0.333 * s },
		{ -0.894, 0.284, 0.297, 0, 0.65, 0.321 * s },
	})
	local mat = if k.plate then metal else leather
	local tone = if k.plate then (if k.coat == WOAD then 0x696e74 else IRON) else 0x4d3728
	local function boot(_: number, y: number): (string, string?, number)
		return shin, foot, math.clamp((-y - 2.38) / 0.51, 0, 1)
	end
	loft(mat, boot, tone, 18, {
		{ -2.973, 0.193, 0.209, 0, 0.68, x },
		{ -2.848, 0.206, 0.226, 0, 0.99, x },
		{ -2.775, 0.197, 0.215, 0, 0.86, x },
		{ -2.633, 0.208, 0.235, 0.016, 0.95, x },
		{ -2.356, 0.26, 0.295, 0.03, 1, x },
		{ -2.182, 0.254, 0.263, 0, 0.87, x },
		{ -2.139, 0.278, 0.282, 0, 1.1, x },
		{ -2.079, 0.274, 0.285, 0, 0.89, x },
	})
	strap(m, boot, x, -2.251, 0.286, 0.306, s)
	strap(m, boot, x, -2.696, 0.222, 0.248, s)
	if k.plate then
		-- The poleyn follows the knee. Roll its edges in over the upper
		-- greave, with a raised centre crease and a wing on the outer side.
		local function ridge(px: number, y: number, z: number, a: number): (number, number, number, number)
			local crease = math.max(0, math.cos(a)) ^ 19
			return px, y, z - 0.03 * crease, 1 + 0.11 * crease
		end
		loft(metal, hose, tone, 20, {
			{ -2.183, 0.243, 0.234, -0.046, 0.51, x },
			{ -2.158, 0.283, 0.275, -0.05, 1.21, x },
			{ -2.14, 0.276, 0.254, -0.063, 0.81, x },
			{ -2.043, 0.288, 0.266, -0.087, 0.92, x },
			{ -1.977, 0.294, 0.277, -0.091, 1.06, x },
			{ -1.892, 0.268, 0.26, -0.057, 0.95, x },
			{ -1.851, 0.273, 0.266, -0.036, 1.19, x },
			{ -1.837, 0.247, 0.24, -0.028, 0.69, x },
		}, ridge)
		oval(metal, hose, tone, x + s * 0.265, -1.984, -0.024, 0.058, 0.139, 0.229, 10)
		oval(metal, hose, BRONZE, x + s * 0.316, -1.987, -0.087, 0.026, 0.035, 0.036, 7)
	end
	-- Raised instep, narrow heel and long, slightly squared toe.
	local function toe(px: number, y: number, z: number, a: number): (number, number, number, number)
		local w = 1 + 0.085 * math.cos(a)
		return x + (px - x) * w, y, z, 1
	end
	loft(
		leather,
		foot,
		0x281f19,
		20,
		{ { -3.12, 0.197, 0.417, -0.193, 0.77, x }, { -3.057, 0.213, 0.437, -0.193, 1, x } },
		toe
	)
	loft(mat, foot, tone, 20, {
		{ -3.064, 0.213, 0.436, -0.193, 0.71, x },
		{ -2.989, 0.21, 0.421, -0.187, 1, x },
		{ -2.938, 0.201, 0.361, -0.132, 1, x },
		{ -2.832, 0.179, 0.205, -0.008, 0.93, x },
		{ -2.774, 0.165, 0.178, 0, 0.59, x },
	}, toe)
end

function Raiment.build(id: string): F.Mesh
	local k = kits[id]
	assert(k, "Unknown Ravenhold costume " .. id)
	local mesh: F.Mesh = {}
	surcoat(mesh, k)
	for _, side in { -1, 1 } do
		arms(mesh, k, side)
		if id ~= "princess" then
			leg(mesh, k, side)
		end
	end
	Portrait.build(mesh, k.head, if k.coat == WOAD then 0x666b72 else IRON, k.coat, k.beard == true)
	Equipment.build(mesh, id)
	return mesh
end
return Raiment
