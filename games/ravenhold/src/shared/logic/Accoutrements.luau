--!strict
-- Equipment that lies against the fitted clothing. Hand weapons remain
-- welded to the R15 grips so attacks share their existing animation.
local F = require("./MeshForm")
local Equipment = {}
local ARM, HIPS, CHEST = "LeftLowerArm", "LowerTorso", "UpperTorso"
local OAK, LEATHER, IRON, BRASS = 0x624434, 0x4e3426, 0x646367, 0xb99458
local cord, oval = F.cord, F.oval

local function shield(m: F.Mesh, kite: boolean, guard: boolean)
	local metal, wood = F.surface(m, "Metal"), F.surface(m, "Detail")
	local trim = if guard then BRASS else 0x872d24
	local paint = if guard then 0x2b3956 else 0x332f2e
	-- Dish the board around the forearm. Face it slightly into the
	-- oncoming blow so the painted field reads from the front.
	local function at(u: number, y: number, dz: number): F.Point
		local d = 0.54 + dz - 0.139 * u * u
		return { -1.118 - 0.848 * d + 0.53 * u, y - 0.626, -0.086 - 0.53 * d - 0.848 * u }
	end
	local rows = 24
	local function section(i: number): (number, number)
		local a = math.pi * (0.012 + 0.976 * i / rows)
		if kite then
			local y = -0.149 - 1.297 * math.cos(a)
			return y, if y < 0.49 then 0.876 * (0.5 - 0.5 * math.cos(a)) ^ 0.655 else 0.84 * math.sin(a)
		end
		return -1.055 * math.cos(a), 1.055 * math.sin(a)
	end
	for _, face in { -1, 1 } do
		F.grid(wood, ARM, 54, rows + 1, false, function(t, i)
			local y, w = section(i - 1)
			local u = (2 * t - 1) * w * face
			local p = at(u, y, face * 0.047)
			local grain = 0.931 + 0.069 * math.cos(u * 33) + 0.057 * math.sin(u * 15 + y * 0.6)
			-- Grain under the paint, worn at the rim and along the boards.
			local knot = math.sin(u * 66 + 0.7 * math.sin(3 * y))
			grain += 0.046 * knot - 0.184 * math.cos(u * 12) ^ 12
			if face > 0 and math.abs(2 * t - 1) > 0.875 and math.sin(i * 7 + t * 51) > 0.74 then
				return p[1], p[2], p[3], F.tint(OAK, grain)
			end
			return p[1], p[2], p[3], F.tint(if face > 0 then paint else OAK, grain)
		end)
		for i = 0, rows - 1 do
			local y, w = section(i)
			local y2, w2 = section(i + 1)
			local a, b = at(w * face, y, 0), at(w2 * face, y2, 0)
			cord(metal, ARM, IRON, a, b, 0.063, 0.064, 8)
			if i % 2 == 1 then
				local p = at(face * w * 0.89, y * 0.91, 0.062)
				oval(metal, ARM, BRASS, p[1], p[2], p[3], 0.032, 0.032, 0.032, 6)
			end
		end
		-- Two fitted enarmes around the sleeve.
		local y = face * 0.224
		cord(wood, ARM, LEATHER, at(-0.21, y, -0.05), at(-0.18, y, -0.59), 0.06)
		cord(wood, ARM, LEATHER, at(0.21, y, -0.05), at(0.18, y, -0.59), 0.06)
		if not kite or face == 1 then
			for j = 0, 1 do
				F.grid(wood, ARM, 38, 2, false, function(t, i)
					local u = (t - 0.5) * 1.39
					local h = if kite then 0.49 - 0.68 * math.abs(u) - j * 0.232 else face * u
					local p = at(u, h + (i - 1.5) * 0.115, 0.056 + face * 0.002)
					return p[1],
						p[2],
						p[3],
						F.tint(trim, 0.94 - 0.18 * math.cos(u * 12) ^ 12 + 0.052 * math.sin(u * 66))
				end)
				if not kite then
					break
				end
			end
		end
	end
	for _, i in { 0, rows } do
		local y, w = section(i)
		cord(metal, ARM, IRON, at(-w, y, 0), at(w, y, 0), 0.062)
	end
	if not kite then
		local p = at(0, 0, 0.059)
		oval(metal, ARM, IRON, p[1], p[2], p[3], 0.255, 0.282, 0.282, 16)
	end
end

local function scabbard(m: F.Mesh)
	local hide, metal = F.surface(m, "Detail"), F.surface(m, "Metal")
	local function at(t: number): F.Point
		return { -0.697 - t * 0.181, -0.667 - 1.788 * t, 0.131 + 0.978 * t }
	end
	cord(hide, HIPS, LEATHER, at(0), at(1), 0.157, 0.112, 12)
	cord(metal, HIPS, IRON, at(-0.012), at(0.06), 0.173, 0.17, 12)
	cord(metal, HIPS, BRASS, at(0.935), at(1.029), 0.124, 0.088, 12)
	cord(hide, HIPS, OAK, { -0.484, -0.622, -0.23 }, at(0.076), 0.064)
end

local function quiver(m: F.Mesh)
	local hide = F.surface(m, "Detail")
	cord(hide, CHEST, OAK, { -0.36, -0.845, 0.575 }, { 0.631, 0.923, 0.592 }, 0.177, 0.236, 16)
	cord(hide, CHEST, LEATHER, { 0.578, 0.843, 0.592 }, { 0.631, 0.928, 0.592 }, 0.251, 0.254, 16)
	for i = -2, 2 do
		local z = 0.601 + 0.068 * i
		local x, y = 0.832 + 0.064 * i, 1.366 - 0.023 * i + 0.053 * math.cos(i * 3)
		cord(hide, CHEST, 0xa58256, { 0.56 + i * 0.039, 0.817, z }, { x, y, z }, 0.017)
		cord(
			hide,
			CHEST,
			if i % 2 == 0 then 0xb9aa91 else 0x842e2b,
			{ x - 0.1, y - 0.204, z },
			{ x, y, z },
			0.055,
			0.033
		)
	end
end

function Equipment.build(m: F.Mesh, id: string)
	if id == "archer" then
		quiver(m)
	elseif id == "royal_knight" or id == "black_knight" or id == "man_at_arms" or id == "footman" then
		shield(m, id == "royal_knight" or id == "black_knight", id == "royal_knight" or id == "man_at_arms")
		scabbard(m)
	end
end
return Equipment
