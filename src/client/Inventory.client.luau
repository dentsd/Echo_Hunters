--!strict
-- One Pets window: grid of pet cards, a details panel with every action, equip slots and loadouts on top,
-- a SHOP tab for the starter pets, and a recycle mode with explicit selection, a live reward preview
-- and a review step. All actions are requests; the server decides and sends a fresh inventory snapshot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local PetModels = require(Shared:WaitForChild("PetModels"))
local PetRules = require(Shared:WaitForChild("PetRules"))
local Rules = require(Shared:WaitForChild("EchoRules"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
local inventoryRemote = remotes:WaitForChild("Inventory") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local DARK = Color3.fromRGB(16, 18, 30)
local PANEL = Color3.fromRGB(28, 32, 52)
local CARD = Color3.fromRGB(36, 40, 64)
local OFF = Color3.fromRGB(70, 72, 92)
local GOOD = Color3.fromRGB(70, 190, 120)
local BLUE = Color3.fromRGB(60, 140, 220)
local RED = Color3.fromRGB(200, 70, 70)
local GOLD = Color3.fromRGB(255, 210, 90)
local WHITE = Color3.new(1, 1, 1)
local RARITY = {
	Common = Color3.fromRGB(200, 200, 210),
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(180, 100, 255),
	Legendary = Color3.fromRGB(255, 120, 210),
	Secret = Color3.fromRGB(255, 240, 150),
}

type InvItem = { id: string, def: string, variant: string, level: number, xp: number, locked: boolean, favorite: boolean, equipped: boolean, how: string? }
local inv: { slots: number, capacity: number, items: { InvItem }, loadouts: { number } } = { slots = 3, capacity = 150, items = {}, loadouts = {} }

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
local function text(t: string, props: { [string]: any }, parent: Instance): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = WHITE, TextScaled = true, Text = t }, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end
local function btn(t: string, color: Color3, props: { [string]: any }, parent: Instance): TextButton
	local b = new("TextButton", { Text = t, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE, BackgroundColor3 = color }, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 8)
	new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	return b
end

local gui = new("ScreenGui", { Name = "InventoryGui", ResetOnSpawn = false, Enabled = false, DisplayOrder = 5 }, playerGui)
local window = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.86), BackgroundColor3 = DARK }, gui)
corner(window, 16)
new("UISizeConstraint", { MaxSize = Vector2.new(1100, 740) }, window)
new("UIStroke", { Color = Color3.fromRGB(120, 230, 160), Thickness = 2, Transparency = 0.4 }, window)

-- Header: tabs, count, slots + buy, loadouts, close.
local petsTab = btn("MY PETS", BLUE, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(120, 34) }, window)
local bestBtn = btn("⭐ EQUIP BEST", Color3.fromRGB(190, 140, 40), { Position = UDim2.fromOffset(138, 10), Size = UDim2.fromOffset(140, 34) }, window)
local MODES = { { "overall", "Overall" }, { "strength", "Strength" }, { "reveal", "Reveal" }, { "pickup", "Pickup" }, { "efficiency", "Efficiency" } }
local modeIndex = 1
local modeBtn = btn("Mode: Overall", OFF, { Position = UDim2.fromOffset(284, 10), Size = UDim2.fromOffset(130, 34) }, window)
modeBtn.Activated:Connect(function()
	modeIndex = modeIndex % #MODES + 1
	modeBtn.Text = "Mode: " .. MODES[modeIndex][2]
end)
local countLabel = text("", { Position = UDim2.fromOffset(420, 14), Size = UDim2.fromOffset(170, 26), TextXAlignment = Enum.TextXAlignment.Left }, window)
local slotLabel = text("", { Position = UDim2.fromOffset(560, 14), Size = UDim2.fromOffset(150, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(160, 220, 255) }, window)
local slotBuy = btn("", OFF, { Position = UDim2.fromOffset(704, 10), Size = UDim2.fromOffset(150, 34) }, window)
local close = btn("X", OFF, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(34, 34) }, window)
local loadoutBar = new("Frame", { Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 34), BackgroundTransparency = 1 }, window)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, loadoutBar)
local recycleToggle = btn("♻ RECYCLE MODE", Color3.fromRGB(120, 90, 40), { Size = UDim2.fromOffset(170, 34), LayoutOrder = 99 }, loadoutBar)

