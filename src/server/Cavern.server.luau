--!strict
-- Echo Hunters M2: builds the starting cavern greybox from CavernLayout when the server starts.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CavernLayout = require(ReplicatedStorage.Shared.CavernLayout)

local SEED = 1 -- the starting cavern is the same for everyone
local ROCK = Color3.fromRGB(58, 56, 66)
local ROCK_DARK = Color3.fromRGB(38, 36, 46)
local CRYSTAL_COLORS = { Color3.fromRGB(80, 220, 255), Color3.fromRGB(170, 110, 255), Color3.fromRGB(90, 255, 200) }

local layout = CavernLayout.Generate(Random.new(SEED))
local R, H = layout.radius, layout.height

local cavern = Instance.new("Model")
cavern.Name = "Cavern"

local function part(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance
): Part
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

-- Cylinders run along X, so turning them 90 degrees on Z stands them up.
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
local function disc(name: string, radius: number, thickness: number, y: number, color: Color3, parent: Instance): Part
	local p = part(
		name,
		Vector3.new(thickness, radius * 2, radius * 2),
		CFrame.new(0, y, 0) * UPRIGHT,
		color,
		Enum.Material.Slate,
		parent
	)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Shell: floor, ceiling and a ring of leaning wall slabs.
local shell = Instance.new("Model")
shell.Name = "Shell"
disc("Floor", R + 12, 4, -2, ROCK, shell)
disc("Ceiling", R + 12, 6, H + 3, ROCK_DARK, shell)
local SLABS = 40
local rng = Random.new(SEED + 1)
for i = 1, SLABS do
	local a = (i / SLABS) * math.pi * 2
	local width = 2 * math.pi * (R + 4) / SLABS * 1.25
	local cf = CFrame.new(math.cos(a) * (R + 4), H / 2, math.sin(a) * (R + 4))
		* CFrame.Angles(0, -a + math.pi / 2, 0)
		* CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-4, 4)))
	local shade = if i % 2 == 0 then ROCK else ROCK_DARK
	part("Wall", Vector3.new(width, H + 8, rng:NextNumber(8, 14)), cf, shade, Enum.Material.Rock, shell)
end
shell.Parent = cavern

local pillars = Instance.new("Model")
pillars.Name = "Pillars"
for _, p in layout.pillars do
	local col = part(
		"Pillar",
		Vector3.new(p.height + 6, p.radius * 2, p.radius * 2),
		CFrame.new(p.x, p.height / 2, p.z) * UPRIGHT,
		ROCK_DARK,
		Enum.Material.Basalt,
		pillars
	)
	col.Shape = Enum.PartType.Cylinder
	-- wider foot and crown so pillars read as rock, not pipes
	for _, y in { 0, p.height } do
		local flare = part(
			"Flare",
			Vector3.new(6, p.radius * 3, p.radius * 3),
			CFrame.new(p.x, y, p.z) * UPRIGHT,
			ROCK,
			Enum.Material.Rock,
			pillars
		)
		flare.Shape = Enum.PartType.Cylinder
	end
end
pillars.Parent = cavern

local crystals = Instance.new("Model")
crystals.Name = "Crystals"
for i, c in layout.crystals do
	local color = CRYSTAL_COLORS[c.colorIndex]
	local cf = CFrame.new(c.x, c.height / 2 - 0.5, c.z)
		* CFrame.Angles(math.rad(c.tilt), math.rad(c.tilt * 4), math.rad(c.tilt / 2))
	local crystal = part("Crystal", Vector3.new(1.4, c.height, 1.4), cf, color, Enum.Material.Neon, crystals)
	crystal.CanCollide = false
	crystal.CastShadow = false
	if i % 2 == 0 then -- shortcut: lights on half the crystals to stay cheap on mobile; profile before adding more
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 16
		light.Brightness = 1.2
		light.Parent = crystal
	end
end
crystals.Parent = cavern

-- Node spots for the relic spawner (M3). Invisible anchors on the floor.
local spots = Instance.new("Folder")
spots.Name = "NodeSpots"
for i, s in layout.nodeSpots do
	local a = Instance.new("Part")
	a.Name = "Spot" .. i
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch = true, false, false, false
	a.Transparency = 1
	a.Size = Vector3.new(1, 1, 1)
	a.Position = Vector3.new(s.x, 0.5, s.z)
	a.Parent = spots
end
spots.Parent = cavern

local spawn = Instance.new("SpawnLocation")
spawn.Anchored = true
spawn.Size = Vector3.new(10, 1, 10)
spawn.Position = Vector3.new(0, 0.5, 0)
spawn.Color = ROCK
spawn.Material = Enum.Material.Slate
spawn.Parent = cavern
local spawnGlow = Instance.new("PointLight")
spawnGlow.Color = Color3.fromRGB(150, 190, 255)
spawnGlow.Range = 24
spawnGlow.Brightness = 1
spawnGlow.Parent = spawn

-- Egg stand beside the spawn. The prompt only opens the egg panel; hatching goes through the server remote.
local Config = require(ReplicatedStorage.Shared.EchoConfig)
for i, eggId in Config.EGG_ORDER do
	local egg = part(
		"Egg_" .. eggId,
		Vector3.new(4, 5, 4),
		CFrame.new(-6 + i * 8, 2.8, -11),
		Color3.fromRGB(120, 200, 255),
		Enum.Material.Glass,
		cavern
	)
	egg.Shape = Enum.PartType.Ball
	egg.Transparency = 0.15
	local core = part("Core", Vector3.new(2, 2.4, 2), egg.CFrame, Color3.fromRGB(170, 110, 255), Enum.Material.Neon, egg)
	core.Shape = Enum.PartType.Ball
	core.CanCollide = false
	part("Plinth", Vector3.new(6, 1, 6), CFrame.new(-6 + i * 8, 0.3, -11), ROCK_DARK, Enum.Material.Basalt, cavern)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(170, 110, 255), 14, 1.5
	glow.Parent = egg
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = Config.EGGS[eggId].name
	prompt.MaxActivationDistance = 12
	prompt.KeyboardKeyCode = Enum.KeyCode.F -- E and gamepad X are PULSE
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("EggId", eggId)
	prompt.Parent = egg
end

-- Gates to later zones, in a row behind the spawn. The prompt travels if unlocked, else opens the zone panel.
local gateCount = 0
for _, zoneId in Config.ZONE_ORDER do
	local z = Config.ZONES[zoneId]
	if z.unlock then
		gateCount += 1
		local gate = part(
			"Gate_" .. zoneId,
			Vector3.new(1, 12, 12),
			CFrame.new(-14 + gateCount * 14, 7, 14) * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(90, 230, 140),
			Enum.Material.Neon,
			cavern
		)
		gate.Shape = Enum.PartType.Cylinder
		gate.Transparency, gate.CanCollide = 0.4, false
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Travel"
		prompt.ObjectText = z.name
		prompt.MaxActivationDistance = 12
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("ZoneGate", zoneId)
		prompt.Parent = gate
	end
end

cavern.Parent = workspace

-- Underground mood: night, blue ambient bright enough to read the floor on phones, light fog.
Lighting.ClockTime = 0
Lighting.Brightness = 1
Lighting.Ambient = Color3.fromRGB(85, 90, 125)
Lighting.OutdoorAmbient = Color3.fromRGB(70, 75, 105)
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Density = 0.25
atmosphere.Offset = 0
atmosphere.Color = Color3.fromRGB(40, 50, 80)
atmosphere.Decay = Color3.fromRGB(20, 20, 40)
atmosphere.Glare = 0
atmosphere.Haze = 1.5
atmosphere.Parent = Lighting
