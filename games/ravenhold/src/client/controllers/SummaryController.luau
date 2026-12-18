--!strict
-- The end-of-run screen. On Remotes.Summary a full-screen overlay shows
-- VICTORY or DEFEAT, the waves survived, the knights ranked by kills, and a
-- countdown to the next siege. It goes away when the next run starts
-- (Phase becomes Intermission or Prepare).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local StateNames = require(Shared.config.StateNames)
local Format = require(Shared.logic.Format)

local Theme = require(script.Parent.Parent.ui.Theme)
local Ui = require(script.Parent.Parent.ui.Ui)
local State = require(script.Parent.Parent.ui.State)

local Colors = Theme.Colors
local Fonts = Theme.Fonts
local Phases = StateNames.Phases

local PANEL_WIDTH = 640
local PANEL_HEIGHT = 540
local ROW_HEIGHT = 34

local SummaryController = {}

local player = State.player

-- Built in Init
local gui: ScreenGui
local backdrop: Frame
local panel: Frame
local titleLabel: TextLabel
local subtitleLabel: TextLabel
local wavesLabel: TextLabel
local rows: ScrollingFrame
local countdownLabel: TextLabel

local folder: Instance? = nil
local showing = false
local showToken = 0

type Row = { name: string, kills: number, level: number }

-- Keeps only well-formed rows from the server's table.
local function readPlayers(list: unknown): { Row }
	local out: { Row } = {}
	if typeof(list) ~= "table" then
		return out
	end
	for _, entry in list :: { unknown } do
		if typeof(entry) == "table" then
			local raw = entry :: { [string]: unknown }
			local name, kills, level = raw.name, raw.kills, raw.level
			if typeof(name) == "string" and typeof(kills) == "number" and typeof(level) == "number" then
				table.insert(out, { name = name, kills = kills, level = level })
			end
		end
	end
	table.sort(out, function(a: Row, b: Row): boolean
		if a.kills ~= b.kills then
			return a.kills > b.kills
		end
		return a.level > b.level
	end)
	return out
end

local function cell(parent: Instance, text: string, x: number, width: number, align: Enum.TextXAlignment, color: Color3)
	local label = Ui.label(parent, text, 22, Fonts.heavy, color)
	label.Size = UDim2.fromScale(width, 1)
	label.Position = UDim2.fromScale(x, 0)
	label.TextXAlignment = align
	label.TextWrapped = false
	label.TextTruncate = Enum.TextTruncate.AtEnd
end

local function addRow(rank: number, row: Row)
	local isMe = row.name == player.Name or row.name == player.DisplayName
	local frame = Instance.new("Frame")
	frame.LayoutOrder = rank
	frame.Size = UDim2.new(1, 0, 0, ROW_HEIGHT)
	frame.BackgroundColor3 = if isMe then Colors.goldDark else Colors.woodLight
	frame.BackgroundTransparency = if isMe then 0.35 else (if rank % 2 == 0 then 0.75 else 0.55)
	frame.BorderSizePixel = 0
	Ui.corner(frame, 6)
	Ui.padding(frame, 12, 0)
	local color = if isMe then Colors.goldLight else Colors.parchment
	cell(frame, `{rank}.  {row.name}`, 0, 0.6, Enum.TextXAlignment.Left, color)
	cell(frame, Format.thousands(row.kills), 0.6, 0.2, Enum.TextXAlignment.Center, color)
	cell(frame, tostring(math.floor(row.level)), 0.8, 0.2, Enum.TextXAlignment.Center, color)
	frame.Parent = rows
end

local function hide()
	if not showing then
		return
	end
	showing = false
	showToken += 1
	local token = showToken
	Ui.tween(backdrop, Theme.Tween.normal, { BackgroundTransparency = 1 })
	local tween = Ui.tween(panel, Theme.Tween.normal, { Position = UDim2.fromScale(0.5, 1.5) })
	tween.Completed:Once(function()
		if token == showToken then
			gui.Enabled = false
		end
	end)
end

local function refreshCountdown()
	local endsAt = if folder then State.number(folder, StateNames.PHASE_ENDS_AT, 0) else 0
	if endsAt <= 0 then
		countdownLabel.Text = "A new siege begins soon"
	else
		countdownLabel.Text = `A new siege begins in {Format.clock(endsAt - workspace:GetServerTimeNow())}`
	end
end

