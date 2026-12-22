--!strict
local Raiment = require("../src/shared/logic/Raiment")
local Armor = require("../src/shared/config/Armor")
local Enemies = require("../src/shared/config/Enemies")
local Troops = require("../src/shared/config/Troops")
local looks = { "princess" }
for _, armor in Armor do
	table.insert(looks, armor.id)
end
for _, enemy in Enemies do
	if enemy.id ~= "ram" and not enemy.look then
		table.insert(looks, enemy.id)
	end
end
for _, troop in Troops do
	table.insert(looks, troop.id)
end
local bones: { [string]: boolean } = { Head = true, Lids = true, UpperTorso = true, LowerTorso = true }
for _, side in { "Left", "Right" } do
	for _, limb in { "Drape", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		bones[side .. limb] = true
	end
end
return {
	["all costumes have valid skin weights and non-degenerate triangles within the mesh limits"] = function()
		for _, name in looks do
			local mesh = Raiment.build(name)
			assert(mesh.Cloth and mesh.Metal)
			local corners: { [string]: boolean } = {}
			local lidWeight = 0
			local floor, crown = math.huge, -math.huge
			for material, surface in mesh do
				local label = name .. " " .. material
				assert(#surface.faces <= 20000 and #surface.vertices <= 60000, label)
				local points = {}
				for _, v in surface.vertices do
					if v.other == "Lids" then
						assert(material == "Skin" and v.bone == "Head")
						lidWeight = math.max(lidWeight, v.blend)
					end
					if v.other == "LeftDrape" or v.other == "RightDrape" then
						assert(material == "Cloth" and v.bone == "UpperTorso")
						if v.p[2] >= 0.68 then
							assert(v.blend == 0)
						end
						if v.blend > 0.96 then
							corners[v.other] = true
						end
					end
					assert(bones[v.bone] and (not v.other or bones[v.other]), label)
					assert(v.blend >= 0 and v.blend <= 1 and (v.other or v.blend == 0), label)
					assert(v.color >= 0 and v.color <= 0xffffff, label)
					local p = vector.create(v.p[1], v.p[2], v.p[3])
					assert(vector.magnitude(p) < 5, label)
					table.insert(points, p)
					floor, crown = math.min(floor, p.y), math.max(crown, p.y)
				end
				for i, f in surface.faces do
					local a, b, c = points[f[1]], points[f[2]], points[f[3]]
					assert(vector.magnitude(vector.cross(b - a, c - a)) > 1e-10, `{label} triangle {i}`)
				end
			end
			local closedHelm = name == "plate"
				or name == "royal_plate"
				or name == "royal_knight"
				or name == "black_knight"
				or name == "grimwald"
				or name == "vorgath"
			assert(if closedHelm then lidWeight == 0 else lidWeight > 0.99, name)
			local cloak = name == "royal_plate"
				or name == "royal_knight"
				or name == "grimwald"
				or name == "vorgath"
				or name == "princess"
			assert((corners.LeftDrape == true) == cloak and (corners.RightDrape == true) == cloak, name)
			assert(math.abs(floor + 3.12) < 0.15 and crown > 1.85, `{name} {floor} {crown}`)
		end
	end,
}
