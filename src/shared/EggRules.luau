--!strict
-- Egg hatching. Pure: the server supplies random numbers from its own Random and fresh item ids.
-- Roll order, per hatch:
--   1. Secret: secretRoll < 1 / SECRET_ONE_IN  -> Secret pet (also resets pity).
--   2. Pity: if the previous LEGENDARY_PITY - 1 hatches had no Legendary or better -> Legendary.
--   3. Otherwise the EGG_ODDS table picks the rarity.
-- Then a pet is picked uniformly from that rarity's pool. Pity counts every hatch of any egg.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")

local EggRules = {}

export type Rolls = { secret: number, rarity: number, pick: number } -- each in [0, 1)
export type Result = { id: string, def: string, rarity: string }

local function inUnit(x: number): boolean
	return type(x) == "number" and x >= 0 and x < 1
end

-- Returns the rarity for one hatch given the current pity count (hatches since the last Legendary+).
function EggRules.RollRarity(rolls: Rolls, pity: number): string
	if inUnit(rolls.secret) and rolls.secret < 1 / Config.SECRET_ONE_IN then
		return "Secret"
	end
	if pity >= Config.LEGENDARY_PITY - 1 then
		return "Legendary"
	end
	local t = if inUnit(rolls.rarity) then rolls.rarity * 100 else 0
	for _, rarity in Config.EGG_RARITY_ORDER do
		t -= Config.EGG_ODDS[rarity]
		if t < 0 then
			return rarity
		end
	end
	return Config.EGG_RARITY_ORDER[1] -- float edge at the top of the range
end

function EggRules.PickPet(egg: Config.Egg, rarity: string, pick: number): string
	local list = egg.pool[rarity]
	local i = if inUnit(pick) then math.floor(pick * #list) + 1 else 1
	return list[i]
end

-- Hatches count eggs (1, or 3 once unlocked). Checks everything before changing anything:
-- unknown egg, count, inventory space for every pet, and shards. Returns ok, results or reason.
function EggRules.TryHatch(
	h: Rules.Hunter,
	eggId: any,
	count: any,
	roll: () -> Rolls,
	newId: () -> string,
	now: number
): (boolean, { Result } | string)
	local egg = if type(eggId) == "string" then Config.EGGS[eggId] else nil
	if egg == nil then
		return false, "unknown_egg"
	end
	if count == "auto" then
		-- Auto Hatch: the largest batch you are allowed and can afford and fit, up to 3
		local maxBatch = if h.hatches >= Config.TRIPLE_HATCH_AFTER then 3 else 1
		local space = Config.PET_CAPACITY - Rules.ItemCount(h)
		count = math.min(maxBatch, math.floor(h.shards / egg.cost), space)
		if count < 1 then
			return false, if space < 1 then "inventory_full" else "insufficient"
		end
	end
	if count ~= 1 and count ~= 2 and count ~= 3 then
		return false, "bad_count"
	end
	if count == 2 and h.hatches < Config.TRIPLE_HATCH_AFTER then
		return false, "triple_locked"
	end
	if count == 3 and h.hatches < Config.TRIPLE_HATCH_AFTER then
		return false, "triple_locked"
	end
	if Rules.ItemCount(h) + count > Config.PET_CAPACITY then
		return false, "inventory_full"
	end
	local ok, balance, reason = Currency.TrySpend(h.shards, egg.cost * count)
	if not ok then
		return false, reason :: string
	end
	h.shards = balance
	local results = {}
	for _ = 1, count do
		local rolls = roll()
		local rarity = EggRules.RollRarity(rolls, h.pity)
		local def = EggRules.PickPet(egg, rarity, rolls.pick)
		local granted, item = Rules.GrantPet(h, def, newId(), now, "egg")
		-- capacity and ids were checked above, so this only fails on a server bug; stop rather than overcharge silently
		assert(granted, "hatch grant failed: " .. tostring(item))
		h.hatches += 1
		h.pity = if rarity == "Legendary" or rarity == "Secret" then 0 else h.pity + 1
		table.insert(results, { id = (item :: Rules.Item).id, def = def, rarity = rarity })
	end
	return true, results
end

return EggRules
