--!strict
-- What the knight sees and hears of things the server only announces: arrows
-- and bolts in flight (Remotes.Projectile), floating damage and gold numbers
-- (Remotes.HitFeedback), one-off effects such as the gate being battered or
-- boiling oil poured (Remotes.Effect), camera shake, and music that follows
-- the game phase.
--
-- Feedback follows how well a blow was struck: an ordinary hit stays small, and
-- crits, finishers, streaks and perfect dodges stand out. The camera moves only
-- for finishers, Raven's Fury and heavy events near the knight, and not at all
-- when the player has asked Roblox for reduced motion.
--
-- Sounds use the Audio API: an AudioPlayer wired to an AudioEmitter for a
-- sound in the world, or straight to an AudioDeviceOutput for 2D sounds and
-- music. Other controllers call EffectsController.sound(name, position?).

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local MapLayout = require(Shared.config.MapLayout)
local CombatConfig = require(Shared.config.Combat)
local Combo = require(Shared.logic.Combo)

local Theme = require(script.Parent.Parent.ui.Theme)
local State = require(script.Parent.Parent.ui.State)

type SoundDef = {
	ids: { string },
	volume: number,
	reach: number?, -- studs at which a world sound fades to silence
	vary: boolean?, -- small random pitch change each time
}

local SOUNDS: { [string]: SoundDef } = {
	swing = { ids = { "rbxassetid://5789211405", "rbxassetid://135315310485417" }, volume = 0.45, vary = true },
	hit = {
		ids = { "rbxassetid://93864237211566", "rbxassetid://608568188", "rbxassetid://111838067323986" },
		volume = 0.6,
		vary = true,
	},
	coin = { ids = { "rbxassetid://9113849583" }, volume = 0.3, vary = true },
	arrow = { ids = { "rbxassetid://609350494" }, volume = 0.35, reach = 120, vary = true },
	thud = { ids = { "rbxassetid://9120900126" }, volume = 1.1, reach = 320, vary = true },
	crash = { ids = { "rbxassetid://9120957469" }, volume = 1.6, reach = 600 },
	hammer = { ids = { "rbxassetid://175233098" }, volume = 0.7, reach = 140 },
	fire = { ids = { "rbxassetid://135097195613949" }, volume = 1, reach = 260 },
	horn = { ids = { "rbxassetid://9114822421" }, volume = 0.7 },
	cheer = { ids = { "rbxassetid://7267219710" }, volume = 0.55 },
}

local MUSIC: { [string]: string } = {
	calm = "rbxassetid://1848108633", -- "Tactics" (APM)
	battle = "rbxassetid://1848202063", -- "Empire Of Ruin C" (APM)
	victory = "rbxassetid://1845322850", -- "Fanfare For A Nation" (APM)
}
local MUSIC_VOLUME = 0.28
local MUSIC_FADE = 2

local DEFAULT_REACH = 200
local MAX_SOUND_SECONDS = 12
local ARROW_SOUND_GAP = 0.08
local HIT_SOUND_GAP = 0.05
local MAX_FLIGHTS = 80
local MAX_NUMBERS = 30
local BURN_NUMBERS = 18 -- burn numbers give way when this many numbers are up
local SPARKS = 6 -- spark emitters, used in turn
local FINISHER_KICK = 0.7 -- degrees the camera nods for a finisher
local FINISHER_KICK_GAP = 0.2 -- one finisher hits several foes: nod once

-- How high a shot arcs, as a fraction of its length.
local ARC: { [string]: number } = { arrow = 0.09, bolt = 0.04, ballista = 0.03 }

local WOOD = Color3.fromRGB(122, 84, 50)
local IRON = Color3.fromRGB(70, 70, 76)
local GOOSE = Color3.fromRGB(232, 226, 210)
local DARK_FLETCH = Color3.fromRGB(60, 44, 34)
local CRIT = Color3.fromRGB(255, 150, 40)
local FINISHER = Color3.fromRGB(255, 96, 48)
local BURN = Color3.fromRGB(240, 130, 60)
local HEAL = Color3.fromRGB(130, 220, 150)
local FURY = Color3.fromRGB(255, 214, 140)

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local EffectsController = {}

