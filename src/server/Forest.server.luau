--!strict
-- Enchanted Forest (zone 2): built at its zone origin from a seeded layout, like the cavern.
-- Trees stand where the cavern has pillars, glowing mushrooms where it has crystals.
-- Echo Trees are amplifiers: the server boosts a pulse fired close to one (see Echo.server).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CavernLayout = require(ReplicatedStorage.Shared.CavernLayout)
local Config = require(ReplicatedStorage.Shared.EchoConfig)

local SEED = 7
local zone = Config.ZONES.Forest
local O = Vector3.new(zone.origin[1], zone.origin[2], zone.origin[3])
local GRASS = Color3.fromRGB(52, 88, 52)
local HEDGE = Color3.fromRGB(30, 62, 38)
local BARK = Color3.fromRGB(78, 58, 44)
local LEAVES = { Color3.fromRGB(46, 110, 60), Color3.fromRGB(60, 130, 70), Color3.fromRGB(40, 95, 75) }
local CAPS = { Color3.fromRGB(255, 120, 200), Color3.fromRGB(90, 230, 220), Color3.fromRGB(200, 150, 255) }
local ECHO_LEAVES = Color3.fromRGB(110, 240, 255)

local layout = CavernLayout.Generate(Random.new(SEED))
local R = layout.radius
local rng = Random.new(SEED + 1)

local forest = Instance.new("Model")
forest.Name = "Forest"

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(O.X + x, O.Y + y, O.Z + z)
end

-- Ground and a hedge ring that keeps players in.
local floor = part("Floor", Vector3.new(4, (R + 12) * 2, (R + 12) * 2), at(0, -2, 0) * UPRIGHT, GRASS, Enum.Material.Grass, forest)
floor.Shape = Enum.PartType.Cylinder
local SLABS = 40
for i = 1, SLABS do
	local a = (i / SLABS) * math.pi * 2
	local width = 2 * math.pi * (R + 4) / SLABS * 1.3
	local cf = at(math.cos(a) * (R + 4), 10, math.sin(a) * (R + 4)) * CFrame.Angles(0, -a + math.pi / 2, 0)
	part("Hedge", Vector3.new(width, 24, rng:NextNumber(8, 12)), cf, HEDGE, Enum.Material.LeafyGrass, forest)
end

local function tree(x: number, z: number, height: number, trunkR: number, leafColor: Color3, material: Enum.Material, parent: Instance): Part
	local trunk = part("Trunk", Vector3.new(height, trunkR * 2, trunkR * 2), at(x, height / 2, z) * UPRIGHT, BARK, Enum.Material.Wood, parent)
	trunk.Shape = Enum.PartType.Cylinder
	for k = 1, 3 do
		local size = trunkR * rng:NextNumber(4.5, 6)
		local ox, oz = rng:NextNumber(-2, 2) * trunkR, rng:NextNumber(-2, 2) * trunkR
		local ball = part("Leaves", Vector3.new(size, size * 0.8, size), at(x + ox, height + k * 1.5, z + oz), leafColor, material, parent)
		ball.Shape = Enum.PartType.Ball
		ball.CanCollide = false
	end
	return trunk
end

