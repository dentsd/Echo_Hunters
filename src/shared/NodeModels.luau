--!strict
-- Relic visuals, built on the client when a pulse reveals a relic (the server only has a neutral anchor).
-- Each rarity has its own silhouette; the relic's colour tints it:
--   Common    crystal cluster on a rock
--   Uncommon  glass orb with a glowing core and one ring
--   Rare      orb with two crossed rings
--   Epic      orb caged by outward shards, plus a ring
--   Legendary large orb with a halo and a crown of spikes
-- Parts named "Spin" rotate; the whole model bobs (both animated by Echo.client).

local Config = require(script.Parent:WaitForChild("EchoConfig"))

local NodeModels = {}

local BALL, BLOCK, CYL, WEDGE = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Wedge
local ROCK = Color3.fromRGB(60, 56, 70)

local function part(m: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Transparency = transparency or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = m
	return p
end

local function ring(m: Model, radius: number, cf: CFrame, color: Color3)
	part(m, "Spin", CYL, Vector3.new(0.08, radius * 2, radius * 2), cf * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, 0.35)
end

-- Model centred on the origin; PrimaryPart "Core".
function NodeModels.Build(relicId: string): Model?
	local relic = Config.NODES[relicId]
	if relic == nil then
		return nil
	end
	local color = Color3.fromRGB(relic.color[1], relic.color[2], relic.color[3])
	local light = color:Lerp(Color3.new(1, 1, 1), 0.5)
	local m = Instance.new("Model")
	m.Name = relicId
	local rarity = relic.rarity
	local core: Part
	if rarity == "Common" then
		core = part(m, "Core", BALL, Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, -0.5, 0), ROCK, Enum.Material.Slate)
		for i, h in { 1.3, 0.9, 1.0 } do
			local a = i * 2.1
			part(m, "Crystal", BLOCK, Vector3.new(0.32, h, 0.32), CFrame.new(math.cos(a) * 0.22, -0.3 + h / 2, math.sin(a) * 0.22) * CFrame.Angles(math.cos(a) * 0.35, a, math.sin(a) * 0.35), color, Enum.Material.Neon)
		end
	else
		local size = ({ Uncommon = 1.2, Rare = 1.35, Epic = 1.5, Legendary = 1.9 })[rarity] or 1.3
		core = part(m, "Core", BALL, Vector3.one * size * 0.5, CFrame.new(), light, Enum.Material.Neon)
		part(m, "Shell", BALL, Vector3.one * size, CFrame.new(), color, Enum.Material.Glass, 0.45)
		ring(m, size * 0.75, CFrame.Angles(math.rad(70), 0, 0), color)
		if rarity == "Rare" or rarity == "Epic" or rarity == "Legendary" then
			ring(m, size * 0.8, CFrame.Angles(math.rad(-50), math.rad(60), 0), light)
		end
		if rarity == "Epic" then
			for i = 0, 3 do
				local a = i * math.pi / 2
				part(m, "Shard", WEDGE, Vector3.new(0.18, 0.7, 0.3), CFrame.new(math.cos(a) * 1, 0, math.sin(a) * 1) * CFrame.Angles(0, -a, math.rad(-90)), color, Enum.Material.Neon)
			end
		elseif rarity == "Legendary" then
			part(m, "Halo", CYL, Vector3.new(0.06, 2.8, 2.8), CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 240, 180), Enum.Material.Neon, 0.55)
			for i = 0, 5 do
				local a = i * math.pi / 3
				part(m, "Spike", WEDGE, Vector3.new(0.14, 0.6, 0.24), CFrame.new(math.cos(a) * 1.15, 0.2, math.sin(a) * 1.15) * CFrame.Angles(0, -a, 0), Color3.fromRGB(255, 230, 140), Enum.Material.Neon)
			end
		end
	end
	m.PrimaryPart = core
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness = color, if rarity == "Legendary" then 14 else 8, 1
	pl.Parent = core
	return m
end

