--!strict
-- Scanner upgrade tree window (and the Modules tab). Pan by dragging, zoom with the wheel or a pinch.
-- Purely a view: node states come from the server's "Nodes" attribute; buying goes through the Shop remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("EchoConfig"))
local Tree = require(Shared:WaitForChild("TreeConfig"))
local shopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shop") :: RemoteEvent
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local DARK = Color3.fromRGB(16, 18, 30)
local PANEL = Color3.fromRGB(28, 32, 52)
local OFF = Color3.fromRGB(70, 72, 92)
local GOOD = Color3.fromRGB(70, 190, 120)
local WHITE = Color3.new(1, 1, 1)
-- Icon from what the node does, so nodes read at a glance.
local function iconFor(n: Tree.Node): string
	local e = n.effect
	if n.branch == "Core" then
		return if n.cost == 0 then "💠" else "🎯"
	elseif e.walkSpeed then
		return "👟"
	elseif e.autoPulse then
		return "🔁"
	elseif e.autoPickup then
		return "🤲"
	elseif e.cooldownMult then
		return "⏱️"
	elseif e.strength then
		return "⚡"
	elseif e.pickup or e.pickupPct then
		return "🧲"
	elseif e.revealSecs then
		return "⏳"
	elseif e.shardPct then
		return "💰"
	end
	return "📡"
end
local COL_W, ROW_H, NODE = 150, 112, 70

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	for k, v in props do
		(inst :: any)[k] = v
	end
	inst.Parent = parent
	return inst
end
local function round(inst: Instance, r: UDim)
	new("UICorner", { CornerRadius = r }, inst)
end
local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end
local function label(text: string, props: { [string]: any }, parent: Instance): TextLabel
	local l = new("TextLabel", { BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextColor3 = WHITE, TextScaled = true, Text = text }, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

local gui = new("ScreenGui", { Name = "TreeGui", ResetOnSpawn = false, Enabled = false, DisplayOrder = 5 }, playerGui)
local window = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.86),
	BackgroundColor3 = DARK,
}, gui)
round(window, UDim.new(0, 16))
new("UISizeConstraint", { MaxSize = Vector2.new(1180, 760) }, window)
new("UIStroke", { Color = Color3.fromRGB(90, 160, 255), Thickness = 2, Transparency = 0.4 }, window)

local header = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1 }, window)
local function headerButton(text: string, x: number, w: number): TextButton
	local b = new("TextButton", {
		Position = UDim2.fromOffset(x, 8),
		Size = UDim2.fromOffset(w, 36),
		BackgroundColor3 = OFF,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = WHITE,
		Text = text,
	}, header)
	round(b, UDim.new(0, 10))
	new("UIPadding", { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7) }, b)
	return b
end
local treeTabBtn = headerButton("SCANNER TREE", 12, 170)
local modTabBtn = headerButton("MODULES", 190, 120)
local centerBtn = headerButton("🎯 CENTER", 318, 120)
local shardLabel = label("", { Position = UDim2.new(1, -330, 0, 12), Size = UDim2.fromOffset(260, 28), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 220, 110) }, header)
local close = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 8),
	Size = UDim2.fromOffset(36, 36),
	BackgroundColor3 = OFF,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextScaled = true,
	TextColor3 = WHITE,
}, header)
round(close, UDim.new(1, 0))

-- Body: canvas (left) and details (right). On narrow screens the details panel gets narrower.
local body = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1 }, window)
local canvas = new("Frame", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -300, 1, -10),
	BackgroundColor3 = Color3.fromRGB(10, 12, 22),
	ClipsDescendants = true,
	Active = true,
}, body)
round(canvas, UDim.new(0, 12))
local hint = label("Drag to move  •  scroll or pinch to zoom", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -6),
	Size = UDim2.fromOffset(320, 18),
	TextColor3 = Color3.fromRGB(150, 160, 200),
	Font = Enum.Font.Gotham,
	ZIndex = 5,
}, canvas)
local _ = hint

-- Radial layout: PULSE Core in the middle, Signal Calibration just above it, and each branch growing
-- outward along its own diagonal. Depth = steps from the core; a second chain in a branch (Movement Speed)
-- fans out at a slight angle. Positions are computed, so adding nodes needs no layout work.
local BRANCH_ANGLE = { Detection = 225, Power = 315, Collection = 135, Efficiency = 45 } -- screen degrees
local depthOf: { [string]: number } = {}
local function depth(id: string): number
	if depthOf[id] then
		return depthOf[id]
	end
	local d = 0
	for _, req in Tree.NODES[id].requires do
		d = math.max(d, depth(req) + 1)
	end
	depthOf[id] = d
	return d
