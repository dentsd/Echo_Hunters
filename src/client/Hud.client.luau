--!strict
-- Echo Hunters HUD: shard counter, Upgrades, Pets and Eggs panels, hatch reveal.
-- Reads the attributes the server mirrors onto the player; every purchase is decided by the server.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
local inventoryRemote = remotes:WaitForChild("Inventory") :: RemoteEvent
local hatchRemote = remotes:WaitForChild("Hatch") :: RemoteEvent
local travelRemote = remotes:WaitForChild("Travel") :: RemoteEvent
local goalsRemote = remotes:WaitForChild("Goals") :: RemoteEvent

local DARK = Color3.fromRGB(22, 24, 38)
local PANEL = Color3.fromRGB(34, 38, 60)
local ACCENT = Color3.fromRGB(60, 140, 220)
local GOOD = Color3.fromRGB(70, 190, 120)
local OFF = Color3.fromRGB(80, 82, 100)
local GOLD = Color3.fromRGB(255, 220, 110)
local RARITY_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Secret = 6 }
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
	Size = UDim2.fromOffset(130, 282),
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
local petsTab = tabButton("PETS")
local eggsTab = tabButton("EGGS")
local indexTab = tabButton("INDEX")
local goalsTab = tabButton("GOALS")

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
type Row = { name: TextLabel, detail: TextLabel, button: TextButton, small: TextButton }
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
	-- optional second action (lock toggle), hidden unless a panel uses it
	local small = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -132, 0.5, 0),
		Size = UDim2.fromOffset(64, 36),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		BackgroundColor3 = OFF,
		Visible = false,
	}, f)
	round(small, 8)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, small)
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
	return { name = name, detail = detail, button = button, small = small }
end

local function attr(name: string): any
	return player:GetAttribute(name)
end

type InvItem = { id: string, def: string, variant: string, level: number, xp: number, locked: boolean, favorite: boolean, equipped: boolean }
local inv: { slots: number, capacity: number, items: { InvItem }, everOwned: { string }, loadouts: { number } } =
	{ slots = 3, capacity = 150, items = {}, everOwned = {}, loadouts = {} }

type Contract = { id: string, kind: string, zone: string, target: number, rarity: string?, progress: number, reward: number }
type MasteryInfo = { level: number, xp: number, nextXp: number? }
local goals: { contracts: { Contract }, mastery: { [string]: MasteryInfo } } = { contracts = {}, mastery = {} }

local function describe(c: Contract): string
	local zone = Config.ZONES[c.zone].name
	if c.kind == "collect" then
		return string.format("Collect %d relics in %s", c.target, zone)
	elseif c.kind == "shards" then
		return string.format("Earn %d Shards in %s", c.target, zone)
	else
		return string.format("Find a %s or rarer relic in %s", tostring(c.rarity), zone)
	end
end

local current: string? = nil
local refreshers: { () -> () } = {}

local function setButton(b: TextButton, text: string, color: Color3, active: boolean)
	b.Text, b.BackgroundColor3, b.Active, b.AutoButtonColor = text, color, active, active
end

