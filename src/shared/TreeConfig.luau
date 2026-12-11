--!strict
-- Scanner upgrade tree: PULSE Core -> Signal Calibration -> four branches.
-- Every node has a real effect, read by EchoRules.Stats. x/y place the node in the tree UI (grid units).
-- Range and Strength I-II keep the prototype's numbers and prices (15 x1.6, 60 x3).

export type Effect = {
	reveal: number?, -- studs added to reveal radius
	revealPct: number?, -- reveal radius x(1 + sum)
	strength: number?,
	pickup: number?, -- studs added to pickup radius
	pickupPct: number?,
	revealSecs: number?, -- seconds added to every reveal
	cooldownMult: number?, -- multiplies the cooldown
	shardPct: number?, -- extra Shards per collect
	autoPickup: boolean?,
	autoPulse: boolean?,
	walkSpeed: number?, -- added to the base walk speed
}
export type Node = {
	name: string,
	branch: string, -- "Core" | "Detection" | "Power" | "Collection" | "Efficiency"
	cost: number,
	requires: { string },
	effect: Effect,
	blurb: string,
	x: number,
	y: number,
}

local TreeConfig = {}

TreeConfig.BASE_PICKUP = 10 -- studs; reveal starts at EchoConfig.PULSE.baseRadius (16)
TreeConfig.BASE_WALK = 16 -- Roblox default
TreeConfig.MAX_WALK = 26 -- cap after every Movement Speed node
TreeConfig.MIN_COOLDOWN = 0.3
TreeConfig.ROOT = "Core"

TreeConfig.BRANCHES = {
	Core = { name = "Core", color = { 200, 210, 255 } },
	Detection = { name = "Detection", color = { 90, 200, 255 } },
	Power = { name = "Power", color = { 255, 120, 90 } },
	Collection = { name = "Collection", color = { 120, 230, 140 } },
	Efficiency = { name = "Efficiency & Mobility", color = { 255, 210, 90 } },
}

local function node(name: string, branch: string, cost: number, requires: { string }, effect: Effect, blurb: string, x: number, y: number): Node
	return { name = name, branch = branch, cost = cost, requires = requires, effect = effect, blurb = blurb, x = x, y = y }
end

