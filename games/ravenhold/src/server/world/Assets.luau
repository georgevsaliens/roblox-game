--!strict
-- Detailed 3D models saved in the place, in ServerStorage.RavenholdAssets
-- (trees, rocks, props, tents: free Creator Store models and generated
-- meshes). Each template's pivot is upright at its bottom centre. World code clones them and
-- falls back to its own part-built version when a model is missing, so the
-- game still builds in a place without them.
--
--   local tree = Assets.place("PineTree", parent, CFrame.new(x, y, z), 28)
--   if not tree then ...build one from parts... end

local ServerStorage = game:GetService("ServerStorage")

local FOLDER_NAME = "RavenholdAssets"

local Assets = {}

local random = Random.new()

-- The saved model with this name. A Folder with this name holds variants of
-- one model (several trees, say), and each call picks one at random.
local function template(name: string): Model?
	local folder = ServerStorage:FindFirstChild(FOLDER_NAME)
	local found = folder and folder:FindFirstChild(name)
	if found and found:IsA("Folder") then
		local variants: { Model } = {}
		for _, child in found:GetChildren() do
			if child:IsA("Model") then
				table.insert(variants, child)
			end
		end
		return if #variants > 0 then variants[random:NextInteger(1, #variants)] else nil
	end
	return if found and found:IsA("Model") then found else nil
end

-- Whether the place has this model.
function Assets.has(name: string): boolean
	return template(name) ~= nil
end

-- A fresh, anchored copy of the model, or nil if the place lacks it.
function Assets.clone(name: string): Model?
	local source = template(name)
	if not source then
		return nil
	end
	local copy = source:Clone()
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		end
	end
	return copy
end

-- Clones the model, scales it so it stands `height` studs tall (if given),
-- sets its bottom centre at `base` (a CFrame on the ground, facing its -Z),
-- and parents it. Returns nil if the place lacks the model.
function Assets.place(name: string, parent: Instance, base: CFrame, height: number?): Model?
	local copy = Assets.clone(name)
	if not copy then
		return nil
	end
	if height then
		local _, size = copy:GetBoundingBox()
		if size.Y > 0 then
			copy:ScaleTo(copy:GetScale() * height / size.Y)
		end
	end
	local box, size = copy:GetBoundingBox()
	local pivot = copy:GetPivot()
	-- Move so the bounding box's bottom centre lands on `base`.
	local bottom = box * CFrame.new(0, -size.Y / 2, 0)
	copy:PivotTo(base * bottom:ToObjectSpace(pivot))
	copy.Parent = parent
	return copy
end

return Assets
