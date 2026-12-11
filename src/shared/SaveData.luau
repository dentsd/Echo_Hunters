--!strict
-- Converts a Hunter to and from the table kept in the data store. Pure.
-- Load treats stored data as untrusted: unknown ids and bad values are dropped, not trusted.

local Config = require("./EchoConfig")
local Currency = require("./CurrencyRules")
local Rules = require("./EchoRules")
local Tree = require("./TreeConfig")

local SaveData = {}

SaveData.VERSION = 4 -- 3: upgrade tree nodes; 4: relics, tutorial, kept unknown fields
-- Fields this version reads or deliberately drops (legacy). Anything else in a save is kept as-is and written
-- back, so a server running older code never wipes data a newer version added.
local KNOWN = {
	v = true, lock = true, orphans = true, shards = true, found = true, items = true, equipped = true, slots = true,
	everOwned = true, essence = true, zones = true, mastery = true, relics = true, relicLocks = true,
	relicsFound = true, relicsEver = true, tutorial = true, modules = true, module = true, loadouts = true,
	contracts = true, nodes = true, settings = true, hatches = true, pity = true,
	levels = true, owned = true, -- legacy (v1/v2), migrated on load
}
SaveData.MAX_ITEMS = 1000 -- hard bound on stored items, above any capacity the game hands out

export type SavedItem = {
	def: string,
	variant: string,
	level: number,
	xp: number,
	locked: boolean,
	favorite: boolean,
	t: number,
	how: string,
}

export type Saved = {
	v: number,
	orphans: { [string]: any }?,
	shards: number,
	nodes: { string },
	settings: { autoPulse: boolean, autoPickup: boolean },
	found: { [string]: number },
	items: { [string]: SavedItem },
	equipped: { string },
	slots: number,
	everOwned: { string },
	essence: number,
	zones: { string },
	mastery: { [string]: number },
	relics: { [string]: number },
	relicLocks: { string },
	relicsFound: { [string]: number },
	relicsEver: { string },
	tutorial: number,
	modules: { [string]: number },
	module: string?,
	loadouts: { { string } },
	contracts: { Rules.Contract },
	hatches: number,
	pity: number,
	lock: { job: string, t: number }?,
}

function SaveData.Serialize(h: Rules.Hunter): Saved
	local items = {}
	for id, it in h.items do
		items[id] = {
			def = it.def,
			variant = it.variant,
			level = it.level,
			xp = it.xp,
			locked = it.locked,
			favorite = it.favorite,
			t = it.t,
			how = it.how,
		}
	end
	local everOwned = {}
	for def in h.everOwned do
		table.insert(everOwned, def)
	end
	table.sort(everOwned)
	local out: any = {
		v = SaveData.VERSION,
		orphans = if next(h.orphans) then table.clone(h.orphans) else nil,
		shards = h.shards,
		nodes = (function()
			local list = {}
			for _, id in Tree.ORDER do
				if h.nodes[id] then
					table.insert(list, id)
				end
			end
			return list
		end)(),
		settings = table.clone(h.settings),
		found = table.clone(h.found),
		items = items,
		equipped = table.clone(h.equipped),
		slots = h.slots,
		everOwned = everOwned,
		essence = h.essence,
		mastery = table.clone(h.mastery),
		relics = table.clone(h.relics),
		relicLocks = (function()
			local l = {}
			for id in h.relicLocks do
				table.insert(l, id)
			end
			table.sort(l)
			return l
		end)(),
		relicsFound = table.clone(h.relicsFound),
		relicsEver = (function()
			local l = {}
			for id in h.relicsEver do
				table.insert(l, id)
			end
			table.sort(l)
			return l
		end)(),
		tutorial = h.tutorial,
		modules = table.clone(h.modules),
		module = h.module,
		loadouts = (function()
			local list = {}
			for _, set in h.loadouts do
				table.insert(list, table.clone(set))
			end
			return list
		end)(),
		contracts = (function()
			local list = {}
			for _, c in h.contracts do
				table.insert(list, table.clone(c))
			end
			return list
		end)(),
		zones = (function()
			local list = {}
			for _, id in Config.ZONE_ORDER do
				if h.zones[id] then
					table.insert(list, id)
				end
			end
			return list
		end)(),
		hatches = h.hatches,
		pity = h.pity,
	}
	for k, v in h.extra do
		if out[k] == nil then
			out[k] = v
		end
	end
	return out
end

local function wholeIn(x: any, lo: number, hi: number): boolean
	return type(x) == "number" and x == x and x >= lo and x <= hi and math.floor(x) == x
end

