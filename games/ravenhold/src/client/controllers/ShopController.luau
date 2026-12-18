--!strict
-- The one SHOP: a big gold button on the right edge (or the B key / gamepad Y)
-- opens a centred panel with WEAPONS, ARMOUR and SOLDIERS tabs. Each card
-- shows the item and a price button that reads OWNED, "Unlocks at wave N",
-- BUY with the price, or how much more gold is needed. Buying asks the
-- server through Remotes.BuyItem and toasts its answer.
-- TutorialController calls ShopController.highlight and ShopController.onOpened.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Weapons = require(Shared.config.Weapons)
local Armor = require(Shared.config.Armor)
local Troops = require(Shared.config.Troops)
local Balance = require(Shared.config.Balance)
local Format = require(Shared.logic.Format)
local ShopRules = require(Shared.logic.ShopRules)
local InputWords = require(Shared.logic.InputWords)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)
local Input = require(script.Parent.Parent.ui.Input)
local NotifyController = require(script.Parent.NotifyController)

local Colors = Theme.Colors
local Fonts = Theme.Fonts

local PANEL_MAX = Vector2.new(920, 580)
local CARD_BODY_HEIGHT = 150 -- card height above the price button
local PRICE_HEIGHT = 46
local TAB_HEIGHT = 46

type Category = "weapon" | "armor" | "troop"

-- One shop item, whatever its catalogue.
type Item = {
	category: Category,
	id: string,
	name: string,
	blurb: string,
	stats: string,
	price: number,
	unlockWave: number,
	armorTier: number?,
}

type Card = {
	item: Item,
	frame: Frame,
	button: TextButton,
	shade: Frame,
	busy: boolean,
}

local ShopController = {}

local player = State.player

-- Built in Init
local uiScale: UIScale
local backdropGui: ScreenGui
local backdrop: TextButton
local shopButton: TextButton
local shopKeyLabel: TextLabel
local glow: Frame
local glowTween: Tween
local panel: Frame
local panelScale: UIScale
local goldText: TextLabel
local closeButton: TextButton
local subheader: TextLabel
local scroll: ScrollingFrame
local grid: UIGridLayout
local tabButtons: { [Category]: TextButton } = {}

local cards: { Card } = {}
local currentTab: Category = "weapon"
local open = false
local openToken = 0
local folder: Instance? = nil
local openedCallbacks: { () -> () } = {}

local TAB_ORDER: { Category } = { "weapon", "armor", "troop" }
local TAB_TITLES: { [Category]: string } = { weapon = "WEAPONS", armor = "ARMOUR", troop = "SOLDIERS" }

local function stateNumber(name: string, default: number): number
	return if folder then State.number(folder, name, default) else default
end

-- Every item in shop order, from the config catalogues.
local function catalogue(): { Item }
	local items: { Item } = {}
	for _, weapon in Weapons do
		table.insert(items, {
			category = "weapon" :: Category,
			id = weapon.id,
			name = weapon.name,
			blurb = weapon.blurb,
			stats = `⚔️ {weapon.damage} damage · {Format.perSecond(weapon.cooldown)}/s · {weapon.reach} reach`,
			price = weapon.price,
			unlockWave = weapon.unlockWave,
		})
	end
	for _, armor in Armor do
		table.insert(items, {
			category = "armor" :: Category,
			id = armor.id,
			name = armor.name,
			blurb = armor.blurb,
			stats = if armor.bonusHealth == 0 and armor.reduction == 0
				then "The padded coat every knight starts in"
				else `❤️ +{armor.bonusHealth} health · 🛡️ -{Format.percent(armor.reduction)} damage`,
			price = armor.price,
			unlockWave = armor.unlockWave,
			armorTier = armor.tier,
		})
	end
	for _, troop in Troops do
		table.insert(items, {
			category = "troop" :: Category,
			id = troop.id,
			name = troop.name,
			blurb = troop.blurb,
			stats = `❤️ {troop.health} health · ⚔️ {troop.damage} damage · {if troop.role == "ranged"
				then "Ranged"
				else "Melee"}`,
			price = troop.price,
			unlockWave = troop.unlockWave,
		})
	end
	return items
