--!strict
-- Echo Hunters M3: relic nodes on the cavern spots, plus the server side of Pulse and Collect.
-- The server owns positions, time and randomness; clients only send "pulse" and a node id.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.EchoConfig)
local Rules = require(ReplicatedStorage.Shared.EchoRules)

local RESPAWN_SECONDS = 8
local RARITY_SIZE = { Common = 1.4, Uncommon = 1.7, Rare = 2, Epic = 2.4, Legendary = 2.8 }

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
local pulseRemote = Instance.new("RemoteEvent")
pulseRemote.Name = "Pulse"
pulseRemote.Parent = remotes
local collectRemote = Instance.new("RemoteEvent")
collectRemote.Name = "Collect"
collectRemote.Parent = remotes
local shopRemote = Instance.new("RemoteEvent") -- client -> server: (kind, id); server -> client: (ok, reason)
shopRemote.Name = "Shop"
shopRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

local relicFolder = Instance.new("Folder")
relicFolder.Name = "Relics"
relicFolder.Parent = workspace

local spots = workspace:WaitForChild("Cavern"):WaitForChild("NodeSpots"):GetChildren()
local rng = Random.new()
local nodes: { [string]: { node: Rules.Node, part: BasePart, spot: BasePart } } = {}
local nextId = 0

local function spawnNode(spot: BasePart)
	nextId += 1
	local id = "n" .. nextId
	local relicId = Rules.PickRelic(rng:NextNumber())
	local relic = Config.RELICS[relicId]
	local size = RARITY_SIZE[relic.rarity] or 1.5
	local p = Instance.new("Part")
	p.Name = id
	p.Anchored, p.CanCollide, p.CanTouch = true, false, false
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(relic.color[1], relic.color[2], relic.color[3])
	p.Size = Vector3.new(size, size, size)
	p.CFrame = CFrame.new(spot.Position.X, size / 2 + 0.3, spot.Position.Z) * CFrame.Angles(math.rad(45), rng:NextNumber(0, 6.28), math.rad(35))
	p.Transparency = 1 -- hidden until this player's pulse reveals it (client-side)
	p.Parent = relicFolder
	nodes[id] = { node = { id = id, relicId = relicId, x = spot.Position.X, z = spot.Position.Z }, part = p, spot = spot }
end

for _, spot in spots do
	spawnNode(spot :: BasePart)
end

local hunters: { [Player]: Rules.Hunter } = {}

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
	for _, id in Config.UPGRADE_ORDER do
		player:SetAttribute("Lvl_" .. id, h.levels[id])
		player:SetAttribute("Cost_" .. id, Rules.NextCost(h, id) or -1)
	end
	for _, id in Config.COMPANION_ORDER do
		player:SetAttribute("Owned_" .. id, h.owned[id] == true)
	end
	for _, id in Config.RELIC_ORDER do
		player:SetAttribute("Found_" .. id, h.found[id] or 0)
	end
	player:SetAttribute("Equipped", h.equipped or "")
	local s = Rules.Stats(h)
	player:SetAttribute("Radius", s.radius)
	player:SetAttribute("Strength", s.strength)
end

local function onJoin(player: Player)
	if hunters[player] then
		return
	end
	hunters[player] = Rules.NewHunter() -- shortcut: no DataStore yet, progress resets on rejoin; add saving before beta.
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local shards = Instance.new("IntValue")
	shards.Name = "Shards"
	shards.Parent = stats
	stats.Parent = player
	sync(player)
end
Players.PlayerAdded:Connect(onJoin)
for _, player in Players:GetPlayers() do -- players who joined while we waited for the cavern
	onJoin(player)
end

Players.PlayerRemoving:Connect(function(player)
	hunters[player] = nil
end)

local function rootXZ(player: Player): (number?, number?)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return nil, nil
	end
	return root.Position.X, root.Position.Z
end

pulseRemote.OnServerEvent:Connect(function(player)
	local h = hunters[player]
	local x, z = rootXZ(player)
	if h == nil or x == nil or z == nil then
		return
	end
	local list = {}
	for _, n in nodes do
		table.insert(list, n.node)
	end
	local ok, hits = Rules.TryPulse(h, os.clock(), x, z, list)
	if ok then
		pulseRemote:FireClient(player, Rules.Stats(h).radius, hits, Config.PULSE.revealSeconds)
	end
end)

collectRemote.OnServerEvent:Connect(function(player, id: any)
	local h = hunters[player]
	local entry = if type(id) == "string" and #id <= 16 then nodes[id] else nil
	local x, z = rootXZ(player)
	if h == nil or entry == nil or x == nil or z == nil then
		return
	end
	local ok, result = Rules.TryCollect(h, os.clock(), entry.node, x, z)
	if not ok then
		if result == "too_hard" then
			collectRemote:FireClient(player, id, nil, result)
		end
		return
	end
	nodes[id] = nil
	local pos = entry.part.Position
	entry.part:Destroy()
	sync(player)
	collectRemote:FireClient(player, id, result, pos)
	task.delay(RESPAWN_SECONDS, spawnNode, entry.spot)
end)

-- Upgrades and companions. kind and id come from the client, so both are checked here and in EchoRules.
local SHOP = {
	upgrade = Rules.TryUpgrade,
	buy = Rules.TryBuyCompanion,
	equip = Rules.TryEquip,
}

shopRemote.OnServerEvent:Connect(function(player, kind: any, id: any)
	local h = hunters[player]
	local action = if type(kind) == "string" then SHOP[kind] else nil
	if h == nil or action == nil then
		return
	end
	local ok, reason = action(h, id)
	if ok then
		sync(player)
	end
	shopRemote:FireClient(player, ok, reason)
end)
