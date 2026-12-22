--!strict
-- EditableMesh content lives on the rendering client. Share the geometry by
-- look, while each clone owns its own Bone instances and animation pose.
local AssetService = game:GetService("AssetService")
local logic = game:GetService("ReplicatedStorage").Shared.logic
local Form = require(logic.MeshForm)
local Raiment = require(logic.Raiment)
local Costume = {}

type Layer = { part: MeshPart, center: Vector3 }
export type Pattern = { Layer }
local patterns: { [string]: Pattern } = {}
local loading = false
local failed: { [string]: boolean } = {}
local materials: { [string]: Enum.Material } = {
	Cloth = Enum.Material.Fabric,
	Metal = Enum.Material.Metal,
	Mail = Enum.Material.DiamondPlate,
	Skin = Enum.Material.SmoothPlastic,
	Hair = Enum.Material.Fabric,
	Detail = Enum.Material.SmoothPlastic,
}

-- Rojo supplies the castle's existing wool and steel maps without
-- albedo. Runtime scripts cannot edit a MaterialVariant's maps.
local variants: { [string]: string } = {
	Mail = "RH_Chainmail",
	Cloth = "RH_Twill",
	Hair = "RH_Twill",
	Skin = "RH_Matte",
	Detail = "RH_Matte",
	Metal = "RH_Plate",
}
local service = game:GetService("MaterialService")
local finishes = script.Parent:FindFirstChild("Finishes")
if finishes then
	for _, finish in finishes:GetChildren() do
		finish:Clone().Parent = service
	end
end

local function point(vertex: Form.Vertex): Vector3
	local p = vertex.p
	return Vector3.new(p[1], p[2], p[3])
end

local function layer(name: string, surface: Form.Surface): Layer?
	local mesh = AssetService:CreateEditableMesh()
	if not mesh then
		return nil -- device editable memory budget
	end
	local low = point(surface.vertices[1])
	local high: Vector3 = low
	for _, v in surface.vertices do
		local p = point(v)
		low = low:Min(p)
		high = high:Max(p)
	end
	local center = (low + high) / 2
	local joints: { [string]: number } = {}
	local function joint(key: string): number
		if not joints[key] then
			joints[key] = mesh:AddBone({ Name = key, CFrame = CFrame.identity, Virtual = false })
		end
		return joints[key]
	end
	local colors: { [number]: number } = {}
	local ids, dyes = {}, {}
	for i, v in surface.vertices do
		local id = mesh:AddVertex(point(v) - center)
		local other = v.other
		if other and v.blend > 0 and v.blend < 1 then
			mesh:SetVertexBones(id, { joint(v.bone), joint(other) })
			mesh:SetVertexBoneWeights(id, { 1 - v.blend, v.blend })
		else
			mesh:SetVertexBones(id, { joint(if other and v.blend == 1 then other else v.bone) })
			mesh:SetVertexBoneWeights(id, { 1 })
		end
		local n = v.color
		if not colors[n] then
			colors[n] = mesh:AddColor(Color3.fromRGB(math.floor(n / 65536), math.floor(n / 256) % 256, n % 256), 1)
		end
		ids[i], dyes[i] = id, colors[n]
	end
	for _, f in surface.faces do
		local a, b, c = f[1], f[2], f[3]
		local face = mesh:AddTriangle(ids[a], ids[b], ids[c])
		mesh:SetFaceColors(face, { dyes[a], dyes[b], dyes[c] })
	end
	-- Freeze into session-local content. Keeping even fixed-size EditableMeshes
	-- for a whole wave can exhaust the client's editable memory budget.
	local status, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	if status ~= Enum.CreateContentResult.Success then
		return nil
	end
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = name
	part.Color = Color3.new(1, 1, 1)
	part.Material = materials[name]
	part.MaterialVariant = variants[name]
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	for key in joints do
		local bone = Instance.new("Bone")
		bone.Name = key
		bone.Parent = part
	end
	return { part = part, center = center }
end

local function compile(id: string): Pattern?
	local result: Pattern = {}
	for name, surface in Raiment.build(id) do
		if #surface.faces > 0 then
			local item = layer(name, surface)
			if not item then
				for _, l in result do
					l.part:Destroy()
				end
				return nil
			end
			table.insert(result, item)
		end
	end
	return result
end

function Costume.get(id: string): Pattern?
	-- One editable surface at a time, even when a mixed wave spawns together.
	while loading and not patterns[id] do
		task.wait()
	end
	if not patterns[id] and not failed[id] then
		loading = true
		local ok, result = pcall(compile, id)
		loading = false
		if ok and result then
			patterns[id] = result
		else
			failed[id] = true
			if not ok then
				warn(`[Costume] Using R15 for {id}: {result}`)
			end
		end
	end
	return patterns[id]
end
return Costume