end

-- Whether the player already has this item.
local function isOwned(item: Item, owned: { [string]: boolean }, armorTier: number): boolean
	if item.category == "weapon" then
		return owned[item.id] == true
	elseif item.category == "armor" then
		return ShopRules.armorOwned(item.armorTier or 0, armorTier)
	end
	return false
end

-- Repaints every card, the gold counter and the subheader from current state.
local function refresh()
	local gold = State.number(player, StateNames.GOLD, 0)
	local armorTier = State.number(player, StateNames.ARMOR_TIER, 0)
	local owned = ShopRules.parseOwned(State.string(player, StateNames.OWNED_WEAPONS, ""))
	local wave = stateNumber(StateNames.WAVE, 0)

	goldText.Text = Format.thousands(gold)

	if currentTab == "troop" then
		local melee = math.floor(stateNumber(StateNames.MELEE_TROOPS, 0))
		local ranged = math.floor(stateNumber(StateNames.RANGED_TROOPS, 0))
		subheader.Text = `Melee {melee}/{Balance.MAX_MELEE_TROOPS} · Crossbowmen {ranged}/{Balance.MAX_RANGED_TROOPS}`
	elseif currentTab == "armor" then
		local wearing = Armor[1].name
		for _, armor in Armor do
			if armor.tier == armorTier then
				wearing = armor.name
			end
		end
		subheader.Text = `Wearing: {wearing}`
	else
		subheader.Text = "New weapons go in your backpack."
	end

	for _, card in cards do
		card.frame.Visible = card.item.category == currentTab
		if card.busy then
			continue
		end
		local item = card.item
		local state = ShopRules.state(item.price, item.unlockWave, isOwned(item, owned, armorTier), gold, wave)
		card.shade.Visible = state == "locked"
		if state == "owned" then
			card.button.Text = "OWNED ✓"
			Ui.styleButton(card.button, "royal")
		elseif state == "locked" then
			card.button.Text = `🔒 Wave {item.unlockWave} · {Format.thousands(item.price)} gold`
			Ui.styleButton(card.button, "dim")
		elseif state == "affordable" then
			card.button.Text = `BUY  {Format.thousands(item.price)}`
			Ui.styleButton(card.button, "gold")
		else
			card.button.Text = `Need {Format.thousands(math.ceil(item.price - gold))} more gold`
			Ui.styleButton(card.button, "dim")
		end
		card.button:SetAttribute("CardState", state)
	end
end

-- Sizes that depend on touch vs mouse and on the screen scale.
local function relayout()
	local priceHeight = Ui.touchHeight(uiScale, PRICE_HEIGHT)
	local tabHeight = Ui.touchHeight(uiScale, TAB_HEIGHT)
	local closeSize = Ui.touchHeight(uiScale, 44)

	closeButton.Size = UDim2.fromOffset(closeSize, closeSize)
	for i, category in TAB_ORDER do
		local tab = tabButtons[category]
		tab.Size = UDim2.new(1 / 3, -8, 0, tabHeight)
		tab.Position = UDim2.new((i - 1) / 3, 4, 0, 70)
	end
	local subY = 70 + tabHeight + 8
	subheader.Position = UDim2.fromOffset(20, subY)
	local scrollY = subY + 30
	scroll.Position = UDim2.fromOffset(16, scrollY)
	scroll.Size = UDim2.new(1, -32, 1, -(scrollY + 14))
	grid.CellSize = UDim2.new(1 / 3, -10, 0, CARD_BODY_HEIGHT + priceHeight + 12)
	for _, card in cards do
		card.button.Size = UDim2.new(1, -20, 0, priceHeight)
	end

	shopKeyLabel.Text = InputWords.shopKey(Input.kind())
	shopKeyLabel.Visible = shopKeyLabel.Text ~= ""
end

local function selectTab(category: Category)
	currentTab = category
	for name, tab in tabButtons do
		Ui.styleButton(tab, if name == category then "gold" else "wood")
	end
	scroll.CanvasPosition = Vector2.zero
	refresh()
