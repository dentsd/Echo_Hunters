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
		check(select(2, G.TryEquipModule(h, "DeepProbe")) == "scanner_incompatible", "Starter scanner: Wide Band only")
		R.GrantNode(h, "HardRelic") -- Crystal Scanner takes every module
		check(G.TryEquipModule(h, "DeepProbe"))
		local n: R.Node = { id = "n", relicId = "EmberShard", x = 1, z = 0 }
		check(R.TryPulse(h, 0, 0, 0, { n }) and h.revealed.n == Config.PULSE.revealSeconds + 3)
		check(G.TryEquipModule(h, "Resonator"))
		check(next(h.revealed) == nil, "switching module drops reveals")
		check(math.abs(R.Stats(h).cooldown - Config.PULSE.baseCooldown * 0.85) < 1e-9)
	end,
	["pet slots are bought in order up to 5 (6-10 only by game pass)"] = function()
		local h = R.NewHunter()
		h.shards = 10000000
		local spent = 0
		for _ = Config.PET_SLOTS.start + 1, Config.PET_SLOTS.freeMax do
			spent += G.NextSlotCost(h) :: number
			check(G.TryBuySlot(h))
		end
		check(h.slots == Config.PET_SLOTS.freeMax and h.shards == 10000000 - spent)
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
		R.GrantNode(h, "HardRelic") -- Crystal Scanner: Resonator is compatible
		h.modules.Resonator, h.module, h.slots = 2, "Resonator", 5
		check(R.GrantPet(h, "Pebblit", "a", 0, "test") and R.TryEquip(h, "a") and G.TrySaveLoadout(h, 1))
		local back = SaveData.Load(SaveData.Serialize(h), newId)
		check(back.modules.Resonator == 2 and back.module == "Resonator" and back.slots == 5)
		check(back.loadouts[1][1] == "a")
		local bad = SaveData.Load({ v = 2, modules = { Resonator = 9, Fake = 1 }, module = "WideBand", loadouts = { { "x", 5 }, "y" } }, newId)
		check(bad.modules.Resonator == nil and bad.module == nil and #bad.loadouts[1] == 1 and #bad.loadouts[2] == 0)
	end,
	["Equip Best fills slots by real stat gain and doesn't waste capped strength"] = function()
		local h = R.NewHunter()
		for _, d in { "Rockmole", "GeodeGolem", "Rockmole", "Pebblit", "Glowmoth", "Chimebat" } do
			check(R.GrantPet(h, d, d .. #h.equipped .. tostring(R.ItemCount(h)), 0, "t"))
		end
		h.slots = 3
		check(G.TryEquipModule(h, nil))
		local ok, n = G.EquipBest(h)
		check(ok and n == 3)
		h.slots = 5
		check(select(2, G.EquipBest(h)) == 5, "free slots are filled too (equipped pets earn XP)")
		h.slots = 3
		G.EquipBest(h)
		local strengthPets = 0
		for _, id in h.equipped do
			strengthPets += if Config.PETS[h.items[id].def].strengthAdd > 0 then 1 else 0
		end
		check(strengthPets == 2, "two strength pets reach the +2 cap; a third would add nothing")
		local before = G.Overall(R.Stats(h))
		for _, id in h.equipped do
			for other in h.items do
				if not table.find(h.equipped, other) then
					local i = table.find(h.equipped, id) :: number
					h.equipped[i] = other
					check(G.Overall(R.Stats(h)) <= before + 1e-9, "no single swap beats it")
					h.equipped[i] = id
				end
			end
		end
	end,
	["a saved module the scanner can't take is cleared on load"] = function()
		local back = SaveData.Load({ v = 3, modules = { Resonator = 2 }, module = "Resonator" }, newId)
		check(back.modules.Resonator == 2 and back.module == nil)
	end,
	["unknown save fields are kept and written back (older servers never wipe newer data)"] = function()
		local back = SaveData.Load({ v = 9, shards = 5, futureThing = { a = 1 }, pets2 = 3 }, newId)
		local out = SaveData.Serialize(back)
		check(out.futureThing.a == 1 and out.pets2 == 3 and out.shards == 5 and out.v == SaveData.VERSION)
		check(SaveData.Serialize(SaveData.Load({ v = 2, levels = { Range = 1 } }, newId)).levels == nil, "legacy fields are not carried")
	end,
}
