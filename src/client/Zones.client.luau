--!strict
-- Local lighting per zone, switched when the server changes the player's "Zone" attribute.
-- The Cavern values mirror Cavern.server so arriving back looks the same as joining.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

type Preset = { ambient: Color3, outdoor: Color3, fog: Color3, decay: Color3, density: number }
local PRESETS: { [string]: Preset } = {
	Hub = { -- Echo Haven: a calm, bright twilight so the stations read clearly
		ambient = Color3.fromRGB(150, 150, 185),
		outdoor = Color3.fromRGB(140, 140, 175),
		fog = Color3.fromRGB(90, 100, 150),
		decay = Color3.fromRGB(60, 60, 100),
		density = 0.18,
	},
	Cavern = {
		ambient = Color3.fromRGB(85, 90, 125),
		outdoor = Color3.fromRGB(70, 75, 105),
		fog = Color3.fromRGB(40, 50, 80),
		decay = Color3.fromRGB(20, 20, 40),
		density = 0.25,
	},
	Forest = {
		ambient = Color3.fromRGB(80, 115, 95),
		outdoor = Color3.fromRGB(70, 105, 85),
		fog = Color3.fromRGB(40, 75, 60),
		decay = Color3.fromRGB(20, 40, 30),
		density = 0.3,
	},
	Volcanic = {
		ambient = Color3.fromRGB(120, 80, 70),
		outdoor = Color3.fromRGB(100, 65, 55),
		fog = Color3.fromRGB(90, 40, 30),
		decay = Color3.fromRGB(50, 20, 15),
		density = 0.3,
	},
}

local function apply()
	local zone = player:GetAttribute("Zone")
	local p = PRESETS[if type(zone) == "string" then zone else "Hub"] or PRESETS.Hub
	local info = TweenInfo.new(1)
	TweenService:Create(Lighting, info, { Ambient = p.ambient, OutdoorAmbient = p.outdoor }):Play()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere then
		TweenService:Create(atmosphere, info, { Color = p.fog, Decay = p.decay, Density = p.density }):Play()
	end
end

player:GetAttributeChangedSignal("Zone"):Connect(apply)
apply()
