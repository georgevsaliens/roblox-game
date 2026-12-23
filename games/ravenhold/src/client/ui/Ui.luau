--!strict
-- Small builders for Ravenhold's UI: scaled screens, wood-and-gold panels,
-- labels, buttons, animated bars, and the pulse/shake/pop animations.
-- Everything here is client-only and owns no state beyond its Instances.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Input = require(script.Parent.Input)
local Theme = require(script.Parent.Theme)

local Colors = Theme.Colors

local Ui = {}

function Ui.tween(instance: Instance, info: TweenInfo, goals: { [string]: any }): Tween
	local tween = TweenService:Create(instance, info, goals)
	tween:Play()
	return tween
end

-- A ScreenGui in the local player's PlayerGui, with a full-screen "Root" frame
-- that is laid out in design pixels and scaled to fit the screen. Put all
-- content in the returned root; the UIScale tells the current scale. The
-- ScreenGui lives for the whole session.
function Ui.screen(name: string, displayOrder: number, ignoreInset: boolean): (ScreenGui, Frame, UIScale)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = ignoreInset
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = displayOrder

	-- The root is centred, so scaling it keeps it centred on any screen.
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.BackgroundTransparency = 1
	root.Parent = gui

	local scale = Instance.new("UIScale")
	scale.Parent = root

	local function fit()
		local size = gui.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local s = math.min(size.X / Theme.DESIGN_WIDTH, size.Y / Theme.DESIGN_HEIGHT)
		s = math.clamp(s, Theme.MIN_SCALE, Theme.MAX_SCALE)
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	gui.Parent = playerGui
	fit()
	return gui, root, scale
end

-- A button height in design pixels that is at least Theme.TOUCH_MIN_PX real
-- pixels tall on touch screens.
function Ui.touchHeight(scale: UIScale, height: number): number
	if Input.isTouch() and scale.Scale > 0 then
		return math.max(height, math.ceil(Theme.TOUCH_MIN_PX / scale.Scale))
	end
	return height
end

function Ui.corner(parent: GuiObject, radius: number): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function Ui.round(parent: GuiObject): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = parent
	return corner
end

function Ui.stroke(parent: GuiObject, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.Parent = parent
	return stroke
end

function Ui.padding(parent: GuiObject, x: number, y: number?)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, x)
	padding.PaddingRight = UDim.new(0, x)
	padding.PaddingTop = UDim.new(0, y or x)
	padding.PaddingBottom = UDim.new(0, y or x)
	padding.Parent = parent
end

-- A vertical gradient from a lighter top to a darker bottom.
function Ui.gradient(parent: GuiObject, top: Color3, bottom: Color3): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(top, bottom)
	gradient.Rotation = 90
	gradient.Parent = parent
	return gradient
end

