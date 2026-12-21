--!strict
-- Fit a common rest pose to R15 packages with different shoulder spans,
-- neck lengths and heights. Preserve the real grip and ground contact.
local Costume = require(script.Parent.Costume)
local Fitting = {}
local v = Vector3.new
type Joint = { limb: BasePart, shift: Vector3 }
type Binding = { bone: Bone, limb: BasePart, offset: CFrame }
type Layer = { part: MeshPart, center: CFrame, bindings: { Binding } }
export type Suit = { root: BasePart, head: BasePart, model: Model, layers: { Layer } }

local function jointMap(rig: Model, scale: number): { [string]: Joint }?
	local map: { [string]: Joint } = {}
	local function pin(name: string, attachment: string, rest: Vector3, adjustment: Vector3?)
		local limb = rig:FindFirstChild(name)
		if not limb or not limb:IsA("BasePart") then
			return
		end
		local at = limb:FindFirstChild(attachment .. "Attachment")
		if not at or not at:IsA("Attachment") then
			return
		end
		map[name] = { limb = limb, shift = at.Position + (adjustment or Vector3.zero) - rest * scale }
	end
	pin("LowerTorso", "RootRig", v(0, -1, 0))
	pin("UpperTorso", "WaistRig", v(0, -0.6, 0))
	local torso, hips = map["UpperTorso"], map["LowerTorso"]
	if not torso or not hips then
		return nil
	end
	local upper, lower = torso.limb, hips.limb
	local waist = upper:FindFirstChild("WaistRigAttachment") :: Attachment
	local function align(parent: BasePart, key: string, target: Vector3): Vector3
		local at = parent:FindFirstChild(key .. "RigAttachment")
		if not at or not at:IsA("Attachment") then
			return Vector3.zero
		end
		local d = target - at.Position
		return v(d.X, d.Y, 0)
	end
	pin("Head", "NeckRig", v(0, 1.02, 0), align(upper, "Neck", waist.Position + v(0, 1.62 * scale, 0)))
	for _, s in { -1, 1 } do
		local side = if s < 0 then "Left" else "Right"
		local shoulder = v(s * 0.86, 0.66, 0)
		local adjust = align(upper, side .. "Shoulder", waist.Position + (shoulder + v(0, 0.6, 0)) * scale)
		pin(side .. "UpperArm", side .. "ShoulderRig", shoulder, adjust)
		local arm = map[side .. "UpperArm"]
		if not arm then
			return nil
		end
		-- The block R15 elbow lies much farther out than a human elbow.
		local elbow = arm.limb:FindFirstChild(side .. "ElbowRigAttachment")
		if not elbow or not elbow:IsA("Attachment") then
			return nil
		end
		local delta = arm.shift + v(s * 1.08, -0.27, 0) * scale - elbow.Position
		pin(side .. "LowerArm", side .. "ElbowRig", v(s * 1.08, -0.27, 0), delta * 0.67)
		pin(side .. "Hand", side .. "Grip", v(s * 1.14, -1.227, 0))
		local hip = lower:FindFirstChild(side .. "HipRigAttachment")
		if not hip or not hip:IsA("Attachment") then
			return nil
		end
		pin(side .. "UpperLeg", side .. "HipRig", v(s * 0.345, -1, 0), v(s * 0.345 * scale - hip.Position.X, 0, 0))
		pin(side .. "LowerLeg", side .. "KneeRig", v(s * 0.406, -1.97, 0), v(s * 0.406 * scale - hip.Position.X, 0, 0))
		local foot = rig:FindFirstChild(side .. "Foot")
		if not foot or not foot:IsA("BasePart") then
			return nil
		end
		local ankle = foot:FindFirstChild(side .. "AnkleRigAttachment")
		if not ankle or not ankle:IsA("Attachment") then
			return nil
		end
		map[foot.Name] = {
			limb = foot,
			shift = v(-hip.Position.X, 3.12 * scale - foot.Size.Y / 2, ankle.Position.Z),
		}
	end
	return map
end

function Fitting.fit(rig: Model, pattern: Costume.Pattern): Suit?
	local root = rig:FindFirstChild("HumanoidRootPart")
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.HipHeight <= 0 then
		return nil
	end
	local scale = (humanoid.HipHeight + root.Size.Y / 2) / 3.12
	local map = jointMap(rig, scale)
	if not map then
		return nil
	end
	local head = map["Head"]
	if not head then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = rig.Name
	local layers: { Layer } = {}
	for _, layer in pattern do
		local part = layer.part:Clone()
		part.Size *= scale
		if part.Name == "Skin" then
			local skin = head.limb.Color
			-- Pure white is the undyed Studio avatar.
			part.Color = if math.min(skin.R, skin.G, skin.B) > 0.9 then Color3.fromRGB(211, 163, 128) else skin
		elseif part.Name == "Hair" then
			local hair = rig:GetAttribute("RavenHair")
			part.Color = if typeof(hair) == "Color3" then hair else Color3.fromRGB(111, 70, 43)
		end
		local center = layer.center * scale
		local bindings: { Binding } = {}
		part.Parent = model
		for _, bone in part:GetChildren() do
			if bone:IsA("Bone") then
				local joint = map[bone.Name]
				if not joint then
					model:Destroy()
					return nil
				end
				table.insert(bindings, { bone = bone, limb = joint.limb, offset = CFrame.new(center + joint.shift) })
			end
		end
		table.insert(layers, { part = part, center = CFrame.new(center), bindings = bindings })
	end
	return { root = root, head = head.limb, model = model, layers = layers }
end

function Fitting.pose(suit: Suit)
	local root = suit.root.CFrame
	for _, layer in suit.layers do
		local frame = root * layer.center
		layer.part.CFrame = frame
		for _, binding in layer.bindings do
			binding.bone.Transform = frame:ToObjectSpace(binding.limb.CFrame * binding.offset)
		end
	end
end
return Fitting
