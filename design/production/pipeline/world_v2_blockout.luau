--!nonstrict
-- Echo Hunters v2.0: isolated WORLD 1 "The Lost Realms" BLOCKOUT (proposal, not production).
-- Builds Workspace.WorldV2_Blockout from primitives in an unsaved test place. Not used by src/.
-- Coordinates: forward progression is -Z (Roblox's default camera look direction). Studs.
-- LAYOUT is the single source of numbers for WORLD_MAP_AND_LAYOUT.md.

local M = {}

M.LAYOUT = {
	Plaza = { name = "Explorer Plaza", y = 0, center = Vector3.new(0, 0, 0), spawn = Vector3.new(0, 0, 50) },
	Meadow = { name = "Emerald Meadows", y = 0, gate = Vector3.new(0, 0, -84), egg = Vector3.new(-48, 0, -138), landmark = Vector3.new(62, 0, -250), farm = Vector3.new(-10, 0, -245) },
	Cavern = { name = "Crystal Cavern", y = -24, gate = Vector3.new(146, 0, -330), egg = Vector3.new(238, -24, -300), landmark = Vector3.new(330, -24, -380), farm = Vector3.new(300, -24, -330) },
	Forest = { name = "Enchanted Forest", y = 0, gate = Vector3.new(360, -24, -452), egg = Vector3.new(320, 0, -566), landmark = Vector3.new(455, 0, -700), farm = Vector3.new(370, 0, -640) },
	Frozen = { name = "Frozen Peaks", y = 30, gate = Vector3.new(262, 0, -720), egg = Vector3.new(130, 30, -650), landmark = Vector3.new(-60, 30, -866), farm = Vector3.new(40, 30, -740) },
	Volcanic = { name = "Volcanic Depths", y = 0, gate = Vector3.new(-125, 30, -884), egg = Vector3.new(-70, 0, -955), landmark = Vector3.new(-215, 0, -1150), farm = Vector3.new(-140, 0, -1040) },
	Celestial = { name = "Celestial Islands", y = 120, gate = Vector3.new(-44, 0, -1112), egg = Vector3.new(222, 120, -1046), landmark = Vector3.new(345, 120, -1225), farm = Vector3.new(235, 120, -1160) },
}

local C = Color3.fromRGB
local SM = Enum.Material

local root
local function P(size, cf, color, mat, props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or SM.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			p[k] = v
		end
	end
	p.Parent = parent or root
	return p
end

local function col(x, y, z, r, h, color, mat, parent) -- vertical cylinder, bottom at y
	return P(Vector3.new(h, r * 2, r * 2), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.rad(90)), color, mat, { Shape = Enum.PartType.Cylinder }, parent)
end
local function disc(x, y, z, r, color, mat, parent, thick) -- top surface at y
	thick = thick or 4
	return col(x, y - thick, z, r, thick, color, mat, parent)
end
local function ball(x, y, z, d, color, mat, parent)
	return P(Vector3.new(d, d, d), CFrame.new(x, y, z), color, mat, { Shape = Enum.PartType.Ball }, parent)
end
local function mountain(x, y, z, r, h, color, parent, cap)
	col(x, y, z, r, h * 0.45, color, SM.Rock, parent)
	col(x, y + h * 0.45, z, r * 0.68, h * 0.33, color, SM.Rock, parent)
	col(x, y + h * 0.78, z, r * 0.38, h * 0.22, cap or color, cap and SM.Snow or SM.Rock, parent)
end
local function path(a: Vector3, b: Vector3, w, color, parent, mat)
	local mid = (a + b) / 2 + Vector3.new(0, 0.15, 0)
	return P(Vector3.new(w, 0.4, (b - a).Magnitude + w * 0.4), CFrame.lookAt(mid, b + Vector3.new(0, 0.15, 0)), color, mat or SM.SmoothPlastic, nil, parent)
end
local function tree(x, y, z, s, leaf, parent)
	col(x, y, z, 0.9 * s, 7 * s, C(130, 90, 60), SM.Wood, parent)
	ball(x, y + 9 * s, z, 9 * s, leaf, SM.Grass, parent)
	ball(x + 2.5 * s, y + 7.5 * s, z + 1.5 * s, 6 * s, leaf:Lerp(C(255, 255, 160), 0.12), SM.Grass, parent)
end
local function pine(x, y, z, s, parent, snow)
	col(x, y, z, 0.8 * s, 4 * s, C(110, 80, 60), SM.Wood, parent)
	local g = C(40, 120, 80)
	for i, r in { 5, 3.8, 2.4 } do
		col(x, y + (2 + i * 3.2) * s, z, r * s, 3.4 * s, if snow and i == 3 then C(240, 248, 255) else g, SM.Grass, parent)
	end
end
local function crystal(x, y, z, h, color, parent, tilt, yaw, neon)
	return P(Vector3.new(h * 0.32, h, h * 0.32), CFrame.new(x, y + h * 0.4, z) * CFrame.Angles(0, math.rad(yaw or 45), math.rad(tilt or 0)), color, if neon then SM.Neon else SM.Glass, { Transparency = if neon then 0 else 0.1 }, parent)
end
local function rock(x, y, z, s, color, parent)
	return P(Vector3.new(s * 1.3, s * 0.8, s), CFrame.new(x, y + s * 0.3, z) * CFrame.Angles(math.rad(8), math.rad((x * 7 + z * 3) % 90), math.rad(6)), color, SM.Rock, nil, parent)
end
local function flowers(x, y, z, parent, n)
	local cols = { C(255, 120, 160), C(255, 220, 90), C(255, 255, 255), C(180, 140, 255) }
	for i = 1, (n or 6) do
		local a = i * 2.4
		ball(x + math.cos(a) * (2 + i % 3), y + 0.6, z + math.sin(a) * (2 + i % 3), 1.2, cols[i % 4 + 1], SM.SmoothPlastic, parent)
	end
end

local function surfaceText(part, face, title, sub, bg, fg)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.Parent = part
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = bg or C(40, 34, 60)
	f.Parent = g
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, if sub then 0.6 else 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = fg or Color3.new(1, 1, 1)
	t.Text = title
	t.Parent = f
	if sub then
		local s = t:Clone()
		s.Position = UDim2.fromScale(0, 0.6)
		s.Size = UDim2.fromScale(1, 0.4)
		s.Font = Enum.Font.GothamBold
		s.TextColor3 = C(255, 230, 140)
		s.Text = sub
		s.Parent = f
	end
end

local function mapLabel(pos, text, color)
	local a = P(Vector3.new(1, 1, 1), CFrame.new(pos), Color3.new(1, 1, 1), nil, { Transparency = 1, CanCollide = false, Name = "Label_" .. text })
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(260, 46)
	b.AlwaysOnTop = true
	b.MaxDistance = 5000
	b.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = color or C(30, 30, 50)
	t.BackgroundTransparency = 0.15
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.Parent = b
	Instance.new("UICorner", t).CornerRadius = UDim.new(0, 10)
end

-- Physical progression gate: two pillars, a lintel sign, and (if locked) a translucent barrier.
local function gate(pos: Vector3, yaw, title, req, pillar, trim, parent, open)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	for _, s in { -1, 1 } do
		P(Vector3.new(5, 22, 5), cf * CFrame.new(s * 14, 11, 0), pillar, SM.Cobblestone, nil, parent)
		P(Vector3.new(6.5, 2, 6.5), cf * CFrame.new(s * 14, 22.6, 0), trim, SM.SmoothPlastic, nil, parent)
	end
	local lintel = P(Vector3.new(34, 6, 3), cf * CFrame.new(0, 25, 0), pillar, SM.SmoothPlastic, { Name = "GateSign" }, parent)
	surfaceText(lintel, Enum.NormalId.Back, title, req, trim:Lerp(C(20, 20, 30), 0.55))
	surfaceText(lintel, Enum.NormalId.Front, title, req, trim:Lerp(C(20, 20, 30), 0.55))
	if not open then
		P(Vector3.new(23, 20, 0.6), cf * CFrame.new(0, 10, 0), trim, SM.ForceField, { Transparency = 0.35, Name = "Barrier" }, parent)
	end
end

local function eggStation(pos: Vector3, title, shell, accent, pedestal, pmat, parent)
	col(pos.X, pos.Y, pos.Z, 7, 1.6, pedestal, pmat, parent)
	col(pos.X, pos.Y + 1.6, pos.Z, 5.2, 1.4, accent:Lerp(pedestal, 0.5), pmat, parent)
	local e = ball(pos.X, pos.Y + 7.6, pos.Z, 6, shell, SM.SmoothPlastic, parent)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Scale = Vector3.new(1, 1.3, 1)
	m.Parent = e
	e.Name = "Egg_" .. title
	local band = P(Vector3.new(0.6, 6.6, 6.6), CFrame.new(pos + Vector3.new(0, 7.0, 0)) * CFrame.Angles(0, 0, math.rad(90)), accent, SM.SmoothPlastic, { Shape = Enum.PartType.Cylinder }, parent)
	band.Transparency = 0.05
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(200, 50)
	b.StudsOffset = Vector3.new(0, 7, 0)
	b.MaxDistance = 120
	b.Parent = e
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextStrokeTransparency = 0.3
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = title .. "\n◆ price TBD"
	t.Parent = b
	-- preview board: 5 pet slots with rarity colours and the standard odds
	local board = P(Vector3.new(12, 5, 0.6), CFrame.new(pos + Vector3.new(0, 4, 9)), C(250, 245, 230), SM.SmoothPlastic, { Name = "PetPreview" }, parent)
	surfaceText(board, Enum.NormalId.Back, "5 pets", "50 · 30 · 15 · 4.5 · 0.5 %", C(60, 50, 80))
end

local function building(pos: Vector3, look: Vector3, w, d, h, wall, roof, title, parent)
	local cf = CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
	P(Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), wall, SM.SmoothPlastic, nil, parent)
	P(Vector3.new(w + 1.5, 1.2, d + 1.5), cf * CFrame.new(0, 0.6, 0), wall:Lerp(C(80, 70, 70), 0.35), SM.SmoothPlastic, nil, parent)
	for _, s in { -1, 1 } do -- gable roof from two wedges
		P(Vector3.new(w + 2, h * 0.45, d / 2 + 1), cf * CFrame.new(0, h + h * 0.225, s * (d / 4 + 0.5)) * CFrame.Angles(0, if s < 0 then 0 else math.pi, 0), roof, SM.SmoothPlastic, { Shape = Enum.PartType.Wedge }, parent)
	end
	P(Vector3.new(5, 7, 0.6), cf * CFrame.new(0, 3.5, -d / 2 - 0.2), C(90, 60, 45), SM.Wood, nil, parent)
	local s = P(Vector3.new(w * 0.8, 3.6, 0.6), cf * CFrame.new(0, h - 1.4, -d / 2 - 0.4), roof, SM.SmoothPlastic, { Name = "Sign" }, parent)
	surfaceText(s, Enum.NormalId.Front, title, nil, roof:Lerp(C(20, 20, 30), 0.4))
	return cf
