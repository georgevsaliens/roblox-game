--!strict
-- Ravenhold's look: colours, fonts and animation timings shared by every UI
-- controller. Sizes are in design pixels; Ui.screen scales them to the screen.

local Theme = {}

Theme.Colors = {
	wood = Color3.fromRGB(30, 21, 15), -- panel body, near-black brown
	woodLight = Color3.fromRGB(58, 41, 27),
	woodEdge = Color3.fromRGB(16, 11, 8),
	iron = Color3.fromRGB(70, 70, 78),
	ironDark = Color3.fromRGB(34, 34, 40),
	gold = Color3.fromRGB(238, 190, 76),
	goldLight = Color3.fromRGB(255, 226, 140),
	goldDark = Color3.fromRGB(150, 104, 28),
	parchment = Color3.fromRGB(244, 230, 196),
	parchmentDark = Color3.fromRGB(214, 192, 146),
	ink = Color3.fromRGB(52, 34, 18),
	crimson = Color3.fromRGB(200, 38, 46),
	crimsonDark = Color3.fromRGB(110, 16, 22),
	royal = Color3.fromRGB(52, 88, 186),
	royalDark = Color3.fromRGB(24, 40, 96),
	pink = Color3.fromRGB(236, 120, 172),
	green = Color3.fromRGB(96, 186, 88),
	muted = Color3.fromRGB(150, 138, 118),
	white = Color3.fromRGB(255, 255, 255),
	black = Color3.fromRGB(0, 0, 0),
}

Theme.Fonts = {
	-- Medieval display face for titles and banners.
	title = Font.fromEnum(Enum.Font.Fondamento),
	-- Heavy, very readable faces for numbers and instructions.
	heavy = Font.fromEnum(Enum.Font.BuilderSansExtraBold),
	body = Font.fromEnum(Enum.Font.BuilderSansBold),
}

-- Panel body transparency (slightly see-through wood).
Theme.PANEL_TRANSPARENCY = 0.12

-- Design canvas: the UI is laid out for this size and scaled to the screen.
Theme.DESIGN_WIDTH = 1100
Theme.DESIGN_HEIGHT = 600
Theme.MIN_SCALE = 0.5
Theme.MAX_SCALE = 1.3
-- Smallest button height on touch screens, in real (scaled) pixels.
Theme.TOUCH_MIN_PX = 56

Theme.Tween = {
	fast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	normal = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	slow = TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	bar = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	slide = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	fadeOut = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
}

return Theme