end

local function buy(card: Card)
	if card.busy then
		return
	end
	local state = card.button:GetAttribute("CardState")
	if state == "owned" then
		return
	elseif state == "locked" then
		NotifyController.toast(`Unlocks at wave {card.item.unlockWave}`)
		return
	elseif state == "expensive" then
		NotifyController.toast("Not enough gold")
		Ui.shake(card.button, 5)
		return
	end

	card.busy = true
	card.button.Text = "…"
	card.button.Active = false
	local called, ok, message = pcall(function()
		return Remotes.BuyItem:InvokeServer(card.item.category, card.item.id)
	end)
	card.busy = false
	card.button.Active = true
	if not called then
		NotifyController.toast("The shop is busy. Try again!")
	elseif typeof(message) == "string" and message ~= "" then
		NotifyController.toast(message)
	elseif ok == true then
		NotifyController.toast(`Bought {card.item.name}!`)
	end
	if called and ok == true then
		Ui.pulse(card.frame, 0.06)
	end
	refresh()
end

local function makeCard(item: Item, order: number): Card
	local frame = Instance.new("Frame")
	frame.Name = item.id
	frame.LayoutOrder = order
	frame.BackgroundColor3 = Colors.white
	frame.BackgroundTransparency = 0.1
	frame.BorderSizePixel = 0
	Ui.gradient(frame, Color3.fromRGB(74, 54, 36), Color3.fromRGB(40, 28, 19))
	Ui.corner(frame, 8)
	Ui.stroke(frame, Colors.goldDark, 2)
	Ui.padding(frame, 10, 8)

	local name = Ui.label(frame, item.name, 26, Fonts.title, Colors.gold)
	name.Size = UDim2.new(1, 0, 0, 30)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextScaled = true
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = 26
	constraint.Parent = name

	local blurb = Ui.label(frame, item.blurb, 17, Fonts.body, Colors.parchment)
	blurb.Size = UDim2.new(1, 0, 0, 62)
	blurb.Position = UDim2.fromOffset(0, 34)
	blurb.TextXAlignment = Enum.TextXAlignment.Left
	blurb.TextYAlignment = Enum.TextYAlignment.Top

	local stats = Ui.label(frame, item.stats, 15, Fonts.body, Colors.parchmentDark)
	stats.Size = UDim2.new(1, 0, 0, 38)
	stats.Position = UDim2.fromOffset(0, 98)
	stats.TextXAlignment = Enum.TextXAlignment.Left
	stats.TextYAlignment = Enum.TextYAlignment.Top

	local button = Ui.button(frame, "", 22, "gold")
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.fromScale(0.5, 1)
	-- Inside the padding: fill the card's width.
	button.Size = UDim2.new(1, 0, 0, PRICE_HEIGHT)

	-- Greys out a card that is still locked.
	local shade = Instance.new("Frame")
	shade.Size = UDim2.new(1, 20, 1, 16)
	shade.Position = UDim2.fromOffset(-10, -8)
	shade.BackgroundColor3 = Colors.black
	shade.BackgroundTransparency = 0.5
	shade.BorderSizePixel = 0
	shade.Visible = false
	Ui.corner(shade, 8)
	shade.Parent = frame

	frame.Parent = scroll
	local card: Card = { item = item, frame = frame, button = button, shade = shade, busy = false }
	button.Activated:Connect(function()
		buy(card)
	end)
	return card
end

function ShopController.isOpen(): boolean
	return open
end

function ShopController.open()
	if open then
		return
	end
	open = true
	openToken += 1
	relayout()
	refresh()

	backdropGui.Enabled = true
	backdrop.BackgroundTransparency = 1
	Ui.tween(backdrop, Theme.Tween.normal, { BackgroundTransparency = 0.45 })
	panel.Visible = true
	panel.Position = UDim2.new(0.5, 0, 0.5, 40)
	panelScale.Scale = 0.92
	Ui.tween(panel, Theme.Tween.slide, { Position = UDim2.fromScale(0.5, 0.5) })
	Ui.tween(panelScale, Theme.Tween.slide, { Scale = 1 })

	if Input.kind() == "Gamepad" then
		local first = tabButtons[currentTab]
		GuiService.SelectedObject = first
	end

	for _, callback in openedCallbacks do
		task.spawn(callback)
	end