-- A ViewportFrame with the relic, for the collection index. Undiscovered relics show as a dark silhouette.
function NodeModels.Portrait(relicId: string, discovered: boolean, parent: GuiObject): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(180, 180, 200)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	local model = NodeModels.Build(relicId)
	if model then
		if not discovered then
			vp.ImageColor3 = Color3.new(0, 0, 0)
			vp.ImageTransparency = 0.2
		end
		model.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -4.4), Vector3.new(0, 0, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	vp.Parent = parent
	return vp
end

-- Inventory RELIC models: one recognisable object per Relic (idol, crown, mask, lantern, ...), built from parts.
local function relicShape(m: Model, relicId: string, color: Color3): Part
	local glow = color:Lerp(Color3.new(1, 1, 1), 0.4)
	local stone = Color3.fromRGB(90, 86, 104)
	local gold = Color3.fromRGB(255, 200, 70)
	if relicId == "EchoStone" then
		local core = part(m, "Core", BALL, Vector3.new(1.6, 1.2, 1.3), CFrame.new(), stone, Enum.Material.Slate)
		part(m, "Rune", CYL, Vector3.new(0.3, 1.35, 1.35), CFrame.Angles(0, 0, math.rad(90)) * CFrame.new(0, 0, 0), glow, Enum.Material.Neon, 0.2)
		return core
	elseif relicId == "CrystalIdol" then
		part(m, "Base", CYL, Vector3.new(0.3, 1.2, 1.2), CFrame.new(0, -0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), stone, Enum.Material.Marble)
		local core = part(m, "Core", BLOCK, Vector3.new(0.7, 1.3, 0.5), CFrame.new(0, -0.1, 0), color, Enum.Material.Glass, 0.1)
		part(m, "Head", BALL, Vector3.one * 0.6, CFrame.new(0, 0.85, 0), glow, Enum.Material.Neon)
		return core
	elseif relicId == "CavernHeart" or relicId == "Heart" then
		local core = part(m, "Core", BALL, Vector3.one * 0.9, CFrame.new(-0.3, 0.25, 0), color, Enum.Material.Neon)
		part(m, "Lobe", BALL, Vector3.one * 0.9, CFrame.new(0.3, 0.25, 0), color, Enum.Material.Neon)
		part(m, "Tip", WEDGE, Vector3.new(0.6, 0.9, 1.1), CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(180), math.rad(90), 0), color, Enum.Material.Neon)
		part(m, "Spin", CYL, Vector3.new(0.08, 2.4, 2.4), CFrame.Angles(math.rad(70), 0, 0) * CFrame.Angles(0, 0, math.rad(90)), glow, Enum.Material.Neon, 0.4)
		return core
	elseif relicId == "FaeLantern" then
		local core = part(m, "Core", BALL, Vector3.one * 0.8, CFrame.new(), glow, Enum.Material.Neon)
		part(m, "Cage", BLOCK, Vector3.new(1.1, 1.4, 1.1), CFrame.new(), color, Enum.Material.Glass, 0.6)
		part(m, "Cap", WEDGE, Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, 0.95, 0), Color3.fromRGB(120, 90, 60), Enum.Material.Wood)
		return core
	elseif relicId == "ElderRune" then
		local core = part(m, "Core", BLOCK, Vector3.new(1.3, 1.8, 0.35), CFrame.new(), stone, Enum.Material.Slate)
		part(m, "Glyph", BLOCK, Vector3.new(0.2, 1.2, 0.4), CFrame.new(0, 0, -0.03), glow, Enum.Material.Neon)
		part(m, "Glyph", BLOCK, Vector3.new(0.9, 0.2, 0.4), CFrame.new(0, 0.2, -0.03), glow, Enum.Material.Neon)
		return core
	elseif relicId == "ObsidianMask" then
		local core = part(m, "Core", BALL, Vector3.new(1.4, 1.8, 0.6), CFrame.new(), color, Enum.Material.Glass)
		for side = -1, 1, 2 do
			part(m, "Eye", BALL, Vector3.new(0.3, 0.18, 0.2), CFrame.new(side * 0.32, 0.25, -0.25), Color3.fromRGB(255, 80, 60), Enum.Material.Neon)
		end
		return core
	elseif relicId == "PhoenixFeather" then
		local core = part(m, "Core", WEDGE, Vector3.new(0.25, 2.2, 0.8), CFrame.Angles(0, 0, math.rad(20)), color, Enum.Material.Neon)
		part(m, "Quill", CYL, Vector3.new(1.4, 0.1, 0.1), CFrame.new(0.3, -0.8, 0) * CFrame.Angles(0, 0, math.rad(110)), gold, Enum.Material.Metal)
		return core
	end
	-- crowns (Sylvan, Ember) and anything else: a ring with spikes
	local core = part(m, "Core", CYL, Vector3.new(0.5, 1.8, 1.8), CFrame.Angles(0, 0, math.rad(90)), if relicId == "SylvanCrown" then Color3.fromRGB(120, 170, 80) else gold, Enum.Material.Metal)
	for i = 0, 5 do
		local a = i * math.pi / 3
		part(m, "Spike", WEDGE, Vector3.new(0.18, 0.7, 0.3), CFrame.new(math.cos(a) * 0.8, 0.5, math.sin(a) * 0.8) * CFrame.Angles(0, -a, 0), glow, Enum.Material.Neon)
	end
	return core
end

function NodeModels.BuildRelic(relicId: string): Model?
	local relic = Config.RELICS[relicId]
	if relic == nil then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = relicId
	local core = relicShape(m, relicId, Color3.fromRGB(relic.color[1], relic.color[2], relic.color[3]))
	m.PrimaryPart = core
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness = Color3.fromRGB(relic.color[1], relic.color[2], relic.color[3]), 12, 1.2
	pl.Parent = core
	return m
end

function NodeModels.RelicPortrait(relicId: string, discovered: boolean, parent: GuiObject): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(180, 180, 200)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	local model = NodeModels.BuildRelic(relicId)
	if model then
		if not discovered then
			vp.ImageColor3 = Color3.new(0, 0, 0)
			vp.ImageTransparency = 0.2
		end
		model.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.8, -4), Vector3.new(0, 0, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	vp.Parent = parent
	return vp
end

return NodeModels
