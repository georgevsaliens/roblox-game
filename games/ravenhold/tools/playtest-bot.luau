--!nocheck
-- A robot knight that plays Ravenhold and measures the session. Not part of the
-- game: Rojo does not sync tools/. Paste it whole into Studio MCP's execute_luau
-- (datamodel_type Client) once a playtest prints "[client] started".
--
-- The same script plays every build, so two builds can be compared. It uses a
-- feature (dodge, fury, boons) only when that build has its remote.
--
-- Read the result with:
--   return game.Players.LocalPlayer.BotReport.Value     -- a JSON summary
--   return game.Players.LocalPlayer.BotTimeline.Value   -- one line per event
-- Both are refreshed every 10 seconds, and BotReport's Done attribute is true at the end.
--
-- Settings, as attributes on Workspace (Client view) set before pasting:
--   BotSeconds (default 600)  how long to play
--   BotSkill   (default 0.5)  0 = clumsy newcomer, 1 = expert
--   BotOneSiege               true: stop when the siege is lost or won

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SECONDS = workspace:GetAttribute("BotSeconds") or 600
local SKILL = workspace:GetAttribute("BotSkill") or 0.5
local FIGHT_RANGE = 40 -- an invader this close counts as "in the action"
local SAMPLE = 0.25
local WATER_Z = -112 -- the castle end of the bridge, where the bot waits

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local state = ReplicatedStorage:WaitForChild("GameState")
local Weapons = require(ReplicatedStorage.Shared.config.Weapons)
local Armor = require(ReplicatedStorage.Shared.config.Armor)
local Troops = require(ReplicatedStorage.Shared.config.Troops)

for _, name in { "BotReport", "BotTimeline" } do
	local old = player:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local report = Instance.new("StringValue")
report.Name = "BotReport"
report.Parent = player
local timeline = Instance.new("StringValue")
timeline.Name = "BotTimeline"
timeline.Parent = player

local started = os.clock()
local joinedBefore = workspace.DistributedGameTime -- how long the session ran before the bot took over
local function now()
	return os.clock() - started
end

-- Recording ------------------------------------------------------------------

local lines = {}
local function log(text)
	if #lines < 2500 then
		table.insert(lines, string.format("%.1f %s", now(), text))
	end
end

local first = {} -- name -> seconds, the first time something happened
local function mark(name)
	if not first[name] then
		first[name] = math.floor(now() * 10) / 10
		log("FIRST " .. name)
	end
end

local counts = {}
local function bump(name, by)
	counts[name] = (counts[name] or 0) + (by or 1)
end

local rewards = { 0 } -- times of rewarding moments (a kill, gold, a level, a boon, ...)
local function reward(kind)
	bump("reward_" .. kind)
	table.insert(rewards, now())
end

local connections = {}
local function listen(name, callback)
	local remote = remotes:FindFirstChild(name)
	if remote then
		table.insert(connections, remote.OnClientEvent:Connect(callback))
	end
	return remote
end

local damageTaken, damageDealt = 0, 0
local swungAt = 0
local feedback = {} -- seconds from a swing to its hit number
listen("HitFeedback", function(_, amount, kind)
	bump("hit_" .. tostring(kind))
	if kind == "hurt" then
		damageTaken += amount
		mark("hurt")
	elseif kind == "kill" then
		mark("kill")
		reward("kill")
	else
		damageDealt += amount
		mark("hit")
		if swungAt > 0 then
			table.insert(feedback, os.clock() - swungAt)
			swungAt = 0
		end
	end
end)
listen("Notify", function(kind, text)
	log(`NOTIFY {kind} {text}`)
	bump("notify_" .. tostring(kind))
	if kind == "levelup" then
		mark("levelup")
		reward("level")
	elseif kind == "streak" or kind == "feat" or kind == "perfect" then
		reward(kind)
	elseif kind == "banner" and string.find(tostring(text), "CLEARED") then
		mark("wave_cleared")
		reward("wave")
	end
end)
listen("Summary", function(summary)
	log("SUMMARY " .. HttpService:JSONEncode(summary))
	bump(if summary.won then "won" else "lost")
	mark("run_end")
	if workspace:GetAttribute("BotOneSiege") then
		SECONDS = math.min(SECONDS, now() + 6)
	end
end)

-- Senses ---------------------------------------------------------------------

local function parts()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return character, humanoid, root
	end
	return nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function nearestInvader(from)
	local best, bestDistance = nil, math.huge
	local folder = workspace:FindFirstChild("Invaders")
	if folder then
		for _, model in folder:GetChildren() do
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				local distance = flat(root.Position - from).Magnitude
				if distance < bestDistance then
					best, bestDistance = model, distance
				end
			end
		end
	end
	return best, bestDistance