local function show(won: boolean, wave: number, players: { Row })
	showing = true
	showToken += 1
	local token = showToken

	titleLabel.Text = if won then "VICTORY" else "DEFEAT"
	titleLabel.TextColor3 = if won then Colors.gold else Colors.crimson
	subtitleLabel.Text = if won then "Ravenhold stands!" else "The Princess has fallen"
	-- A defeat comes during a wave the knights did not survive.
	local survived = if won then wave else math.max(0, wave - 1)
	wavesLabel.Text = `Waves survived: {math.floor(survived)}`

	for _, child in rows:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for rank, row in players do
		addRow(rank, row)
	end
	refreshCountdown()

	gui.Enabled = true
	backdrop.BackgroundTransparency = 1
	Ui.tween(backdrop, Theme.Tween.slow, { BackgroundTransparency = 0.3 })
	panel.Position = UDim2.new(0.5, 0, 0.5, 60)
	Ui.tween(panel, Theme.Tween.slide, { Position = UDim2.fromScale(0.5, 0.5) })
	Ui.pulse(titleLabel, 0.3)

	task.spawn(function()
		while token == showToken do
			refreshCountdown()
			task.wait(0.25)
		end
	end)
end

function SummaryController.isOpen(): boolean
	return gui.Enabled
end

function SummaryController.Init()
	local screenGui, root = Ui.screen("Summary", 30, true)
	gui = screenGui
	gui.Enabled = false

	backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Colors.black
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.Active = true -- blocks clicks to the HUD underneath
	backdrop.Parent = root

	panel = Ui.panel(root, UDim2.new(0, PANEL_WIDTH, 1, -40), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	panel.Name = "SummaryPanel"
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MaxSize = Vector2.new(PANEL_WIDTH, PANEL_HEIGHT)
	sizeLimit.Parent = panel

	titleLabel = Ui.label(panel, "VICTORY", 80, Fonts.title, Colors.gold)
	titleLabel.Size = UDim2.new(1, 0, 0, 88)
	titleLabel.Position = UDim2.fromOffset(0, 14)
	titleLabel.TextStrokeTransparency = 0.1

	subtitleLabel = Ui.label(panel, "", 30, Fonts.title, Colors.parchment)
	subtitleLabel.Size = UDim2.new(1, 0, 0, 36)
	subtitleLabel.Position = UDim2.fromOffset(0, 100)

	wavesLabel = Ui.label(panel, "", 24, Fonts.heavy, Colors.parchmentDark)
	wavesLabel.Size = UDim2.new(1, 0, 0, 30)
	wavesLabel.Position = UDim2.fromOffset(0, 140)

	-- Column headings
	local header = Ui.box(panel, UDim2.new(1, -48, 0, 28), UDim2.fromOffset(24, 180))
	Ui.padding(header, 12, 0)
	cell(header, "KNIGHT", 0, 0.6, Enum.TextXAlignment.Left, Colors.gold)
	cell(header, "KILLS", 0.6, 0.2, Enum.TextXAlignment.Center, Colors.gold)
	cell(header, "LEVEL", 0.8, 0.2, Enum.TextXAlignment.Center, Colors.gold)

	rows = Instance.new("ScrollingFrame")
	rows.BackgroundTransparency = 1
	rows.BorderSizePixel = 0
	rows.Position = UDim2.fromOffset(24, 212)
	rows.Size = UDim2.new(1, -48, 1, -276)
	rows.CanvasSize = UDim2.fromScale(0, 0)
	rows.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rows.ScrollingDirection = Enum.ScrollingDirection.Y
	rows.ScrollBarThickness = 6
	rows.ScrollBarImageColor3 = Colors.gold
	rows.Parent = panel
	local layout = Ui.list(rows, Enum.FillDirection.Vertical, 4)
	layout.VerticalAlignment = Enum.VerticalAlignment.Top

	countdownLabel = Ui.label(panel, "", 24, Fonts.heavy, Colors.parchment)
	countdownLabel.AnchorPoint = Vector2.new(0.5, 1)
	countdownLabel.Size = UDim2.new(1, -40, 0, 30)
	countdownLabel.Position = UDim2.new(0.5, 0, 1, -18)
end

function SummaryController.Start()
	Remotes.Summary.OnClientEvent:Connect(function(summary: unknown)
		if typeof(summary) ~= "table" then
			return
		end
		local raw = summary :: { [string]: unknown }
		local won, wave = raw.won, raw.wave
		if typeof(won) ~= "boolean" or typeof(wave) ~= "number" then
			return
		end
		show(won, wave, readPlayers(raw.players))
	end)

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