end

function ShopController.close()
	if not open then
		return
	end
	open = false
	openToken += 1
	local token = openToken
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	end
	Ui.tween(backdrop, Theme.Tween.fast, { BackgroundTransparency = 1 })
	Ui.tween(panelScale, Theme.Tween.fast, { Scale = 0.92 })
	local tween = Ui.tween(panel, Theme.Tween.fast, { Position = UDim2.new(0.5, 0, 0.5, 40) })
	tween.Completed:Once(function()
		if token == openToken then
			panel.Visible = false
			backdropGui.Enabled = false
		end
	end)
end

function ShopController.toggle()
	if open then
		ShopController.close()
	else
		ShopController.open()
	end
end

-- Pulses a gold glow around the SHOP button (used by the tutorial).
function ShopController.highlight(on: boolean)
	glow.Visible = on
	if on then
		glowTween:Play()
	else
		glowTween:Cancel()
	end
end

-- Calls `callback` each time the shop opens. Returns a function that stops it.
function ShopController.onOpened(callback: () -> ()): () -> ()
	table.insert(openedCallbacks, callback)
	return function()
		local index = table.find(openedCallbacks, callback)
		if index then
			table.remove(openedCallbacks, index)
		end
	end
end

local function buildButton(root: Frame)
	shopButton = Ui.button(root, "SHOP", 32, "gold")
	shopButton.Name = "ShopButton"
	shopButton.AnchorPoint = Vector2.new(1, 0.5)
	-- Above the middle, clear of the touch jump button in the bottom-right.
	shopButton.Position = UDim2.new(1, -14, 0.45, 0)
	shopButton.Size = UDim2.fromOffset(118, 100)
	shopButton.FontFace = Fonts.title
	shopButton.ZIndex = 2

	shopKeyLabel = Ui.label(shopButton, "B", 16, Fonts.heavy, Colors.ink)
	shopKeyLabel.AnchorPoint = Vector2.new(0.5, 1)
	shopKeyLabel.Size = UDim2.fromOffset(28, 22)
	shopKeyLabel.Position = UDim2.new(0.5, 0, 1, -6)
	shopKeyLabel.TextStrokeTransparency = 1
	shopKeyLabel.BackgroundTransparency = 0.3
	shopKeyLabel.BackgroundColor3 = Colors.parchment
	Ui.corner(shopKeyLabel, 6)
	shopButton.TextYAlignment = Enum.TextYAlignment.Center

	-- The tutorial glow: a gold ring around the button that breathes.
	glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.new(1, 16, 1, 16)
	glow.BackgroundColor3 = Colors.goldLight
	glow.BackgroundTransparency = 0.6
	glow.Visible = false
	glow.ZIndex = 1
	Ui.corner(glow, 16)
	Ui.stroke(glow, Colors.goldLight, 4)
	glow.Parent = shopButton
	glowTween = TweenService:Create(
		glow,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.new(1, 34, 1, 34), BackgroundTransparency = 0.9 }
	)
end

