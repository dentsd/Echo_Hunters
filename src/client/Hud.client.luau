--!strict
-- Echo Hunters M4 HUD: shard counter, Upgrades and Companions panels.
-- Reads the attributes the server mirrors onto the player; every purchase is decided by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))
local shopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop") :: RemoteEvent

local DARK = Color3.fromRGB(22, 24, 38)
local PANEL = Color3.fromRGB(34, 38, 60)
local ACCENT = Color3.fromRGB(60, 140, 220)
local GOOD = Color3.fromRGB(70, 190, 120)
local OFF = Color3.fromRGB(80, 82, 100)
local GOLD = Color3.fromRGB(255, 220, 110)
local RARITY = {
	Common = Color3.fromRGB(200, 200, 200),
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(180, 100, 255),
	Legendary = Color3.fromRGB(255, 120, 210),
}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

local function round(inst: Instance, px: number)
	new("UICorner", { CornerRadius = UDim.new(0, px) }, inst)
end

local function label(text: string, props: { [string]: any }, parent: Instance): TextLabel
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		Text = text,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local gui = new("ScreenGui", { Name = "Hud", ResetOnSpawn = false, IgnoreGuiInset = false }, player:WaitForChild("PlayerGui"))

-- Shard counter, top center.
local counter = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(180, 44),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.2,
}, gui)
round(counter, 22)
local shardText = label("0", { Size = UDim2.new(1, -20, 0.8, 0), Position = UDim2.new(0, 10, 0.1, 0), TextColor3 = GOLD }, counter)
local stroke = new("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.5 }, counter)

-- Two tab buttons, bottom left (clear of the PULSE button on the right and the thumbstick on phones).
local tabs = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(130, 108),
	BackgroundTransparency = 1,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 8) }, tabs)

local function tabButton(text: string): TextButton
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = ACCENT,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = text,
		AutoButtonColor = true,
	}, tabs)
	round(b, 12)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, b)
	return b
end
local upgradesTab = tabButton("UPGRADES")
local companionsTab = tabButton("COMPANIONS")

-- Panel, centered; scales down on small screens.
local panel = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.6, 0.66),
	BackgroundColor3 = PANEL,
	Visible = false,
}, gui)
round(panel, 16)
new("UISizeConstraint", { MaxSize = Vector2.new(460, 420) }, panel)
local title = label("", { Size = UDim2.new(1, -70, 0, 36), Position = UDim2.fromOffset(16, 10), TextXAlignment = Enum.TextXAlignment.Left }, panel)
local close = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(36, 36),
	BackgroundColor3 = OFF,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
}, panel)
round(close, 18)
local list = new("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 56),
	Size = UDim2.new(1, -24, 1, -68),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, panel)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

-- One row: name + detail on the left, action button on the right. Returns refs to refresh.
type Row = { name: TextLabel, detail: TextLabel, button: TextButton }
local function row(order: number): Row
	local f = new("Frame", { Size = UDim2.new(1, -8, 0, 64), BackgroundColor3 = DARK, LayoutOrder = order }, list)
	round(f, 10)
	local name = label("", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -140, 0, 28), TextXAlignment = Enum.TextXAlignment.Left }, f)
	local detail = label("", {
		Position = UDim2.fromOffset(12, 34),
		Size = UDim2.new(1, -140, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		TextColor3 = Color3.fromRGB(190, 195, 220),
	}, f)
	local button = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(116, 44),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	}, f)
	round(button, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, button)
	return { name = name, detail = detail, button = button }
end

local function attr(name: string): any
	return player:GetAttribute(name)
end

local current: string? = nil
local refreshers: { () -> () } = {}

local function show(which: string?)
	current = if which == current then nil else which
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	table.clear(refreshers)
	panel.Visible = current ~= nil
	if current == "upgrades" then
		title.Text = "Upgrades"
		for i, id in Config.UPGRADE_ORDER do
			local u = Config.UPGRADES[id]
			local r = row(i)
			r.button.Activated:Connect(function()
				shopRemote:FireServer("upgrade", id)
			end)
			table.insert(refreshers, function()
				local lvl, cost = attr("Lvl_" .. id) or 0, attr("Cost_" .. id) or -1
				r.name.Text = string.format("%s  Lv %d/%d", u.name, lvl, u.maxLevel)
				r.detail.Text = if id == "Range"
					then string.format("Pulse radius %d", math.floor(attr("Radius") or 0))
					else string.format("Strength %d (cracks harder relics)", attr("Strength") or 0)
				if cost < 0 then
					r.button.Text, r.button.BackgroundColor3, r.button.Active = "MAX", OFF, false
				else
					local can = (attr("Shards") or 0) >= cost
					r.button.Text, r.button.BackgroundColor3, r.button.Active = "◆ " .. cost, if can then GOOD else OFF, can
				end
			end)
		end
	elseif current == "companions" then
		title.Text = "Companions (one at a time)"
		for i, id in Config.COMPANION_ORDER do
			local c = Config.COMPANIONS[id]
			local r = row(i)
			r.name.TextColor3 = RARITY[c.rarity] or Color3.new(1, 1, 1)
			r.button.Activated:Connect(function()
				if not attr("Owned_" .. id) then
					shopRemote:FireServer("buy", id)
				elseif attr("Equipped") == id then
					shopRemote:FireServer("equip", nil)
				else
					shopRemote:FireServer("equip", id)
				end
			end)
			table.insert(refreshers, function()
				r.name.Text = c.name
				local found = (attr("Found_" .. c.requires) or 0) > 0
				if attr("Owned_" .. id) then
					r.detail.Text = c.blurb
					local on = attr("Equipped") == id
					r.button.Text, r.button.BackgroundColor3, r.button.Active = if on then "EQUIPPED" else "EQUIP", if on then ACCENT else GOOD, true
				elseif not found then
					r.detail.Text = "Find a " .. Config.RELICS[c.requires].name .. " to unlock"
					r.button.Text, r.button.BackgroundColor3, r.button.Active = "LOCKED", OFF, false
				else
					r.detail.Text = c.blurb
					local can = (attr("Shards") or 0) >= c.cost
					r.button.Text, r.button.BackgroundColor3, r.button.Active = "◆ " .. c.cost, if can then GOOD else OFF, can
				end
			end)
		end
	end
	for _, f in refreshers do
		f()
	end
end

upgradesTab.Activated:Connect(function()
	show("upgrades")
end)
companionsTab.Activated:Connect(function()
	show("companions")
end)
close.Activated:Connect(function()
	show(nil)
end)

local lastShards = 0
local function onChanged()
	local shards = attr("Shards") or 0
	shardText.Text = "◆ " .. shards
	if shards > lastShards then -- little pop when shards come in
		stroke.Transparency = 0
		counter.Size = UDim2.fromOffset(196, 48)
		TweenService:Create(counter, TweenInfo.new(0.25), { Size = UDim2.fromOffset(180, 44) }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 0.5 }):Play()
	end
	lastShards = shards
	for _, f in refreshers do
		f()
	end
end
player.AttributeChanged:Connect(onChanged)
onChanged()

shopRemote.OnClientEvent:Connect(function(ok: boolean, reason: string?)
	if not ok then
		warn("Shop refused: " .. tostring(reason)) -- shortcut: buttons are pre-checked, so refusals are rare; show a toast in polish pass.
	end
end)
