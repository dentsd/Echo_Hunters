--!strict
-- Scanner modules, extra pet slots and pet loadouts. Pure; the server applies the results.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")

local GearRules = {}

-- Cost to reach the next level of a module (crafting is reaching level 1). Nil at max or unknown.
function GearRules.ModuleCost(h: Rules.Hunter, moduleId: any): (number?, number?)
	local mod = if type(moduleId) == "string" then Config.MODULES[moduleId] else nil
	if mod == nil then
		return nil, nil
	end
	local nextLevel = (h.modules[moduleId] or 0) + 1
	if nextLevel > Config.MODULE_MAX_LEVEL then
		return nil, nil
	end
	return mod.essence * nextLevel * nextLevel, mod.shards * nextLevel * nextLevel
end

-- Crafts level 1 or upgrades by one level; pays both costs or nothing.
function GearRules.TryUpgradeModule(h: Rules.Hunter, moduleId: any): (boolean, string?)
	if type(moduleId) ~= "string" or Config.MODULES[moduleId] == nil then
		return false, "unknown_module"
	end
	local essence, shards = GearRules.ModuleCost(h, moduleId)
	if essence == nil or shards == nil then
		return false, "max_level"
	end
	if h.essence < essence then
		return false, "insufficient"
	end
	local ok, balance, reason = Currency.TrySpend(h.shards, shards)
	if not ok then
		return false, reason
	end
	h.shards, h.essence = balance, h.essence - essence
	h.modules[moduleId] = (h.modules[moduleId] or 0) + 1
	return true, nil
end

-- One active module. nil unequips. Changes drop reveals, like pet changes.
function GearRules.TryEquipModule(h: Rules.Hunter, moduleId: any): (boolean, string?)
	if moduleId ~= nil and (type(moduleId) ~= "string" or (h.modules[moduleId] or 0) < 1) then
		return false, "not_owned"
	end
	if moduleId ~= nil and not Config.SCANNERS[Rules.ScannerTier(h)].modules[moduleId] then
		return false, "scanner_incompatible" -- this module needs a later scanner
	end
	h.module = moduleId
	table.clear(h.revealed)
	return true, nil
end

function GearRules.NextSlotCost(h: Rules.Hunter): number?
	return Config.SLOT_COSTS[h.slots - Config.PET_SLOTS.start + 1]
end

function GearRules.TryBuySlot(h: Rules.Hunter): (boolean, string?)
	local cost = GearRules.NextSlotCost(h)
	if cost == nil or h.slots >= Config.PET_SLOTS.freeMax then
		return false, "max_level"
	end
	local ok, balance, reason = Currency.TrySpend(h.shards, cost)
	if not ok then
		return false, reason
	end
	h.shards, h.slots = balance, h.slots + 1
	return true, nil
end

local function validIndex(i: any): boolean
	return type(i) == "number" and i == math.floor(i) and i >= 1 and i <= Config.LOADOUTS
end

-- Stores the currently equipped pets (exact ids) in loadout i.
function GearRules.TrySaveLoadout(h: Rules.Hunter, i: any): (boolean, string?)
	if not validIndex(i) then
		return false, "bad_loadout"
	end
	for k = #h.loadouts + 1, i - 1 do
		h.loadouts[k] = {}
	end
	h.loadouts[i] = table.clone(h.equipped)
	return true, nil
end

-- Equips exactly the pets in loadout i that the player still owns, up to the slot count.
-- Missing pets are skipped, never replaced by look-alikes. Returns ok, how many were missing.
function GearRules.TryUseLoadout(h: Rules.Hunter, i: any): (boolean, number | string)
	local set = if validIndex(i) then h.loadouts[i] else nil
	if set == nil or #set == 0 then
		return false, "empty_loadout"
	end
	table.clear(h.equipped)
	table.clear(h.revealed)
	local missing = 0
	for _, id in set do
		if h.items[id] and #h.equipped < h.slots and not table.find(h.equipped, id) then
			table.insert(h.equipped, id)
		else
			missing += 1
		end
	end
	return true, missing
end

-- Scanner score for an Equip Best mode, relative to a fresh scanner. Uses the real stat calculation, so caps
-- and evolution factors count exactly as in play. maxHardness: strength above what the current zone needs
-- is worth nothing (that is why a +1 Strength pet can lose to a range pet once Strength is already enough).
GearRules.MODES = { overall = true, strength = true, reveal = true, pickup = true, efficiency = true }
local function scoreFor(s: Rules.Stats, mode: string, maxHardness: number): number
	local P = Config.PULSE
	local reveal = s.radius / P.baseRadius
	local strength = math.min(s.strength, maxHardness) * 0.35
	local pickup = s.pickup / 10
	local rate = P.baseCooldown / s.cooldown
	if mode == "strength" then
		return s.strength * 10 + reveal * 0.01
	elseif mode == "reveal" then
		return reveal * 10 + strength * 0.01
	elseif mode == "pickup" then
		return pickup * 10 + reveal * 0.01
	elseif mode == "efficiency" then
		return rate * 10 + reveal * 0.01
	end
	return reveal + strength + rate + pickup * 0.5
end
local function overall(s: Rules.Stats): number
	return scoreFor(s, "overall", math.huge)
end
GearRules.Overall = overall
GearRules.Score = scoreFor

-- Equip Best (overall): fills the slots one pet at a time, each time adding the pet that raises the
-- overall score most, so capped bonuses (e.g. a third strength pet) are not wasted. Loadouts are untouched.
function GearRules.EquipBest(h: Rules.Hunter, mode: any?, maxHardness: number?): (boolean, number)
	local m = if type(mode) == "string" and GearRules.MODES[mode] then mode else "overall"
	local cap = maxHardness or math.huge
	local function score(st: Rules.Stats): number
		return scoreFor(st, m, cap)
	end
	table.clear(h.equipped)
	table.clear(h.revealed)
	local ids = {}
	for id in h.items do
		table.insert(ids, id)
	end
	table.sort(ids) -- deterministic ties
	local current = score(Rules.Stats(h))
	for _ = 1, h.slots do
		local bestId, bestScore = nil, current
		for _, id in ids do
			if not table.find(h.equipped, id) then
				table.insert(h.equipped, id)
				local sc = score(Rules.Stats(h))
				table.remove(h.equipped)
				if sc > bestScore + 1e-9 then
					bestId, bestScore = id, sc
				end
			end
		end
		if bestId == nil then
			break -- the caps are reached: nothing left improves the scanner
		end
		table.insert(h.equipped, bestId)
		current = bestScore
	end
	-- Fill any free slots anyway (equipped pets earn XP): strongest single pets first.
	local rest = {}
	for _, id in ids do
		if not table.find(h.equipped, id) then
			local item = h.items[id]
			local pet = Config.PETS[item.def]
			local f = Rules.PetFactor(item)
			local solo = (pet.rangeMult - 1) * f + pet.strengthAdd * 0.35 + (1 - pet.cooldownMult) * f + ((pet.pickupMult or 1) - 1) * f
			table.insert(rest, { id = id, score = solo + item.level * 1e-4 })
		end
	end
	table.sort(rest, function(a, b)
		return if a.score ~= b.score then a.score > b.score else a.id < b.id
	end)
	for _, r in rest do
		if #h.equipped >= h.slots then
			break
		end
		table.insert(h.equipped, r.id)
	end
	return true, #h.equipped
end

return GearRules
