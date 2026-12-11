--!strict
-- HUD: Shard/Essence counter, the three menu buttons (TREE, PETS, GOALS) and the Goals panel
-- (contracts, zone mastery, collection). Eggs and portals are handled in the world by their own scripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
local goalsRemote = remotes:WaitForChild("Goals") :: RemoteEvent
local inventoryRemote = remotes:WaitForChild("Inventory") :: RemoteEvent

local DARK = Color3.fromRGB(22, 24, 38)
local PANEL = Color3.fromRGB(34, 38, 60)
local OFF = Color3.fromRGB(80, 82, 100)
local GOOD = Color3.fromRGB(70, 190, 120)
local GOLD = Color3.fromRGB(255, 220, 110)
local WHITE = Color3.new(1, 1, 1)
local RARITY = {
	Common = Color3.fromRGB(200, 200, 200),
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(180, 100, 255),
	Legendary = Color3.fromRGB(255, 120, 210),
	Secret = Color3.fromRGB(255, 240, 150),
}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end
local function corner(inst: Instance, px: number)
	new("UICorner", { CornerRadius = UDim.new(0, px) }, inst)
end
local function label(text: string, props: { [string]: any }, parent: Instance): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = WHITE, TextScaled = true, Text = text }, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
local gui = new("ScreenGui", { Name = "Hud", ResetOnSpawn = false }, playerGui)

-- Counter, top centre.
local counter = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(220, 44), BackgroundColor3 = DARK, BackgroundTransparency = 0.2 }, gui)
corner(counter, 22)
local shardText = label("◆ 0", { Size = UDim2.new(1, -20, 0.8, 0), Position = UDim2.new(0, 10, 0.1, 0), TextColor3 = GOLD }, counter)
local stroke = new("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.5 }, counter)

-- Menu buttons, left middle (clear of the PULSE button and the phone thumbstick).
local tabs = new("Frame", { Name = "Tabs", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(120, 186), BackgroundTransparency = 1 }, gui)
new("UIListLayout", { Padding = UDim.new(0, 8) }, tabs)
local function tabButton(text: string, color: Color3, window: string)
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 56), BackgroundColor3 = color, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = WHITE, Text = text }, tabs)
	corner(b, 14)
	new("UIStroke", { Color = WHITE, Thickness = 2, Transparency = 0.6 }, b)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	b.Activated:Connect(function()
		playerGui:SetAttribute("OpenWindow", if playerGui:GetAttribute("OpenWindow") == window then "" else window)
	end)
end
tabButton("TREE", Color3.fromRGB(50, 120, 210), "tree")
tabButton("PETS", Color3.fromRGB(50, 160, 100), "pets")
tabButton("GOALS", Color3.fromRGB(190, 130, 40), "goals")

-- Goals window: contracts, mastery, collection.
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromScale(0.62, 0.76), BackgroundColor3 = PANEL, Visible = false }, gui)
corner(panel, 16)
new("UISizeConstraint", { MaxSize = Vector2.new(560, 560) }, panel)
local title = label("Goals", { Size = UDim2.new(1, -70, 0, 36), Position = UDim2.fromOffset(16, 10), TextXAlignment = Enum.TextXAlignment.Left }, panel)
local close = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = OFF, Text = "X", Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE }, panel)
corner(close, 18)
local list = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -24, 1, -68), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, panel)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

type Contract = { id: string, kind: string, zone: string, target: number, rarity: string?, progress: number, reward: number }
type MasteryInfo = { level: number, xp: number, nextXp: number? }
local goals: { contracts: { Contract }, mastery: { [string]: MasteryInfo } } = { contracts = {}, mastery = {} }
local everOwned: { [string]: boolean } = {}
local ownedNow: { [string]: boolean } = {}

local function describe(c: Contract): string
	local zone = Config.ZONES[c.zone].name
	if c.kind == "collect" then
		return string.format("Collect %d relics in %s", c.target, zone)
	elseif c.kind == "shards" then
		return string.format("Earn %d Shards in %s", c.target, zone)
	end
	return string.format("Find a %s or rarer relic in %s", tostring(c.rarity), zone)
end

