--!strict
-- Echo Hunters server: relic nodes, Pulse/Collect/Shop remotes, movement and rate checks, saving.
-- The server owns positions, time and randomness; clients only send requests (pulse, shop, hatch, travel).

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.EchoConfig)
local Rules = require(ReplicatedStorage.Shared.EchoRules)
local EggRules = require(ReplicatedStorage.Shared.EggRules)
local PetRules = require(ReplicatedStorage.Shared.PetRules)
local ProgressRules = require(ReplicatedStorage.Shared.ProgressRules)
local RelicRules = require(ReplicatedStorage.Shared.RelicRules)
local ScannerModels = require(ReplicatedStorage.Shared.ScannerModels)
local GearRules = require(ReplicatedStorage.Shared.GearRules)
local Guard = require(ReplicatedStorage.Shared.Guard)
local Tree = require(ReplicatedStorage.Shared.TreeConfig)
local Currency = require(ReplicatedStorage.Shared.CurrencyRules)
local SaveData = require(ReplicatedStorage.Shared.SaveData)

local RESPAWN_SECONDS = 8
local SPEED_MARGIN = 1.25 -- allowed speed = the player's own walk speed (from Movement Speed nodes) x margin
local MOVE_SLACK = 6 -- studs, for latency and physics jitter
local FLAG_SECONDS = 10 -- after an impossible move, actions are refused this long (longer than walking would take)
local SAMPLE_SECONDS = 0.25
local AUTOSAVE_SECONDS = 60
-- calls per second and burst, per player
local LIMITS = { Pulse = { 3, 5 }, Shop = { 4, 8 }, Hatch = { 2, 3 }, Travel = { 1, 2 }, Dev = { 5, 10 } }

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local pulseRemote = Instance.new("RemoteEvent")
pulseRemote.Name = "Pulse"
pulseRemote.Parent = remotes
local collectRemote = Instance.new("RemoteEvent") -- server -> client only: collect results and "too hard" notices
collectRemote.Name = "Collect"
collectRemote.Parent = remotes
local shopRemote = Instance.new("RemoteEvent") -- client -> server: (kind, id); server -> client: (ok, reason)
shopRemote.Name = "Shop"
shopRemote.Parent = remotes
local inventoryRemote = Instance.new("RemoteEvent") -- client -> server: (no args) resend; server -> client: snapshot
inventoryRemote.Name = "Inventory"
inventoryRemote.Parent = remotes
local hatchRemote = Instance.new("RemoteEvent") -- client -> server: (eggId, count); server -> client: (ok, results | reason)
hatchRemote.Name = "Hatch"
hatchRemote.Parent = remotes
local goalsRemote = Instance.new("RemoteEvent") -- client -> server: (no args) resend; server -> client: contracts + mastery
goalsRemote.Name = "Goals"
goalsRemote.Parent = remotes
local relicRemote = Instance.new("RemoteEvent") -- client -> server: ("collect", signalId); server -> client: (event, ...)
relicRemote.Name = "Relic"
relicRemote.Parent = remotes
local petXpRemote = Instance.new("RemoteEvent") -- server -> client only: equipped pets' level and XP
petXpRemote.Name = "PetXp"
petXpRemote.Parent = remotes
local travelRemote = Instance.new("RemoteEvent") -- client -> server: (zoneId)
travelRemote.Name = "Travel"
travelRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

local relicFolder = Instance.new("Folder")
relicFolder.Name = "Relics"
relicFolder.Parent = workspace

local rng = Random.new()
local nodes: { [string]: { node: Rules.Node, part: BasePart, spot: BasePart, zone: string, owner: number? } } = {}
local nextId = 0

local function spawnNode(spot: BasePart, zoneId: string, forced: string?, owner: number?)
	if spot:GetAttribute("DevSpot") and forced == nil then
		spot:Destroy() -- developer test relics don't respawn
		return
	end
	nextId += 1
	local id = "n" .. nextId
	local relicId = forced or Rules.PickRelic(rng:NextNumber(), zoneId)
	-- A neutral, invisible anchor: same size and colour for every relic, so its type can't be read from the
	-- replicated part. The client draws the relic model only for relics a pulse revealed (types come with the hits).
	local p = Instance.new("Part")
	p.Name = id
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(2, 2, 2)
	p.Position = Vector3.new(spot.Position.X, 1.6, spot.Position.Z)
	p.Transparency = 1
	p.Parent = relicFolder
	nodes[id] = { node = { id = id, relicId = relicId, x = spot.Position.X, z = spot.Position.Z }, part = p, spot = spot, zone = zoneId, owner = owner }
end

-- Each zone's builder script makes workspace.<ZoneId> with NodeSpots, and optionally Amplifiers.
type Amp = { x: number, z: number, r: number, mult: number }
local amps: { Amp } = {}
for _, zoneId in Config.ZONE_ORDER do
	local model = workspace:WaitForChild(zoneId)
	for _, spot in model:WaitForChild("NodeSpots"):GetChildren() do
		spawnNode(spot :: BasePart, zoneId)
	end
	local zone = Config.ZONES[zoneId]
	local folder = model:FindFirstChild("Amplifiers")
	if folder and zone.amplifierRadius and zone.amplifierMult then
		for _, trunk in folder:GetChildren() do
			if trunk:GetAttribute("Amplifier") and trunk:IsA("BasePart") then
				table.insert(amps, { x = trunk.Position.X, z = trunk.Position.Z, r = zone.amplifierRadius, mult = zone.amplifierMult })
			end
		end
	end
end

-- Zone gates (built by the zone scripts above): travel is only accepted next to one.
local gates: { { zone: string, pos: Vector3, reach: number } } = {}
local gateHomes = table.clone(Config.ZONE_ORDER)
table.insert(gateHomes, Config.HUB.id)
for _, zoneId in gateHomes do
	for _, d in workspace:WaitForChild(zoneId):GetDescendants() do
		local target = d:GetAttribute("ZoneGate")
		if d:IsA("ProximityPrompt") and type(target) == "string" and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(gates, { zone = target, pos = d.Parent.Position, reach = d.MaxActivationDistance + 6 })
		end
	end
end

