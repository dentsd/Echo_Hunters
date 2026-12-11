--!strict
-- Portals are the only way to unlock and travel between zones (no menu).
-- Each portal shows a sign: destination, what it needs (ticked when met) and the price.
-- The prompt says Travel / Unlock / Locked; unlocking buys through the server, then travels on success.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
local travelRemote = remotes:WaitForChild("Travel") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui")

type Sign = { prompt: ProximityPrompt, zone: string, title: TextLabel, lines: TextLabel, disc: BasePart }
local signs: { Sign } = {}

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end

-- The hub is not a farming zone, so it is not in Config.ZONES; portals back to it are always open.
local function zoneInfo(id: string): any
	return if id == Config.HUB.id then Config.HUB else Config.ZONES[id]
end

local function status(zoneId: string): (string, string)
	local z = zoneInfo(zoneId)
	local unlock = z.unlock
	if unlock == nil or player:GetAttribute("Zone_" .. zoneId) then
		return "open", "Ready to travel"
	end
	local need = Config.NODES[unlock.requires]
	local found = (player:GetAttribute("Found_" .. unlock.requires) or 0) > 0
	local shards = player:GetAttribute("Shards") or 0
	local lines = string.format(
		"%s Discover a %s\n%s ◆ %d Shards",
		if found then "✅" else "❌",
		need.name,
		if shards >= unlock.cost then "✅" else "❌",
		unlock.cost
	)
	return if found and shards >= unlock.cost then "buyable" else "locked", lines
end

local function refresh()
	for _, s in signs do
		local st, lines = status(s.zone)
		s.lines.Text = lines
		local z = zoneInfo(s.zone)
		if st == "open" then
			s.prompt.ActionText = "Travel"
			s.title.Text = "➜ " .. z.name
		elseif st == "buyable" then
			s.prompt.ActionText = string.format("Unlock ◆%d", (z.unlock :: any).cost)
			s.title.Text = "🔒 " .. z.name
		else
			s.prompt.ActionText = "Locked"
			s.title.Text = "🔒 " .. z.name
		end
		s.prompt.ObjectText = z.name
		s.disc.Transparency = if st == "open" then 0.3 else 0.65
	end
end

local function addSign(prompt: ProximityPrompt)
	local zoneId = prompt:GetAttribute("ZoneGate")
	local disc = prompt.Parent
	if type(zoneId) ~= "string" or zoneInfo(zoneId) == nil or not (disc and disc:IsA("BasePart")) then
		return
	end
	local bb = new("BillboardGui", {
		Name = "PortalSign",
		Adornee = disc,
		Size = UDim2.fromOffset(260, 96),
		StudsOffset = Vector3.new(0, 11.5, 0),
		MaxDistance = 70,
		AlwaysOnTop = true,
		ResetOnSpawn = false,
	}, playerGui)
	local frame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 20, 34), BackgroundTransparency = 0.15 }, bb)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, frame)
	new("UIStroke", { Color = disc.Color, Thickness = 2 }, frame)
	local title = new("TextLabel", {
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.new(1, -16, 0, 34),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = Color3.new(1, 1, 1),
	}, frame)
	local lines = new("TextLabel", {
		Position = UDim2.fromOffset(8, 40),
		Size = UDim2.new(1, -16, 0, 50),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(210, 220, 245),
	}, frame)
	table.insert(signs, { prompt = prompt, zone = zoneId, title = title, lines = lines, disc = disc })
	refresh()
end

for _, d in workspace:GetDescendants() do
	if d:IsA("ProximityPrompt") and d:GetAttribute("ZoneGate") then
		addSign(d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		task.defer(function()
			if d:GetAttribute("ZoneGate") then
				addSign(d)
			end
		end)
	end
end)

player.AttributeChanged:Connect(function(name)
	if name == "Shards" or string.find(name, "^Zone_") or string.find(name, "^Found_") then
		refresh()
	end
end)

-- Waiting for an unlock to be confirmed, so we can step through right after.
local pendingUnlock: string? = nil

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local zoneId = prompt:GetAttribute("ZoneGate")
	if type(zoneId) ~= "string" then
		return
	end
	local st = status(zoneId)
	if st == "open" then
		travelRemote:FireServer(zoneId)
	elseif st == "buyable" then
		pendingUnlock = zoneId
		shopRemote:FireServer("zone", zoneId)
	else
		-- not yet: shake the sign so the requirements get noticed
		for _, s in signs do
			if s.prompt == prompt then
				local frame = (s.title.Parent :: Frame)
				for i = 1, 4 do
					frame.Position = UDim2.fromOffset(if i % 2 == 0 then 6 else -6, 0)
					task.wait(0.05)
				end
				frame.Position = UDim2.fromOffset(0, 0)
			end
		end
	end
end)

player.AttributeChanged:Connect(function(name)
	local z = pendingUnlock
	if z and name == "Zone_" .. z and player:GetAttribute(name) then
		pendingUnlock = nil
		travelRemote:FireServer(z)
	end
end)

-- Arrival flash so a teleport doesn't feel like a glitch.
local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50 }, new("ScreenGui", { Name = "TravelFlash", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 30 }, playerGui))
local arrival = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.18),
	Size = UDim2.fromOffset(460, 54),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 0.4,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
	ZIndex = 51,
}, flash.Parent)
player:GetAttributeChangedSignal("Zone"):Connect(function()
	local z = zoneInfo(player:GetAttribute("Zone") :: string)
	flash.BackgroundTransparency = 0.2
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	if z then
		arrival.Text = z.name
		arrival.TextTransparency, arrival.TextStrokeTransparency = 0, 0.4
		task.delay(1.5, function()
			TweenService:Create(arrival, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end)
	end
end)

-- Slowly swirl the portal surfaces (cheap: a handful of parts).
RunService.RenderStepped:Connect(function(dt)
	for _, s in signs do
		s.disc.CFrame = s.disc.CFrame * CFrame.Angles(dt * 0.8, 0, 0)
	end
end)