end
local branchMinX: { [string]: number } = {}
for _, n in Tree.NODES do
	branchMinX[n.branch] = math.min(branchMinX[n.branch] or math.huge, n.x)
end
local CENTER = 1150
local boardSize = Vector2.new(CENTER * 2, CENTER * 2)
local board = new("Frame", { Size = UDim2.fromOffset(boardSize.X, boardSize.Y), BackgroundTransparency = 1 }, canvas)
local zoom = new("UIScale", { Scale = 0.62 }, board)

local details = new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 0),
	Size = UDim2.new(0, 280, 1, -10),
	BackgroundColor3 = PANEL,
}, body)
round(details, UDim.new(0, 12))
local dBar = new("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.fromRGB(90, 160, 255), BorderSizePixel = 0 }, details)
round(dBar, UDim.new(0, 3))
local dTitle = label("", { Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 30), TextXAlignment = Enum.TextXAlignment.Left }, details)
local dBranch = label("", { Position = UDim2.fromOffset(14, 46), Size = UDim2.new(1, -28, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham }, details)
local dBlurb = label("", {
	Position = UDim2.fromOffset(14, 72),
	Size = UDim2.new(1, -28, 0, 46),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextScaled = false,
	TextSize = 20,
	TextWrapped = true,
}, details)
local dReq = label("", {
	Position = UDim2.fromOffset(14, 120),
	Size = UDim2.new(1, -28, 0, 56),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextScaled = false,
	TextSize = 16,
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextColor3 = Color3.fromRGB(190, 195, 225),
}, details)
local dStats = label("", {
	Position = UDim2.fromOffset(14, 180),
	Size = UDim2.new(1, -28, 0, 44),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextScaled = false,
	TextSize = 16,
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextColor3 = Color3.fromRGB(160, 220, 255),
}, details)
local buy = new("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.new(1, -28, 0, 54),
	BackgroundColor3 = GOOD,
	Font = Enum.Font.GothamBlack,
	TextScaled = true,
	TextColor3 = WHITE,
	Text = "BUY",
}, details)
round(buy, UDim.new(0, 12))
new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, buy)

local function ownedSet(): { [string]: boolean }
	local set = { [Tree.ROOT] = true }
	local attr = player:GetAttribute("Nodes")
	if type(attr) == "string" then
		for _, id in string.split(attr, ",") do
			set[id] = true
		end
	end
	return set
end

local function state(owned: { [string]: boolean }, id: string): string
	if owned[id] then
		return "owned"
	end
	for _, req in Tree.NODES[id].requires do
		if not owned[req] then
			return "locked"
		end
	end
	return "available"
end

local function pos(n: Tree.Node): Vector2
	local id = n.name
	for key, node in Tree.NODES do
		if node == n then
			id = key
		end
	end
	if n.branch == "Core" then
		return Vector2.new(CENTER, CENTER - (if n.cost == 0 then 0 else 95))
	end
	local lane = (n.x - (branchMinX[n.branch] or n.x)) / 2
	local a = math.rad(BRANCH_ANGLE[n.branch] + lane * 22)
	local r = 120 + (depth(id) - 1) * 108
	return Vector2.new(CENTER + math.cos(a) * r, CENTER + math.sin(a) * r)
end
local _ = COL_W + ROW_H -- grid constants kept for the node size math below

-- Background: soft radial glow behind the core, and a header for each branch along its diagonal.
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(26, 30, 56), Color3.fromRGB(8, 10, 20)), Rotation = 90 }, canvas)
do
	local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CENTER, CENTER), Size = UDim2.fromOffset(700, 700), BackgroundColor3 = Color3.fromRGB(60, 120, 220), BackgroundTransparency = 0.82 }, board)
	round(glow, UDim.new(1, 0))
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }) }, glow)
	for branch, angle in BRANCH_ANGLE do
		local b = Tree.BRANCHES[branch]
		local a = math.rad(angle)
		-- above the first node for the upper branches, below its name for the lower ones
		local first = Vector2.new(CENTER + math.cos(a) * 120, CENTER + math.sin(a) * 120)
		-- beside the first node, on the outer side, clear of the chain and the core
		local side = if math.cos(a) < 0 then -1 else 1
		label(string.upper(b.name), {
			AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5),
			Position = UDim2.fromOffset(first.X + side * (NODE / 2 + 14), first.Y + (if math.sin(a) < 0 then 12 else -12)),
			Size = UDim2.fromOffset(200, 18),
			TextColor3 = rgb(b.color),
			Font = Enum.Font.GothamBlack,
			Rotation = 0,
		}, board)
	end