end

local function folder(name)
	local f = Instance.new("Model")
	f.Name = name
	f.Parent = root
	return f
end

----------------------------------------------------------------------------------------- zones
local function plaza()
	local f = folder("01_ExplorerPlaza")
	disc(0, 0, 0, 110, C(116, 200, 96), SM.Grass, f, 6)
	disc(0, 0.2, 0, 72, C(232, 214, 176), SM.Cobblestone, f)
	path(Vector3.new(0, 0.2, 62), Vector3.new(0, 0.2, -95), 16, C(244, 232, 200), f)
	path(Vector3.new(-60, 0.2, 0), Vector3.new(60, 0.2, 0), 10, C(244, 232, 200), f)
	-- landmark: the Echo Beacon (fountain + crystal-topped scanner tower), set beside the main path so the
	-- spawn view to the Meadow gate stays clear
	local BX, BZ = -24, -18
	col(BX, 0.2, BZ, 13, 2.2, C(205, 200, 215), SM.Marble, f)
	col(BX, 0.4, BZ, 11.5, 2.1, C(100, 200, 255), SM.Glass, f)
	col(BX, 2, BZ, 3, 20, C(235, 230, 240), SM.Marble, f)
	col(BX, 22, BZ, 5, 1.5, C(255, 205, 90), SM.SmoothPlastic, f)
	for i = 0, 5 do
		local a = i * math.pi / 3
		crystal(BX + math.cos(a) * 2, 22.5, BZ + math.sin(a) * 2, 7, C(110, 230, 255), f, 18, i * 60, true)
	end
	crystal(BX, 23, BZ, 12, C(150, 245, 255), f, 0, 45, true)
	mapLabel(Vector3.new(BX, 45, BZ), "Explorer Plaza", C(70, 120, 200))
	-- service buildings, doors facing the plaza centre
	local c = Vector3.new(0, 0, 0)
	local sc = building(Vector3.new(-46, 0.2, 10), c, 22, 16, 13, C(120, 175, 235), C(45, 80, 160), "SCANNER WORKSHOP", f)
	col((sc * CFrame.new(0, 21, 0)).X, 20, (sc * CFrame.new(0, 21, 0)).Z, 2.2, 4, C(110, 220, 255), SM.Neon, f)
	local pl = building(Vector3.new(46, 0.2, 10), c, 22, 16, 13, C(250, 238, 255), C(200, 140, 40), "PET LAB", f)
	local tank = pl * CFrame.new(9, 0, -12)
	col(tank.X, 0.2, tank.Z, 3.5, 9, C(255, 215, 90), SM.Glass, f)
	col(tank.X, 9.2, tank.Z, 4, 1, C(255, 120, 200), SM.Neon, f)
	local ix = building(Vector3.new(-42, 0.2, -44), c, 20, 16, 12, C(205, 160, 110), C(70, 150, 90), "COLLECTION INDEX", f)
	local book = ix * CFrame.new(0, 20, 0)
	P(Vector3.new(7, 1, 9), book * CFrame.Angles(0, 0, math.rad(18)) * CFrame.new(-3.4, 0, 0), C(200, 60, 60), nil, nil, f)
	P(Vector3.new(7, 1, 9), book * CFrame.Angles(0, 0, math.rad(-18)) * CFrame.new(3.4, 0, 0), C(200, 60, 60), nil, nil, f)
	local rw = building(Vector3.new(42, 0.2, -44), c, 18, 14, 11, C(255, 225, 160), C(230, 90, 90), "DAILY REWARDS", f)
	local gift = rw * CFrame.new(0, 18.5, 0)
	P(Vector3.new(6, 6, 6), gift, C(90, 200, 120), nil, nil, f)
	P(Vector3.new(6.4, 1.2, 6.4), gift * CFrame.new(0, 0, 0), C(255, 220, 80), nil, nil, f)
	-- reserved future areas (planning only, no systems)
	disc(-40, 0.4, 52, 14, C(220, 200, 230), SM.SmoothPlastic, f, 0.4)
	local tr = P(Vector3.new(14, 4, 0.6), CFrame.new(-40, 3, 38), C(200, 180, 220), nil, nil, f)
	surfaceText(tr, Enum.NormalId.Back, "TRADING", "reserved · future", C(110, 80, 140))
	disc(40, 0.4, 52, 14, C(255, 230, 200), SM.SmoothPlastic, f, 0.4)
	local ev = P(Vector3.new(14, 4, 0.6), CFrame.new(40, 3, 38), C(255, 210, 160), nil, nil, f)
	surfaceText(ev, Enum.NormalId.Back, "EVENTS", "reserved · future", C(170, 100, 60))
	-- dressing: trees, flower beds, banners, benches
	for i = 0, 15 do
		local a = i * math.pi / 8
		if math.abs(math.sin(a)) > 0.25 or math.cos(a) > 0 then
			tree(math.cos(a) * 86, 0, math.sin(a) * 86, 1.2, C(95, 190, 85), f)
		end
	end
	for _, p in { { -14, 30 }, { 14, 30 }, { -14, -40 }, { 14, -40 }, { -22, -2 }, { 22, -2 } } do
		col(p[1], 0.2, p[2], 4, 1, C(150, 110, 80), SM.Wood, f)
		flowers(p[1], 1.2, p[2], f, 5)
	end
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			local z = 40 - k * 40
			P(Vector3.new(0.6, 14, 0.6), CFrame.new(s * 11, 7.2, z), C(250, 250, 250), nil, nil, f)
			P(Vector3.new(0.2, 5, 3.2), CFrame.new(s * 11, 11.5, z + 1.8), if k % 2 == 0 then C(90, 190, 255) else C(255, 200, 70), nil, nil, f)
		end
	end
	local sp = Instance.new("SpawnLocation")
	sp.Anchored = true
	sp.Size = Vector3.new(10, 1, 10)
	sp.CFrame = CFrame.lookAt(Vector3.new(0, 0.7, 50), Vector3.new(0, 0.7, 0))
	sp.Color = C(240, 230, 200)
	sp.Material = SM.SmoothPlastic
	sp.Transparency = 0.4
	sp.Name = "PlazaSpawn"
	sp.Parent = f
	-- southern boundary: wooded hills behind the spawn
	for i = -3, 3 do
		mountain(i * 40, -2, 140 + math.abs(i) * -8, 34, 55 - math.abs(i) * 5, C(110, 170, 90), f)
	end
	for _, s in { -1, 1 } do
		mountain(s * 140, -2, 40, 40, 60, C(110, 170, 90), f)
		mountain(s * 150, -2, -40, 36, 50, C(120, 175, 95), f)
	end