local function render()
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
					setButton(r.button, "MAX", OFF, false)
				else
					local can = (attr("Shards") or 0) >= cost
					setButton(r.button, "◆ " .. cost, if can then GOOD else OFF, can)
				end
			end)
		end
		-- Scanner modules: one active, levels 1-5.
		for j, id in Config.MODULE_ORDER do
			local mod = Config.MODULES[id]
			local r = row(10 + j)
			r.button.Activated:Connect(function()
				shopRemote:FireServer("module", id)
			end)
			r.small.Activated:Connect(function()
				shopRemote:FireServer("use_module", if attr("Module") == id then nil else id)
			end)
			table.insert(refreshers, function()
				local lvl = attr("Mod_" .. id) or 0
				r.name.Text = string.format("Module: %s  Lv %d/%d", mod.name, lvl, Config.MODULE_MAX_LEVEL)
				r.detail.Text = mod.blurb
				local cost = attr("ModCost_" .. id) or ""
				local e, sh = string.match(cost, "^(%d+),(%d+)$")
				if e == nil then
					setButton(r.button, "MAX", OFF, false)
				else
					local can = (attr("Essence") or 0) >= tonumber(e) :: number and (attr("Shards") or 0) >= tonumber(sh) :: number
					setButton(r.button, string.format("✦%s ◆%s", e, sh), if can then GOOD else OFF, can)
				end
				r.small.Visible = lvl > 0
				local on = attr("Module") == id
				setButton(r.small, if on then "ON" else "USE", if on then ACCENT else OFF, true)
			end)
		end
	elseif current == "pets" then
		local equippedCount, ownedDefs = 0, {}
		for _, it in inv.items do
			ownedDefs[it.def] = true
			equippedCount += if it.equipped then 1 else 0
		end
		title.Text = string.format("Pets  %d/%d equipped   %d/%d", equippedCount, inv.slots, #inv.items, inv.capacity)
		-- Shop: the starter pets, a non-random way to each ability.
		for i, def in Config.SHOP_PET_ORDER do
			local pet = Config.PETS[def]
			local shop = pet.shop :: { cost: number, requires: string }
			local r = row(i)
			r.name.TextColor3 = RARITY[pet.rarity] or Color3.new(1, 1, 1)
			r.button.Activated:Connect(function()
				shopRemote:FireServer("buy", def)
			end)
			table.insert(refreshers, function()
				r.name.Text = "Shop: " .. pet.name
				local found = (attr("Found_" .. shop.requires) or 0) > 0
				if ownedDefs[def] then
					r.detail.Text = pet.blurb
					setButton(r.button, "OWNED", OFF, false)
				elseif not found then
					r.detail.Text = "Find a " .. Config.RELICS[shop.requires].name .. " to unlock"
					setButton(r.button, "LOCKED", OFF, false)
				else
					r.detail.Text = pet.blurb
					local can = (attr("Shards") or 0) >= shop.cost
					setButton(r.button, "◆ " .. shop.cost, if can then GOOD else OFF, can)
				end
			end)
		end
		-- Extra slot and loadouts.
		local slotRow = row(4)
		slotRow.button.Activated:Connect(function()
			shopRemote:FireServer("slot")
		end)
		table.insert(refreshers, function()
			local cost = attr("SlotCost") or -1
			slotRow.name.Text = string.format("Pet slots %d/%d", attr("Slots") or inv.slots, Config.PET_SLOTS.max)
			slotRow.detail.Text = "Equip one more pet at a time"
			if cost < 0 then
				setButton(slotRow.button, "MAX", OFF, false)
			else
				local can = (attr("Shards") or 0) >= cost
				setButton(slotRow.button, "◆ " .. cost, if can then GOOD else OFF, can)
			end
		end)
		for li = 1, Config.LOADOUTS do
			local r = row(4 + li)
			local size = inv.loadouts[li] or 0
			r.name.Text = string.format("Loadout %d", li)
			r.detail.Text = if size > 0 then string.format("%d pets saved", size) else "Empty: SAVE stores your equipped pets"
			setButton(r.button, "USE", if size > 0 then GOOD else OFF, size > 0)
			r.button.Activated:Connect(function()
				shopRemote:FireServer("use_loadout", li)
			end)
			r.small.Visible = true
			setButton(r.small, "SAVE", ACCENT, true)
			r.small.Activated:Connect(function()
				shopRemote:FireServer("save_loadout", li)
			end)
		end
		-- Craft and recycle rows. Each names exactly which pets it uses; locked, favourite and equipped
		-- pets are never included, so locking a pet is how a player keeps it out.
		local groups: { [string]: { InvItem } } = {}
		local order = {}
		for _, it in inv.items do
			if not (it.locked or it.favorite or it.equipped) then
				local key = it.def .. "|" .. it.variant
				if groups[key] == nil then
					groups[key] = {}
					table.insert(order, key)
				end
				table.insert(groups[key], it)
			end
		end
		table.sort(order)
		local k = 0
		for _, key in order do
			local group = groups[key]
			table.sort(group, function(a, b)
				return if a.level ~= b.level then a.level < b.level else a.id < b.id
			end)
			local def, variant = string.match(key, "^(.-)|(.*)$")
			local pet = Config.PETS[def :: string]
			for kind, craft in Config.CRAFTS do
				if craft.from == variant and #group >= craft.count then
					k += 1
					local r = row(10 + k)
					local cost = craft.essence * (Config.RARITY_RANK[pet.rarity] or 1)
					local ids = {}
					for i = 1, craft.count do
						ids[i] = group[i].id
					end
					r.name.Text = string.format("Craft %s %s", kind, pet.name)
					r.detail.Text = string.format("Uses your %d lowest-level unlocked %s", craft.count, pet.name)
					local can = (attr("Essence") or 0) >= cost
					setButton(r.button, "✦ " .. cost, if can then GOOD else OFF, can)
					r.button.Activated:Connect(function()
						shopRemote:FireServer("craft", kind, ids)
					end)
				end
			end
			if #group >= 2 then
				-- keep the highest-level copy; recycle the rest (bounded per request)
				k += 1
				local r = row(10 + k)
				local ids = {}
				for i = 1, math.min(#group - 1, Config.RECYCLE_MAX) do
					ids[i] = group[i].id
				end
				local gain = (Config.ESSENCE_PER_RARITY[pet.rarity] or 0) * #ids
				r.name.Text = string.format("Recycle %d extra %s%s", #ids, pet.name, if variant ~= "normal" then " (" .. variant .. ")" else "")
				r.detail.Text = "Keeps your best one. Lock pets to keep them."
				setButton(r.button, "♻ +" .. (if variant == "normal" then tostring(gain) else "✦"), ACCENT, true)
				r.button.Activated:Connect(function()
					shopRemote:FireServer("recycle", ids)
				end)
			end
		end
		-- Owned pets: equipped first, then rarest.
		local sorted = table.clone(inv.items)
		table.sort(sorted, function(a, b)
			if a.equipped ~= b.equipped then
				return a.equipped
			end
			local ra, rb = RARITY_RANK[Config.PETS[a.def].rarity] or 0, RARITY_RANK[Config.PETS[b.def].rarity] or 0
			if ra ~= rb then
				return ra > rb
			end
			return a.id < b.id
		end)
		for j, it in sorted do
			local pet = Config.PETS[it.def]
			local r = row(100 + j)
			r.name.TextColor3 = RARITY[pet.rarity] or Color3.new(1, 1, 1)
			local variant = if it.variant ~= "normal" then " (" .. it.variant .. ")" else ""
			r.name.Text = pet.name .. variant .. (if it.locked then "  🔒" else "")
			r.detail.Text = string.format("Lv %d  %s", it.level, pet.blurb)
				.. (if it.level >= 50 then "  (evolved II)" elseif it.level >= 20 then "  (evolved)" else "")
			if it.equipped then
				setButton(r.button, "EQUIPPED", ACCENT, true)
			elseif equippedCount >= inv.slots then
				setButton(r.button, "SLOTS FULL", OFF, false)
			else
				setButton(r.button, "EQUIP", GOOD, true)
			end
			r.button.Activated:Connect(function()
				shopRemote:FireServer(if it.equipped then "unequip" else "equip", it.id)
			end)
			r.small.Visible = true
			setButton(r.small, if it.locked then "UNLOCK" else "LOCK", if it.locked then GOLD else OFF, true)
			r.small.TextColor3 = if it.locked then DARK else Color3.new(1, 1, 1)
			r.small.Activated:Connect(function()
				shopRemote:FireServer("lock", it.id, not it.locked)
			end)
		end
	elseif current == "index" then
		-- Discovered = found by this player (never from trades); pets show owned now vs owned before.
		local ownedNow, ever = {}, {}
		for _, it in inv.items do
			ownedNow[it.def] = true
		end
		for _, def in inv.everOwned do
			ever[def] = true
		end
		local relicsFound, petsSeen = 0, 0
		for i, id in Config.RELIC_ORDER do
			local relic = Config.RELICS[id]
			local found = attr("Found_" .. id) or 0
			local r = row(i)
			r.button.Visible = false
			if found > 0 then
				relicsFound += 1
				r.name.Text, r.name.TextColor3 = relic.name, RARITY[relic.rarity] or Color3.new(1, 1, 1)
				r.detail.Text = string.format("%s relic  discovered %d times", relic.rarity, found)
			else
				r.name.Text, r.name.TextColor3 = "???", OFF
				r.detail.Text = string.format("%s relic  not discovered yet", relic.rarity)
			end
		end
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
			local r = row(50 + j)
			r.button.Visible = false
			if ever[def] then
				petsSeen += 1
				r.name.Text, r.name.TextColor3 = pet.name, RARITY[pet.rarity] or Color3.new(1, 1, 1)
				r.detail.Text = string.format("%s pet  %s  %s", pet.rarity, if ownedNow[def] then "owned" else "owned before", pet.blurb)
			else
				r.name.Text, r.name.TextColor3 = "???", OFF
				r.detail.Text = pet.rarity .. " pet  not found yet"
			end
		end
		title.Text = string.format("Index  Relics %d/%d  Pets %d/%d", relicsFound, #Config.RELIC_ORDER, petsSeen, #defs)
	elseif current == "goals" then
		title.Text = "Goals"
		for i, c in goals.contracts do
			local r = row(i)
			local done = c.progress >= c.target
			r.name.Text = describe(c)
			r.detail.Text = string.format("%d / %d   reward ◆%d", c.progress, c.target, c.reward)
			setButton(r.button, if done then "CLAIM" else "IN PROGRESS", if done then GOOD else OFF, done)
			r.button.Activated:Connect(function()
				shopRemote:FireServer("claim", c.id)
			end)
		end
		for j, zoneId in Config.ZONE_ORDER do
			local m = goals.mastery[zoneId]
			if m then
				local r = row(10 + j)
				r.button.Visible = false
				r.name.Text = string.format("%s mastery  Lv %d/%d", Config.ZONES[zoneId].name, m.level, Config.MASTERY.maxLevel)
				r.detail.Text = if m.nextXp
					then string.format("+%d%% Shards here   next level %d / %d", math.floor(m.level * Config.MASTERY.bonusPerLevel * 100 + 0.5), m.xp, m.nextXp)
					else string.format("+%d%% Shards here   mastered", math.floor(m.level * Config.MASTERY.bonusPerLevel * 100 + 0.5))
			end
		end
	elseif current == "zones" then
		title.Text = "Zones"
		local i = 0
		for _, zoneId in Config.ZONE_ORDER do
			local z = Config.ZONES[zoneId]
			local unlock = z.unlock
			if unlock then
				i += 1
				local r = row(i)
				r.name.Text = z.name
				r.button.Activated:Connect(function()
					shopRemote:FireServer("zone", zoneId)
				end)
				table.insert(refreshers, function()
					local need = Config.RELICS[unlock.requires]
					if attr("Zone_" .. zoneId) then
						r.detail.Text = "Unlocked. Walk through its gate to travel."
						setButton(r.button, "OPEN", ACCENT, false)
					elseif (attr("Found_" .. unlock.requires) or 0) < 1 then
						r.detail.Text = string.format("Discover a %s, then ◆%d", need.name, unlock.cost)
						setButton(r.button, "LOCKED", OFF, false)
					else
						r.detail.Text = string.format("%s discovered. Unlock for ◆%d", need.name, unlock.cost)
						local can = (attr("Shards") or 0) >= unlock.cost
						setButton(r.button, "◆ " .. unlock.cost, if can then GOOD else OFF, can)
					end
				end)
			end
		end
	elseif current == "eggs" then
		title.Text = "Eggs"
		for i, eggId in Config.EGG_ORDER do
			local egg = Config.EGGS[eggId]
			local r = row(i)
			r.name.Text = egg.name
			r.button.Activated:Connect(function()
				hatchRemote:FireServer(eggId, 1)
			end)
			r.small.Visible = true
			r.small.Activated:Connect(function()
				hatchRemote:FireServer(eggId, 3)
			end)
			table.insert(refreshers, function()
				local shards, hatches = attr("Shards") or 0, attr("Hatches") or 0
				local left = Config.LEGENDARY_PITY - (attr("Pity") or 0)
				r.detail.Text = string.format("Legendary guaranteed within %d hatches", left)
				local can = shards >= egg.cost
				setButton(r.button, "HATCH ◆" .. egg.cost, if can then GOOD else OFF, can)
				local tripleOpen = hatches >= Config.TRIPLE_HATCH_AFTER
				local canTriple = tripleOpen and shards >= egg.cost * 3
				setButton(r.small, if tripleOpen then "x3" else string.format("%d/%d", hatches, Config.TRIPLE_HATCH_AFTER), if canTriple then GOOD else OFF, canTriple)
			end)
		end
		-- Published odds, straight from the config the server rolls with.
		local rarities = table.clone(Config.EGG_RARITY_ORDER)
		table.insert(rarities, "Secret")
		for j, rarity in rarities do
			local r = row(50 + j)
			r.button.Visible = false
			r.name.TextColor3 = RARITY[rarity] or Color3.new(1, 1, 1)
			r.name.Text = if rarity == "Secret"
				then string.format("Secret  1 in %d", Config.SECRET_ONE_IN)
				else string.format("%s  %s%%", rarity, tostring(Config.EGG_ODDS[rarity]))
			local names = {}
			for _, def in Config.EGGS[Config.EGG_ORDER[1]].pool[rarity] do
				table.insert(names, Config.PETS[def].name .. " (" .. Config.PETS[def].blurb .. ")")
			end
			r.detail.Text = table.concat(names, ", ")
		end
	end
	for _, f in refreshers do
		f()
	end
end

local function show(which: string?)
	current = if which == current then nil else which
	render()
end

inventoryRemote.OnClientEvent:Connect(function(snapshot)
	inv = snapshot
	if current == "pets" or current == "index" then
		render()
	end
end)
inventoryRemote:FireServer()

upgradesTab.Activated:Connect(function()
	show("upgrades")
end)
petsTab.Activated:Connect(function()
	show("pets")
end)
eggsTab.Activated:Connect(function()
	show("eggs")
end)
indexTab.Activated:Connect(function()
	show("index")
end)
goalsTab.Activated:Connect(function()
	show("goals")
end)
goalsRemote.OnClientEvent:Connect(function(snapshot)
	goals = snapshot
	if current == "goals" then
		render()
	end
end)
goalsRemote:FireServer()
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local gate = prompt:GetAttribute("ZoneGate")
	if prompt:GetAttribute("EggId") and current ~= "eggs" then
		show("eggs")
	elseif type(gate) == "string" then
		if attr("Zone_" .. gate) then
			travelRemote:FireServer(gate)
		elseif current ~= "zones" then
			show("zones")
		end
	end
end)

-- Hatch reveal: a card listing what came out, coloured by rarity; rare pulls get a gold flash.
local card = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.4),
	Size = UDim2.fromOffset(320, 60),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = DARK,
	Visible = false,
	ZIndex = 10,
}, gui)
round(card, 14)
local cardStroke = new("UIStroke", { Thickness = 3, Color = GOLD }, card)
local cardScale = new("UIScale", {}, card)
new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }, card)
new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, card)
local hideAt = 0