end

-- Lines first (under the nodes).
type Line = { frame: Frame, child: string }
local lines: { Line } = {}
for _, id in Tree.ORDER do
	local n = Tree.NODES[id]
	for _, req in n.requires do
		local a, b = pos(Tree.NODES[req]), pos(n)
		local d = b - a
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
			Size = UDim2.fromOffset(d.Magnitude, 4),
			Rotation = math.deg(math.atan2(d.Y, d.X)),
			BorderSizePixel = 0,
			BackgroundColor3 = OFF,
		}, board)
		table.insert(lines, { frame = f, child = id })
	end
end

type NodeView = { button: TextButton, stroke: UIStroke, scale: UIScale, lock: TextLabel }
local views: { [string]: NodeView } = {}
local selected = "Calibration"

local function showDetails()
	local n = Tree.NODES[selected]
	local owned = ownedSet()
	local st = state(owned, selected)
	local branch = Tree.BRANCHES[n.branch]
	dTitle.Text = n.name
	dBranch.Text = branch.name .. " branch"
	dBranch.TextColor3 = rgb(branch.color)
	dBar.BackgroundColor3 = rgb(branch.color)
	dBlurb.Text = n.blurb
	local reqNames = {}
	for _, req in n.requires do
		table.insert(reqNames, (if owned[req] then "✓ " else "✗ ") .. Tree.NODES[req].name)
	end
	dReq.Text = if #reqNames > 0 then "Requires:\n" .. table.concat(reqNames, "\n") else "Starting point"
	dStats.Text = string.format(
		"Now: reveal %.1f · pickup %.1f\nstrength %s · cooldown %.2f s",
		player:GetAttribute("Radius") or 0,
		player:GetAttribute("Pickup") or 0,
		tostring(player:GetAttribute("Strength") or 0),
		player:GetAttribute("Cooldown") or 0
	)
	local shards = player:GetAttribute("Shards") or 0
	if st == "owned" then
		buy.Text, buy.BackgroundColor3, buy.Active, buy.AutoButtonColor = "OWNED", OFF, false, false
	elseif st == "locked" then
		buy.Text, buy.BackgroundColor3, buy.Active, buy.AutoButtonColor = "LOCKED  ◆" .. n.cost, OFF, false, false
	else
		local can = shards >= n.cost
		buy.Text = (if can then "BUY  ◆" else "NEED  ◆") .. n.cost
		buy.BackgroundColor3, buy.Active, buy.AutoButtonColor = if can then GOOD else OFF, can, can
	end
end

local function refresh()
	local owned = ownedSet()
	local shards = player:GetAttribute("Shards") or 0
	shardLabel.Text = "◆ " .. shards
	for id, v in views do
		local n = Tree.NODES[id]
		local color = rgb(Tree.BRANCHES[n.branch].color)
		local st = state(owned, id)
		v.lock.Visible = st == "locked"
		-- progressive: show owned and buyable nodes, plus one step beyond; the rest appear as you grow
		local near = st ~= "locked"
		if not near then
			for _, req in n.requires do
				near = near or state(owned, req) ~= "locked"
			end
		end
		v.button.Visible = near
		if st == "owned" then
			v.button.BackgroundColor3 = color
			v.button.TextColor3 = DARK
			v.stroke.Color, v.stroke.Transparency, v.stroke.Thickness = WHITE, 0.3, 2
		elseif st == "available" then
			v.button.BackgroundColor3 = PANEL
			v.button.TextColor3 = color
			v.stroke.Color, v.stroke.Thickness = color, if shards >= n.cost then 4 else 2
			v.stroke.Transparency = 0
		else
			v.button.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
			v.button.TextColor3 = OFF
			v.stroke.Color, v.stroke.Transparency, v.stroke.Thickness = OFF, 0.4, 2
		end
		v.stroke.Enabled = true
		if id == selected then
			v.stroke.Color, v.stroke.Thickness, v.stroke.Transparency = Color3.fromRGB(255, 255, 160), 5, 0
		end
	end
	for _, l in lines do
		local n = Tree.NODES[l.child]
		l.frame.Visible = views[l.child] ~= nil and views[l.child].button.Visible
		l.frame.BackgroundColor3 = if owned[l.child] then rgb(Tree.BRANCHES[n.branch].color) else OFF
		l.frame.BackgroundTransparency = if owned[l.child] then 0 else 0.4
	end
	showDetails()
end

