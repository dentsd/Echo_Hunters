--!strict
-- Echo Hunters core loop rules (M1): Pulse -> Reveal -> Collect -> Upgrade/Companion.
-- Pure: the server owns each Hunter, the clock, character positions, nodes and randomness.
-- Functions mutate the Hunter in place and never trust values a client could choose,
-- except ids, which are looked up in the config.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")

local EchoRules = {}

export type Hunter = {
	shards: number,
	grants: { [string]: boolean },
	levels: { [string]: number },
	owned: { [string]: boolean },
	equipped: string?,
	found: { [string]: number },
	lastPulse: number,
	revealed: { [string]: number }, -- node id -> reveal expiry time
}
-- id must be unique per spawn (the server builds it); it is also the grant id, so a node pays once.
export type Node = { id: string, relicId: string, x: number, z: number }
export type Stats = { radius: number, strength: number, cooldown: number }

function EchoRules.NewHunter(): Hunter
	local levels = {}
	for _, id in Config.UPGRADE_ORDER do
		levels[id] = 0
	end
	return {
		shards = 0,
		grants = {},
		levels = levels,
		owned = {},
		equipped = nil,
		found = {},
		lastPulse = -math.huge,
		revealed = {},
	}
end

function EchoRules.Stats(h: Hunter): Stats
	local P, U = Config.PULSE, Config.UPGRADES
	local radius = P.baseRadius + h.levels.Range * U.Range.perLevel
	local strength = P.baseStrength + h.levels.Strength * U.Strength.perLevel
	local cooldown = P.baseCooldown
	local c = if h.equipped then Config.COMPANIONS[h.equipped] else nil
	if c then
		radius *= c.rangeMult
		strength += c.strengthAdd
		cooldown *= c.cooldownMult
	end
	return { radius = radius, strength = strength, cooldown = cooldown }
end

-- Reveals every node within the pulse radius of (x, z). Returns ok, revealed node ids or reason.
function EchoRules.TryPulse(
	h: Hunter,
	now: number,
	x: number,
	z: number,
	nodes: { Node }
): (boolean, { string } | string)
	local s = EchoRules.Stats(h)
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
			h.revealed[n.id] = now + Config.PULSE.revealSeconds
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
	local dx, dz = node.x - x, node.z - z
	local reach = Config.PULSE.collectReach
	if dx * dx + dz * dz > reach * reach then
		return false, "too_far"
	end
	if relic.hardness > EchoRules.Stats(h).strength then
		return false, "too_hard"
	end
	-- shortcut: grants ledger grows by one entry per relic for the session; prune or persist it with DataStore saves.
	local ok, balance, reason = Currency.TryGrant(h.shards, relic.value, node.id, h.grants)
	if not ok then
		return false, reason :: string
	end
	h.shards = balance
	h.revealed[node.id] = nil
	h.found[node.relicId] = (h.found[node.relicId] or 0) + 1
	return true, relic.value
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

function EchoRules.TryBuyCompanion(h: Hunter, companionId: any): (boolean, string?)
	local c = if type(companionId) == "string" then Config.COMPANIONS[companionId] else nil
	if c == nil then
		return false, "unknown_companion"
	end
	if h.owned[companionId] then
		return false, "already_owned"
	end
	if (h.found[c.requires] or 0) < 1 then
		return false, "locked"
	end
	local ok, balance, reason = Currency.TrySpend(h.shards, c.cost)
	if not ok then
		return false, reason
	end
	h.shards = balance
	h.owned[companionId] = true
	return true, nil
end

-- companionId nil unequips. Changing companion drops current reveals, so one pulse can't
-- combine one companion's range with another's strength.
function EchoRules.TryEquip(h: Hunter, companionId: any): (boolean, string?)
	if companionId == nil then
		h.equipped = nil
		table.clear(h.revealed)
		return true, nil
	end
	if type(companionId) ~= "string" or Config.COMPANIONS[companionId] == nil then
		return false, "unknown_companion"
	end
	if not h.owned[companionId] then
		return false, "not_owned"
	end
	h.equipped = companionId
	table.clear(h.revealed)
	return true, nil
end

-- Weighted relic pick for a new node. roll must come from the server's Random:NextNumber() in [0, 1).
function EchoRules.PickRelic(roll: number): string
	local total = 0
	for _, id in Config.RELIC_ORDER do
		total += Config.RELICS[id].weight
	end
	local t = roll * total
	for _, id in Config.RELIC_ORDER do
		t -= Config.RELICS[id].weight
		if t < 0 then
			return id
		end
	end
	return Config.RELIC_ORDER[1] -- roll outside [0, 1) or NaN falls back to the commonest relic
end

return EchoRules
