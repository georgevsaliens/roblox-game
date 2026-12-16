--!strict
-- Draws every target on this client. Moving targets slide, bob or orbit using the
-- shared server clock (logic/TargetMotion). All targets spring up when a round
-- starts and tip over when it ends. A target you hit bursts into confetti and stays
-- down on your screen only, until the next round: everyone else still sees it up,
-- because each player can hit each target once (the server checks that).
-- Only this client's copy of the parts moves; the server never moves them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local TargetMotion = require(ReplicatedStorage.Shared.logic.TargetMotion)
local TargetPose = require(ReplicatedStorage.Shared.TargetPose)
local Targets = require(ReplicatedStorage.Shared.config.Targets)

local CONFETTI = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 220, 110)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 160, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
})

type Entry = {
	faceParts: { BasePart },
	faceOffsets: { CFrame },
	postParts: { BasePart },
	postOffsets: { CFrame },
	radius: number,
	moving: boolean,
	postMoves: boolean, -- sliding and orbiting targets carry their post; bobbing ones leave it planted
	settled: boolean, -- drawn at rest; nothing to redraw until something changes
	downAt: number?, -- server time you hit it this round; it stays down for you
}

local TargetController = {}

-- Strong table, cleared when a target is destroyed (see AGENTS.md on weak tables).
local entries: { [Model]: Entry } = {}

local function numberAttribute(target: Instance, name: string): number
	local value = target:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function confetti(position: Vector3, amount: number)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = Workspace.Terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = CONFETTI
	emitter.Size = NumberSequence.new(0.45, 0.1)
	emitter.Lifetime = NumberRange.new(0.6, 1.1)
	emitter.Speed = NumberRange.new(14, 26)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -45, 0)
	emitter.Drag = 2
	emitter.RotSpeed = NumberRange.new(-300, 300)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.LightEmission = 0.3
	emitter.Enabled = false
	emitter.Parent = attachment
	emitter:Emit(amount)
	task.delay(1.5, function()
		attachment:Destroy()
	end)
end

local function collect(container: Instance?, base: CFrame): ({ BasePart }, { CFrame })
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	if container then
		local inverse = base:Inverse()
		for _, descendant in container:GetDescendants() do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
				table.insert(offsets, inverse * descendant.CFrame)
			end
		end
	end
	return parts, offsets
end

local function track(target: Model)
	if entries[target] then
		return
	end
	local face = target:WaitForChild("Face", 10)
	if not face or target.Parent == nil or entries[target] then
		return
	end
	local base = TargetPose.base(target)
	local faceParts, faceOffsets = collect(face, base)
	local postParts, postOffsets = collect(target:FindFirstChild("Post"), base)
	local tier = target:GetAttribute("Tier")
	local kind = target:GetAttribute("MotionKind")
	local info = if type(tier) == "string" and Targets.isTier(tier) then Targets.TIERS[tier :: Targets.Tier] else nil
	local entry: Entry = {
		faceParts = faceParts,
		faceOffsets = faceOffsets,
		postParts = postParts,
		postOffsets = postOffsets,
		radius = if info then info.radius else 2.5,
		moving = type(kind) == "string",
		postMoves = kind == "slide" or kind == "orbit",
		settled = false,
		downAt = nil,
	}
	entries[target] = entry

	target:GetAttributeChangedSignal("Active"):Connect(function()
		entry.settled = false
		if target:GetAttribute("Active") == true and entry.downAt then
			entry.downAt = nil -- a new round: it is up for you again
			for _, part in entry.faceParts do
				part.CanQuery = true
			end
		end
	end)
	target.Destroying:Connect(function()
		entries[target] = nil
	end)
end

local function draw()
	local now = Workspace:GetServerTimeNow()
	local parts: { BasePart } = {}
	local cframes: { CFrame } = {}
	for target, entry in entries do
		local active = target:GetAttribute("Active") == true
		local changedAt = numberAttribute(target, "ChangedAt")
		local downAt = entry.downAt
		if downAt then
			active, changedAt = false, downAt
		end
		-- A change stamped a moment ahead of this client's clock (a staggered rise, or
		-- clock drift) still needs drawing once its time comes.
		local pending = changedAt > now
		local flipping = TargetMotion.isFlipping(active, changedAt, now)
		if entry.moving or flipping or pending or not entry.settled then
			local anchor, face = TargetPose.at(target, now)
			local angle = TargetMotion.flipAngle(active, changedAt, now)
			-- Tip back about the bottom edge of the disc.
			local r = entry.radius
			local tipped = face * CFrame.new(0, -r, 0) * CFrame.Angles(angle, 0, 0) * CFrame.new(0, r, 0)
			for i, part in entry.faceParts do
				table.insert(parts, part)
				table.insert(cframes, tipped * entry.faceOffsets[i])
			end
			if entry.postMoves then
				for i, part in entry.postParts do
					table.insert(parts, part)
					table.insert(cframes, anchor * entry.postOffsets[i])
				end
			end
			entry.settled = not flipping and not pending
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- The server confirmed your hit: knock that target down for you, with confetti.
local function onTargetHit(_points: number, _bullseye: boolean, _position: Vector3, tier: string, target: Instance?)
	local entry = if typeof(target) == "Instance" and target:IsA("Model") then entries[target] else nil
	if not (target and entry) or entry.downAt then
		return
	end
	local now = Workspace:GetServerTimeNow()
	entry.downAt = now
	entry.settled = false
	-- Your shots now pass over it (this client's copy only).
	for _, part in entry.faceParts do
		part.CanQuery = false
	end
	confetti(TargetPose.face(target, now).Position, if tier == "Legendary" then 80 else 30)
end

function TargetController.Init() end

function TargetController.Start()
	task.spawn(function()
		local folder = Workspace:WaitForChild("Targets")
		folder.ChildAdded:Connect(function(child)
			if child:IsA("Model") then
				track(child)
			end
		end)
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				task.spawn(track, child)
			end
		end
	end)
	RunService.RenderStepped:Connect(draw)
	Remotes.TargetHit.OnClientEvent:Connect(onTargetHit)
end

return TargetController