local output: AudioDeviceOutput
local soundFolder: Folder
local effectsFolder: Folder
local templates: { [string]: Model } = {}
local presets: { [string]: ParticleEmitter } = {}
local musicPlayers: { [string]: AudioPlayer } = {}
local musicToken = 0
local currentMusic: string? = nil

type Flight = {
	model: Model,
	kind: string,
	from: Vector3,
	to: Vector3,
	height: number,
	started: number,
	duration: number,
}
local flights: { Flight } = {}

type FloatingText = {
	anchor: Attachment,
	gui: BillboardGui,
	label: TextLabel,
	stroke: UIStroke,
	scale: UIScale,
}
local idleTexts: { FloatingText } = {}
local numbers = 0
local sparks: { Attachment } = {}
local nextSpark = 0
local lastArrowSound = 0
local lastHitSound = 0
local lastFinisherKick = 0
local shakeAmount = 0
local kickAmount = 0
local hurtFrame: Frame

local function wire(source: Instance, target: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = source
end

local function attenuation(reach: number): { [number]: number }
	return { [0] = 1, [reach * 0.12] = 0.9, [reach * 0.4] = 0.4, [reach * 0.75] = 0.1, [reach] = 0 }
end

-- Plays a named sound once: at `position` in the world, or in 2D without one.
function EffectsController.sound(name: string, position: Vector3?, volumeScale: number?, speed: number?)
	local def = SOUNDS[name]
	if not def then
		return
	end
	local audio = Instance.new("AudioPlayer")
	audio.Asset = def.ids[math.random(#def.ids)]
	audio.Volume = def.volume * (volumeScale or 1)
	audio.PlaybackSpeed = speed or (if def.vary then 0.92 + math.random() * 0.16 else 1)

	local owner: Instance = audio
	if position then
		local anchor = Instance.new("Attachment")
		anchor.Position = position
		anchor.Parent = workspace.Terrain
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation(attenuation(def.reach or DEFAULT_REACH))
		emitter.Parent = anchor
		audio.Parent = anchor
		wire(audio, emitter)
		owner = anchor
	else
		audio.Parent = soundFolder
		wire(audio, output)
	end
	audio:Play()
	audio.Ended:Once(function()
		owner:Destroy()
	end)
	task.delay(MAX_SOUND_SECONDS, function()
		owner:Destroy()
	end)
end

-- Camera shake ---------------------------------------------------------------

local function shake(degrees: number)
	shakeAmount = math.max(shakeAmount, degrees)
end

-- Shakes harder the closer the camera is to `position`.
local function shakeNear(position: Vector3, degrees: number, range: number)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance < range then
		shake(degrees * (1 - distance / range))
	end
end

-- Nods the camera up once by `degrees` and lets it settle.
local function kick(degrees: number)
	kickAmount = math.max(kickAmount, degrees)
end

local function stepShake(dt: number)
	if GuiService.ReducedMotionEnabled then
		shakeAmount = 0
		kickAmount = 0
	end
	if shakeAmount < 0.02 and kickAmount < 0.02 then
		shakeAmount = 0
		kickAmount = 0
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		local t = os.clock() * 22
		local pitch = math.noise(t, 0.3, 0) * shakeAmount + kickAmount
		local yaw = math.noise(0.7, t, 0) * shakeAmount
		camera.CFrame *= CFrame.Angles(math.rad(pitch), math.rad(yaw), 0)
	end
	shakeAmount *= math.exp(-dt * 5)
	kickAmount *= math.exp(-dt * 14)
end

-- Particles ------------------------------------------------------------------

local function preset(
	name: string,
	texture: string,
	color: Color3,
	size: NumberSequence,
	lifetime: NumberRange,
	speed: NumberRange,
	light: number
): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.Size = size
	emitter.Lifetime = lifetime
	emitter.Speed = speed
	emitter.LightEmission = light
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(0.7, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	presets[name] = emitter
	return emitter
end

local function buildPresets()
	local dust = preset(
		"dust",
		SMOKE,
		Color3.fromRGB(176, 154, 120),
		NumberSequence.new(2, 7),
		NumberRange.new(1.2, 2.2),
		NumberRange.new(4, 10),
		0
	)
	dust.Drag = 3
	dust.Acceleration = Vector3.new(0, 2, 0)

	local sparkle = preset(
		"sparkle",
		SPARKLE,
		Theme.Colors.goldLight,
		NumberSequence.new(0.6, 0),
		NumberRange.new(0.6, 1),
		NumberRange.new(3, 7),
		1
	)
	sparkle.Acceleration = Vector3.new(0, 4, 0)

	local fire = preset(
		"fire",
		FIRE,
		Color3.fromRGB(255, 140, 40),
		NumberSequence.new(3, 8),
		NumberRange.new(0.5, 1.1),
		NumberRange.new(6, 14),
		1
	)
	fire.SpreadAngle = Vector2.new(40, 40)
	fire.EmissionDirection = Enum.NormalId.Top
	fire.Acceleration = Vector3.new(0, 10, 0)

	local steam = preset(
		"steam",
		SMOKE,
		Color3.fromRGB(196, 190, 180),
		NumberSequence.new(4, 11),
		NumberRange.new(2, 3.2),
		NumberRange.new(3, 6),
		0
	)
	steam.SpreadAngle = Vector2.new(35, 35)
	steam.EmissionDirection = Enum.NormalId.Top

	local oil = preset(
		"oil",
		SMOKE,
		Color3.fromRGB(70, 46, 16),
		NumberSequence.new(1.4, 2.2),
		NumberRange.new(0.6, 0.7),
		NumberRange.new(1, 3),
		0.15
	)
	oil.SpreadAngle = Vector2.new(8, 8)
	oil.EmissionDirection = Enum.NormalId.Bottom
	oil.Acceleration = Vector3.new(0, -90, 0)
	oil.Transparency = NumberSequence.new(0.1)
end

-- Quick bright flecks where a blow lands well, from a few emitters used in turn.
local function buildSparks()
	local spark = preset(
		"spark",
		SPARKLE,
		Color3.fromRGB(255, 226, 170),
		NumberSequence.new(0.7, 0),
		NumberRange.new(0.18, 0.32),
		NumberRange.new(12, 22),
		1
	)
	spark.Drag = 5
	for _ = 1, SPARKS do
		local anchor = Instance.new("Attachment")
		anchor.Parent = workspace.Terrain
		spark:Clone().Parent = anchor
		table.insert(sparks, anchor)
	end
end

local function flecks(position: Vector3, count: number)
	nextSpark = nextSpark % #sparks + 1
	local anchor = sparks[nextSpark]
	anchor.Position = position
	local emitter = anchor:FindFirstChildOfClass("ParticleEmitter")
	if emitter then
		emitter:Emit(count)
	end
end

local function burst(position: Vector3, name: string, count: number)
	local template = presets[name]
	if not template then
		return
	end
	local anchor = Instance.new("Attachment")
	anchor.Position = position
	anchor.Parent = workspace.Terrain
	local emitter = template:Clone()
	emitter.Parent = anchor
	emitter:Emit(count)
	task.delay(emitter.Lifetime.Max + 0.5, function()
		anchor:Destroy()
	end)
end

-- Little planks that fly off the gate and tumble to the ground.
local function splinters(position: Vector3, count: number)
	for _ = 1, count do
		local piece = Instance.new("Part")
		piece.Size = Vector3.new(0.25, 0.25, 0.6 + math.random() * 1.2)
		piece.Color = WOOD:Lerp(Color3.fromRGB(60, 40, 24), math.random())
		piece.Material = Enum.Material.Wood
		piece.CanQuery = false
		piece.CanTouch = false
		piece.CastShadow = false
		piece.CFrame = CFrame.new(position + Vector3.new(math.random() * 4 - 2, math.random() * 3, 0))
			* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		piece.Parent = effectsFolder
		piece.AssemblyLinearVelocity =
			Vector3.new(math.random() * 24 - 12, 10 + math.random() * 14, -4 - math.random() * 14)
		piece.AssemblyAngularVelocity = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, 0)
		task.delay(2.5, function()
			piece:Destroy()
		end)
	end
end

-- Projectiles ----------------------------------------------------------------

local function bit(parent: Instance, size: Vector3, color: Color3, material: Enum.Material, cframe: CFrame): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = material
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- A shaft along -Z with the head in front and fletching at the back, plus a
-- faint trail so a shot is easy to follow.
local function makeShot(length: number, thickness: number, fletch: Color3): Model
	local model = Instance.new("Model")
	local shaft = bit(model, Vector3.new(thickness, thickness, length), WOOD, Enum.Material.Wood, CFrame.identity)
	bit(
		model,
		Vector3.new(thickness * 2.4, thickness * 1.2, thickness * 4),
		IRON,
		Enum.Material.Metal,
		CFrame.new(0, 0, -length / 2 - thickness * 1.6)
	)
	local back = CFrame.new(0, 0, length / 2 - length * 0.12)
	bit(model, Vector3.new(0.04, thickness * 4, length * 0.22), fletch, Enum.Material.Fabric, back)
	bit(model, Vector3.new(thickness * 4, 0.04, length * 0.22), fletch, Enum.Material.Fabric, back)

	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, thickness, length / 2)
	top.Parent = shaft
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -thickness, length / 2)
	bottom.Parent = shaft
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.18
	trail.FaceCamera = true
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 246, 224))
	trail.Transparency = NumberSequence.new(0.5, 1)
	trail.LightEmission = 0.3
	trail.Parent = shaft

	model.PrimaryPart = shaft
	return model
