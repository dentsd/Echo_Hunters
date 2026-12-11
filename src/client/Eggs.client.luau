--!strict
-- Egg stations: walk up to an egg and its card appears beside it (no menu). The card lists every pet
-- with its rarity and published chance, the price and pity, and HATCH / x3 / AUTO buttons.
-- The server rolls and pays; the animation only plays the result it sent back.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local PetModels = require(Shared:WaitForChild("PetModels"))
local hatchRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hatch") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui")

local SHOW_DISTANCE = 16
local AUTO_HATCH_AFTER = 50 -- total hatches before Auto Hatch appears (Single -> Triple at 25 -> Auto)
local RARITY = {
	Common = Color3.fromRGB(200, 200, 210),
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(180, 100, 255),
	Legendary = Color3.fromRGB(255, 120, 210),
	Secret = Color3.fromRGB(255, 240, 150),
}
local GOOD, OFF = Color3.fromRGB(70, 190, 120), Color3.fromRGB(70, 72, 92)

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
local function button(text: string, parent: Instance, props: { [string]: any }): TextButton
	local b = new("TextButton", { Text = text, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = GOOD }, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 10)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	return b
end

-- Every pet an egg can give, rarest last, with its chance in percent ("Secret" is 1 in N).
local function entries(egg: Config.Egg): { { def: string, rarity: string, chance: string } }
	local list = {}
	local order = table.clone(Config.EGG_RARITY_ORDER)
	table.insert(order, "Secret")
	for _, rarity in order do
		local pool = egg.pool[rarity]
		for _, def in pool do
			local chance = if rarity == "Secret"
				then string.format("1 in %s", tostring(Config.SECRET_ONE_IN))
				else string.format("%.3g%%", Config.EGG_ODDS[rarity] / #pool)
			table.insert(list, { def = def, rarity = rarity, chance = chance })
		end
	end
	return list
end

type Card = { gui: Frame, egg: BasePart, eggId: string, hatch: TextButton, triple: TextButton, auto: TextButton, pity: TextLabel }
local cards: { Card } = {}
local cardsGui = new("ScreenGui", { Name = "EggCards", ResetOnSpawn = false, DisplayOrder = 4 }, playerGui)
local autoEgg: string? = nil

local function buildCard(egg: BasePart, eggId: string)
	local def = Config.EGGS[eggId]
	local list = entries(def)
	-- floating sign over the egg, visible from afar
	local sign = new("BillboardGui", { Name = "EggSign_" .. eggId, Adornee = egg, Size = UDim2.fromOffset(200, 40), StudsOffset = Vector3.new(0, 4.2, 0), MaxDistance = 60, ResetOnSpawn = false }, playerGui)
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3,
		Text = string.format("%s  ◆%d", def.name, def.cost),
	}, sign)
	-- the card docks at the bottom centre of the screen while you stand by the egg (works on any screen size)
	local frame = new("Frame", {
		Name = "EggCard_" .. eggId,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(400, 330),
		BackgroundColor3 = Color3.fromRGB(18, 20, 34),
		BackgroundTransparency = 0.08,
		Visible = false,
	}, cardsGui)
	new("UIScale", { Name = "Fit" }, frame)
	corner(frame, 16)
	new("UIStroke", { Color = Color3.fromRGB(170, 110, 255), Thickness = 3 }, frame)
	new("TextLabel", {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 34),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
		Text = string.format("%s   ◆ %d", def.name, def.cost),
	}, frame)
	local grid = new("Frame", { Position = UDim2.fromOffset(10, 48), Size = UDim2.new(1, -20, 0, 196), BackgroundTransparency = 1 }, frame)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(90, 94), CellPadding = UDim2.fromOffset(4, 6), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, e in list do
		local cell = new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(30, 34, 54) }, grid)
		corner(cell, 10)
		new("UIStroke", { Color = RARITY[e.rarity], Thickness = 2 }, cell)
		local pic = new("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1 }, cell)
		if e.rarity == "Secret" then
			new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "?", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = RARITY.Secret }, pic)
		else
			PetModels.Portrait(e.def, nil, pic)
		end
		new("TextLabel", {
			Position = UDim2.fromOffset(2, 58),
			Size = UDim2.new(1, -4, 0, 16),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			Text = if e.rarity == "Secret" then "???" else Config.PETS[e.def].name,
		}, cell)
		new("TextLabel", {
			Position = UDim2.fromOffset(2, 74),
			Size = UDim2.new(1, -4, 0, 16),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextScaled = true,
			TextColor3 = RARITY[e.rarity],
			Text = e.chance,
		}, cell)
	end
	local pity = new("TextLabel", {
		Position = UDim2.fromOffset(12, 248),
		Size = UDim2.new(1, -24, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = RARITY.Legendary,
	}, frame)
	local hatch = button("HATCH", frame, { Position = UDim2.fromOffset(12, 274), Size = UDim2.fromOffset(170, 46) })
	local triple = button("x3", frame, { Position = UDim2.fromOffset(190, 274), Size = UDim2.fromOffset(96, 46) })
	local auto = button("AUTO", frame, { Position = UDim2.fromOffset(294, 274), Size = UDim2.fromOffset(94, 46) })
	hatch.Activated:Connect(function()
		hatchRemote:FireServer(eggId, 1)
	end)
	triple.Activated:Connect(function()
		hatchRemote:FireServer(eggId, 3)
	end)
	auto.Activated:Connect(function()
		autoEgg = if autoEgg == eggId then nil else eggId
	end)
	table.insert(cards, { gui = frame, egg = egg, eggId = eggId, hatch = hatch, triple = triple, auto = auto, pity = pity })
end

for _, eggId in Config.EGG_ORDER do
	task.spawn(function()
		local egg = workspace:WaitForChild("Cavern"):WaitForChild("Station_" .. eggId):WaitForChild("Egg_" .. eggId) :: BasePart
		buildCard(egg, eggId)
	end)
end

local function refreshCard(c: Card)
	local def = Config.EGGS[c.eggId]
	local shards = player:GetAttribute("Shards") or 0
	local hatches = player:GetAttribute("Hatches") or 0
	c.pity.Text = string.format("Legendary guaranteed within %d hatches", Config.LEGENDARY_PITY - (player:GetAttribute("Pity") or 0))
	local can = shards >= def.cost
	c.hatch.BackgroundColor3, c.hatch.Active = if can then GOOD else OFF, can
	local tripleOpen = hatches >= Config.TRIPLE_HATCH_AFTER
	c.triple.Text = if tripleOpen then "x3" else string.format("x3 %d/%d", hatches, Config.TRIPLE_HATCH_AFTER)
	c.triple.BackgroundColor3 = if tripleOpen and shards >= def.cost * 3 then GOOD else OFF
	c.triple.Active = tripleOpen
	local autoOpen = hatches >= AUTO_HATCH_AFTER
	c.auto.Text = if not autoOpen then string.format("AUTO %d/%d", hatches, AUTO_HATCH_AFTER) elseif autoEgg == c.eggId then "STOP" else "AUTO"
	c.auto.BackgroundColor3 = if autoEgg == c.eggId then Color3.fromRGB(200, 80, 80) elseif autoOpen then Color3.fromRGB(60, 140, 220) else OFF
	c.auto.Active = autoOpen
end

-- Show the card only near its egg; Auto Hatch stops when you walk away or run out.
local sinceCheck = 0
local lastAuto = 0
RunService.Heartbeat:Connect(function(dt)
	sinceCheck += dt
	if sinceCheck < 0.2 then
		return
	end
	sinceCheck = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, c in cards do
		local windowOpen = (playerGui:GetAttribute("OpenWindow") or "") ~= ""
		local near = root ~= nil and (root.Position - c.egg.Position).Magnitude <= SHOW_DISTANCE and not windowOpen
		c.gui.Visible = near
		local fit = c.gui:FindFirstChild("Fit") :: UIScale?
		if fit then
			fit.Scale = math.min(1, (cardsGui.AbsoluteSize.Y - 40) / 330) -- shrink on short (phone) screens
		end
		if near then
			refreshCard(c)
		elseif autoEgg == c.eggId then
			autoEgg = nil
		end
	end
	if autoEgg and os.clock() - lastAuto >= 0.6 then
		local def = Config.EGGS[autoEgg]
		if (player:GetAttribute("Shards") or 0) < def.cost then
			autoEgg = nil
		else
			lastAuto = os.clock()
			hatchRemote:FireServer(autoEgg, 1)
		end
	end
end)

-- Hatch animation: the egg shakes, cracks with a flash, then the pets appear with rarity colours.
local screen = new("ScreenGui", { Name = "HatchGui", ResetOnSpawn = false, DisplayOrder = 15, IgnoreGuiInset = true, Enabled = false }, playerGui)
local dim = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25, Text = "", AutoButtonColor = false }, screen)
local stage = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(640, 300), BackgroundTransparency = 1 }, dim)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16) }, stage)
local skipHint = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Size = UDim2.fromOffset(300, 22),
	BackgroundTransparency = 1,
	Text = "tap to continue",
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(200, 200, 220),
}, dim)
local _ = skipHint
local playing = 0