-- Body: grid (left) + details (right). Recycle bar sits under the grid while recycling.
local grid = new("ScrollingFrame", {
	Position = UDim2.fromOffset(12, 92),
	Size = UDim2.new(1, -330, 1, -104),
	BackgroundColor3 = Color3.fromRGB(10, 12, 22),
	ScrollBarThickness = 8,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, window)
corner(grid, 12)
new("UIGridLayout", { CellSize = UDim2.fromOffset(118, 150), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingBottom = UDim.new(0, 70) }, grid)

local recycleBar = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.new(1, -330, 0, 62),
	BackgroundColor3 = Color3.fromRGB(60, 40, 20),
	Visible = false,
	ZIndex = 5,
}, window)
corner(recycleBar, 12)
local recycleSummary = text("", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -440, 0, 50), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, RichText = true, TextWrapped = true }, recycleBar)
local selectDupes = btn("Select duplicates", OFF, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -278, 0.5, 0), Size = UDim2.fromOffset(150, 40), ZIndex = 6 }, recycleBar)
local clearSel = btn("Clear", OFF, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -194, 0.5, 0), Size = UDim2.fromOffset(78, 40), ZIndex = 6 }, recycleBar)
local review = btn("REVIEW", RED, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(176, 40), ZIndex = 6 }, recycleBar)

local details = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 92), Size = UDim2.new(0, 306, 1, -104), BackgroundColor3 = PANEL }, window)
corner(details, 12)
local dPic = new("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 150), BackgroundColor3 = CARD }, details)
corner(dPic, 10)
local dName = text("", { Position = UDim2.fromOffset(12, 166), Size = UDim2.new(1, -24, 0, 28), TextXAlignment = Enum.TextXAlignment.Left }, details)
local dRarity = text("", { Position = UDim2.fromOffset(12, 194), Size = UDim2.new(1, -24, 0, 18), TextXAlignment = Enum.TextXAlignment.Left }, details)
local xpBack = new("Frame", { Position = UDim2.fromOffset(12, 218), Size = UDim2.new(1, -24, 0, 14), BackgroundColor3 = Color3.fromRGB(14, 16, 26) }, details)
corner(xpBack, 7)
local xpFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 220, 255) }, xpBack)
corner(xpFill, 7)
local dLevel = text("", { Position = UDim2.fromOffset(12, 234), Size = UDim2.new(1, -24, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham }, details)
local dAbility = text("", { Position = UDim2.fromOffset(12, 254), Size = UDim2.new(1, -24, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextScaled = false, TextSize = 15, TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(190, 230, 255) }, details)
local actions = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 138), BackgroundTransparency = 1 }, details)
new("UIGridLayout", { CellSize = UDim2.new(0.5, -4, 0, 40), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, actions)
local equipBtn = btn("EQUIP", GOOD, { LayoutOrder = 1 }, actions)
local favBtn = btn("★ FAVORITE", OFF, { LayoutOrder = 2 }, actions)
local lockBtn = btn("🔒 LOCK", OFF, { LayoutOrder = 3 }, actions)
local craftBtn = btn("CRAFT", OFF, { LayoutOrder = 4 }, actions)
local recycleOne = btn("♻ RECYCLE", Color3.fromRGB(120, 90, 40), { LayoutOrder = 5 }, actions)
local empty = text("🥚  No pets yet!\nHatch eggs at the egg stations (one is in Echo Haven), or finish the tutorial for your first companion.", { Position = UDim2.fromOffset(20, 20), Size = UDim2.new(1, -40, 0, 60), TextWrapped = true, Visible = false }, grid)

-- Confirm dialog (recycling and crafting): lists exactly what will be consumed and what you get.
local dialog = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 360), BackgroundColor3 = Color3.fromRGB(26, 18, 18), Visible = false, ZIndex = 20 }, window)
corner(dialog, 14)
new("UIStroke", { Color = RED, Thickness = 3 }, dialog)
local dlgTitle = text("", { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 30), ZIndex = 21 }, dialog)
local dlgList = new("ScrollingFrame", { Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 190), BackgroundColor3 = Color3.fromRGB(14, 10, 10), ZIndex = 21, ScrollBarThickness = 6, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, dialog)
new("UIListLayout", { Padding = UDim.new(0, 2) }, dlgList)
local dlgInfo = text("", { Position = UDim2.fromOffset(16, 246), Size = UDim2.new(1, -32, 0, 52), ZIndex = 21, RichText = true, TextWrapped = true }, dialog)
local dlgCancel = btn("CANCEL", OFF, { Position = UDim2.fromOffset(16, 306), Size = UDim2.fromOffset(150, 42), ZIndex = 21 }, dialog)
local dlgConfirm = btn("CONFIRM", RED, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 306), Size = UDim2.fromOffset(230, 42), ZIndex = 21 }, dialog)
local dlgAction: (() -> ())? = nil