end

local function phase()
	return state:GetAttribute("Phase")
end

local function wave()
	return state:GetAttribute("Wave") or 0
end

-- Moving ---------------------------------------------------------------------

local direction = Vector3.zero
RunService:BindToRenderStep("RavenholdBot", Enum.RenderPriority.Input.Value + 5, function()
	player:Move(direction, false)
end)
-- RenderStepped stands still while Studio does not draw (a locked screen), so walk from Heartbeat too.
table.insert(
	connections,
	RunService.Heartbeat:Connect(function()
		player:Move(direction, false)
	end)
)

local function headFor(root, goal, stopAt)
	local offset = flat(goal - root.Position)
	if offset.Magnitude <= stopAt then
		direction = Vector3.zero
		return true
	end
	direction = offset.Unit
	return false
end

local function outside(position)
	return position.Z < -52
end

-- Through the sally port when the goal is on the other side of the north wall.
local function travel(root, goal, stopAt)
	local here = root.Position
	if outside(here) ~= outside(goal) then
		local near = if outside(here) then Vector3.new(-34, 0, -60) else Vector3.new(-34, 0, -36)
		local far = if outside(here) then Vector3.new(-34, 0, -34) else Vector3.new(-34, 0, -62)
		local inDoorway = math.abs(here.X + 34) < 2.5 and here.Z < -34 and here.Z > -62
		headFor(root, if inDoorway then far else near, 1.2)
		return false
	end
	-- Out of the sally port, clear the gate tower before turning toward the road.
	if here.Z > -68 and here.Z < -52 and here.X < -16 and here.X > -45 and goal.Z < -52 and goal.X > here.X + 6 then
		headFor(root, Vector3.new(-32, 0, -72), 1)
		return false
	end
	-- To someone at the gate, go past the front of its tower, not through it.
	if
		math.abs(here.X) > 9
		and math.abs(here.X) < 45
		and here.Z < -52
		and here.Z > -90
		and goal.Z < -52
		and goal.Z > -70
		and math.abs(goal.X) <= 9
	then
		headFor(root, Vector3.new(if here.X < 0 then -6 else 6, 0, -72), 1)
		return false
	end
	-- In the river: out by the castle bank, clear of the bridge's wing walls.
	if here.Y < -2 and here.Z < -118 and here.Z > -172 then
		headFor(root, Vector3.new(if here.X < 0 then -28 else 28, 0, -108), 1)
		return false
	end
	-- Beside the road on the castle bank, step onto it before the bridge.
	if goal.Z < -116 and here.Z > -126 and here.Z < -96 and math.abs(here.X) > 7 then
		headFor(root, Vector3.new(0, 0, -108), 1)
		return false
	end
	-- Off the road beyond the river, go by the bridge: a straight line snags on its far end.
	local across = here.Z < -178
	if across ~= (goal.Z < -178) and (math.abs(here.X) > 10 or math.abs(goal.X) > 10) then
		local onBridge = math.abs(here.X) < 3 and here.Z <= -108 and here.Z >= -188
		local castleEnd, farEnd = Vector3.new(0, 0, -112), Vector3.new(0, 0, -185)
		local own, other = if across then farEnd else castleEnd, if across then castleEnd else farEnd
		headFor(root, if onBridge then other else own, 2)
		return false
	end
	return headFor(root, goal, stopAt)
end

-- Unstick: hop if the bot wants to move and does not.
local lastSpot, lastMoved = Vector3.zero, os.clock()
local function unstick(humanoid, root)
	if (root.Position - lastSpot).Magnitude > 1.5 or direction == Vector3.zero then
		lastSpot = root.Position
		lastMoved = os.clock()
	elseif os.clock() - lastMoved > 1.5 then
		humanoid.Jump = true
		if os.clock() - lastMoved > 3 then
			direction = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
			task.wait(0.5)
			lastMoved = os.clock()
		end
	end
end

-- Acting ---------------------------------------------------------------------

local function weaponOf(tool)
	local id = tool and tool:GetAttribute("WeaponId")
	for _, weapon in Weapons do
		if weapon.id == id then
			return weapon
		end
	end
	return nil
end

local function owned()
	local set = {}
	for id in string.gmatch(player:GetAttribute("OwnedWeapons") or "", "[^,]+") do
		set[id] = true
	end
	return set
end

