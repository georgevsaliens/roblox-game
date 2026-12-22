--!strict
-- The boon draft on screen. In a break the three boons on offer stand in the
-- middle of the screen: 1 / 2 / 3, a click, a tap, or stick and A takes one.
-- They never hold up the fight: when a wave starts, or on X (gamepad B), they
-- fold into a "Choose a boon" button on the left edge. Beside it a strip of
-- badges shows the boons held, and opens a list of what each does. C (D-pad
-- left) opens and folds whichever there is. The server makes the offers and
-- checks the pick; this only reads the player's attributes.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Catalogue = require(Shared.config.Boons)
local Boons = require(Shared.logic.Boons)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)
local Input = require(script.Parent.Parent.ui.Input)
local Modal = require(script.Parent.Parent.ui.Modal)
local EffectsController = require(script.Parent.EffectsController)
local NotifyController = require(script.Parent.NotifyController)
local ShopController = require(script.Parent.ShopController)
local SummaryController = require(script.Parent.SummaryController)

local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Phases = StateNames.Phases

local CARDS = 3
local TOUCH_PX = 44 -- smallest touch target, in real pixels
local SMALL_SCREEN = 0.7 -- below this UI scale, text is drawn larger

-- Where things go, in design pixels. The cards stand between the tutorial card
-- on the left and the START WAVE button on the right, under the HUD's bars and
-- above the knight's health.
local PANEL_TOP = 132
local PANEL_MAX_WIDTH = 560
local PANEL_MIN_WIDTH = 400
local LEFT_CLEAR = 349
local RIGHT_CLEAR = 262
local HEADER_HEIGHT = 60
local CARD_HEIGHT = 100
local CARD_GAP = 6
local BADGE = 56
local EDGE_X = 16
local EDGE_TOP = 0.4 -- of the screen's height
local STRIP_BADGE = 38
local STRIP_COLUMNS = 2

local REVEAL = TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local REVEAL_STAGGER = 0.05
-- A click already on its way when the cards appear must not take one; the
-- number keys work at once.
local CLICK_GUARD = 0.3
local PICK_SECONDS = 0.24 -- how long the chosen card shows before moving on
local PICK_TIMEOUT = 1.5 -- unlock the cards if the server never answers
-- The backpack comes back a moment after the cards close, so the number that
-- picked a boon does not also change weapon.
local BACKPACK_DELAY = 0.2
local TICK_SECONDS = 0.1

-- Rarity reads as a colour, a word and a number of diamonds.
type RarityLook = { word: string, pips: number, color: Color3 }
local RARITY: { [Catalogue.Rarity]: RarityLook } = {
	common = { word = "COMMON", pips = 1, color = Color3.fromRGB(214, 192, 146) },
	rare = { word = "RARE", pips = 2, color = Color3.fromRGB(128, 184, 224) },
	epic = { word = "EPIC", pips = 3, color = Color3.fromRGB(214, 160, 236) },
}

type View = "draft" | "list"
type Card = {
	button: TextButton,
	scale: UIScale,
	stroke: UIStroke,
	badge: TextLabel,
	key: TextLabel,
	name: TextLabel,
	blurb: TextLabel,
	tag: TextLabel,
	pips: { Frame },
	y: number, -- resting position in the panel
}

local BoonController = {}

local player = State.player

-- Built in Init
local gui: ScreenGui
local uiScale: UIScale
local panel: Frame
local header: Frame
local title: TextLabel
local hint: TextLabel
local closeButton: TextButton
local cards: { Card } = {}
local list: ScrollingFrame
local edge: Frame
local openButton: TextButton
local strip: TextButton
local pickContext: InputContext

local folder: Instance? = nil
local wanted: View? = nil -- what the player wants open
local shown: View? = nil -- what is open
local shownDraft = "" -- the offer and boons the cards were painted from
local shownHeld: string? = nil -- the boons the strip was painted from
local revealedAt = 0
local pickedAt: number? = nil -- os.clock() of a pick being shown or confirmed
local boonsAtPick = ""
local everPicked = false
local lastPhase = ""
local backpackHidden = false
local closedAt = 0
local tutorialCard: GuiObject? = nil

local function phase(): string
	return if folder then State.string(folder, StateNames.PHASE, "") else ""
end

local function heldText(): string
	return State.string(player, StateNames.BOONS, "")
end

local function offerText(): string
	return State.string(player, StateNames.BOON_OFFER, "")
end

