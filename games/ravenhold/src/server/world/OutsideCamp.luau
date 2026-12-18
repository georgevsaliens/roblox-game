--!strict
-- The Black Banner's two war camps beyond the river, laid out by
-- OutsideCampLayout. Each has two companies of linen ridge tents facing
-- across a curved lane, each company with its own yard, fire, banner and
-- clutter, and laid out differently from the other; the commander's large
-- striped pavilion, banners and officers' tents at the back with the
-- kitchen and smithy either side; a siege workshop yard with a catapult
-- aimed at the castle, a carpenters' lean-to and a watchtower on one side
-- of the way in and two horse lines with carts and a trough on the other;
-- trodden lanes, trampled patches, mud, ruts, straw and last tufts of grass;
-- and a closed stockade (on WorldPlan's stake spots) with fire-lit
-- gateposts. The pieces are built by OutsideCampTents, OutsideCampLife,
-- OutsideCampClutter, OutsideCampSiege and OutsideCampGround. The east camp
-- is the west one mirrored, with its own random seed and a few pieces of
-- its own.
--
-- The muster ground round the spawn point and the road stay clear: every
-- piece's footprint is checked against WorldPlan before it is built. Only
-- tent canvas and the marquee are solid, and they stand off every path.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapLayout = require(ReplicatedStorage.Shared.config.MapLayout)
local WorldPlan = require(ReplicatedStorage.Shared.logic.WorldPlan)
local Build = require(script.Parent.Build)
local CampGround = require(script.Parent.OutsideCampGround)
local Clutter = require(script.Parent.OutsideCampClutter)
local CampKit = require(script.Parent.OutsideCampKit)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.OutsideKit)
local Layout = require(script.Parent.OutsideCampLayout)
local Life = require(script.Parent.OutsideCampLife)
local Siege = require(script.Parent.OutsideCampSiege)
local Tents = require(script.Parent.OutsideCampTents)

local OutsideCamp = {}

-- Gateposts either side of the way in: degrees from the road and distance
-- out, at the ends of the stockade's first runs.
local TORCH_ANGLE, TORCH_RADIUS = 14, 67.5
-- How far inside the camp's flat circle pieces keep (clear of the palisade).
local EDGE_MARGIN = 9
-- How far every footprint keeps from the spawn circle and the road's edge.
local CLEARANCE = 1
-- Each camp's seed for the camps' random stream.
local SEEDS = { west = 1415, east = 2207 }

-- The camp-local frame (origin on the spawn point, -Z down the road) and
-- its yaw.
local function campFrame(name: "west" | "east"): (CFrame, number)
	local centre = if name == "west" then MapLayout.ENEMY_SPAWNS.west else MapLayout.ENEMY_SPAWNS.east
	local route = if name == "west" then MapLayout.ROUTES.west else MapLayout.ROUTES.east
	local yaw = math.atan2(-(route[2].x - centre.x), -(route[2].z - centre.z))
	return CFrame.new(centre.x, 0, centre.z) * CFrame.Angles(0, yaw, 0), yaw
end

-- True if every sampled point of the footprint (corners, edge middles and
-- centre) is outside the spawn circle, inside the palisade and off the road.
local function clear(centre: Vector3, cf: CFrame, item: Layout.Item): boolean
	local hw, hd = item.w / 2, item.d / 2
	local ox, oz = item.ox or 0, item.oz or 0
	for _, u in { -1, 0, 1 } do
		for _, v in { -1, 0, 1 } do
			local p = cf * Vector3.new(ox + u * hw, 0, oz + v * hd)
			local d = Vector3.new(p.X - centre.X, 0, p.Z - centre.Z).Magnitude
			if
				d < WorldPlan.SPAWN_CLEAR_RADIUS + CLEARANCE
				or d > WorldPlan.CAMP_RADIUS - EDGE_MARGIN
				or WorldPlan.distanceToRoads(p.X, p.Z) < WorldPlan.ROAD_HALF_WIDTH + CLEARANCE
			then
				return false
			end
		end
	end
	return true
end