local function showResults(results: { { def: string, rarity: string } })
	playing += 1
	local token = playing
	for _, c in stage:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	screen.Enabled = true
	cardsGui.Enabled = false -- the reveal gets the stage
	local quick = autoEgg ~= nil -- repeated auto hatches use a short version
	local slots = {}
	for i, r in results do
		local slot = new("Frame", { Size = UDim2.fromOffset(190, 260), BackgroundTransparency = 1, LayoutOrder = i }, stage)
		local eggView = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(120, 150),
			BackgroundColor3 = Color3.fromRGB(120, 200, 255),
		}, slot)
		corner(eggView, 60)
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(170, 230, 255), Color3.fromRGB(120, 80, 220)), Rotation = 90 }, eggView)
		new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }, eggView)
		slots[i] = { slot = slot, egg = eggView, r = r }
	end
	local shakeTime = if quick then 0.25 else 0.9
	local t0 = os.clock()
	while os.clock() - t0 < shakeTime and token == playing do
		local a = math.sin((os.clock() - t0) * 40) * 12 * ((os.clock() - t0) / shakeTime)
		for _, s in slots do
			s.egg.Rotation = a
		end
		task.wait()
	end
	if token ~= playing then
		return
	end
	for _, s in slots do
		local color = RARITY[s.r.rarity] or Color3.new(1, 1, 1)
		s.egg:Destroy()
		local burst = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = color }, s.slot)
		corner(burst, 200)
		TweenService:Create(burst, TweenInfo.new(0.35), { Size = UDim2.fromOffset(260, 260), BackgroundTransparency = 1 }):Play()
		local pic = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(170, 170), BackgroundTransparency = 1 }, s.slot)
		PetModels.Portrait(s.r.def, nil, pic)
		local sc = new("UIScale", { Scale = 0.2 }, pic)
		TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local pet = Config.PETS[s.r.def]
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.78),
			Size = UDim2.fromOffset(190, 30),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.3,
			Text = if pet then pet.name else s.r.def,
		}, s.slot)
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.9),
			Size = UDim2.fromOffset(190, 22),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = color,
			Text = string.upper(s.r.rarity),
		}, s.slot)
	end
	local rare = false
	for _, r in results do
		rare = rare or r.rarity == "Legendary" or r.rarity == "Secret"
	end
	task.delay(if quick then 0.9 elseif rare then 3.2 else 2.2, function()
		if token == playing then
			screen.Enabled = false
			cardsGui.Enabled = true
		end
	end)
end

dim.Activated:Connect(function()
	playing += 1 -- skip
	screen.Enabled = false
	cardsGui.Enabled = true
end)

hatchRemote.OnClientEvent:Connect(function(ok: boolean, result: any)
	if not ok then
		if autoEgg then
			autoEgg = nil -- stop auto on any refusal (not enough shards, full inventory, too far)
		end
		return
	end
	showResults(result)
end)
