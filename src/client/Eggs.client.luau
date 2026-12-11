--!strict
-- Egg stations: a compact card floats over each egg (no screen-covering menu).
--   Far (< 40 studs):  name, price and pet icons with their chances; tap an icon for its details.
--   Near (< 11 studs): HATCH / x3 / AUTO appear on the same card.
-- AUTO asks the server for the largest affordable batch each cycle ("auto"); the server rolls and pays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local PetModels = require(Shared:WaitForChild("PetModels"))
local hatchRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Hatch") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local FAR, NEAR = 40, 11
local AUTO_HATCH_AFTER = 50 -- total hatches before Auto Hatch appears (Single -> Triple at 25 -> Auto)
local RARITY = {
	Common = Color3.fromRGB(200, 200, 210),
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(180, 100, 255),
	Legendary = Color3.fromRGB(255, 120, 210),
	Secret = Color3.fromRGB(255, 240, 150),
}
local GOOD, OFF, WHITE = Color3.fromRGB(70, 190, 120), Color3.fromRGB(70, 72, 92), Color3.new(1, 1, 1)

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
	local b = new("TextButton", { Text = text, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = WHITE, BackgroundColor3 = GOOD }, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 8)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, b)
	return b
end

type Entry = { def: string, rarity: string, chance: string }
local function entries(egg: Config.Egg): { Entry }
	local list = {}
	local order = table.clone(Config.EGG_RARITY_ORDER)
	table.insert(order, "Secret")
	for _, rarity in order do
		local pool = egg.pool[rarity]
		for _, def in pool do
			local chance = if rarity == "Secret" then "1/" .. Config.SECRET_ONE_IN else string.format("%.3g%%", Config.EGG_ODDS[rarity] / #pool)
			table.insert(list, { def = def, rarity = rarity, chance = chance })
		end
	end
	return list
end

type Card = { bb: BillboardGui, egg: BasePart, eggId: string, controls: Frame, hatch: TextButton, triple: TextButton, auto: TextButton, info: TextLabel }
local cards: { Card } = {}
local autoEgg: string? = nil

local function buildCard(egg: BasePart, eggId: string)
	local def = Config.EGGS[eggId]
	local bb = new("BillboardGui", {
		Name = "EggCard_" .. eggId,
		Adornee = egg,
		Size = UDim2.fromOffset(300, 100),
		StudsOffset = Vector3.new(0, 6.2, 0),
		AlwaysOnTop = true,
		MaxDistance = FAR,
		Active = true,
		ResetOnSpawn = false,
	}, playerGui)
	local frame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 18, 32), BackgroundTransparency = 0.12 }, bb)
	corner(frame, 12)
	new("UIStroke", { Color = Color3.fromRGB(170, 110, 255), Thickness = 2 }, frame)
	new("TextLabel", {
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -16, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = WHITE,
		Text = string.format("%s  ◆ %d Shards", def.name, def.cost),
	}, frame)
	local row = new("Frame", { Position = UDim2.fromOffset(6, 28), Size = UDim2.new(1, -12, 0, 50), BackgroundTransparency = 1 }, frame)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), HorizontalAlignment = Enum.HorizontalAlignment.Center }, row)
	local info = new("TextLabel", {
		Position = UDim2.fromOffset(8, 80),
		Size = UDim2.new(1, -16, 0, 16),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(200, 205, 235),
		Text = "Tap a pet for details",
	}, frame)
	for _, e in entries(def) do
		local cell = new("TextButton", { Size = UDim2.fromOffset(34, 50), BackgroundColor3 = Color3.fromRGB(30, 34, 54), Text = "", AutoButtonColor = true }, row)
		corner(cell, 6)
		new("UIStroke", { Color = RARITY[e.rarity], Thickness = 1.5 }, cell)
		local pic = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, cell)
		if e.rarity == "Secret" then
			new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "?", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = RARITY.Secret }, pic)
		else
			PetModels.Portrait(e.def, nil, pic)
		end
		new("TextLabel", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = RARITY[e.rarity], Text = e.chance }, cell)
		cell.Activated:Connect(function()
			if e.rarity == "Secret" then
				info.Text = string.format("??? · Secret · %s · a mystery", e.chance)
			else
				local pet = Config.PETS[e.def]
				info.Text = string.format("%s · %s · %s · %s", pet.name, e.rarity, e.chance, pet.blurb)
			end
			info.TextColor3 = RARITY[e.rarity]
		end)
	end
	local controls = new("Frame", { Position = UDim2.fromOffset(6, 100), Size = UDim2.new(1, -12, 0, 40), BackgroundTransparency = 1, Visible = false }, frame)
	local hatch = button("HATCH", controls, { Size = UDim2.fromScale(0.44, 1) })
	local triple = button("x3", controls, { Position = UDim2.fromScale(0.46, 0), Size = UDim2.fromScale(0.25, 1) })
	local auto = button("AUTO", controls, { Position = UDim2.fromScale(0.73, 0), Size = UDim2.fromScale(0.27, 1) })
	hatch.Activated:Connect(function()
		hatchRemote:FireServer(eggId, 1)
	end)
	triple.Activated:Connect(function()
		hatchRemote:FireServer(eggId, 3)
	end)
	auto.Activated:Connect(function()
		autoEgg = if autoEgg == eggId then nil else eggId
	end)
	table.insert(cards, { bb = bb, egg = egg, eggId = eggId, controls = controls, hatch = hatch, triple = triple, auto = auto, info = info })
