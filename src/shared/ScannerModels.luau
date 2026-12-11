--!strict
-- Handheld scanner models, one per tier (Config.SCANNERS). Built from parts around a grip at the origin,
-- pointing forward (-Z). The emitter part is named "Tip" so PULSE effects can start from it.
--   Starter   : compact grip + cyan dish emitter
--   Resonance : longer body, twin fins, violet emitter ring
--   Crystal   : gold frame holding a floating crystal head

local Config = require(script.Parent:WaitForChild("EchoConfig"))

local ScannerModels = {}

local BODY = Color3.fromRGB(60, 64, 82)
local TRIM = Color3.fromRGB(190, 196, 215)

local function part(m: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

function ScannerModels.Build(tier: string): Model
	local sc = Config.SCANNERS[tier] or Config.SCANNERS.Starter
	local glow = Color3.fromRGB(sc.color[1], sc.color[2], sc.color[3])
	local m = Instance.new("Model")
	m.Name = "Scanner"
	m:SetAttribute("Tier", tier)
	local grip = part(m, "Grip", Enum.PartType.Block, Vector3.new(0.35, 0.8, 0.4), CFrame.new(), BODY, Enum.Material.SmoothPlastic)
	m.PrimaryPart = grip
	local body = part(m, "Body", Enum.PartType.Block, Vector3.new(0.5, 0.45, if tier == "Starter" then 1.1 else 1.5), CFrame.new(0, 0.45, -0.35), BODY, Enum.Material.Metal)
	part(m, "Trim", Enum.PartType.Block, Vector3.new(0.52, 0.08, body.Size.Z * 0.9), body.CFrame * CFrame.new(0, 0.2, 0), TRIM, Enum.Material.Metal)
	local front = body.CFrame * CFrame.new(0, 0, -body.Size.Z / 2)
	local tip: Part
	if tier == "Crystal" then
		local gold = Color3.fromRGB(255, 200, 70)
		for side = -1, 1, 2 do
			part(m, "Prong", Enum.PartType.Block, Vector3.new(0.08, 0.5, 0.6), front * CFrame.new(side * 0.28, 0, -0.25), gold, Enum.Material.Foil)
		end
		tip = part(m, "Tip", Enum.PartType.Block, Vector3.new(0.3, 0.55, 0.3), front * CFrame.new(0, 0, -0.45) * CFrame.Angles(0, math.rad(45), 0), glow, Enum.Material.Neon)
	else
		part(m, "Dish", Enum.PartType.Cylinder, Vector3.new(0.12, 0.7, 0.7), front * CFrame.Angles(0, math.rad(90), 0), TRIM, Enum.Material.Metal)
		tip = part(m, "Tip", Enum.PartType.Ball, Vector3.one * 0.32, front * CFrame.new(0, 0, -0.12), glow, Enum.Material.Neon)
		if tier == "Resonance" then
			part(m, "Ring", Enum.PartType.Cylinder, Vector3.new(0.06, 0.9, 0.9), front * CFrame.new(0, 0, 0.1) * CFrame.Angles(0, math.rad(90), 0), glow, Enum.Material.Neon)
			for side = -1, 1, 2 do
				part(m, "Fin", Enum.PartType.Wedge, Vector3.new(0.06, 0.35, 0.6), body.CFrame * CFrame.new(side * 0.3, 0.15, 0.1), glow, Enum.Material.Neon)
			end
		end
	end
	local light = Instance.new("PointLight")
	light.Name = "TipLight"
	light.Color, light.Range, light.Brightness = glow, 6, 0.6
	light.Parent = tip
	-- weld everything to the grip so the model moves with the hand
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= grip then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = grip, p
			w.Parent = p
		end
	end
	return m
end

return ScannerModels
