--!strict
-- Fallen knights: another knight can raise them where they lie, by holding a
-- prompt there. If nobody comes they respawn in the courtyard, as always. This
-- service does every respawn itself (CharacterAutoLoads is off), so that a
-- knight whose friend is near can wait a little longer for them.
--
-- The prompt hangs on an anchored, invisible marker on the ground below the
-- fall, not on the body, which may slide, sink or be removed. The fallen
-- knight's Player carries RespawnAt and Rescuer for NotifyController.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Balance = require(ReplicatedStorage.Shared.config.Balance)
local CombatConfig = require(ReplicatedStorage.Shared.config.Combat)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local StateNames = require(ReplicatedStorage.Shared.config.StateNames)
local RunEvents = require(script.Parent.Parent.RunEvents)
local CombatService = require(script.Parent.CombatService)

local RESCUE_RANGE = 90 -- a living knight this near could come
local RESCUE_SECONDS = 9 -- then the fallen wait this long instead of Balance.RESPAWN_SECONDS
local HOLD_GRACE = 0.5 -- a rescue under way may finish this long after the wait is over
local MAX_OVERTIME = 3 -- but never put it off longer than this
local REACH = 14 -- studs from the marker a rescuer may be
local PROMPT_DISTANCE = 11
local GUARD_SECONDS = 2 -- a raised knight cannot be hurt for this long
local GROUND_SEARCH = 90 -- how far below a fall to look for ground (off the wall, say)
local STRAY = 25 -- a raised knight this far from the spot was put back in the courtyard
local MIN_Y = -25 -- below this a knight fell out of the world
local TICK = 0.25

type Fallen = {
	at: Vector3?, -- the ground where they lie; nil if nobody can reach them
	facing: Vector3,
	marker: Part?,
	respawnAt: number, -- os.clock()
	holdUntil: number, -- os.clock() until which a rescuer is busy raising them
}

local ReviveService = {}

local fallen: { [Player]: Fallen } = {}
local loading: { [Player]: boolean } = {}
local missingSince: { [Player]: number } = {} -- since when a knight has had no living character
local raisedThisWave: { [Player]: boolean } = {}
local sieges = 0 -- goes up with each fresh siege

local function clear(player: Player)
	local record = fallen[player]
	fallen[player] = nil
	missingSince[player] = nil
	if record and record.marker then
		record.marker:Destroy()
	end
	player:SetAttribute(StateNames.RESPAWN_AT, nil)
	player:SetAttribute(StateNames.RESCUER, nil)
end

-- Gives a knight a new character in the courtyard. Yields. Returns it, or nil if
-- it could not be made or one is already on its way.
function ReviveService.respawn(player: Player): Model?
	if loading[player] or player.Parent ~= Players then
		return nil
	end
	clear(player)
	loading[player] = true
	local ok, err = pcall(function()
		player:LoadCharacterAsync()
	end)
	loading[player] = nil
	if not ok then
		if player.Parent == Players then
			warn(`[ReviveService] could not respawn {player.Name}: {err}`)
		end
		return nil
	end
	return player.Character
end

-- The nearest living knight who could reach a fallen one.
local function rescuerFor(player: Player, at: Vector3): Player?
	local unit = CombatService.nearest(CombatService.defenders(), at, RESCUE_RANGE, function(candidate)
		return candidate.player ~= nil and candidate.player ~= player
	end)
	return if unit then unit.player else nil
end

local function raise(player: Player, record: Fallen, rescuer: Player)
	local at = record.at
	local character = rescuer.Character
	local unit = character and CombatService.unitOf(character)
	if not at or fallen[player] ~= record or rescuer == player then
		return
	end
	if not unit or not CombatService.alive(unit) or (unit.root.Position - at).Magnitude > REACH then
		return
	end

	local siege = sieges
	local raised = ReviveService.respawn(player)
	local root = raised and raised:FindFirstChild("HumanoidRootPart")
	-- A new siege puts everyone back in the courtyard: leave them there.
	if not raised or not root or not root:IsA("BasePart") or siege ~= sieges then
		return
	end
	local humanoid = raised:FindFirstChildOfClass("Humanoid")
	local height = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2 + 0.3
	local spot = at + Vector3.new(0, height, 0)
	raised:PivotTo(CFrame.lookAt(spot, spot + record.facing))

	-- Once a wave for each fallen knight, so that falling on purpose pays nothing.
	if not raisedThisWave[player] then
		raisedThisWave[player] = true
		RunEvents.deed.fire(rescuer, "revives", 1)
	end
	Remotes.Notify:FireClient(rescuer, StateNames.Notify.TOAST, `You raised {player.DisplayName}!`)
	Remotes.Notify:FireClient(player, StateNames.Notify.TOAST, `{rescuer.DisplayName} raised you! Back to the fight!`)

	-- PlayerDataService fills their health and CombatService registers them as the
	-- character arrives; take over once both have.
	local deadline = os.clock() + 3
	local risen = CombatService.unitOf(raised)
	while not risen and os.clock() < deadline and raised.Parent do
		task.wait()
		risen = CombatService.unitOf(raised)
	end
	if risen and CombatService.alive(risen) then
		risen.invulnerableUntil = math.max(risen.invulnerableUntil, os.clock() + GUARD_SECONDS)
		risen.humanoid.Health = risen.humanoid.MaxHealth * CombatConfig.REVIVE_HEALTH
	end
	-- The client takes over its new character about now, and can undo the move.
	task.wait(0.3)
	if siege == sieges and raised.Parent and (root.Position - spot).Magnitude > STRAY then
		raised:PivotTo(CFrame.lookAt(spot, spot + record.facing))
	end