end

local function meadow()
	local L = M.LAYOUT.Meadow
	local f = folder("02_EmeraldMeadows")
	for _, d in { { 0, -170, 92 }, { -45, -255, 100 }, { 50, -300, 92 }, { 115, -330, 58 } } do
		disc(d[1], 0, d[2], d[3], C(124, 208, 98), SM.Grass, f, 6)
	end
	gate(L.gate, 0, "EMERALD MEADOWS", "Open · Zone 1", C(170, 130, 90), C(120, 200, 100), f, true)
	path(Vector3.new(0, 0.2, -90), Vector3.new(-5, 0.2, -200), 14, C(240, 225, 185), f)
	path(Vector3.new(-5, 0.2, -200), Vector3.new(40, 0.2, -300), 12, C(240, 225, 185), f)
	path(Vector3.new(40, 0.2, -300), Vector3.new(140, 0.2, -330), 12, C(200, 190, 170), f)
	-- stream from a small waterfall to the landmark pond, crossed by a wooden bridge
	P(Vector3.new(20, 18, 14), CFrame.new(-150, 9, -178), C(140, 140, 150), SM.Rock, nil, f)
	P(Vector3.new(8, 17, 1), CFrame.new(-143, 9, -178) * CFrame.Angles(0, math.rad(90), 0), C(130, 210, 255), SM.Glass, { Transparency = 0.2 }, f)
	path(Vector3.new(-140, 0.05, -180), Vector3.new(-5, 0.05, -205), 9, C(90, 180, 240), f, SM.Glass)
	path(Vector3.new(-5, 0.05, -205), Vector3.new(50, 0.05, -240), 9, C(90, 180, 240), f, SM.Glass)
	P(Vector3.new(16, 1, 14), CFrame.new(-4, 1.4, -204) * CFrame.Angles(0, math.rad(-10), 0), C(170, 120, 75), SM.WoodPlanks, nil, f)
	for _, s in { -1, 1 } do
		P(Vector3.new(0.8, 2.2, 14), CFrame.new(-4 + s * 7.6, 2.8, -204) * CFrame.Angles(0, math.rad(-10), 0), C(140, 95, 60), SM.Wood, nil, f)
	end
	-- landmark: emerald crystal formation in a pond
	disc(L.landmark.X, 0.25, L.landmark.Z, 24, C(90, 200, 235), SM.Glass, f, 0.5)
	for i, c in { { 0, 0, 34, 0 }, { -7, 4, 24, -18 }, { 6, -5, 22, 16 }, { 3, 8, 16, 22 }, { -5, -7, 14, -24 } } do
		crystal(L.landmark.X + c[1], 0, L.landmark.Z + c[2], c[3], if i == 1 then C(60, 235, 140) else C(110, 245, 170), f, c[4], i * 37, i == 1)
	end
	for i = 0, 9 do
		local a = i * 0.63
		flowers(L.landmark.X + math.cos(a) * 30, 0.2, L.landmark.Z + math.sin(a) * 30, f, 4)
	end
	mapLabel(L.landmark + Vector3.new(0, 52, 0), "Emerald Meadows", C(60, 160, 80))
	eggStation(L.egg, "Meadow Egg", C(255, 245, 220), C(110, 200, 100), C(160, 120, 80), SM.Wood, f)
	-- farming area marker (shard node field)
	disc(L.farm.X, 0.3, L.farm.Z, 48, C(150, 225, 120), SM.Grass, f, 0.3)
	for i = 0, 11 do
		local a = i * 0.52
		crystal(L.farm.X + math.cos(a) * (14 + i % 3 * 10), 0.3, L.farm.Z + math.sin(a) * (14 + i % 3 * 10), 3, C(120, 255, 170), f, 0, i * 30, true)
	end
	-- rounded hills, trees, rocks; rockier toward the cavern
	for i, t in { { -120, -110 }, { -130, -300 }, { -80, -350 }, { 70, -140 }, { 105, -200 }, { -100, -230 }, { 20, -370 } } do
		tree(t[1], 0, t[2], 1.3, C(100, 195, 85), f)
		tree(t[1] + 12, 0, t[2] - 8, 1, C(120, 205, 90), f)
	end
	for i, h in { { -175, -150, 40 }, { -180, -280, 44 }, { -120, -390, 40 }, { 140, -150, 38 } } do
		mountain(h[1], -2, h[2], h[3], 34, C(115, 185, 95), f)
	end
	for i = 0, 8 do
		rock(88 + i * 7, 0, -352 - (i % 3) * 10, 4 + i, C(150, 145, 150), f) -- south of the path, never on it
	end
	-- the ridge ("the Spine") that separates the meadows from Frozen Peaks
	for i = -4, 3 do
		mountain(i * 42, -2, -440 - (i % 2) * 20, 38, 70 + (i % 3) * 12, C(125, 135, 150), f, C(245, 250, 255))
	end
