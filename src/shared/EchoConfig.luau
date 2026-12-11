--!strict
-- Echo Hunters M1 content. Tune numbers here; logic lives in EchoRules.

local EchoConfig = {}

EchoConfig.PULSE = {
	baseRadius = 16, -- studs (v1.2: 14 -> 16 so the first minutes feel quicker)
	baseStrength = 1, -- relics with hardness <= strength can be collected
	baseCooldown = 0.9, -- seconds (v1.2: 1.2 -> 0.9)
	collectReach = 12, -- studs from the character to a relic
	revealSeconds = 8, -- how long a pulse keeps a relic revealed
}

export type NodeDef = {
	id: string,
	name: string,
	rarity: string,
	zone: string,
	hardness: number,
	value: number,
	weight: number,
	color: { number },
}

EchoConfig.NODE_ORDER = {
	"EmberShard",
	"TideGlass",
	"MoonPearl",
	"StormCore",
	"EchoHeart",
	"MossSprout",
	"DewLantern",
	"ThornCrown",
	"FaeBloom",
	"ElderSeed",
	"CinderFlake",
	"ObsidianTear",
	"MagmaPearl",
	"PhoenixAsh",
	"InfernoCore",
}
-- SHARD NODES: the farming resource. PULSE reveals them; Auto Pickup / pulses in pickup range collect them
-- for Shards. (Ids are the original relic ids so existing saves and counts carry over; only names changed.)
-- Inventory RELICS are a separate, rarer system: see EchoConfig.RELICS further down.
EchoConfig.NODES = {
	EmberShard = {
		name = "Ember Shard",
		rarity = "Common",
		zone = "Cavern",
		hardness = 1,
		value = 5,
		weight = 50,
		color = { 255, 150, 70 },
	},
	TideGlass = {
		name = "Tide Shard",
		rarity = "Uncommon",
		zone = "Cavern",
		hardness = 1,
		value = 12,
		weight = 28,
		color = { 70, 210, 255 },
	},
	MoonPearl = {
		name = "Moon Shard",
		rarity = "Rare",
		zone = "Cavern",
		hardness = 2,
		value = 40,
		weight = 14,
		color = { 225, 230, 255 },
	},
	StormCore = {
		name = "Storm Shard",
		rarity = "Epic",
		zone = "Cavern",
		hardness = 3,
		value = 120,
		weight = 6,
		color = { 170, 90, 255 },
	},
	EchoHeart = {
		name = "Echo Heart Shard",
		rarity = "Legendary",
		zone = "Cavern",
		hardness = 4,
		value = 400,
		weight = 2,
		color = { 255, 80, 200 },
	},
	-- Enchanted Forest: harder and richer.
	MossSprout = {
		name = "Moss Shard",
		rarity = "Common",
		zone = "Forest",
		hardness = 2,
		value = 30,
		weight = 50,
		color = { 120, 220, 90 },
	},
	DewLantern = {
		name = "Dew Shard",
		rarity = "Uncommon",
		zone = "Forest",
		hardness = 2,
		value = 70,
		weight = 28,
		color = { 150, 240, 255 },
	},
	ThornCrown = {
		name = "Thorn Shard",
		rarity = "Rare",
		zone = "Forest",
		hardness = 3,
		value = 200,
		weight = 14,
		color = { 200, 255, 120 },
	},
	FaeBloom = {
		name = "Fae Shard",
		rarity = "Epic",
		zone = "Forest",
		hardness = 4,
		value = 600,
		weight = 6,
		color = { 255, 140, 230 },
	},
	ElderSeed = {
		name = "Elder Shard",
		rarity = "Legendary",
		zone = "Forest",
		hardness = 5,
		value = 2000,
		weight = 2,
		color = { 255, 230, 120 },
	},
	-- Volcanic Depths: the hardest relics, and reveals fade faster in the heat.
	CinderFlake = {
		name = "Cinder Shard",
		rarity = "Common",
		zone = "Volcanic",
		hardness = 3,
		value = 150,
		weight = 50,
		color = { 255, 120, 60 },
	},
	ObsidianTear = {
		name = "Obsidian Shard",
		rarity = "Uncommon",
		zone = "Volcanic",
		hardness = 3,
		value = 350,
		weight = 28,
		color = { 90, 70, 120 },
	},
	MagmaPearl = {
		name = "Magma Shard",
		rarity = "Rare",
		zone = "Volcanic",
		hardness = 4,
		value = 900,
		weight = 14,
		color = { 255, 80, 40 },
	},
	PhoenixAsh = {
		name = "Phoenix Shard",
		rarity = "Epic",
		zone = "Volcanic",
		hardness = 5,
		value = 2500,
		weight = 6,
		color = { 255, 200, 80 },
	},
	InfernoCore = {
		name = "Inferno Shard",
		rarity = "Legendary",
		zone = "Volcanic",
		hardness = 5,
		value = 8000,
		weight = 2,
		color = { 255, 40, 120 },
	},
} :: { [string]: NodeDef }

