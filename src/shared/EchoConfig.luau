--!strict
-- Echo Hunters M1 content. Tune numbers here; logic lives in EchoRules.

local EchoConfig = {}

EchoConfig.PULSE = {
	baseRadius = 14, -- studs
	baseStrength = 1, -- relics with hardness <= strength can be collected
	baseCooldown = 1.2, -- seconds
	collectReach = 12, -- studs from the character to a relic
	revealSeconds = 8, -- how long a pulse keeps a relic revealed
}

export type Relic = {
	id: string,
	name: string,
	rarity: string,
	zone: string,
	hardness: number,
	value: number,
	weight: number,
	color: { number },
}

EchoConfig.RELIC_ORDER = {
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
EchoConfig.RELICS = {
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
		name = "Tide Glass",
		rarity = "Uncommon",
		zone = "Cavern",
		hardness = 1,
		value = 12,
		weight = 28,
		color = { 70, 210, 255 },
	},
	MoonPearl = {
		name = "Moon Pearl",
		rarity = "Rare",
		zone = "Cavern",
		hardness = 2,
		value = 40,
		weight = 14,
		color = { 225, 230, 255 },
	},
	StormCore = {
		name = "Storm Core",
		rarity = "Epic",
		zone = "Cavern",
		hardness = 3,
		value = 120,
		weight = 6,
		color = { 170, 90, 255 },
	},
	EchoHeart = {
		name = "Echo Heart",
		rarity = "Legendary",
		zone = "Cavern",
		hardness = 4,
		value = 400,
		weight = 2,
		color = { 255, 80, 200 },
	},
	-- Enchanted Forest: harder and richer.
	MossSprout = {
		name = "Moss Sprout",
		rarity = "Common",
		zone = "Forest",
		hardness = 2,
		value = 30,
		weight = 50,
		color = { 120, 220, 90 },
	},
	DewLantern = {
		name = "Dew Lantern",
		rarity = "Uncommon",
		zone = "Forest",
		hardness = 2,
		value = 70,
		weight = 28,
		color = { 150, 240, 255 },
	},
	ThornCrown = {
		name = "Thorn Crown",
		rarity = "Rare",
		zone = "Forest",
		hardness = 3,
		value = 200,
		weight = 14,
		color = { 200, 255, 120 },
	},
	FaeBloom = {
		name = "Fae Bloom",
		rarity = "Epic",
		zone = "Forest",
		hardness = 4,
		value = 600,
		weight = 6,
		color = { 255, 140, 230 },
	},
	ElderSeed = {
		name = "Elder Seed",
		rarity = "Legendary",
		zone = "Forest",
		hardness = 5,
		value = 2000,
		weight = 2,
		color = { 255, 230, 120 },
	},
	-- Volcanic Depths: the hardest relics, and reveals fade faster in the heat.
	CinderFlake = {
		name = "Cinder Flake",
		rarity = "Common",
		zone = "Volcanic",
		hardness = 3,
		value = 150,
		weight = 50,
		color = { 255, 120, 60 },
	},
	ObsidianTear = {
		name = "Obsidian Tear",
		rarity = "Uncommon",
		zone = "Volcanic",
		hardness = 3,
		value = 350,
		weight = 28,
		color = { 90, 70, 120 },
	},
	MagmaPearl = {
		name = "Magma Pearl",
		rarity = "Rare",
		zone = "Volcanic",
		hardness = 4,
		value = 900,
		weight = 14,
		color = { 255, 80, 40 },
	},
	PhoenixAsh = {
		name = "Phoenix Ash",
		rarity = "Epic",
		zone = "Volcanic",
		hardness = 5,
		value = 2500,
		weight = 6,
		color = { 255, 200, 80 },
	},
	InfernoCore = {
		name = "Inferno Core",
		rarity = "Legendary",
		zone = "Volcanic",
		hardness = 5,
		value = 8000,
		weight = 2,
		color = { 255, 40, 120 },
	},
} :: { [string]: Relic }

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
EchoConfig.ZONE_ORDER = { "Cavern", "Forest", "Volcanic" }
EchoConfig.ZONES = {
	Cavern = { name = "Crystal Cavern", origin = { 0, 0, 0 } },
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
EchoConfig.SLOT_COSTS = { 2500, 10000, 30000, 75000, 150000, 300000, 600000 }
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

export type Upgrade = { name: string, maxLevel: number, baseCost: number, growth: number, perLevel: number }

EchoConfig.UPGRADE_ORDER = { "Range", "Strength" }
EchoConfig.UPGRADES = {
	Range = { name = "Pulse Range", maxLevel = 5, baseCost = 15, growth = 1.6, perLevel = 5 },
	Strength = { name = "Pulse Strength", maxLevel = 2, baseCost = 60, growth = 3, perLevel = 1 },
} :: { [string]: Upgrade }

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
	shop: { cost: number, requires: string }?,
}

