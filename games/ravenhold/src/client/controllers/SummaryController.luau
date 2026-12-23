--!strict
-- The end-of-siege screen. On Remotes.Summary an overlay shows VICTORY or
-- DEFEAT, the waves cleared and the knights ranked by kills; Remotes.RunReport
-- follows with what the siege earned this knight: Renown line by line, the rank
-- bar filling, and what comes next (today's oaths, the nearest feat, what the
-- next rank opens). FIGHT AGAIN votes for the next siege (V), and five stars
-- (1 to 5) ask how fun it was. Neither holds anything up: the next run starts
-- by itself, and the screen goes when it does.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Format = require(Shared.logic.Format)
local Oaths = require(Shared.logic.Oaths)
local Renown = require(Shared.logic.Renown)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)
local Input = require(script.Parent.Parent.ui.Input)
local Modal = require(script.Parent.Parent.ui.Modal)

local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Phases = StateNames.Phases

-- In design pixels
local PANEL_WIDTH = 1000
local PANEL_HEIGHT = 580
local MARGIN = 22
local COLUMN_GAP = 28
local BODY_TOP = 130
local HEADING_HEIGHT = 30
local LINE_HEIGHT = 28
local GOAL_HEIGHT = 36
local RANK_HEIGHT = 124
local QUESTION_WIDTH = 124
local STAR_GAP = 6
local FIGHT_WIDTH = 340
local BUTTON_HEIGHT = 62
local TOUCH_PX = 44 -- smallest touch target, in real pixels

local LINE_STAGGER = 0.07 -- seconds between the Renown lines appearing
local RANK_FILL_SECONDS = 0.45 -- for each rank the bar passes

-- Roblox's own panels, which would lie over this one.
local COVERED = { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList }

local STAR_KEYS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
} :: { [Enum.KeyCode]: number }

type Feat = { text: string, progress: number, amount: number, renown: number }
type GoalRow = { frame: Frame, text: TextLabel, value: TextLabel, fill: Frame }

local SummaryController = {}

local player = State.player

-- Built in Init
local gui: ScreenGui
local uiScale: UIScale
local backdrop: Frame
local panel: Frame
local titleLabel: TextLabel
local subtitleLabel: TextLabel
local wavesLabel: TextLabel
local body: Frame
local earnedLabel: TextLabel
local lines: ScrollingFrame
local rankLabel: TextLabel
local rankValue: TextLabel
local rankFill: Frame
local nextLabel: TextLabel
local oathRows: { GoalRow } = {}
local featRow: GoalRow
local rows: ScrollingFrame
local questionLabel: TextLabel
local stars: { TextButton } = {}
local fightButton: TextButton
local fightLabel: TextLabel
local countdownLabel: TextLabel

local folder: Instance? = nil
local showing = false
local won = false
local cleared = "" -- "5 waves cleared"
local showToken = 0
local voted = false
local rated = false

local function clear(list: ScrollingFrame)
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	list.CanvasPosition = Vector2.zero
end

-- One text in a row, placed by shares of the row's width.
local function cell(
	parent: Instance,
	text: string,
	x: number,
	width: number,
	align: Enum.TextXAlignment,
	color: Color3
): TextLabel
	local label = Ui.label(parent, text, 21, Fonts.heavy, color)
	label.Size = UDim2.fromScale(width, 1)
	label.Position = UDim2.fromScale(x, 0)
	label.TextXAlignment = align
	label.TextWrapped = false
	label.TextTruncate = Enum.TextTruncate.AtEnd
	return label
end

local function striped(parent: Instance, order: number): Frame
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, LINE_HEIGHT)
	frame.BackgroundColor3 = Colors.woodLight
	frame.BackgroundTransparency = if order % 2 == 0 then 0.75 else 0.55
	frame.BorderSizePixel = 0
	Ui.corner(frame, 6)
	Ui.padding(frame, 12, 0)
	frame.Parent = parent
	return frame
end

local function addKnight(rank: number, row: Remotes.SummaryPlayer)
	local isMe = row.name == player.DisplayName
	local frame = striped(rows, rank)
	if isMe then
		frame.BackgroundColor3 = Colors.goldDark
		frame.BackgroundTransparency = 0.35
	end
	local color = if isMe then Colors.goldLight else Colors.parchment
	cell(frame, `{rank}.  {row.name}`, 0, 0.6, Enum.TextXAlignment.Left, color)
	cell(frame, Format.thousands(row.kills), 0.6, 0.2, Enum.TextXAlignment.Center, color)
	cell(frame, tostring(row.level), 0.8, 0.2, Enum.TextXAlignment.Center, color)
