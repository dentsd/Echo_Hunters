--!strict
-- World props shared by the zone builders (server): portals and egg stations, made from parts.

local Props = {}

local STONE = Color3.fromRGB(70, 66, 82)
local STONE_DARK = Color3.fromRGB(46, 44, 58)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Shape = shape or Enum.PartType.Block
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Stone arch with a glowing portal disc. base: ground-level centre, facing its LookVector.
-- The disc is named "Portal" and carries attribute ZoneGate = target zone (read by server and client).
function Props.Portal(parent: Instance, name: string, base: CFrame, color: Color3, target: string): Model
	local m = Instance.new("Model")
	m.Name = name
	part(m, "Step", Vector3.new(14, 1, 6), base * CFrame.new(0, 0.5, 0), STONE_DARK, Enum.Material.Slate)
	for side = -1, 1, 2 do
		part(m, "Pillar", Vector3.new(2.2, 13, 2.2), base * CFrame.new(side * 6, 7, 0), STONE, Enum.Material.Slate)
		part(m, "Cap", Vector3.new(3, 1, 3), base * CFrame.new(side * 6, 13.9, 0), STONE_DARK, Enum.Material.Slate)
		local gem = part(m, "Gem", Vector3.new(1, 1, 1), base * CFrame.new(side * 6, 9, -1.2) * CFrame.Angles(0, 0, math.rad(45)), color, Enum.Material.Neon)
		gem.CanCollide = false
	end
	part(m, "Lintel", Vector3.new(15, 1.8, 2.6), base * CFrame.new(0, 14.2, 0), STONE, Enum.Material.Slate)
	part(m, "Keystone", Vector3.new(2.4, 2.4, 2.8), base * CFrame.new(0, 14.6, 0) * CFrame.Angles(0, 0, math.rad(45)), STONE_DARK, Enum.Material.Slate)
	-- portal surface: a thin vertical disc facing out of the arch
	local disc = part(m, "Portal", Vector3.new(0.4, 11, 10), base * CFrame.new(0, 7, 0) * CFrame.Angles(0, math.rad(90), 0), color, Enum.Material.Neon, Enum.PartType.Cylinder)
	disc.Transparency = 0.35
	disc.CanCollide = false
	disc:SetAttribute("ZoneGate", target)
	local ring = part(m, "Ring", Vector3.new(0.6, 11.6, 10.6), disc.CFrame, color:Lerp(Color3.new(1, 1, 1), 0.4), Enum.Material.Neon, Enum.PartType.Cylinder)
	ring.Transparency = 0.7
	ring.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, 18, 1.6
	light.Parent = disc
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Travel"
	prompt.ObjectText = ""
	prompt.MaxActivationDistance = 12
	prompt.KeyboardKeyCode = Enum.KeyCode.F -- E and gamepad X are PULSE
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("ZoneGate", target)
	prompt.Parent = disc
	m.Parent = parent
	return m
end

-- Egg station: pedestal, glowing rune ring and a big patterned egg. The egg part is "Egg_<eggId>".
function Props.EggStation(parent: Instance, eggId: string, base: CFrame, shell: Color3, spots: Color3): Model
	local m = Instance.new("Model")
	m.Name = "Station_" .. eggId
	part(m, "Pedestal", Vector3.new(2, 8, 8), base * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), STONE, Enum.Material.Slate, Enum.PartType.Cylinder)
	part(m, "Top", Vector3.new(0.6, 6.4, 6.4), base * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), STONE_DARK, Enum.Material.Slate, Enum.PartType.Cylinder)
	local rune = part(m, "Rune", Vector3.new(0.2, 9.5, 9.5), base * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), spots, Enum.Material.Neon, Enum.PartType.Cylinder)
	rune.Transparency, rune.CanCollide = 0.5, false
	local egg = part(m, "Egg_" .. eggId, Vector3.new(4, 5.2, 4), base * CFrame.new(0, 5, 0), shell, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	-- spots on the shell
	for i = 1, 7 do
		local a = i * 2.4
		local y = math.sin(i * 1.7) * 1.4
		local dir = Vector3.new(math.cos(a), y / 2.6, math.sin(a)).Unit
		local spot = part(m, "Spot", Vector3.new(0.9, 0.9, 0.25), CFrame.lookAt(egg.Position + dir * 1.95, egg.Position + dir * 4), spots, Enum.Material.Neon, Enum.PartType.Cylinder)
		spot.Size = Vector3.new(0.15, 0.9, 0.9)
		spot.CFrame = CFrame.lookAt(egg.Position + Vector3.new(dir.X * 1.95, dir.Y * 2.5, dir.Z * 1.95), egg.Position) * CFrame.Angles(0, math.rad(90), 0)
		spot.CanCollide = false
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = spots, 14, 1.5
	light.Parent = egg
	m.Parent = parent
	return m
end

return Props