-- A size in design pixels that is at least 44 real pixels on touch screens.
local function touchSize(size: number): number
	if Input.isTouch() and uiScale.Scale > 0 then
		return math.max(size, math.ceil(TOUCH_PX / uiScale.Scale))
	end
	return size
end

local function textSize(size: number): number
	return if uiScale.Scale < SMALL_SCREEN then size + 4 else size
end

-- Shrinks a label's text to fit its box, starting from `size`.
local function fit(label: TextLabel, size: number)
	label.TextScaled = true
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = label
end

local function ordinal(n: number): string
	return if n == 2 then "2nd" elseif n == 3 then "3rd" else `{n}th`
end

-- Whether the tutorial's card is on screen; the edge column then moves aside.
local function tutorialShowing(): boolean
	if not tutorialCard then
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local screen = playerGui and playerGui:FindFirstChild("Tutorial")
		local found = screen and screen:FindFirstChild("TutorialCard", true)
		tutorialCard = if found and found:IsA("GuiObject") then found else nil
	end
	return tutorialCard ~= nil and tutorialCard.Visible
end

-- Painting ------------------------------------------------------------------

local function paintBadge(badge: TextLabel, boon: Boons.Boon)
	badge.Text = string.sub(boon.name, 1, 2) -- different for every boon
	badge.TextColor3 = RARITY[boon.rarity].color
	local stroke = badge:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = RARITY[boon.rarity].color
	end
end

local function makeBadge(parent: Instance, size: number, text: number): TextLabel
	local badge = Ui.label(parent, "", text, Fonts.heavy, Colors.parchment)
	badge.Size = UDim2.fromOffset(size, size)
	badge.TextWrapped = false
	badge.BackgroundTransparency = 0.1
	badge.BackgroundColor3 = Colors.woodEdge
	badge.BorderSizePixel = 0
	Ui.corner(badge, 6)
	Ui.stroke(badge, Colors.gold, 2)
	return badge
end

local function paintHeader(view: View)
	local kind = Input.kind()
	if view == "list" then
		title.Text = "Your boons"
		hint.Text = "Each stack adds its bonus again."
		return
	end
	local pending = math.floor(State.number(player, StateNames.BOONS_PENDING, 1))
	if not everPicked and heldText() == "" then
		title.Text = "Pick one. It lasts the whole siege."
	elseif pending > 1 then
		title.Text = `Choose a boon ({pending} waiting)`
	else
		title.Text = "Choose a boon"
	end
	if kind == "Gamepad" then
		hint.Text = "Stick to choose, A to take, B for later"
	elseif kind == "Touch" then
		hint.Text = "Tap one, or X for later"
	else
		hint.Text = "Press 1, 2 or 3, or click. C for later"
	end
end

local function paintCards()
	local ids = string.split(offerText(), ",")
	local held = Boons.decode(heldText())
	local keyboard = Input.kind() == "KeyboardAndMouse"
	for i, card in cards do
		local boon = if ids[i] then Boons.byId(ids[i]) else nil
		card.button.Visible = boon ~= nil
		if not boon then
			continue
		end
		local look = RARITY[boon.rarity]
		paintBadge(card.badge, boon)
		card.key.Visible = keyboard
		card.name.Text = boon.name
		card.blurb.Text = boon.blurb
		local stacks = held[boon.id] or 0
		card.tag.Text = if stacks > 0 then `{look.word} · {ordinal(stacks + 1)} stack` else look.word
		card.tag.TextColor3 = look.color
		card.stroke.Color = look.color
		card.stroke.Thickness = 2
		card.button.BackgroundTransparency = 0.05
		for p, pip in card.pips do
			pip.Visible = p <= look.pips
			pip.BackgroundColor3 = look.color
		end
	end
end

local function paintList()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local held = Boons.decode(heldText())
	for order, boon in Catalogue do
		local stacks = held[boon.id]
		if not stacks then
			continue
		end
		local row = Ui.box(list, UDim2.new(1, -14, 0, 66), UDim2.new())
		row.LayoutOrder = order
		local badge = makeBadge(row, 44, textSize(18))
		badge.Position = UDim2.fromOffset(4, 11)
		paintBadge(badge, boon)
		local name =
			Ui.label(row, if stacks > 1 then `{boon.name}  x{stacks}` else boon.name, 24, Fonts.title, Colors.goldLight)
		name.Position = UDim2.fromOffset(60, 2)
		name.Size = UDim2.new(1, -64, 0, 28)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local blurb = Ui.label(row, boon.blurb, textSize(17), Fonts.body, Colors.parchment)
		blurb.Position = UDim2.fromOffset(60, 29)
		blurb.Size = UDim2.new(1, -64, 0, 36)
		fit(blurb, textSize(17))
		blurb.TextXAlignment = Enum.TextXAlignment.Left
		blurb.TextYAlignment = Enum.TextYAlignment.Top
	end
