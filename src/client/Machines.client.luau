--!strict
-- Hub station panels, opened by each station's prompt and closed when you walk away.
--   Golden / Rainbow Machine: transform 5 identical pets into one Golden / Rainbow pet (server checks you stand there).
--   Crafting Station: craft and upgrade scanner modules.
--   Scanner Workshop: your scanner, the next one, module compatibility, and the upgrade tree.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local PetModels = require(Shared:WaitForChild("PetModels"))
local PetRules = require(Shared:WaitForChild("PetRules"))
local Tree = require(Shared:WaitForChild("TreeConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
local inventoryRemote = remotes:WaitForChild("Inventory") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local WHITE, OFF, GOOD = Color3.new(1, 1, 1), Color3.fromRGB(70, 72, 92), Color3.fromRGB(70, 190, 120)
local ACCENT = { Golden = Color3.fromRGB(255, 200, 70), Rainbow = Color3.fromRGB(200, 160, 255), Crafting = Color3.fromRGB(190, 140, 255), Workshop = Color3.fromRGB(120, 210, 255) }

type InvItem = { id: string, def: string, variant: string, level: number, locked: boolean, favorite: boolean, equipped: boolean }
local items: { InvItem } = {}
inventoryRemote.OnClientEvent:Connect(function(snapshot)
	items = snapshot.items
end)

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
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE, Text = text }, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end
local function btn(text: string, color: Color3, props: { [string]: any }, parent: Instance): TextButton
	local b = new("TextButton", { Text = text, BackgroundColor3 = color, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE }, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 8)
	new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	return b
end

local gui = new("ScreenGui", { Name = "StationGui", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false }, playerGui)
local panel = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(520, 330), BackgroundColor3 = Color3.fromRGB(18, 20, 34) }, gui)
corner(panel, 14)
local pstroke = new("UIStroke", { Thickness = 2 }, panel)
new("UISizeConstraint", { MaxSize = Vector2.new(520, 330) }, panel)
local title = label("", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -70, 0, 30), TextXAlignment = Enum.TextXAlignment.Left }, panel)
local subtitle = label("", { Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 205, 230) }, panel)
local close = btn("X", OFF, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(32, 32) }, panel)
local list = new("ScrollingFrame", { Position = UDim2.fromOffset(10, 62), Size = UDim2.new(1, -20, 1, -72), BackgroundTransparency = 1, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, panel)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
local confirm = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(440, 220), BackgroundColor3 = Color3.fromRGB(30, 22, 18), Visible = false, ZIndex = 10 }, panel)
corner(confirm, 12)
local cText = label("", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -24, 0, 150), TextScaled = false, TextSize = 16, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, RichText = true, ZIndex = 11 }, confirm)
local cNo = btn("CANCEL", OFF, { Position = UDim2.fromOffset(12, 170), Size = UDim2.fromOffset(150, 40), ZIndex = 11 }, confirm)
local cYes = btn("CONFIRM", GOOD, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 170), Size = UDim2.fromOffset(200, 40), ZIndex = 11 }, confirm)
local pending: (() -> ())? = nil
cNo.Activated:Connect(function()
	confirm.Visible = false
end)
cYes.Activated:Connect(function()
	confirm.Visible = false
	if pending then
		pending()
	end
end)

local current: string? = nil
local render: () -> ()