-- Zones. Each is its own area in the place; relics spawn only in their zone. unlock = nil means free.
-- An unlock costs Shards and needs one discovery of a relic from an earlier zone (achievable, not rare-gated).
export type Zone = {
	name: string,
	unlock: { cost: number, requires: string }?,
	origin: { number }, -- x, y, z of the zone centre
	amplifierRadius: number?, -- pulsing this close to an amplifier scales the pulse
	amplifierMult: number?, -- >1 boosts (Forest Echo Trees), <1 dampens (Volcanic heat vents)
	revealSeconds: number?, -- overrides PULSE.revealSeconds for this zone's relics
}
-- The hub (Echo Haven) is where everyone spawns: stations, eggs, portals. It has no shard nodes, so it is
-- not in ZONE_ORDER (farming zones only).
EchoConfig.HUB = { id = "Hub", name = "Echo Haven", origin = { 0, 0, 0 } }
EchoConfig.ZONE_ORDER = { "Cavern", "Forest", "Volcanic" }
EchoConfig.ZONES = {
	Cavern = { name = "Crystal Cavern", origin = { 0, 0, -1000 } },
	Forest = {
		name = "Enchanted Forest",
		unlock = { cost = 1000, requires = "StormCore" },
		origin = { 1000, 0, 0 },
		amplifierRadius = 10,
		amplifierMult = 1.5,
	},
	Volcanic = {
		name = "Volcanic Depths",
		unlock = { cost = 15000, requires = "FaeBloom" },
		origin = { -1000, 0, 0 },
		amplifierRadius = 12,
		amplifierMult = 0.6,
		revealSeconds = 5,
	},
} :: { [string]: Zone }

-- Scanner modules: one active slot, levels 1-5. Each changes how the scanner works.
-- Level 1 is crafted, then upgraded; cost for level L (crafting L = 1) = essence * L^2 and shards * L^2.
export type Module = {
	name: string,
	blurb: string,
	rangeMult: number?, -- per level: 1 + rangePerLevel * L
	revealAdd: number?, -- seconds per level
	cooldownCut: number?, -- per level: cooldown * (1 - cooldownCut * L)
	essence: number,
	shards: number,
}
EchoConfig.MODULE_MAX_LEVEL = 5
EchoConfig.MODULE_ORDER = { "WideBand", "DeepProbe", "Resonator" }
EchoConfig.MODULES = {
	WideBand = { name = "Wide Band", blurb = "Pulse range +4% per level", rangeMult = 0.04, essence = 15, shards = 400 },
	DeepProbe = { name = "Deep Probe", blurb = "Reveals last +1 s per level", revealAdd = 1, essence = 15, shards = 400 },
	Resonator = { name = "Resonator", blurb = "Cooldown -3% per level", cooldownCut = 0.03, essence = 20, shards = 500 },
} :: { [string]: Module }

-- Extra pet slots, bought in order: price of slot 4, 5, ... 10.
EchoConfig.SLOT_COSTS = { 2500, 10000 } -- slots 4 and 5; 6-10 are reserved for an optional game pass (not built)
EchoConfig.LOADOUTS = 3

-- Zone mastery: collecting in a zone earns mastery XP equal to the relic's base value.
-- Level L needs base * L^2 total XP; each level adds bonusPerLevel to that zone's Shard payouts.
EchoConfig.MASTERY = {
	maxLevel = 20,
	bonusPerLevel = 0.01, -- +1% per level, +20% at max
	base = { Cavern = 100, Forest = 600, Volcanic = 3000 },
}

-- Contracts: up to 3 active goals, generated by the server from what the player can achieve now.
-- scale ~ a common relic's value in that zone; rewards are multiples of it.
EchoConfig.CONTRACTS = {
	active = 3,
	scale = { Cavern = 5, Forest = 30, Volcanic = 150 },
	collectTargets = { 8, 12, 16 },
	shardsMult = { 20, 40, 60 }, -- "earn N shards": N = scale * mult
}