end

local function cavern()
	local L = M.LAYOUT.Cavern
	local f = folder("03_CrystalCavern")
	local y = L.y
	-- tunnel from the meadow: rock arch with purple/cyan crystals, ramp down to the cavern floor
	gate(L.gate, 90, "CRYSTAL CAVERN", "◆ Shards TBD · discover a Meadow Rare shard", C(120, 110, 140), C(170, 110, 255), f)
	path(Vector3.new(150, 0.2, -330), Vector3.new(215, y + 0.2, -330), 18, C(120, 110, 135), f, SM.Slate)
	for _, s in { -1, 1 } do
		P(Vector3.new(70, 34, 8), CFrame.new(185, -6, -330 + s * 14), C(95, 85, 110), SM.Rock, nil, f)
	end
	P(Vector3.new(60, 8, 36), CFrame.new(190, 14, -330), C(95, 85, 110), SM.Rock, nil, f)
	for i = 0, 5 do
		crystal(160 + i * 9, -2 - i * 3, -330 + (if i % 2 == 0 then 9 else -9), 6 + i, if i % 2 == 0 then C(190, 120, 255) else C(90, 230, 255), f, (i % 2 == 0) and 20 or -20, i * 40, true)
	end
	for _, d in { { 290, -330, 82 }, { 360, -400, 72 }, { 245, -405, 52 } } do
		disc(d[1], y, d[2], d[3], C(100, 88, 140), SM.Slate, f, 6)
	end
	-- cavern walls (the mountain shell) as a ring of rock tiers; no ceiling in the blockout so it can be viewed
	for i = 0, 17 do
		local a = i * math.pi / 9
		local rx, rz = 300 + math.cos(a) * 125, -365 + math.sin(a) * 120
		if not (math.abs(rz + 330) < 20 and rx < 220) and not (math.abs(rx - 360) < 22 and rz < -460) then
			mountain(rx, y - 2, rz, 30, 80, C(105, 95, 125), f)
		end
	end
	-- landmark: multi-coloured crystal formation (shard-style faceted crystals)
	local cols = { C(190, 110, 255), C(80, 230, 255), C(255, 120, 210), C(120, 140, 255), C(80, 255, 210) }
	for i = 0, 8 do
		local a = i * 0.7
		crystal(L.landmark.X + math.cos(a) * (i % 3) * 5, y, L.landmark.Z + math.sin(a) * (i % 3) * 5, 40 - i * 3, cols[i % 5 + 1], f, (i % 3 - 1) * 15, i * 40, i == 0)
	end
	disc(380, y + 0.25, -318, 16, C(90, 240, 255), SM.Neon, f, 0.3)
	P(Vector3.new(10, 40, 1), CFrame.new(420, y + 20, -430) * CFrame.Angles(0, math.rad(-40), 0), C(140, 220, 255), SM.Glass, { Transparency = 0.25 }, f)
	mapLabel(L.landmark + Vector3.new(0, 60, 0), "Crystal Cavern", C(120, 80, 190))
	eggStation(L.egg, "Crystal Egg", C(150, 90, 220), C(90, 230, 255), C(110, 100, 130), SM.Slate, f)
	path(Vector3.new(215, y + 0.2, -330), Vector3.new(300, y + 0.2, -340), 12, C(140, 130, 160), f, SM.Slate)
	path(Vector3.new(300, y + 0.2, -340), Vector3.new(360, y + 0.2, -455), 12, C(140, 130, 160), f, SM.Slate)
	-- exit: natural stone arch with roots and greenery, ramp up to the forest
	for i = 0, 4 do
		col(345 + i * 7, y, -455 - i * 2, 1.2, 10 + i * 3, C(110, 160, 90), SM.Grass, f)
	end
