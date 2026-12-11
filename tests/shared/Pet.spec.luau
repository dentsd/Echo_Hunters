--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")
local Pet = require("../../src/shared/PetRules")

local n = 0
local function give(h: R.Hunter, def: string): string
	n += 1
	local id = "p" .. n
	check(R.GrantPet(h, def, id, 0, "test"))
	return id
end

return {
	["equipped pets level up from XP; unequipped pets don't"] = function()
		local h = R.NewHunter()
		local a, b = give(h, "Pebblit"), give(h, "Pebblit")
		check(R.TryEquip(h, a))
		local need = Pet.XpToNext(1)
		check(not Pet.AddXp(h, need - 1) and h.items[a].level == 1)
		check(Pet.AddXp(h, 1) and h.items[a].level == 2 and h.items[a].xp == 0)
		check(h.items[b].level == 1 and h.items[b].xp == 0)
		check(not Pet.AddXp(h, -5) and not Pet.AddXp(h, 0 / 0), "bad xp ignored")
	end,
	["levels stop at 50 and evolution boosts the bonus at 20 and 50"] = function()
		local h = R.NewHunter()
		local id = give(h, "Glowmoth")
		check(R.TryEquip(h, id))
		local base = R.Stats(h).radius -- level 1: x1.3
		check(math.abs(base - Config.PULSE.baseRadius * 1.3) < 1e-9)
		Pet.AddXp(h, 1e9)
		check(h.items[id].level == Config.PET_MAX_LEVEL and h.items[id].xp == 0)
		check(R.PetFactor(h.items[id]) == 1.5)
		check(math.abs(R.Stats(h).radius - Config.PULSE.baseRadius * 1.45) < 1e-9, "1 + 0.3 * 1.5")
		h.items[id].level = 20
		check(R.PetFactor(h.items[id]) == 1.25)
	end,
	["recycle pays essence and refuses protected pets, all or nothing"] = function()
		local h = R.NewHunter()
		local a, b, c, d = give(h, "Pebblit"), give(h, "Crystalback"), give(h, "Pebblit"), give(h, "Pebblit")
		check(R.TrySetFlag(h, c, "locked", true))
		check(R.TryEquip(h, d))
		check(select(2, Pet.TryRecycle(h, { a, c })) == "protected" and h.items[a] ~= nil)
		check(select(2, Pet.TryRecycle(h, { d })) == "protected", "equipped is protected")
		check(select(2, Pet.TryRecycle(h, { a, a })) == "duplicate")
		check(select(2, Pet.TryRecycle(h, { a, "ghost" })) == "not_owned")
		check(select(2, Pet.TryRecycle(h, {})) == "bad_list")
		check(select(2, Pet.TryRecycle(h, "a")) == "bad_list")
		check(h.essence == 0 and R.ItemCount(h) == 4)
		local ok, gained = Pet.TryRecycle(h, { a, b })
		check(ok and gained == 1 + 8 and h.essence == 9 and h.items[a] == nil and h.items[b] == nil)
		check(select(2, Pet.TryRecycle(h, { a })) == "not_owned", "can't recycle twice")
	end,
	["golden craft takes 5 exact copies, keeps the best level, gives a new id"] = function()
		local h = R.NewHunter()
		local ids = {}
		for i = 1, 5 do
			ids[i] = give(h, "Pebblit")
		end
		h.items[ids[3]].level = 7
		local cost = Pet.CraftCost("golden", "Pebblit") :: number
		check(select(2, Pet.TryCraft(h, "golden", ids, "new", 0)) == "insufficient")
		h.essence = cost + 1
		check(select(2, Pet.TryCraft(h, "golden", { ids[1], ids[2] }, "new", 0)) == "wrong_count")
		check(select(2, Pet.TryCraft(h, "rainbow", ids, "new", 0)) == "mismatch")
		check(select(2, Pet.TryCraft(h, "golden", ids, ids[1], 0)) == "bad_id")
		local other = give(h, "Dustmite")
		check(select(2, Pet.TryCraft(h, "golden", { ids[1], ids[2], ids[3], ids[4], other }, "new", 0)) == "mismatch")
		check(R.ItemCount(h) == 6 and h.essence == cost + 1, "failed crafts change nothing")
		local ok, made = Pet.TryCraft(h, "golden", ids, "new", 0)
		local item = made :: R.Item
		check(ok and item.id == "new" and item.variant == "golden" and item.level == 7 and item.how == "craft")
		check(R.ItemCount(h) == 2 and h.essence == 1)
		for _, id in ids do
			check(h.items[id] == nil)
		end
		check(R.PetFactor(item) == 1.5)
	end,
	["craft refuses locked inputs and recycling a golden returns its copies"] = function()
		local h = R.NewHunter()
		local ids = {}
		for i = 1, 5 do
			ids[i] = give(h, "Pebblit")
		end
		h.essence = 1000
		check(R.TrySetFlag(h, ids[2], "favorite", true))
		check(select(2, Pet.TryCraft(h, "golden", ids, "g", 0)) == "protected")
		check(R.TrySetFlag(h, ids[2], "favorite", false))
		check(Pet.TryCraft(h, "golden", ids, "g", 0))
		local ok, gained = Pet.TryRecycle(h, { "g" })
		check(ok and gained == 5)
	end,
	["shop and migrated pets recycle for no Essence"] = function()
		local h = R.NewHunter()
		h.shards, h.found.StormCore = 1000, 1
		check(R.TryBuyPet(h, "Chimebat", "bought", 0))
		check(R.GrantPet(h, "Glowmoth", "old", 0, "migrated"))
		local ok, gained = Pet.TryRecycle(h, { "bought", "old" })
		check(ok and gained == 0 and h.essence == 0)
	end,
}