-- RELICS: rare inventory collectibles, separate from shard nodes. A few hidden Relic signals exist per zone;
-- PULSE (or a Detection pet) reveals one, and the player must walk up and collect it deliberately.
-- Relics can be sold for Essence (the same Essence used for crafting), never automatically.
export type RelicDef = { name: string, rarity: string, zone: string, hardness: number, sell: number, color: { number }, blurb: string }
EchoConfig.RELIC_ORDER = {
	"EchoStone", "CrystalIdol", "CavernHeart",
	"FaeLantern", "ElderRune", "SylvanCrown",
	"ObsidianMask", "PhoenixFeather", "EmberCrown",
}
EchoConfig.RELICS = {
	EchoStone = { name = "Ancient Echo Stone", rarity = "Uncommon", zone = "Cavern", hardness = 1, sell = 5, color = { 120, 200, 255 }, blurb = "Still hums with the first PULSE." },
	CrystalIdol = { name = "Crystal Idol", rarity = "Rare", zone = "Cavern", hardness = 2, sell = 15, color = { 160, 230, 255 }, blurb = "Carved by someone who listened to stone." },
	CavernHeart = { name = "Heart of the Cavern", rarity = "Legendary", zone = "Cavern", hardness = 3, sell = 150, color = { 255, 120, 210 }, blurb = "The cavern's slow heartbeat, in your hand." },
	FaeLantern = { name = "Fae Lantern", rarity = "Uncommon", zone = "Forest", hardness = 2, sell = 12, color = { 200, 255, 150 }, blurb = "Lit by something that is not fire." },
	ElderRune = { name = "Elder Rune", rarity = "Rare", zone = "Forest", hardness = 3, sell = 35, color = { 150, 255, 200 }, blurb = "A word the forest still remembers." },
	SylvanCrown = { name = "Sylvan Crown", rarity = "Epic", zone = "Forest", hardness = 4, sell = 90, color = { 255, 230, 140 }, blurb = "Woven from living branches." },
	ObsidianMask = { name = "Obsidian Mask", rarity = "Rare", zone = "Volcanic", hardness = 3, sell = 60, color = { 110, 90, 140 }, blurb = "Cold to the touch, somehow." },
	PhoenixFeather = { name = "Phoenix Feather", rarity = "Epic", zone = "Volcanic", hardness = 4, sell = 200, color = { 255, 150, 60 }, blurb = "Never stops glowing." },
	EmberCrown = { name = "Ember Crown", rarity = "Legendary", zone = "Volcanic", hardness = 5, sell = 600, color = { 255, 80, 60 }, blurb = "Worn by the last keeper of the depths." },
} :: { [string]: RelicDef }
EchoConfig.RELIC_SIGNALS = {
	perZone = 3, -- hidden Relic signals per zone at a time
	respawnSeconds = 90,
	weight = { Uncommon = 60, Rare = 30, Epic = 8, Legendary = 2 },
	pickupReach = 12, -- studs from the Relic to collect it (deliberate interaction)
}
EchoConfig.PET_DETECT = { seconds = 15, radius = 70 } -- Detection pets roll their detect chance this often

-- Handheld scanners: the model you hold changes as the Power branch grows. Modules need a compatible scanner.
EchoConfig.SCANNER_ORDER = { "Starter", "Resonance", "Crystal" }
EchoConfig.SCANNERS = {
	Starter = { name = "Starter Scanner", requires = nil, modules = { WideBand = true }, color = { 110, 220, 255 } },
	Resonance = { name = "Resonance Scanner", requires = "Resonance", modules = { WideBand = true, DeepProbe = true }, color = { 180, 120, 255 } },
	Crystal = { name = "Crystal Scanner", requires = "HardRelic", modules = { WideBand = true, DeepProbe = true, Resonator = true }, color = { 255, 210, 110 } },
} :: { [string]: { name: string, requires: string?, modules: { [string]: boolean }, color: { number } } }

-- Hub stations (positions relative to the hub origin). Actions that need a station are refused elsewhere.
EchoConfig.STATIONS = {
	Golden = { name = "Golden Machine", pos = { -34, 0, 6 }, reach = 16 },
	Rainbow = { name = "Rainbow Machine", pos = { -34, 0, -16 }, reach = 16 },
	Crafting = { name = "Crafting Station", pos = { 34, 0, -16 }, reach = 16 },
	Workshop = { name = "Scanner Workshop", pos = { 34, 0, 6 }, reach = 16 },
}