end

local function buildTemplates()
	templates.arrow = makeShot(3, 0.12, GOOSE)
	templates.bolt = makeShot(1.8, 0.16, DARK_FLETCH)
	templates.ballista = makeShot(6.5, 0.36, DARK_FLETCH)
end

local function onProjectile(kind: unknown, from: unknown, to: unknown, duration: unknown)
	if typeof(kind) ~= "string" or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	if typeof(duration) ~= "number" or not (duration > 0 and duration < 10) then
		return
	end
	local template = templates[kind]
	if not template or #flights >= MAX_FLIGHTS then
		return
	end
	local model = template:Clone()
	model:PivotTo(CFrame.lookAt(from, to))
	model.Parent = effectsFolder
	table.insert(flights, {
		model = model,
		kind = kind,
		from = from,
		to = to,
		height = (to - from).Magnitude * (ARC[kind] or 0.05),
		started = os.clock(),
		duration = duration,
	})

	local now = os.clock()
	if now - lastArrowSound > ARROW_SOUND_GAP then
		lastArrowSound = now
		EffectsController.sound(
			"arrow",
			from,
			if kind == "ballista" then 1.6 else 1,
			if kind == "ballista" then 0.7 else nil
		)
	end
end

local function stepFlights()
	local now = os.clock()
	for index = #flights, 1, -1 do
		local flight = flights[index]
		local t = (now - flight.started) / flight.duration
		if t >= 1 then
			flight.model:Destroy()
			table.remove(flights, index)
			if flight.kind == "ballista" then
				burst(flight.to, "dust", 10)
				EffectsController.sound("thud", flight.to, 0.5)
			end
		else
			local position = flight.from:Lerp(flight.to, t) + Vector3.yAxis * (flight.height * 4 * t * (1 - t))
			local direction = (flight.to - flight.from) + Vector3.yAxis * (flight.height * 4 * (1 - 2 * t))
			if direction.Magnitude > 0.001 then
				flight.model:PivotTo(CFrame.lookAt(position, position + direction))
			end
		end
	end