end

for _, eggId in Config.EGG_ORDER do
	task.spawn(function()
		local home = Config.EGGS[eggId].zone
		local egg = workspace:WaitForChild(home):WaitForChild("Station_" .. eggId):WaitForChild("Egg_" .. eggId) :: BasePart
		buildCard(egg, eggId)
	end)
end

local function refreshControls(c: Card)
	local def = Config.EGGS[c.eggId]
	local shards = player:GetAttribute("Shards") or 0
	local hatches = player:GetAttribute("Hatches") or 0
	local can = shards >= def.cost
	c.hatch.Text = "HATCH ◆" .. def.cost
	c.hatch.BackgroundColor3, c.hatch.Active = if can then GOOD else OFF, can
	local tripleOpen = hatches >= Config.TRIPLE_HATCH_AFTER
	c.triple.Text = if tripleOpen then "x3" else string.format("x3 %d/%d", hatches, Config.TRIPLE_HATCH_AFTER)
	c.triple.BackgroundColor3, c.triple.Active = if tripleOpen and shards >= def.cost * 3 then GOOD else OFF, tripleOpen
	local autoOpen = hatches >= AUTO_HATCH_AFTER
	c.auto.Text = if not autoOpen then string.format("AUTO %d/%d", hatches, AUTO_HATCH_AFTER) elseif autoEgg == c.eggId then "STOP" else "AUTO"
	c.auto.BackgroundColor3 = if autoEgg == c.eggId then Color3.fromRGB(200, 80, 80) elseif autoOpen then Color3.fromRGB(60, 140, 220) else OFF
	c.auto.Active = autoOpen
end

-- Expand the card when close; hide it while a menu window is open; Auto Hatch stops when you leave.
local sinceCheck, lastAuto = 0, 0
RunService.Heartbeat:Connect(function(dt)
	sinceCheck += dt
	if sinceCheck < 0.2 then
		return
	end
	sinceCheck = 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local windowOpen = (playerGui:GetAttribute("OpenWindow") or "") ~= ""
	for _, c in cards do
		local d = if root then (root.Position - c.egg.Position).Magnitude else math.huge
		c.bb.Enabled = not windowOpen
		local near = d <= NEAR
		c.controls.Visible = near
		c.bb.Size = UDim2.fromOffset(300, if near then 146 else 100)
		if near then
			refreshControls(c)
		elseif autoEgg == c.eggId then
			autoEgg = nil
		end
	end
	if autoEgg and os.clock() - lastAuto >= 0.75 then
		lastAuto = os.clock()
		hatchRemote:FireServer(autoEgg, "auto") -- server picks the largest affordable batch (up to 3)
	end
end)

-- Hatch reveal: the egg wobbles, light rays spin up, it bursts and the pets appear with a rarity banner.
local screen = new("ScreenGui", { Name = "HatchGui", ResetOnSpawn = false, DisplayOrder = 15, IgnoreGuiInset = true, Enabled = false }, playerGui)
local dim = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, Text = "", AutoButtonColor = false }, screen)
local banner = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.1),
	Size = UDim2.fromOffset(420, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = WHITE,
	TextStrokeTransparency = 0.3,
	Text = "",
}, dim)
local stage = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(660, 300), BackgroundTransparency = 1 }, dim)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 16) }, stage)
new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -30),
	Size = UDim2.fromOffset(300, 20),
	BackgroundTransparency = 1,
	Text = "tap to continue",
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	TextColor3 = Color3.fromRGB(200, 200, 220),
}, dim)
local playing = 0

