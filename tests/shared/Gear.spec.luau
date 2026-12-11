--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")
local G = require("../../src/shared/GearRules")
local SaveData = require("../../src/shared/SaveData")

local function newId(): string
	return "id"
end

return {
	["modules craft, level to 5, and change the scanner only while active"] = function()
		local h = R.NewHunter()
		check(select(2, G.TryUpgradeModule(h, "WideBand")) == "insufficient")
		h.essence, h.shards = 10000, 1000000
		check(select(2, G.TryEquipModule(h, "WideBand")) == "not_owned")
		check(G.TryUpgradeModule(h, "WideBand") and h.modules.WideBand == 1)
		check(h.essence == 10000 - 15 and h.shards == 1000000 - 400)
		local base = R.Stats(h).radius
		check(G.TryEquipModule(h, "WideBand"))
		check(math.abs(R.Stats(h).radius - base * 1.04) < 1e-9)
		for _ = 2, Config.MODULE_MAX_LEVEL do
			check(G.TryUpgradeModule(h, "WideBand"))
		end
		check(select(2, G.TryUpgradeModule(h, "WideBand")) == "max_level")
		check(math.abs(R.Stats(h).radius - base * 1.2) < 1e-9)
		check(G.TryEquipModule(h, nil) and R.Stats(h).radius == base)
		check(select(2, G.TryUpgradeModule(h, "Laser")) == "unknown_module")
	end,
	["Deep Probe lengthens reveals and Resonator shortens the cooldown"] = function()
		local h = R.NewHunter()
		h.modules.DeepProbe, h.modules.Resonator = 3, 5
		check(G.TryEquipModule(h, "DeepProbe"))
		local n: R.Node = { id = "n", relicId = "EmberShard", x = 1, z = 0 }
		check(R.TryPulse(h, 0, 0, 0, { n }) and h.revealed.n == Config.PULSE.revealSeconds + 3)
		check(G.TryEquipModule(h, "Resonator"))
		check(next(h.revealed) == nil, "switching module drops reveals")
		check(math.abs(R.Stats(h).cooldown - Config.PULSE.baseCooldown * 0.85) < 1e-9)
	end,
	["pet slots are bought in order up to 10"] = function()
		local h = R.NewHunter()
		h.shards = 10000000
		local spent = 0
		for _ = Config.PET_SLOTS.start + 1, Config.PET_SLOTS.max do
			spent += G.NextSlotCost(h) :: number
			check(G.TryBuySlot(h))
		end
		check(h.slots == Config.PET_SLOTS.max and h.shards == 10000000 - spent)
		check(select(2, G.TryBuySlot(h)) == "max_level")
	end,
	["loadouts keep exact pets and skip ones that are gone"] = function()
		local h = R.NewHunter()
		for _, id in { "a", "b", "c", "d" } do
			check(R.GrantPet(h, "Pebblit", id, 0, "test"))
		end
		check(R.TryEquip(h, "a") and R.TryEquip(h, "b"))
		check(G.TrySaveLoadout(h, 2) and #h.loadouts == 2 and #h.loadouts[1] == 0)
		check(R.TryUnequip(h, "a") and R.TryUnequip(h, "b") and R.TryEquip(h, "c"))
		h.items.b = nil -- recycled since
		local ok, missing = G.TryUseLoadout(h, 2)
		check(ok and missing == 1 and #h.equipped == 1 and h.equipped[1] == "a", "no look-alike substitute")
		check(select(2, G.TryUseLoadout(h, 1)) == "empty_loadout")
		check(select(2, G.TrySaveLoadout(h, 9)) == "bad_loadout" and select(2, G.TryUseLoadout(h, 1.5)) == "empty_loadout")
	end,
	["modules, slots and loadouts survive a save"] = function()
		local h = R.NewHunter()
		h.modules.Resonator, h.module, h.slots = 2, "Resonator", 5
		check(R.GrantPet(h, "Pebblit", "a", 0, "test") and R.TryEquip(h, "a") and G.TrySaveLoadout(h, 1))
		local back = SaveData.Load(SaveData.Serialize(h), newId)
		check(back.modules.Resonator == 2 and back.module == "Resonator" and back.slots == 5)
		check(back.loadouts[1][1] == "a")
		local bad = SaveData.Load({ v = 2, modules = { Resonator = 9, Fake = 1 }, module = "WideBand", loadouts = { { "x", 5 }, "y" } }, newId)
		check(bad.modules.Resonator == nil and bad.module == nil and #bad.loadouts[1] == 1 and #bad.loadouts[2] == 0)
	end,
}
