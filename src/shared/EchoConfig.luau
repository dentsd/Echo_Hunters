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
	hardness: number,
	value: number,
	weight: number,
	color: { number },
}

EchoConfig.RELIC_ORDER = { "EmberShard", "TideGlass", "MoonPearl", "StormCore", "EchoHeart" }
EchoConfig.RELICS = {
	EmberShard = {
		name = "Ember Shard",
		rarity = "Common",
		hardness = 1,
		value = 5,
		weight = 50,
		color = { 255, 150, 70 },
	},
	TideGlass = {
		name = "Tide Glass",
		rarity = "Uncommon",
		hardness = 1,
		value = 12,
		weight = 28,
		color = { 70, 210, 255 },
	},
	MoonPearl = {
		name = "Moon Pearl",
		rarity = "Rare",
		hardness = 2,
		value = 40,
		weight = 14,
		color = { 225, 230, 255 },
	},
	StormCore = {
		name = "Storm Core",
		rarity = "Epic",
		hardness = 3,
		value = 120,
		weight = 6,
		color = { 170, 90, 255 },
	},
	EchoHeart = {
		name = "Echo Heart",
		rarity = "Legendary",
		hardness = 4,
		value = 400,
		weight = 2,
		color = { 255, 80, 200 },
	},
} :: { [string]: Relic }

export type Upgrade = { name: string, maxLevel: number, baseCost: number, growth: number, perLevel: number }

EchoConfig.UPGRADE_ORDER = { "Range", "Strength" }
EchoConfig.UPGRADES = {
	Range = { name = "Pulse Range", maxLevel = 5, baseCost = 15, growth = 1.6, perLevel = 5 },
	Strength = { name = "Pulse Strength", maxLevel = 2, baseCost = 60, growth = 3, perLevel = 1 },
} :: { [string]: Upgrade }

-- One companion is equipped at a time, so each is a trade-off, not a straight upgrade.
export type Companion = {
	name: string,
	rarity: string,
	cost: number,
	requires: string, -- relic that must have been found once before buying
	rangeMult: number,
	strengthAdd: number,
	cooldownMult: number,
	blurb: string,
}

EchoConfig.COMPANION_ORDER = { "Glowmoth", "Rockmole", "Chimebat" }
EchoConfig.COMPANIONS = {
	Glowmoth = {
		name = "Glowmoth",
		rarity = "Uncommon",
		cost = 50,
		requires = "TideGlass",
		rangeMult = 1.3,
		strengthAdd = 0,
		cooldownMult = 1,
		blurb = "Pulses reach 30% farther",
	},
	Rockmole = {
		name = "Rockmole",
		rarity = "Rare",
		cost = 150,
		requires = "MoonPearl",
		rangeMult = 1,
		strengthAdd = 1,
		cooldownMult = 1,
		blurb = "+1 Strength: cracks harder relics",
	},
	Chimebat = {
		name = "Chimebat",
		rarity = "Epic",
		cost = 300,
		requires = "StormCore",
		rangeMult = 1,
		strengthAdd = 0,
		cooldownMult = 0.6,
		blurb = "Pulse recharges 40% faster",
	},
} :: { [string]: Companion }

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
	if not sameKeys(EchoConfig.COMPANION_ORDER, EchoConfig.COMPANIONS) then
		return false, "companion_order"
	end
	for id, r in EchoConfig.RELICS do
		if not (r.weight > 0 and r.value >= 1 and r.hardness >= 1 and math.floor(r.value) == r.value) then
			return false, "relic:" .. id
		end
	end
	for id, c in EchoConfig.COMPANIONS do
		if EchoConfig.RELICS[c.requires] == nil or c.cost < 1 or c.rangeMult <= 0 or c.cooldownMult <= 0 then
			return false, "companion:" .. id
		end
	end
	return true, nil
end

for id, r in EchoConfig.RELICS do
	(r :: any).id = id
end

return EchoConfig