end

local function forest()
	local L = M.LAYOUT.Forest
	local f = folder("04_EnchantedForest")
	gate(L.gate, 0, "ENCHANTED FOREST", "◆ 1,000 · discover a Storm Shard (current values)", C(110, 90, 70), C(120, 220, 120), f)
	path(Vector3.new(360, -23.8, -462), Vector3.new(365, 0.2, -520), 14, C(150, 120, 90), f)
	for _, d in { { 380, -600, 92 }, { 445, -690, 82 }, { 320, -705, 72 } } do
		disc(d[1], 0, d[2], d[3], C(80, 170, 92), SM.Grass, f, 6)
	end
	path(Vector3.new(365, 0.2, -520), Vector3.new(370, 0.2, -640), 12, C(170, 140, 100), f)
	path(Vector3.new(370, 0.2, -640), Vector3.new(270, 0.2, -720), 12, C(170, 140, 100), f)
	-- landmark: giant ancient tree with an opening and glowing roots
	local t = L.landmark
	col(t.X, 0, t.Z, 13, 62, C(120, 85, 60), SM.Wood, f)
	P(Vector3.new(8, 12, 4), CFrame.new(t.X, 6, t.Z - 11.5), C(255, 220, 120), SM.Neon, nil, f)
	for _, b in { { 0, 0, 52 }, { -18, 10, 38 }, { 18, -6, 40 }, { 4, 18, 34 } } do
		ball(t.X + b[1], 68 + b[2] * 0.3, t.Z + b[2], b[3], C(70, 190, 90), SM.Grass, f)
	end
	for i = 0, 5 do
		local a = i * math.pi / 3
		P(Vector3.new(3, 2, 22), CFrame.new(t.X + math.cos(a) * 18, 1, t.Z + math.sin(a) * 18) * CFrame.Angles(0, -a + math.pi / 2, 0), C(255, 200, 110), SM.Neon, nil, f)
	end
	mapLabel(t + Vector3.new(0, 100, 0), "Enchanted Forest", C(60, 140, 70))
	-- giant mushrooms, ruins, glowing stream + bridge
	for i, m in { { 300, -620, C(255, 90, 150) }, { 330, -740, C(190, 120, 255) }, { 420, -590, C(255, 120, 100) }, { 470, -620, C(255, 90, 150) } } do
		col(m[1], 0, m[2], 2.2, 12, C(250, 240, 220), SM.SmoothPlastic, f)
		col(m[1], 12, m[2], 9, 4, m[3], SM.SmoothPlastic, f)
	end
	for i = 0, 4 do
		P(Vector3.new(4, 8 + (i % 3) * 6, 4), CFrame.new(290 + i * 8, 5, -665 + (i % 2) * 10), C(190, 185, 170), SM.Cobblestone, nil, f)
	end
	path(Vector3.new(300, 0.05, -560), Vector3.new(480, 0.05, -560), 8, C(120, 255, 220), f, SM.Neon)
	P(Vector3.new(14, 1, 12), CFrame.new(366, 1.2, -560), C(150, 105, 70), SM.WoodPlanks, nil, f)
	eggStation(L.egg, "Enchanted Egg", C(70, 150, 80), C(255, 200, 80), C(130, 95, 65), SM.Wood, f)
	for _, p in { { 290, -580 }, { 440, -760 }, { 500, -650 }, { 330, -780 }, { 470, -540 } } do
		tree(p[1], 0, p[2], 1.8, C(60, 170, 90), f)
	end
	-- transition west: evergreens and snow patches, path climbs to Frozen Peaks
	for i = 0, 5 do
		pine(285 - i * 8, 0, -695 - (i % 2) * 40, 1.4, f, i > 2)
	end
	for _, s in { { 470, -790 }, { 530, -700 }, { 520, -600 } } do
		mountain(s[1], -2, s[2], 34, 60, C(90, 130, 100), f)
	end
