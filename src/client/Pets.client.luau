--!strict
-- Pet follow visuals. Purely cosmetic and local: each client draws every player's equipped pets from the
-- "Pets" attribute the server sets (comma-separated "def:variant"), so pets cost no server physics.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local PetModels = require(Shared:WaitForChild("PetModels"))

local folder = Instance.new("Folder")
folder.Name = "PetVisuals"
folder.Parent = workspace

type Part_ = { part: BasePart, offset: CFrame, side: number?, tint: number? }
type Drawn = { model: Model, parts: { Part_ }, pos: Vector3, rainbow: boolean }
local drawn: { [Player]: { Drawn } } = {}

local function build(entry: string): Drawn?
	local def, variant = string.match(entry, "^([^:]+):?(.*)$")
	local model = PetModels.Build(def :: string, if variant ~= "" then variant else nil)
	if model == nil then
		return nil
	end
	local pivot = model:GetPivot()
	local parts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local side = p:GetAttribute("Side")
			local tint = p:GetAttribute("Tint")
			table.insert(parts, { part = p, offset = pivot:ToObjectSpace(p.CFrame), side = if type(side) == "number" then side else nil, tint = if type(tint) == "number" then tint else nil })
		end
	end
	model.Parent = folder
	return { model = model, parts = parts, pos = Vector3.zero, rainbow = model:GetAttribute("Rainbow") == true }
end

local function clear(player: Player)
	for _, d in drawn[player] or {} do
		d.model:Destroy()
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
	for _, entry in string.split(attr, ",") do
		if #list < Config.PET_SLOTS.max then
			local d = build(entry)
			if d then
				table.insert(list, d)
			end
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

-- Pets spread in a shallow arc around the owner's sides and back (wider and a second ring when there are
-- many), bob while hovering, hop a little while the owner walks and look around when idle. Cheap: CFrames only.
local function arcSlot(i: number, n: number): Vector3
	local ring = if i <= 6 then 0 else 1
	local inRing = if ring == 0 then math.min(n, 6) else n - 6
	local k = if ring == 0 then i else i - 6
	local spread = math.rad(if inRing <= 1 then 0 else math.min(150, 40 * (inRing - 1)))
	local a = math.rad(180) + (if inRing <= 1 then 0 else -spread / 2 + spread * (k - 1) / (inRing - 1))
	local r = 4.5 + ring * 2.8
	return Vector3.new(math.sin(a) * r, 0, -math.cos(a) * r) -- 180 degrees = straight behind
end

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	local follow = math.min(1, dt * 7)
	for player, list in drawn do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local n = #list
			local moving = root.AssemblyLinearVelocity.Magnitude > 2
			for i, d in list do
				local slot = arcSlot(i, n)
				local hop = if moving then math.abs(math.sin(t * 9 + i)) * 0.6 else 0
				local offset = slot + Vector3.new(0, 0.6 + math.sin(t * 2.5 + i) * 0.25 + hop, 0)
				local target = (root.CFrame * CFrame.new(offset)).Position
				d.pos = if d.pos == Vector3.zero then target else d.pos:Lerp(target, follow)
				-- idle: glance left and right now and then; moving: face the way the owner goes
				local look = if moving then 0 else math.sin(t * 0.7 + i * 1.7) * 0.6
				local cf = CFrame.lookAlong(d.pos, root.CFrame.LookVector) * CFrame.Angles(0, look, 0)
				local hue = if d.rainbow then (t * 0.25 + i * 0.1) % 1 else nil
				for _, p in d.parts do
					if p.side then
						local flap = math.sin(t * 14 + i) * 0.6
						p.part.CFrame = cf * p.offset * CFrame.Angles(0, 0, p.side * flap)
					else
						p.part.CFrame = cf * p.offset
					end
					if hue and p.tint then -- soft iridescent shimmer, not full neon
						p.part.Color = Color3.fromHSV((hue + p.tint * 0.13) % 1, 0.45, 1)
					end
				end
			end
		end
	end
end)