end

-- The strip shows as many badges as fit its few rows, then "+N" for the rest.
local function paintStrip()
	local held = Boons.decode(heldText())
	for _, child in strip:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local owned: { Boons.Boon } = {}
	for _, boon in Catalogue do
		if held[boon.id] then
			table.insert(owned, boon)
		end
	end
	local room = STRIP_COLUMNS * (if Input.isTouch() then 2 else 3)
	local badges = if #owned > room then room - 1 else #owned
	for i = 1, badges do
		local boon = owned[i]
		local badge = makeBadge(strip, STRIP_BADGE, textSize(17))
		badge.LayoutOrder = i
		paintBadge(badge, boon)
		if held[boon.id] > 1 then
			local count = Ui.label(badge, tostring(held[boon.id]), textSize(13), Fonts.heavy, Colors.goldLight)
			count.AnchorPoint = Vector2.new(1, 1)
			count.Position = UDim2.new(1, 3, 1, 4)
			count.Size = UDim2.fromOffset(18, 18)
			count.BackgroundTransparency = 0
			count.BackgroundColor3 = Colors.wood
			Ui.corner(count, 4)
		end
	end
	if #owned > badges then
		local more = makeBadge(strip, STRIP_BADGE, textSize(16))
		more.LayoutOrder = badges + 1
		more.Text = `+{#owned - badges}`
	end
	local cells = math.min(#owned, room)
	local columns = math.min(cells, STRIP_COLUMNS)
	local rows = math.ceil(cells / STRIP_COLUMNS)
	strip.Size = UDim2.fromOffset(
		touchSize(columns * STRIP_BADGE + (columns - 1) * 6 + 12),
		touchSize(rows * STRIP_BADGE + (rows - 1) * 6 + 12)
	)
end

-- Layout --------------------------------------------------------------------

local function relayout()
	local s = math.max(uiScale.Scale, 0.01)
	local width, height = gui.AbsoluteSize.X / s, gui.AbsoluteSize.Y / s
	if width <= 0 or height <= 0 then
		return
	end
	local panelWidth = math.clamp(width - LEFT_CLEAR - RIGHT_CLEAR, PANEL_MIN_WIDTH, PANEL_MAX_WIDTH)
	local closeSize = touchSize(44)
	local headerHeight = math.max(HEADER_HEIGHT, closeSize)
	local panelHeight = headerHeight + CARDS * (CARD_HEIGHT + CARD_GAP)
	-- Centred, or just right of the tutorial card where the screen is narrow.
	local centreX = math.max(width / 2, math.min(LEFT_CLEAR, width - panelWidth) + panelWidth / 2)
	panel.Size = UDim2.fromOffset(panelWidth, panelHeight)
	panel.Position = UDim2.fromOffset(centreX, math.max(PANEL_TOP, (height - panelHeight) / 2))

	header.Size = UDim2.new(1, 0, 0, headerHeight)
	closeButton.Size = UDim2.fromOffset(closeSize, closeSize)
	fit(title, textSize(26))
	title.Size = UDim2.new(1, -closeSize - 28, 0.5, 2)
	fit(hint, textSize(17))
	hint.Size = UDim2.new(1, -closeSize - 28, 0.5, -4)
	for i, card in cards do
		card.y = headerHeight + CARD_GAP + (i - 1) * (CARD_HEIGHT + CARD_GAP) + CARD_HEIGHT / 2
		card.button.Position = UDim2.new(0.5, 0, 0, card.y)
		card.tag.TextSize = textSize(15)
	end
	list.Position = UDim2.fromOffset(0, headerHeight + CARD_GAP)
	list.Size = UDim2.new(1, 0, 1, -headerHeight - CARD_GAP)

	openButton.TextSize = textSize(19)
	openButton.Size = UDim2.fromOffset(if Input.kind() == "Gamepad" then 300 else 230, touchSize(48))
end

local function reveal()
	revealedAt = os.clock()
	if GuiService.ReducedMotionEnabled then
		for _, card in cards do
			card.scale.Scale = 1
			card.button.Position = UDim2.new(0.5, 0, 0, card.y)
		end
		return
	end
	EffectsController.sound("swing", nil, 0.5, 0.8)
	for i, card in cards do
		local info =
			TweenInfo.new(REVEAL.Time, REVEAL.EasingStyle, REVEAL.EasingDirection, 0, false, (i - 1) * REVEAL_STAGGER)
		card.scale.Scale = 0.7
		card.button.Position = UDim2.new(0.5, 0, 0, card.y + 30)
		Ui.tween(card.scale, info, { Scale = 1 })
		Ui.tween(card.button, info, { Position = UDim2.new(0.5, 0, 0, card.y) })
	end
end

-- Opening and closing ---------------------------------------------------------

local function setBackpackHidden(hidden: boolean)
	if hidden == backpackHidden then
		return
	end
	-- Fails for a moment after joining; the next tick tries again.
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not hidden)
	end)
	if ok then
		backpackHidden = hidden
	end