end

local function frozen()
	local L = M.LAYOUT.Frozen
	local f = folder("05_FrozenPeaks")
	local y = L.y
	gate(L.gate, 90, "FROZEN PEAKS", "◆ Shards TBD · discover a Fae Shard", C(200, 215, 235), C(120, 200, 255), f)
	path(Vector3.new(268, 0.2, -720), Vector3.new(195, y + 0.2, -720), 16, C(220, 230, 245), f)
	for _, d in { { 100, -705, 92 }, { 10, -765, 92 }, { -80, -805, 72 } } do
		disc(d[1], y, d[2], d[3], C(238, 246, 255), SM.Snow, f, 30)
	end
	path(Vector3.new(195, y + 0.2, -720), Vector3.new(40, y + 0.2, -740), 12, C(200, 215, 235), f)
	path(Vector3.new(40, y + 0.2, -740), Vector3.new(-120, y + 0.2, -875), 12, C(200, 215, 235), f)
	disc(60, y + 0.25, -790, 34, C(170, 220, 255), SM.Ice, f, 0.4)
	-- landmark: giant frozen waterfall against a cliff, ringed by ice formations
	local w = L.landmark
	P(Vector3.new(90, 80, 24), CFrame.new(w.X, y + 40, w.Z - 18), C(160, 175, 200), SM.Rock, nil, f)
	P(Vector3.new(30, 74, 6), CFrame.new(w.X, y + 37, w.Z - 4), C(170, 225, 255), SM.Ice, { Transparency = 0.1 }, f)
	for i = 0, 7 do
		crystal(w.X - 30 + i * 9, y, w.Z + 8 + (i % 2) * 6, 10 + (i % 3) * 8, C(150, 210, 255), f, (i % 2 == 0) and 12 or -12, i * 25)
	end
	mapLabel(w + Vector3.new(0, 95, 0), "Frozen Peaks", C(70, 130, 200))
	eggStation(L.egg, "Frost Egg", C(190, 225, 255), C(255, 255, 255), C(170, 210, 240), SM.Ice, f)
	for i = 0, 11 do
		pine(-40 + (i * 37) % 200, y, -660 - (i * 53) % 190, 1.5, f, true)
	end
	for _, m in { { 60, -620, 50, 110 }, { -60, -650, 46, 100 }, { 180, -820, 50, 120 }, { -170, -760, 50, 110 } } do
		mountain(m[1], -2, m[2], m[3], m[4], C(150, 165, 190), f, C(250, 252, 255))
	end
	-- transition north: dark rocks, steam vents, glowing cracks; passage down to Volcanic Depths
	for i = 0, 5 do
		rock(-110 - i * 4, y, -880 - i * 5, 6 + i, C(70, 62, 66), f)
		P(Vector3.new(0.6, 0.3, 8), CFrame.new(-100 - i * 6, y + 0.3, -870 - i * 4) * CFrame.Angles(0, i, 0), C(255, 120, 40), SM.Neon, nil, f)
	end