TreeConfig.NODES = {
	Core = node("PULSE Core", "Core", 0, {}, {}, "Your scanner. Everything grows from here.", 0, 0),
	Calibration = node("Signal Calibration", "Core", 5, { "Core" }, { reveal = 1 }, "Reveal radius +1", 0, 1),

	-- A: Detection (reveal more, wider)
	Reveal1 = node("Reveal Radius I", "Detection", 15, { "Calibration" }, { reveal = 5 }, "Reveal radius +5", -3, 2),
	Reveal2 = node("Reveal Radius II", "Detection", 24, { "Reveal1" }, { reveal = 5 }, "Reveal radius +5", -3, 3),
	Reveal3 = node("Reveal Radius III", "Detection", 38, { "Reveal2" }, { reveal = 5 }, "Reveal radius +5", -3, 4),
	EchoClarity = node("Echo Clarity", "Detection", 50, { "Reveal3" }, { revealPct = 0.1 }, "Reveal radius +10%", -3, 5),
	Reveal4 = node("Reveal Radius IV", "Detection", 61, { "EchoClarity" }, { reveal = 5 }, "Reveal radius +5", -3, 6),
	Reveal5 = node("Reveal Radius V", "Detection", 98, { "Reveal4" }, { reveal = 5 }, "Reveal radius +5", -3, 7),
	EchoPersistence = node("Echo Persistence", "Detection", 2500, { "Reveal5" }, { revealSecs = 2 }, "Reveals last 2 s longer", -3, 8),
	AdvancedDetection = node("Advanced Detection", "Detection", 20000, { "EchoPersistence" }, { revealPct = 0.15 }, "Reveal radius +15%", -3, 9),

	-- B: Power (crack harder relics). Strength 6 by upgrades alone covers every zone's hardest relic (5).
	Strength1 = node("Strength I", "Power", 60, { "Calibration" }, { strength = 1 }, "Strength +1", -1, 2),
	Strength2 = node("Strength II", "Power", 180, { "Strength1" }, { strength = 1 }, "Strength +1", -1, 3),
	Resonance = node("Resonance Control", "Power", 1500, { "Strength2" }, { strength = 1 }, "Strength +1 (cracks hardness 4)", -1, 4),
	HardRelic = node("Hard Relic Analysis", "Power", 8000, { "Resonance" }, { strength = 1 }, "Strength +1 (cracks hardness 5)", -1, 5),
	PowerMastery = node("Advanced Power Mastery", "Power", 50000, { "HardRelic" }, { strength = 1 }, "Strength +1", -1, 6),

	-- C: Collection (pickup radius, independent of reveal radius)
	Pickup1 = node("Pickup Radius I", "Collection", 30, { "Calibration" }, { pickup = 3 }, "Pickup radius +3", 1, 2),
	Pickup2 = node("Pickup Radius II", "Collection", 90, { "Pickup1" }, { pickup = 3 }, "Pickup radius +3", 1, 3),
	Pickup3 = node("Pickup Radius III", "Collection", 300, { "Pickup2" }, { pickup = 3 }, "Pickup radius +3", 1, 4),
	MagneticReach = node("Magnetic Reach", "Collection", 1200, { "Pickup3" }, { pickupPct = 0.2 }, "Pickup radius +20%", 1, 5),
	Pickup4 = node("Pickup Radius IV", "Collection", 4000, { "MagneticReach" }, { pickup = 3 }, "Pickup radius +3", 1, 6),
	Pickup5 = node("Pickup Radius V", "Collection", 12000, { "Pickup4" }, { pickup = 3 }, "Pickup radius +3", 1, 7),
	CollectEfficiency = node("Advanced Collection Efficiency", "Collection", 40000, { "Pickup5" }, { shardPct = 0.05 }, "+5% Shards from relics", 1, 8),

	-- D: Efficiency & Mobility (convenience early, then cooldown and movement speed)
	AutoPickup = node("Auto Pickup", "Efficiency", 15, { "Calibration" }, { autoPickup = true }, "Revealed relics in pickup range are collected as you move", 3, 2),
	AutoPulse = node("Auto PULSE", "Efficiency", 75, { "AutoPickup" }, { autoPulse = true }, "PULSE fires by itself whenever it is ready", 3, 3),
	CooldownTuning = node("Cooldown Tuning", "Efficiency", 600, { "AutoPulse" }, { cooldownMult = 0.85 }, "Cooldown -15%", 3, 4),
	RapidEcho = node("Rapid Echo", "Efficiency", 5000, { "CooldownTuning" }, { cooldownMult = 0.9 }, "Cooldown -10%", 3, 5),
	PulseEfficiency = node("Advanced PULSE Efficiency", "Efficiency", 30000, { "RapidEcho" }, { cooldownMult = 0.85 }, "Cooldown -15%", 3, 6),
	Speed1 = node("Movement Speed I", "Efficiency", 40, { "AutoPickup" }, { walkSpeed = 2 }, "Walk speed +2 (16 -> 18)", 5, 3),
	Speed2 = node("Movement Speed II", "Efficiency", 150, { "Speed1" }, { walkSpeed = 2 }, "Walk speed +2", 5, 4),
	Speed3 = node("Movement Speed III", "Efficiency", 600, { "Speed2" }, { walkSpeed = 2 }, "Walk speed +2", 5, 5),
	Speed4 = node("Movement Speed IV", "Efficiency", 2500, { "Speed3" }, { walkSpeed = 2 }, "Walk speed +2", 5, 6),
	Speed5 = node("Movement Speed V", "Efficiency", 10000, { "Speed4" }, { walkSpeed = 2 }, "Walk speed +2 (max 26)", 5, 7),
} :: { [string]: Node }

-- Display and validation order.
TreeConfig.ORDER = {
	"Core", "Calibration",
	"Reveal1", "Reveal2", "Reveal3", "EchoClarity", "Reveal4", "Reveal5", "EchoPersistence", "AdvancedDetection",
	"Strength1", "Strength2", "Resonance", "HardRelic", "PowerMastery",
	"Pickup1", "Pickup2", "Pickup3", "MagneticReach", "Pickup4", "Pickup5", "CollectEfficiency",
	"AutoPickup", "AutoPulse", "CooldownTuning", "RapidEcho", "PulseEfficiency",
	"Speed1", "Speed2", "Speed3", "Speed4", "Speed5",
}

-- v2 saves stored Range and Strength levels; these are the nodes each level maps to.
TreeConfig.LEGACY = {
	Range = { "Reveal1", "Reveal2", "Reveal3", "Reveal4", "Reveal5" },
	Strength = { "Strength1", "Strength2" },
}

return TreeConfig