-- Tutorial: 1 PULSE once (grants the starter pet) -> 2 enter the Crystal Cavern -> 3 collect 10 shard nodes -> done.
EchoConfig.TUTORIAL = { steps = 3, collectTarget = 10 }

-- Scanner upgrades live in TreeConfig (upgrade tree).

-- Pets. Every equipped pet's bonus stacks, bounded by PET_CAPS so no build trivialises hardness.
-- Shop pets are bought once with Shards after finding their relic: a non-random path to each starter ability.
export type PetLook = { color: { number }, material: string, wings: boolean, glow: boolean }
export type Pet = {
	name: string,
	rarity: string,
	rangeMult: number,
	strengthAdd: number,
	cooldownMult: number,
	blurb: string,
	look: PetLook,
	pickupMult: number?, -- Collection pets: pickup radius multiplier
	detect: number?, -- Detection pets: chance per check (every PET_DETECT.seconds) to find a nearby hidden Relic
}

EchoConfig.PET_SLOTS = { start = 3, freeMax = 5, max = 10 } -- free progression 3 -> 5; 10 is the absolute cap
EchoConfig.PET_CAPACITY = 150
EchoConfig.PET_CAPS = { rangeMult = 2, strengthAdd = 2, cooldownMult = 0.5, pickupMult = 1.5, detect = 0.35 } -- max range x2, +2 strength, cooldown x0.5
EchoConfig.PET_MAX_LEVEL = 50
EchoConfig.VARIANTS = { normal = true, golden = true, rainbow = true }

-- Pet growth. A pet's range and cooldown bonus (its distance from x1) is multiplied by its evolution
-- stage and variant factors; strength bonuses stay whole numbers. Totals are still capped by PET_CAPS.
EchoConfig.PET_EVOLVE = { { level = 20, factor = 1.25 }, { level = 50, factor = 1.5 } }
EchoConfig.VARIANT_FACTOR = { normal = 1, golden = 1.5, rainbow = 2 }
EchoConfig.PET_XP = { base = 20, exponent = 1.5 } -- XP from level L to L+1 = floor(base * L^exponent)
-- Equipped pets each gain XP equal to the relic's shard value on every collect (active play only).

-- Essence comes from recycling pets and pays for variant crafting.
EchoConfig.ESSENCE_PER_RARITY = { Common = 1, Uncommon = 3, Rare = 8, Epic = 25, Legendary = 100, Secret = 500 }
EchoConfig.RECYCLE_MAX = 100 -- pets per recycle request (enforced in the UI at selection time too)
-- count copies of the same pet in the from variant -> 1 of the result variant; essence = per-rarity cost * rank
EchoConfig.CRAFTS = {
	golden = { from = "normal", count = 5, essence = 10 },
	rainbow = { from = "golden", count = 5, essence = 50 },
}
EchoConfig.RARITY_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Secret = 6 }