for _, id in Tree.ORDER do
	local n = Tree.NODES[id]
	local p = pos(n)
	local b = new("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(p.X, p.Y),
		Size = UDim2.fromOffset(NODE, NODE),
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		Text = iconFor(n),
		AutoButtonColor = true,
		ZIndex = 2,
	}, board)
	round(b, UDim.new(1, 0))
	new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, b)
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	local scale = new("UIScale", {}, b)
	new("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 190)), Rotation = 90 }, b)
	b.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.12 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	label(n.name, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 18),
		Size = UDim2.fromOffset(140, 18),
		Font = Enum.Font.GothamBold,
		TextColor3 = Color3.fromRGB(210, 215, 240),
		ZIndex = 2,
	}, b)
	local lock = label("🔒", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 10, 0, -10), Size = UDim2.fromOffset(22, 22), ZIndex = 3 }, b)
	views[id] = { button = b, stroke = stroke, scale = scale, lock = lock }
	b.Activated:Connect(function()
		selected = id
		refresh()
	end)
end

buy.Activated:Connect(function()
	shopRemote:FireServer("node", selected)
end)

-- Unlock animation: the node pops and a ring bursts out when the server confirms the purchase.
local lastOwned = ownedSet()
player:GetAttributeChangedSignal("Nodes"):Connect(function()
	local now = ownedSet()
	for id in now do
		local v = views[id]
		if not lastOwned[id] and v then
			v.scale.Scale = 1.5
			TweenService:Create(v.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			local ring = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = v.button.Position,
				Size = UDim2.fromOffset(NODE, NODE),
				BackgroundTransparency = 1,
				ZIndex = 1,
			}, board)
			round(ring, UDim.new(1, 0))
			local rs = new("UIStroke", { Color = Color3.fromRGB(255, 240, 150), Thickness = 4 }, ring)
			TweenService:Create(ring, TweenInfo.new(0.6), { Size = UDim2.fromOffset(NODE * 2.6, NODE * 2.6) }):Play()
			TweenService:Create(rs, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			task.delay(0.65, ring.Destroy, ring)
		end
	end
	lastOwned = now
	refresh()
end)
player.AttributeChanged:Connect(function(name)
	if gui.Enabled and (name == "Shards" or name == "Radius" or name == "Pickup" or name == "Strength" or name == "Cooldown") then
		refresh()
	end
end)

-- Pan and zoom.
local function clampBoard(p: Vector2): Vector2
	local s = zoom.Scale
	local view = canvas.AbsoluteSize
	local w, h = boardSize.X * s, boardSize.Y * s
	local lowX, lowY = math.min(0, view.X - w - 40), math.min(0, view.Y - h - 40)
	return Vector2.new(math.clamp(p.X, lowX, 40), math.clamp(p.Y, lowY, 40))
end
local function setBoard(p: Vector2)
	local c = clampBoard(p)
	board.Position = UDim2.fromOffset(c.X, c.Y)
end
local function centerOn(id: string)
	local p = pos(Tree.NODES[id]) * zoom.Scale
	local view = canvas.AbsoluteSize
	setBoard(Vector2.new(view.X / 2 - p.X, view.Y / 2 - p.Y))
end
centerBtn.Activated:Connect(function()
	centerOn(Tree.ROOT)
end)
local function zoomBy(factor: number, anchor: Vector2)
	local old = zoom.Scale
	local new_ = math.clamp(old * factor, 0.45, 1.6)
	local bp = Vector2.new(board.Position.X.Offset, board.Position.Y.Offset)
	local local_ = anchor - canvas.AbsolutePosition
	-- keep the point under the cursor/fingers still
	local world = (local_ - bp) / old
	zoom.Scale = new_
	setBoard(local_ - world * new_)
end

local dragging: InputObject? = nil
local dragStart, boardStart = Vector2.zero, Vector2.zero
canvas.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = input
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		boardStart = Vector2.new(board.Position.X.Offset, board.Position.Y.Offset)
	end
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	if not gui.Enabled then
		return
	end
	if dragging and (input == dragging or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		setBoard(boardStart + (p - dragStart))
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		local m = UserInputService:GetMouseLocation()
		local a, s = canvas.AbsolutePosition, canvas.AbsoluteSize
		if m.X >= a.X and m.X <= a.X + s.X and m.Y >= a.Y and m.Y <= a.Y + s.Y then
			zoomBy(if input.Position.Z > 0 then 1.12 else 1 / 1.12, m)
		end
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	if input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 then
		dragging = nil
	end
end)
local lastPinch = 1
UserInputService.TouchPinch:Connect(function(touches: { Vector2 }, scale: number, _: number, st: Enum.UserInputState)
	if not gui.Enabled or #touches < 2 then
		return
	end
	if st == Enum.UserInputState.Begin then
		lastPinch = 1
		dragging = nil
	end
	zoomBy(scale / lastPinch, (touches[1] + touches[2]) / 2)
	lastPinch = scale
end)

