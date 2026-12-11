--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")
local Egg = require("../../src/shared/EggRules")

local n = 0
local function newId(): string
	n += 1
	return "egg" .. n
end

-- Deterministic pseudo-random source (LCG) so statistical tests are repeatable.
local function lcg(seed: number): () -> number
	local s = seed
	return function()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
end
local function roller(rand: () -> number): () -> Egg.Rolls
	return function()
		return { secret = rand(), rarity = rand(), pick = rand() }
	end
end
local function fixed(secret: number, rarity: number, pick: number): () -> Egg.Rolls
	return function()
		return { secret = secret, rarity = rarity, pick = pick }
	end
end

return {
	["rarity table boundaries follow the published odds"] = function()
		local function at(x: number): string
			return Egg.RollRarity({ secret = 0.5, rarity = x, pick = 0 }, 0)
		end
		check(at(0) == "Common" and at(0.4999) == "Common" and at(0.5) == "Uncommon")
		check(at(0.7999) == "Uncommon" and at(0.8) == "Rare" and at(0.9499) == "Rare" and at(0.95) == "Epic")
		check(at(0.9949) == "Epic" and at(0.995) == "Legendary" and at(0.99999) == "Legendary")
		check(at(1) == "Common" and at(0 / 0) == "Common", "bad rolls fall back to Common")
	end,
	["secret is rolled first at 1 in 25000 and beats pity"] = function()
		local edge = 1 / Config.SECRET_ONE_IN
		check(Egg.RollRarity({ secret = edge * 0.99, rarity = 0, pick = 0 }, 0) == "Secret")
		check(Egg.RollRarity({ secret = edge, rarity = 0, pick = 0 }, 0) == "Common")
		check(Egg.RollRarity({ secret = 0, rarity = 0, pick = 0 }, Config.LEGENDARY_PITY) == "Secret")
	end,
	["a Legendary is guaranteed within 200 hatches and pity resets"] = function()
		local h = R.NewHunter()
		h.shards = Config.EGGS.CavernEgg.cost * 400
		local worst = fixed(0.5, 0, 0) -- always Common unless pity kicks in
		for i = 1, Config.LEGENDARY_PITY - 1 do
			local ok, res = Egg.TryHatch(h, "CavernEgg", 1, worst, newId, 0)
			check(ok and (res :: any)[1].rarity == "Common", "hatch " .. i)
			table.clear(h.items) -- keep under capacity; pity is what's under test
		end
		check(h.pity == Config.LEGENDARY_PITY - 1)
		local ok, res = Egg.TryHatch(h, "CavernEgg", 1, worst, newId, 0)
		check(ok and (res :: any)[1].rarity == "Legendary" and (res :: any)[1].def == "CavernWyrm", "200th is Legendary")
		check(h.pity == 0 and h.hatches == Config.LEGENDARY_PITY)
		check(h.everOwned.CavernWyrm)
	end,
	["hatch checks egg, count, triple unlock, space and shards before charging"] = function()
		local h = R.NewHunter()
		local cost = Config.EGGS.CavernEgg.cost
		local any = fixed(0.5, 0, 0)
		check(select(2, Egg.TryHatch(h, "CavernEgg", 1, any, newId, 0)) == "insufficient")
		h.shards = cost * 10
		check(select(2, Egg.TryHatch(h, "Fake", 1, any, newId, 0)) == "unknown_egg")
		check(select(2, Egg.TryHatch(h, "CavernEgg", 2, any, newId, 0)) == "triple_locked")
		check(select(2, Egg.TryHatch(h, "CavernEgg", -1, any, newId, 0)) == "bad_count")
		check(select(2, Egg.TryHatch(h, "CavernEgg", 3, any, newId, 0)) == "triple_locked")
		check(h.shards == cost * 10 and R.ItemCount(h) == 0)
		for i = 1, Config.PET_CAPACITY - 2 do
			check(R.GrantPet(h, "Pebblit", "full" .. i, 0, "test"))
		end
		h.hatches = Config.TRIPLE_HATCH_AFTER
		check(select(2, Egg.TryHatch(h, "CavernEgg", 3, any, newId, 0)) == "inventory_full")
		check(h.shards == cost * 10, "no charge when there is no room for all three")
		local ok, res = Egg.TryHatch(h, "CavernEgg", 1, any, newId, 0)
		check(ok and #(res :: any) == 1 and h.shards == cost * 9)
	end,
	["triple hatch charges three and grants three distinct items"] = function()
		local h = R.NewHunter()
		h.shards, h.hatches = Config.EGGS.CavernEgg.cost * 3, Config.TRIPLE_HATCH_AFTER
		local ok, res = Egg.TryHatch(h, "CavernEgg", 3, roller(lcg(7)), newId, 0)
		local list = res :: { Egg.Result }
		check(ok and #list == 3 and h.shards == 0 and R.ItemCount(h) == 3)
		check(list[1].id ~= list[2].id and list[2].id ~= list[3].id)
	end,
	["100k simulated hatches land near the published odds"] = function()
		local rand = lcg(12345)
		local counts = {}
		local N = 100000
		for _ = 1, N do
			local r = Egg.RollRarity({ secret = rand(), rarity = rand(), pick = rand() }, 0)
			counts[r] = (counts[r] or 0) + 1
		end
		for _, rarity in Config.EGG_RARITY_ORDER do
			local got = (counts[rarity] or 0) / N * 100
			local want = Config.EGG_ODDS[rarity]
			check(math.abs(got - want) < math.max(0.5, want * 0.1), rarity .. " " .. got)
		end
	end,
	["PickPet spreads evenly over the pool and never leaves it"] = function()
		local egg = Config.EGGS.CavernEgg
		check(Egg.PickPet(egg, "Common", 0) == "Pebblit" and Egg.PickPet(egg, "Common", 0.99) == "Dustmite")
		check(Egg.PickPet(egg, "Common", 1) == "Pebblit" and Egg.PickPet(egg, "Common", -3) == "Pebblit")
	end,
	["auto hatch buys the largest affordable batch up to 3, and never overcharges"] = function()
		local h = R.NewHunter()
		local cost = Config.EGGS.CavernEgg.cost
		local any = fixed(0.5, 0, 0)
		h.shards = cost * 5
		local ok, res = Egg.TryHatch(h, "CavernEgg", "auto", any, newId, 0)
		check(ok and #(res :: any) == 1, "triple not unlocked: batches of 1")
		h.hatches = Config.TRIPLE_HATCH_AFTER
		h.shards = cost * 2 + 50
		ok, res = Egg.TryHatch(h, "CavernEgg", "auto", any, newId, 0)
		check(ok and #(res :: any) == 2 and h.shards == 50, "can afford 2 -> hatch 2")
		h.shards = cost * 7
		ok, res = Egg.TryHatch(h, "CavernEgg", "auto", any, newId, 0)
		check(ok and #(res :: any) == 3 and h.shards == cost * 4)
		h.shards = cost - 1
		check(select(2, Egg.TryHatch(h, "CavernEgg", "auto", any, newId, 0)) == "insufficient" and h.shards == cost - 1)
		h.hatches = 0
		h.shards = cost * 3
		check(select(2, Egg.TryHatch(h, "CavernEgg", 2, any, newId, 0)) == "triple_locked")
	end,
}
