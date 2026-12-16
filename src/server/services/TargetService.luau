--!strict
-- Puts a bullseye target at every spot of the current map and decides hits. Each
-- player may hit each target once per round (logic/RoundHits); a hit target stays
-- down only on the shooter's screen (TargetController), so the server never knocks
-- targets down for everyone. All targets rise when a round starts and fall when it
-- ends.
--
-- The server never moves target parts. Each target's motion and its up/down state
-- live in attributes (see TargetPose and logic/TargetMotion); every client animates
-- the parts locally from those, and hits are judged against the same maths here.
-- ReplicatedStorage attribute TargetCount says how many targets the map has.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Build = require(script.Parent.Parent.maps.Build)
local RoundHits = require(ReplicatedStorage.Shared.logic.RoundHits)
local Scoring = require(ReplicatedStorage.Shared.logic.Scoring)
local ShotRules = require(ReplicatedStorage.Shared.logic.ShotRules)
local TargetMotion = require(ReplicatedStorage.Shared.logic.TargetMotion)
local TargetPose = require(ReplicatedStorage.Shared.TargetPose)
local Targets = require(ReplicatedStorage.Shared.config.Targets)

local POST_DIAMETER = 0.45
local MAX_POST_LENGTH = 40
local RISE_STAGGER = 0.6 -- seconds; targets pop up at slightly different moments

local TargetService = {}

local folder: Folder
local targets: { Model } = {}
local hits = RoundHits.new()

local function rgb(values: { number }): Color3
	return Color3.fromRGB(values[1], values[2], values[3])
end

local function ring(parent: Instance, face: CFrame, radius: number, thickness: number, color: Color3, neon: boolean)
	local part = Instance.new("Part")
	part.Name = "Ring"
	part.Shape = Enum.PartType.Cylinder
	-- A cylinder's axis is its X; turn it so the axis points along the face's Z.
	part.Size = Vector3.new(thickness, radius * 2, radius * 2)
	part.CFrame = face * CFrame.Angles(0, math.rad(90), 0)
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.Parent = parent
end

local function buildFace(target: Model, face: CFrame, tier: Targets.Tier)
	local info = Targets.TIERS[tier]
	local r = info.radius
	local t = Targets.THICKNESS
	local model = Instance.new("Model")
	model.Name = "Face"
	local legendary = tier == "Legendary"
	local tierColor = rgb(info.rgb)
	local white = Color3.fromRGB(250, 250, 250)
	-- Rings from the outside in; each is a little thicker so it shows on both sides.
	ring(model, face, r + 0.2, t - 0.06, Color3.fromRGB(30, 30, 40), false) -- dark outline
	ring(model, face, r, t, if legendary then tierColor else white, legendary)
	ring(model, face, r * 0.75, t + 0.05, if legendary then white else tierColor, false)
	ring(model, face, r * 0.52, t + 0.1, if legendary then tierColor else white, legendary)
	local centre = if legendary then Color3.fromRGB(235, 60, 60) else Color3.fromRGB(255, 215, 40)
	ring(model, face, r * Targets.BULLSEYE_FRACTION, t + 0.15, centre, true)
	if legendary then
		local light = Instance.new("PointLight")
		light.Color = tierColor
		light.Range = 18
		light.Brightness = 2
		light.Parent = model:FindFirstChildWhichIsA("BasePart")
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(tierColor)
		sparkle.LightEmission = 1
		sparkle.Rate = 12
		sparkle.Lifetime = NumberRange.new(0.6, 1.2)
		sparkle.Speed = NumberRange.new(2, 4)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.Size = NumberSequence.new(0.5, 0)
		sparkle.Parent = model:FindFirstChildWhichIsA("BasePart")
	end
	model.Parent = target
end

local function buildPost(target: Model, face: CFrame, radius: number)
	local bottom = face.Position - Vector3.new(0, radius, 0)
	-- Players may still be standing around from the previous map.
	local exclude: { Instance } = { folder }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	params.IgnoreWater = true
	local hit = Workspace:Raycast(bottom, Vector3.new(0, -MAX_POST_LENGTH, 0), params)
	if not hit then
		return
	end
	local length = bottom.Y - hit.Position.Y
	if length < 0.3 then
		return
	end
	local model = Build.model("Post", target)
	local mid = Vector3.new(bottom.X, (bottom.Y + hit.Position.Y) / 2, bottom.Z)
	local post =
		Build.cylinder(model, CFrame.new(mid), length, POST_DIAMETER, Build.COLORS.woodDark, Enum.Material.Wood)
	post.CanCollide = false
	local foot = Build.block(
		model,
		CFrame.new(hit.Position + Vector3.new(0, 0.15, 0)),
		Vector3.new(1.6, 0.3, 1.6),
		Build.COLORS.wood,
		Enum.Material.WoodPlanks
	)
	foot.CanCollide = false