end

-- An invisible marker with the prompt, and a sign that other knights see from afar.
local function mark(player: Player, record: Fallen, at: Vector3): Part
	local marker = Instance.new("Part")
	marker.Name = "FallenKnight"
	marker.Size = Vector3.one
	marker.Position = at + Vector3.new(0, 1.5, 0)
	marker.Transparency = 1
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Raise"
	prompt.ObjectText = player.DisplayName
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = CombatConfig.REVIVE_HOLD
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.PromptButtonHoldBegan:Connect(function()
		record.holdUntil = os.clock() + CombatConfig.REVIVE_HOLD + HOLD_GRACE
	end)
	prompt.Triggered:Connect(function(rescuer)
		raise(player, record, rescuer)
	end)
	prompt.Parent = marker

	marker:SetAttribute(StateNames.Nameplate.TITLE, `Raise {player.DisplayName}`)
	marker:SetAttribute(StateNames.Nameplate.HEIGHT, 4)
	marker:SetAttribute(StateNames.Nameplate.RANGE, RESCUE_RANGE * 1.5)
	marker:SetAttribute(StateNames.Nameplate.THROUGH_WALLS, true)
	marker:SetAttribute(StateNames.Nameplate.HIDDEN_FROM, player.UserId)
	CollectionService:AddTag(marker, StateNames.Nameplate.TAG)

	marker.Parent = workspace
	return marker
end

local function fall(player: Player, character: Model)
	if fallen[player] or loading[player] or character ~= player.Character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local at: Vector3? = nil
	local facing = Vector3.new(0, 0, -1)
	if root and root:IsA("BasePart") and root.Position.Y > MIN_Y then
		local ground = CombatService.shotHit(root.Position, Vector3.new(0, -GROUND_SEARCH, 0))
		at = if ground then ground.Position else nil
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if look.Magnitude > 0.1 then
			facing = look.Unit
		end
	end
	local seconds = Balance.RESPAWN_SECONDS
	if at and rescuerFor(player, at) then
		seconds = RESCUE_SECONDS
	end
	local record: Fallen = {
		at = at,
		facing = facing,
		marker = nil,
		respawnAt = os.clock() + seconds,
		holdUntil = 0,
	}
	fallen[player] = record
	if at and #Players:GetPlayers() > 1 then
		record.marker = mark(player, record, at)
	end
	player:SetAttribute(StateNames.RESPAWN_AT, workspace:GetServerTimeNow() + seconds)
end

local function hasLivingCharacter(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return character ~= nil and character.Parent ~= nil and humanoid ~= nil and humanoid.Health > 0
end

local function tick(player: Player, now: number)
	local record = fallen[player]
	if record then
		local rescuer = if record.at then rescuerFor(player, record.at) else nil
		player:SetAttribute(StateNames.RESCUER, if rescuer then rescuer.DisplayName else "")
		local held = now < record.holdUntil and now < record.respawnAt + MAX_OVERTIME
		if now >= record.respawnAt and not held then
			task.spawn(ReviveService.respawn, player)
		end
	elseif loading[player] or hasLivingCharacter(player) then
		missingSince[player] = nil
	else
		-- A character can go without dying, by falling out of the world.
		local since = missingSince[player] or now
		missingSince[player] = since
		if now - since >= Balance.RESPAWN_SECONDS then
			task.spawn(ReviveService.respawn, player)
		end
	end
end

local function onCharacter(player: Player, character: Model)
	clear(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Once(function()
			fall(player, character)
		end)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	elseif sieges > 0 then
		-- Before the first siege GameService brings everyone in as it starts.
		ReviveService.respawn(player)
	end
end

function ReviveService.Init()
	Players.CharacterAutoLoads = false
	RunEvents.runStarted.connect(function()
		sieges += 1
		for player in table.clone(fallen) do
			clear(player)
		end
	end)
	RunEvents.waveStarted.connect(function()
		table.clear(raisedThisWave)
	end)
	Players.PlayerRemoving:Connect(function(player)
		clear(player)
		raisedThisWave[player] = nil
		loading[player] = nil
	end)
end

function ReviveService.Start()
	-- From here on every other service is ready for a character.
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	task.spawn(function()
		while true do
			task.wait(TICK)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				tick(player, now)
			end
		end
	end)
end

return ReviveService
