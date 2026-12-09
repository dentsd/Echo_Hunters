--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")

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

return {
	["config is valid and every relic can be collected by some build"] = function()
		check(Config.Validate())
		local h = R.NewHunter()
		h.levels.Strength = Config.UPGRADES.Strength.maxLevel
		h.owned.Rockmole, h.equipped = true, "Rockmole"
		for id, relic in Config.RELICS do
			check(relic.id == id)
			check(relic.hardness <= R.Stats(h).strength, id .. " unreachable")
		end
	end,
	["the legendary relic needs maxed Strength AND Rockmole equipped"] = function()
		local h = R.NewHunter()
		h.levels.Strength = Config.UPGRADES.Strength.maxLevel
		check(R.Stats(h).strength < Config.RELICS.EchoHeart.hardness)
		h.owned.Chimebat, h.equipped = true, "Chimebat"
		check(R.Stats(h).strength < Config.RELICS.EchoHeart.hardness, "Chimebat does not add strength")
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
		check(ok and gained == Config.RELICS.TideGlass.value and h.shards == gained)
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
	["Range and Strength upgrades cost escalating shards and change pulse stats"] = function()
		local h = R.NewHunter()
		local base = R.Stats(h)
		check(R.NextCost(h, "Range") == Config.UPGRADES.Range.baseCost)
		check(select(2, R.TryUpgrade(h, "Range")) == "insufficient")
		h.shards = 1000
		check(R.TryUpgrade(h, "Range"))
		check(R.Stats(h).radius == base.radius + Config.UPGRADES.Range.perLevel)
		check(R.NextCost(h, "Range") :: number > Config.UPGRADES.Range.baseCost)
		check(R.TryUpgrade(h, "Strength") and R.TryUpgrade(h, "Strength"))
		check(R.Stats(h).strength == base.strength + 2)
		check(R.NextCost(h, "Strength") == nil)
		check(select(2, R.TryUpgrade(h, "Strength")) == "max_level")
		for _, bad in { "Speed", "__index", 5, nil } :: { any } do
			check(select(2, R.TryUpgrade(h, bad)) == "unknown_upgrade")
			check(R.NextCost(h, bad) == nil)
		end
	end,
	["swapping companion drops reveals, so range and strength can't be combined"] = function()
		local h = R.NewHunter()
		h.owned.Glowmoth, h.owned.Rockmole = true, true
		check(R.TryEquip(h, "Glowmoth"))
		local n = node("x", "MoonPearl", 1, 0) -- hardness 2: needs Rockmole
		check(R.TryPulse(h, 0, 0, 0, { n }))
		check(R.TryEquip(h, "Rockmole"))
		check(select(2, R.TryCollect(h, 0, n, 0, 0)) == "not_revealed")
		check(R.TryPulse(h, 2, 0, 0, { n }))
		check(R.TryCollect(h, 2, n, 0, 0), "re-pulse with the new companion works")
	end,
	["companions unlock by discovery, cost shards, and change scanning"] = function()
		local h = R.NewHunter()
		h.shards = 1000
		check(select(2, R.TryBuyCompanion(h, "Glowmoth")) == "locked")
		check(select(2, R.TryEquip(h, "Glowmoth")) == "not_owned")
		earn(h, 0, "TideGlass", "t1")
		local before = h.shards
		check(R.TryBuyCompanion(h, "Glowmoth"))
		check(h.shards == before - Config.COMPANIONS.Glowmoth.cost)
		check(select(2, R.TryBuyCompanion(h, "Glowmoth")) == "already_owned")
		local base = R.Stats(h)
		check(R.TryEquip(h, "Glowmoth"))
		check(R.Stats(h).radius == base.radius * 1.3)
		h.owned.Chimebat = true
		check(R.TryEquip(h, "Chimebat"))
		check(R.Stats(h).cooldown < base.cooldown and R.Stats(h).radius == base.radius, "one slot: swap replaces")
		check(R.TryEquip(h, nil) and h.equipped == nil)
		for _, bad in { "Dragon", "__index", 1 } :: { any } do
			check(select(2, R.TryBuyCompanion(h, bad)) == "unknown_companion")
			check(select(2, R.TryEquip(h, bad)) == "unknown_companion")
		end
	end,
	["PickRelic follows weights and never errors on bad rolls"] = function()
		check(R.PickRelic(0) == "EmberShard")
		check(R.PickRelic(0.9999) == "EchoHeart")
		for _, bad in { -1, 1, 2, 0 / 0 } do
			check(R.PickRelic(bad) == "EmberShard")
		end
		local counts = {}
		for i = 0, 9999 do
			local id = R.PickRelic(i / 10000)
			counts[id] = (counts[id] or 0) + 1
		end
		check(counts.EmberShard == 5000 and counts.EchoHeart == 200, tostring(counts.EchoHeart))
	end,
	["a fresh hunter can afford the first Range upgrade after three Ember Shards"] = function()
		local h = R.NewHunter()
		for i = 1, 3 do
			earn(h, i * 10, "EmberShard", "e" .. i)
		end
		check(R.TryUpgrade(h, "Range"), "first upgrade within the first minute")
	end,
}
