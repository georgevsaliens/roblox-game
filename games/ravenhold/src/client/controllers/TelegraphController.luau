--!strict
-- Marks on the ground where a heavy blow will land (Remotes.Telegraph): a bright
-- ring shows how far it reaches, and a disc fills it from the middle. When the
-- disc meets the ring, the blow lands and the whole mark flashes pale. The filling
-- tells the time by shape, so it reads without telling the colours apart.
-- Drawn with handle adornments, which need no light and cast none.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local MAX_MARKS = 12
local MAX_RADIUS = 40
local MAX_SECONDS = 5
local LIFT = 0.3 -- above the ground, clear of the grass
local RING_WIDTH = 0.6
local FLASH_SECONDS = 0.22
local RING_COLOR = Color3.fromRGB(255, 214, 150)
local DARK_COLOR = Color3.fromRGB(60, 12, 8) -- an edge around the ring, for pale stone
local FILL_COLOR = Color3.fromRGB(226, 62, 34)
local FLASH_COLOR = Color3.fromRGB(255, 240, 215)
local FILL_TRANSPARENCY = 0.45

type Mark = {
	base: Part,
	edge: CylinderHandleAdornment,
	ring: CylinderHandleAdornment,
	fill: CylinderHandleAdornment,
	radius: number,
	started: number,
	seconds: number,
	active: boolean,
}

local TelegraphController = {}

local marks: { Mark } = {}
local stepping: RBXScriptConnection? = nil

local function cylinder(base: Part, height: number, order: number): CylinderHandleAdornment
	local adornment = Instance.new("CylinderHandleAdornment")
	adornment.Adornee = base
	adornment.CFrame = CFrame.Angles(math.pi / 2, 0, 0) -- lies flat
	adornment.Height = height
	adornment.ZIndex = order
	adornment.Visible = false
	adornment.Parent = base
	return adornment
end

local function newMark(): Mark
	local base = Instance.new("Part")
	base.Name = "BlowMark"
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.CanQuery = false
	base.CastShadow = false
	base.Transparency = 1
	base.Size = Vector3.one * 0.2
	base.Parent = workspace
	return {
		base = base,
		edge = cylinder(base, 0.08, 1),
		fill = cylinder(base, 0.1, 2),
		ring = cylinder(base, 0.14, 3),
		radius = 1,
		started = 0,
		seconds = 1,
		active = false,
	}
end

-- A mark not in use, or a new one while there are fewer than MAX_MARKS.
local function freeMark(): Mark?
	for _, mark in marks do
		if not mark.active then
			return mark
		end
	end
	if #marks >= MAX_MARKS then
		return nil
	end
	local mark = newMark()
	table.insert(marks, mark)
	return mark
end

local function setVisible(mark: Mark, visible: boolean)
	mark.active = visible
	mark.edge.Visible = visible
	mark.ring.Visible = visible
	mark.fill.Visible = visible
end

local function step()
	local now = os.clock()
	local any = false
	for _, mark in marks do
		if mark.active then
			local t = (now - mark.started) / mark.seconds
			local fade = (now - mark.started - mark.seconds) / FLASH_SECONDS
			if fade >= 1 then
				setVisible(mark, false)
			else
				any = true
				if t < 1 then
					mark.fill.Radius = math.max(0.1, mark.radius * t)
				else
					mark.fill.Radius = mark.radius
					mark.fill.Color3 = FLASH_COLOR
					mark.fill.Transparency = 0.2 + 0.8 * fade
					mark.ring.Transparency = fade
					mark.edge.Transparency = fade
				end
			end
		end
	end
	if not any and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

local function onTelegraph(position: unknown, radius: unknown, seconds: unknown)
	if typeof(position) ~= "Vector3" or typeof(radius) ~= "number" or typeof(seconds) ~= "number" then
		return
	end
	if not (radius > 1 and radius <= MAX_RADIUS and seconds > 0 and seconds <= MAX_SECONDS) then
		return
	end
	local mark = freeMark()
	if not mark then
		return
	end
	mark.base.CFrame = CFrame.new(position + Vector3.new(0, LIFT, 0))
	mark.radius = radius
	mark.started = os.clock()
	mark.seconds = seconds
	mark.edge.Radius = radius + 0.25
	mark.edge.InnerRadius = radius - RING_WIDTH - 0.25
	mark.edge.Color3 = DARK_COLOR
	mark.edge.Transparency = 0.25
	mark.ring.Radius = radius
	mark.ring.InnerRadius = radius - RING_WIDTH
	mark.ring.Color3 = RING_COLOR
	mark.ring.Transparency = 0
	mark.fill.Radius = 0.1
	mark.fill.Color3 = FILL_COLOR
	mark.fill.Transparency = FILL_TRANSPARENCY
	setVisible(mark, true)
	if not stepping then
		stepping = RunService.PreRender:Connect(step)
	end
end

function TelegraphController.Init() end

function TelegraphController.Start()
	Remotes.Telegraph.OnClientEvent:Connect(onTelegraph)
end

return TelegraphController