end

local function volcanic()
	local L = M.LAYOUT.Volcanic
	local f = folder("06_VolcanicDepths")
	gate(L.gate, 0, "VOLCANIC DEPTHS", "◆ 15,000 · discover a Fae Shard (current values)", C(80, 66, 70), C(255, 120, 40), f)
	path(Vector3.new(-125, 30.2, -890), Vector3.new(-135, 0.2, -955), 14, C(90, 80, 85), f, SM.Basalt)
	for _, s in { -1, 1 } do
		P(Vector3.new(12, 60, 70), CFrame.new(-125 + s * 20, 10, -920), C(70, 60, 66), SM.Basalt, nil, f)
	end
	for _, d in { { -150, -1005, 92 }, { -220, -1085, 82 }, { -90, -1100, 72 } } do
		disc(d[1], 0, d[2], d[3], C(66, 56, 60), SM.Basalt, f, 6)
	end
	path(Vector3.new(-135, 0.2, -955), Vector3.new(-140, 0.2, -1040), 12, C(120, 105, 100), f, SM.Cobblestone)
	path(Vector3.new(-140, 0.2, -1040), Vector3.new(-50, 0.2, -1112), 12, C(120, 105, 100), f, SM.Cobblestone)
	-- lava river with a stone bridge on the main path
	path(Vector3.new(-250, 0.05, -1000), Vector3.new(-30, 0.05, -1060), 12, C(255, 110, 30), f, SM.Neon)
	P(Vector3.new(18, 2, 16), CFrame.new(-140, 1, -1031), C(140, 120, 110), SM.Cobblestone, nil, f)
	-- landmark: temple beneath a volcano
	local t = L.landmark
	mountain(t.X - 20, -2, t.Z - 60, 70, 140, C(60, 50, 55), f)
	col(t.X - 20, 136, t.Z - 60, 14, 2, C(255, 100, 30), SM.Neon, f)
	for i = 0, 3 do
		P(Vector3.new(50 - i * 10, 5, 40 - i * 8), CFrame.new(t.X, 2.5 + i * 5, t.Z), C(150, 110, 90), SM.Cobblestone, nil, f)
	end
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			P(Vector3.new(3, 14, 3), CFrame.new(t.X + s * 8, 27, t.Z - 6 + k * 12), C(200, 160, 110), SM.Sandstone, nil, f)
		end
	end
	P(Vector3.new(22, 3, 18), CFrame.new(t.X, 35, t.Z), C(180, 70, 40), nil, nil, f)
	mapLabel(t + Vector3.new(0, 70, 0), "Volcanic Depths", C(180, 70, 40))
	eggStation(L.egg, "Inferno Egg", C(40, 34, 38), C(255, 130, 40), C(100, 70, 60), SM.Basalt, f)
	for i = 0, 6 do
		crystal(-60 - i * 25, 0, -1120 + (i % 2) * 20, 6 + i % 3 * 3, C(255, 150, 60), f, 10, i * 30, true)
	end
	for _, m in { { -300, -960, 50, 80 }, { -320, -1080, 50, 90 }, { -40, -1180, 44, 70 } } do
		mountain(m[1], -2, m[2], m[3], m[4], C(70, 58, 62), f)
	end