-- Modules tab: the three scanner modules, one active.
local modules = new("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 0),
	Size = UDim2.new(1, -300, 1, -10),
	BackgroundColor3 = Color3.fromRGB(10, 12, 22),
	Visible = false,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, body)
round(modules, UDim.new(0, 12))
new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, modules)
new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, modules)
type ModRow = { name: TextLabel, detail: TextLabel, up: TextButton, use: TextButton }
local modRows: { [string]: ModRow } = {}
for i, id in Config.MODULE_ORDER do
	local mod = Config.MODULES[id]
	local f = new("Frame", { Size = UDim2.new(1, -10, 0, 76), BackgroundColor3 = PANEL, LayoutOrder = i }, modules)
	round(f, UDim.new(0, 10))
	local name = label("", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -300, 0, 30), TextXAlignment = Enum.TextXAlignment.Left }, f)
	local detail = label(mod.blurb, { Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -300, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham }, f)
	local up = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.5, 0), Size = UDim2.fromOffset(170, 48), Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE }, f)
	round(up, UDim.new(0, 10))
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, up)
	local use = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(88, 48), Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = WHITE }, f)
	round(use, UDim.new(0, 10))
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, use)
	up.Activated:Connect(function()
		shopRemote:FireServer("module", id)
	end)
	use.Activated:Connect(function()
		shopRemote:FireServer("use_module", if player:GetAttribute("Module") == id then nil else id)
	end)
	modRows[id] = { name = name, detail = detail, up = up, use = use }
end
local function refreshModules()
	for id, r in modRows do
		local lvl = player:GetAttribute("Mod_" .. id) or 0
		r.name.Text = string.format("%s  Lv %d/%d", Config.MODULES[id].name, lvl, Config.MODULE_MAX_LEVEL)
		local cost = player:GetAttribute("ModCost_" .. id) or ""
		local e, sh = string.match(cost, "^(%d+),(%d+)$")
		if e == nil then
			r.up.Text, r.up.BackgroundColor3, r.up.Active = "MAX", OFF, false
		else
			local can = (player:GetAttribute("Essence") or 0) >= tonumber(e) :: number and (player:GetAttribute("Shards") or 0) >= tonumber(sh) :: number
			r.up.Text = string.format("%s ✨%s ◆%s", if lvl == 0 then "CRAFT" else "UP", e, sh)
			r.up.BackgroundColor3, r.up.Active = if can then GOOD else OFF, can
		end
		r.use.Visible = lvl > 0
		local on = player:GetAttribute("Module") == id
		r.use.Text, r.use.BackgroundColor3 = if on then "ON" else "USE", if on then Color3.fromRGB(60, 140, 220) else OFF
	end
end
player.AttributeChanged:Connect(function(name)
	if gui.Enabled and (string.find(name, "^Mod") or name == "Essence" or name == "Shards") then
		refreshModules()
	end
end)

local function showTab(which: string)
	canvas.Visible = which == "tree"
	modules.Visible = which == "modules"
	treeTabBtn.BackgroundColor3 = if which == "tree" then Color3.fromRGB(60, 140, 220) else OFF
	modTabBtn.BackgroundColor3 = if which == "modules" then Color3.fromRGB(60, 140, 220) else OFF
	refreshModules()
end
treeTabBtn.Activated:Connect(function()
	showTab("tree")
end)
modTabBtn.Activated:Connect(function()
	showTab("modules")
end)

-- Opened from the HUD's TREE button; only one window is open at a time (PlayerGui "OpenWindow").
local function setOpen(open: boolean)
	gui.Enabled = open
	if open then
		showTab("tree")
		refresh()
		task.spawn(function()
			for _ = 1, 20 do -- wait until the canvas has its real size, then centre on the core
				if canvas.AbsoluteSize.X > 0 then
					break
				end
				task.wait()
			end
			task.wait()
			centerOn(Tree.ROOT)
		end)
	end
end
close.Activated:Connect(function()
	playerGui:SetAttribute("OpenWindow", "")
end)
playerGui:GetAttributeChangedSignal("OpenWindow"):Connect(function()
	setOpen(playerGui:GetAttribute("OpenWindow") == "tree")
end)