local function openDialog(title: string, items: { InvItem }, info: string, confirm: string, action: () -> ())
	dlgTitle.Text = title
	for _, c in dlgList:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	for _, it in items do
		local pet = Config.PETS[it.def]
		text(string.format("  %s  Lv %d%s", pet.name, it.level, if it.variant ~= "normal" then "  (" .. it.variant .. ")" else ""), {
			Size = UDim2.new(1, -10, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = RARITY[pet.rarity] or WHITE,
			ZIndex = 22,
		}, dlgList)
	end
	dlgInfo.Text = info
	dlgConfirm.Text = confirm
	dlgAction = action
	dialog.Visible = true
end
dlgCancel.Activated:Connect(function()
	dialog.Visible = false
end)
dlgConfirm.Activated:Connect(function()
	dialog.Visible = false
	if dlgAction then
		dlgAction()
	end
end)

local tab = "pets" -- one tab today; kept so more categories can be added without new windows
local selectedId: string? = nil
local recycling = false
local picked: { [string]: boolean } = {}

local function byId(id: string?): InvItem?
	for _, it in inv.items do
		if it.id == id then
			return it
		end
	end
	return nil
end
local function protected(it: InvItem): boolean
	return it.locked or it.favorite or it.equipped
end
-- Mirrors PetRules.EssenceFor for the preview; the server's result is what counts.
local function essenceOf(it: InvItem): number
	return PetRules.EssenceFor({ id = it.id, def = it.def, variant = it.variant, level = it.level, xp = it.xp, locked = false, favorite = false, t = 0, how = it.how or "" } :: Rules.Item)
end

local function sorted(): { InvItem }
	local list = table.clone(inv.items)
	table.sort(list, function(a, b)
		if a.equipped ~= b.equipped then
			return a.equipped
		end
		local ra, rb = Config.RARITY_RANK[Config.PETS[a.def].rarity] or 0, Config.RARITY_RANK[Config.PETS[b.def].rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		if a.level ~= b.level then
			return a.level > b.level
		end
		return a.id < b.id
	end)
	return list
end

local render: () -> ()

type CardView = { button: TextButton, stroke: UIStroke }
local cardViews: { [string]: CardView } = {}
local refreshRecycleBar: () -> ()
local showDetails: () -> ()
local function paintPick(id: string)
	local v = cardViews[id]
	if v then
		local check = v.button:FindFirstChild("Check") :: Frame?
		if check then
			check.Visible = picked[id] == true
		end
		v.button.BackgroundColor3 = if picked[id] then Color3.fromRGB(70, 36, 36) else CARD
	end
end

local function card(it: InvItem, order: number)
	local pet = Config.PETS[it.def]
	local color = RARITY[pet.rarity] or WHITE
	local b = new("TextButton", { LayoutOrder = order, BackgroundColor3 = CARD, Text = "", AutoButtonColor = true }, grid)
	corner(b, 12)
	local stroke = new("UIStroke", { Color = color, Thickness = if it.id == selectedId then 4 else 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local _ = stroke
	local pic = new("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 92), BackgroundTransparency = 1 }, b)
	PetModels.Portrait(it.def, it.variant, pic)
	text(pet.name, { Position = UDim2.fromOffset(4, 98), Size = UDim2.new(1, -8, 0, 18) }, b)
	text(string.format("Lv %d%s", it.level, if it.variant == "golden" then " ✨Gold" elseif it.variant == "rainbow" then " 🌈" else ""), { Position = UDim2.fromOffset(4, 118), Size = UDim2.new(1, -8, 0, 15), TextColor3 = color, Font = Enum.Font.Gotham }, b)
	local badges = (if it.equipped then "✅" else "") .. (if it.locked then "🔒" else "") .. (if it.favorite then "⭐" else "")
	text(badges, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(70, 20), TextXAlignment = Enum.TextXAlignment.Left }, b)
	if recycling then
		if protected(it) then
			local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35 }, b)
			corner(shade, 12)
			text(if it.equipped then "Equipped" elseif it.locked then "Locked" else "Favorite", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, -10, 0, 22), TextColor3 = GOLD }, shade)
			text("protected", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.new(1, -10, 0, 16), Font = Enum.Font.Gotham }, shade)
		else
			local check = new("Frame", { Name = "Check", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = RED, Visible = picked[it.id] == true }, b)
			corner(check, 15)
			text("✓", { Size = UDim2.fromScale(1, 1) }, check)
			b.BackgroundColor3 = if picked[it.id] then Color3.fromRGB(70, 36, 36) else CARD
		end
	end
	cardViews[it.id] = { button = b, stroke = stroke }
	b.Activated:Connect(function()
		if recycling then
			if protected(it) then
				return
			end
			if not picked[it.id] then
				local n = 0
				for _ in picked do
					n += 1
				end
				if n >= Config.RECYCLE_MAX then
					recycleSummary.Text = string.format("Limit: %d pets per recycle (keeps each request safe and quick). Recycle these first.", Config.RECYCLE_MAX)
					return
				end
			end
			picked[it.id] = if picked[it.id] then nil else true
			paintPick(it.id) -- update this card only: no rebuild, no reordering, scroll stays put
			refreshRecycleBar()
		else
			local old = selectedId
			selectedId = it.id
			for _, id in { old, it.id } do
				local v = if id then cardViews[id] else nil
				if v then
					v.stroke.Thickness = if id == selectedId then 4 else 2
				end
			end
			showDetails()
		end
	end)
