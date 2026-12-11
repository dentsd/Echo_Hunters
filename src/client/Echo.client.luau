--!strict
-- Echo Hunters client: PULSE input, reveal wave, pickup ring, magnet-collect effect, "too hard" notices
-- and the Auto PULSE / Auto Pickup toggles. Visual only: the server reveals, collects and pays.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local pulseRemote = remotes:WaitForChild("Pulse") :: RemoteEvent
local collectRemote = remotes:WaitForChild("Collect") :: RemoteEvent
local shopRemote = remotes:WaitForChild("Shop") :: RemoteEvent
local relicFolder = workspace:WaitForChild("Relics")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local RelicModels = require(Shared:WaitForChild("RelicModels"))

local CYAN = Color3.fromRGB(110, 220, 255)
local GOLD = Color3.fromRGB(255, 220, 110)
local RARE_RANK = 3 -- Rare and above get a bigger collect effect

local gui = Instance.new("ScreenGui")
gui.Name = "PulseGui"
gui.ResetOnSpawn = false

local function round(inst: Instance, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = inst
end

local button = Instance.new("TextButton")
button.Name = "PulseButton"
button.Text = "PULSE"
button.Font = Enum.Font.GothamBlack
button.TextScaled = true
button.TextColor3 = Color3.new(1, 1, 1)
button.BackgroundColor3 = Color3.fromRGB(40, 130, 210)
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -24, 1, -150)
button.Size = UDim2.fromOffset(110, 110)
round(button, 1)
local stroke = Instance.new("UIStroke")
stroke.Color, stroke.Thickness = CYAN, 3
stroke.Parent = button
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
pad.Parent = button
button.Parent = gui

-- Auto toggles stacked above the PULSE button; shown once the tree node is bought.
local function toggle(name: string, text: string, y: number): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AnchorPoint = Vector2.new(1, 1)
	b.Position = UDim2.new(1, -24, 1, y)
	b.Size = UDim2.fromOffset(110, 36)
	b.Visible = false
	round(b, 0.3)
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom, p.PaddingLeft, p.PaddingRight = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6)
	p.Parent = b
	b.Parent = gui
	return b
end
local autoPulse = toggle("AutoPulse", "AUTO PULSE", -270)
local autoPickup = toggle("AutoPickup", "AUTO PICKUP", -312)

local function refreshToggles()
	local function paint(b: TextButton, unlocked: any, on: any, label: string)
		b.Visible = unlocked == true
		b.Text = label .. (if on then ": ON" else ": OFF")
		b.BackgroundColor3 = if on then Color3.fromRGB(60, 170, 110) else Color3.fromRGB(70, 72, 95)
	end
	paint(autoPulse, player:GetAttribute("AutoPulseUnlocked"), player:GetAttribute("AutoPulseOn"), "AUTO PULSE")
	paint(autoPickup, player:GetAttribute("AutoPickupUnlocked"), player:GetAttribute("AutoPickupOn"), "AUTO PICKUP")
end
autoPulse.Activated:Connect(function()
	shopRemote:FireServer("setting", "autoPulse", not player:GetAttribute("AutoPulseOn"))
end)
autoPickup.Activated:Connect(function()
	shopRemote:FireServer("setting", "autoPickup", not player:GetAttribute("AutoPickupOn"))
end)
player.AttributeChanged:Connect(function(name)
	if string.find(name, "^Auto") then
		refreshToggles()
	end
end)
refreshToggles()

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

