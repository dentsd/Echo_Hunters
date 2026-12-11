--!strict
-- Echo Hunters core loop rules (M1): Pulse -> Reveal -> Collect -> Upgrade/Companion.
-- Pure: the server owns each Hunter, the clock, character positions, nodes and randomness.
-- Functions mutate the Hunter in place and never trust values a client could choose,
-- except ids, which are looked up in the config.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")

local EchoRules = {}

-- One owned pet. id is a server-made unique id; two pets with the same def are still different items.
export type Item = {
	id: string,
	def: string,
	variant: string,
	level: number,
	xp: number,
	locked: boolean, -- protected: never consumed, recycled or traded by bulk actions
	favorite: boolean,
	t: number, -- os.time() when obtained
	how: string, -- "shop", "egg", "migrated", ...
}

export type Contract = {
	id: string, -- server-made; also the reward's grant id, so a contract pays once
	kind: string, -- "collect" | "rarity" | "shards"
	zone: string,
	target: number,
	rarity: string?, -- for "rarity": this rarity or better
	progress: number,
	reward: number, -- shards
}

export type Hunter = {
	shards: number,
	grants: { [string]: boolean },
	levels: { [string]: number },
	items: { [string]: Item },
	orphans: { [string]: any }, -- stored items of unknown pet types, kept untouched for a later version
	equipped: { string }, -- item ids, at most slots
	slots: number,
	everOwned: { [string]: boolean }, -- pet defs ever held
	found: { [string]: number }, -- relics personally discovered (never from trades)
	essence: number,
	zones: { [string]: boolean }, -- unlocked zones (free zones are always open)
	mastery: { [string]: number }, -- zone -> mastery XP
	modules: { [string]: number }, -- module -> level (account-bound for now)
	module: string?, -- the active module
	loadouts: { { string } }, -- saved equipped sets (exact item ids)
	contracts: { Contract },
	hatches: number, -- total eggs hatched
	pity: number, -- hatches since the last Legendary or better
	lastPulse: number,
	revealed: { [string]: number }, -- node id -> reveal expiry time
}
-- id must be unique per spawn (the server builds it); it is also the grant id, so a node pays once.
export type Node = { id: string, relicId: string, x: number, z: number }
export type Stats = { radius: number, strength: number, cooldown: number, revealAdd: number }

function EchoRules.NewHunter(): Hunter
	local levels = {}
	for _, id in Config.UPGRADE_ORDER do
		levels[id] = 0
	end
	return {
		shards = 0,
		grants = {},
		levels = levels,
		items = {},
		orphans = {},
		equipped = {},
		slots = Config.PET_SLOTS.start,
		everOwned = {},
		found = {},
		essence = 0,
		zones = {},
		mastery = {},
		modules = {},
		module = nil,
		loadouts = {},
		contracts = {},
		hatches = 0,
		pity = 0,
		lastPulse = -math.huge,
		revealed = {},
	}
end

-- How strongly a pet's range and cooldown bonus applies: evolution stage times variant.
function EchoRules.PetFactor(item: Item): number
	local stage = 1
	for _, e in Config.PET_EVOLVE do
		if item.level >= e.level then
			stage = e.factor
		end
	end
	return stage * (Config.VARIANT_FACTOR[item.variant] or 1)
end

function EchoRules.Stats(h: Hunter): Stats
	local P, U = Config.PULSE, Config.UPGRADES
	local radius = P.baseRadius + h.levels.Range * U.Range.perLevel
	local strength = P.baseStrength + h.levels.Strength * U.Strength.perLevel
	local cooldown = P.baseCooldown
	local rangeMult, strengthAdd, cooldownMult = 1, 0, 1
	for _, itemId in h.equipped do
		local item = h.items[itemId]
		local pet = if item then Config.PETS[item.def] else nil
		if item and pet then
			local f = EchoRules.PetFactor(item)
			rangeMult *= 1 + (pet.rangeMult - 1) * f
			strengthAdd += pet.strengthAdd
			cooldownMult *= 1 + (pet.cooldownMult - 1) * f
		end
	end
	local caps = Config.PET_CAPS
	radius *= math.min(rangeMult, caps.rangeMult)
	strength += math.min(strengthAdd, caps.strengthAdd)
	cooldown *= math.max(cooldownMult, caps.cooldownMult)
	local revealAdd = 0
	local mod = if h.module then Config.MODULES[h.module] else nil
	local level = if h.module then h.modules[h.module] or 0 else 0
	if mod and level > 0 then
		radius *= 1 + (mod.rangeMult or 0) * level
		revealAdd = (mod.revealAdd or 0) * level
		cooldown *= 1 - (mod.cooldownCut or 0) * level
	end
	return { radius = radius, strength = strength, cooldown = cooldown, revealAdd = revealAdd }