local function rays(parent: Instance, color: Color3): Frame
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(260, 260), BackgroundTransparency = 1, ZIndex = 0 }, parent)
	for i = 0, 5 do
		local ray = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 260), Rotation = i * 30, BackgroundColor3 = color, BackgroundTransparency = 0.6, BorderSizePixel = 0 }, holder)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, ray)
	end
	return holder
end

local function showResults(results: { { def: string, rarity: string, milestone: boolean? } })
	playing += 1
	local token = playing
	for _, c in stage:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	screen.Enabled = true
	local milestone = results[1] ~= nil and results[1].milestone == true
	banner.Text = if milestone then "NEW COMPANION!" elseif #results > 1 then string.format("HATCHED x%d", #results) else ""
	local quick = autoEgg ~= nil
	local slots = {}
	for i, r in results do
		local slot = new("Frame", { Size = UDim2.fromOffset(200, 270), BackgroundTransparency = 1, LayoutOrder = i }, stage)
		local eggView = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(120, 150), BackgroundColor3 = Color3.fromRGB(120, 200, 255), Visible = not milestone }, slot)
		corner(eggView, 60)
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(180, 235, 255), Color3.fromRGB(120, 80, 220)), Rotation = 90 }, eggView)
		new("UIStroke", { Color = WHITE, Thickness = 3 }, eggView)
		local sc = new("UIScale", {}, eggView)
		slots[i] = { slot = slot, egg = eggView, scale = sc, r = r }
	end
	local shakeTime = if quick or milestone then 0.2 else 0.85
	local t0 = os.clock()
	while os.clock() - t0 < shakeTime and token == playing do
		local p = (os.clock() - t0) / shakeTime
		for _, s in slots do
			s.egg.Rotation = math.sin(p * 40) * 14 * p
			s.scale.Scale = 1 + 0.12 * p
		end
		task.wait()
	end
	if token ~= playing then
		return
	end
	local best = 0
	for _, s in slots do
		local color = RARITY[s.r.rarity] or WHITE
		best = math.max(best, Config.RARITY_RANK[s.r.rarity] or 0)
		s.egg:Destroy()
		local glow = rays(s.slot, color)
		task.spawn(function()
			while glow.Parent and token == playing do
				glow.Rotation += 1.2
				task.wait()
			end
		end)
		local burst = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = color }, s.slot)
		corner(burst, 200)
		TweenService:Create(burst, TweenInfo.new(0.35), { Size = UDim2.fromOffset(280, 280), BackgroundTransparency = 1 }):Play()
		local pic = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(180, 180), BackgroundTransparency = 1, ZIndex = 2 }, s.slot)
		PetModels.Portrait(s.r.def, nil, pic)
		local psc = new("UIScale", { Scale = 0.2 }, pic)
		TweenService:Create(psc, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local pet = Config.PETS[s.r.def]
		new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.78), Size = UDim2.fromOffset(200, 30), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = WHITE, TextStrokeTransparency = 0.3, Text = if pet then pet.name else s.r.def, ZIndex = 3 }, s.slot)
		local tag = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.9), Size = UDim2.fromOffset(130, 24), BackgroundColor3 = color, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(20, 20, 30), Text = string.upper(s.r.rarity), ZIndex = 3 }, s.slot)
		corner(tag, 12)
	end
	local rare = best >= (Config.RARITY_RANK.Legendary or 5)
	if rare and banner.Text == "" then
		banner.Text = "LEGENDARY!"
	end
	task.delay(if quick then 0.9 elseif rare or milestone then 3.2 else 2, function()
		if token == playing then
			screen.Enabled = false
		end
	end)
end

dim.Activated:Connect(function()
	playing += 1 -- skip
	screen.Enabled = false
end)

hatchRemote.OnClientEvent:Connect(function(ok: boolean, result: any)
	if not ok then
		if autoEgg then
			autoEgg = nil -- stop on any refusal (not enough Shards, full inventory, too far); nothing was charged
			local c = cards[1]
			if c then
				c.info.Text = if result == "insufficient" then "Auto Hatch stopped: not enough Shards" else "Auto Hatch stopped: " .. tostring(result)
				c.info.TextColor3 = Color3.fromRGB(255, 150, 150)
			end
		end
		return
	end
	showResults(result)
end)
