--!strict
-- Pet growth and crafting. Pure; the server passes fresh ids and applies results.
-- Protected pets (locked, favorite or equipped) are never consumed by recycle or craft.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")

local PetRules = {}

-- XP needed to go from level to level + 1.
function PetRules.XpToNext(level: number): number
	return math.floor(Config.PET_XP.base * level ^ Config.PET_XP.exponent)
end

-- Adds xp to every equipped pet. Returns true if any pet levelled up.
function PetRules.AddXp(h: Rules.Hunter, xp: number): boolean
	if not Currency.IsAmount(xp) then
		return false
	end
	local levelled = false
	for _, id in h.equipped do
		local item = h.items[id]
		if item and item.level < Config.PET_MAX_LEVEL then
			item.xp += xp
			while item.level < Config.PET_MAX_LEVEL and item.xp >= PetRules.XpToNext(item.level) do
				item.xp -= PetRules.XpToNext(item.level)
				item.level += 1
				levelled = true
			end
			if item.level >= Config.PET_MAX_LEVEL then
				item.xp = 0
			end
		end
	end
	return levelled
end

function PetRules.IsProtected(h: Rules.Hunter, item: Rules.Item): boolean
	return item.locked or item.favorite or table.find(h.equipped, item.id) ~= nil
end

-- Resolves a client list of exact item ids: a table of 1..max distinct owned, unprotected ids.
local function pick(h: Rules.Hunter, ids: any, max: number): ({ Rules.Item }?, string?)
	if type(ids) ~= "table" or #ids < 1 or #ids > max then
		return nil, "bad_list"
	end
	local seen, items = {}, {}
	for i = 1, #ids do
		local id = ids[i]
		local item = if Rules.IsId(id) then h.items[id] else nil
		if item == nil then
			return nil, "not_owned"
		end
		if seen[id] then
			return nil, "duplicate"
		end
		if PetRules.IsProtected(h, item) then
			return nil, "protected"
		end
		seen[id] = true
		table.insert(items, item)
	end
	return items, nil
end

-- A golden pet is made of 5 normal copies, a rainbow of 5 golden: recycling returns the copies' base essence.
local COPIES = {
	normal = 1,
	golden = Config.CRAFTS.golden.count,
	rainbow = Config.CRAFTS.golden.count * Config.CRAFTS.rainbow.count,
}

function PetRules.EssenceFor(item: Rules.Item): number
	if item.how == "shop" or item.how == "migrated" or item.how == "milestone" then
		return 0 -- free or Shard-bought starter pets must not mint Essence
	end
	local pet = Config.PETS[item.def]
	local base = if pet then Config.ESSENCE_PER_RARITY[pet.rarity] or 0 else 0
	return base * (COPIES[item.variant] or 1)
end

-- Recycles the exact listed pets into Essence. All or nothing: one protected or missing pet refuses the lot.
function PetRules.TryRecycle(h: Rules.Hunter, ids: any): (boolean, number | string)
	local items, reason = pick(h, ids, Config.RECYCLE_MAX)
	if items == nil then
		return false, reason :: string
	end
	local gained = 0
	for _, item in items do
		gained += PetRules.EssenceFor(item)
	end
	if h.essence + gained > Currency.MAX_BALANCE then
		return false, "over_cap"
	end
	for _, item in items do
		h.items[item.id] = nil
	end
	h.essence += gained
	return true, gained
end

function PetRules.CraftCost(kind: string, def: string): number?
	local craft = Config.CRAFTS[kind]
	local pet = Config.PETS[def]
	if craft == nil or pet == nil then
		return nil
	end
	return craft.essence * (Config.RARITY_RANK[pet.rarity] or 1)
end

-- Turns the exact listed copies (same pet, the recipe's input variant) into one upgraded pet with a new id.
-- The new pet keeps the highest level and XP among the inputs. Checks everything before consuming anything.
function PetRules.TryCraft(h: Rules.Hunter, kind: any, ids: any, newId: string, now: number): (boolean, Rules.Item | string)
	local craft = if type(kind) == "string" then Config.CRAFTS[kind] else nil
	if craft == nil then
		return false, "unknown_craft"
	end
	local items, reason = pick(h, ids, craft.count)
	if items == nil then
		return false, reason :: string
	end
	if #items ~= craft.count then
		return false, "wrong_count"
	end
	local def = items[1].def
	local best = items[1]
	for _, item in items do
		if item.def ~= def or item.variant ~= craft.from then
			return false, "mismatch"
		end
		if item.level > best.level or (item.level == best.level and item.xp > best.xp) then
			best = item
		end
	end
	local cost = PetRules.CraftCost(kind, def) :: number
	if h.essence < cost then
		return false, "insufficient"
	end
	if not Rules.IsId(newId) or h.items[newId] then
		return false, "bad_id"
	end
	-- Commit: consume inputs, then grant (capacity can only shrink here, so the grant cannot fail on space).
	for _, item in items do
		h.items[item.id] = nil
	end
	h.essence -= cost
	local ok, made = Rules.GrantPet(h, def, newId, now, "craft")
	assert(ok, "craft grant failed: " .. tostring(made))
	local result = made :: Rules.Item
	result.variant, result.level, result.xp = kind, best.level, best.xp
	return true, result
end

return PetRules