end

local function selectFirst()
	if shown and Input.kind() == "Gamepad" then
		GuiService.SelectedObject = if shown == "draft" then cards[1].button else closeButton
	end
end

-- Brings the screen in line with the attributes, the phase and what the player
-- wants open. Runs on every change and ten times a second, since the shop and
-- the summary do not tell when they close.
local function sync()
	local now = os.clock()
	local currentPhase = phase()
	if currentPhase ~= lastPhase then
		lastPhase = currentPhase
		-- A break opens the cards; a wave or the end of the siege folds them.
		wanted = if currentPhase == Phases.PREPARE then "draft" :: View else nil
	end

	local picked = pickedAt
	local settling = false -- a pick is still being shown or confirmed
	if picked then
		local confirmed = heldText() ~= boonsAtPick
		if (confirmed and now - picked >= PICK_SECONDS) or now - picked >= PICK_TIMEOUT then
			pickedAt = nil
			shownDraft = ""
		else
			settling = true
		end
	end

	local offered = offerText() ~= ""
	local holding = heldText() ~= ""
	local playing = currentPhase == Phases.PREPARE or currentPhase == Phases.WAVE
	local blocked = not playing or ShopController.isOpen() or SummaryController.isOpen()
	local view: View? = nil
	if not blocked then
		if wanted == "draft" and (offered or settling) then
			view = "draft" :: View
		elseif wanted == "list" and holding then
			view = "list" :: View
		end
	end

	local changed = view ~= shown
	if changed then
		if shown == "draft" then
			closedAt = now
		end
		shown = view
		panel.Visible = view ~= nil
		list.Visible = view == "list"
		pickContext.Enabled = view ~= nil
		Modal.set("boons", view ~= nil)
		NotifyController.hideCentre(view ~= nil)
		if view ~= "draft" then
			for _, card in cards do
				card.button.Visible = false
			end
		end
		local selected = GuiService.SelectedObject
		if not view and selected and selected:IsDescendantOf(panel) then
			GuiService.SelectedObject = nil
		end
	end
	if view then
		paintHeader(view)
	end
	if view == "draft" and not settling then
		local draft = `{offerText()}|{heldText()}`
		if changed or draft ~= shownDraft then
			shownDraft = draft
			paintCards()
			reveal()
			selectFirst()
		end
	elseif view == "list" and changed then
		paintList()
		selectFirst()
	end

	if view == "draft" then
		setBackpackHidden(true)
	elseif now - closedAt >= BACKPACK_DELAY then
		setBackpackHidden(false)
	end

	-- The left edge: the folded draft and the boons held.
	if shownHeld ~= heldText() then
		shownHeld = heldText()
		paintStrip()
	end
	local aside = tutorialShowing()
	edge.Visible = not blocked and not (aside and view ~= nil)
	edge.Position = UDim2.new(0, if aside then LEFT_CLEAR else EDGE_X, EDGE_TOP, 0)
	strip.Visible = holding
	local fold = offered and not view
	if fold then
		local kind = Input.kind()
		local key = if kind == "KeyboardAndMouse" then "[C]  " elseif kind == "Gamepad" then "D-pad left: " else ""
		openButton.Text = `{key}Choose a boon ({math.floor(State.number(player, StateNames.BOONS_PENDING, 1))})`
		if not openButton.Visible and not GuiService.ReducedMotionEnabled then
			Ui.pulse(openButton, 0.15)
		end
	end
	openButton.Visible = fold