local trees = Instance.new("Model")
trees.Name = "Trees"
for _, p in layout.pillars do
	tree(p.x, p.z, p.height * 0.6 + 8, p.radius * 0.7, LEAVES[rng:NextInteger(1, #LEAVES)], Enum.Material.LeafyGrass, trees)
end
trees.Parent = forest

local shrooms = Instance.new("Model")
shrooms.Name = "Mushrooms"
for i, c in layout.crystals do
	local color = CAPS[c.colorIndex]
	local h = 1 + c.height * 0.25
	local stem = part("Stem", Vector3.new(h, 0.8, 0.8), at(c.x, h / 2, c.z) * UPRIGHT, Color3.fromRGB(230, 220, 200), Enum.Material.SmoothPlastic, shrooms)
	stem.Shape = Enum.PartType.Cylinder
	stem.CanCollide = false
	local cap = part("Cap", Vector3.new(3, 1.4, 3), at(c.x, h + 0.4, c.z), color, Enum.Material.Neon, shrooms)
	cap.Shape = Enum.PartType.Ball
	cap.CanCollide, cap.CastShadow = false, false
	if i % 3 == 0 then -- shortcut: lights on a third of the mushrooms for mobile; profile before adding more
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 12, 1
		light.Parent = cap
	end
end
shrooms.Parent = forest

-- Echo Trees: four glowing amplifiers on a ring around the centre.
local amps = Instance.new("Folder")
amps.Name = "Amplifiers"
for k = 0, 3 do
	local a = k * math.pi / 2 + math.pi / 4
	local x, z = math.cos(a) * 48, math.sin(a) * 48
	local trunk = tree(x, z, 18, 1.6, ECHO_LEAVES, Enum.Material.Neon, amps)
	trunk.Name = "EchoTree"
	trunk:SetAttribute("Amplifier", true)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = ECHO_LEAVES, 22, 1.5
	light.Parent = trunk
	local ring = part("Ring", Vector3.new(0.3, (zone.amplifierRadius :: number) * 2, (zone.amplifierRadius :: number) * 2), at(x, 0.2, z) * UPRIGHT, ECHO_LEAVES, Enum.Material.Neon, amps)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency, ring.CanCollide, ring.CanQuery = 0.75, false, false
end
amps.Parent = forest

-- Landmark: the World Tree in the middle of the forest, visible from every grove.
do
	local wt = Instance.new("Model")
	wt.Name = "WorldTree"
	local trunk = part("Trunk", Vector3.new(46, 12, 12), at(0, 23, 0) * UPRIGHT, BARK, Enum.Material.Wood, wt)
	trunk.Shape = Enum.PartType.Cylinder
	for k = 0, 5 do
		local a = k * math.pi / 3
		local root = part("Root", Vector3.new(14, 3, 3), at(math.cos(a) * 8, 1.2, math.sin(a) * 8) * CFrame.Angles(0, -a, math.rad(-20)), BARK, Enum.Material.Wood, wt)
		root.Shape = Enum.PartType.Cylinder
	end
	for k = 1, 7 do
		local a = k * 0.9
		local size = rng:NextNumber(18, 26)
		local leaf = part("Canopy", Vector3.new(size, size * 0.7, size), at(math.cos(a) * 9, 44 + (k % 3) * 4, math.sin(a) * 9), Color3.fromRGB(60, 150, 90), Enum.Material.LeafyGrass, wt)
		leaf.Shape = Enum.PartType.Ball
		leaf.CanCollide = false
	end
	for k = 1, 16 do -- fireflies in the canopy
		local fly = part("Firefly", Vector3.one * 0.6, at(rng:NextNumber(-16, 16), rng:NextNumber(36, 52), rng:NextNumber(-16, 16)), Color3.fromRGB(230, 255, 140), Enum.Material.Neon, wt)
		fly.Shape = Enum.PartType.Ball
		fly.CanCollide = false
		if k % 4 == 0 then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = Color3.fromRGB(220, 255, 150), 16, 1.2
			l.Parent = fly
		end
	end
	wt.Parent = forest
end

local spots = Instance.new("Folder")
spots.Name = "NodeSpots"
for i, s in layout.nodeSpots do
	local a = Instance.new("Part")
	a.Name = "Spot" .. i
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch = true, false, false, false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.Position = O + Vector3.new(s.x, 0.5, s.z)
	a.Parent = spots
end
spots.Parent = forest

-- Return portal to the hub.
local Props = require(ReplicatedStorage.Shared.Props)
Props.Portal(forest, "Portal_Hub", at(0, 0, 16) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(255, 220, 140), Config.HUB.id)
-- this zone's egg station, beside the arrival point
Props.EggStation(forest, "ForestEgg", at(14, 0, -6), Color3.fromRGB(140, 220, 120), Color3.fromRGB(255, 180, 90))

forest.Parent = workspace