end

-- Floating numbers -----------------------------------------------------------

local function newText(): FloatingText
	local anchor = Instance.new("Attachment")
	anchor.Parent = workspace.Terrain

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 60)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Theme.Fonts.heavy
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = Theme.Colors.black
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Parent = label
	return { anchor = anchor, gui = gui, label = label, stroke = stroke, scale = scale }
end

-- Text that pops up at a point in the world, rises and fades. The labels are
-- kept and used again.
local function floatText(position: Vector3, text: string, color: Color3, size: number, pops: boolean)
	local pop = pops and not GuiService.ReducedMotionEnabled
	if numbers >= MAX_NUMBERS then
		return
	end
	numbers += 1
	local float = table.remove(idleTexts) or newText()
	local start = Vector3.new(math.random() * 2 - 1, 2.5, 0)
	float.anchor.Position = position
	float.gui.StudsOffset = start
	float.gui.Enabled = true
	float.label.Text = text
	float.label.TextColor3 = color
	float.label.TextSize = size
	float.label.TextTransparency = 0
	float.stroke.Transparency = 0
	float.scale.Scale = if pop then 1.8 else 1

	if pop then
		TweenService
			:Create(float.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
	TweenService:Create(float.gui, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = start + Vector3.new(0, 3, 0),
	}):Play()
	local fade = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.55)
	TweenService:Create(float.label, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(float.stroke, fade, { Transparency = 1 }):Play()
	task.delay(1, function()
		float.gui.Enabled = false
		table.insert(idleTexts, float)
		numbers -= 1
	end)
end

local function hurtFlash()
	hurtFrame.BackgroundTransparency = 0.72
	TweenService:Create(hurtFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
	shake(0.6)
end

-- One sound for blows that land together.
local function hitSound(position: Vector3, volume: number?, speed: number?)
	local now = os.clock()
	if now - lastHitSound > HIT_SOUND_GAP then
		lastHitSound = now
		EffectsController.sound("hit", position, volume, speed)
	end
end

local HITS: { [string]: (position: Vector3, amount: number) -> () } = {
	hit = function(position, amount)
		floatText(position, tostring(amount), Theme.Colors.white, 26, false)
		hitSound(position)
	end,
	crit = function(position, amount)
		floatText(position, `{amount}!`, CRIT, 38, true)
		flecks(position, 3)
		hitSound(position, 1.4, 0.85)
	end,
	finisher = function(position, amount)
		floatText(position, `{amount}!`, FINISHER, 46, true)
		flecks(position, 8)
		hitSound(position, 1.5, 0.7)
		local now = os.clock()
		if now - lastFinisherKick > FINISHER_KICK_GAP then
			lastFinisherKick = now
			kick(FINISHER_KICK)
		end
	end,
	burn = function(position, amount)
		if numbers < BURN_NUMBERS then
			floatText(position, tostring(amount), BURN, 20, false)
		end
	end,
	-- The coin rings higher with every kill of a streak.
	kill = function(position, amount)
		local streak = State.number(Players.LocalPlayer, StateNames.STREAK, 0)
		local size = 30 + 4 * Combo.streakTier(streak)
		floatText(position + Vector3.new(0, 1.5, 0), `+{amount} gold`, Theme.Colors.gold, size, true)
		EffectsController.sound("coin", nil, 1, 0.95 + 0.025 * math.min(streak, 30))
	end,
	hurt = function(position, amount)
		floatText(position, `-{amount}`, Theme.Colors.crimson, 26, false)
		hurtFlash()
	end,
	-- The word "PERFECT!" comes with Remotes.Notify.
	dodged = function(position)
		flecks(position, 12)
		EffectsController.sound("hammer", nil, 0.8, 1.7)
	end,
	heal = function(position, amount)
		floatText(position, `+{amount}`, HEAL, 24, false)
	end,
}

local function onHit(position: unknown, amount: unknown, kind: unknown)
	if typeof(position) ~= "Vector3" or typeof(amount) ~= "number" or typeof(kind) ~= "string" then
		return
	end
	local show = HITS[kind]
	if show then
		show(position, math.max(1, math.floor(amount + 0.5)))
	end
end

-- One-off effects ------------------------------------------------------------

local function pourOil(front: Vector3)
	local top = Vector3.new(front.X, MapLayout.WALKWAY_Y + 1, MapLayout.WALL.minZ - 1.5)
	local anchor = Instance.new("Attachment")
	anchor.Position = top
	anchor.Parent = workspace.Terrain
	local stream = presets.oil:Clone()
	stream.Rate = 90
	stream.Enabled = true
	stream.Parent = anchor
	task.delay(0.55, function()
		stream.Enabled = false
		local ground = Vector3.new(front.X, 1, front.Z)
		burst(ground, "fire", 40)
		burst(ground, "steam", 24)
		EffectsController.sound("fire", ground)
		shakeNear(ground, 0.5, 80)
	end)
	task.delay(2, function()
		anchor:Destroy()
	end)
end

-- A ring of light races out over the ground as far as Raven's Fury reaches.
local function furyRing(position: Vector3)
	local ring = Instance.new("Part")
	ring.Name = "Fury"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = FURY
	ring.Transparency = 0.45
	ring.Size = Vector3.new(0.3, 4, 4)
	ring.CFrame = CFrame.new(position - Vector3.new(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = effectsFolder
	local across = CombatConfig.FURY_RADIUS * 2
	local tween = TweenService:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, across, across),
		Transparency = 1,
	})
	tween.Completed:Once(function()
		ring:Destroy()
	end)
	tween:Play()
end

local EFFECTS: { [string]: (Vector3) -> () } = {
	gatehit = function(position)
		EffectsController.sound("thud", position)
		burst(position, "dust", 6)
		splinters(position, 2)
		shakeNear(position, 0.9, 90)
	end,
	gatebreak = function(position)
		EffectsController.sound("crash", position)
		burst(position, "dust", 60)
		splinters(position, 18)
		shakeNear(position, 4, 260)
	end,
	oil = pourOil,
	fury = function(position)
		furyRing(position)
		flecks(position, 24)
		burst(position - Vector3.new(0, 2.5, 0), "dust", 12)
		EffectsController.sound("thud", position, 1.1, 0.8)
		EffectsController.sound("horn", position, 0.8, 1.35)
		local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character.PrimaryPart
		if root and (root.Position - position).Magnitude < 8 then
			kick(1.4)
		end
	end,
	build = function(position)
		EffectsController.sound("hammer", position)
		burst(position, "dust", 18)
		burst(position + Vector3.new(0, 2, 0), "sparkle", 16)
	end,
	repair = function(position)
		EffectsController.sound("hammer", position)
		burst(position, "sparkle", 20)
	end,
	hire = function(position)
		burst(position + Vector3.new(0, 2, 0), "sparkle", 18)
	end,
	boss = function()
		EffectsController.sound("horn", nil, 1.2, 0.6)
		shake(1.5)
	end,
	horn = function()
		EffectsController.sound("horn")
	end,
	cheer = function()
		EffectsController.sound("cheer")
	end,
	victory = function()
		EffectsController.sound("cheer", nil, 1.3)
	end,
	defeat = function()
		EffectsController.sound("horn", nil, 1, 0.5)
	end,
}

local function onEffect(kind: unknown, position: unknown)
	if typeof(kind) ~= "string" or typeof(position) ~= "Vector3" then
		return
	end
	local effect = EFFECTS[kind]
	if effect then
		effect(position)
	end
end

-- Music ----------------------------------------------------------------------

local function playMusic(name: string?)
	if name == currentMusic then
		return
	end
	currentMusic = name
	musicToken += 1
	local token = musicToken
	for trackName, audio in musicPlayers do
		if trackName == name then
			if not audio.IsPlaying then
				audio.TimePosition = 0
				audio:Play()
			end
			local volume = if trackName == "victory" then MUSIC_VOLUME * 1.5 else MUSIC_VOLUME
			TweenService:Create(audio, TweenInfo.new(MUSIC_FADE), { Volume = volume }):Play()
		elseif audio.IsPlaying then
			TweenService:Create(audio, TweenInfo.new(MUSIC_FADE), { Volume = 0 }):Play()
			task.delay(MUSIC_FADE + 0.1, function()
				if musicToken == token then
					audio:Stop()
				end
			end)
		end
	end
end

local PHASE_MUSIC: { [string]: string } = {
	[StateNames.Phases.INTERMISSION] = "calm",
	[StateNames.Phases.PREPARE] = "calm",
	[StateNames.Phases.WAVE] = "battle",
	[StateNames.Phases.VICTORY] = "victory",
}

local function followPhase()
	local folder = State.waitForFolder()
	local function update()
		local phase = State.string(folder, StateNames.PHASE, "")
		playMusic(PHASE_MUSIC[phase])
	end
	folder:GetAttributeChangedSignal(StateNames.PHASE):Connect(update)
	update()
end

-- Audio setup ----------------------------------------------------------------

local function buildAudio()
	soundFolder = Instance.new("Folder")
	soundFolder.Name = "RavenholdAudio"
	soundFolder.Parent = SoundService
	output = Instance.new("AudioDeviceOutput")
	output.Parent = soundFolder

	for name, asset in MUSIC do
		local audio = Instance.new("AudioPlayer")
		audio.Name = name
		audio.Asset = asset
		audio.Looping = name ~= "victory"
		audio.Volume = 0
		audio.Parent = soundFolder
		wire(audio, output)
		musicPlayers[name] = audio
	end
end

-- World sounds need an AudioListener. The place sets
-- SoundService.DefaultListenerLocation to Camera, so the engine puts one on
-- the camera (clients cannot read that setting); if none appears, this adds
-- one so world sounds still play.
local function ensureListener()
	task.wait(2)
	local camera = workspace.CurrentCamera
	if not camera or camera:FindFirstChildWhichIsA("AudioListener") then
		return
	end
	local listener = Instance.new("AudioListener")
	listener.Name = "RavenholdListener"
	listener.Parent = camera
	wire(listener, output)
end

-- Loads every sound once so the first arrow or hit plays without a gap.
local function preload()
	local players: { Instance } = {}
	for _, def in SOUNDS do
		for _, id in def.ids do
			local audio = Instance.new("AudioPlayer")
			audio.Asset = id
			audio.Parent = soundFolder
			table.insert(players, audio)
		end
	end
	for _, audio in musicPlayers do
		table.insert(players, audio)
	end
	ContentProvider:PreloadAsync(players)
end

function EffectsController.Init()
	effectsFolder = Instance.new("Folder")
	effectsFolder.Name = "Effects"
	effectsFolder.Parent = workspace

	buildAudio()
	buildPresets()
	buildSparks()
	buildTemplates()

	local screen = Instance.new("ScreenGui")
	screen.Name = "HurtFlash"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 1
	hurtFrame = Instance.new("Frame")
	hurtFrame.Size = UDim2.fromScale(1, 1)
	hurtFrame.BackgroundColor3 = Theme.Colors.crimsonDark
	hurtFrame.BackgroundTransparency = 1
	hurtFrame.BorderSizePixel = 0
	hurtFrame.Active = false
	hurtFrame.Parent = screen
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function EffectsController.Start()
	Remotes.Projectile.OnClientEvent:Connect(onProjectile)
	Remotes.HitFeedback.OnClientEvent:Connect(onHit)
	Remotes.Effect.OnClientEvent:Connect(onEffect)
	RunService.Heartbeat:Connect(stepFlights)
	RunService:BindToRenderStep("RavenholdShake", Enum.RenderPriority.Camera.Value + 1, stepShake)
	task.spawn(ensureListener)
	task.spawn(preload)
	task.spawn(followPhase)
end

return EffectsController