local function row(order: number, name: string, detail: string, color: Color3?): Frame
	local f = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, -8, 0, 60), BackgroundColor3 = Color3.fromRGB(30, 34, 54) }, list)
	corner(f, 10)
	label(name, { Position = UDim2.fromOffset(66, 6), Size = UDim2.new(1, -240, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or WHITE }, f)
	label(detail, { Position = UDim2.fromOffset(66, 32), Size = UDim2.new(1, -240, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(190, 195, 220) }, f)
	return f
end

local function protected(it: InvItem): boolean
	return it.locked or it.favorite or it.equipped
end

local function machine(kind: string)
	local recipe = Config.CRAFTS[kind]
	local groups: { [string]: { InvItem } } = {}
	for _, it in items do
		if it.variant == recipe.from and not protected(it) then
			groups[it.def] = groups[it.def] or {}
			table.insert(groups[it.def], it)
		end
	end
	local defs = {}
	for def, g in groups do
		table.sort(g, function(a, b)
			return if a.level ~= b.level then a.level < b.level else a.id < b.id
		end)
		table.insert(defs, def)
	end
	table.sort(defs)
	local n = 0
	for _, def in defs do
		local g = groups[def]
		local pet = Config.PETS[def]
		n += 1
		local cost = PetRules.CraftCost(kind, def) or 0
		local ready = #g >= recipe.count
		local f = row(n, string.format("%s x%d  →  %s %s", pet.name, #g, string.upper(kind), pet.name), string.format("Needs %d unprotected %s copies · ✨ %d Essence", recipe.count, recipe.from, cost))
		local pic = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1 }, f)
		PetModels.Portrait(def, kind, pic)
		local can = ready and (player:GetAttribute("Essence") or 0) >= cost
		local b = btn(if ready then "TRANSFORM" else string.format("%d/%d", #g, recipe.count), if can then GOOD else OFF, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(150, 40) }, f)
		b.Activated:Connect(function()
			if not can then
				return
			end
			local use, ids = {}, {}
			for i = 1, recipe.count do
				table.insert(use, string.format("%s Lv %d", pet.name, g[i].level))
				table.insert(ids, g[i].id)
			end
			cText.Text = string.format("Transform these %d pets into <b>one %s %s</b>?\n%s\nCost: <b>✨ %d</b>. The new pet keeps the best level. Lock a pet to keep it out.", recipe.count, kind, pet.name, table.concat(use, ", "), cost)
			cYes.Text = "TRANSFORM"
			pending = function()
				shopRemote:FireServer("craft", kind, ids)
			end
			confirm.Visible = true
		end)
	end
	if n == 0 then
		label(string.format("No pets to transform yet. You need %d identical unprotected %s pets (locked, favourite and equipped pets are kept out).", recipe.count, recipe.from), { Size = UDim2.new(1, -8, 0, 60), TextScaled = false, TextSize = 16, TextWrapped = true, LayoutOrder = 1, Font = Enum.Font.Gotham }, list)
	end
end

local function crafting()
	for i, id in Config.MODULE_ORDER do
		local mod = Config.MODULES[id]
		local lvl = player:GetAttribute("Mod_" .. id) or 0
		local f = row(i, string.format("%s  Lv %d/%d", mod.name, lvl, Config.MODULE_MAX_LEVEL), mod.blurb)
		label("🔧", { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(40, 36) }, f)
		local cost = player:GetAttribute("ModCost_" .. id) or ""
		local e, sh = string.match(cost, "^(%d+),(%d+)$")
		local can = e ~= nil and (player:GetAttribute("Essence") or 0) >= tonumber(e) :: number and (player:GetAttribute("Shards") or 0) >= tonumber(sh) :: number
		local b = btn(if e == nil then "MAX" else string.format("%s ✨%s ◆%s", if lvl == 0 then "CRAFT" else "UPGRADE", e, sh), if can then GOOD else OFF, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(170, 40) }, f)
		b.Activated:Connect(function()
			if can then
				shopRemote:FireServer("module", id)
			end
		end)
	end
end

local function workshop()
	local tier = player:GetAttribute("Scanner") or "Starter"
	for i, id in Config.SCANNER_ORDER do
		local sc = Config.SCANNERS[id]
		local mods = {}
		for _, m in Config.MODULE_ORDER do
			if sc.modules[m] then
				table.insert(mods, Config.MODULES[m].name)
			end
		end
		local req = if sc.requires then "Unlocked by " .. Tree.NODES[sc.requires].name else "Your first scanner"
		local f = row(i, sc.name .. (if id == tier then "  (equipped)" else ""), string.format("%s · modules: %s", req, table.concat(mods, ", ")), Color3.fromRGB(sc.color[1], sc.color[2], sc.color[3]))
		label("📡", { Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(40, 36) }, f)
		if id == tier then
			local m = player:GetAttribute("Module")
			for j, modId in Config.MODULE_ORDER do
				if sc.modules[modId] and (player:GetAttribute("Mod_" .. modId) or 0) > 0 then
					local on = m == modId
					local b = btn(if on then Config.MODULES[modId].name .. " ON" else "Use " .. Config.MODULES[modId].name, if on then Color3.fromRGB(60, 140, 220) else OFF, { LayoutOrder = 10 + j, Size = UDim2.new(1, -8, 0, 36) }, list)
					b.Activated:Connect(function()
						shopRemote:FireServer("use_module", if on then nil else modId)
					end)
				end
			end
		end
	end
	local open = btn("OPEN UPGRADE TREE", Color3.fromRGB(50, 120, 210), { LayoutOrder = 50, Size = UDim2.new(1, -8, 0, 42) }, list)
	open.Activated:Connect(function()
		playerGui:SetAttribute("OpenWindow", "tree")
	end)
end

render = function()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if current == nil then
		return
	end
	local st = Config.STATIONS[current]
	title.Text = st.name
	pstroke.Color = ACCENT[current] or WHITE
	if current == "Golden" or current == "Rainbow" then
		local kind = if current == "Golden" then "golden" else "rainbow"
		subtitle.Text = if kind == "golden" then "5 identical normal pets → 1 Golden pet (power x1.5)" else "5 identical Golden pets → 1 Rainbow pet (power x2)"
		machine(kind)
	elseif current == "Crafting" then
		subtitle.Text = "Craft and upgrade scanner modules with Essence and Shards"
		crafting()
	else
		subtitle.Text = "Your handheld scanner grows with the Power branch of the upgrade tree"
		workshop()
	end
end

local function open(station: string?)
	current = station
	gui.Enabled = station ~= nil
	confirm.Visible = false
	render()
end
close.Activated:Connect(function()
	open(nil)
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local st = prompt:GetAttribute("Station")
	if type(st) == "string" and Config.STATIONS[st] then
		inventoryRemote:FireServer() -- fresh pet list for the machines
		open(st)
	end
end)
inventoryRemote.OnClientEvent:Connect(function()
	if gui.Enabled and (current == "Golden" or current == "Rainbow") and not confirm.Visible then
		render()
	end
end)
player.AttributeChanged:Connect(function(name)
	if gui.Enabled and (name == "Essence" or string.find(name, "^Mod") or name == "Scanner") and not confirm.Visible then
		render()
	end
end)
shopRemote.OnClientEvent:Connect(function(ok: boolean, reason: string?)
	if gui.Enabled and not ok and reason == "not_at_station" then
		subtitle.Text = "Stand next to the station to use it."
	end
end)

-- Close when you walk away.
local since = 0
RunService.Heartbeat:Connect(function(dt)
	since += dt
	if since < 0.3 or current == nil then
		return
	end
	since = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local st = Config.STATIONS[current]
	local o = Config.HUB.origin
	if root == nil or (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(o[1] + st.pos[1], 0, o[3] + st.pos[3])).Magnitude > st.reach + 6 then
		open(nil)
	end
end)