local function loadItem(id: any, s: any): Rules.Item?
	if not Rules.IsId(id) or type(s) ~= "table" or type(s.def) ~= "string" or Config.PETS[s.def] == nil then
		return nil
	end
	return {
		id = id,
		def = s.def,
		variant = if type(s.variant) == "string" and Config.VARIANTS[s.variant] then s.variant else "normal",
		level = if wholeIn(s.level, 1, Config.PET_MAX_LEVEL) then s.level else 1,
		xp = if wholeIn(s.xp, 0, Currency.MAX_BALANCE) then s.xp else 0,
		locked = s.locked == true,
		favorite = s.favorite == true,
		t = if wholeIn(s.t, 0, 1e11) then s.t else 0,
		how = if type(s.how) == "string" and #s.how <= 16 then s.how else "unknown",
	}
end

-- Returns a fresh Hunter built from data; anything invalid falls back to the default.
-- newId makes item ids for v1 companions, which had none.
function SaveData.Load(data: any, newId: () -> string): Rules.Hunter
	local h = Rules.NewHunter()
	if type(data) ~= "table" then
		return h
	end
	for k, v in data do
		if type(k) == "string" and not KNOWN[k] then
			h.extra[k] = v
		end
	end
	if wholeIn(data.shards, 0, Currency.MAX_BALANCE) then
		h.shards = data.shards
	end
	if type(data.levels) == "table" then
		-- v1/v2: Range and Strength levels become the matching tree nodes (with their prerequisites)
		for upgrade, list in Tree.LEGACY do
			local level = data.levels[upgrade]
			if wholeIn(level, 0, #list) then
				for i = 1, level do
					Rules.GrantNode(h, list[i])
				end
			end
		end
	end
	if type(data.nodes) == "table" then
		local stored = {}
		for _, id in data.nodes do
			if type(id) == "string" then
				stored[id] = true
			end
		end
		-- walk in tree order so a node is only kept when its prerequisites were kept
		for _, id in Tree.ORDER do
			if stored[id] and Rules.NodeState(h, id) == "available" then
				h.nodes[id] = true
			end
		end
	end
	if type(data.settings) == "table" then
		h.settings.autoPulse = data.settings.autoPulse == true
		h.settings.autoPickup = data.settings.autoPickup ~= false
	end
	if type(data.found) == "table" then
		for _, id in Config.NODE_ORDER do
			if wholeIn(data.found[id], 1, 1e9) then
				h.found[id] = data.found[id]
			end
		end
	end
	if wholeIn(data.essence, 0, Currency.MAX_BALANCE) then
		h.essence = data.essence
	end
	if type(data.mastery) == "table" then
		for _, zoneId in Config.ZONE_ORDER do
			if wholeIn(data.mastery[zoneId], 0, Currency.MAX_BALANCE) then
				h.mastery[zoneId] = data.mastery[zoneId]
			end
		end
	end
	for _, id in Config.RELIC_ORDER do
		if type(data.relics) == "table" and wholeIn(data.relics[id], 1, 1e9) then
			h.relics[id] = data.relics[id]
		end
		if type(data.relicsFound) == "table" and wholeIn(data.relicsFound[id], 1, 1e9) then
			h.relicsFound[id] = data.relicsFound[id]
		end
	end
	for _, field in { "relicLocks", "relicsEver" } do
		local list = data[field]
		if type(list) == "table" then
			for _, id in list do
				if type(id) == "string" and Config.RELICS[id] then
					(h :: any)[field][id] = true
				end
			end
		end
	end
	for id in h.relics do
		h.relicsEver[id] = true
	end
	-- Tutorial: players from before v1.3 (any progress at all) are treated as done and get no starter pet.
	if wholeIn(data.tutorial, 0, Config.TUTORIAL.steps) then
		h.tutorial = data.tutorial
	elseif data.shards ~= nil or data.found ~= nil or data.items ~= nil or data.owned ~= nil then
		h.tutorial = Config.TUTORIAL.steps
	end
	if type(data.modules) == "table" then
		for _, id in Config.MODULE_ORDER do
			if wholeIn(data.modules[id], 1, Config.MODULE_MAX_LEVEL) then
				h.modules[id] = data.modules[id]
			end
		end
	end
	if type(data.module) == "string" and h.modules[data.module] then
		h.module = data.module
	end
	if type(data.loadouts) == "table" then
		-- ids are kept even if the pet is gone; using the loadout skips missing pets
		for i = 1, math.min(#data.loadouts, Config.LOADOUTS) do
			local set = data.loadouts[i]
			local clean = {}
			if type(set) == "table" then
				for _, id in set do
					if Rules.IsId(id) and #clean < Config.PET_SLOTS.max then
						table.insert(clean, id)
					end
				end
			end
			h.loadouts[i] = clean
		end
	end
	if type(data.contracts) == "table" then
		for _, c in data.contracts do
			local ok = type(c) == "table"
				and Rules.IsId(c.id)
				and (c.kind == "collect" or c.kind == "shards" or c.kind == "rarity")
				and type(c.zone) == "string"
				and Config.ZONES[c.zone] ~= nil
				and wholeIn(c.target, 1, Currency.MAX_BALANCE)
				and wholeIn(c.progress, 0, c.target)
				and wholeIn(c.reward, 1, Currency.MAX_BALANCE)
				and (c.rarity == nil or (type(c.rarity) == "string" and Config.EGG_ODDS[c.rarity] ~= nil))
			if ok and #h.contracts < Config.CONTRACTS.active then
				table.insert(h.contracts, {
					id = c.id,
					kind = c.kind,
					zone = c.zone,
					target = c.target,
					rarity = c.rarity,
					progress = c.progress,
					reward = c.reward,
				})
			end
		end
	end
	if type(data.zones) == "table" then
		for _, id in data.zones do
			if type(id) == "string" and Config.ZONES[id] and Config.ZONES[id].unlock then
				h.zones[id] = true
			end
		end
	end
	if wholeIn(data.hatches, 0, 1e12) then
		h.hatches = data.hatches
	end
	if wholeIn(data.pity, 0, Config.LEGENDARY_PITY) then
		h.pity = data.pity
	end
	if wholeIn(data.slots, Config.PET_SLOTS.start, Config.PET_SLOTS.max) then
		h.slots = data.slots
	end

	local equipped: { any } = {}
	if data.v == 1 or data.v == nil then
		-- v1: owned = list of companion names, equipped = one name. Each becomes a pet item.
		if type(data.owned) == "table" then
			for _, def in data.owned do
				if type(def) == "string" and Config.PETS[def] and not Rules.OwnsDef(h, def) then
					local ok, item = Rules.GrantPet(h, def, newId(), 0, "migrated")
					if ok and data.equipped == def then
						table.insert(equipped, (item :: Rules.Item).id)
					end
				end
			end
		end
	else
		local n = 0 -- items plus orphans, bounded by MAX_ITEMS
		if type(data.items) == "table" then
			for id, s in data.items do
				local item = loadItem(id, s)
				if item and n < SaveData.MAX_ITEMS then
					h.items[id] = item
					n += 1
				elseif Rules.IsId(id) and type(s) == "table" and type(s.def) == "string" and n < SaveData.MAX_ITEMS then
					-- a pet type this version doesn't know (renamed or removed): keep it stored, untouched
					h.orphans[id] = s
					n += 1
				end
			end
		end
		if type(data.orphans) == "table" then
			for id, s in data.orphans do
				if Rules.IsId(id) and type(s) == "table" and n < SaveData.MAX_ITEMS then
					local item = loadItem(id, s)
					if item then
						h.items[id] = item -- its type is known again
					else
						h.orphans[id] = s
					end
					n += 1
				end
			end
		end
		if type(data.equipped) == "table" then
			equipped = data.equipped
		end
		if type(data.everOwned) == "table" then
			for _, def in data.everOwned do
				if type(def) == "string" and Config.PETS[def] then
					h.everOwned[def] = true
				end
			end
		end
	end
	for _, id in equipped do
		if #h.equipped < h.slots and type(id) == "string" and h.items[id] and not table.find(h.equipped, id) then
			table.insert(h.equipped, id)
		end
	end
	for _, item in h.items do
		h.everOwned[item.def] = true
	end
	if h.module and not Config.SCANNERS[Rules.ScannerTier(h)].modules[h.module] then
		h.module = nil -- an old save may have a module equipped that this scanner can't take
	end
	return h
end

-- Session lock: a server stamps {job, t} on the stored record while a player is in it, so a second
-- server can't load and later save over newer data. A crashed server's lock goes stale after LOCK_SECONDS;
-- autosaves refresh t well inside that window.
SaveData.LOCK_SECONDS = 150 -- 2.5 autosave intervals: short lock-out after a crash, still safe for live servers

local function heldByOther(stored: any, job: string, now: number): boolean
	local lock = if type(stored) == "table" then stored.lock else nil
	return type(lock) == "table"
		and lock.job ~= job
		and type(lock.t) == "number"
		and now - lock.t < SaveData.LOCK_SECONDS
end

-- UpdateAsync transform for joining. Returns the record with our lock on it, or nil if another live server holds it.
function SaveData.Claim(stored: any, job: string, now: number): { [string]: any }?
	if heldByOther(stored, job, now) then
		return nil
	end
	local data = if type(stored) == "table" then table.clone(stored) else {}
	data.lock = { job = job, t = now }
	return data
end

-- True if this server may write the record: the lock is ours, or no live server holds it.
function SaveData.Owns(stored: any, job: string, now: number): boolean
	return not heldByOther(stored, job, now)
end

return SaveData