end

local function createTarget(id: number, spot: Build.Spot): Model
	local target = Instance.new("Model")
	target.Name = "Target"
	target.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	target:SetAttribute("SpotId", id)
	target:SetAttribute("Tier", spot.tier)
	target:SetAttribute("BaseCFrame", spot.cframe)
	local motion = spot.motion
	if motion then
		target:SetAttribute("MotionKind", motion.kind)
		target:SetAttribute("MotionAmount", motion.amount)
		target:SetAttribute("MotionPeriod", motion.period)
		target:SetAttribute("MotionPhase", TargetMotion.phaseFor(id))
	end
	target:SetAttribute("Active", false)
	target:SetAttribute("ChangedAt", 0)
	buildFace(target, spot.cframe, spot.tier)
	if spot.post then
		buildPost(target, spot.cframe, Targets.TIERS[spot.tier].radius)
	end
	target.Parent = folder
	return target
end

-- Active is set last so clients see ChangedAt when it changes.
local function setActive(target: Model, active: boolean, at: number)
	target:SetAttribute("ChangedAt", at)
	target:SetAttribute("Active", active)
end

function TargetService.Init()
	folder = Instance.new("Folder")
	folder.Name = "Targets"
	folder.Parent = Workspace
	Players.PlayerRemoving:Connect(function(player)
		RoundHits.forget(hits, player.UserId)
	end)
end

function TargetService.Start() end

-- Replaces every target with one per spot of the map that just loaded (they start
-- down). Call after the map is in Workspace: posts reach down to what is below.
function TargetService.load(spots: { Build.Spot })
	for _, target in targets do
		target:Destroy()
	end
	table.clear(targets)
	RoundHits.clear(hits)
	for id, spot in spots do
		if Targets.isTier(spot.tier) then
			table.insert(targets, createTarget(id, spot))
		end
	end
	ReplicatedStorage:SetAttribute("TargetCount", #targets)
	print(`[targets] {#targets} targets placed`)
end

-- The folder all targets live in (shots exclude it when checking line of sight).
function TargetService.getFolder(): Folder
	return folder
end

-- Stand every target up (a round starts, and everyone's hits are forgotten) or
-- knock them all down (it ends).
function TargetService.setAllActive(active: boolean)
	if active then
		RoundHits.clear(hits)
	end
	local now = Workspace:GetServerTimeNow()
	for _, target in targets do
		if target:GetAttribute("Active") ~= active then
			local at = if active then now + math.random() * RISE_STAGGER else now
			setActive(target, active, at)
		end
	end
end

-- Judges a hit `player` reports on `target` at `hitPoint`, at time `judgeTime`.
-- Returns the target's tier, whether it was a bullseye and how many different
-- targets the player has now hit this round; the tier is nil if the hit does not
-- count (including a target this player already hit this round).
function TargetService.tryHit(
	player: Player,
	target: Instance,
	hitPoint: Vector3,
	judgeTime: number
): (Targets.Tier?, boolean, number)
	if not (target:IsA("Model") and target.Parent == folder) then
		return nil, false, 0
	end
	if target:GetAttribute("Active") ~= true then
		return nil, false, 0
	end
	-- Not while it is still waiting to rise (the staggered start of a round).
	local changedAt = target:GetAttribute("ChangedAt")
	if type(changedAt) == "number" and changedAt > judgeTime then
		return nil, false, 0
	end
	local tier = target:GetAttribute("Tier")
	local spotId = target:GetAttribute("SpotId")
	if not (type(tier) == "string" and Targets.isTier(tier) and type(spotId) == "number") then
		return nil, false, 0
	end
	if RoundHits.has(hits, player.UserId, spotId) then
		return nil, false, 0
	end
	local info = Targets.TIERS[tier :: Targets.Tier]
	local localHit = TargetPose.face(target, judgeTime):PointToObjectSpace(hitPoint)
	if not ShotRules.onFace(localHit.X, localHit.Y, localHit.Z, info.radius) then
		return nil, false, 0
	end
	local offCentre = math.sqrt(localHit.X * localHit.X + localHit.Y * localHit.Y)
	RoundHits.record(hits, player.UserId, spotId)
	return tier :: Targets.Tier, Scoring.isBullseye(offCentre, info.radius), RoundHits.count(hits, player.UserId)
end

return TargetService