local function buy(category, id, price)
	local ok, bought, message = pcall(function()
		return remotes.BuyItem:InvokeServer(category, id)
	end)
	log(`BUY {category} {id} {ok and bought} {message}`)
	if ok and bought then
		mark("purchase")
		bump("purchases")
		bump("gold_spent", price)
	end
	task.wait(0.3)
	return ok and bought
end

-- Counts how many different things the knight could buy right now: a choice only
-- counts when there are at least two.
local function affordable()
	local gold = player:GetAttribute("Gold") or 0
	local set, tier, n = owned(), player:GetAttribute("ArmorTier") or 0, 0
	local at = math.max(1, wave())
	for _, weapon in Weapons do
		if not set[weapon.id] and weapon.unlockWave <= at and weapon.price <= gold then
			n += 1
		end
	end
	for _, armor in Armor do
		if armor.tier > tier and armor.unlockWave <= at and armor.price <= gold then
			n += 1
		end
	end
	for _, troop in Troops do
		if troop.unlockWave <= at and troop.price <= gold then
			n += 1
		end
	end
	return n
end

local function shop()
	if affordable() >= 2 then
		bump("shop_choices")
	end
	local at = math.max(1, wave())
	local tier = player:GetAttribute("ArmorTier") or 0
	local set = owned()
	local best = 0
	for _, weapon in Weapons do
		if set[weapon.id] and weapon.kind == "melee" then
			best = math.max(best, weapon.damage / weapon.cooldown)
		end
	end
	for index = #Weapons, 1, -1 do
		local weapon = Weapons[index]
		local gold = player:GetAttribute("Gold") or 0
		if
			weapon.kind == "melee"
			and not set[weapon.id]
			and weapon.unlockWave <= at
			and weapon.price <= gold
			and weapon.damage / weapon.cooldown > best * 1.1
		then
			buy("weapon", weapon.id, weapon.price)
			break
		end
	end
	for index = #Armor, 1, -1 do
		local armor = Armor[index]
		if armor.tier > tier and armor.unlockWave <= at and armor.price <= (player:GetAttribute("Gold") or 0) then
			buy("armor", armor.id, armor.price)
			break
		end
	end
	for index = #Troops, 1, -1 do
		local troop = Troops[index]
		while troop.unlockWave <= at and troop.price + 60 <= (player:GetAttribute("Gold") or 0) do
			if not buy("troop", troop.id, troop.price) then
				break
			end
		end
	end
end

local dodgeRemote = remotes:FindFirstChild("Dodge")
local furyRemote = remotes:FindFirstChild("Fury")
local boonRemote = remotes:FindFirstChild("PickBoon")