EchoConfig.PETS = {
	Glowmoth = {
		name = "Glowmoth",
		rarity = "Uncommon",
		rangeMult = 1.3,
		strengthAdd = 0,
		cooldownMult = 1,
		blurb = "Range +30%, sometimes senses hidden Relics",
		detect = 0.1,
		look = { color = { 120, 230, 255 }, material = "Neon", wings = true, glow = true },
	},
	Rockmole = {
		name = "Rockmole",
		rarity = "Rare",
		rangeMult = 1,
		strengthAdd = 1,
		cooldownMult = 1,
		blurb = "+1 Strength: cracks harder relics",
		look = { color = { 150, 120, 95 }, material = "Slate", wings = false, glow = false },
	},
	Chimebat = {
		name = "Chimebat",
		rarity = "Epic",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 0.6,
		blurb = "Pulse recharges 40% faster",
		look = { color = { 150, 90, 230 }, material = "SmoothPlastic", wings = true, glow = false },
	},
	-- Egg pets: small, bounded bonuses; caps keep stacks fair.
	Pebblit = {
		name = "Pebblit",
		rarity = "Common",
		rangeMult = 1.05,
		strengthAdd = 0,
		cooldownMult = 1,
		blurb = "Range +5%",
		look = { color = { 140, 140, 150 }, material = "Slate", wings = false, glow = false },
	},
	Dustmite = {
		name = "Dustmite",
		rarity = "Common",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 0.97,
		blurb = "Cooldown -3%",
		look = { color = { 200, 180, 140 }, material = "Sand", wings = false, glow = false },
	},
	Shardling = {
		name = "Shardling",
		rarity = "Uncommon",
		rangeMult = 1.1,
		strengthAdd = 0,
		cooldownMult = 1,
		blurb = "Range +10%",
		look = { color = { 90, 220, 200 }, material = "Glass", wings = false, glow = true },
	},
	Echofinch = {
		name = "Echofinch",
		rarity = "Uncommon",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 0.93,
		blurb = "Cooldown -7%, sometimes senses hidden Relics",
		detect = 0.06,
		look = { color = { 255, 200, 90 }, material = "SmoothPlastic", wings = true, glow = false },
	},
	Crystalback = {
		name = "Crystalback",
		rarity = "Rare",
		rangeMult = 1.15,
		strengthAdd = 0,
		cooldownMult = 0.95,
		blurb = "Range +15%, cooldown -5%",
		look = { color = { 120, 150, 255 }, material = "Glass", wings = false, glow = true },
	},
	GeodeGolem = {
		name = "Geode Golem",
		rarity = "Epic",
		rangeMult = 1,
		strengthAdd = 1,
		cooldownMult = 1,
		blurb = "+1 Strength",
		look = { color = { 170, 80, 200 }, material = "Basalt", wings = false, glow = true },
	},
	CavernWyrm = {
		name = "Cavern Wyrm",
		rarity = "Legendary",
		rangeMult = 1.25,
		strengthAdd = 1,
		cooldownMult = 1,
		blurb = "Range +25%, +1 Strength",
		look = { color = { 255, 110, 200 }, material = "Neon", wings = true, glow = true },
	},
	EchoSovereign = {
		name = "Echo Sovereign",
		rarity = "Secret",
		rangeMult = 1.35,
		strengthAdd = 1,
		cooldownMult = 0.85,
		blurb = "Range +35%, +1 Strength, cooldown -15%",
		look = { color = { 255, 255, 255 }, material = "Neon", wings = true, glow = true },
	},
	-- Starter (tutorial) and zone-egg pets
	EchoPup = {
		name = "Echo Pup",
		rarity = "Common",
		rangeMult = 1.05,
		strengthAdd = 0,
		cooldownMult = 1,
		pickupMult = 1.1,
		blurb = "Pickup +10%, range +5% (your first companion)",
		look = { color = { 120, 200, 255 }, material = "SmoothPlastic", wings = false, glow = false },
	},
	Mossling = {
		name = "Mossling",
		rarity = "Common",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 1,
		pickupMult = 1.12,
		blurb = "Pickup +12%",
		look = { color = { 110, 170, 90 }, material = "Grass", wings = false, glow = false },
	},
	Fernstag = {
		name = "Fernstag",
		rarity = "Epic",
		rangeMult = 1.2,
		strengthAdd = 0,
		cooldownMult = 1,
		detect = 0.12,
		blurb = "Range +20%, sometimes senses hidden Relics",
		look = { color = { 150, 210, 120 }, material = "SmoothPlastic", wings = false, glow = true },
	},
	ElderTreant = {
		name = "Elder Treant",
		rarity = "Legendary",
		rangeMult = 1.15,
		strengthAdd = 1,
		cooldownMult = 1,
		pickupMult = 1.2,
		blurb = "+1 Strength, range +15%, pickup +20%",
		look = { color = { 120, 90, 60 }, material = "Wood", wings = false, glow = true },
	},
	Cindermite = {
		name = "Cindermite",
		rarity = "Common",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 0.95,
		blurb = "Cooldown -5%",
		look = { color = { 230, 110, 60 }, material = "SmoothPlastic", wings = false, glow = true },
	},
	Magmaw = {
		name = "Magmaw",
		rarity = "Rare",
		rangeMult = 1,
		strengthAdd = 1,
		cooldownMult = 1,
		blurb = "+1 Strength",
		look = { color = { 90, 60, 60 }, material = "Basalt", wings = false, glow = true },
	},
	PhoenixDrake = {
		name = "Phoenix Drake",
		rarity = "Legendary",
		rangeMult = 1.2,
		strengthAdd = 0,
		cooldownMult = 0.85,
		detect = 0.2,
		blurb = "Range +20%, cooldown -15%, often senses hidden Relics",
		look = { color = { 255, 140, 60 }, material = "SmoothPlastic", wings = true, glow = true },
	},
} :: { [string]: Pet }
EchoConfig.STARTER_PET = "EchoPup"

