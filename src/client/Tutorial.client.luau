--!strict
-- Opening tutorial: a small guide card at the top-left that follows the server's "Tutorial" step.
--   0  Press PULSE once           -> the server grants and equips the starter pet (shown like a hatch)
--   1  Enter the Crystal Cavern portal
--   2  Collect 10 Shards worth of shard nodes (10 nodes)
--   3  done (the card disappears)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))

local STEPS = {
	[0] = { title = "Welcome to Echo Haven!", text = "Press E (or the PULSE button) to send out your first PULSE." },
	[1] = { title = "Your first companion!", text = "Now walk north to the portals and enter the Crystal Cavern." },
	[2] = { title = "Farm your first Shards", text = string.format("PULSE to reveal shard nodes, then walk close to collect %d of them.", Config.TUTORIAL.collectTarget) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "TutorialGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
local card = Instance.new("Frame")
card.Position = UDim2.fromOffset(150, 70)
card.Size = UDim2.fromOffset(330, 92)
card.BackgroundColor3 = Color3.fromRGB(18, 22, 40)
card.BackgroundTransparency = 0.1
card.Visible = false
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(110, 220, 255)
stroke.Thickness = 2
stroke.Parent = card
local step = Instance.new("TextLabel")
step.Position = UDim2.fromOffset(12, 6)
step.Size = UDim2.new(1, -24, 0, 16)
step.BackgroundTransparency = 1
step.Font = Enum.Font.GothamBold
step.TextScaled = true
step.TextXAlignment = Enum.TextXAlignment.Left
step.TextColor3 = Color3.fromRGB(110, 220, 255)
step.Parent = card
local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(12, 22)
title.Size = UDim2.new(1, -24, 0, 26)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.TextScaled = true
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.Parent = card
local body = Instance.new("TextLabel")
body.Position = UDim2.fromOffset(12, 50)
body.Size = UDim2.new(1, -24, 0, 36)
body.BackgroundTransparency = 1
body.Font = Enum.Font.Gotham
body.TextSize = 15
body.TextWrapped = true
body.TextXAlignment = Enum.TextXAlignment.Left
body.TextYAlignment = Enum.TextYAlignment.Top
body.TextColor3 = Color3.fromRGB(210, 215, 240)
body.Parent = card
card.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function refresh()
	local s = player:GetAttribute("Tutorial")
	local info = if type(s) == "number" then STEPS[s] else nil
	card.Visible = info ~= nil
	if info then
		step.Text = string.format("TUTORIAL  %d/%d", (s :: number) + 1, Config.TUTORIAL.steps)
		title.Text = info.title
		body.Text = info.text
		card.Size = UDim2.fromOffset(350, 98)
		TweenService:Create(card, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(330, 92) }):Play()
	end
end
player:GetAttributeChangedSignal("Tutorial"):Connect(refresh)
refresh()