local function pickBoon()
	local offer = player:GetAttribute("BoonOffer")
	if boonRemote and type(offer) == "string" and offer ~= "" then
		task.wait(1 + math.random())
		local ids = string.split(offer, ",")
		local index = math.random(#ids)
		boonRemote:FireServer(index)
		log(`BOON {ids[index]} of {offer}`)
		mark("boon")
		bump("boons")
		bump("boon_choices")
		reward("boon")
		task.wait(0.4)
	end
end

-- The game's controller listens for this and dodges as it does for a key press.
local oldDodge = player:FindFirstChild("BotDodge")
if oldDodge then
	oldDodge:Destroy()
end
local botDodge = Instance.new("BindableEvent")
botDodge.Name = "BotDodge"
botDodge.Parent = player
local lastDodge = 0
local function dodge(root, from)
	if not dodgeRemote or os.clock() - lastDodge < 1.3 then
		return
	end
	lastDodge = os.clock()
	local away = flat(root.Position - from)
	local side = Vector3.new(-away.Z, 0, away.X)
	local toward = if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis
	-- As a person would, not over the bank into the river, nor against a parapet.
	for _, way in { toward, -toward, if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis } do
		local landing = root.Position + way * 14
		if landing.Z > -118 or landing.Z < -172 or math.abs(landing.X) < 7 then
			toward = way
			break
		end
	end
	-- The game's own controller moves the body; ask it, so the bot dodges as a player does.
	local bindable = player:FindFirstChild("BotDodge")
	if bindable then
		bindable:Fire(toward)
	else
		dodgeRemote:FireServer(toward)
	end
	mark("dodge")
	bump("dodges")
end

local lastSwing = 0
local judged = {} -- invader -> the end of the windup it last decided about
local standing = {} -- invader -> where it was first seen standing, and when
local function fight(character, humanoid, root)
	local model, distance = nearestInvader(root.Position)
	if not model then
		return false
	end
	local target = model.HumanoidRootPart
	local tool = character:FindFirstChildOfClass("Tool")
	local weapon = weaponOf(tool)
	if not weapon then
		local backpack = player:FindFirstChildOfClass("Backpack")
		local spare = backpack and backpack:FindFirstChildOfClass("Tool")
		if spare then
			humanoid:EquipTool(spare)
		end
		return true
	end
	-- Only chase what has crossed the bridge or come close; never leave the castle side.
	if target.Position.Z < -175 and distance > 25 then
		-- An invader that stands still out there would stall the wave: after 8 s, go to it.
		local seen = standing[model]
		-- Compare on the ground: a stuck invader hops in place.
		if not seen or flat(target.Position - seen.position).Magnitude > 3 then
			standing[model] = { position = target.Position, since = os.clock() }
			return false
		end
		if os.clock() - seen.since < 8 then
			return false
		end
	end
	-- Dodge a blow that is on its way: one decision for each, better the more
	-- skilled the bot, and as late as a person reacts.
	local windup = model:GetAttribute("Windup")
	if windup and distance < 16 and judged[model] ~= windup then
		judged[model] = windup
		if math.random() < SKILL * 0.7 then
			dodge(root, target.Position)
		end
	end
	local reach = weapon.reach - 1.5
	if distance > reach then
		travel(root, target.Position, reach)
	else
		direction = Vector3.zero
		local wait = weapon.cooldown + (1 - SKILL) * 0.25
		if os.clock() - lastSwing > wait then
			lastSwing = os.clock()
			swungAt = os.clock()
			tool:Activate()
			bump("swings")
			mark("swing")
		end
	end
	if furyRemote and (player:GetAttribute("Valour") or 0) >= 100 and distance < 14 then
		furyRemote:FireServer()
		mark("fury")
		bump("furies")
		reward("fury")
		task.wait(0.3)
	end
	return true
end

local errandsFor = -1
local function errands(root)
	if errandsFor == wave() then
		return
	end
	errandsFor = wave()
	task.wait(1.5)
	shop()
	log(`READY wave {wave()}`)
	-- A newcomer does not know the START WAVE vote before the first wave.
	if wave() > 1 then
		task.delay(4, function()
			if phase() == "Prepare" then
				remotes.VoteSkip:FireServer()
			end
		end)
	end
end

-- Sampling -------------------------------------------------------------------

local samples, inAction, deadTime, waiting = 0, 0, 0, 0
local stretch, longestStretch, longestAt = 0, 0, 0
local longestLater = 0 -- the same, counting only what came after the first kill
local fighting = 0 -- samples with an invader near, whatever else is open
local lowSaves, wasLow, minHealth = 0, false, 1
local minPrincess = 1
local frames, slowFrames, frameTime = 0, 0, 0
table.insert(
	connections,
	RunService.RenderStepped:Connect(function(dt)
		frames += 1
		frameTime += dt
		if dt > 1 / 20 then
			slowFrames += 1
		end
	end)
)
local actionByMinute = {}
local waveAt, phaseAt, lastWave, lastPhase = {}, {}, nil, nil
local deaths = 0
player.CharacterAdded:Connect(function()
	log("SPAWN")
end)

local function sample()
	samples += 1
	local _, humanoid, root = parts()
	local minute = math.floor(now() / 60) + 1
	actionByMinute[minute] = actionByMinute[minute] or { n = 0, action = 0 }
	actionByMinute[minute].n += 1
	local busy = false
	if root then
		local _, distance = nearestInvader(root.Position)
		busy = distance <= FIGHT_RANGE
		if distance <= FIGHT_RANGE then
			mark("contact")
		end
		local health = humanoid.Health / humanoid.MaxHealth
		minHealth = math.min(minHealth, health)
		if health < 0.3 then
			wasLow = true
		elseif wasLow and health > 0.6 then
			wasLow = false
			lowSaves += 1
		end
	else
		deadTime += SAMPLE
		if wasLow ~= nil then
			wasLow = false
		end
	end
	local offer = player:GetAttribute("BoonOffer")
	local choosing = type(offer) == "string" and offer ~= ""
	if busy then
		fighting += 1
	end
	if busy or choosing then
		inAction += 1
		actionByMinute[minute].action += 1
		stretch = 0
	else
		waiting += SAMPLE
		stretch += SAMPLE
		if first.kill then
			longestLater = math.max(longestLater, stretch)
		end
		if stretch > longestStretch then
			longestStretch = stretch
			longestAt = now()
		end
	end
	local princessMax = state:GetAttribute("PrincessMaxHealth") or 1
	minPrincess = math.min(minPrincess, (state:GetAttribute("PrincessHealth") or princessMax) / princessMax)
	if wave() ~= lastWave or phase() ~= lastPhase then
		lastWave, lastPhase = wave(), phase()
		log(`PHASE {lastPhase} wave {lastWave} left {state:GetAttribute("EnemiesLeft")}`)
		table.insert(phaseAt, { t = math.floor(now()), phase = lastPhase, wave = lastWave })
	end
end

-- Where things stand, every 10 s, to explain a quiet stretch afterwards.
local function whereabouts()
	local _, humanoid, root = parts()
	if root then
		local model, distance = nearestInvader(root.Position)
		local at = root.Position
		local near = "nobody"
		if model then
			local spot = model.HumanoidRootPart.Position
			near = string.format("%s %.0f off at %.0f,%.0f,%.0f", model.Name, distance, spot.X, spot.Y, spot.Z)
		end
		log(
			string.format(
				"AT %.0f,%.0f,%.0f health %.0f left %s near %s",
				at.X,
				at.Y,
				at.Z,
				humanoid.Health,
				tostring(state:GetAttribute("EnemiesLeft")),
				near
			)
		)
	end
end

local function round(value, places)
	local scale = 10 ^ (places or 2)
	return math.floor(value * scale + 0.5) / scale
end

local function publish(done)
	table.sort(rewards)
	local gaps, longestGap = {}, 0
	for i = 2, #rewards do
		table.insert(gaps, rewards[i] - rewards[i - 1])
		longestGap = math.max(longestGap, rewards[i] - rewards[i - 1])
	end
	longestGap = math.max(longestGap, now() - rewards[#rewards])
	table.sort(feedback)
	local minutes = {}
	for i, entry in actionByMinute do
		minutes[i] = round(entry.action / math.max(1, entry.n))
	end
	report.Value = HttpService:JSONEncode({
		done = done,
		seconds = round(now(), 0),
		joinedBefore = round(joinedBefore, 1),
		skill = SKILL,
		first = first,
		counts = counts,
		actionShare = round(inAction / math.max(1, samples)),
		actionByMinute = minutes,
		waitingSeconds = round(waiting, 0),
		deadSeconds = round(deadTime, 0),
		fightShare = round(fighting / math.max(1, samples)),
		longestIdle = round(longestStretch, 1),
		longestIdleEndedAt = round(longestAt, 0),
		longestIdleAfterFirstKill = round(longestLater, 1),
		rewardsPerMinute = round((#rewards - 1) / (now() / 60)),
		longestRewardGap = round(longestGap, 1),
		killsPerMinute = round((player:GetAttribute("Kills") or 0) / (now() / 60)),
		kills = player:GetAttribute("Kills"),
		level = player:GetAttribute("Level"),
		gold = player:GetAttribute("Gold"),
		wave = wave(),
		deaths = deaths,
		lowSaves = lowSaves,
		minPrincess = round(minPrincess),
		damageTaken = damageTaken,
		damageDealt = damageDealt,
		hitDelayMedian = if #feedback > 0 then round(feedback[math.ceil(#feedback / 2)], 3) else nil,
		fps = round(frames / math.max(0.001, frameTime), 1),
		slowFrameShare = round(slowFrames / math.max(1, frames), 4),
		phases = phaseAt,
	})
	report:SetAttribute("Done", done)
	timeline.Value = string.sub(table.concat(lines, "\n"), -190000)
end

task.spawn(function()
	while now() < SECONDS do
		local ok, err = pcall(sample)
		if not ok then
			log(`SAMPLE ERROR {err}`)
		end
		task.wait(SAMPLE)
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	RunService:UnbindFromRenderStep("RavenholdBot")
	publish(true)
end)

task.spawn(function()
	while now() < SECONDS - 5 do
		task.wait(10)
		-- never overwrite the final report, which says done
		if now() < SECONDS then
			pcall(whereabouts)
			pcall(publish, false)
		end
	end
end)

task.spawn(function()
	local alive = true
	while now() < SECONDS do
		local character, humanoid, root = parts()
		if root then
			alive = true
			local ok, err = pcall(function()
				pickBoon()
				if phase() == "Prepare" then
					errands(root)
				end
				if not fight(character, humanoid, root) then
					travel(root, Vector3.new(0, 0, WATER_Z), 4)
				end
				unstick(humanoid, root)
			end)
			if not ok then
				log(`BOT ERROR {err}`)
			end
		else
			direction = Vector3.zero
			if alive then
				alive = false
				deaths += 1
				log("DIED")
			end
		end
		task.wait(0.08)
	end
end)

return "bot started"