local function tween(inst: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function fxPart(shape: Enum.PartType, color: Color3): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	return p
end

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- Reveal wave: a bright leading edge plus a faint fill; the pickup ring flashes at its own radius.
local function pulseWave(radius: number, pickup: number)
	local r = root()
	if r == nil then
		return
	end
	local base = CFrame.new(r.Position.X, 0.3, r.Position.Z) * UPRIGHT
	local edge = fxPart(Enum.PartType.Cylinder, CYAN)
	edge.Transparency = 0.15
	edge.Size = Vector3.new(0.2, 2, 2)
	edge.CFrame = base
	edge.Parent = workspace
	tween(edge, 0.55, { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 1 })
	local fill = fxPart(Enum.PartType.Cylinder, Color3.fromRGB(60, 140, 255))
	fill.Transparency = 0.7
	fill.Size = Vector3.new(0.1, 2, 2)
	fill.CFrame = base * CFrame.new(-0.05, 0, 0)
	fill.Parent = workspace
	tween(fill, 0.7, { Size = Vector3.new(0.1, radius * 2, radius * 2), Transparency = 1 })
	local ring = fxPart(Enum.PartType.Cylinder, GOLD)
	ring.Transparency = 0.55
	ring.Size = Vector3.new(0.15, pickup * 2, pickup * 2)
	ring.CFrame = base * CFrame.new(0.05, 0, 0)
	ring.Parent = workspace
	tween(ring, 0.8, { Transparency = 1 })
	task.delay(0.85, function()
		edge:Destroy()
		fill:Destroy()
		ring:Destroy()
	end)
end

type Visual = { model: Model, base: CFrame, born: number, untilT: number, spin: { { part: BasePart, offset: CFrame } } }
local visuals: { [string]: Visual } = {}
local relicFx = Instance.new("Folder")
relicFx.Name = "RelicVisuals"
relicFx.Parent = workspace

local function dropVisual(id: string)
	local v = visuals[id]
	if v then
		visuals[id] = nil
		v.model:Destroy()
	end
end

pulseRemote.OnClientEvent:Connect(function(radius: number, hits: { string }, seconds: number, pickup: number?, types: { [string]: string }?)
	pulseWave(radius, pickup or 10)
	local now = os.clock()
	for _, id in hits do
		local anchor = relicFolder:FindFirstChild(id) :: BasePart?
		local relicId = if types then types[id] else nil
		if anchor and relicId then
			local v = visuals[id]
			if v then
				v.untilT = now + seconds -- re-revealed: just extend it
			else
				local model = RelicModels.Build(relicId)
				if model then
					local pivot = model:GetPivot()
					local spin = {}
					for _, p in model:GetDescendants() do
						if p:IsA("BasePart") and p.Name == "Spin" then
							table.insert(spin, { part = p, offset = pivot:ToObjectSpace(p.CFrame) })
						end
					end
					local base = CFrame.new(anchor.Position) * CFrame.Angles(0, math.random() * 6.28, 0)
					model:PivotTo(base)
					model:ScaleTo(0.2)
					model.Parent = relicFx
					visuals[id] = { model = model, base = base, born = now, untilT = now + seconds, spin = spin }
				end
			end
		end
	end
end)

local function popup(pos: Vector3, text: string, color: Color3, big: boolean?)
	local anchor = Instance.new("Part")
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos
	local bb = Instance.new("BillboardGui")
	bb.Size = if big then UDim2.fromOffset(220, 64) else UDim2.fromOffset(140, 42)
	bb.AlwaysOnTop = true
	bb.StudsOffset = Vector3.new(0, 2, 0)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.3
	label.Parent = bb
	bb.Parent = anchor
	anchor.Parent = workspace
	tween(bb, 1, { StudsOffset = Vector3.new(0, 5, 0) })
	tween(label, 1, { TextTransparency = 1, TextStrokeTransparency = 1 })
	task.delay(1.1, anchor.Destroy, anchor)
end

-- Magnet effect: a glowing copy of the relic flies into the player, then the reward pops.
local function magnet(id: string, from: Vector3, color: Color3, size: number, gained: number, rare: boolean)
	local v = visuals[id]
	visuals[id] = nil -- the magnet takes over this model
	local orb: Instance
	if v then
		orb = v.model
	else
		local ball = fxPart(Enum.PartType.Ball, color)
		ball.Size = Vector3.one * size
		ball.Position = from
		ball.Parent = workspace
		orb = ball
	end
	local start = os.clock()
	local DURATION = 0.35
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local r = root()
		local t = math.min(1, (os.clock() - start) / DURATION)
		if r == nil or t >= 1 then
			conn:Disconnect()
			orb:Destroy()
			if r then
				popup(r.Position + Vector3.new(0, 2, 0), "+" .. gained, if rare then GOLD else color, rare)
			end
			return
		end
		local target = r.Position + Vector3.new(0, 1, 0)
		local arc = Vector3.new(0, math.sin(t * math.pi) * 3, 0)
		local p = from:Lerp(target, t * t) + arc
		if orb:IsA("Model") then
			orb:PivotTo(CFrame.new(p))
			orb:ScaleTo(math.max(0.15, 1 - 0.8 * t))
		elseif orb:IsA("BasePart") then
			orb.Position = p
			orb.Size = Vector3.one * size * (1 - 0.6 * t)
		end
	end)
	if rare then
		local flash = fxPart(Enum.PartType.Ball, GOLD)
		flash.Size = Vector3.one * 2
		flash.Position = from
		flash.Parent = workspace
		tween(flash, 0.45, { Size = Vector3.one * 10, Transparency = 1 })
		task.delay(0.5, flash.Destroy, flash)
	end
end

local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 }

collectRemote.OnClientEvent:Connect(function(id: string, gained: number?, extra: any, a: any, b: any)
	if gained then
		local relic = if type(a) == "string" then Config.RELICS[a] else nil
		local color = if relic then Color3.fromRGB(relic.color[1], relic.color[2], relic.color[3]) else GOLD
		local rare = relic ~= nil and (RANK[relic.rarity] or 0) >= RARE_RANK
		magnet(id, extra :: Vector3, color, if rare then 2.2 else 1.4, gained, rare)
	elseif extra == "too_hard" then
		-- a short note on the relic itself (no screen-centre box): what it needs and what you have
		local p = relicFolder:FindFirstChild(id) :: BasePart?
		if p then
			popup(p.Position, string.format("Needs Strength %s (you: %s)", tostring(a), tostring(b)), Color3.fromRGB(255, 110, 110))
		end
	end
end)

-- Revealed relics: pop in, bob and spin; vanish when the reveal ends or the anchor is gone.
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for id, v in visuals do
		local anchor = relicFolder:FindFirstChild(id)
		if anchor == nil or now >= v.untilT then
			dropVisual(id)
		else
			local age = now - v.born
			local bob = CFrame.new(0, math.sin(now * 2 + v.born) * 0.35, 0) * CFrame.Angles(0, now * 0.6, 0)
			v.model:PivotTo(v.base * bob)
			if age < 0.3 then
				v.model:ScaleTo(0.2 + 0.8 * (age / 0.3))
			elseif age < 0.35 then
				v.model:ScaleTo(1)
			end
			local cf = v.model:GetPivot()
			for i, sp in v.spin do
				sp.part.CFrame = cf * sp.offset * CFrame.Angles(now * (1 + i * 0.4), 0, 0)
			end
		end
	end
end)