EchoConfig.PET_SLOTS = { start = 3, max = 10 }
EchoConfig.PET_CAPACITY = 150
EchoConfig.PET_CAPS = { rangeMult = 2, strengthAdd = 2, cooldownMult = 0.5 } -- max range x2, +2 strength, cooldown x0.5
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
EchoConfig.RECYCLE_MAX = 50 -- pets per recycle request
-- count copies of the same pet in the from variant -> 1 of the result variant; essence = per-rarity cost * rank
EchoConfig.CRAFTS = {
	golden = { from = "normal", count = 5, essence = 10 },
	rainbow = { from = "golden", count = 5, essence = 50 },
}
EchoConfig.RARITY_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Secret = 6 }

EchoConfig.SHOP_PET_ORDER = { "Glowmoth", "Rockmole", "Chimebat" }
EchoConfig.PETS = {
	Glowmoth = {
		name = "Glowmoth",
		rarity = "Uncommon",
		rangeMult = 1.3,
		strengthAdd = 0,
		cooldownMult = 1,
		blurb = "Pulses reach 30% farther",
		look = { color = { 120, 230, 255 }, material = "Neon", wings = true, glow = true },
		shop = { cost = 50, requires = "TideGlass" },
	},
	Rockmole = {
		name = "Rockmole",
		rarity = "Rare",
		rangeMult = 1,
		strengthAdd = 1,
		cooldownMult = 1,
		blurb = "+1 Strength: cracks harder relics",
		look = { color = { 150, 120, 95 }, material = "Slate", wings = false, glow = false },
		shop = { cost = 150, requires = "MoonPearl" },
	},
	Chimebat = {
		name = "Chimebat",
		rarity = "Epic",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 0.6,
		blurb = "Pulse recharges 40% faster",
		look = { color = { 150, 90, 230 }, material = "SmoothPlastic", wings = true, glow = false },
		shop = { cost = 300, requires = "StormCore" },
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
		blurb = "Cooldown -7%",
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
} :: { [string]: Pet }

-- Eggs. Roll order (EggRules.Roll): Secret first (1 in secretOneIn), then the Legendary pity guarantee,
-- then the rarity table. Within a rarity every pet in the pool is equally likely.
export type Egg = {
	name: string,
	cost: number,
	pool: { [string]: { string } }, -- rarity -> pet ids
}
EchoConfig.EGG_RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
EchoConfig.EGG_ODDS = { Common = 50, Uncommon = 30, Rare = 15, Epic = 4.5, Legendary = 0.5 } -- percent, sums to 100
EchoConfig.SECRET_ONE_IN = 25000
EchoConfig.LEGENDARY_PITY = 200 -- a Legendary (or better) is guaranteed within this many hatches
EchoConfig.TRIPLE_HATCH_AFTER = 25 -- total hatches before triple hatch unlocks

EchoConfig.EGG_ORDER = { "CavernEgg" }
EchoConfig.EGGS = {
	CavernEgg = {
		name = "Cavern Egg",
		cost = 100,
		pool = {
			Common = { "Pebblit", "Dustmite" },
			Uncommon = { "Shardling", "Echofinch" },
			Rare = { "Crystalback" },
			Epic = { "GeodeGolem" },
			Legendary = { "CavernWyrm" },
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
	if not sameKeys(EchoConfig.RELIC_ORDER, EchoConfig.RELICS) then
		return false, "relic_order"
	end
	if not sameKeys(EchoConfig.UPGRADE_ORDER, EchoConfig.UPGRADES) then
		return false, "upgrade_order"
	end
	for _, id in EchoConfig.SHOP_PET_ORDER do
		if EchoConfig.PETS[id] == nil or EchoConfig.PETS[id].shop == nil then
			return false, "shop_pet:" .. id
		end
	end
	for id, z in EchoConfig.ZONES do
		if z.unlock and EchoConfig.RELICS[z.unlock.requires] == nil then
			return false, "zone:" .. id
		end
	end
	for id, r in EchoConfig.RELICS do
		if EchoConfig.ZONES[r.zone] == nil then
			return false, "relic_zone:" .. id
		end
		if not (r.weight > 0 and r.value >= 1 and r.hardness >= 1 and math.floor(r.value) == r.value) then
			return false, "relic:" .. id
		end
	end
	for id, p in EchoConfig.PETS do
		local shop = p.shop
		if p.rangeMult <= 0 or p.cooldownMult <= 0 or p.strengthAdd < 0 then
			return false, "pet:" .. id
		end
		if shop and (EchoConfig.RELICS[shop.requires] == nil or shop.cost < 1) then
			return false, "pet_shop:" .. id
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

for id, r in EchoConfig.RELICS do
	(r :: any).id = id
end

return EchoConfig
