--!strict
-- Volcanic Depths (zone 3): built at its zone origin from a seeded layout.
-- Rock spires where the cavern has pillars, magma pools where it has crystals.
-- Heat vents are amplifiers with a multiplier below 1: pulsing near one shrinks the pulse (see Echo.server).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CavernLayout = require(ReplicatedStorage.Shared.CavernLayout)
local Config = require(ReplicatedStorage.Shared.EchoConfig)

local SEED = 13
local zone = Config.ZONES.Volcanic
local O = Vector3.new(zone.origin[1], zone.origin[2], zone.origin[3])
local BASALT = Color3.fromRGB(42, 36, 38)
local ROCK = Color3.fromRGB(70, 52, 48)
local LAVA = Color3.fromRGB(255, 110, 40)
local VENT = Color3.fromRGB(255, 60, 30)

local layout = CavernLayout.Generate(Random.new(SEED))
local R, H = layout.radius, layout.height
local rng = Random.new(SEED + 1)

local volcanic = Instance.new("Model")
volcanic.Name = "Volcanic"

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

-- Floor, ceiling and a ring of jagged walls, like the cavern but hotter.
local floor = part("Floor", Vector3.new(4, (R + 12) * 2, (R + 12) * 2), at(0, -2, 0) * UPRIGHT, BASALT, Enum.Material.Basalt, volcanic)
floor.Shape = Enum.PartType.Cylinder
local ceiling = part("Ceiling", Vector3.new(6, (R + 12) * 2, (R + 12) * 2), at(0, H + 3, 0) * UPRIGHT, BASALT, Enum.Material.Basalt, volcanic)
ceiling.Shape = Enum.PartType.Cylinder
local SLABS = 40
for i = 1, SLABS do
	local a = (i / SLABS) * math.pi * 2
	local width = 2 * math.pi * (R + 4) / SLABS * 1.25
	local cf = at(math.cos(a) * (R + 4), H / 2, math.sin(a) * (R + 4))
		* CFrame.Angles(0, -a + math.pi / 2, 0)
		* CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-5, 5)))
	part("Wall", Vector3.new(width, H + 8, rng:NextNumber(8, 14)), cf, if i % 2 == 0 then ROCK else BASALT, Enum.Material.Rock, volcanic)
end
-- Glowing cracks across the floor (thin, flat, no collision).
for _ = 1, 24 do
	local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(20, R - 10)
	local crack = part(
		"Crack",
		Vector3.new(rng:NextNumber(8, 18), 0.1, rng:NextNumber(0.4, 0.9)),
		at(math.cos(a) * d, 0.06, math.sin(a) * d) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
		LAVA,
		Enum.Material.Neon,
		volcanic
	)
	crack.CanCollide, crack.CanQuery, crack.CastShadow = false, false, false
end

local spires = Instance.new("Model")
spires.Name = "Spires"
for _, p in layout.pillars do
	local h = p.height * 0.8
	local base = part("Spire", Vector3.new(p.radius * 2.4, h, p.radius * 2.4), at(p.x, h / 2, p.z) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(-4, 4))), ROCK, Enum.Material.Basalt, spires)
	base.Name = "Spire"
	local tip = part("Tip", Vector3.new(p.radius * 1.4, h * 0.4, p.radius * 1.4), base.CFrame * CFrame.new(0, h * 0.6, 0) * CFrame.Angles(0, 0.7, 0), BASALT, Enum.Material.Basalt, spires)
	tip.Name = "Tip"
end
spires.Parent = volcanic

local pools = Instance.new("Model")
pools.Name = "MagmaPools"
for i, c in layout.crystals do
	local size = 2 + c.height * 0.4
	local pool = part("Pool", Vector3.new(0.3, size, size), at(c.x, 0.1, c.z) * UPRIGHT, LAVA, Enum.Material.Neon, pools)
	pool.Shape = Enum.PartType.Cylinder
	pool.CanCollide, pool.CastShadow = false, false
	if i % 3 == 0 then -- shortcut: lights on a third of the pools for mobile; profile before adding more
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = LAVA, 14, 1.2
		light.Parent = pool
	end
end
pools.Parent = volcanic

-- Heat vents: dampen pulses fired within their ring.
local amps = Instance.new("Folder")
amps.Name = "Amplifiers"
for k = 0, 3 do
	local a = k * math.pi / 2
	local x, z = math.cos(a) * 52, math.sin(a) * 52
	local vent = part("HeatVent", Vector3.new(2, 6, 6), at(x, 0.8, z) * UPRIGHT, VENT, Enum.Material.Neon, amps)
	vent.Shape = Enum.PartType.Cylinder
	vent:SetAttribute("Amplifier", true)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = VENT, 24, 2
	light.Parent = vent
	local r = zone.amplifierRadius :: number
	local ring = part("Ring", Vector3.new(0.3, r * 2, r * 2), at(x, 0.2, z) * UPRIGHT, VENT, Enum.Material.Neon, amps)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency, ring.CanCollide, ring.CanQuery = 0.8, false, false
end
amps.Parent = volcanic

-- Landmark: a ring of ancient ruin arches around a lava pool in the middle of the depths.
do
	local ruins = Instance.new("Model")
	ruins.Name = "AncientRuins"
	local pool = part("LavaPool", Vector3.new(0.4, 22, 22), at(0, 0.15, 0) * UPRIGHT, LAVA, Enum.Material.Neon, ruins)
	pool.Shape = Enum.PartType.Cylinder
	pool.CanCollide = false
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = LAVA, 40, 2
	glow.Parent = pool
	for k = 0, 5 do
		local a = k * math.pi / 3
		local cx, cz = math.cos(a) * 20, math.sin(a) * 20
		local facing = CFrame.Angles(0, -a + math.pi / 2, 0)
		for side = -1, 1, 2 do
			part("Column", Vector3.new(2.4, 14, 2.4), at(cx, 7, cz) * facing * CFrame.new(side * 4, 0, 0), ROCK, Enum.Material.Basalt, ruins)
		end
		if k % 2 == 0 then -- every other arch still has its lintel; the rest have fallen
			part("Lintel", Vector3.new(11, 2, 3), at(cx, 14.5, cz) * facing, BASALT, Enum.Material.Basalt, ruins)
			local rune = part("Rune", Vector3.new(1.4, 1.4, 0.3), at(cx, 14.5, cz) * facing * CFrame.new(0, 0, -1.6), Color3.fromRGB(255, 160, 60), Enum.Material.Neon, ruins)
			rune.CanCollide = false
		else
			part("Fallen", Vector3.new(10, 2, 3), at(cx, 1, cz) * facing * CFrame.Angles(0, 0.4, math.rad(8)), BASALT, Enum.Material.Basalt, ruins)
		end
	end
	ruins.Parent = volcanic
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
spots.Parent = volcanic

local Props = require(ReplicatedStorage.Shared.Props)
Props.Portal(volcanic, "Portal_Hub", at(0, 0, 16) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(255, 220, 140), Config.HUB.id)
-- this zone's egg station, beside the arrival point
Props.EggStation(volcanic, "VolcanicEgg", at(14, 0, -6), Color3.fromRGB(255, 140, 80), Color3.fromRGB(255, 230, 120))

volcanic.Parent = workspace