hatchRemote.OnClientEvent:Connect(function(ok: boolean, result: any)
	if not ok then
		warn("Hatch refused: " .. tostring(result))
		return
	end
	for _, c in card:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local best = 0
	for i, r in result do
		local pet = Config.PETS[r.def]
		best = math.max(best, RARITY_RANK[r.rarity] or 0)
		label(string.format("%s  (%s)", pet and pet.name or r.def, r.rarity), {
			Size = UDim2.fromOffset(300, 34),
			TextColor3 = RARITY[r.rarity] or Color3.new(1, 1, 1),
			LayoutOrder = i,
			ZIndex = 11,
		}, card)
	end
	cardStroke.Color = if best >= RARITY_RANK.Legendary then GOLD else ACCENT
	card.Visible = true
	cardScale.Scale = 0.3
	TweenService:Create(cardScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local token = os.clock() + 3
	hideAt = token
	task.delay(3, function()
		if hideAt == token then
			card.Visible = false
		end
	end)
end)
close.Activated:Connect(function()
	show(nil)
end)

local lastShards = 0
local function onChanged()
	local shards = attr("Shards") or 0
	local essence = attr("Essence") or 0
	shardText.Text = "◆ " .. shards .. (if essence > 0 then "   ✦ " .. essence else "")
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