end

local function setGoal(row: GoalRow, text: string, progress: number, amount: number)
	local done = progress >= amount
	row.frame.Visible = true
	row.text.Text = text
	row.text.TextColor3 = if done then Colors.goldLight else Colors.parchment
	row.value.Text = if done then "Done" else `{Format.thousands(progress)} / {Format.thousands(amount)}`
	row.value.TextColor3 = if done then Colors.goldLight else Colors.parchmentDark
	row.fill.Size = UDim2.fromScale(math.clamp(progress / amount, 0, 1), 1)
end

local function refreshOaths()
	local oaths = Oaths.decode(State.string(player, StateNames.OATHS, ""))
	for i, row in oathRows do
		local oath = oaths[i]
		row.frame.Visible = oath ~= nil
		if oath then
			setGoal(row, oath.goal.text, oath.progress, oath.goal.amount)
		end
	end
end

local function refreshFight()
	local votes = if folder then math.floor(State.number(folder, StateNames.SKIP_VOTES, 0)) else 0
	local knights = if folder then math.max(1, math.floor(State.number(folder, StateNames.KNIGHTS, 1))) else 1
	local key = if Input.kind() == "KeyboardAndMouse" and not voted then "[V]  " else ""
	fightLabel.Text = if voted then "READY!" else `{key}FIGHT AGAIN`
	Ui.styleButton(fightButton, if voted then "dim" else "gold")
	fightLabel.TextColor3 = fightButton.TextColor3
	countdownLabel.TextColor3 = fightButton.TextColor3

	local ready = if knights > 1 then `{votes} of {knights} ready · ` else ""
	local endsAt = if folder then State.number(folder, StateNames.PHASE_ENDS_AT, 0) else 0
	countdownLabel.Text = if endsAt > 0
		then `{ready}New siege in {Format.clock(endsAt - workspace:GetServerTimeNow())}`
		else `{ready}New siege soon`
end

local function voteAgain()
	if not showing or voted then
		return
	end
	voted = true
	Remotes.VoteSkip:FireServer()
	refreshFight()
end

-- Lights the first `count` stars.
local function lightStars(count: number)
	for i, star in stars do
		star.TextColor3 = if i <= count then Colors.gold else Colors.muted
	end
end

local function rate(rating: number)
	if not showing or rated then
		return
	end
	rated = true
	Remotes.RateRun:FireServer(rating)
	lightStars(rating)
	Ui.pulse(stars[rating], 0.25)
	questionLabel.Text = "Thank you!"
end

local function setRank(rank: number, into: number, needs: number)
	rankLabel.Text = `Rank {rank}  ·  {Renown.title(rank)}`
	rankValue.Text = if needs > 1 then `{Format.thousands(into)} / {Format.thousands(needs)}` else "Highest rank"
	rankFill.Size = UDim2.fromScale(math.clamp(into / needs, 0, 1), 1)
end

