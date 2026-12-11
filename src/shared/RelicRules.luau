--!strict
-- Inventory Relics and the tutorial. Pure; the server supplies ids, times and decides where signals are.
-- Relics are stackable by type. Discovery (relicsFound) only counts Relics this player collected.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")

local RelicRules = {}

-- Weighted Relic type for a new signal in zoneId. roll in [0, 1).
function RelicRules.Pick(roll: number, zoneId: string): string?
	local ids, total = {}, 0
	for _, id in Config.RELIC_ORDER do
		local r = Config.RELICS[id]
		if r.zone == zoneId then
			table.insert(ids, id)
			total += Config.RELIC_SIGNALS.weight[r.rarity]
		end
	end
	if #ids == 0 then
		return nil
	end
	local t = math.clamp(if roll == roll then roll else 0, 0, 0.999999) * total
	for _, id in ids do
		t -= Config.RELIC_SIGNALS.weight[Config.RELICS[id].rarity]
		if t < 0 then
			return id
		end
	end
	return ids[1]
end

-- Deliberate pickup: the server checked the signal exists, is revealed for this player and in reach.
-- Strength must meet the Relic's hardness. Returns ok, reason.
function RelicRules.TryCollect(h: Rules.Hunter, relicId: any): (boolean, string?)
	local r = if type(relicId) == "string" then Config.RELICS[relicId] else nil
	if r == nil then
		return false, "unknown_relic"
	end
	if not Rules.ZoneOpen(h, r.zone) then
		return false, "zone_locked"
	end
	if Rules.Stats(h).strength < r.hardness then
		return false, "too_hard"
	end
	h.relics[relicId] = (h.relics[relicId] or 0) + 1
	h.relicsFound[relicId] = (h.relicsFound[relicId] or 0) + 1
	h.relicsEver[relicId] = true
	return true, nil
end

function RelicRules.TrySetLock(h: Rules.Hunter, relicId: any, on: any): (boolean, string?)
	if type(relicId) ~= "string" or Config.RELICS[relicId] == nil or type(on) ~= "boolean" then
		return false, "bad_request"
	end
	h.relicLocks[relicId] = if on then true else nil
	return true, nil
end

-- Voluntary sale: { [relicId] = quantity }. All or nothing; locked types are refused. Returns ok, essence or reason.
function RelicRules.TrySell(h: Rules.Hunter, order: any): (boolean, number | string)
	if type(order) ~= "table" then
		return false, "bad_request"
	end
	local total, lines = 0, 0
	for id, qty in order do
		local r = if type(id) == "string" then Config.RELICS[id] else nil
		if r == nil or type(qty) ~= "number" or qty < 1 or qty ~= math.floor(qty) then
			return false, "bad_request"
		end
		if h.relicLocks[id] then
			return false, "protected"
		end
		if (h.relics[id] or 0) < qty then
			return false, "not_owned"
		end
		lines += 1
		total += r.sell * qty
	end
	if lines == 0 then
		return false, "bad_request"
	end
	if h.essence + total > Currency.MAX_BALANCE then
		return false, "over_cap"
	end
	for id, qty in order do
		h.relics[id] -= qty
		if h.relics[id] <= 0 then
			h.relics[id] = nil
		end
	end
	h.essence += total
	return true, total
end

-- Tutorial events: "pulse", "enter_cavern", "collect". Returns true when the starter pet should be granted
-- (exactly once: on the step 0 -> 1 transition).
function RelicRules.TutorialEvent(h: Rules.Hunter, event: string, collected: number?): boolean
	if h.tutorial == 0 and event == "pulse" then
		h.tutorial = 1
		return true
	elseif h.tutorial == 1 and event == "enter_cavern" then
		h.tutorial = 2
	elseif h.tutorial == 2 and event == "collect" and (collected or 0) >= Config.TUTORIAL.collectTarget then
		h.tutorial = Config.TUTORIAL.steps
	end
	return false
end

return RelicRules
