--!strict
-- Builds pet models from parts, from each pet's look in EchoConfig. Used for follow pets, egg previews
-- and inventory portraits, so a pet looks the same everywhere. Client-side visuals only.

local Config = require(script.Parent:WaitForChild("EchoConfig"))

local PetModels = {}

local GOLD = Color3.fromRGB(255, 200, 60)

local function part(model: Model, name: string, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- Model with PrimaryPart "Body" at the origin, facing -Z. Wings are tagged with attribute Side (+1/-1)
-- so the follow script can flap them. Variant changes colour/material: golden = metal gold, rainbow = neon.
function PetModels.Build(def: string, variant: string?): Model?
	local pet = Config.PETS[def]
	if pet == nil then
		return nil
	end
	local look = pet.look
	local color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
	local material = (Enum.Material :: any)[look.material] or Enum.Material.SmoothPlastic
	if variant == "golden" then
		color, material = GOLD, Enum.Material.Foil
	elseif variant == "rainbow" then
		material = Enum.Material.Neon
	end
	local rank = Config.RARITY_RANK[pet.rarity] or 1
	local scale = 0.9 + rank * 0.08 -- rarer pets are a little bigger
	local m = Instance.new("Model")
	m.Name = def
	local body = part(m, "Body", Enum.PartType.Ball, Vector3.one * 1.3 * scale, CFrame.new(), color, material)
	m.PrimaryPart = body
	local head = part(m, "Head", Enum.PartType.Ball, Vector3.one * 0.95 * scale, CFrame.new(0, 0.45 * scale, -0.55 * scale), color, material)
	local belly = part(m, "Belly", Enum.PartType.Ball, Vector3.new(0.9, 0.8, 0.5) * scale, CFrame.new(0, -0.15 * scale, -0.45 * scale), color:Lerp(Color3.new(1, 1, 1), 0.45), Enum.Material.SmoothPlastic)
	local _ = belly
	for side = -1, 1, 2 do
		local eye = part(m, "Eye", Enum.PartType.Ball, Vector3.one * 0.3 * scale, head.CFrame * CFrame.new(side * 0.22 * scale, 0.08 * scale, -0.38 * scale), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		part(m, "Pupil", Enum.PartType.Ball, Vector3.one * 0.16 * scale, eye.CFrame * CFrame.new(0, 0, -0.1 * scale), Color3.fromRGB(20, 20, 30), Enum.Material.SmoothPlastic)
		if look.wings then
			local w = part(m, "Wing", Enum.PartType.Block, Vector3.new(1.3, 0.08, 0.8) * scale, CFrame.new(side * 0.9 * scale, 0.25 * scale, 0.1 * scale), color:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.Neon)
			w.Transparency = 0.2
			w:SetAttribute("Side", side)
		else
			-- ears for ground pets
			part(m, "Ear", Enum.PartType.Block, Vector3.new(0.22, 0.4, 0.14) * scale, head.CFrame * CFrame.new(side * 0.3 * scale, 0.48 * scale, 0) * CFrame.Angles(0, 0, side * -0.3), color, material)
			part(m, "Foot", Enum.PartType.Ball, Vector3.new(0.45, 0.25, 0.55) * scale, CFrame.new(side * 0.38 * scale, -0.6 * scale, -0.1 * scale), color:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.SmoothPlastic)
		end
	end
	if rank >= 4 then -- Epic and up: a small crest that reads as special
		part(m, "Crest", Enum.PartType.Block, Vector3.new(0.12, 0.45, 0.6) * scale, head.CFrame * CFrame.new(0, 0.55 * scale, 0.1 * scale), Color3.fromRGB(255, 240, 160), Enum.Material.Neon)
	end
	if look.glow or variant == "rainbow" or rank >= 5 then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color, 8, 1
		light.Parent = body
	end
	if variant == "rainbow" then
		m:SetAttribute("Rainbow", true)
	end
	-- weld nothing: parts are anchored and moved together with Model:PivotTo
	return m
end

-- A ViewportFrame showing the pet, for cards and egg previews.
function PetModels.Portrait(def: string, variant: string?, parent: GuiObject): ViewportFrame
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1, 1)
	vp.Ambient = Color3.fromRGB(170, 170, 190)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	local model = PetModels.Build(def, variant)
	if model then
		model:PivotTo(CFrame.Angles(0, math.rad(-25), 0)) -- face the camera, turned a little
		model.Parent = vp
		local cam = Instance.new("Camera")
		cam.FieldOfView = 40
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.7, -3.8), Vector3.new(0, 0.15, 0))
		cam.Parent = vp
		vp.CurrentCamera = cam
	end
	vp.Parent = parent
	return vp
end

return PetModels
