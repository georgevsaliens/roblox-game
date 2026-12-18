--!strict
-- Where a target's face is at a given moment, read from the target's attributes.
-- The server checks hits against this and every client draws targets with it, so
-- both agree on where a moving target is without the server moving any parts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TargetMotion = require(ReplicatedStorage.Shared.logic.TargetMotion)

local TargetPose = {}

local function numberAttribute(target: Instance, name: string): number
	local value = target:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- The spot's CFrame the target was built at.
function TargetPose.base(target: Instance): CFrame
	local base = target:GetAttribute("BaseCFrame")
	return if typeof(base) == "CFrame" then base else CFrame.identity
end

-- The moved position at time t without the orbit spin (the post follows this),
-- and the face CFrame including the spin.
function TargetPose.at(target: Instance, t: number): (CFrame, CFrame)
	local kind = target:GetAttribute("MotionKind")
	local dx, dy, dz, yaw = TargetMotion.offset(
		if type(kind) == "string" then kind else nil,
		numberAttribute(target, "MotionAmount"),
		numberAttribute(target, "MotionPeriod"),
		numberAttribute(target, "MotionPhase"),
		t
	)
	local anchor = TargetPose.base(target) * CFrame.new(dx, dy, dz)
	return anchor, anchor * CFrame.Angles(0, yaw, 0)
end

-- Just the face CFrame at time t.
function TargetPose.face(target: Instance, t: number): CFrame
	local _, face = TargetPose.at(target, t)
	return face
end

return TargetPose
