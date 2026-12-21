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
local CREAM, RED, BLACK = 0xc9b99c, 0x842d28, 0x352f2b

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

local function mantle(m: F.Mesh, color: number, length: number)
	local cloth = F.surface(m, "Cloth")
	local function drape(t: number, u: number, offset: number): (number, number, number, number)
		local a = t * 2 - 1
		local fold = math.cos(19 * a + u * 2) + 0.45 * math.cos(34 * a - 2 * u)
		return a * (0.79 + 0.28 * u),
			0.847 - length * u - 0.23 * math.abs(a) ^ 3 + 0.04 * fold,
			0.51 + 0.44 * u + 0.082 * fold - (0.56 - 0.32 * u) * a * a + offset,
			0.86 + fold * 0.14
	end
	F.grid(cloth, CHEST, 32, 10, false, function(t, i)
		local x, y, z, k = drape(t, (i - 1) / 9, 0)
		return x, y, z, F.tint(color, k)
	end)
	F.grid(cloth, CHEST, 32, 2, false, function(t, i)
		local x, y, z, k = drape(t, 0.945 + 0.018 * i, 0.008)
		return x, y, z, F.tint(GOLD, k)
	end)
end

local function surcoat(m: F.Mesh, k: Kit)
	local cloth, metal = F.surface(m, "Cloth"), F.surface(m, "Metal")
	local lady = k.head == "princess"
	local bare = k.head == "bare"
	local steel = if k.coat == WOAD then 0x686e75 else IRON
	local w = if lady then 0.84 else 1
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
		local x = (row[2] + fold) * w * math.sin(a)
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
		for _, s in { -1, 1 } do
			for i = 0, 7 do
				stitch(
					s * (i - 4) * 0.094,
					0.23 + (i - 4) * 0.123,
					s * (i - 3) * 0.094,
					0.23 + (i - 3) * 0.123,
					0.065,
					0.065
				)
			end
		end
	end
	-- High collar and separate overlapping ridges of the gorget.
	local neck = if k.plate then metal else cloth
	local trim = if k.plate then steel else k.trim
	local radius = if lady then 0.149 else 0.173
	loft(F.surface(m, "Skin"), CHEST, 0xe9d9ca, 20, {
		{ 0.79, radius * 1.46, 0.209 },
		{ 1.04, radius * 1.076, 0.173, 0.006, 0.93 },
		{ 1.181, radius, 0.162, 0.008, 0.81 },
		{ 1.378, radius, 0.174, 0.017, 0.6 },
	})
	local c = if lady then 0.835 else 1
	loft(neck, CHEST, trim, 32, {
		{ 0.752, 0.729 * c, 0.421, 0, 0.57 },
		{ 0.802, 0.724 * c, 0.416, 0, 0.95 },
		{ 0.944, 0.398 * c, 0.316, 0.014, 0.86 },
		{ 1.015, 0.323 * c, 0.29, 0.012, 0.97 },
	})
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
	if k.plate then
		loft(metal, CHEST, steel, 26, {
			{ 0.91, 0.419, 0.393, 0, 0.69 },
			{ 0.949, 0.417, 0.393 },
			{ 1.02, 0.336, 0.34 },
			{ 1.12, 0.339, 0.335, 0, 0.87 },
		})
	end
	if lady then
		loft(cloth, HIPS, k.coat, 56, {
			{ -3.126, 1.097, 0.933, 0.094, 0.68 },
			{ -3.05, 1.079, 0.928, 0.09, 0.88 },
			{ -2.966, 1.055, 0.902, 0.084, 0.94 },
			{ -2.34, 0.9, 0.718, 0.06 },
			{ -1.47, 0.673, 0.523, 0.02 },
			{ -0.952, 0.572, 0.447 },
			{ -0.551, 0.466, 0.336 },
		}, seam)
		loft(cloth, HIPS, GOLD, 56, { { -3.035, 1.093, 0.936, 0.088 }, { -2.971, 1.073, 0.924, 0.086 } }, seam)
	else
		loft(
			if k.mail or k.plate then F.surface(m, "Mail") else cloth,
			skirt,
			if k.mail or k.plate then 0x737479 else k.coat,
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
			F.grid(cloth, skirt, 14, 9, false, function(t, i)
				local u = (i - 1) / 8
				local a = (if s == 1 then t else t - 1) * 1.15 + s * (0.096 * (1 - u) + 0.008)
				local x = (0.862 - 0.234 * u) * math.sin(a)
				local y = -1.541 + u * 0.79 + 0.043 * math.cos(a * 12) * (1 - u)
				local z = -(0.605 - 0.162 * u) * math.cos(a)
				local px, py, pz, v = seam(x, y, z, a)
				return px, py, pz, F.tint(if i == 2 or t == 0 or t == 1 then k.trim else k.coat, v)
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
		mantle(m, k.cloak, if lady then 3.86 else 3.08)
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
	local dye = if bare then 0xffefe4 elseif k.plate or k.mail then 0x85878a elseif k.coat == WOAD then CREAM else k.coat
	local w = if lady then 0.82 else 1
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
	if k.plate then
		for j = 0, 2 do
			local y = 0.161 + j * 0.145
			local width = 0.326 + j * 0.037
			local x = s * (0.976 - j * 0.036)
			loft(metal, upper, steel, 20, {
				{ y, width, width * 1.06, 0, 0.48, x },
				{ y + 0.025, width + 0.012, width * 1.06 + 0.012, 0, 1.16, x },
				{ y + 0.074, width, width * 1.06, 0, 0.94, x },
				{ y + 0.237, width * 0.82, width * 0.937, 0, 0.77, x },
			})
			oval(metal, upper, GOLD, x + s * width * 0.63, y + 0.062, -width * 0.85, 0.029, 0.027, 0.029, 6)
		end
		loft(metal, CHEST, steel, 24, {
			{ 0.498, 0.394, 0.438, 0, 0.55, 0.873 * s },
			{ 0.542, 0.41, 0.449, 0, 0.96, 0.873 * s },
			{ 0.747, 0.352, 0.393, 0, 1, 0.83 * s },
			{ 0.867, 0.265, 0.284, 0, 1.04, 0.788 * s },
			{ 0.927, 0.137, 0.169, 0, 0.94, 0.751 * s },
		})
		oval(metal, lower, steel, s * 1.099, -0.267, 0.042, 0.27, 0.211, 0.284)
	end
	local guard = if k.plate then metal else F.surface(m, "Detail")
	local leather = if k.plate then steel elseif lady then GOLD else OAK
	local x = 1.124 * s
	if not bare then
		loft(guard, sleeve, leather, 16, {
			{ -1.039, 0.181, 0.185, 0, 0.76, x },
			{ -0.983, 0.199, 0.206, 0, 1.11, x },
			{ -0.84, 0.202, 0.221, 0, 0.88, x },
			{ -0.561, 0.242, 0.27, 0, 1, x },
			{ -0.513, 0.244, 0.271, 0, 0.58, x },
		})
		for _, y in { -0.932, -0.615 } do
			local r = if y < -0.7 then 0.213 else 0.253
			loft(
				guard,
				sleeve,
				if k.plate or lady then GOLD else HIDE,
				16,
				{ { y, r, r + 0.018, 0, 0.69, x }, { y + 0.045, r + 0.005, r + 0.022, 0, 1, x } }
			)
		end
	end
	local glove = if lady or bare then F.surface(m, "Skin") else F.surface(m, "Detail")
	local tone = if lady or bare then 0xffeee0 else 0x493222
	local px = 1.14 * s
	oval(glove, hand, tone, px, -1.217, 0.046, 0.173, 0.245, 0.179, 12)
	for j = 0, 3 do
		local y = -1.123 - j * 0.081
		oval(glove, hand, F.tint(tone, 0.95 - 0.052 * j), px, y, -0.085, 0.172 - j * 0.009, 0.057, 0.121, 8)
	end
	cord(glove, hand, tone, { px - s * 0.116, -1.066, 0.057 }, { px - s * 0.105, -1.232, -0.143 }, 0.081, 0.069, 9)
	if k.plate then
		oval(metal, hand, steel, px + 0.093 * s, -1.225, 0.015, 0.105, 0.206, 0.16)
	end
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
	if k.plate then
		oval(metal, shin, tone, x, -1.983, -0.217, 0.26, 0.216, 0.153, 14)
		oval(metal, shin, GOLD, x + s * 0.222, -1.99, -0.272, 0.043, 0.046, 0.041, 7)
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