end

-- Reveals every node within the pulse radius of (x, z). Returns ok, revealed node ids or reason.
function EchoRules.TryPulse(
	h: Hunter,
	now: number,
	x: number,
	z: number,
	nodes: { Node },
	radiusMult: number? -- from the environment (Echo Trees, heat vents); the server decides it from the position
): (boolean, { string } | string)
	local s = EchoRules.Stats(h)
	if type(radiusMult) == "number" and radiusMult == radiusMult then
		s.radius *= math.clamp(radiusMult, 0.5, 2)
	end
	if now - h.lastPulse < s.cooldown then
		return false, "cooldown"
	end
	h.lastPulse = now
	for id, expiry in h.revealed do
		if expiry <= now then
			h.revealed[id] = nil
		end
	end
	local hits = {}
	local r2 = s.radius * s.radius
	for _, n in nodes do
		local dx, dz = n.x - x, n.z - z
		if dx * dx + dz * dz <= r2 then
			local relic = Config.RELICS[n.relicId]
			local zone = if relic then Config.ZONES[relic.zone] else nil
			h.revealed[n.id] = now
				+ (if zone and zone.revealSeconds then zone.revealSeconds else Config.PULSE.revealSeconds)
				+ s.revealAdd
			table.insert(hits, n.id)
		end
	end
	return true, hits
end

-- Collects a revealed node standing within reach. Returns ok, shards gained or reason.
-- The caller removes the node from the world only on success.
function EchoRules.TryCollect(h: Hunter, now: number, node: Node, x: number, z: number): (boolean, number | string)
	local expiry = h.revealed[node.id]
	if expiry == nil or expiry <= now then
		return false, "not_revealed"
	end
	local relic = Config.RELICS[node.relicId]
	if relic == nil then
		return false, "unknown_relic"
	end
	if not EchoRules.ZoneOpen(h, relic.zone) then
		return false, "zone_locked"
	end
	local dx, dz = node.x - x, node.z - z
	local reach = Config.PULSE.collectReach
	if dx * dx + dz * dz > reach * reach then
		return false, "too_far"
	end
	if relic.hardness > EchoRules.Stats(h).strength then
		return false, "too_hard"
	end
	local level = EchoRules.MasteryLevel(h, relic.zone)
	local value = math.floor(relic.value * (1 + level * Config.MASTERY.bonusPerLevel))
	-- shortcut: grants ledger grows by one entry per relic for the session; prune or persist it with DataStore saves.
	local ok, balance, reason = Currency.TryGrant(h.shards, value, node.id, h.grants)
	if not ok then
		return false, reason :: string
	end
	h.shards = balance
	h.revealed[node.id] = nil
	h.found[node.relicId] = (h.found[node.relicId] or 0) + 1
	h.mastery[relic.zone] = (h.mastery[relic.zone] or 0) + relic.value
	return true, value
end

-- Mastery level from XP: the highest L <= maxLevel with base * L^2 <= xp.
function EchoRules.MasteryLevel(h: Hunter, zoneId: string): number
	local base = Config.MASTERY.base[zoneId]
	local xp = h.mastery[zoneId] or 0
	if base == nil or xp <= 0 then
		return 0
	end
	return math.min(Config.MASTERY.maxLevel, math.floor(math.sqrt(xp / base)))
end

-- Price of the next level, or nil at max level / unknown id.
function EchoRules.NextCost(h: Hunter, upgradeId: any): number?
	local u = if type(upgradeId) == "string" then Config.UPGRADES[upgradeId] else nil
	if u == nil or h.levels[upgradeId] >= u.maxLevel then
		return nil
	end
	return Currency.UpgradeCost(u.baseCost, u.growth, h.levels[upgradeId])
end

function EchoRules.TryUpgrade(h: Hunter, upgradeId: any): (boolean, string?)
	local u = if type(upgradeId) == "string" then Config.UPGRADES[upgradeId] else nil
	if u == nil then
		return false, "unknown_upgrade"
	end
	local ok, balance, level, reason =
		Currency.TryUpgrade(h.shards, h.levels[upgradeId], u.maxLevel, u.baseCost, u.growth)
	if not ok then
		return false, reason
	end
	h.shards, h.levels[upgradeId] = balance, level
	return true, nil
end

local function isId(x: any): boolean
	return type(x) == "string" and #x > 0 and #x <= 64
end
EchoRules.IsId = isId

function EchoRules.ItemCount(h: Hunter): number
	local n = 0
	for _ in h.items do
		n += 1
	end
	return n
end

function EchoRules.OwnsDef(h: Hunter, def: string): boolean
	for _, item in h.items do
		if item.def == def then
			return true
		end
	end
	return false
end

