--!strict
-- Echo Hunters M3 client: pulse input, pulse ring, reveal glow, auto-collect and pickup feedback.
-- Visual only; the server decides every reveal and reward.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local pulseRemote = remotes:WaitForChild("Pulse") :: RemoteEvent
local collectRemote = remotes:WaitForChild("Collect") :: RemoteEvent
local relicFolder = workspace:WaitForChild("Relics")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))

local COLLECT_REACH = Config.PULSE.collectReach - 1 -- a little inside the server's reach so requests don't bounce
local RETRY_SECONDS = 0.6

-- Touch button for phones; keyboard and gamepad bind to the same action.
local gui = Instance.new("ScreenGui")
gui.Name = "PulseGui"
gui.ResetOnSpawn = false
local button = Instance.new("TextButton")
button.Name = "PulseButton"
button.Text = "PULSE"
button.Font = Enum.Font.GothamBold
button.TextScaled = true
button.TextColor3 = Color3.new(1, 1, 1)
button.BackgroundColor3 = Color3.fromRGB(60, 140, 220)
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -24, 1, -150)
button.Size = UDim2.fromOffset(110, 110)
Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
button.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local context = Instance.new("InputContext")
context.Name = "EchoContext"
local action = Instance.new("InputAction")
action.Name = "Pulse"
action.Parent = context
for _, key in { Enum.KeyCode.E, Enum.KeyCode.ButtonX } do
	local b = Instance.new("InputBinding")
	b.KeyCode = key
	b.Parent = action
end
local touch = Instance.new("InputBinding")
touch.UIButton = button
touch.Parent = action
context.Parent = player.PlayerScripts

action.Pressed:Connect(function()
	pulseRemote:FireServer()
end)

local function root(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function fade(inst: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function pulseRing(radius: number)
	local r = root()
	if r == nil then
		return
	end
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(120, 200, 255)
	ring.Transparency = 0.3
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(r.Position.X, 0.4, r.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	fade(ring, 0.6, { Size = Vector3.new(0.3, radius * 2, radius * 2), Transparency = 1 })
	task.delay(0.7, ring.Destroy, ring)
end

local revealedUntil: { [string]: number } = {}
local lastAsk: { [string]: number } = {}

pulseRemote.OnClientEvent:Connect(function(radius: number, hits: { string }, seconds: number)
	pulseRing(radius)
	local untilT = os.clock() + seconds
	for _, id in hits do
		local p = relicFolder:FindFirstChild(id) :: BasePart?
		if p then
			revealedUntil[id] = untilT
			fade(p, 0.3, { Transparency = 0 }) -- also overrides a fade-out still running from an expired reveal
			if p:FindFirstChildOfClass("Highlight") == nil then
				-- outline so relics read apart from the decorative crystals (pulse radius keeps this under the 31-highlight cap)
				local hl = Instance.new("Highlight")
				hl.FillTransparency = 1
				hl.OutlineColor = Color3.new(1, 1, 1)
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Parent = p
			end
		end
	end
end)

local function popup(pos: Vector3, text: string, color: Color3)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(160, 50)
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, 2, 0)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Parent = bb
	bb.Parent = anchor
	anchor.Parent = workspace
	fade(bb, 1, { StudsOffset = Vector3.new(0, 5, 0) })
	fade(label, 1, { TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(1.1, anchor.Destroy, anchor)
end

local function burst(pos: Vector3, color: Color3)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Material = Enum.Material.Neon
	ball.Color = color
	ball.Size = Vector3.one * 1.5
	ball.Position = pos
	ball.Parent = workspace
	fade(ball, 0.4, { Size = Vector3.one * 7, Transparency = 1 })
	task.delay(0.5, ball.Destroy, ball)
end

collectRemote.OnClientEvent:Connect(function(id: string, gained: number?, extra: any)
	if gained then
		revealedUntil[id], lastAsk[id] = nil, nil
		local relicColor = Color3.fromRGB(255, 230, 120)
		burst(extra :: Vector3, relicColor)
		popup(extra :: Vector3, "+" .. gained, relicColor)
	else
		local p = relicFolder:FindFirstChild(id) :: BasePart?
		if p and extra == "too_hard" then
			lastAsk[id] = os.clock() + 2.4 -- don't re-ask (and re-popup) for 3 s
			popup(p.Position, "Too hard!", Color3.fromRGB(255, 90, 90))
		end
	end
end)

-- Hide expired reveals and ask the server for any revealed relic in reach.
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local r = root()
	for id, untilT in revealedUntil do
		local p = relicFolder:FindFirstChild(id) :: BasePart?
		if p == nil then
			revealedUntil[id], lastAsk[id] = nil, nil
		elseif now >= untilT then
			revealedUntil[id], lastAsk[id] = nil, nil
			fade(p, 0.5, { Transparency = 1 })
			local hl = p:FindFirstChildOfClass("Highlight")
			if hl then
				hl:Destroy()
			end
		elseif r and (now - (lastAsk[id] or 0)) > RETRY_SECONDS then
			local d = Vector3.new(p.Position.X - r.Position.X, 0, p.Position.Z - r.Position.Z).Magnitude
			if d <= COLLECT_REACH then
				lastAsk[id] = now
				collectRemote:FireServer(id)
			end
		end
	end
end)
