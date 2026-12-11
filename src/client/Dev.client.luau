--!strict
-- Developer test panel: a small DEV button opens a compact panel with collapsible categories.
-- Shown only when the server marks this player IsDev (allowlisted UserId, Studio or a test place).
-- The server re-checks every action, so a modified client gains nothing from this script.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local devRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Dev") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local WHITE = Color3.new(1, 1, 1)
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local gui = new("ScreenGui", { Name = "DevGui", ResetOnSpawn = false, DisplayOrder = 20, Enabled = false }, playerGui)
local open = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 58),
	Size = UDim2.fromOffset(46, 24),
	BackgroundColor3 = Color3.fromRGB(150, 50, 60),
	BackgroundTransparency = 0.2,
	Text = "DEV",
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = WHITE,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, open)
new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, open)

local panel = new("ScrollingFrame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 86),
	Size = UDim2.new(0, 250, 0.62, 0),
	BackgroundColor3 = Color3.fromRGB(26, 16, 20),
	BackgroundTransparency = 0.08,
	Visible = false,
	ScrollBarThickness = 4,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, panel)

local status = new("TextLabel", {
	LayoutOrder = 0,
	Size = UDim2.fromScale(1, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.fromRGB(14, 8, 10),
	TextColor3 = Color3.fromRGB(255, 220, 220),
	Font = Enum.Font.Code,
	TextSize = 12,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Test session: using a tool turns saving off.",
}, panel)
new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, status)

local order = 0
local function category(title: string, actions: { { string } | any }, startOpen: boolean?)
	order += 1
	local header = new("TextButton", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundColor3 = Color3.fromRGB(70, 34, 44),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = WHITE,
	}, panel)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, header)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, header)
	order += 1
	local body = new("Frame", { LayoutOrder = order, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = startOpen == true }, panel)
	new("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 26), CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	local function label()
		header.Text = (if body.Visible then "▾ " else "▸ ") .. title
	end
	label()
	header.Activated:Connect(function()
		body.Visible = not body.Visible
		label()
	end)
	for i, a in actions do
		local b = new("TextButton", {
			LayoutOrder = i,
			Text = a[1],
			BackgroundColor3 = Color3.fromRGB(56, 30, 38),
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextWrapped = true,
			TextColor3 = WHITE,
		}, body)
		new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(function()
			devRemote:FireServer(a[2], a[3])
		end)
	end
end

category("Presets", {
	{ "Fresh player", "preset", "fresh" },
	{ "Zone 2 ready", "preset", "zone2" },
	{ "Max scanner", "preset", "max" },
	{ "Pet testing", "preset", "pets" },
	{ "Stress test", "preset", "stress" },
	{ "Show stats", "stats" },
}, true)
category("Player & currency", { { "+10k Shards", "shards", 10000 }, { "+1M Shards", "shards", 1000000 }, { "+1k Essence", "essence", 1000 }, { "Reset profile", "reset" } })
category("Upgrade tree", { { "Max tree", "node", "all" }, { "Reset tree", "node", "reset" }, { "Strength II only", "node", "Strength2" }, { "Speed V", "node", "Speed5" } })
local petActions = { { "+5k XP equipped", "xp", 5000 }, { "Equipped Lv 20", "pets_level", 20 }, { "Equipped Lv 50", "pets_level", 50 }, { "Equipped Golden", "pets_variant", "golden" }, { "Equipped Rainbow", "pets_variant", "rainbow" }, { "Pity 199", "pity", 199 } }
for _, def in { "Rockmole", "GeodeGolem", "CavernWyrm", "EchoSovereign" } do
	table.insert(petActions, { "Pet " .. def, "pet", def })
end
category("Pets & eggs", petActions)
local zoneActions = { { "Unlock zones", "zones" }, { "Mastery 20 here", "mastery", 20 }, { "Mastery 0 here", "mastery", 0 } }
table.insert(zoneActions, { "Go Hub", "teleport", Config.HUB.id })
for _, zoneId in Config.ZONE_ORDER do
	table.insert(zoneActions, { "Go " .. zoneId, "teleport", zoneId })
end
category("Zones & mastery", zoneActions)
local relicActions = {}
for _, relicId in Config.NODE_ORDER do
	table.insert(relicActions, { Config.NODES[relicId].name, "relic", relicId })
end
category("Spawn shard node", relicActions)
local signalActions = {}
for _, relicId in Config.RELIC_ORDER do
	table.insert(signalActions, { Config.RELICS[relicId].name, "signal", relicId })
end
category("Spawn Relic (inventory)", signalActions)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

devRemote.OnClientEvent:Connect(function(ok: boolean, info: any)
	if ok and type(info) == "table" then
		status.Text = string.format(
			"OK (saving off)  str %s (tree %s)  reveal %s  pickup %s  cd %s  pity %s\npets: %s",
			tostring(info.strength), tostring(info.treeStrength), tostring(info.reveal), tostring(info.pickup),
			tostring(info.cooldown), tostring(info.pity), tostring(info.pets)
		)
	else
		status.Text = "Refused: " .. tostring(info)
	end
end)

local function refresh()
	gui.Enabled = player:GetAttribute("IsDev") == true
end
player:GetAttributeChangedSignal("IsDev"):Connect(refresh)
refresh()