-- Eggs. Roll order (EggRules.Roll): Secret first (1 in secretOneIn), then the Legendary pity guarantee,
-- then the rarity table. Within a rarity every pet in the pool is equally likely.
export type Egg = {
	name: string,
	cost: number,
	zone: string, -- the egg station stands in this zone (Cavern's egg is in the hub)
	pool: { [string]: { string } }, -- rarity -> pet ids
}
EchoConfig.EGG_RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
EchoConfig.EGG_ODDS = { Common = 50, Uncommon = 30, Rare = 15, Epic = 4.5, Legendary = 0.5 } -- percent, sums to 100
EchoConfig.SECRET_ONE_IN = 25000
EchoConfig.LEGENDARY_PITY = 200 -- a Legendary (or better) is guaranteed within this many hatches
EchoConfig.TRIPLE_HATCH_AFTER = 25 -- total hatches before triple hatch unlocks

EchoConfig.EGG_ORDER = { "CavernEgg", "ForestEgg", "VolcanicEgg" }
EchoConfig.EGGS = {
	CavernEgg = {
		name = "Cavern Egg",
		cost = 100,
		zone = "Hub",
		pool = {
			Common = { "Pebblit", "Dustmite" },
			Uncommon = { "Shardling", "Echofinch", "Glowmoth" },
			Rare = { "Crystalback" },
			Epic = { "GeodeGolem" },
			Legendary = { "CavernWyrm" },
			Secret = { "EchoSovereign" },
		},
	},
	ForestEgg = {
		name = "Forest Egg",
		cost = 2000,
		zone = "Forest",
		pool = {
			Common = { "Mossling" },
			Uncommon = { "Glowmoth" },
			Rare = { "Rockmole" },
			Epic = { "Fernstag" },
			Legendary = { "ElderTreant" },
			Secret = { "EchoSovereign" },
		},
	},
	VolcanicEgg = {
		name = "Volcanic Egg",
		cost = 25000,
		zone = "Volcanic",
		pool = {
			Common = { "Cindermite" },
			Uncommon = { "Echofinch" },
			Rare = { "Magmaw" },
			Epic = { "Chimebat" },
			Legendary = { "PhoenixDrake" },
			Secret = { "EchoSovereign" },
		},
	},
} :: { [string]: Egg }

-- Fills in ids and checks cross-references. Returns ok, reason.
function EchoConfig.Validate(): (boolean, string?)
	local function sameKeys(order: { string }, map: { [string]: any }): boolean
		local n = 0
		for _ in map do
			n += 1
		end
		for _, id in order do
			if map[id] == nil then
				return false
			end
		end
		return n == #order
	end
	if not sameKeys(EchoConfig.NODE_ORDER, EchoConfig.NODES) then
		return false, "relic_order"
	end
	for id, z in EchoConfig.ZONES do
		if z.unlock and EchoConfig.NODES[z.unlock.requires] == nil then
			return false, "zone:" .. id
		end
	end
	for id, r in EchoConfig.NODES do
		if EchoConfig.ZONES[r.zone] == nil then
			return false, "relic_zone:" .. id
		end
		if not (r.weight > 0 and r.value >= 1 and r.hardness >= 1 and math.floor(r.value) == r.value) then
			return false, "relic:" .. id
		end
	end
	for _, p in EchoConfig.PETS do
		local _ = p
	end
	for _, id in EchoConfig.RELIC_ORDER do
		local r = EchoConfig.RELICS[id]
		if r == nil or EchoConfig.ZONES[r.zone] == nil or EchoConfig.RELIC_SIGNALS.weight[r.rarity] == nil or r.sell < 1 then
			return false, "relic:" .. id
		end
	end
	local oddsTotal = 0
	for _, rarity in EchoConfig.EGG_RARITY_ORDER do
		oddsTotal += EchoConfig.EGG_ODDS[rarity]
	end
	if math.abs(oddsTotal - 100) > 1e-9 then
		return false, "egg_odds"
	end
	for id, egg in EchoConfig.EGGS do
		for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Secret" } do
			local list = egg.pool[rarity]
			if list == nil or #list == 0 then
				return false, "egg_pool:" .. id .. ":" .. rarity
			end
			for _, def in list do
				if EchoConfig.PETS[def] == nil or EchoConfig.PETS[def].rarity ~= rarity then
					return false, "egg_pet:" .. id .. ":" .. def
				end
			end
		end
	end
	return true, nil
end

for id, r in EchoConfig.NODES do
	(r :: any).id = id
end

return EchoConfig