local function heading(text: string, order: number)
	label(text, { Size = UDim2.new(1, -8, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = GOLD, LayoutOrder = order }, list)
end
local function row(order: number, name: string, detail: string, color: Color3?): Frame
	local f = new("Frame", { Size = UDim2.new(1, -8, 0, 58), BackgroundColor3 = DARK, LayoutOrder = order }, list)
	corner(f, 10)
	label(name, { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -150, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or WHITE }, f)
	label(detail, { Position = UDim2.fromOffset(12, 32), Size = UDim2.new(1, -150, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(190, 195, 220) }, f)
	return f
end

local function render()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	heading("Contracts", 1)
	for i, c in goals.contracts do
		local f = row(1 + i, describe(c), string.format("%d / %d   reward ◆%d", c.progress, c.target, c.reward))
		local done = c.progress >= c.target
		local b = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(124, 40), BackgroundColor3 = if done then GOOD else OFF, Text = if done then "CLAIM" else "IN PROGRESS", Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE, Active = done }, f)
		corner(b, 10)
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
		b.Activated:Connect(function()
			if done then
				shopRemote:FireServer("claim", c.id)
			end
		end)
	end
	heading("Zone mastery", 10)
	for j, zoneId in Config.ZONE_ORDER do
		local m = goals.mastery[zoneId]
		if m then
			local pct = math.floor(m.level * Config.MASTERY.bonusPerLevel * 100 + 0.5)
			row(10 + j, string.format("%s  Lv %d/%d", Config.ZONES[zoneId].name, m.level, Config.MASTERY.maxLevel), if m.nextXp then string.format("+%d%% Shards here   next level %d / %d", pct, m.xp, m.nextXp) else string.format("+%d%% Shards here   mastered", pct))
		end
	end
	local relicsFound, petsSeen, petTotal = 0, 0, 0
	heading("Collection: relics you discovered", 30)
	for i, id in Config.RELIC_ORDER do
		local relic = Config.RELICS[id]
		local found = player:GetAttribute("Found_" .. id) or 0
		relicsFound += if found > 0 then 1 else 0
		if found > 0 then
			row(30 + i, relic.name, string.format("%s, %s   found %d times", relic.rarity, Config.ZONES[relic.zone].name, found), RARITY[relic.rarity])
		else
			row(30 + i, "???", string.format("%s relic in %s", relic.rarity, Config.ZONES[relic.zone].name), OFF)
		end
	end
	heading("Collection: pets", 60)
	local defs = {}
	for def in Config.PETS do
		table.insert(defs, def)
	end
	table.sort(defs, function(a, b)
		local ra, rb = Config.RARITY_RANK[Config.PETS[a].rarity] or 0, Config.RARITY_RANK[Config.PETS[b].rarity] or 0
		return if ra ~= rb then ra < rb else a < b
	end)
	for j, def in defs do
		local pet = Config.PETS[def]
		petTotal += 1
		if everOwned[def] then
			petsSeen += 1
			row(60 + j, pet.name, string.format("%s   %s   %s", pet.rarity, if ownedNow[def] then "owned" else "owned before", pet.blurb), RARITY[pet.rarity])
		else
			row(60 + j, "???", pet.rarity .. " pet, not found yet", OFF)
		end
	end
	title.Text = string.format("Goals    relics %d/%d   pets %d/%d", relicsFound, #Config.RELIC_ORDER, petsSeen, petTotal)
end

goalsRemote.OnClientEvent:Connect(function(snapshot)
	goals = snapshot
	if panel.Visible then
		render()
	end
end)
goalsRemote:FireServer()
inventoryRemote.OnClientEvent:Connect(function(snapshot)
	table.clear(everOwned)
	table.clear(ownedNow)
	for _, def in snapshot.everOwned or {} do
		everOwned[def] = true
	end
	for _, it in snapshot.items do
		ownedNow[it.def] = true
	end
end)

close.Activated:Connect(function()
	playerGui:SetAttribute("OpenWindow", "")
end)
playerGui:GetAttributeChangedSignal("OpenWindow"):Connect(function()
	panel.Visible = playerGui:GetAttribute("OpenWindow") == "goals"
	if panel.Visible then
		render()
	end
end)

local lastShards = 0
local function onChanged()
	local shards = player:GetAttribute("Shards") or 0
	local essence = player:GetAttribute("Essence") or 0
	shardText.Text = "◆ " .. shards .. (if essence > 0 then "   ✨ " .. essence else "")
	if shards > lastShards then
		stroke.Transparency = 0
		counter.Size = UDim2.fromOffset(236, 48)
		TweenService:Create(counter, TweenInfo.new(0.25), { Size = UDim2.fromOffset(220, 44) }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 0.5 }):Play()
	end
	lastShards = shards
end
player.AttributeChanged:Connect(function(name)
	if name == "Shards" or name == "Essence" then
		onChanged()
	end
end)
onChanged()

-- Short toast for refused actions, so nothing fails silently.
local toast = label("", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(360, 30), TextColor3 = Color3.fromRGB(255, 150, 150), TextStrokeTransparency = 0.4, Visible = false }, gui)
local REASONS = {
	insufficient = "Not enough Shards or Essence",
	locked = "Requirements not met yet",
	slots_full = "All pet slots are full",
	inventory_full = "Pet inventory is full",
	protected = "That pet is protected",
	already_owned = "Already owned",
	not_done = "Contract not finished yet",
}
local toastToken = 0
shopRemote.OnClientEvent:Connect(function(ok: boolean, reason: string?)
	if ok or reason == nil then
		return
	end
	toast.Text = REASONS[reason] or ("Can't do that (" .. reason .. ")")
	toast.Visible = true
	toastToken += 1
	local token = toastToken
	task.delay(2.5, function()
		if token == toastToken then
			toast.Visible = false
		end
	end)
end)