function Ui.list(parent: GuiObject, direction: Enum.FillDirection, gap: number): UIListLayout
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = direction
	layout.Padding = UDim.new(0, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = parent
	return layout
end

-- A plain invisible container.
function Ui.box(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2?): Frame
	local frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor or Vector2.zero
	frame.Parent = parent
	return frame
end

-- A dark weathered-wood panel with a thin gold trim.
function Ui.panel(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2?): Frame
	local frame = Instance.new("Frame")
	frame.Size = size
	frame.Position = position
	frame.AnchorPoint = anchor or Vector2.zero
	frame.BackgroundColor3 = Colors.white
	frame.BackgroundTransparency = Theme.PANEL_TRANSPARENCY
	frame.BorderSizePixel = 0
	Ui.gradient(frame, Colors.woodLight, Colors.wood)
	Ui.corner(frame, 10)
	Ui.stroke(frame, Colors.gold, 2, 0.15)
	frame.Parent = parent
	return frame
end

-- A transparent text label. Text has a soft dark outline so it reads on any
-- background.
function Ui.label(parent: Instance, text: string, textSize: number, font: Font, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextSize = textSize
	label.FontFace = font
	label.TextColor3 = color
	label.TextStrokeColor3 = Colors.black
	label.TextStrokeTransparency = 0.55
	label.Size = UDim2.new(1, 0, 0, textSize + 6)
	label.TextWrapped = true
	label.Parent = parent
	return label
end

export type ButtonStyle = "gold" | "wood" | "crimson" | "royal" | "dim"

local BUTTON_COLORS: { [ButtonStyle]: { top: Color3, text: Color3, stroke: Color3 } } = {
	gold = { top = Colors.goldLight, text = Colors.ink, stroke = Colors.woodEdge },
	wood = { top = Colors.woodLight, text = Colors.parchment, stroke = Colors.gold },
	crimson = { top = Colors.crimson, text = Colors.parchment, stroke = Colors.gold },
	royal = { top = Colors.royal, text = Colors.parchment, stroke = Colors.gold },
	dim = { top = Colors.ironDark, text = Colors.parchmentDark, stroke = Colors.iron },
}

-- A UIGradient tints a button's text as well as its background, so a
-- button's gradient only shades (white to this grey) and its colour comes
-- from BackgroundColor3. Coloured gradients made light text unreadable.
local BUTTON_SHADE = Color3.fromRGB(165, 165, 165)

-- Repaints a button made by Ui.button in another style.
function Ui.styleButton(button: TextButton, style: ButtonStyle)
	local colors = BUTTON_COLORS[style]
	button.BackgroundColor3 = colors.top
	button.TextColor3 = colors.text
	button.TextStrokeTransparency = if style == "gold" then 1 else 0.6
	local gradient = button:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Color = ColorSequence.new(Colors.white, BUTTON_SHADE)
	end
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = colors.stroke
	end
end

-- A chunky button that dips when pressed. Connect to `Activated` (works for
-- mouse, touch and gamepad selection).
function Ui.button(parent: Instance, text: string, textSize: number, style: ButtonStyle): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BackgroundColor3 = Colors.white
	button.BorderSizePixel = 0
	button.Text = text
	button.TextSize = textSize
	button.FontFace = Theme.Fonts.heavy
	button.TextStrokeColor3 = Colors.black
	Ui.gradient(button, Colors.white, Colors.white)
	Ui.corner(button, 3)
	Ui.stroke(button, Colors.gold, 1)
	Ui.styleButton(button, style)

	local scale = Instance.new("UIScale")
	scale.Name = "Press"
	scale.Parent = button
	button.MouseButton1Down:Connect(function()
		Ui.tween(scale, Theme.Tween.fast, { Scale = 0.94 })
	end)
	local function release()
		Ui.tween(scale, Theme.Tween.fast, { Scale = 1 })
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)

	button.Parent = parent
	return button
end

-- A drawn gold coin (no image asset needed).
function Ui.coin(parent: Instance, size: number): Frame
	local coin = Instance.new("Frame")
	coin.Size = UDim2.fromOffset(size, size)
	coin.BackgroundColor3 = Colors.white
	coin.BorderSizePixel = 0
	Ui.round(coin)
	Ui.gradient(coin, Colors.goldLight, Colors.goldDark)
	Ui.stroke(coin, Colors.woodEdge, 2)
	local inner = Instance.new("Frame")
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.fromScale(0.55, 0.55)
	inner.BackgroundTransparency = 1
	Ui.round(inner)
	Ui.stroke(inner, Colors.goldDark, 2)
	inner.Parent = coin
	coin.Parent = parent
	return coin
end

-- Briefly grows an element and settles it back (a "pulse"). An object honours
-- only one UIScale, so this reuses a button's press scale when it has one.
-- Never pulse a Ui.screen root.
function Ui.pulse(guiObject: GuiObject, amount: number?)
	if GuiService.ReducedMotionEnabled then
		return
	end
	local scale = guiObject:FindFirstChildOfClass("UIScale")
	if not scale then
		local created = Instance.new("UIScale")
		created.Name = "Pulse"
		created.Parent = guiObject
		scale = created
	end
	if not scale then
		return
	end
	scale.Scale = 1 + (amount or 0.18)
	Ui.tween(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
end

-- Jiggles an element sideways around its resting Position. The resting
-- position is remembered in an attribute so overlapping shakes never drift.
function Ui.shake(guiObject: GuiObject, strength: number?)
	local base = guiObject:GetAttribute("ShakeBase")
	if typeof(base) ~= "UDim2" then
		base = guiObject.Position
		guiObject:SetAttribute("ShakeBase", base)
	end
	local rest = base :: UDim2
	local power = strength or 6
	task.spawn(function()
		for i = 1, 6 do
			local offset = (if i % 2 == 0 then 1 else -1) * power * (1 - i / 7)
			guiObject.Position = rest + UDim2.fromOffset(offset, 0)
			task.wait(0.03)
		end
		guiObject.Position = rest
	end)
end

export type Bar = {
	frame: Frame,
	fill: Frame,
	text: TextLabel,
	set: (value: number, max: number) -> (),
	setColor: (color: Color3) -> (),
}

-- A horizontal bar with a lagging "damage trail", a centred "value / max"
-- label, and a red flash and shake whenever the value drops.
function Ui.bar(parent: Instance, size: UDim2, color: Color3, textSize: number): Bar
	local frame = Instance.new("Frame")
	frame.Size = size
	frame.BackgroundColor3 = Colors.woodEdge
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = false
	Ui.corner(frame, 2)
	Ui.stroke(frame, Colors.goldDark, 1)

	local trail = Instance.new("Frame")
	trail.Name = "Trail"
	trail.BackgroundColor3 = Colors.goldLight
	trail.BorderSizePixel = 0
	trail.Size = UDim2.fromScale(1, 1)
	Ui.corner(trail, 2)
	trail.Parent = frame

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	Ui.corner(fill, 2)
	Ui.gradient(fill, Colors.white, Color3.fromRGB(170, 170, 170))
	fill.Parent = frame

	local text = Ui.label(frame, "", textSize, Theme.Fonts.heavy, Colors.parchment)
	text.Size = UDim2.fromScale(1, 1)
	text.TextStrokeTransparency = 0.2
	text.ZIndex = 3

	local baseColor = color
	local lastFraction: number? = nil
	local trailToken = 0

	local bar: Bar
	bar = {
		frame = frame,
		fill = fill,
		text = text,
		set = function(value: number, max: number)
			local safeMax = if max > 0 then max else 1
			local fraction = math.clamp(value / safeMax, 0, 1)
			text.Text = `{math.max(0, math.floor(value + 0.5))} / {math.floor(safeMax + 0.5)}`
			local goal = UDim2.fromScale(fraction, 1)
			if lastFraction == nil then
				fill.Size = goal
				trail.Size = goal
			elseif fraction < lastFraction then
				-- Took damage: the fill drops now, the trail follows a moment later.
				Ui.tween(fill, Theme.Tween.bar, { Size = goal })
				trailToken += 1
				local token = trailToken
				task.delay(0.35, function()
					if token == trailToken then
						Ui.tween(trail, Theme.Tween.slow, { Size = goal })
					end
				end)
				fill.BackgroundColor3 = Colors.crimson
				Ui.tween(fill, Theme.Tween.slow, { BackgroundColor3 = baseColor })
				Ui.shake(frame, 4)
			else
				Ui.tween(fill, Theme.Tween.bar, { Size = goal })
				Ui.tween(trail, Theme.Tween.bar, { Size = goal })
			end
			lastFraction = fraction
		end,
		setColor = function(newColor: Color3)
			baseColor = newColor
			Ui.tween(fill, Theme.Tween.normal, { BackgroundColor3 = newColor })
		end,
	}
	frame.Parent = parent
	return bar
end

return Ui