local function build(parent: Instance, item: Layout.Item, cf: CFrame)
	local kind = item.kind
	if kind == "tent" then
		Tents.ridgeTent(parent, cf, item.s or 1, { canvas = item.canvas, patched = item.patched, sag = item.sag })
	elseif kind == "marquee" then
		Tents.marquee(parent, cf)
	elseif kind == "campfire" then
		Life.campfire(parent, cf, { cook = item.cook, hero = item.hero, column = item.column })
	elseif kind == "firewood" then
		Life.firewood(parent, cf)
	elseif kind == "smithy" then
		Life.smithy(parent, cf)
	elseif kind == "horseLine" then
		Life.horseLine(parent, cf)
	elseif kind == "latrine" then
		Life.latrine(parent, cf)
	elseif kind == "laundry" then
		Life.laundry(parent, cf)
	elseif kind == "hideRack" then
		Life.hideRack(parent, cf)
	elseif kind == "loot" then
		Life.loot(parent, cf)
	elseif kind == "cart" then
		Life.cart(parent, cf, item.load or "tarp")
	elseif kind == "barrels" then
		CampKit.barrels(parent, cf, item.count or 3)
	elseif kind == "crates" then
		CampKit.crates(parent, cf)
	elseif kind == "grindstone" then
		Life.grindstone(Build.model("Grindstone", parent), cf)
	elseif kind == "cookPot" then
		Clutter.cookPot(parent, cf)
	elseif kind == "armsStand" then
		Clutter.armsStand(parent, cf)
	elseif kind == "armourRack" then
		Clutter.armourRack(parent, cf)
	elseif kind == "trough" then
		Clutter.trough(parent, cf)
	elseif kind == "stores" then
		Clutter.stores(parent, cf)
	elseif kind == "butcher" then
		Clutter.butcher(parent, cf)
	elseif kind == "bedrolls" then
		Clutter.bedrolls(parent, cf)
	elseif kind == "kindling" then
		Clutter.kindling(parent, cf)
	elseif kind == "warBanner" then
		Siege.warBanner(parent, cf)
	elseif kind == "commanderBanner" then
		Siege.commanderBanner(parent, cf)
	elseif kind == "catapult" then
		Siege.catapult(parent, cf)
	elseif kind == "siegeStores" then
		Siege.siegeStores(parent, cf)
	elseif kind == "lumber" then
		Siege.lumber(parent, cf)
	elseif kind == "weaponRack" then
		Siege.weaponRack(parent, cf)
	elseif kind == "watchtower" then
		Siege.watchtower(parent, cf)
	elseif kind == "workshop" then
		Siege.workshop(parent, cf)
	else
		warn(`OutsideCamp: no builder for "{kind}"`)
	end
end

function OutsideCamp.build(map: Instance, name: "west" | "east")
	local model = Build.model(if name == "west" then "CampWest" else "CampEast", map)
	CampKit.reseed(SEEDS[name])
	local frame, frameYaw = campFrame(name)
	local centre = frame.Position
	-- The east camp is the west camp's mirror image across its road.
	local mirror = if name == "west" then 1 else -1
	local function place(x: number, z: number): Vector3
		local p = frame * Vector3.new(mirror * x, 0, z)
		return Vector3.new(p.X, Ground.heightAt(p.X, p.Z), p.Z)
	end

	local ground = Build.model("CampGround", model)
	for _, item in Layout.ITEMS do
		if item.camp and item.camp ~= name then
			continue
		end
		local spot = place(item.x, item.z)
		local yaw: number
		if item.face == "gate" then
			yaw = Kit.faceYaw(spot.X, spot.Z, MapLayout.GATE_FRONT.x, MapLayout.GATE_FRONT.z)
		else
			-- In camp-local degrees, then mirrored and turned into the world.
			local turn = if item.face == "in"
				then math.deg(math.atan2(item.x, item.z)) + (item.turn or 0)
				elseif item.face == "out" then math.deg(math.atan2(item.x, item.z)) + 180 + (item.turn or 0)
				else item.yaw or 0
			yaw = frameYaw + math.rad(mirror * turn)
		end
		local cf = CFrame.new(spot) * CFrame.Angles(0, yaw, 0)
		if clear(centre, cf, item) then
			build(model, item, cf)
			if item.kind == "tent" then
				CampGround.doorPatch(ground, cf, item.s or 1)
			end
		else
			warn(`OutsideCamp: {name} {item.kind} at ({item.x}, {item.z}) is on the road or muster ground; skipped`)
		end
	end
	CampGround.dress(ground, place)

	-- The stockade, one run centred on each of WorldPlan's stake spots so the
	-- runs meet in a closed ring, broken only by the way in; a few runs are
	-- only half raised.
	local palisade = Build.model("Palisade", model)
	for _, spot in WorldPlan.campProps(name) do
		if spot.kind == "stakes" then
			local cf = CFrame.new(spot.x, Ground.heightAt(spot.x, spot.z), spot.z) * CFrame.Angles(0, spot.yaw, 0)
			Siege.stockade(palisade, cf, not CampKit.chance(0.12))
		end
	end
	-- Gateposts with fire baskets either side of the way in, where the
	-- stockade ends.
	for _, side in { -1, 1 } do
		local a = math.rad(side * TORCH_ANGLE)
		local p = frame * Vector3.new(math.sin(a) * TORCH_RADIUS, 0, -math.cos(a) * TORCH_RADIUS)
		Siege.torchPost(model, p.X, p.Z)
	end
end

return OutsideCamp
