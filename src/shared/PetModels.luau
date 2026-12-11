--!strict
-- Pet models built from parts: chibi proportions (big head, small body) plus species features, so each
-- pet reads as its own creature. Used by follow pets, portraits and the egg card. Client visuals only.
-- Golden = gold foil + sparkles. Rainbow = soft iridescent multi-hue (animated by the follow script).

local Config = require(script.Parent:WaitForChild("EchoConfig"))

local PetModels = {}

local GOLD = Color3.fromRGB(255, 196, 64)
local GOLD_DARK = Color3.fromRGB(200, 140, 30)
local INK = Color3.fromRGB(24, 22, 34)

type Kit = {
	model: Model,
	color: Color3,
	accent: Color3,
	material: Enum.Material,
	s: number, -- scale
	head: CFrame,
	body: CFrame,
}

local function part(k: Kit, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size * k.s
	p.CFrame = cf
	p.Color = color
	p.Material = material or k.material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = k.model
	return p
end
local function o(k: Kit, x: number, y: number, z: number): CFrame
	return CFrame.new(x * k.s, y * k.s, z * k.s)
end
local BALL, BLOCK, CYL, WEDGE = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Wedge

-- Shared face: big glossy eyes with highlights, small cheeks.
local function face(k: Kit, eyeSize: number?)
	local e = eyeSize or 0.34
	for side = -1, 1, 2 do
		local eye = part(k, "Eye", BALL, Vector3.one * e, k.head * o(k, side * 0.24, 0.06, -0.44), INK, Enum.Material.SmoothPlastic)
		part(k, "Shine", BALL, Vector3.one * e * 0.35, eye.CFrame * o(k, side * -0.05, 0.07, -0.12), Color3.new(1, 1, 1), Enum.Material.Neon)
		part(k, "Cheek", BALL, Vector3.new(0.16, 0.1, 0.06), k.head * o(k, side * 0.36, -0.14, -0.42), Color3.fromRGB(255, 150, 170), Enum.Material.SmoothPlastic)
	end
end

local function wing(k: Kit, side: number, kind: string)
	local base = k.body * o(k, side * 0.42, 0.25, 0.15)
	if kind == "moth" then
		local upper = part(k, "Wing", BLOCK, Vector3.new(1.05, 0.06, 0.8), base * o(k, side * 0.5, 0.15, -0.1) * CFrame.Angles(0, side * 0.35, side * 0.25), k.accent, Enum.Material.Glass)
		upper.Transparency = 0.15
		upper:SetAttribute("Side", side)
		local lower = part(k, "Wing", BLOCK, Vector3.new(0.75, 0.06, 0.55), base * o(k, side * 0.4, -0.05, 0.35) * CFrame.Angles(0, side * -0.4, side * 0.2), k.accent, Enum.Material.Glass)
		lower.Transparency = 0.2
		lower:SetAttribute("Side", side)
		part(k, "WingDot", CYL, Vector3.new(0.07, 0.3, 0.3), upper.CFrame * o(k, side * 0.15, 0.04, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), Enum.Material.Neon)
	elseif kind == "bat" then
		for i = 0, 2 do
			local w = part(k, "Wing", WEDGE, Vector3.new(0.06, 0.55 - i * 0.12, 0.5), base * o(k, side * (0.3 + i * 0.32), 0.1 - i * 0.12, 0.05) * CFrame.Angles(0, side * math.rad(90), math.rad(15 * side)), k.accent)
			w:SetAttribute("Side", side)
		end
	else -- bird
		local w = part(k, "Wing", BALL, Vector3.new(0.7, 0.18, 0.5), base * o(k, side * 0.2, -0.05, 0.05) * CFrame.Angles(0, 0, side * 0.5), k.accent)
		w:SetAttribute("Side", side)
	end
end

local function ears(k: Kit, kind: string)
	for side = -1, 1, 2 do
		if kind == "round" then
			part(k, "Ear", BALL, Vector3.new(0.34, 0.34, 0.14), k.head * o(k, side * 0.36, 0.42, 0.02), k.color)
			part(k, "EarIn", BALL, Vector3.new(0.2, 0.2, 0.06), k.head * o(k, side * 0.36, 0.42, -0.06), Color3.fromRGB(255, 180, 190), Enum.Material.SmoothPlastic)
		elseif kind == "pointy" then
			part(k, "Ear", WEDGE, Vector3.new(0.12, 0.5, 0.3), k.head * o(k, side * 0.3, 0.52, 0) * CFrame.Angles(0, 0, side * -0.35), k.color)
		elseif kind == "antenna" then
			part(k, "Antenna", CYL, Vector3.new(0.55, 0.05, 0.05), k.head * o(k, side * 0.18, 0.62, -0.05) * CFrame.Angles(0, 0, math.rad(90) + side * -0.4), INK, Enum.Material.SmoothPlastic)
			part(k, "AntennaTip", BALL, Vector3.one * 0.15, k.head * o(k, side * 0.3, 0.86, -0.05), k.accent, Enum.Material.Neon)
		end
	end
end

local function feet(k: Kit)
	for side = -1, 1, 2 do
		part(k, "Foot", BALL, Vector3.new(0.3, 0.18, 0.38), k.body * o(k, side * 0.27, -0.42, -0.1), k.color:Lerp(INK, 0.25))
	end
end

local function spikes(k: Kit, n: number, color: Color3, glow: boolean)
	for i = 1, n do
		local t = (i - (n + 1) / 2) * 0.28
		part(k, "Spike", WEDGE, Vector3.new(0.14, 0.42, 0.3), k.body * o(k, t, 0.5, 0.2) * CFrame.Angles(math.rad(-20), 0, 0), color, if glow then Enum.Material.Neon else Enum.Material.Glass)
	end
end

local SPECIES: { [string]: (Kit) -> () } = {
	Glowmoth = function(k)
		ears(k, "antenna")
		for side = -1, 1, 2 do
			wing(k, side, "moth")
		end
		face(k, 0.38)
	end,
	Rockmole = function(k)
		part(k, "Snout", BALL, Vector3.new(0.34, 0.24, 0.32), k.head * o(k, 0, -0.12, -0.5), Color3.fromRGB(255, 160, 170), Enum.Material.SmoothPlastic)
		for side = -1, 1, 2 do
			for c = -1, 1 do
				part(k, "Claw", WEDGE, Vector3.new(0.06, 0.16, 0.12), k.body * o(k, side * 0.4 + c * 0.06, -0.3, -0.42), Color3.fromRGB(240, 235, 220), Enum.Material.SmoothPlastic)
			end
		end
		part(k, "HardHat", BALL, Vector3.new(0.85, 0.4, 0.85), k.head * o(k, 0, 0.36, 0.02), Color3.fromRGB(255, 200, 60), Enum.Material.SmoothPlastic)
		part(k, "Lamp", CYL, Vector3.new(0.08, 0.16, 0.16), k.head * o(k, 0, 0.42, -0.42) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 250, 200), Enum.Material.Neon)
		face(k, 0.2)
		feet(k)
	end,
	Chimebat = function(k)
		ears(k, "pointy")
		for side = -1, 1, 2 do
			wing(k, side, "bat")
		end
		part(k, "Chime", CYL, Vector3.new(0.4, 0.2, 0.2), k.body * o(k, 0, -0.55, 0), Color3.fromRGB(230, 210, 120), Enum.Material.Metal)
		face(k)
	end,
	Pebblit = function(k)
		for i = 1, 4 do
			local a = i * 1.6
			part(k, "Pebble", BALL, Vector3.new(0.22, 0.16, 0.22), k.body * o(k, math.cos(a) * 0.35, 0.25 + (i % 2) * 0.1, math.sin(a) * 0.35), k.color:Lerp(INK, 0.3), Enum.Material.Slate)
		end
		ears(k, "round")
		face(k)
		feet(k)
	end,
	Dustmite = function(k)
		ears(k, "antenna")
		for side = -1, 1, 2 do
			for i = 0, 2 do
				part(k, "Leg", CYL, Vector3.new(0.35, 0.06, 0.06), k.body * o(k, side * 0.42, -0.3, -0.2 + i * 0.22) * CFrame.Angles(0, 0, side * 0.6), INK, Enum.Material.SmoothPlastic)
			end
		end
		face(k, 0.3)
	end,
	Shardling = function(k)
		spikes(k, 3, k.accent, true)
		part(k, "Horn", WEDGE, Vector3.new(0.12, 0.45, 0.22), k.head * o(k, 0, 0.6, -0.1), k.accent, Enum.Material.Neon)
		face(k)
		feet(k)
	end,
	Echofinch = function(k)
		part(k, "Beak", WEDGE, Vector3.new(0.16, 0.14, 0.28), k.head * o(k, 0, -0.05, -0.6) * CFrame.Angles(0, math.rad(180), 0), Color3.fromRGB(255, 150, 60), Enum.Material.SmoothPlastic)
		part(k, "Crest", WEDGE, Vector3.new(0.08, 0.35, 0.3), k.head * o(k, 0, 0.56, 0.05), Color3.fromRGB(255, 110, 80), Enum.Material.SmoothPlastic)
		part(k, "Tail", WEDGE, Vector3.new(0.4, 0.08, 0.5), k.body * o(k, 0, 0.05, 0.6), k.accent)
		for side = -1, 1, 2 do
			wing(k, side, "bird")
		end
		face(k, 0.3)
	end,
	Crystalback = function(k)
		part(k, "Shell", BALL, Vector3.new(1.15, 0.7, 1.2), k.body * o(k, 0, 0.25, 0.12), k.accent, Enum.Material.Glass)
		spikes(k, 4, Color3.fromRGB(190, 230, 255), true)
		ears(k, "round")
		face(k)
		feet(k)
	end,
	GeodeGolem = function(k)
		for side = -1, 1, 2 do
			part(k, "Arm", BLOCK, Vector3.new(0.34, 0.7, 0.34), k.body * o(k, side * 0.62, -0.05, -0.05) * CFrame.Angles(0, 0, side * 0.15), k.color:Lerp(INK, 0.2), Enum.Material.Basalt)
			part(k, "Fist", BLOCK, Vector3.new(0.42, 0.34, 0.42), k.body * o(k, side * 0.68, -0.45, -0.05), k.color:Lerp(INK, 0.3), Enum.Material.Basalt)
		end
		part(k, "Geode", BALL, Vector3.new(0.5, 0.5, 0.2), k.body * o(k, 0, 0.05, -0.48), Color3.fromRGB(220, 140, 255), Enum.Material.Neon)
		face(k, 0.26)
		feet(k)
	end,
	CavernWyrm = function(k)
		for i = 1, 3 do
			part(k, "Segment", BALL, Vector3.one * (0.75 - i * 0.12), k.body * o(k, math.sin(i) * 0.15, -0.1 + i * 0.04, 0.45 + i * 0.4), k.color)
		end
		for side = -1, 1, 2 do
			part(k, "Horn", WEDGE, Vector3.new(0.1, 0.45, 0.25), k.head * o(k, side * 0.25, 0.55, 0.1) * CFrame.Angles(math.rad(-25), 0, side * -0.25), Color3.fromRGB(255, 240, 200), Enum.Material.SmoothPlastic)
			wing(k, side, "bat")
		end
		face(k)
	end,
	EchoSovereign = function(k)
		for i = 0, 4 do
			local a = (i / 5) * math.pi * 2
			part(k, "Crown", WEDGE, Vector3.new(0.1, 0.3, 0.14), k.head * o(k, math.cos(a) * 0.3, 0.58, math.sin(a) * 0.3), GOLD, Enum.Material.Neon)
		end
		for side = -1, 1, 2 do
			wing(k, side, "moth")
		end
		part(k, "Halo", CYL, Vector3.new(0.06, 1.2, 1.2), k.head * o(k, 0, 0.9, 0.1) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 250, 220), Enum.Material.Neon).Transparency = 0.3
		face(k, 0.38)
	end,
}

