--!strict
-- Relic signals on the client. When the server reveals a Relic to this player (by PULSE or by a Detection
-- pet), its model appears with a light beam, a name tag and a "Collect" prompt. Collecting is deliberate:
-- holding the prompt asks the server, which checks reveal, distance and strength before granting it.
-- Also shows short notices: discoveries, results and why a pickup failed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local NodeModels = require(Shared:WaitForChild("NodeModels"))
local relicRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Relic") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui")

local RARITY = {
	Uncommon = Color3.fromRGB(90, 220, 120),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(180, 100, 255),
	Legendary = Color3.fromRGB(255, 120, 210),
}

local folder = Instance.new("Folder")
folder.Name = "RelicSignalVisuals"
folder.Parent = workspace

-- Notice: one small line under the Shard counter (never in the middle of the screen).
local gui = Instance.new("ScreenGui")
gui.Name = "RelicNotice"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
local notice = Instance.new("TextLabel")
notice.AnchorPoint = Vector2.new(0.5, 0)
notice.Position = UDim2.new(0.5, 0, 0, 60)
notice.Size = UDim2.fromOffset(440, 34)
notice.BackgroundColor3 = Color3.fromRGB(18, 20, 34)
notice.BackgroundTransparency = 0.15
notice.Font = Enum.Font.GothamBold
notice.TextScaled = true
notice.TextColor3 = Color3.new(1, 1, 1)
notice.Visible = false
Instance.new("UICorner", notice).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke")
stroke.Thickness = 2
stroke.Parent = notice
local pad = Instance.new("UIPadding")
pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 5), UDim.new(0, 5), UDim.new(0, 10), UDim.new(0, 10)
pad.Parent = notice
notice.Parent = gui
gui.Parent = playerGui
local noticeToken = 0
local function say(text: string, color: Color3)
	notice.Text = text
	stroke.Color = color
	notice.Visible = true
	noticeToken += 1
	local token = noticeToken
	notice.Size = UDim2.fromOffset(470, 38)
	TweenService:Create(notice, TweenInfo.new(0.2), { Size = UDim2.fromOffset(440, 34) }):Play()
	task.delay(3.5, function()
		if token == noticeToken then
			notice.Visible = false
		end
	end)
end

type Shown = { model: Model, beam: Part, base: CFrame, untilT: number }
local shown: { [string]: Shown } = {}

local function remove(id: string)
	local s = shown[id]
	if s then
		shown[id] = nil
		s.model:Destroy()
		s.beam:Destroy()
	end
end

local function show(id: string, relicId: string, pos: Vector3, seconds: number, how: string)
	local relic = Config.RELICS[relicId]
	if relic == nil then
		return
	end
	local color = RARITY[relic.rarity] or Color3.new(1, 1, 1)
	if shown[id] then
		shown[id].untilT = os.clock() + seconds
		return
	end
	local model = NodeModels.BuildRelic(relicId)
	if model == nil then
		return
	end
	model:ScaleTo(1.4)
	local base = CFrame.new(pos + Vector3.new(0, 0.8, 0))
	model:PivotTo(base)
	model.Parent = folder
	-- a tall soft beam so the Relic can be found from a distance
	local beam = Instance.new("Part")
	beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = true, false, false, false, false
	beam.Shape = Enum.PartType.Cylinder
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.75
	beam.Size = Vector3.new(60, 1.2, 1.2)
	beam.CFrame = CFrame.new(pos + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
	beam.Parent = folder
	local core = model.PrimaryPart :: BasePart
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(200, 44)
	tag.StudsOffset = Vector3.new(0, 3.2, 0)
	tag.AlwaysOnTop = true
	tag.MaxDistance = 120
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 0.6)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBlack
	name.TextScaled = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextStrokeTransparency = 0.3
	name.Text = relic.name
	name.Parent = tag
	local rarity = Instance.new("TextLabel")
	rarity.Position = UDim2.fromScale(0, 0.6)
	rarity.Size = UDim2.fromScale(1, 0.4)
	rarity.BackgroundTransparency = 1
	rarity.Font = Enum.Font.GothamBold
	rarity.TextScaled = true
	rarity.TextColor3 = color
	rarity.TextStrokeTransparency = 0.4
	rarity.Text = string.upper(relic.rarity) .. " RELIC"
	rarity.Parent = tag
	tag.Parent = core
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Collect Relic"
	prompt.ObjectText = relic.name
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = Config.RELIC_SIGNALS.pickupReach
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(function()
		relicRemote:FireServer("collect", id)
	end)
	prompt.Parent = core
	shown[id] = { model = model, beam = beam, base = base, untilT = os.clock() + seconds }
	if how == "pet" then
		say(string.format("Your pet sensed a %s Relic: %s!", relic.rarity, relic.name), color)
	else
		say(string.format("%s Relic signal: %s! Walk over to collect it.", relic.rarity, relic.name), color)
	end
end

relicRemote.OnClientEvent:Connect(function(event: string, id: string, a: any, b: any, c: any, d: any)
	if event == "reveal" then
		show(id, a, b, c, d)
	elseif event == "collected" then
		local relic = Config.RELICS[a]
		local s = shown[id]
		if s and relic then
			local burst = Instance.new("Part")
			burst.Anchored, burst.CanCollide, burst.CanQuery, burst.CastShadow = true, false, false, false
			burst.Shape = Enum.PartType.Ball
			burst.Material = Enum.Material.Neon
			burst.Color = RARITY[relic.rarity] or Color3.new(1, 1, 1)
			burst.Size = Vector3.one * 2
			burst.Position = s.base.Position
			burst.Parent = folder
			TweenService:Create(burst, TweenInfo.new(0.5), { Size = Vector3.one * 14, Transparency = 1 }):Play()
			task.delay(0.6, burst.Destroy, burst)
		end
		remove(id)
		if relic then
			say(string.format("Collected %s! (GOALS > RELICS)", relic.name), RARITY[relic.rarity] or Color3.new(1, 1, 1))
		end
	elseif event == "gone" then
		remove(id)
	elseif event == "too_hard" then
		say(string.format("This Relic needs Strength %s (you have %s).", tostring(a), tostring(b)), Color3.fromRGB(255, 110, 110))
	elseif event == "too_far" then
		say("Get a little closer to collect it.", Color3.fromRGB(255, 200, 120))
	elseif event == "zone_locked" then
		say("Unlock this zone first.", Color3.fromRGB(255, 110, 110))
	end
end)

-- Float, spin and expire.
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for id, s in shown do
		if now >= s.untilT then
			remove(id)
		else
			s.model:PivotTo(s.base * CFrame.new(0, math.sin(now * 2) * 0.4, 0) * CFrame.Angles(0, now * 0.8, 0))
		end
	end
end)
