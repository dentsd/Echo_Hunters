--!strict
-- Developer test panel. Shown only when the server marks this player IsDev (allowlisted UserId, Studio or
-- a test place). The server re-checks every action, so a modified client gains nothing from this script.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local devRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Dev") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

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
	Position = UDim2.new(1, -12, 0, 60),
	Size = UDim2.fromOffset(70, 32),
	BackgroundColor3 = Color3.fromRGB(170, 60, 60),
	Text = "DEV",
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, open)

local panel = new("ScrollingFrame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 98),
	Size = UDim2.fromOffset(340, 460),
	BackgroundColor3 = Color3.fromRGB(30, 16, 20),
	BackgroundTransparency = 0.05,
	Visible = false,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, panel)
new("UIGridLayout", { CellSize = UDim2.fromOffset(156, 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8) }, panel)

local status = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 562),
	Size = UDim2.fromOffset(340, 96),
	BackgroundColor3 = Color3.fromRGB(20, 10, 14),
	TextColor3 = Color3.fromRGB(255, 220, 220),
	Font = Enum.Font.Code,
	TextSize = 14,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	Text = "Test session: using any tool turns saving off.",
	Visible = false,
}, gui)
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4) }, status)

local order = 0
local function action(text: string, name: string, arg: any)
	order += 1
	local b = new("TextButton", {
		Text = text,
		LayoutOrder = order,
		BackgroundColor3 = Color3.fromRGB(80, 40, 50),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	}, panel)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, b)
	b.Activated:Connect(function()
		devRemote:FireServer(name, arg)
	end)
end

action("Stats", "stats", nil)
action("+10k Shards", "shards", 10000)
action("+1M Shards", "shards", 1000000)
action("+1k Essence", "essence", 1000)
action("Unlock zones", "zones", nil)
action("Max tree", "node", "all")
action("Reset tree", "node", "reset")
action("Strength II only", "node", "Strength2")
action("Mastery 20 here", "mastery", 20)
action("Mastery 0 here", "mastery", 0)
action("Pity 199", "pity", 199)
action("Equipped pets Lv20", "pets_level", 20)
action("Equipped pets Lv50", "pets_level", 50)
action("Equipped -> Golden", "pets_variant", "golden")
action("Equipped -> Rainbow", "pets_variant", "rainbow")
for _, zoneId in Config.ZONE_ORDER do
	action("Go " .. zoneId, "teleport", zoneId)
end
for _, def in { "Rockmole", "GeodeGolem", "CavernWyrm", "EchoSovereign", "Pebblit" } do
	action("Pet " .. def, "pet", def)
end
for _, relicId in Config.RELIC_ORDER do
	action("Relic " .. Config.RELICS[relicId].name, "relic", relicId)
end
action("Reset profile", "reset", nil)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	status.Visible = panel.Visible
end)

devRemote.OnClientEvent:Connect(function(ok: boolean, info: any)
	if ok and type(info) == "table" then
		status.Text = string.format(
			"OK (saving off)\nStrength %s (tree %s)  Reveal %s  Pickup %s\nCooldown %s  Pity %s\nPets: %s",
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
