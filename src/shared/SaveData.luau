--!strict
-- Converts a Hunter to and from the table kept in the data store. Pure.
-- Load treats stored data as untrusted: unknown ids and bad values are dropped, not trusted.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")

local SaveData = {}

SaveData.VERSION = 1

export type Saved = {
	v: number,
	shards: number,
	levels: { [string]: number },
	owned: { string },
	equipped: string?,
	found: { [string]: number },
}

function SaveData.Serialize(h: Rules.Hunter): Saved
	local owned = {}
	for _, id in Config.COMPANION_ORDER do
		if h.owned[id] then
			table.insert(owned, id)
		end
	end
	return {
		v = SaveData.VERSION,
		shards = h.shards,
		levels = table.clone(h.levels),
		owned = owned,
		equipped = h.equipped,
		found = table.clone(h.found),
	}
end

local function wholeIn(x: any, lo: number, hi: number): boolean
	return type(x) == "number" and x == x and x >= lo and x <= hi and math.floor(x) == x
end

-- Returns a fresh Hunter built from data; anything invalid falls back to the default.
function SaveData.Load(data: any): Rules.Hunter
	local h = Rules.NewHunter()
	if type(data) ~= "table" then
		return h
	end
	if wholeIn(data.shards, 0, Currency.MAX_BALANCE) then
		h.shards = data.shards
	end
	if type(data.levels) == "table" then
		for _, id in Config.UPGRADE_ORDER do
			if wholeIn(data.levels[id], 0, Config.UPGRADES[id].maxLevel) then
				h.levels[id] = data.levels[id]
			end
		end
	end
	if type(data.owned) == "table" then
		for _, id in data.owned do
			if type(id) == "string" and Config.COMPANIONS[id] then
				h.owned[id] = true
			end
		end
	end
	if type(data.equipped) == "string" and h.owned[data.equipped] then
		h.equipped = data.equipped
	end
	if type(data.found) == "table" then
		for _, id in Config.RELIC_ORDER do
			if wholeIn(data.found[id], 1, 1e9) then
				h.found[id] = data.found[id]
			end
		end
	end
	return h
end

return SaveData