local function buildPanel(root: Frame)
	panel = Ui.panel(root, UDim2.new(1, -40, 1, -30), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.Name = "ShopPanel"
	panel.Visible = false
	panel.ZIndex = 3
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = PANEL_MAX
	sizeLimit.Parent = panel
	panelScale = Instance.new("UIScale")
	panelScale.Parent = panel

	local title = Ui.label(panel, "SHOP", 42, Fonts.title, Colors.gold)
	title.Size = UDim2.fromOffset(200, 50)
	title.Position = UDim2.fromOffset(20, 10)
	title.TextXAlignment = Enum.TextXAlignment.Left

	-- Gold in the header, so the price buttons make sense at a glance.
	local goldBox = Ui.box(panel, UDim2.fromOffset(220, 44), UDim2.new(1, -86, 0, 14), Vector2.new(1, 0))
	local coin = Ui.coin(goldBox, 32)
	coin.AnchorPoint = Vector2.new(1, 0.5)
	coin.Position = UDim2.new(1, -150, 0.5, 0)
	goldText = Ui.label(goldBox, "0", 34, Fonts.heavy, Colors.gold)
	goldText.AnchorPoint = Vector2.new(1, 0.5)
	goldText.Size = UDim2.fromOffset(140, 40)
	goldText.Position = UDim2.fromScale(1, 0.5)
	goldText.TextXAlignment = Enum.TextXAlignment.Left

	-- A plain X: the button font has no ✕ glyph.
	closeButton = Ui.button(panel, "X", 28, "crimson")
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -14, 0, 12)
	closeButton.Size = UDim2.fromOffset(44, 44)
	closeButton.Activated:Connect(ShopController.close)

	local tabs = Ui.box(panel, UDim2.new(1, -32, 0, 0), UDim2.fromOffset(16, 0))
	tabs.Name = "Tabs"
	for _, category in TAB_ORDER do
		local tab = Ui.button(tabs, TAB_TITLES[category], 24, "wood")
		tab.Name = category
		tab.Activated:Connect(function()
			selectTab(category)
		end)
		tabButtons[category] = tab
	end

	subheader = Ui.label(panel, "", 20, Fonts.heavy, Colors.parchmentDark)
	subheader.Size = UDim2.new(1, -40, 0, 24)
	subheader.TextXAlignment = Enum.TextXAlignment.Left

	scroll = Instance.new("ScrollingFrame")
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 8
	scroll.ScrollBarImageColor3 = Colors.gold
	scroll.CanvasSize = UDim2.fromScale(0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = panel
	local scrollPadding = Instance.new("UIPadding")
	scrollPadding.PaddingTop = UDim.new(0, 4)
	scrollPadding.PaddingLeft = UDim.new(0, 4)
	scrollPadding.PaddingRight = UDim.new(0, 12)
	scrollPadding.PaddingBottom = UDim.new(0, 4)
	scrollPadding.Parent = scroll
	grid = Instance.new("UIGridLayout")
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	for i, item in catalogue() do
		table.insert(cards, makeCard(item, i))
	end
end

function ShopController.Init()
	-- The dark backdrop covers the whole screen, top bar included; clicking it
	-- closes the shop.
	backdropGui = Instance.new("ScreenGui")
	backdropGui.Name = "ShopBackdrop"
	backdropGui.ResetOnSpawn = false
	backdropGui.IgnoreGuiInset = true
	backdropGui.DisplayOrder = 9
	backdropGui.Enabled = false
	backdrop = Instance.new("TextButton")
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Selectable = false
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Colors.black
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Parent = backdropGui
	backdropGui.Parent = player:WaitForChild("PlayerGui")

	local _, root, screenScale = Ui.screen("Shop", 10, false)
	uiScale = screenScale
	buildButton(root)
	buildPanel(root)
	selectTab("weapon")
	relayout()
end

function ShopController.Start()
	shopButton.Activated:Connect(ShopController.toggle)
	backdrop.Activated:Connect(ShopController.close)

	-- B on keyboard, Y on gamepad, through the Input Action System.
	local context = Instance.new("InputContext")
	context.Name = "ShopInput"
	local action = Instance.new("InputAction")
	action.Name = "ToggleShop"
	action.Parent = context
	for _, keyCode in { Enum.KeyCode.B, Enum.KeyCode.ButtonY } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = keyCode
		binding.Parent = action
	end
	context.Parent = backdropGui
	action.Pressed:Connect(ShopController.toggle)

	Input.onChanged(relayout)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(relayout)

	State.watch(player, { StateNames.GOLD, StateNames.ARMOR_TIER, StateNames.OWNED_WEAPONS }, refresh)
	task.spawn(function()
		local gameState = State.waitForFolder()
		folder = gameState
		State.watch(gameState, { StateNames.WAVE, StateNames.MELEE_TROOPS, StateNames.RANGED_TROOPS }, refresh)
		refresh()
	end)
end

return ShopController