-- Fills the rank bar from where it stood before this siege, through every rank
-- gained. Yields; stops when the screen goes.
local function fillRank(report: Remotes.RunReport, token: number)
	local rank, into = report.rankAfter, report.into - report.renown
	while into < 0 and rank > 1 do
		rank -= 1
		into += Renown.needs(rank)
	end
	-- At the highest rank the bar is full and says nothing of what came before.
	if report.needs > 1 and not GuiService.ReducedMotionEnabled then
		setRank(rank, math.max(0, into), Renown.needs(rank))
		task.wait(#report.lines * LINE_STAGGER)
		local info = TweenInfo.new(RANK_FILL_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		while token == showToken and rank < report.rankAfter do
			Ui.tween(rankFill, info, { Size = UDim2.fromScale(1, 1) })
			task.wait(RANK_FILL_SECONDS)
			if token ~= showToken then
				return
			end
			rank += 1
			setRank(rank, 0, Renown.needs(rank))
			Ui.pulse(rankLabel, 0.15)
		end
		if token ~= showToken then
			return
		end
		Ui.tween(rankFill, info, { Size = UDim2.fromScale(report.into / report.needs, 1) })
		task.wait(RANK_FILL_SECONDS)
	end
	if token == showToken then
		setRank(report.rankAfter, report.into, report.needs)
	end
end

-- What the next rank brings, and the next boon if that is further off.
local function nextText(report: Remotes.RunReport): string
	local rank = report.rankAfter
	local brings: { string } = {}
	for _, name in Renown.unlocks(rank, rank + 1) do
		table.insert(brings, `boon {name}`)
	end
	if report.needs > 1 then
		if Renown.title(rank + 1) ~= Renown.title(rank) then
			table.insert(brings, `title {Renown.title(rank + 1)}`)
		end
		local gold = Renown.startingGold(rank + 1) - Renown.startingGold(rank)
		if gold > 0 then
			table.insert(brings, `+{gold} starting gold`)
		end
	end
	local parts: { string } = {}
	if #report.unlocked > 0 then
		table.insert(parts, `New boons you can now get: {table.concat(report.unlocked, ", ")}!`)
	end
	if #brings > 0 then
		table.insert(parts, `Rank {rank + 1}: {table.concat(brings, ", ")}.`)
	end
	local boon = report.nextUnlock
	if boon and boon.rank > rank + 1 and #parts < 2 then
		table.insert(parts, `Rank {boon.rank}: boon {boon.name}.`)
	end
	return table.concat(parts, "\n")
end

local function addLine(order: number, label: string, renown: number?, animate: boolean)
	local frame = striped(lines, order)
	local color = if renown then Colors.parchment else Colors.muted
	local text = cell(frame, label, 0, if renown then 0.8 else 1, Enum.TextXAlignment.Left, color)
	local value = if renown
		then cell(frame, `+{Format.thousands(renown)}`, 0.8, 0.2, Enum.TextXAlignment.Right, Colors.gold)
		else nil
	if not animate then
		return
	end
	local shade = frame.BackgroundTransparency
	frame.BackgroundTransparency = 1
	text.TextTransparency = 1
	text.TextStrokeTransparency = 1
	if value then
		value.TextTransparency = 1
		value.TextStrokeTransparency = 1
	end
	task.delay((order - 1) * LINE_STAGGER, function()
		Ui.tween(frame, Theme.Tween.fast, { BackgroundTransparency = shade })
		for _, part in { text, value } :: { TextLabel } do
			Ui.tween(part, Theme.Tween.fast, { TextTransparency = 0, TextStrokeTransparency = 0.55 })
		end
	end)
end

local function showReport(report: Remotes.RunReport, feat: Feat?)
	if not showing then
		return
	end
	if report.newBest then
		if not won then
			subtitleLabel.Text = "The Princess has fallen, but you got further than ever before."
		end
		wavesLabel.Text = `{cleared}  ·  New best!`
		wavesLabel.TextColor3 = Colors.gold
		Ui.pulse(wavesLabel, 0.2)
	elseif report.bestWave > 0 then
		wavesLabel.Text = `{cleared}  ·  Your best: wave {report.bestWave}`
	end

	earnedLabel.Text = `+{Format.thousands(report.renown)}`
	local animate = not GuiService.ReducedMotionEnabled
	clear(lines)
	for order, line in report.lines do
		addLine(order, line.label, line.renown, animate)
	end
	if not report.saved then
		addLine(#report.lines + 1, "Renown is not being saved right now", nil, animate)
	end
	nextLabel.Text = nextText(report)
	task.spawn(fillRank, report, showToken)

	if feat then
		setGoal(featRow, `{feat.text}  (+{feat.renown})`, feat.progress, feat.amount)
	end
end

local function hide()
	if not showing then
		return
	end
	showing = false
	Modal.set("summary", false)
	showToken += 1
	local token = showToken
	local selected = GuiService.SelectedObject
	if selected and selected:IsDescendantOf(panel) then
		GuiService.SelectedObject = nil
	end
	for _, kind in COVERED do
		StarterGui:SetCoreGuiEnabled(kind, true)
	end
	Ui.tween(backdrop, Theme.Tween.normal, { BackgroundTransparency = 1 })
	local tween = Ui.tween(panel, Theme.Tween.normal, { Position = UDim2.fromScale(0.5, 1.5) })
	tween.Completed:Once(function()
		if token == showToken then
			gui.Enabled = false
		end
	end)
end

local function selectForGamepad()
	if showing and Input.kind() == "Gamepad" and not GuiService.SelectedObject then
		GuiService.SelectedObject = fightButton
	end
end

local function show(summary: Remotes.Summary)
	showing = true
	won = summary.won
	voted = false
	rated = false
	Modal.set("summary", true)
	showToken += 1
	local token = showToken

	titleLabel.Text = if won then "VICTORY" else "DEFEAT"
	titleLabel.TextColor3 = if won then Colors.gold else Colors.crimson
	subtitleLabel.Text = if won
		then "Ravenhold stands! Elara is safe."
		else "The Princess has fallen, but no siege is for nothing."
	-- A defeat comes during a wave the knights did not clear.
	local waves = if won then summary.wave else math.max(0, summary.wave - 1)
	cleared = if waves == 1 then "1 wave cleared" else `{waves} waves cleared`
	wavesLabel.Text = cleared
	wavesLabel.TextColor3 = Colors.parchmentDark

	-- RunReport, right behind this, fills these in.
	earnedLabel.Text = ""
	nextLabel.Text = ""
	clear(lines)
	featRow.frame.Visible = false
	setRank(
		State.number(player, StateNames.RANK, 1),
		State.number(player, StateNames.RANK_INTO, 0),
		math.max(1, State.number(player, StateNames.RANK_NEEDS, 1))
	)
	refreshOaths()

	clear(rows)
	for rank, row in summary.players do
		addKnight(rank, row)
	end

	questionLabel.Text = "How fun was\nthat siege?"
	lightStars(0)
	refreshFight()

	gui.Enabled = true
	backdrop.BackgroundTransparency = 1
	Ui.tween(backdrop, Theme.Tween.slow, { BackgroundTransparency = 0.3 })
	panel.Position = UDim2.new(0.5, 0, 0.5, 60)
	Ui.tween(panel, Theme.Tween.slide, { Position = UDim2.fromScale(0.5, 0.5) })
	Ui.pulse(titleLabel, 0.3)
	selectForGamepad()

	task.spawn(function()
		while token == showToken do
			refreshFight()
			-- Every time round: the boon cards may give the backpack back after us.
			for _, kind in COVERED do
				StarterGui:SetCoreGuiEnabled(kind, false)
			end
			task.wait(0.25)
		end
	end)
end

-- False as soon as it starts to leave, so the knight can fight at once.
function SummaryController.isOpen(): boolean
	return showing
end

-- Building -------------------------------------------------------------------

local function heading(parent: Instance, text: string, y: number): TextLabel
	local label = Ui.label(parent, text, 23, Fonts.title, Colors.gold)
	label.Size = UDim2.new(1, 0, 0, HEADING_HEIGHT)
	label.Position = UDim2.fromOffset(0, y)
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

local function scroller(parent: Instance, y: number, bottom: number): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(0, y)
	list.Size = UDim2.new(1, 0, 1, -(y + bottom))
	list.CanvasSize = UDim2.fromScale(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.ScrollBarImageColor3 = Colors.gold
	list.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	list.Parent = parent
	local layout = Ui.list(list, Enum.FillDirection.Vertical, 3)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	return list
end

-- An empty bar; returns the part that fills it.
local function track(parent: Instance, height: number, y: number, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, height)
	frame.Position = UDim2.fromOffset(0, y)
	frame.BackgroundColor3 = Colors.woodEdge
	frame.BackgroundTransparency = 0.15
	frame.BorderSizePixel = 0
	Ui.corner(frame, 2)
	Ui.stroke(frame, Colors.goldDark, 1)
	frame.Parent = parent
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	Ui.corner(fill, 2)
	Ui.gradient(fill, Colors.white, Color3.fromRGB(170, 170, 170))
	fill.Parent = frame
	return fill
end

-- A goal's words and count above a thin bar. The words get `share` of the width.
local function goalRow(parent: Instance, y: number, share: number): GoalRow
	local frame = Ui.box(parent, UDim2.new(1, 0, 0, GOAL_HEIGHT), UDim2.fromOffset(0, y))
	local words = Ui.box(frame, UDim2.new(1, 0, 0, 25), UDim2.fromOffset(0, 0))
	return {
		frame = frame,
		text = cell(words, "", 0, share, Enum.TextXAlignment.Left, Colors.parchment),
		value = cell(words, "", share, 1 - share, Enum.TextXAlignment.Right, Colors.parchmentDark),
		fill = track(frame, 5, 26, Colors.gold),
	}
end

local function buildHeader()
	titleLabel = Ui.label(panel, "VICTORY", 62, Fonts.title, Colors.gold)
	titleLabel.Size = UDim2.new(1, 0, 0, 62)
	titleLabel.Position = UDim2.fromOffset(0, 6)
	titleLabel.TextStrokeTransparency = 0.1

	subtitleLabel = Ui.label(panel, "", 25, Fonts.title, Colors.parchment)
	subtitleLabel.Size = UDim2.new(1, -2 * MARGIN, 0, 28)
	subtitleLabel.Position = UDim2.fromOffset(MARGIN, 66)

	wavesLabel = Ui.label(panel, "", 24, Fonts.heavy, Colors.parchmentDark)
	wavesLabel.Size = UDim2.new(1, -2 * MARGIN, 0, 28)
	wavesLabel.Position = UDim2.fromOffset(MARGIN, 95)
end

-- What this siege earned, and the rank it leads to.
local function buildEarned(column: Frame)
	heading(column, "RENOWN EARNED", 0)
	earnedLabel = Ui.label(column, "", 28, Fonts.heavy, Colors.goldLight)
	earnedLabel.Size = UDim2.new(1, -12, 0, HEADING_HEIGHT)
	earnedLabel.TextXAlignment = Enum.TextXAlignment.Right
	lines = scroller(column, HEADING_HEIGHT + 2, RANK_HEIGHT + 6)

	local rank = Ui.box(column, UDim2.new(1, 0, 0, RANK_HEIGHT), UDim2.fromScale(0, 1), Vector2.new(0, 1))
	rankLabel = Ui.label(rank, "", 24, Fonts.title, Colors.goldLight)
	rankLabel.Size = UDim2.new(0.68, 0, 0, 30)
	rankLabel.TextXAlignment = Enum.TextXAlignment.Left
	rankValue = Ui.label(rank, "", 21, Fonts.heavy, Colors.parchmentDark)
	rankValue.Size = UDim2.new(0.32, 0, 0, 30)
	rankValue.Position = UDim2.fromScale(0.68, 0)
	rankValue.TextXAlignment = Enum.TextXAlignment.Right
	rankFill = track(rank, 18, 32, Colors.gold)
	nextLabel = Ui.label(rank, "", 20, Fonts.body, Colors.parchment)
	nextLabel.Size = UDim2.new(1, 0, 1, -56)
	nextLabel.Position = UDim2.fromOffset(0, 56)
	nextLabel.TextXAlignment = Enum.TextXAlignment.Left
	nextLabel.TextYAlignment = Enum.TextYAlignment.Top
	nextLabel.TextTruncate = Enum.TextTruncate.AtEnd
end

-- Today's oaths, the nearest feat, and the knights.
local function buildGoals(column: Frame)
	heading(column, "TODAY'S OATHS", 0)
	local y = HEADING_HEIGHT
	for _ = 1, 3 do
		table.insert(oathRows, goalRow(column, y, 0.82))
		y += GOAL_HEIGHT
	end
	heading(column, "NEAREST FEAT", y)
	y += HEADING_HEIGHT
	featRow = goalRow(column, y, 0.7)
	y += GOAL_HEIGHT

	local header = Ui.box(column, UDim2.new(1, 0, 0, HEADING_HEIGHT), UDim2.fromOffset(0, y))
	Ui.padding(header, 12, 0)
	cell(header, "KNIGHT", 0, 0.6, Enum.TextXAlignment.Left, Colors.gold)
	cell(header, "KILLS", 0.6, 0.2, Enum.TextXAlignment.Center, Colors.gold)
	cell(header, "LEVEL", 0.8, 0.2, Enum.TextXAlignment.Center, Colors.gold)
	rows = scroller(column, y + HEADING_HEIGHT, 0)
end

local function buildFooter()
	questionLabel = Ui.label(panel, "", 21, Fonts.heavy, Colors.parchment)
	questionLabel.AnchorPoint = Vector2.new(0, 1)
	questionLabel.TextXAlignment = Enum.TextXAlignment.Left
	questionLabel.Position = UDim2.new(0, MARGIN, 1, -MARGIN + 6)

	for i = 1, 5 do
		local star = Ui.button(panel, "★", 40, "wood")
		star.Name = `Star{i}`
		star.AnchorPoint = Vector2.new(0, 1)
		star.Activated:Connect(function()
			rate(i)
		end)
		local function preview()
			if not rated then
				lightStars(i)
			end
		end
		local function unpreview()
			if not rated then
				lightStars(0)
			end
		end
		star.MouseEnter:Connect(preview)
		star.MouseLeave:Connect(unpreview)
		star.SelectionGained:Connect(preview)
		star.SelectionLost:Connect(unpreview)
		table.insert(stars, star)
	end

	fightButton = Ui.button(panel, "", 28, "gold")
	fightButton.Name = "FightAgain"
	fightButton.AnchorPoint = Vector2.new(1, 1)
	fightButton.Position = UDim2.new(1, -MARGIN, 1, -MARGIN + 6)
	fightLabel = Ui.label(fightButton, "", 30, Fonts.heavy, Colors.ink)
	fightLabel.Size = UDim2.fromScale(1, 0.58)
	fightLabel.Position = UDim2.fromScale(0, 0.04)
	fightLabel.TextStrokeTransparency = 1
	countdownLabel = Ui.label(fightButton, "", 20, Fonts.heavy, Colors.ink)
	countdownLabel.Size = UDim2.fromScale(1, 0.36)
	countdownLabel.Position = UDim2.fromScale(0, 0.58)
	countdownLabel.TextStrokeTransparency = 1
	fightButton.Activated:Connect(voteAgain)
end

-- Sizes the buttons so that they are big enough to touch on a small screen,
-- and gives the columns the room that is left.
local function relayout()
	local height = math.max(BUTTON_HEIGHT, math.ceil(TOUCH_PX / math.max(uiScale.Scale, 0.01)))
	questionLabel.Size = UDim2.fromOffset(QUESTION_WIDTH, height)
	for i, star in stars do
		star.Size = UDim2.fromOffset(height, height)
		star.Position = UDim2.new(0, MARGIN + QUESTION_WIDTH + (i - 1) * (height + STAR_GAP), 1, -MARGIN + 6)
	end
	fightButton.Size = UDim2.fromOffset(FIGHT_WIDTH, height)
	body.Size = UDim2.new(1, -2 * MARGIN, 1, -(BODY_TOP + height + MARGIN + 4))
end

function SummaryController.Init()
	local screenGui, root, scale = Ui.screen("Summary", 30, true)
	gui = screenGui
	uiScale = scale
	gui.Enabled = false

	backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Colors.black
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Active = true -- blocks clicks to the HUD underneath
	backdrop.Parent = root

	panel = Ui.panel(root, UDim2.new(1, -40, 1, -24), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.Name = "SummaryPanel"
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(PANEL_WIDTH, PANEL_HEIGHT)
	sizeLimit.Parent = panel

	buildHeader()
	body = Ui.box(panel, UDim2.fromScale(1, 1), UDim2.fromOffset(MARGIN, BODY_TOP))
	local half = UDim2.new(0.5, -COLUMN_GAP / 2, 1, 0)
	buildEarned(Ui.box(body, half, UDim2.fromScale(0, 0)))
	buildGoals(Ui.box(body, half, UDim2.fromScale(1, 0), Vector2.new(1, 0)))
	buildFooter()
	relayout()
end

function SummaryController.Start()
	uiScale:GetPropertyChangedSignal("Scale"):Connect(relayout)
	Input.onChanged(selectForGamepad)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not showing then
			return
		end
		if input.KeyCode == Enum.KeyCode.V then
			voteAgain()
		elseif STAR_KEYS[input.KeyCode] then
			rate(STAR_KEYS[input.KeyCode])
		end
	end)

	Remotes.Summary.OnClientEvent:Connect(show)
	Remotes.RunReport.OnClientEvent:Connect(showReport)
	State.watch(player, { StateNames.OATHS }, refreshOaths)

	task.spawn(function()
		local gameState = State.waitForFolder()
		folder = gameState
		State.watch(gameState, { StateNames.PHASE }, function()
			local phase = State.string(gameState, StateNames.PHASE, "")
			if phase == Phases.INTERMISSION or phase == Phases.PREPARE then
				hide()
			end
		end)
	end)
end

return SummaryController