end

local function close()
	wanted = nil
	sync()
end

local function toggle()
	if shown then
		close()
		return
	end
	wanted = if offerText() ~= "" then "draft" :: View else "list"
	sync()
end

local function pick(index: number)
	local card = cards[index]
	if shown ~= "draft" or pickedAt or not card.button.Visible then
		return
	end
	pickedAt = os.clock()
	boonsAtPick = heldText()
	everPicked = true
	Remotes.PickBoon:FireServer(index)
	EffectsController.sound("hammer", nil, 0.5, 1.3)

	-- The chosen card swells with a gold edge; the others step back.
	card.stroke.Color = Colors.goldLight
	card.stroke.Thickness = 4
	local still = GuiService.ReducedMotionEnabled
	for i, other in cards do
		if i ~= index then
			other.button.BackgroundTransparency = 0.6
			if not still then
				Ui.tween(other.scale, Theme.Tween.fast, { Scale = 0.88 })
			end
		elseif not still then
			Ui.tween(other.scale, Theme.Tween.fast, { Scale = 1.05 })
		end
	end
end

-- Building --------------------------------------------------------------------

local function buildCard(index: number): Card
	local button = Ui.button(panel, "", 20, "wood")
	button.Name = `Card{index}`
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Size = UDim2.new(1, 0, 0, CARD_HEIGHT)
	button.Visible = false

	local badge = makeBadge(button, BADGE, 26)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 14, 0.5, 0)
	local key = Ui.label(badge, tostring(index), 18, Fonts.heavy, Colors.ink)
	key.AnchorPoint = Vector2.new(0.5, 0.5)
	key.Position = UDim2.fromScale(0, 0)
	key.Size = UDim2.fromOffset(24, 24)
	key.BackgroundTransparency = 0
	key.BackgroundColor3 = Colors.parchment
	key.TextStrokeTransparency = 1
	Ui.corner(key, 4)

	local name = Ui.label(button, "", 26, Fonts.title, Colors.goldLight)
	name.Position = UDim2.fromOffset(84, 6)
	name.Size = UDim2.new(1, -96, 0, 32)
	name.TextXAlignment = Enum.TextXAlignment.Left

	local tag = Ui.box(button, UDim2.fromOffset(260, 32), UDim2.new(1, -12, 0, 6), Vector2.new(1, 0))
	local tagLayout = Ui.list(tag, Enum.FillDirection.Horizontal, 7)
	tagLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	local pips: { Frame } = {}
	for i = 1, 3 do
		local pip = Instance.new("Frame")
		pip.LayoutOrder = i
		pip.Size = UDim2.fromOffset(9, 9)
		pip.Rotation = 45
		pip.BorderSizePixel = 0
		pip.Parent = tag
		table.insert(pips, pip)
	end
	local tagText = Ui.label(tag, "", 16, Fonts.heavy, Colors.parchment)
	tagText.LayoutOrder = 4
	tagText.Size = UDim2.fromOffset(0, 24)
	tagText.AutomaticSize = Enum.AutomaticSize.X
	tagText.TextWrapped = false

	local blurb = Ui.label(button, "", 24, Fonts.body, Colors.parchment)
	blurb.Position = UDim2.fromOffset(84, 38)
	blurb.Size = UDim2.new(1, -96, 0, 56)
	blurb.TextXAlignment = Enum.TextXAlignment.Left
	blurb.TextYAlignment = Enum.TextYAlignment.Top
	fit(blurb, 24)

	button.Activated:Connect(function()
		if os.clock() - revealedAt >= CLICK_GUARD then
			pick(index)
		end
	end)
	return {
		button = button,
		scale = button:FindFirstChildOfClass("UIScale") :: UIScale,
		stroke = button:FindFirstChildOfClass("UIStroke") :: UIStroke,
		badge = badge,
		key = key,
		name = name,
		blurb = blurb,
		tag = tagText,
		pips = pips,
		y = 0,
	}
end

