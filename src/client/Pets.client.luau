--!strict
-- Pet follow visuals. Purely cosmetic and local: each client draws every player's equipped pets from the
-- "Pets" attribute the server sets (comma-separated pet types), so pets cost no server physics or replication.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("EchoConfig"))

local folder = Instance.new("Folder")
folder.Name = "PetVisuals"
folder.Parent = workspace

type Drawn = { body: BasePart, wings: { BasePart }, eyes: { BasePart }, pos: Vector3 }
local drawn: { [Player]: { Drawn } } = {}

local function build(def: string): Drawn?
	local pet = Config.PETS[def]
	if pet == nil then
		return nil
	end
	local look = pet.look
	local color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
	local material = (Enum.Material :: any)[look.material] or Enum.Material.SmoothPlastic
	local body = Instance.new("Part")
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(1.3, 1.3, 1.3)
	body.Color, body.Material = color, material
	body.Anchored, body.CanCollide, body.CanQuery, body.CanTouch, body.CastShadow = true, false, false, false, false
	local wings = {}
	if look.wings then
		for side = -1, 1, 2 do
			local w = Instance.new("Part")
			w.Size = Vector3.new(1.1, 0.1, 0.7)
			w.Color, w.Material = color, Enum.Material.Neon
			w.Transparency = 0.25
			w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
			w:SetAttribute("Side", side)
			w.Parent = body
			table.insert(wings, w)
		end
	end
	if look.glow then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 8, 1
		light.Parent = body
	end
	-- two dark eyes so pets read as creatures
	local eyes = {}
	for side = -1, 1, 2 do
		local eye = Instance.new("Part")
		eye.Shape = Enum.PartType.Ball
		eye.Size = Vector3.new(0.25, 0.25, 0.25)
		eye.Color = Color3.fromRGB(20, 20, 30)
		eye.Anchored, eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.CastShadow = true, false, false, false, false
		eye:SetAttribute("Side", side)
		eye.Parent = body
		table.insert(eyes, eye)
	end
	body.Parent = folder
	return { body = body, wings = wings, eyes = eyes, pos = Vector3.zero }
end

local function clear(player: Player)
	for _, d in drawn[player] or {} do
		d.body:Destroy()
	end
	drawn[player] = nil
end

local function refresh(player: Player)
	clear(player)
	local attr = player:GetAttribute("Pets")
	if type(attr) ~= "string" or attr == "" then
		return
	end
	local list = {}
	for _, def in string.split(attr, ",") do
		local d = build(def)
		if d and #list < Config.PET_SLOTS.max then
			table.insert(list, d)
		end
	end
	drawn[player] = list
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Pets"):Connect(function()
		refresh(player)
	end)
	refresh(player)
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(clear)
for _, p in Players:GetPlayers() do
	watch(p)
end

-- Pets trail in an arc behind their owner, bobbing and flapping.
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local follow = math.min(1, dt * 8)
	for player, list in drawn do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local n = #list
			for i, d in list do
				local spread = if n > 1 then (i - 1) / (n - 1) - 0.5 else 0
				local row = math.floor((i - 1) / 5)
				local offset = Vector3.new(spread * math.min(n, 5) * 2.2, 1 + math.sin(t * 3 + i) * 0.3, 4 + row * 2.5)
				local target = (root.CFrame * CFrame.new(offset)).Position
				d.pos = if d.pos == Vector3.zero then target else d.pos:Lerp(target, follow)
				local cf = CFrame.lookAlong(d.pos, root.CFrame.LookVector)
				d.body.CFrame = cf
				for _, w in d.wings do
					local side = w:GetAttribute("Side") :: number
					local flap = math.sin(t * 14 + i) * 0.6
					w.CFrame = cf * CFrame.new(side * 0.8, 0.2, 0) * CFrame.Angles(0, 0, side * flap)
				end
				for _, eye in d.eyes do
					local side = eye:GetAttribute("Side") :: number
					eye.CFrame = cf * CFrame.new(side * 0.3, 0.2, -0.58)
				end
			end
		end
	end
end)
