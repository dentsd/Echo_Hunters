--!strict
-- Contracts: short goals the server generates and tracks. Pure; the server supplies random numbers and ids.
-- Progress only moves from server-side collect events; the client can only ask to claim a finished one,
-- and the reward uses the contract id as its grant id, so it pays once.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")

local ProgressRules = {}

local RANKS = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5 }

local function pickOf<T>(list: { T }, roll: number): T
	local i = math.floor(math.clamp(roll, 0, 0.999999) * #list) + 1
	return list[i]
end

-- Builds a contract the player can finish with their current zones and strength. rolls are in [0, 1).
function ProgressRules.NewContract(h: Rules.Hunter, id: string, r1: number, r2: number, r3: number): Rules.Contract
	local open = {}
	for _, zoneId in Config.ZONE_ORDER do
		if Rules.ZoneOpen(h, zoneId) then
			table.insert(open, zoneId)
		end
	end
	local zone = pickOf(open, r1)
	local scale = Config.CONTRACTS.scale[zone] or 1
	-- upgrade strength only: it can't go down, so a contract never becomes impossible by unequipping a pet
	local strength = Config.PULSE.baseStrength + h.levels.Strength * Config.UPGRADES.Strength.perLevel
	-- rarities above Common in this zone that the player can already crack
	local reachable = {}
	for _, relicId in Config.RELIC_ORDER do
		local relic = Config.RELICS[relicId]
		if relic.zone == zone and relic.hardness <= strength and (RANKS[relic.rarity] or 0) >= 3 and (RANKS[relic.rarity] or 0) <= 4 then
			table.insert(reachable, relic.rarity)
		end
	end
	local kinds = { "collect", "shards" }
	if #reachable > 0 then
		table.insert(kinds, "rarity")
	end
	local kind = pickOf(kinds, r2)
	if kind == "collect" then
		local target = pickOf(Config.CONTRACTS.collectTargets, r3)
		return { id = id, kind = kind, zone = zone, target = target, progress = 0, reward = scale * target * 3 }
	elseif kind == "shards" then
		local target = scale * pickOf(Config.CONTRACTS.shardsMult, r3)
		return { id = id, kind = kind, zone = zone, target = target, progress = 0, reward = math.floor(target * 0.5) }
	else
		local rarity = pickOf(reachable, r3)
		return {
			id = id,
			kind = kind,
			zone = zone,
			target = 1,
			rarity = rarity,
			progress = 0,
			reward = scale * (if rarity == "Epic" then 120 else 40),
		}
	end
end

-- Tops the hunter up to the active count. Returns true if any were added.
function ProgressRules.Fill(h: Rules.Hunter, newId: () -> string, roll: () -> number): boolean
	local added = false
	while #h.contracts < Config.CONTRACTS.active do
		table.insert(h.contracts, ProgressRules.NewContract(h, newId(), roll(), roll(), roll()))
		added = true
	end
	return added
end

-- Advances contracts from one server-validated collect. gained is the Shards actually paid.
-- Returns true if any contract's progress changed.
function ProgressRules.OnCollect(h: Rules.Hunter, relicId: string, gained: number): boolean
	local relic = Config.RELICS[relicId]
	if relic == nil then
		return false
	end
	local changed = false
	for _, c in h.contracts do
		if c.zone == relic.zone and c.progress < c.target then
			local rareEnough = c.kind == "rarity" and c.rarity ~= nil and (RANKS[relic.rarity] or 0) >= (RANKS[c.rarity] or 99)
			local step = if c.kind == "shards" then gained elseif c.kind == "collect" or rareEnough then 1 else 0
			if step > 0 then
				c.progress = math.min(c.target, c.progress + step)
				changed = true
			end
		end
	end
	return changed
end

-- Pays a finished contract and removes it (the caller refills). contractId comes from the client.
function ProgressRules.TryClaim(h: Rules.Hunter, contractId: any): (boolean, string?)
	if not Rules.IsId(contractId) then
		return false, "unknown_contract"
	end
	for i, c in h.contracts do
		if c.id == contractId then
			if c.progress < c.target then
				return false, "not_done"
			end
			local ok, balance, reason = Currency.TryGrant(h.shards, c.reward, "contract:" .. c.id, h.grants)
			if not ok then
				return false, reason
			end
			h.shards = balance
			table.remove(h.contracts, i)
			return true, nil
		end
	end
	return false, "unknown_contract"
end

return ProgressRules
