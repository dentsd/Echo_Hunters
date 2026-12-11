--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")
local Tree = require("../../src/shared/TreeConfig")

local function node(id: string, relicId: string, x: number, z: number): R.Node
	return { id = id, relicId = relicId, x = x, z = z }
end

-- Pulses at the origin and collects n, so tests can earn shards the real way.
local function earn(h: R.Hunter, now: number, relicId: string, id: string): number
	local n = node(id, relicId, 1, 0)
	check(R.TryPulse(h, now, 0, 0, { n }))
	local ok, gained = R.TryCollect(h, now, n, 0, 0)
	check(ok, tostring(gained))
	return gained :: number
end

-- Grants a pet with a test id and equips it. Returns the item id.
local nextTestId = 0
local function give(h: R.Hunter, def: string, equip: boolean?): string
	nextTestId += 1
	local id = "t" .. nextTestId
	check(R.GrantPet(h, def, id, 0, "test"))
	if equip then
		check(R.TryEquip(h, id))
	end
	return id
end

return {
	["config is valid and every relic can be collected by some build"] = function()
		check(Config.Validate())
		local h = R.NewHunter()
		R.GrantNode(h, "Strength2") -- the prototype's max: strength 3
		give(h, "Rockmole", true)
		give(h, "GeodeGolem", true) -- the Forest's hardest relic needs two strength pets
		for id, relic in Config.NODES do
			check(relic.id == id)
			check(relic.hardness <= R.Stats(h).strength, id .. " unreachable")
		end
	end,
	["the legendary relic needs maxed Strength AND Rockmole equipped"] = function()
		local h = R.NewHunter()
		R.GrantNode(h, "Strength2") -- the prototype's max: strength 3
		check(R.Stats(h).strength < Config.NODES.EchoHeart.hardness)
		give(h, "Chimebat", true)
		check(R.Stats(h).strength < Config.NODES.EchoHeart.hardness, "Chimebat does not add strength")
	end,
	["pulse reveals only nodes inside the radius and respects the cooldown"] = function()
		local h = R.NewHunter()
		local r = Config.PULSE.baseRadius
		local nodes = { node("a", "EmberShard", r - 0.1, 0), node("b", "EmberShard", 0, r + 0.1) }
		local ok, hits = R.TryPulse(h, 10, 0, 0, nodes)
		check(ok and #(hits :: { string }) == 1 and (hits :: { string })[1] == "a")
		local again, reason = R.TryPulse(h, 10 + Config.PULSE.baseCooldown / 2, 0, 0, nodes)
		check(not again and reason == "cooldown")
		check(R.TryPulse(h, 10 + Config.PULSE.baseCooldown + 0.01, 0, 0, nodes))
	end,
	["collect pays once, then the node is gone from the ledger"] = function()
		local h = R.NewHunter()
		local n = node("n1", "TideGlass", 5, 0)
		check(R.TryPulse(h, 0, 0, 0, { n }))
		local ok, gained = R.TryCollect(h, 1, n, 0, 0)
		check(ok and gained == Config.NODES.TideGlass.value and h.shards == gained)
		check(h.found.TideGlass == 1)
		-- A second pulse re-reveals the same id; the grant ledger still refuses to pay again.
		check(R.TryPulse(h, 5, 0, 0, { n }))
		local twice, reason = R.TryCollect(h, 5, n, 0, 0)
		check(not twice and reason == "duplicate_grant" and h.shards == gained, tostring(reason))
	end,
	["collect refuses unrevealed, expired, far, too hard and unknown relics"] = function()
		local h = R.NewHunter()
		local near = node("near", "EmberShard", 2, 0)
		check(select(2, R.TryCollect(h, 0, near, 0, 0)) == "not_revealed")
		check(R.TryPulse(h, 0, 0, 0, { near }))
		check(select(2, R.TryCollect(h, Config.PULSE.revealSeconds, near, 0, 0)) == "not_revealed", "expired")
		local far = node("far", "EmberShard", 13, 0)
		local hard = node("hard", "MoonPearl", 2, 0)
		local fake = node("fake", "__index", 2, 0)
		check(R.TryPulse(h, 20, 0, 0, { far, hard, fake }))
		check(select(2, R.TryCollect(h, 20, far, 0, 0)) == "too_far")
		check(select(2, R.TryCollect(h, 20, hard, 0, 0)) == "too_hard")
		check(select(2, R.TryCollect(h, 20, fake, 0, 0)) == "unknown_relic")
		check(h.shards == 0)
	end,
	["expired reveals are pruned on the next pulse"] = function()
		local h = R.NewHunter()
		check(R.TryPulse(h, 0, 0, 0, { node("old", "EmberShard", 1, 0) }))
		check(R.TryPulse(h, 100, 0, 0, {}))
		check(next(h.revealed) == nil)
	end,
	["tree nodes need prerequisites and shards, and change pulse stats"] = function()
		check(R.ValidateTree())
		local h = R.NewHunter()
		local base = R.Stats(h)
		check(R.NodeState(h, "Core") == "owned" and R.NodeState(h, "Calibration") == "available")
		check(R.NodeState(h, "Reveal1") == "locked" and select(2, R.TryBuyNode(h, "Reveal1")) == "locked")
		check(select(2, R.TryBuyNode(h, "Calibration")) == "insufficient")
		h.shards = 100000
		check(R.TryBuyNode(h, "Calibration") and h.shards == 100000 - Tree.NODES.Calibration.cost)
		check(select(2, R.TryBuyNode(h, "Calibration")) == "owned")
		check(R.TryBuyNode(h, "Reveal1") and R.Stats(h).radius == base.radius + 1 + 5)
		check(R.Stats(h).pickup == base.pickup, "reveal upgrades leave pickup alone")
		check(R.TryBuyNode(h, "Pickup1") and R.Stats(h).pickup == base.pickup + 3)
		check(R.Stats(h).radius == base.radius + 6, "pickup upgrades leave reveal alone")
		check(R.TryBuyNode(h, "Strength1") and R.TryBuyNode(h, "Strength2"))
		check(R.Stats(h).strength == base.strength + 2 and R.TreeStrength(h) == 3)
		check(not R.Stats(h).autoPickup and R.TryBuyNode(h, "AutoPickup") and R.Stats(h).autoPickup)
		for _, bad in { "Speed", "__index", 5, nil } :: { any } do
			check(select(2, R.TryBuyNode(h, bad)) == "unknown_node")
		end
	end,
	["upgrades alone reach every zone's hardest relic; cooldown has a floor"] = function()
		local h = R.NewHunter()
		R.GrantNode(h, "HardRelic")
		local hardest = 0
		for _, relic in Config.NODES do
			hardest = math.max(hardest, relic.hardness)
		end
		check(R.Stats(h).strength >= hardest, "no pet needed for any relic")
		check(h.nodes.Strength1 and h.nodes.Calibration, "GrantNode adds prerequisites")
		R.GrantNode(h, "PulseEfficiency")
		h.modules.Resonator, h.module = 5, "Resonator"
		for _ = 1, 3 do
			check(R.GrantPet(h, "Chimebat", "cb" .. _, 0, "t") and R.TryEquip(h, "cb" .. _))
		end
		check(R.Stats(h).cooldown >= Tree.MIN_COOLDOWN)
	end,
	["pickup radius decides collection, not reveal radius"] = function()
		local h = R.NewHunter()
		R.GrantNode(h, "Reveal5")
		local s = R.Stats(h)
		local inside = node("in", "EmberShard", s.pickup - 0.1, 0)
		local outside = node("out", "EmberShard", s.pickup + 1, 0)
		check(outside.x < s.radius, "revealed but out of pickup range")
		check(R.TryPulse(h, 0, 0, 0, { inside, outside }))
		check(R.TryCollect(h, 0, inside, 0, 0))
		check(select(2, R.TryCollect(h, 0, outside, 0, 0)) == "too_far")
	end,
	["changing equipped pets drops reveals, so range and strength can't be combined"] = function()
		local h = R.NewHunter()
		local moth = give(h, "Glowmoth", true)
		local mole = give(h, "Rockmole")
		local n = node("x", "MoonPearl", 1, 0) -- hardness 2: needs Rockmole
		check(R.TryPulse(h, 0, 0, 0, { n }))
		check(R.TryEquip(h, mole))
		check(select(2, R.TryCollect(h, 0, n, 0, 0)) == "not_revealed")
		check(R.TryPulse(h, 2, 0, 0, { n }))
		check(R.TryUnequip(h, moth))
		check(select(2, R.TryCollect(h, 2, n, 0, 0)) == "not_revealed", "unequip also drops reveals")
		check(R.TryPulse(h, 4, 0, 0, { n }))
		check(R.TryCollect(h, 4, n, 0, 0), "re-pulse with the new set works")
	end,
	["pet bonuses stack across slots and unknown ids are refused"] = function()
		local h = R.NewHunter()
		local base = R.Stats(h)
		local moth = give(h, "Glowmoth", true)
		local _ = moth
		check(R.Stats(h).radius == base.radius * 1.3)
		give(h, "Chimebat", true)
		check(R.Stats(h).cooldown < base.cooldown and R.Stats(h).radius == base.radius * 1.3, "bonuses stack")
		for _, bad in { "Dragon", "__index", 1 } :: { any } do
			check(select(2, R.TryEquip(h, bad)) == "not_owned")
		end
	end,
	["collection pets raise pickup radius (capped) and detection pets give a capped chance"] = function()
		local h = R.NewHunter()
		local base = R.Stats(h).pickup
		give(h, "Mossling", true)
		check(math.abs(R.Stats(h).pickup - base * 1.12) < 1e-9)
		h.slots = 10
		for _ = 1, 6 do
			give(h, "ElderTreant", true)
		end
		check(math.abs(R.Stats(h).pickup - base * Config.PET_CAPS.pickupMult) < 1e-9)
		check(R.DetectChance(h) == 0)
		give(h, "PhoenixDrake", true)
		check(R.DetectChance(h) > 0 and R.DetectChance(h) <= Config.PET_CAPS.detect)
	end,
	["the scanner tier follows the Power branch"] = function()
		local h = R.NewHunter()
		check(R.ScannerTier(h) == "Starter")
		R.GrantNode(h, "Resonance")
		check(R.ScannerTier(h) == "Resonance")
		R.GrantNode(h, "HardRelic")
		check(R.ScannerTier(h) == "Crystal")
	end,
	["movement speed nodes raise walk speed, capped"] = function()
		local h = R.NewHunter()
		check(R.Stats(h).walkSpeed == Tree.BASE_WALK)
		R.GrantNode(h, "Speed2")
		check(R.Stats(h).walkSpeed == Tree.BASE_WALK + 4)
		R.GrantNode(h, "Speed5")
		check(R.Stats(h).walkSpeed == Tree.MAX_WALK)
	end,
	["pet bonuses are capped and slots are limited"] = function()
		local h = R.NewHunter()
		h.slots = 10
		for _ = 1, 5 do
			give(h, "Rockmole", true)
			give(h, "Glowmoth", true)
		end
		local s = R.Stats(h)
		local caps = Config.PET_CAPS
		check(s.strength == Config.PULSE.baseStrength + caps.strengthAdd, "strength cap")
		check(s.radius == Config.PULSE.baseRadius * caps.rangeMult, "range cap")
		local h3 = R.NewHunter()
		for _ = 1, 3 do
			give(h3, "Chimebat", true)
		end
		check(R.Stats(h3).cooldown == Config.PULSE.baseCooldown * caps.cooldownMult, "cooldown floor")
		local extra = give(h3, "Chimebat")
		check(select(2, R.TryEquip(h3, extra)) == "slots_full")
	end,
	["full inventory refuses new pets without spending"] = function()
		local h = R.NewHunter()
		for i = 1, Config.PET_CAPACITY do
			check(R.GrantPet(h, "Glowmoth", "f" .. i, 0, "test"))
		end
		check(select(2, R.GrantPet(h, "Glowmoth", "over", 0, "test")) == "inventory_full")
		check(select(2, R.GrantPet(h, "Glowmoth", "f1", 0, "test")) == "bad_id", "ids are never reused")
	end,
	["lock and favorite flags toggle only on owned items"] = function()
		local h = R.NewHunter()
		local id = give(h, "Rockmole")
		check(R.TrySetFlag(h, id, "locked", true) and h.items[id].locked)
		check(R.TrySetFlag(h, id, "favorite", true) and h.items[id].favorite)
		check(R.TrySetFlag(h, id, "locked", false) and not h.items[id].locked)
		check(select(2, R.TrySetFlag(h, id, "shards", true)) == "bad_flag")
		check(select(2, R.TrySetFlag(h, id, "locked", "yes")) == "bad_flag")
		check(select(2, R.TrySetFlag(h, "nope", "locked", true)) == "not_owned")
	end,
	["PickRelic follows weights within a zone and never errors on bad rolls"] = function()
		check(R.PickRelic(0, "Cavern") == "EmberShard")
		check(R.PickRelic(0.9999, "Cavern") == "EchoHeart")
		check(R.PickRelic(0, "Forest") == "MossSprout" and R.PickRelic(0.9999, "Forest") == "ElderSeed")
		for _, bad in { -1, 1, 2, 0 / 0 } do
			check(R.PickRelic(bad, "Cavern") == "EmberShard")
		end
		local counts = {}
		for i = 0, 9999 do
			local id = R.PickRelic(i / 10000, "Cavern")
			counts[id] = (counts[id] or 0) + 1
		end
		check(counts.EmberShard == 5000 and counts.EchoHeart == 200, tostring(counts.EchoHeart))
		check(counts.MossSprout == nil, "no forest relics in the cavern")
	end,
	["zones unlock with shards plus a discovery, and lock their relics until then"] = function()
		local h = R.NewHunter()
		h.shards = 5000
		R.GrantNode(h, "Strength2")
		check(R.ZoneOpen(h, "Cavern") and not R.ZoneOpen(h, "Forest") and not R.ZoneOpen(h, "Nope"))
		local moss = node("m", "MossSprout", 1, 0)
		check(R.TryPulse(h, 0, 0, 0, { moss }))
		check(select(2, R.TryCollect(h, 0, moss, 0, 0)) == "zone_locked")
		check(select(2, R.TryUnlockZone(h, "Forest")) == "locked")
		h.found.StormCore = 1
		check(select(2, R.TryUnlockZone(h, "Cavern")) == "already_open")
		check(select(2, R.TryUnlockZone(h, 5)) == "unknown_zone")
		check(R.TryUnlockZone(h, "Forest") and h.shards == 5000 - (Config.ZONES.Forest.unlock :: any).cost)
		check(select(2, R.TryUnlockZone(h, "Forest")) == "already_open")
		check(R.TryCollect(h, 0, moss, 0, 0))
	end,
	["volcanic reveals fade after 5 s instead of 8"] = function()
		local h = R.NewHunter()
		h.zones.Volcanic = true
		R.GrantNode(h, "Strength2")
		h.items.x = { id = "x", def = "Rockmole", variant = "normal", level = 1, xp = 0, locked = false, favorite = false, t = 0, how = "t" }
		table.insert(h.equipped, "x")
		local ash = node("a", "CinderFlake", 1, 0)
		check(R.TryPulse(h, 0, 0, 0, { ash }))
		check(h.revealed.a == Config.ZONES.Volcanic.revealSeconds)
		check(select(2, R.TryCollect(h, 5, ash, 0, 0)) == "not_revealed")
		check(R.TryPulse(h, 10, 0, 0, { ash }) and R.TryCollect(h, 14, ash, 0, 0))
	end,
	["an amplifier widens the pulse, capped at x2"] = function()
		local h = R.NewHunter()
		local r = Config.PULSE.baseRadius
		local far = node("f", "EmberShard", r * 1.4, 0)
		local ok, hits = R.TryPulse(h, 0, 0, 0, { far })
		check(ok and #(hits :: { string }) == 0)
		ok, hits = R.TryPulse(h, 10, 0, 0, { far }, 1.5)
		check(ok and #(hits :: { string }) == 1)
		local farther = node("g", "EmberShard", r * 2.1, 0)
		ok, hits = R.TryPulse(h, 20, 0, 0, { farther }, 99)
		check(ok and #(hits :: { string }) == 0, "cap")
		local near = node("v", "EmberShard", r * 0.7, 0)
		ok, hits = R.TryPulse(h, 30, 0, 0, { near }, 0.6)
		check(ok and #(hits :: { string }) == 0, "a heat vent shrinks the pulse")
		ok, hits = R.TryPulse(h, 40, 0, 0, { near }, 0 / 0)
		check(ok and #(hits :: { string }) == 1, "NaN multiplier ignored")
	end,
	["six Ember Shards buy Calibration and Auto Pickup: automation comes first, cheaply"] = function()
		local h = R.NewHunter()
		for i = 1, 6 do
			earn(h, i * 10, "EmberShard", "e" .. i)
		end
		check(R.TryBuyNode(h, "Calibration") and R.TryBuyNode(h, "AutoPickup"), "within the first minute")
	end,
}
