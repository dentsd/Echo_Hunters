--!strict
-- Echo Haven: the hub where everyone spawns. A round plaza with a crystal monument, four paths, the
-- station buildings (Golden / Rainbow / Crafting / Scanner Workshop), the Cavern egg and the world portals.
-- Stations carry a ProximityPrompt with attribute Station = key; the client opens that station's panel,
-- and the server checks the player stands there before any station action.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.EchoConfig)
local Props = require(ReplicatedStorage.Shared.Props)

local O = Vector3.new(Config.HUB.origin[1], Config.HUB.origin[2], Config.HUB.origin[3])
local STONE = Color3.fromRGB(150, 140, 160)
local STONE_DARK = Color3.fromRGB(96, 90, 110)
local GRASS = Color3.fromRGB(78, 140, 88)
local GOLD = Color3.fromRGB(255, 200, 70)

local hub = Instance.new("Model")
hub.Name = Config.HUB.id

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent or hub
	return p
end
local UP = CFrame.Angles(0, 0, math.rad(90)) -- cylinders stand up
local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(O.X + x, O.Y + y, O.Z + z)
end
local function light(p: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, range, brightness
	l.Parent = p
end

-- Ground: grass disc, stone plaza, inner ring, four paths, low wall around the edge.
part("Grass", Vector3.new(4, 190, 190), at(0, -2, 0) * UP, GRASS, Enum.Material.Grass, Enum.PartType.Cylinder)
part("Plaza", Vector3.new(1, 64, 64), at(0, 0.05, 0) * UP, STONE, Enum.Material.Cobblestone, Enum.PartType.Cylinder)
part("Ring", Vector3.new(1.1, 30, 30), at(0, 0.1, 0) * UP, STONE_DARK, Enum.Material.Slate, Enum.PartType.Cylinder)
for i = 0, 3 do
	local a = i * math.pi / 2
	part("Path", Vector3.new(10, 1, 60), at(math.sin(a) * 50, 0.05, math.cos(a) * 50) * CFrame.Angles(0, a, 0), STONE, Enum.Material.Cobblestone)
end
for i = 1, 36 do
	local a = (i / 36) * math.pi * 2
	local wall = part("Wall", Vector3.new(16, 5 + (i % 3), 4), at(math.cos(a) * 93, 2, math.sin(a) * 93) * CFrame.Angles(0, -a + math.pi / 2, 0), STONE_DARK, Enum.Material.Slate)
	wall.Name = "Wall"
end

-- Monument: the Echo Spire, a stone base with a floating crystal and a slow glow.
part("SpireBase", Vector3.new(3, 12, 12), at(0, 1.5, 0) * UP, STONE_DARK, Enum.Material.Slate, Enum.PartType.Cylinder)
part("SpireStep", Vector3.new(2, 8, 8), at(0, 4, 0) * UP, STONE, Enum.Material.Slate, Enum.PartType.Cylinder)
local crystal = part("SpireCrystal", Vector3.new(3, 9, 3), at(0, 12, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(110, 220, 255), Enum.Material.Neon)
light(crystal, Color3.fromRGB(110, 220, 255), 36, 2)
local halo = part("SpireHalo", Vector3.new(0.4, 8, 8), at(0, 12, 0) * UP, Color3.fromRGB(200, 240, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
halo.Transparency, halo.CanCollide = 0.5, false

-- Spawn: a real SpawnLocation, but invisible and inside the plaza (no default spawn tile on show).
local spawn = Instance.new("SpawnLocation")
spawn.Name = "HubSpawn"
spawn.Anchored, spawn.CanCollide, spawn.CanQuery, spawn.CanTouch = true, false, false, true
spawn.Transparency = 1
spawn.Size = Vector3.new(12, 1, 12)
spawn.Position = O + Vector3.new(0, 0.6, 14)
spawn.Neutral = true
spawn.Duration = 0 -- no force field bubble
spawn.Parent = hub
for _, d in spawn:GetChildren() do
	if d:IsA("Decal") then
		d:Destroy()
	end
end

-- Lamps along the paths.
for i = 0, 3 do
	local a = i * math.pi / 2
	for _, r in { 34, 62 } do
		for side = -1, 1, 2 do
			local x = math.sin(a) * r + math.cos(a) * side * 7
			local z = math.cos(a) * r - math.sin(a) * side * 7
			part("LampPost", Vector3.new(6, 0.5, 0.5), at(x, 3, z) * UP, STONE_DARK, Enum.Material.Metal, Enum.PartType.Cylinder)
			local bulb = part("Lamp", Vector3.new(1.2, 1.2, 1.2), at(x, 6.4, z), Color3.fromRGB(255, 220, 150), Enum.Material.Neon, Enum.PartType.Ball)
			bulb.CanCollide = false
			light(bulb, Color3.fromRGB(255, 210, 140), 18, 1.2)
		end
	end
end

local function prompt(parent: BasePart, station: string, objectText: string, actionText: string)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = actionText
	p.ObjectText = objectText
	p.MaxActivationDistance = 12
	p.KeyboardKeyCode = Enum.KeyCode.F -- E and gamepad X are PULSE
	p.GamepadKeyCode = Enum.KeyCode.ButtonY
	p.RequiresLineOfSight = false
	p:SetAttribute("Station", station)
	p.Parent = parent
end

local function sign(parent: BasePart, text: string, color: Color3)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 40)
	bb.StudsOffset = Vector3.new(0, 6, 0)
	bb.MaxDistance = 80
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.3
	l.Text = text
	l.Parent = bb
	bb.Parent = parent
end

local function stationBase(key: string): (Model, CFrame)
	local st = Config.STATIONS[key]
	local m = Instance.new("Model")
	m.Name = "Station_" .. key
	local base = at(st.pos[1], 0, st.pos[3])
	part("Pad", Vector3.new(1, 16, 16), base * CFrame.new(0, 0.3, 0) * UP, STONE_DARK, Enum.Material.Slate, Enum.PartType.Cylinder, m)
	return m, base
end

-- Golden Machine: a gold cauldron on clawed feet with a glowing coin swirl.
do
	local m, b = stationBase("Golden")
	local bowl = part("Cauldron", Vector3.new(7, 7, 7), b * CFrame.new(0, 4.2, 0), GOLD, Enum.Material.Foil, Enum.PartType.Ball, m)
	part("Rim", Vector3.new(0.8, 7.4, 7.4), b * CFrame.new(0, 6.6, 0) * UP, Color3.fromRGB(200, 140, 30), Enum.Material.Metal, Enum.PartType.Cylinder, m)
	local pool = part("Pool", Vector3.new(0.3, 6.2, 6.2), b * CFrame.new(0, 6.9, 0) * UP, Color3.fromRGB(255, 230, 120), Enum.Material.Neon, Enum.PartType.Cylinder, m)
	pool.CanCollide = false
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		part("Leg", Vector3.new(1.2, 3, 1.2), b * CFrame.new(math.cos(a) * 2.6, 1.5, math.sin(a) * 2.6), Color3.fromRGB(180, 120, 30), Enum.Material.Metal, nil, m)
	end
	local sparkle = Instance.new("Sparkles")
	sparkle.SparkleColor = Color3.fromRGB(255, 230, 140)
	sparkle.Parent = pool
	light(pool, GOLD, 22, 1.5)
	prompt(bowl, "Golden", "Golden Machine", "Use")
	sign(bowl, "Golden Machine", GOLD)
	m.Parent = hub
end

-- Rainbow Machine: a crystal prism floating inside three tilted colour rings.
do
	local m, b = stationBase("Rainbow")
	part("Plinth", Vector3.new(2.5, 6, 6), b * CFrame.new(0, 1.6, 0) * UP, STONE, Enum.Material.Marble, Enum.PartType.Cylinder, m)
	local prism = part("Prism", Vector3.new(2.6, 5, 2.6), b * CFrame.new(0, 7, 0) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(240, 240, 255), Enum.Material.Glass, nil, m)
	prism.Transparency = 0.2
	local colors = { Color3.fromRGB(255, 110, 140), Color3.fromRGB(120, 230, 160), Color3.fromRGB(120, 170, 255) }
	for i, c in colors do
		local ring = part("Ring", Vector3.new(0.4, 9, 9), b * CFrame.new(0, 7, 0) * CFrame.Angles(math.rad(30 * i), math.rad(60 * i), 0) * UP, c, Enum.Material.Neon, Enum.PartType.Cylinder, m)
		ring.Transparency, ring.CanCollide = 0.55, false
		ring:SetAttribute("Spin", i)
	end
	light(prism, Color3.fromRGB(220, 180, 255), 22, 1.5)
	prompt(prism, "Rainbow", "Rainbow Machine", "Use")
	sign(prism, "Rainbow Machine", Color3.fromRGB(200, 170, 255))
	m.Parent = hub
end

-- Crafting Station: a stone anvil with glowing crystals and a work table.
do
	local m, b = stationBase("Crafting")
	part("Table", Vector3.new(10, 1, 5), b * CFrame.new(0, 3, -2), Color3.fromRGB(110, 80, 60), Enum.Material.Wood, nil, m)
	for side = -1, 1, 2 do
		part("TableLeg", Vector3.new(1, 3, 1), b * CFrame.new(side * 4, 1.5, -2), Color3.fromRGB(90, 64, 48), Enum.Material.Wood, nil, m)
	end
	local anvil = part("Anvil", Vector3.new(4, 2.4, 2.4), b * CFrame.new(0, 1.2, 2.5), STONE_DARK, Enum.Material.Basalt, nil, m)
	for i = 1, 3 do
		local c = part("Crystal", Vector3.new(0.8, 2 + i * 0.4, 0.8), b * CFrame.new(-3 + i * 1.5, 4.5 + i * 0.2, -2) * CFrame.Angles(0, 0, math.rad(10 * i)), Color3.fromRGB(180, 120, 255), Enum.Material.Neon, nil, m)
		c.CanCollide = false
	end
	light(anvil, Color3.fromRGB(190, 140, 255), 18, 1.2)
	prompt(anvil, "Crafting", "Crafting Station", "Craft")
	sign(anvil, "Crafting Station", Color3.fromRGB(200, 160, 255))
	m.Parent = hub
end

-- Scanner Workshop: a bench with the three scanner models on display stands.
do
	local m, b = stationBase("Workshop")
	local bench = part("Bench", Vector3.new(11, 1.2, 4.5), b * CFrame.new(0, 3, 0), Color3.fromRGB(70, 74, 92), Enum.Material.Metal, nil, m)
	for side = -1, 1, 2 do
		part("BenchLeg", Vector3.new(1, 3, 4), b * CFrame.new(side * 4.8, 1.5, 0), Color3.fromRGB(50, 54, 70), Enum.Material.Metal, nil, m)
	end
	for i, id in Config.SCANNER_ORDER do
		local c = Config.SCANNERS[id].color
		local body = part("Display", Vector3.new(0.9, 2.2, 0.9), b * CFrame.new(-4 + i * 2.7, 4.8, 0), Color3.fromRGB(60, 64, 80), Enum.Material.Metal, nil, m)
		local tip = part("DisplayTip", Vector3.new(1.3, 1.3, 1.3), body.CFrame * CFrame.new(0, 1.4, 0), Color3.fromRGB(c[1], c[2], c[3]), Enum.Material.Neon, Enum.PartType.Ball, m)
		tip.CanCollide = false
	end
	light(bench, Color3.fromRGB(140, 220, 255), 18, 1.2)
	prompt(bench, "Workshop", "Scanner Workshop", "Open")
	sign(bench, "Scanner Workshop", Color3.fromRGB(140, 220, 255))
	m.Parent = hub
end

-- Cavern egg (zone eggs stand in their own worlds) and portals to the three worlds along the north path.
for _, eggId in Config.EGG_ORDER do
	if Config.EGGS[eggId].zone == "Hub" then
		Props.EggStation(hub, eggId, at(-16, 0, 30), Color3.fromRGB(120, 200, 255), Color3.fromRGB(170, 110, 255))
	end
end
local PORTAL_COLORS = { Cavern = Color3.fromRGB(110, 210, 255), Forest = Color3.fromRGB(90, 230, 140), Volcanic = Color3.fromRGB(255, 110, 60) }
for i, zoneId in Config.ZONE_ORDER do
	local x = (i - 2) * 22
	Props.Portal(hub, "Portal_" .. zoneId, at(x, 0, -66), PORTAL_COLORS[zoneId] or Color3.fromRGB(170, 110, 255), zoneId)
end

-- Shard nodes never spawn here; the empty folder keeps zone code uniform.
local spots = Instance.new("Folder")
spots.Name = "NodeSpots"
spots.Parent = hub

hub.Parent = workspace