end

local function celestial()
	local L = M.LAYOUT.Celestial
	local f = folder("07_CelestialIslands")
	local y = L.y
	gate(L.gate, -90, "CELESTIAL ISLANDS", "◆ Shards TBD · discover an Inferno Shard", C(240, 230, 250), C(255, 210, 90), f)
	-- the ascent: a long rising stone stair through ruins and brightening crystals (no portal)
	local a, b = Vector3.new(-40, 0, -1112), Vector3.new(105, y, -1095)
	local steps = 24
	for i = 0, steps - 1 do
		local p = a:Lerp(b, (i + 0.5) / steps)
		P(Vector3.new(16, 2, (b - a).Magnitude / steps + 0.6), CFrame.lookAt(p, Vector3.new(b.X, p.Y, b.Z)), if i % 2 == 0 then C(230, 225, 240) else C(215, 210, 230), SM.Marble, nil, f)
		if i % 4 == 0 then
			P(Vector3.new(2.5, 10, 2.5), CFrame.new(p) * CFrame.new(0, 5, 0) * CFrame.lookAt(Vector3.zero, b - a) * CFrame.new(9, 0, 0), C(240, 225, 190), SM.Marble, nil, f)
			crystal(p.X, p.Y, p.Z + 10, 4 + i * 0.3, C(160 + i * 3, 200, 255), f, 0, i * 20, i > 12)
		end
	end
	local islands = { { 125, -1092, 40 }, { 222, -1050, 44 }, { 235, -1160, 55 }, { 345, -1225, 50 } }
	for i, d in islands do
		disc(d[1], y, d[2], d[3], C(250, 250, 255), SM.SmoothPlastic, f, 4)
		col(d[1], y - 30, d[2], d[3] * 0.75, 26, C(170, 160, 200), SM.Rock, f)
		col(d[1], y - 52, d[2], d[3] * 0.4, 22, C(150, 140, 185), SM.Rock, f)
		ball(d[1] + d[3] * 0.6, y - 20, d[2] + 10, d[3] * 0.5, C(255, 255, 255), SM.SmoothPlastic, f)
	end
	for _, pair in { { 1, 2 }, { 1, 3 }, { 3, 4 }, { 2, 3 } } do -- golden bridges
		local p1, p2 = islands[pair[1]], islands[pair[2]]
		path(Vector3.new(p1[1], y + 0.3, p1[2]), Vector3.new(p2[1], y + 0.3, p2[2]), 9, C(255, 215, 110), f)
	end
	-- landmark: observatory with a giant celestial crystal
	local o = L.landmark
	col(o.X, y, o.Z, 16, 22, C(240, 235, 250), SM.Marble, f)
	ball(o.X, y + 22, o.Z, 30, C(60, 70, 170), SM.SmoothPlastic, f)
	crystal(o.X, y + 30, o.Z, 26, C(170, 200, 255), f, 0, 45, true)
	P(Vector3.new(1, 40, 40), CFrame.new(o.X, y + 42, o.Z) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(math.rad(25), 0, 0), C(255, 210, 90), SM.SmoothPlastic, { Shape = Enum.PartType.Cylinder, Transparency = 0.5 }, f)
	mapLabel(o + Vector3.new(0, 80, 0), "Celestial Islands", C(80, 70, 170))
	eggStation(L.egg, "Celestial Egg", C(40, 50, 140), C(255, 210, 90), C(235, 230, 250), SM.Marble, f)
	for i = 0, 10 do
		ball(150 + (i * 47) % 260, y + 40 + (i % 4) * 12, -1040 - (i * 71) % 230, 3, C(255, 240, 160), SM.Neon, f)
	end
end

function M.Build(parent)
	local old = parent:FindFirstChild("WorldV2_Blockout")
	if old then
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "WorldV2_Blockout"
	for _, fn in { plaza, meadow, cavern, forest, frozen, volcanic, celestial } do
		local holder = Instance.new("Model")
		local real = root
		root = holder
		fn()
		root = real
		for _, c in holder:GetChildren() do
			c.Parent = root
		end
		task.wait()
	end
	root.Parent = parent
	-- distant backdrop ring so the world reads as enclosed
	for i = 0, 23 do
		local a = i * math.pi / 12
		local r = 980
		root = root
		mountain(100 + math.cos(a) * r, -10, -600 + math.sin(a) * r * 1.05, 120, 180 + (i % 3) * 40, C(150, 160, 185), root, C(240, 245, 255))
	end
	return root
end

return M