function PetModels.Build(def: string, variant: string?): Model?
	local pet = Config.PETS[def]
	if pet == nil then
		return nil
	end
	local look = pet.look
	local color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
	local material = (Enum.Material :: any)[look.material] or Enum.Material.SmoothPlastic
	if material == Enum.Material.Neon then
		material = Enum.Material.SmoothPlastic -- bodies stay solid; glow is for accents
	end
	local accent = color:Lerp(Color3.new(1, 1, 1), 0.35)
	if variant == "golden" then
		color, accent, material = GOLD, GOLD_DARK, Enum.Material.Foil
	elseif variant == "rainbow" then
		color, accent, material = Color3.fromRGB(230, 200, 255), Color3.fromRGB(180, 240, 255), Enum.Material.SmoothPlastic
	end
	local rank = Config.RARITY_RANK[pet.rarity] or 1
	local m = Instance.new("Model")
	m.Name = def
	local k: Kit = { model = m, color = color, accent = accent, material = material, s = 0.95 + rank * 0.06, head = CFrame.new(), body = CFrame.new() }
	k.body = CFrame.new(0, -0.05 * k.s, 0)
	k.head = CFrame.new(0, 0.62 * k.s, -0.08 * k.s)
	local body = part(k, "Body", BALL, Vector3.new(0.95, 0.85, 0.9), k.body, color)
	m.PrimaryPart = body
	part(k, "Head", BALL, Vector3.one * 1.08, k.head, color)
	part(k, "Belly", BALL, Vector3.new(0.6, 0.55, 0.3), k.body * o(k, 0, -0.05, -0.36), color:Lerp(Color3.new(1, 1, 1), 0.5), Enum.Material.SmoothPlastic)
	local build = SPECIES[def]
	if build then
		build(k)
	else
		face(k)
	end
	if look.glow or rank >= 5 then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = accent, 8, 0.8
		light.Parent = body
	end
	if variant == "golden" then
		local sparkle = Instance.new("Sparkles") -- built-in Roblox effect, no external asset
		sparkle.SparkleColor = Color3.fromRGB(255, 230, 140)
		sparkle.Parent = body
	elseif variant == "rainbow" then
		m:SetAttribute("Rainbow", true)
		-- static multi-hue so portraits read as rainbow too; the follow script animates the same parts
		local i = 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "Body" or p.Name == "Head" or p.Name == "Wing" or p.Name == "Ear" or p.Name == "Segment" or p.Name == "Spike") then
				i += 1
				p.Color = Color3.fromHSV((i * 0.13) % 1, 0.45, 1)
				p:SetAttribute("Tint", i)
			end
		end
	end
	return m
end

-- A ViewportFrame showing the pet, for cards and egg previews.
function PetModels.Portrait(def: string, variant: string?, parent: GuiObject): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(175, 175, 195)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	local model = PetModels.Build(def, variant)
	if model then
		model:PivotTo(CFrame.Angles(0, math.rad(-28), 0)) -- face the camera, turned a little
		model.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 38
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.9, -4.2), Vector3.new(0, 0.3, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	vp.Parent = parent
	return vp
end

return PetModels
