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
	h.module = moduleId
	table.clear(h.revealed)
	return true, nil
end

function GearRules.NextSlotCost(h: Rules.Hunter): number?
	return Config.SLOT_COSTS[h.slots - Config.PET_SLOTS.start + 1]
end

function GearRules.TryBuySlot(h: Rules.Hunter): (boolean, string?)
	local cost = GearRules.NextSlotCost(h)
	if cost == nil or h.slots >= Config.PET_SLOTS.max then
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

return GearRules