end

showDetails = function()
	for _, c in dPic:GetChildren() do
		c:Destroy()
	end
	local it = byId(selectedId)
	actions.Visible = it ~= nil and not recycling
	if it == nil then
		dName.Text, dRarity.Text, dLevel.Text, dAbility.Text = if recycling then "Recycle mode" else "Select a pet", "", "", ""
		dAbility.Text = if recycling
			then "Tap pets to select them. Locked, favorite and equipped pets are protected and can't be picked. Review shows exactly what is consumed."
			else ""
		xpFill.Size = UDim2.fromScale(0, 1)
		return
	end
	local pet = Config.PETS[it.def]
	PetModels.Portrait(it.def, it.variant, dPic)
	dName.Text = pet.name .. (if it.variant ~= "normal" then "  (" .. it.variant .. ")" else "")
	dRarity.Text, dRarity.TextColor3 = string.upper(pet.rarity), RARITY[pet.rarity] or WHITE
	local need = PetRules.XpToNext(it.level)
	xpFill.Size = UDim2.fromScale(if it.level >= Config.PET_MAX_LEVEL then 1 else math.clamp(it.xp / need, 0, 1), 1)
	dLevel.Text = if it.level >= Config.PET_MAX_LEVEL then "Lv 50 (max)" else string.format("Lv %d   %d / %d XP (earned by collecting)", it.level, it.xp, need)
	local factor = Rules.PetFactor({ id = it.id, def = it.def, variant = it.variant, level = it.level, xp = it.xp, locked = false, favorite = false, t = 0, how = "" } :: Rules.Item)
	dAbility.Text = pet.blurb .. string.format("  (power x%.2f from level and variant; evolves at Lv 20 and 50)", factor)
	equipBtn.Text = if it.equipped then "UNEQUIP" else "EQUIP"
	local equippedCount = 0
	for _, x in inv.items do
		equippedCount += if x.equipped then 1 else 0
	end
	local canEquip = it.equipped or equippedCount < inv.slots
	equipBtn.BackgroundColor3 = if it.equipped then BLUE elseif canEquip then GOOD else OFF
	if not canEquip then
		equipBtn.Text = "SLOTS FULL"
	end
	favBtn.Text, favBtn.BackgroundColor3 = if it.favorite then "★ UNFAVORITE" else "★ FAVORITE", if it.favorite then GOLD else OFF
	lockBtn.Text, lockBtn.BackgroundColor3 = if it.locked then "🔓 UNLOCK" else "🔒 LOCK", if it.locked then GOLD else OFF
	-- craft: this pet plus the lowest-level unprotected copies of the same pet and variant
	local kind, recipe = nil, nil
	for k, c in Config.CRAFTS do
		if c.from == it.variant then
			kind, recipe = k, c
		end
	end
	local copies = {}
	if recipe then
		for _, x in sorted() do
			if x.def == it.def and x.variant == it.variant and not protected(x) and x.id ~= it.id then
				table.insert(copies, x)
			end
		end
		table.sort(copies, function(a, b)
			return a.level < b.level
		end)
	end
	local haveAll = recipe ~= nil and not protected(it) and #copies >= recipe.count - 1
	-- transformations happen at the Golden / Rainbow Machine in Echo Haven; this only shows progress
	craftBtn.Text = if recipe then string.format("%s %d/%d → machine", string.upper(kind :: string), math.min(#copies + 1, recipe.count), recipe.count) else "MAX VARIANT"
	craftBtn.BackgroundColor3 = if haveAll then Color3.fromRGB(120, 100, 50) else OFF
	craftBtn:SetAttribute("Ready", false)
	recycleOne.BackgroundColor3 = if protected(it) then OFF else Color3.fromRGB(120, 90, 40)
end

refreshRecycleBar = function()
	local n, total = 0, 0
	for id in picked do
		local it = byId(id)
		if it == nil or protected(it) then
			picked[id] = nil
		else
			n += 1
			total += essenceOf(it)
		end
	end
	recycleSummary.Text = string.format("Selected: <b>%d/%d</b>   Reward: <b>+%d Essence</b>\n<font color=\"#ffb0a0\">Selected pets are permanently consumed.</font>", n, Config.RECYCLE_MAX, total)
	review.BackgroundColor3, review.Active = if n > 0 then RED else OFF, n > 0
end

render = function()
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") and c ~= empty then
			c:Destroy()
		end
	end
	table.clear(cardViews)
	-- the recycle bar sits under the grid instead of covering the bottom row of cards
	grid.Size = if recycling and tab == "pets" then UDim2.new(1, -330, 1, -174) else UDim2.new(1, -330, 1, -104)
	local equippedCount = 0
	for _, x in inv.items do
		equippedCount += if x.equipped then 1 else 0
	end
	countLabel.Text = string.format("Pets %d/%d", #inv.items, inv.capacity)
	slotLabel.Text = string.format("Equipped %d/%d", equippedCount, inv.slots)
	local slotCost = player:GetAttribute("SlotCost") or -1
	slotBuy.Text = if slotCost < 0 then "Slots maxed" else "+1 slot ◆" .. slotCost
	slotBuy.BackgroundColor3 = if slotCost >= 0 and (player:GetAttribute("Shards") or 0) >= slotCost then GOOD else OFF
	petsTab.BackgroundColor3 = BLUE
	recycleToggle.Text = if recycling then "✖ EXIT RECYCLE" else "♻ RECYCLE MODE"
	recycleBar.Visible = recycling and tab == "pets"
	loadoutBar.Visible = tab == "pets"
	details.Visible = true
	empty.Visible = #inv.items == 0
	if selectedId and byId(selectedId) == nil then
		selectedId = nil
	end
	for i, it in sorted() do
		card(it, i)
	end
	showDetails()
	refreshRecycleBar()
end

-- Loadout buttons (USE / SAVE for each).
for i = 1, Config.LOADOUTS do
	local holder = new("Frame", { Size = UDim2.fromOffset(176, 34), BackgroundTransparency = 1, LayoutOrder = i }, loadoutBar)
	local use = btn("Loadout " .. i, OFF, { Size = UDim2.fromOffset(110, 34) }, holder)
	local save = btn("SAVE", BLUE, { Position = UDim2.fromOffset(114, 0), Size = UDim2.fromOffset(60, 34) }, holder)
	use.Activated:Connect(function()
		shopRemote:FireServer("use_loadout", i)
	end)
	save.Activated:Connect(function()
		shopRemote:FireServer("save_loadout", i)
	end)
	holder:SetAttribute("Index", i)
end
local function refreshLoadouts()
	for _, h in loadoutBar:GetChildren() do
		local i = h:GetAttribute("Index")
		if type(i) == "number" then
			local use = h:FindFirstChildOfClass("TextButton") :: TextButton
			local size = inv.loadouts[i] or 0
			use.Text = string.format("Loadout %d (%d)", i, size)
			use.BackgroundColor3 = if size > 0 then GOOD else OFF
		end
	end
end

equipBtn.Activated:Connect(function()
	local it = byId(selectedId)
	if it then
		shopRemote:FireServer(if it.equipped then "unequip" else "equip", it.id)
	end
end)
favBtn.Activated:Connect(function()
	local it = byId(selectedId)
	if it then
		shopRemote:FireServer("favorite", it.id, not it.favorite)
	end
end)
lockBtn.Activated:Connect(function()
	local it = byId(selectedId)
	if it then
		shopRemote:FireServer("lock", it.id, not it.locked)
	end
end)
craftBtn.Activated:Connect(function()
	dAbility.Text = "Golden and Rainbow transformations happen at the Golden and Rainbow Machines in Echo Haven."
end)
recycleOne.Activated:Connect(function()
	local it = byId(selectedId)
	if it and not protected(it) then
		recycling = true
		table.clear(picked)
		picked[it.id] = true
		render()
	end
end)
recycleToggle.Activated:Connect(function()
	recycling = not recycling
	table.clear(picked)
	render()
end)
clearSel.Activated:Connect(function()
	table.clear(picked)
	render()
end)
-- Duplicates: for each pet type and variant, keep the best copy; pick every other unprotected one.
selectDupes.Activated:Connect(function()
	local groups: { [string]: { InvItem } } = {}
	for _, it in inv.items do
		local key = it.def .. "|" .. it.variant
		groups[key] = groups[key] or {}
		table.insert(groups[key], it)
	end
	for _, g in groups do
		table.sort(g, function(a, b)
			return if a.level ~= b.level then a.level > b.level else a.id < b.id
		end)
		for i = 2, #g do
			local n = 0
			for _ in picked do
				n += 1
			end
			if not protected(g[i]) and n < Config.RECYCLE_MAX then
				picked[g[i].id] = true
			end
		end
	end
	render()
end)
review.Activated:Connect(function()
	local list, ids, total = {}, {}, 0
	for id in picked do
		local it = byId(id)
		if it and not protected(it) then
			table.insert(list, it)
			table.insert(ids, id)
			total += essenceOf(it)
		end
	end
	if #ids == 0 then
		return
	end
	if #ids > Config.RECYCLE_MAX then
		openDialog("Too many at once", {}, string.format("Recycle at most %d pets per request.", Config.RECYCLE_MAX), "OK", function() end)
		return
	end
	local rare = false
	for _, it in list do
		rare = rare or (Config.RARITY_RANK[Config.PETS[it.def].rarity] or 0) >= 4
	end
	openDialog(
		string.format("Recycle %d pets?", #ids),
		list,
		string.format("You get <b>+%d Essence</b>. %s<font color=\"#ff8080\">This can't be undone.</font>", total, if rare then "<font color=\"#ffd27a\">Includes Epic or rarer pets! </font>" else ""),
		"RECYCLE " .. #ids,
		function()
			shopRemote:FireServer("recycle", ids)
			table.clear(picked)
		end
	)
end)
slotBuy.Activated:Connect(function()
	shopRemote:FireServer("slot")
end)
petsTab.Activated:Connect(function()
	render()
end)
-- Equip Best (overall): the server fills your slots with the combination that raises reveal radius,
-- strength and pulse rate the most, using the real stat rules (caps included). Loadouts are untouched.
bestBtn.Activated:Connect(function()
	shopRemote:FireServer("equip_best", MODES[modeIndex][1])
end)

inventoryRemote.OnClientEvent:Connect(function(snapshot)
	inv = snapshot
	refreshLoadouts()
	if gui.Enabled then
		render()
	end
end)
inventoryRemote:FireServer()
-- Shards change constantly with Auto Pickup: only the header reacts, the card grid (3D portraits) is not
-- rebuilt. Rebuilding it on every change was the main cause of the lag seen in the playtest.
player.AttributeChanged:Connect(function(name)
	if gui.Enabled and (name == "Shards" or name == "SlotCost") then
		local slotCost = player:GetAttribute("SlotCost") or -1
		slotBuy.Text = if slotCost < 0 then "Slots maxed" else "+1 slot ◆" .. slotCost
		slotBuy.BackgroundColor3 = if slotCost >= 0 and (player:GetAttribute("Shards") or 0) >= slotCost then GOOD else OFF
	end
end)
-- Live XP for equipped pets (sent after each pickup batch): update data and the details panel only.
remotes:WaitForChild("PetXp").OnClientEvent:Connect(function(xp: { [string]: { level: number, xp: number } })
	local levelled = false
	for _, it in inv.items do
		local u = xp[it.id]
		if u then
			levelled = levelled or u.level ~= it.level
			it.level, it.xp = u.level, u.xp
		end
	end
	if gui.Enabled then
		if levelled and not recycling then
			render()
		else
			showDetails()
		end
	end
end)

close.Activated:Connect(function()
	playerGui:SetAttribute("OpenWindow", "")
end)
playerGui:GetAttributeChangedSignal("OpenWindow"):Connect(function()
	gui.Enabled = playerGui:GetAttribute("OpenWindow") == "pets"
	if gui.Enabled then
		dialog.Visible = false
		refreshLoadouts()
		render()
	end
end)
