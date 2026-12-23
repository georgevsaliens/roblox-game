--!strict
-- Only replace the visible body after every layer is ready. The R15 rig
-- remains authoritative for movement, hits, nameplates and held weapons.
local CollectionService = game:GetService("CollectionService")
local player = game:GetService("Players").LocalPlayer
local RunService = game:GetService("RunService")
local characters = script.Parent.Parent.characters
local Costume = require(characters.Costume)
local Fitting = require(characters.Fitting)
local Controller = {}
local TAG = "RavenholdCharacter"
local wardrobe = Instance.new("Folder")
type State = { suit: Fitting.Suit?, connections: { RBXScriptConnection }, pending: boolean, last: number }
local active: { [Model]: State } = {}

local function visibility(rig: Model, item: Instance, hidden: boolean)
	if item:IsA("BasePart") then
		if (item.Parent == rig and item.Name ~= "HumanoidRootPart") or item:FindFirstAncestorOfClass("Accessory") then
			item.LocalTransparencyModifier = if hidden then 1 else 0
		end
	elseif item:IsA("Decal") and item.Parent == rig:FindFirstChild("Head") then
		item.LocalTransparencyModifier = if hidden then 1 else 0
	end
end

local function change(rig: Model, state: State, suit: Fitting.Suit?)
	if state.suit then
		state.suit.model:Destroy()
	end
	state.suit = suit
	if suit then
		Fitting.pose(suit)
		suit.model.Parent = wardrobe
	end
	for _, item in rig:GetDescendants() do
		visibility(rig, item, suit ~= nil)
	end
end

local function refresh(rig: Model, state: State)
	if state.pending then
		return
	end
	state.pending = true
	task.defer(function()
		local look = rig:GetAttribute("RavenLook")
		local pattern = if typeof(look) == "string" then Costume.get(look) else nil
		state.pending = false
		if active[rig] ~= state then
			return
		end
		if rig:GetAttribute("RavenLook") ~= look then
			refresh(rig, state)
			return
		end
		local suit = if pattern and rig:IsDescendantOf(workspace) then Fitting.fit(rig, pattern) else nil
		if suit or state.suit then
			change(rig, state, suit)
		end
	end)
end

local function add(rig: Instance)
	if not rig:IsA("Model") or active[rig] then
		return
	end
	local state: State = { suit = nil, connections = {}, pending = false, last = 0 }
	active[rig] = state
	local function update()
		refresh(rig, state)
	end
	table.insert(state.connections, rig:GetAttributeChangedSignal("RavenLook"):Connect(update))
	table.insert(
		state.connections,
		rig.DescendantAdded:Connect(function(item)
			if state.suit then
				visibility(rig, item, true)
			end
			if
				(item:IsA("Attachment") and item.Parent and item.Parent.Parent == rig)
				or (item:IsA("Humanoid") and item.Parent == rig)
				or (item:IsA("BasePart") and item.Name == "HumanoidRootPart" and item.Parent == rig)
			then
				update()
			end
		end)
	)
	table.insert(
		state.connections,
		rig.ChildRemoved:Connect(function(item)
			if state.suit and item:IsA("BasePart") and item.Name ~= "Gear" then
				update()
			end
		end)
	)
	table.insert(state.connections, rig:GetAttributeChangedSignal("RavenHair"):Connect(update))
	table.insert(state.connections, rig.AncestryChanged:Connect(update))
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		table.insert(state.connections, hum:GetPropertyChangedSignal("HipHeight"):Connect(update))
	end
	update()
end

local function remove(rig: Instance)
	if not rig:IsA("Model") then
		return
	end
	local state = active[rig]
	if not state then
		return
	end
	active[rig] = nil
	for _, connection in state.connections do
		connection:Disconnect()
	end
	if state.suit then
		change(rig, state, nil)
	end
end

-- The touch/gamepad camera fades its own Character on zoom. Its fade
-- cannot see the separate costume, and it can reveal the old rig on exit.
local function followCamera(rig: Model, suit: Fitting.Suit, eye: Vector3)
	if suit.head.LocalTransparencyModifier ~= 1 then
		for _, item in rig:GetDescendants() do
			visibility(rig, item, true)
		end
	end
	local fade = math.clamp((1.55 - (eye - suit.head.Position).Magnitude) / 0.75, 0, 1)
	for _, layer in suit.layers do
		if layer.part.LocalTransparencyModifier ~= fade then
			layer.part.LocalTransparencyModifier = fade
		end
	end
end

function Controller.Init() end
function Controller.Start()
	wardrobe.Name = "RavenholdCostumes"
	wardrobe.Parent = workspace
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, rig in CollectionService:GetTagged(TAG) do
		add(rig)
	end
	RunService.PreRender:Connect(function()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		local now = os.clock()
		for rig, state in active do
			local suit = state.suit
			if suit then
				if rig == player.Character then
					followCamera(rig, suit, eye)
				end
				local distance = (suit.root.Position - eye).Magnitude
				local interval = if distance < 70 then 0 elseif distance < 170 then 1 / 24 else 1 / 10
				if now - state.last >= interval then
					state.last = now
					Fitting.pose(suit, now)
				end
			end
		end
	end)
end
return Controller