-- Adds a new pet item. id must come from the server (a fresh GUID). Fails without changes when full.
function EchoRules.GrantPet(h: Hunter, def: any, id: string, now: number, how: string): (boolean, Item | string)
	if type(def) ~= "string" or Config.PETS[def] == nil then
		return false, "unknown_pet"
	end
	if not isId(id) or h.items[id] then
		return false, "bad_id"
	end
	if EchoRules.ItemCount(h) >= Config.PET_CAPACITY then
		return false, "inventory_full"
	end
	local item: Item = {
		id = id,
		def = def,
		variant = "normal",
		level = 1,
		xp = 0,
		locked = false,
		favorite = false,
		t = now,
		how = how,
	}
	h.items[id] = item
	h.everOwned[def] = true
	return true, item
end

-- Shop pets: one copy at a time, unlocked by finding the pet's relic. newId is a fresh server-made id.
function EchoRules.TryBuyPet(h: Hunter, def: any, newId: string, now: number): (boolean, string?)
	local pet = if type(def) == "string" then Config.PETS[def] else nil
	local shop = if pet then pet.shop else nil
	if shop == nil then
		return false, "unknown_pet"
	end
	if EchoRules.OwnsDef(h, def) then
		return false, "already_owned"
	end
	if (h.found[shop.requires] or 0) < 1 then
		return false, "locked"
	end
	if EchoRules.ItemCount(h) >= Config.PET_CAPACITY then
		return false, "inventory_full" -- checked before spending, so a full inventory never eats shards
	end
	local ok, balance, reason = Currency.TrySpend(h.shards, shop.cost)
	if not ok then
		return false, reason
	end
	local granted, why = EchoRules.GrantPet(h, def, newId, now, "shop")
	if not granted then
		return false, why :: string
	end
	h.shards = balance
	return true, nil
end

-- Any change to the equipped set drops current reveals, so one pulse can't combine
-- one set's range with another set's strength.
function EchoRules.TryEquip(h: Hunter, itemId: any): (boolean, string?)
	if not isId(itemId) or h.items[itemId] == nil then
		return false, "not_owned"
	end
	if table.find(h.equipped, itemId) then
		return false, "already_equipped"
	end
	if #h.equipped >= h.slots then
		return false, "slots_full"
	end
	table.insert(h.equipped, itemId)
	table.clear(h.revealed)
	return true, nil
end

function EchoRules.TryUnequip(h: Hunter, itemId: any): (boolean, string?)
	local i = if isId(itemId) then table.find(h.equipped, itemId) else nil
	if i == nil then
		return false, "not_equipped"
	end
	table.remove(h.equipped, i)
	table.clear(h.revealed)
	return true, nil
end

-- Toggles the locked or favorite flag on an owned item.
function EchoRules.TrySetFlag(h: Hunter, itemId: any, flag: any, on: any): (boolean, string?)
	local item = if isId(itemId) then h.items[itemId] else nil
	if item == nil then
		return false, "not_owned"
	end
	if (flag ~= "locked" and flag ~= "favorite") or type(on) ~= "boolean" then
		return false, "bad_flag"
	end
	(item :: any)[flag] = on
	return true, nil
end

function EchoRules.ZoneOpen(h: Hunter, zoneId: string): boolean
	local zone = Config.ZONES[zoneId]
	return zone ~= nil and (zone.unlock == nil or h.zones[zoneId] == true)
end

-- Unlocks a zone: costs Shards and needs one personal discovery of the required relic.
function EchoRules.TryUnlockZone(h: Hunter, zoneId: any): (boolean, string?)
	local zone = if type(zoneId) == "string" then Config.ZONES[zoneId] else nil
	if zone == nil then
		return false, "unknown_zone"
	end
	local unlock = zone.unlock
	if unlock == nil or h.zones[zoneId] then
		return false, "already_open"
	end
	if (h.found[unlock.requires] or 0) < 1 then
		return false, "locked"
	end
	local ok, balance, reason = Currency.TrySpend(h.shards, unlock.cost)
	if not ok then
		return false, reason
	end
	h.shards = balance
	h.zones[zoneId] = true
	return true, nil
end

-- Weighted relic pick for a new node in zoneId. roll must come from the server's Random:NextNumber() in [0, 1).
function EchoRules.PickRelic(roll: number, zoneId: string): string
	local ids = {}
	local total = 0
	for _, id in Config.RELIC_ORDER do
		if Config.RELICS[id].zone == zoneId then
			table.insert(ids, id)
			total += Config.RELICS[id].weight
		end
	end
	assert(#ids > 0, "zone has no relics: " .. tostring(zoneId))
	local t = roll * total
	for _, id in ids do
		t -= Config.RELICS[id].weight
		if t < 0 then
			return id
		end
	end
	return ids[1] -- roll outside [0, 1) or NaN falls back to the zone's commonest relic
end

return EchoRules
