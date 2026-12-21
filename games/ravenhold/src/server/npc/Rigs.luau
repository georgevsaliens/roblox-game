--!strict
-- R15 rigs for every NPC. One bare rig is made from a HumanoidDescription when
-- the server starts (Rigs.load yields while Roblox loads the body). Each look
-- (npc/Looks) is a clone of it, dressed once and cached; Rigs.make clones the
-- cached look and varies the skin tone and hair colour.

local Players = game:GetService("Players")

local Gear = require(script.Parent.Gear)
local Looks = require(script.Parent.Looks)

local RETRY_MAX_SECONDS = 30

local Rigs = {}

local base: Model? = nil
local templates: { [string]: Model } = {}

local function clean(rig: Model)
	for _, descendant in rig:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") or descendant:IsA("BodyColors") then
			descendant:Destroy()
		end
	end
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	assert(humanoid, "rig has no Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	if not humanoid:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = humanoid
	end
end

-- Makes the bare rig. Yields; call once from a spawned thread.
function Rigs.load()
	if base then
		return
	end
	-- Keep trying (waiting longer each time): the siege cannot start without it.
	local attempt = 0
	while true do
		attempt += 1
		local ok, result = pcall(function()
			return Players:CreateHumanoidModelFromDescriptionAsync(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end)
		if ok then
			clean(result)
			base = result
			return
		end
		warn(`[Rigs] could not make the NPC rig (attempt {attempt}): {result}`)
		task.wait(math.min(RETRY_MAX_SECONDS, 2 * attempt))
	end
end

function Rigs.isReady(): boolean
	return base ~= nil
end

-- Waits (yields) until the bare rig exists.
function Rigs.waitUntilReady()
	while not base do
		task.wait(0.1)
	end
end

local function template(lookId: string): Model
	local cached = templates[lookId]
	if cached then
		return cached
	end
	local look = Looks.get(lookId)
	assert(look, `no look {lookId}`)
	assert(base, "Rigs.make before Rigs.load finished")
	local rig = base:Clone()
	rig.Name = lookId
	rig:PivotTo(CFrame.new(0, 100, 0))
	look.dress(rig, Gear.SKINS[1])
	if look.scale ~= 1 then
		rig:ScaleTo(look.scale)
	end
	templates[lookId] = rig
	return rig
end

-- A new, unparented rig in a look. `keepSkin` keeps the look's own skin tone
-- and hair colour.
function Rigs.make(lookId: string, keepSkin: boolean?): Model
	local rig = template(lookId):Clone()
	if not keepSkin then
		local skin = Gear.SKINS[math.random(1, #Gear.SKINS)]
		local hair = Gear.HAIRS[math.random(1, #Gear.HAIRS)]
		rig:SetAttribute("RavenHair", hair)
		for _, child in rig:GetChildren() do
			if child:IsA("BasePart") then
				if child.Color == Gear.SKINS[1] then
					child.Color = skin
				elseif child.Color == Gear.HAIRS[1] then
					child.Color = hair
				end
			end
		end
	end
	if lookId ~= "ram" then
		rig:SetAttribute("RavenLook", lookId)
		rig:AddTag("RavenholdCharacter")
	end
	return rig
end

return Rigs