-- Pulse boost from standing near an amplifier (positions are the server's own).
local function ampAt(x: number, z: number): number
	for _, a in amps do
		local dx, dz = a.x - x, a.z - z
		if dx * dx + dz * dz <= a.r * a.r then
			return a.mult
		end
	end
	return 1
end

local hunters: { [Player]: Rules.Hunter } = {}
local loaded: { [Player]: boolean } = {} -- only these are ever saved
type Track = { x: number, z: number, t: number, flaggedUntil: number, hist: { { number } }? }
local tracks: { [Player]: Track } = {}
local walkOf: { [Player]: number } = {} -- current walk speed from the tree (server value)
local tutorialCollects: { [Player]: number } = {} -- shard nodes collected this session (tutorial step 3)
local buckets: { [Player]: { [string]: Guard.Bucket } } = {}
local warned: { [Player]: { [string]: number } } = {} -- relic -> when we last told the player it is too hard

-- Errors in unpublished places (Studio); the game then runs without saving.
local storeOk, storeOrErr = pcall(DataStoreService.GetDataStore, DataStoreService, "EchoHunters")
local store: DataStore? = if storeOk then storeOrErr else nil
if not storeOk then
	warn("Echo: DataStore unavailable, saving is off: " .. tostring(storeOrErr))
end
local function key(player: Player): string
	return "User_" .. player.UserId -- this pattern lets Roblox delete it on right-to-be-forgotten requests
end

local JOB = if game.JobId ~= "" then game.JobId else "studio"
local CLAIM_TRIES, CLAIM_WAIT = 8, 3 -- the previous server may still be finishing its final save
local saving: { [Player]: boolean } = {} -- one save at a time per player
local leaving: { [Player]: boolean } = {} -- final save started; autosaves skip these
local devSession: { [Player]: boolean } = {} -- used dev tools: never saved, lock released on leave
local pending = 0 -- saves in flight, so shutdown can wait for them

-- Saves only while this server holds the player's session lock. release clears the lock (leaving, shutdown).
-- Saves for one player never overlap, so an autosave can't land after (and re-lock over) the final save.
local function save(player: Player, release: boolean?)
	if not release and leaving[player] then
		return
	end
	if release then
		leaving[player] = true
	end
	local waited = 0
	while saving[player] and waited < 15 do
		waited += task.wait(0.1)
	end
	local h = hunters[player]
	if h == nil or store == nil or not loaded[player] or saving[player] then
		return
	end
	saving[player] = true
	pending += 1
	local data = SaveData.Serialize(h)
	local lost = false
	local ok, err = pcall(store.UpdateAsync, store, key(player), function(stored)
		lost = not SaveData.Owns(stored, JOB, os.time())
		if lost then
			return nil -- another server owns the record now; never overwrite it
		end
		data.lock = if release then nil else { job = JOB, t = os.time() }
		return data, { player.UserId }
	end)
	saving[player] = nil
	pending -= 1
	if not ok then
		warn("Echo: save failed for " .. key(player) .. ": " .. tostring(err))
	elseif lost then
		warn("Echo: lost the session lock for " .. key(player) .. ", saving stopped")
		loaded[player] = nil
		if player.Parent then -- playing on without saving would silently lose their progress
			player:Kick("Your save was opened on another server. Please rejoin.")
		end
	end
end

-- Loads the record and stamps our lock on it in one write. Returns "ok" plus data, "locked", or "error".
local function claim(player: Player): (string, any)
	local s = store :: DataStore
	for _ = 1, CLAIM_TRIES do
		local got = nil
		local ok, err = pcall(s.UpdateAsync, s, key(player), function(stored)
			got = SaveData.Claim(stored, JOB, os.time())
			return got, { player.UserId }
		end)
		if not ok then
			return "error", err
		elseif got ~= nil then
			return "ok", got
		elseif player.Parent == nil then
			return "locked", nil
		end
		task.wait(CLAIM_WAIT)
	end
	return "locked", nil
end

-- For a player who left while we were claiming: drop our lock without touching their data.
local function unlock(player: Player)
	local s = store :: DataStore
	pcall(s.UpdateAsync, s, key(player), function(stored)
		if type(stored) ~= "table" or not SaveData.Owns(stored, JOB, os.time()) then
			return nil
		end
		local d = table.clone(stored)
		d.lock = nil
		return d, { player.UserId }
	end)
end

-- Gameplay waits for the player's save: before it loads, requests would act on a placeholder profile
-- (e.g. a returning player getting a tutorial popup). Unpublished places (no store) are always ready.
local function ready(player: Player): boolean
	return store == nil or loaded[player] == true
end

-- Per-player rate limit for one remote.
local function take(player: Player, remote: string): boolean
	local b = buckets[player]
	if b == nil then
		return false
	end
	local now, limit = os.clock(), LIMITS[remote]
	b[remote] = b[remote] or Guard.NewBucket(now, limit[2])
	return Guard.Take(b[remote], now, limit[1], limit[2])
end

-- The handheld scanner: welded to the right hand, rebuilt when the tier changes (visible to everyone).
local scannerTierOf: { [Player]: string } = {}
local function equipScanner(player: Player, tier: string)
	local character = player.Character
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	if character == nil or hand == nil then
		return
	end
	local old = character:FindFirstChild("Scanner")
	if old and old:GetAttribute("Tier") == tier then
		return
	end
	if old then
		old:Destroy()
	end
	local model = ScannerModels.Build(tier)
	local grip = model.PrimaryPart :: BasePart
	model:PivotTo(hand.CFrame * CFrame.new(0, -0.45, -0.25))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = hand, grip
	weld.Parent = grip
	model.Parent = character
	scannerTierOf[player] = tier
end

-- Mirrors the hunter onto replicated attributes the HUD reads. Display only; the server keeps the real state.
local function sync(player: Player)
	local h = hunters[player]
	if h == nil then
		return
	end
	local stats = player:FindFirstChild("leaderstats")
	local shards = stats and stats:FindFirstChild("Shards") :: IntValue?
	if shards then
		shards.Value = h.shards
	end
	player:SetAttribute("Shards", h.shards)
	local owned = {}
	for id in h.nodes do
		table.insert(owned, id)
	end
	player:SetAttribute("Nodes", table.concat(owned, ","))
	for _, id in Config.NODE_ORDER do
		player:SetAttribute("Found_" .. id, h.found[id] or 0)
	end
	local s = Rules.Stats(h)
	player:SetAttribute("Essence", h.essence)
	player:SetAttribute("Pickup", s.pickup)
	player:SetAttribute("Tutorial", h.tutorial)
	local tier = Rules.ScannerTier(h)
	player:SetAttribute("Scanner", tier)
	if scannerTierOf[player] ~= tier then
		equipScanner(player, tier)
	end
	player:SetAttribute("WalkSpeed", s.walkSpeed)
	local old = walkOf[player]
	walkOf[player] = s.walkSpeed
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.WalkSpeed ~= s.walkSpeed then
		hum.WalkSpeed = s.walkSpeed
	end
	if old and s.walkSpeed < old then
		tracks[player] = nil -- slower now: restart the track so the old allowance isn't compared against
	end
	player:SetAttribute("Cooldown", s.cooldown)
	player:SetAttribute("TreeStrength", Rules.TreeStrength(h))
	player:SetAttribute("AutoPickupUnlocked", s.autoPickup)
	player:SetAttribute("AutoPulseUnlocked", s.autoPulse)
	player:SetAttribute("AutoPickupOn", h.settings.autoPickup)
	player:SetAttribute("AutoPulseOn", h.settings.autoPulse)
	for _, id in Config.MODULE_ORDER do
		player:SetAttribute("Mod_" .. id, h.modules[id] or 0)
		local e, sh = GearRules.ModuleCost(h, id)
		player:SetAttribute("ModCost_" .. id, if e then string.format("%d,%d", e, sh :: number) else "")
	end
	player:SetAttribute("Module", h.module or "")
	player:SetAttribute("Slots", h.slots)
	player:SetAttribute("SlotCost", GearRules.NextSlotCost(h) or -1)
	for _, zoneId in Config.ZONE_ORDER do
		player:SetAttribute("Zone_" .. zoneId, Rules.ZoneOpen(h, zoneId))
	end
	player:SetAttribute("Hatches", h.hatches)
	player:SetAttribute("Pity", h.pity)
	player:SetAttribute("Radius", s.radius)
	player:SetAttribute("Strength", s.strength)
end

local function newId(): string
	return HttpService:GenerateGUID(false)
end

-- Sends the pet inventory to its owner and publishes equipped pet types for everyone's follow visuals.
local function syncPets(player: Player)
	local h = hunters[player]
	if h == nil then
		return
	end
	local list, defs = {}, {}
	for id, it in h.items do
		table.insert(list, {
			id = id,
			def = it.def,
			variant = it.variant,
			level = it.level,
			xp = it.xp,
			how = it.how,
			locked = it.locked,
			favorite = it.favorite,
			equipped = table.find(h.equipped, id) ~= nil,
		})
	end
	for _, id in h.equipped do
		table.insert(defs, h.items[id].def .. ":" .. h.items[id].variant)
	end
	player:SetAttribute("Pets", table.concat(defs, ","))
	local ever = {}
	for def in h.everOwned do
		table.insert(ever, def)
	end
	local loadouts = {}
	for i = 1, Config.LOADOUTS do
		loadouts[i] = #(h.loadouts[i] or {})
	end
	inventoryRemote:FireClient(
		player,
		{
			slots = h.slots,
			capacity = Config.PET_CAPACITY,
			items = list,
			everOwned = ever,
			loadouts = loadouts,
			relics = h.relics,
			relicLocks = h.relicLocks,
			relicsFound = h.relicsFound,
			relicsEver = h.relicsEver,
		}
	)
end

local function rollUnit(): number
	return rng:NextNumber()
end

-- Tops up contracts and sends them with mastery levels to the owner.
local function syncGoals(player: Player)
	local h = hunters[player]
	if h == nil then
		return
	end
	ProgressRules.Fill(h, newId, rollUnit)
	local mastery = {}
	for _, zoneId in Config.ZONE_ORDER do
		local level = Rules.MasteryLevel(h, zoneId)
		local base = Config.MASTERY.base[zoneId]
		mastery[zoneId] = {
			level = level,
			xp = h.mastery[zoneId] or 0,
			nextXp = if level < Config.MASTERY.maxLevel then base * (level + 1) ^ 2 else nil,
		}
	end
	goalsRemote:FireClient(player, { contracts = h.contracts, mastery = mastery })
end

local function onJoin(player: Player)
	if hunters[player] then
		return
	end
	hunters[player] = Rules.NewHunter() -- placeholder until the saved hunter loads
	buckets[player] = {}
	warned[player] = {}
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local shards = Instance.new("IntValue")
	shards.Name = "Shards"
	shards.Parent = stats
	stats.Parent = player
	sync(player)
	syncPets(player)
	syncGoals(player)
	player.CharacterAdded:Connect(function(character)
		-- Spawning is a legal teleport: restart the track at the spawn the server placed them on,
		-- keeping any active flag so a reset can't wash away a speed-check flag.
		local old = tracks[player]
		tracks[player] = nil
		player:SetAttribute("Zone", Config.HUB.id) -- everyone (re)spawns in the hub
		task.defer(sync, player) -- applies the tree's walk speed to the new Humanoid
		task.defer(function()
			character:WaitForChild("RightHand", 5)
			scannerTierOf[player] = nil -- new body: attach the scanner again
			local h = hunters[player]
			equipScanner(player, if h then Rules.ScannerTier(h) else "Starter")
		end)
		local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if root and tracks[player] == nil then
			tracks[player] = {
				x = root.Position.X,
				z = root.Position.Z,
				t = os.clock(),
				flaggedUntil = if old then old.flaggedUntil else 0,
			}
		end
	end)
	if store == nil then
		return
	end
	local status, data = claim(player)
	if player.Parent == nil then
		if status == "ok" then
			unlock(player)
		end
		return
	end
	if status == "ok" then
		hunters[player] = SaveData.Load(data, newId)
		loaded[player] = true
		sync(player)
		syncPets(player)
		syncGoals(player)
	elseif status == "locked" then
		player:Kick("Your save is still open on another server. Please rejoin in a minute.")
	else
		-- Never save over data we failed to read. Unpublished places in Studio always land here.
		warn("Echo: could not load " .. key(player) .. ", saving is off for this session: " .. tostring(data))
	end
end
Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do -- players who joined while we waited for the cavern
	task.spawn(onJoin, player)
end

Players.PlayerRemoving:Connect(function(player)
	if devSession[player] and store then
		devSession[player] = nil
		unlock(player) -- dev test sessions never save, but must not leave the save locked
	end
	save(player, true)
	hunters[player], loaded[player], tracks[player], buckets[player], leaving[player] = nil, nil, nil, nil, nil
	warned[player], walkOf[player], tutorialCollects[player], scannerTierOf[player] = nil, nil, nil, nil
end)

-- Release every lock before the server goes away, waiting for saves to finish (Roblox allows ~30 s).
game:BindToClose(function()
	for player in loaded do
		if not leaving[player] then
			task.spawn(save, player, true)
		end
	end
	local waited = 0
	repeat
		waited += task.wait(0.2)
	until pending == 0 or waited > 25
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player in loaded do
			task.spawn(save, player)
		end
	end
end)

local function rootXZ(player: Player): (number?, number?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return nil, nil
	end
	return root.Position.X, root.Position.Z
end

-- Sample every player's position; an impossible jump flags them for FLAG_SECONDS.
-- A move is ok if it is possible both from the last sample and from the oldest kept sample (~1 s ago).
-- Checking only consecutive samples would let the slack refill every 0.25 s (about 44 studs/s unflagged).
local function moveOk(player: Player, t: Track, x: number, z: number, now: number): boolean
	local max = (walkOf[player] or 16) * SPEED_MARGIN
	if not Guard.MoveOk(t.x, t.z, t.t, x, z, now, max, MOVE_SLACK) then
		return false
	end
	local a = if t.hist then t.hist[1] else nil
	return a == nil or Guard.MoveOk(a[1], a[2], a[3], x, z, now, max, MOVE_SLACK)
end

local sinceSample = 0
RunService.Heartbeat:Connect(function(dt)
	sinceSample += dt
	if sinceSample < SAMPLE_SECONDS then
		return
	end
	sinceSample = 0
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local x, z = rootXZ(player)
		if x and z then
			local t = tracks[player]
			if t and not moveOk(player, t, x, z, now) then
				t.flaggedUntil = now + FLAG_SECONDS
			end
			-- keep the last 4 samples: the oldest (~1 s back) stops slack adding up sample after sample
			local hist = if t then t.hist or {} else {}
			if t then
				table.insert(hist, { t.x, t.z, t.t })
				if #hist > 4 then
					table.remove(hist, 1)
				end
			end
			tracks[player] = { x = x, z = z, t = now, flaggedUntil = if t then t.flaggedUntil else 0, hist = hist }
		end
	end
end)

-- Rate limit, then movement check (including the gap since the last sample). Returns the position to use.
local function allow(player: Player, remote: string): (number?, number?)
	if not take(player, remote) then
		return nil, nil
	end
	local now = os.clock()
	local x, z = rootXZ(player)
	local t = tracks[player]
	if x == nil or z == nil or t == nil or now < t.flaggedUntil then
		return nil, nil
	end
	if not moveOk(player, t, x, z, now) then
		t.flaggedUntil = now + FLAG_SECONDS
		return nil, nil
	end
	return x, z
end

-- Collects one revealed node for the player if every rule passes (revealed, in pickup range, strong enough).
-- Removing the node from `nodes` before any yield means two players (or two loops) can't both collect it.
-- Returns collected, levelled (a pet levelled up). The caller syncs once per batch.
local WARN_AGAIN_SECONDS = 10
local function collectNode(player: Player, h: Rules.Hunter, id: string, x: number, z: number): (boolean, boolean)
	local entry = nodes[id]
	if entry == nil or (entry.owner and entry.owner ~= player.UserId) then
		return false, false -- developer test relics belong to the developer who spawned them
	end
	local ok, result = Rules.TryCollect(h, os.clock(), entry.node, x, z)
	if not ok then
		local w = warned[player]
		local now = os.clock()
		if result == "too_hard" and w and now - (w[id] or -math.huge) >= WARN_AGAIN_SECONDS then
			w[id] = now -- at most one notice per relic every 10 s, even with Auto PULSE
			local relic = Config.NODES[entry.node.relicId]
			collectRemote:FireClient(player, id, nil, "too_hard", relic.hardness, Rules.Stats(h).strength)
		end
		return false, false
	end
	nodes[id] = nil
	h.grants[id] = nil -- node ids are never reused and the node is gone, so the ledger needn't keep it
	local pos = entry.part.Position
	entry.part:Destroy()
	local levelled = PetRules.AddXp(h, result :: number)
	ProgressRules.OnCollect(h, entry.node.relicId, result :: number)
	-- the relic type is safe to share once it's collected (the client uses it for the magnet effect colour)
	collectRemote:FireClient(player, id, result, pos, entry.node.relicId)
	task.delay(RESPAWN_SECONDS, spawnNode, entry.spot, entry.zone)
	return true, levelled
end

-- Picks up every revealed relic within the pickup radius of (x, z).
local function pickupAround(player: Player, h: Rules.Hunter, x: number, z: number)
	local reach = Rules.Stats(h).pickup
	local any, levelled = false, false
	local collectedCount = 0
	for id in h.revealed do
		local entry = nodes[id]
		if entry then
			local dx, dz = entry.node.x - x, entry.node.z - z
			if dx * dx + dz * dz <= reach * reach then
				local got, up = collectNode(player, h, id, x, z)
				any, levelled = any or got, levelled or up
				collectedCount += if got then 1 else 0
			end
		end
	end
	if any then -- one resync per batch, not per relic
		tutorialCollects[player] = (tutorialCollects[player] or 0) + collectedCount
		RelicRules.TutorialEvent(h, "collect", tutorialCollects[player])
		sync(player)
		syncGoals(player)
		if levelled then
			syncPets(player)
		end
		local xp = {}
		for _, eid in h.equipped do
			xp[eid] = { level = h.items[eid].level, xp = h.items[eid].xp }
		end
		if next(xp) then
			petXpRemote:FireClient(player, xp) -- keeps XP bars live without resending the inventory
		end
	end
end

-- RELIC SIGNALS: a few hidden Relics per zone. A pulse (or a Detection pet) reveals one to that player;
-- the player must walk up and collect it deliberately (Relic remote "collect"). First collector takes it.
type Signal = { id: string, relicId: string, zone: string, pos: Vector3, part: BasePart, revealed: { [Player]: number }, owner: number? }
local signals: { [string]: Signal } = {}
local signalFolder = Instance.new("Folder")
signalFolder.Name = "RelicSignals"
signalFolder.Parent = workspace
local signalCount = 0
local RELIC_REVEAL_SECONDS = 30

local function spawnSignal(zoneId: string)
	local relicId = RelicRules.Pick(rng:NextNumber(), zoneId)
	local zone = Config.ZONES[zoneId]
	if relicId == nil or zone == nil then
		return
	end
	signalCount += 1
	local id = "r" .. signalCount
	local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(24, 80)
	local pos = Vector3.new(zone.origin[1] + math.cos(a) * d, 1.8, zone.origin[3] + math.sin(a) * d)
	local p = Instance.new("Part") -- neutral invisible anchor, like shard nodes: its type is never replicated
	p.Name = id
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(2, 2, 2)
	p.Position = pos
	p.Transparency = 1
	p.Parent = signalFolder
	signals[id] = { id = id, relicId = relicId, zone = zoneId, pos = pos, part = p, revealed = {} }
end
for _, zoneId in Config.ZONE_ORDER do
	for _ = 1, Config.RELIC_SIGNALS.perZone do
		spawnSignal(zoneId)
	end
end

Players.PlayerRemoving:Connect(function(player)
	for _, sig in signals do
		sig.revealed[player] = nil
	end
end)

local function revealSignal(player: Player, sig: Signal, how: string)
	if (sig.revealed[player] or 0) > os.clock() then
		return
	end
	sig.revealed[player] = os.clock() + RELIC_REVEAL_SECONDS
	relicRemote:FireClient(player, "reveal", sig.id, sig.relicId, sig.pos, RELIC_REVEAL_SECONDS, how)
end

local function revealRelicsAround(player: Player, x: number, z: number, radius: number)
	for _, sig in signals do
		local dx, dz = sig.pos.X - x, sig.pos.Z - z
		if dx * dx + dz * dz <= radius * radius then
			revealSignal(player, sig, "pulse")
		end
	end
end

relicRemote.OnServerEvent:Connect(function(player, action: any, id: any)
	local h = hunters[player]
	if h == nil or action ~= "collect" or not ready(player) or not take(player, "Shop") then
		return
	end
	local sig = if type(id) == "string" and #id <= 16 then signals[id] else nil
	local t = tracks[player]
	if sig == nil or t == nil or os.clock() < t.flaggedUntil or (sig.revealed[player] or 0) < os.clock() or (sig.owner and sig.owner ~= player.UserId) then
		relicRemote:FireClient(player, "gone", id)
		return
	end
	local reach = Config.RELIC_SIGNALS.pickupReach
	if (Vector3.new(t.x, 0, t.z) - Vector3.new(sig.pos.X, 0, sig.pos.Z)).Magnitude > reach + 4 then
		relicRemote:FireClient(player, "too_far", id)
		return
	end
	local ok, reason = RelicRules.TryCollect(h, sig.relicId)
	if not ok then
		relicRemote:FireClient(player, reason, id, Config.RELICS[sig.relicId].hardness, Rules.Stats(h).strength)
		return
	end
	-- remove before anything else can run: a signal is claimed once
	signals[id] = nil
	sig.part:Destroy()
	for other in sig.revealed do
		if other ~= player and other.Parent then
			relicRemote:FireClient(other, "gone", id)
		end
	end
	relicRemote:FireClient(player, "collected", id, sig.relicId)
	sync(player)
	syncPets(player)
	if sig.owner == nil then -- developer test signals don't add to the world's signal count
		task.delay(Config.RELIC_SIGNALS.respawnSeconds, spawnSignal, sig.zone)
	end
end)

-- Detection pets: every PET_DETECT.seconds, a bounded chance to sense the nearest hidden Relic nearby.
task.spawn(function()
	while true do
		task.wait(Config.PET_DETECT.seconds)
		for player, h in hunters do
			local chance = Rules.DetectChance(h)
			local t = tracks[player]
			if chance > 0 and t and ready(player) and rng:NextNumber() < chance then
				local best, bd = nil, Config.PET_DETECT.radius
				for _, sig in signals do
					local d = (Vector3.new(sig.pos.X, 0, sig.pos.Z) - Vector3.new(t.x, 0, t.z)).Magnitude
					if d < bd and (sig.revealed[player] or 0) < os.clock() then
						best, bd = sig, d
					end
				end
				if best then
					revealSignal(player, best, "pet")
				end
			end
		end
	end
end)

-- One PULSE at (x, z): reveal within the reveal radius, then magnet-collect what is in pickup range.
local function doPulse(player: Player, h: Rules.Hunter, x: number, z: number)
	local list = {}
	for _, n in nodes do
		table.insert(list, n.node)
	end
	local mult = ampAt(x, z)
	local ok, hits = Rules.TryPulse(h, os.clock(), x, z, list, mult)
	if not ok then
		return
	end
	local s = Rules.Stats(h)
	local zone = Config.ZONES[player:GetAttribute("Zone") :: string]
	local secs = (if zone and zone.revealSeconds then zone.revealSeconds else Config.PULSE.revealSeconds) + s.revealAdd
	local types = {}
	for _, id in hits :: { string } do
		types[id] = nodes[id].node.relicId -- revealed relics may show what they are
	end
	pulseRemote:FireClient(player, s.radius * math.clamp(mult, 0.5, 2), hits, secs, s.pickup, types)
	revealRelicsAround(player, x, z, s.radius * math.clamp(mult, 0.5, 2))
	pickupAround(player, h, x, z)
	if RelicRules.TutorialEvent(h, "pulse") then
		-- tutorial step 1 done: the one guaranteed starter pet, equipped and shown like a hatch
		local okPet, item = Rules.GrantPet(h, Config.STARTER_PET, newId(), os.time(), "starter")
		if not okPet then
			h.tutorial = 0 -- couldn't grant (e.g. full inventory): offer it again on a later pulse
		end
		if okPet then
			Rules.TryEquip(h, (item :: Rules.Item).id)
			hatchRemote:FireClient(player, true, { { def = Config.STARTER_PET, rarity = Config.PETS[Config.STARTER_PET].rarity, milestone = true } })
		end
		sync(player)
		syncPets(player)
	end
end

pulseRemote.OnServerEvent:Connect(function(player)
	if not ready(player) then
		return
	end
	local h = hunters[player]
	local x, z = allow(player, "Pulse")
	if h == nil or x == nil or z == nil then
		return
	end
	doPulse(player, h, x, z)
end)

-- Auto PULSE and Auto Pickup run here on the server, on the movement samples, so clients never
-- send collect requests and nothing can go faster than the cooldown. Bounded: revealed nodes only.
task.spawn(function()
	while true do
		task.wait(SAMPLE_SECONDS)
		local now = os.clock()
		for player, h in hunters do
			local t = tracks[player]
			if t and not leaving[player] and ready(player) and now >= t.flaggedUntil and now - t.t < 1 then
				-- one player's error must not stop automation for everyone
				local ok, err = pcall(function()
					local s = Rules.Stats(h)
					if s.autoPulse and h.settings.autoPulse and now - h.lastPulse >= s.cooldown then
						doPulse(player, h, t.x, t.z)
					elseif s.autoPickup and h.settings.autoPickup and next(h.revealed) then
						pickupAround(player, h, t.x, t.z)
					end
				end)
				if not ok then
					warn("Echo: auto loop error for " .. player.UserId .. ": " .. tostring(err))
				end
			end
		end
	end
end)

local function nearStation(player: Player, station: string): boolean
	local st = Config.STATIONS[station]
	local t = tracks[player]
	if st == nil or t == nil or os.clock() < t.flaggedUntil or player:GetAttribute("Zone") ~= Config.HUB.id then
		return false -- not while speed-flagged, and stations only exist in the hub
	end
	local o = Config.HUB.origin
	local dx, dz = (o[1] + st.pos[1]) - t.x, (o[3] + st.pos[3]) - t.z
	return dx * dx + dz * dz <= st.reach * st.reach
end

local function zoneMaxHardness(player: Player): number
	local zoneId = player:GetAttribute("Zone")
	local best = 0
	for _, id in Config.NODE_ORDER do
		local n = Config.NODES[id]
		if n.zone == zoneId then
			best = math.max(best, n.hardness)
		end
	end
	return if best > 0 then best else math.huge
end

-- Upgrades and pets. kind, id and on come from the client, so all are checked here and in EchoRules.
-- The second value says whether the pet inventory changed.
local SHOP: { [string]: (Rules.Hunter, any, any) -> (boolean, string?) } = {
	node = function(h, id)
		return Rules.TryBuyNode(h, id)
	end,
	setting = function(h, name, on)
		if (name ~= "autoPulse" and name ~= "autoPickup") or type(on) ~= "boolean" then
			return false, "bad_setting"
		end
		h.settings[name] = on
		return true, nil
	end,
	equip_best = function(h, mode, zoneHardness)
		local ok = GearRules.EquipBest(h, mode, zoneHardness)
		return ok, nil
	end,
	relic_lock = function(h, relicId, on)
		return RelicRules.TrySetLock(h, relicId, on)
	end,
	relic_sell = function(h, order)
		local ok, r = RelicRules.TrySell(h, order)
		return ok, if ok then nil else r :: string
	end,
	equip = function(h, id)
		return Rules.TryEquip(h, id)
	end,
	unequip = function(h, id)
		return Rules.TryUnequip(h, id)
	end,
	lock = function(h, id, on)
		return Rules.TrySetFlag(h, id, "locked", on)
	end,
	favorite = function(h, id, on)
		return Rules.TrySetFlag(h, id, "favorite", on)
	end,
	module = function(h, moduleId)
		return GearRules.TryUpgradeModule(h, moduleId)
	end,
	use_module = function(h, moduleId)
		return GearRules.TryEquipModule(h, moduleId)
	end,
	slot = function(h)
		return GearRules.TryBuySlot(h)
	end,
	save_loadout = function(h, i)
		return GearRules.TrySaveLoadout(h, i)
	end,
	use_loadout = function(h, i)
		local ok, r = GearRules.TryUseLoadout(h, i)
		return ok, if ok then nil else r :: string
	end,
	claim = function(h, contractId)
		return ProgressRules.TryClaim(h, contractId)
	end,
	zone = function(h, zoneId)
		return Rules.TryUnlockZone(h, zoneId)
	end,
	recycle = function(h, ids)
		local ok, r = PetRules.TryRecycle(h, ids)
		return ok, if ok then nil else r :: string
	end,
	craft = function(h, kind, ids)
		local ok, r = PetRules.TryCraft(h, kind, ids, newId(), os.time())
		return ok, if ok then nil else r :: string
	end,
}

shopRemote.OnServerEvent:Connect(function(player, kind: any, id: any, on: any)
	if not ready(player) then
		return
	end
	local h = hunters[player]
	if not take(player, "Shop") then
		return
	end
	local action = if type(kind) == "string" then SHOP[kind] else nil
	if h == nil or action == nil then
		return
	end
	-- Some actions only work at their hub station (server-sampled position, never the client's word).
	local station = if kind == "craft" then (if id == "golden" then "Golden" elseif id == "rainbow" then "Rainbow" else nil)
		elseif kind == "module" then "Crafting"
		else nil
	if station and not nearStation(player, station) then
		shopRemote:FireClient(player, false, "not_at_station")
		return
	end
	if kind == "equip_best" then
		on = zoneMaxHardness(player) -- strength above the current zone's hardest node is worth nothing
	end
	local ok, reason = action(h, id, on)
	if ok then
		sync(player)
		if kind == "claim" or kind == "zone" or kind == "node" then
			syncGoals(player) -- new contracts can depend on zones and strength
		end
		if kind ~= "node" and kind ~= "setting" and kind ~= "claim" and kind ~= "zone" and kind ~= "module" and kind ~= "use_module" and kind ~= "relic_lock" and kind ~= "relic_sell" then
			syncPets(player)
		end
	end
	shopRemote:FireClient(player, ok, reason)
end)

-- The client asks once its UI is ready, since the join-time snapshot can arrive before it listens.
inventoryRemote.OnServerEvent:Connect(function(player)
	if take(player, "Shop") then
		syncPets(player)
	end
end)

local function eggRoll(): EggRules.Rolls
	return { secret = rng:NextNumber(), rarity = rng:NextNumber(), pick = rng:NextNumber() }
end

-- Egg stands; hatching is only accepted beside the stand for that egg.
local eggStands: { [string]: Vector3 } = {}
for _, eggId in Config.EGG_ORDER do
	local home = Config.EGGS[eggId].zone
	local stand = workspace:WaitForChild(if home == "Hub" then "Hub" else home):FindFirstChild("Egg_" .. eggId, true) :: BasePart?
	if stand then
		eggStands[eggId] = stand.Position
	end
end
local EGG_REACH = 18 -- prompt distance 12 plus margin

hatchRemote.OnServerEvent:Connect(function(player, eggId: any, count: any)
	if not ready(player) then
		return
	end
	local h = hunters[player]
	local x, z = allow(player, "Hatch")
	local stand = if type(eggId) == "string" then eggStands[eggId] else nil
	if h == nil or x == nil or z == nil or stand == nil then
		return
	end
	if (Vector3.new(x, 0, z) - Vector3.new(stand.X, 0, stand.Z)).Magnitude > EGG_REACH then
		hatchRemote:FireClient(player, false, "too_far")
		return
	end
	local ok, result = EggRules.TryHatch(h, eggId, count, eggRoll, newId, os.time())
	if ok then
		sync(player)
		syncPets(player)
	end
	hatchRemote:FireClient(player, ok, result)
end)

-- Travel between unlocked zones. The server moves the character and restarts the speed track at the destination.
travelRemote.OnServerEvent:Connect(function(player, zoneId: any)
	local h = hunters[player]
	-- allow() applies the rate limit and the speed check, so a flagged or teleporting player can't travel
	local x, z = allow(player, "Travel")
	local isHub = zoneId == Config.HUB.id
	local zone = if isHub then Config.HUB elseif type(zoneId) == "string" then Config.ZONES[zoneId] else nil
	local character = player.Character
	if h == nil or x == nil or z == nil or zone == nil or character == nil or not (isHub or Rules.ZoneOpen(h, zoneId)) then
		return
	end
	-- only from beside a gate, so travel can't be used as a free teleport across a zone
	local nearGate = false
	for _, g in gates do
		nearGate = nearGate or (g.zone == zoneId and (Vector3.new(g.pos.X, 0, g.pos.Z) - Vector3.new(x, 0, z)).Magnitude <= g.reach)
	end
	if not nearGate then
		return
	end
	local o = zone.origin
	local dest = Vector3.new(o[1] + rng:NextNumber(-3, 3), o[2] + 4, o[3] - 4)
	character:PivotTo(CFrame.new(dest))
	-- the new track starts where the server put them; the old flag time carries over
	local old = tracks[player]
	tracks[player] = { x = dest.X, z = dest.Z, t = os.clock(), flaggedUntil = if old then old.flaggedUntil else 0 }
	player:SetAttribute("Zone", zoneId)
	if zoneId == "Cavern" and h.tutorial == 1 then
		RelicRules.TutorialEvent(h, "enter_cavern")
		sync(player)
	end
end)

goalsRemote.OnServerEvent:Connect(function(player)
	if take(player, "Shop") then
		syncGoals(player)
	end
end)

-- Developer test tools. Allowed only for allowlisted UserIds, and only in Studio or a listed test place.
-- Any use turns saving off for that session, so test grants never reach a real save. Every action is logged.
local DevAccess = require(script.Parent:WaitForChild("DevAccess"))
local devRemote = Instance.new("RemoteEvent") -- client -> server: (action, arg); server -> client: (ok, info)
devRemote.Name = "Dev"
devRemote.Parent = remotes
local devWhere = RunService:IsStudio() or DevAccess.TEST_PLACE_IDS[game.PlaceId] == true

local function isDev(player: Player): boolean
	return devWhere and DevAccess.USER_IDS[player.UserId] == true
end

local function devStats(h: Rules.Hunter): { [string]: any }
	local s = Rules.Stats(h)
	local pets = {}
	for _, id in h.equipped do
		local it = h.items[id]
		table.insert(pets, string.format("%s Lv%d %s", it.def, it.level, it.variant))
	end
	return {
		treeStrength = Rules.TreeStrength(h),
		strength = s.strength,
		reveal = math.floor(s.radius * 10) / 10,
		pickup = math.floor(s.pickup * 10) / 10,
		cooldown = math.floor(s.cooldown * 100) / 100,
		pets = table.concat(pets, ", "),
		pity = h.pity,
	}
end

local DEV: { [string]: (Player, Rules.Hunter, any) -> (boolean, any) } = {
	shards = function(_, h, n)
		if not (type(n) == "number" and n > 0 and n <= 1e9 and n == math.floor(n)) then
			return false, "bad_amount"
		end
		h.shards = math.min(h.shards + n, Currency.MAX_BALANCE)
		return true, nil
	end,
	essence = function(_, h, n)
		if not (type(n) == "number" and n > 0 and n <= 1e9 and n == math.floor(n)) then
			return false, "bad_amount"
		end
		h.essence += n
		return true, nil
	end,
	zones = function(_, h)
		for zoneId, z in Config.ZONES do
			if z.unlock then
				h.zones[zoneId] = true
			end
		end
		return true, nil
	end,
	node = function(_, h, id) -- one node plus its prerequisites; "all" for the whole tree; "reset" clears it
		if id == "all" then
			for _, nodeId in Tree.ORDER do
				Rules.GrantNode(h, nodeId)
			end
		elseif id == "reset" then
			table.clear(h.nodes)
		elseif type(id) == "string" and Tree.NODES[id] then
			Rules.GrantNode(h, id)
		else
			return false, "unknown_node"
		end
		table.clear(h.revealed)
		return true, nil
	end,
	mastery = function(player, h, level)
		local zoneId = player:GetAttribute("Zone")
		local base = if type(zoneId) == "string" then Config.MASTERY.base[zoneId] else nil
		if base == nil or not (type(level) == "number" and level >= 0 and level <= Config.MASTERY.maxLevel) then
			return false, "bad_level"
		end
		h.mastery[zoneId] = base * math.floor(level) ^ 2
		return true, nil
	end,
	pity = function(_, h, n)
		if not (type(n) == "number" and n >= 0 and n < Config.LEGENDARY_PITY) then
			return false, "bad_pity"
		end
		h.pity = math.floor(n)
		return true, nil
	end,
	pet = function(_, h, def)
		local ok, r = Rules.GrantPet(h, def, newId(), os.time(), "dev")
		return ok, if ok then nil else r
	end,
	pets_level = function(_, h, level) -- sets every equipped pet's level
		if not (type(level) == "number" and level >= 1 and level <= Config.PET_MAX_LEVEL) then
			return false, "bad_level"
		end
		for _, id in h.equipped do
			h.items[id].level, h.items[id].xp = math.floor(level), 0
		end
		table.clear(h.revealed)
		return true, nil
	end,
	pets_variant = function(_, h, variant)
		if type(variant) ~= "string" or not Config.VARIANTS[variant] then
			return false, "bad_variant"
		end
		for _, id in h.equipped do
			h.items[id].variant = variant
		end
		table.clear(h.revealed)
		return true, nil
	end,
	relic = function(player, _, relicId) -- spawns one relic 6 studs in front of the developer
		local relic = if type(relicId) == "string" then Config.NODES[relicId] else nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if relic == nil or root == nil then
			return false, "bad_relic"
		end
		local spot = Instance.new("Part")
		spot.Name = "DevSpot"
		spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.Transparency = true, false, false, false, 1
		spot.Size = Vector3.one
		local p = root.Position + root.CFrame.LookVector * 6
		spot.Position = Vector3.new(p.X, 0.5, p.Z)
		spot:SetAttribute("DevSpot", true)
		spot.Parent = workspace
		spawnNode(spot, relic.zone, relicId, player.UserId)
		return true, nil
	end,
	signal = function(player, _, relicId) -- a revealed Relic signal 8 studs in front of the developer
		local r = if type(relicId) == "string" then Config.RELICS[relicId] else nil
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r == nil or root == nil then
			return false, "bad_relic"
		end
		signalCount += 1
		local id = "r" .. signalCount
		local p0 = root.Position + root.CFrame.LookVector * 8
		local pos = Vector3.new(p0.X, 1.8, p0.Z)
		local p = Instance.new("Part")
		p.Name = id
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = true, false, false, false, 1
		p.Size = Vector3.new(2, 2, 2)
		p.Position = pos
		p.Parent = signalFolder
		local sig = { id = id, relicId = relicId, zone = r.zone, pos = pos, part = p, revealed = {}, owner = player.UserId }
		signals[id] = sig
		revealSignal(player, sig, "pulse")
		return true, nil
	end,
	teleport = function(player, h, zoneId)
		local zone = if zoneId == Config.HUB.id then Config.HUB elseif type(zoneId) == "string" then Config.ZONES[zoneId] else nil
		local character = player.Character
		if zone == nil or character == nil then
			return false, "bad_zone"
		end
		h.zones[zoneId] = if zone.unlock then true else nil
		local o = zone.origin
		local dest = Vector3.new(o[1], o[2] + 4, o[3] - 4)
		character:PivotTo(CFrame.new(dest))
		tracks[player] = { x = dest.X, z = dest.Z, t = os.clock(), flaggedUntil = 0 }
		player:SetAttribute("Zone", zoneId)
		return true, nil
	end,
	reset = function(player) -- a clean test profile (the real save is untouched: saving is already off)
		hunters[player] = Rules.NewHunter()
		return true, nil
	end,
	xp = function(_, h, n) -- XP to equipped pets, the same path collecting uses
		if not (type(n) == "number" and n > 0 and n <= 1e9) then
			return false, "bad_amount"
		end
		return true, PetRules.AddXp(h, math.floor(n))
	end,
	-- Presets: each starts from a clean test profile, then sets up a representative state.
	preset = function(player, _, name)
		local h = Rules.NewHunter()
		hunters[player] = h
		h.tutorial = if name == "fresh" then 0 else Config.TUTORIAL.steps -- only Fresh replays the tutorial
		if name == "fresh" then
			return true, nil
		elseif name == "zone2" then -- a legit-looking build that just reached the Forest
			h.shards = 3000
			for _, id in { "Strength2", "Reveal3", "Pickup2", "AutoPulse" } do
				Rules.GrantNode(h, id)
			end
			for _, r in { "EmberShard", "TideGlass", "MoonPearl", "StormCore" } do
				h.found[r] = 3
			end
			h.zones.Forest = true
			GearRules.EquipBest(h)
			h.tutorial = Config.TUTORIAL.steps
		elseif name == "max" then
			for _, id in Tree.ORDER do
				Rules.GrantNode(h, id)
			end
			for zoneId, z in Config.ZONES do
				h.zones[zoneId] = if z.unlock then true else nil
			end
			h.shards, h.essence = 1000000, 10000
		elseif name == "pets" then
			h.shards, h.essence, h.slots = 100000, 5000, Config.PET_SLOTS.freeMax
			local levels = { 1, 19, 20, 49, 50 }
			local i = 0
			for def in Config.PETS do
				i += 1
				local ok, item = Rules.GrantPet(h, def, newId(), os.time(), "dev")
				if ok then
					(item :: any).level = levels[(i - 1) % #levels + 1]
				end
			end
			for _, variant in { "golden", "rainbow" } do
				local ok, item = Rules.GrantPet(h, "CavernWyrm", newId(), os.time(), "dev")
				if ok then
					(item :: any).variant = variant
				end
			end
			GearRules.EquipBest(h)
		elseif name == "stress" then -- the heaviest legitimate state: everything maxed, full inventory, autos on
			for _, id in Tree.ORDER do
				Rules.GrantNode(h, id)
			end
			for zoneId, z in Config.ZONES do
				h.zones[zoneId] = if z.unlock then true else nil
			end
			h.shards, h.essence, h.slots = 10000000, 100000, Config.PET_SLOTS.max
			local defs = {}
			for def in Config.PETS do
				table.insert(defs, def)
			end
			table.sort(defs)
			for i = 1, Config.PET_CAPACITY do
				local ok, item = Rules.GrantPet(h, defs[(i - 1) % #defs + 1], newId(), os.time(), "dev")
				if ok then
					(item :: any).level = Config.PET_MAX_LEVEL
					;(item :: any).variant = if i % 3 == 0 then "rainbow" elseif i % 3 == 1 then "golden" else "normal"
				end
			end
			GearRules.EquipBest(h)
			h.settings.autoPulse, h.settings.autoPickup = true, true
		else
			return false, "unknown_preset"
		end
		return true, nil
	end,
	stats = function()
		return true, nil
	end,
}

devRemote.OnServerEvent:Connect(function(player, action: any, arg: any)
	if not isDev(player) or not take(player, "Dev") then
		return -- not a developer here: ignore silently
	end
	local fn = if type(action) == "string" then DEV[action] else nil
	local h = hunters[player]
	if fn == nil or h == nil then
		return
	end
	if loaded[player] then
		loaded[player] = nil -- isolate: nothing from this session is saved any more
		devSession[player] = true -- still release the session lock when they leave
		warn("Echo dev: saving turned off for " .. player.UserId .. " (test session)")
	end
	local ok, info = fn(player, h, arg)
	print(string.format("Echo dev: %d %s(%s) -> %s %s", player.UserId, action, tostring(arg), tostring(ok), tostring(info)))
	h = hunters[player] :: Rules.Hunter
	sync(player)
	syncPets(player)
	syncGoals(player)
	devRemote:FireClient(player, ok, if ok then devStats(h) else info)
end)

Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("IsDev", isDev(player))
end)
for _, player in Players:GetPlayers() do
	player:SetAttribute("IsDev", isDev(player))
end
