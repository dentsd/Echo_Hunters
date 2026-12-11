--!strict
local check = require("../check")
local Guard = require("../../src/shared/Guard")
local SaveData = require("../../src/shared/SaveData")
local R = require("../../src/shared/EchoRules")
local Config = require("../../src/shared/EchoConfig")

local idCount = 0
local function newId(): string
	idCount += 1
	return "gen" .. idCount
end

return {
	["MoveOk allows walking, blocks teleports, ignores height"] = function()
		check(Guard.MoveOk(0, 0, 0, 16, 0, 1, 16, 4), "walk 16 studs in 1 s")
		check(Guard.MoveOk(0, 0, 0, 19, 0, 1, 16, 4), "within slack")
		check(not Guard.MoveOk(0, 0, 0, 60, 0, 1, 16, 4), "teleport 60 studs")
		check(not Guard.MoveOk(0, 0, 5, 30, 0, 4, 16, 4), "time going backwards counts as zero time")
	end,
	["Take allows a burst then refills over time"] = function()
		local b = Guard.NewBucket(0, 3)
		check(Guard.Take(b, 0, 2, 3) and Guard.Take(b, 0, 2, 3) and Guard.Take(b, 0, 2, 3))
		check(not Guard.Take(b, 0, 2, 3), "burst used up")
		check(Guard.Take(b, 0.5, 2, 3), "one token back after 0.5 s at 2/s")
		check(not Guard.Take(b, 0.5, 2, 3))
	end,
	["save round-trips a hunter with pets"] = function()
		local h = R.NewHunter()
		h.shards, h.found.TideGlass = 77, 4
		R.GrantNode(h, "Reveal3")
		h.settings.autoPulse = true
		h.zones.Forest, h.essence, h.pity, h.hatches = true, 12, 9, 30
		check(R.GrantPet(h, "Glowmoth", "a", 5, "shop"))
		check(R.GrantPet(h, "Rockmole", "b", 6, "shop"))
		check(R.TryEquip(h, "b") and R.TrySetFlag(h, "a", "locked", true))
		local back = SaveData.Load(SaveData.Serialize(h), newId)
		check(back.shards == 77 and back.nodes.Reveal3 and back.nodes.Calibration and not back.nodes.Strength1 and back.settings.autoPulse and back.found.TideGlass == 4)
		check(back.items.a.def == "Glowmoth" and back.items.a.locked and back.items.b.t == 6)
		check(#back.equipped == 1 and back.equipped[1] == "b" and back.everOwned.Rockmole)
		check(back.zones.Forest and back.essence == 12 and back.pity == 9 and back.hatches == 30)
		check(SaveData.Load({ v = 2, zones = { "Cavern", "Fake", 3 } }, newId).zones.Cavern == nil, "only lockable zones")
	end,
	["v1 saves migrate companions into pet items"] = function()
		local back = SaveData.Load({ v = 1, shards = 9, owned = { "Glowmoth", "Rockmole", "Fake" }, equipped = "Rockmole" }, newId)
		local defs = {}
		for _, it in back.items do
			defs[it.def] = it
		end
		check(defs.Glowmoth and defs.Rockmole and R.ItemCount(back) == 2 and back.shards == 9)
		check(#back.equipped == 1 and back.items[back.equipped[1]].def == "Rockmole")
		check(defs.Rockmole.how == "migrated")
	end,
	["load drops bad or forged data"] = function()
		local bad = SaveData.Load({
			v = 2,
			shards = -5,
			levels = { Range = 99, Strength = 1.5, Fake = 2 },
			found = { EchoHeart = 0 / 0, MoonPearl = 2 },
			items = {
				ok = { def = "Chimebat", level = 999, variant = "shiny", locked = "yes" },
				fake = { def = "NotAPet" },
				[7] = { def = "Glowmoth" },
				[string.rep("x", 100)] = { def = "Glowmoth" },
			},
			equipped = { "ok", "ok", "fake", "missing" },
			slots = 99,
		}, newId)
		check(bad.shards == 0 and next(bad.nodes) == nil)
		check(bad.found.EchoHeart == nil and bad.found.MoonPearl == 2)
		check(R.ItemCount(bad) == 1 and bad.items.ok.level == 1 and bad.items.ok.variant == "normal")
		check(bad.items.ok.locked == false)
		check(#bad.equipped == 1 and bad.slots == Config.PET_SLOTS.start)
		check(SaveData.Load(nil, newId).shards == 0 and SaveData.Load("junk", newId).shards == 0)
	end,
	["session lock blocks a second live server, not a stale one"] = function()
		local fresh = SaveData.Claim(nil, "A", 1000)
		check(fresh ~= nil and fresh.lock.job == "A", "empty record is claimable")
		check(SaveData.Claim(fresh, "B", 1010) == nil, "B can't take A's live lock")
		check(not SaveData.Owns(fresh, "B", 1010) and SaveData.Owns(fresh, "A", 1010))
		check(SaveData.Claim(fresh, "A", 1010) ~= nil, "same server may re-claim")
		local stale = SaveData.Claim(fresh, "B", 1000 + SaveData.LOCK_SECONDS)
		check(stale ~= nil and stale.lock.job == "B", "stale lock from a crashed server is taken over")
		local saved = SaveData.Claim({ shards = 9, lock = { job = "A", t = 0 } }, "B", 1000)
		check(saved ~= nil and saved.shards == 9, "claim keeps the stored data")
		check(SaveData.Load(saved, newId).shards == 9, "load ignores the lock field")
	end,
	["pets of unknown types are kept in the save, not deleted"] = function()
		local data = { v = 2, items = { a = { def = "Pebblit" }, z = { def = "RetiredPet", level = 9 } } }
		local h = SaveData.Load(data, newId)
		check(h.items.a ~= nil and h.items.z == nil and h.orphans.z.level == 9)
		local again = SaveData.Load(SaveData.Serialize(h), newId)
		check(again.orphans.z.def == "RetiredPet" and again.orphans.z.level == 9, "survives a save round trip")
	end,
	["v2 Range/Strength levels migrate into tree nodes; orphan nodes are dropped"] = function()
		local h = SaveData.Load({ v = 2, levels = { Range = 4, Strength = 2 } }, newId)
		check(h.nodes.Reveal4 and h.nodes.EchoClarity and h.nodes.Reveal3 and h.nodes.Strength2 and h.nodes.Calibration)
		check(not h.nodes.Reveal5 and R.TreeStrength(h) == 3)
		local forged = SaveData.Load({ v = 3, nodes = { "HardRelic", "Calibration", "Fake" } }, newId)
		check(forged.nodes.Calibration and not forged.nodes.HardRelic, "a node without its prerequisites is not kept")
	end,
	["slack can't add up: 11-stud hops every 0.25 s pass one by one but fail against a 1 s anchor"] = function()
		local MAX, SLACK = 20, 6
		check(Guard.MoveOk(0, 0, 0, 11, 0, 0.25, MAX, SLACK), "one hop looks fine on its own")
		check(not Guard.MoveOk(0, 0, 0, 44, 0, 1, MAX, SLACK), "four hops in 1 s are 44 studs/s")
		check(Guard.MoveOk(0, 0, 0, 16, 0, 1, MAX, SLACK), "walking 16 studs/s passes the 1 s check")
	end,
}