local function buildPanel(root: Frame)
	panel = Ui.box(root, UDim2.new(), UDim2.new(), Vector2.new(0.5, 0))
	panel.Name = "BoonPanel"
	panel.Visible = false

	header = Ui.panel(panel, UDim2.new(1, 0, 0, HEADER_HEIGHT), UDim2.new())
	title = Ui.label(header, "", 26, Fonts.title, Colors.goldLight)
	title.Position = UDim2.fromOffset(16, 2)
	title.TextXAlignment = Enum.TextXAlignment.Left
	hint = Ui.label(header, "", 17, Fonts.body, Colors.parchmentDark)
	hint.Position = UDim2.fromScale(0, 0.5) + UDim2.fromOffset(16, 1)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	closeButton = Ui.button(header, "X", 24, "crimson")
	closeButton.AnchorPoint = Vector2.new(1, 0.5)
	closeButton.Position = UDim2.new(1, -8, 0.5, 0)

	for i = 1, CARDS do
		table.insert(cards, buildCard(i))
	end

	list = Instance.new("ScrollingFrame")
	list.Name = "Held"
	list.BackgroundColor3 = Colors.wood
	list.BackgroundTransparency = Theme.PANEL_TRANSPARENCY
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Colors.gold
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Visible = false
	Ui.corner(list, 10)
	Ui.padding(list, 6)
	local layout = Ui.list(list, Enum.FillDirection.Vertical, 4)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	list.Parent = panel
end

local function buildEdge(root: Frame)
	edge = Ui.box(root, UDim2.fromOffset(330, 140), UDim2.new(0, EDGE_X, EDGE_TOP, 0))
	edge.Name = "BoonEdge"
	edge.Visible = false
	local layout = Ui.list(edge, Enum.FillDirection.Horizontal, 8)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top

	strip = Ui.button(edge, "", 16, "wood")
	strip.Name = "Boons"
	strip.LayoutOrder = 1
	strip.BackgroundTransparency = 0.35
	strip.Visible = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(STRIP_BADGE, STRIP_BADGE)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.FillDirectionMaxCells = STRIP_COLUMNS
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.Parent = strip

	openButton = Ui.button(edge, "", 19, "gold")
	openButton.Name = "ChooseBoon"
	openButton.LayoutOrder = 2
	openButton.Visible = false
end

-- An InputAction in `context` that calls `callback` when any of `keys` is pressed.
local function onKeys(context: InputContext, name: string, keys: { Enum.KeyCode }, callback: () -> ())
	local action = Instance.new("InputAction")
	action.Name = name
	for _, keyCode in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = keyCode
		binding.Parent = action
	end
	action.Parent = context
	action.Pressed:Connect(callback)
end

function BoonController.Init()
	-- Above the banners, which must not hide the choice, and below the summary.
	local screenGui, root, screenScale = Ui.screen("Boons", 25, false)
	gui = screenGui
	uiScale = screenScale
	buildPanel(root)
	buildEdge(root)

	-- While the cards are up, their keys belong to them alone.
	pickContext = Instance.new("InputContext")
	pickContext.Name = "BoonCards"
	pickContext.Priority = 3000
	pickContext.Sink = true
	pickContext.Enabled = false
	pickContext.Parent = gui
end

function BoonController.Start()
	for i, keyCode in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three } do
		onKeys(pickContext, `Pick{i}`, { keyCode }, function()
			pick(i)
		end)
	end
	onKeys(pickContext, "Close", { Enum.KeyCode.ButtonB }, close)
	local context = Instance.new("InputContext")
	context.Name = "BoonToggle"
	onKeys(context, "Toggle", { Enum.KeyCode.C }, toggle)
	onKeys(context, "Open", { Enum.KeyCode.DPadLeft }, function()
		-- With something selected the D-pad is moving through a menu.
		if not shown and not GuiService.SelectedObject then
			toggle()
		end
	end)
	context.Parent = gui

	closeButton.Activated:Connect(close)
	openButton.Activated:Connect(function()
		wanted = "draft" :: View
		sync()
	end)
	strip.Activated:Connect(function()
		wanted = if shown == "list" then nil else "list" :: View
		sync()
	end)

	local function redraw()
		shownHeld = nil
		relayout()
		if shown == "draft" and not pickedAt then
			paintCards()
		end
		sync()
	end
	Input.onChanged(function()
		redraw()
		selectFirst()
	end)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(redraw)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
	relayout()

	-- Falling folds the cards; a knight can open them again while they wait.
	local function onCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(close)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	State.watch(player, { StateNames.BOON_OFFER, StateNames.BOONS_PENDING, StateNames.BOONS }, sync)
	ShopController.onOpened(sync)
	task.spawn(function()
		local gameState = State.waitForFolder()
		folder = gameState
		State.watch(gameState, { StateNames.PHASE }, sync)
		while true do
			sync()
			task.wait(TICK_SECONDS)
		end
	end)
end

return BoonController
