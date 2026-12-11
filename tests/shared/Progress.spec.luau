--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")
local P = require("../../src/shared/ProgressRules")
local SaveData = require("../../src/shared/SaveData")

local n = 0
local function newId(): string
	n += 1
	return "c" .. n
end
local function seq(values: { number }): () -> number
	local i = 0
	return function()
		i += 1
		return values[(i - 1) % #values + 1]
	end
end

local function collectAt(h: R.Hunter, relicId: string, t: number): number
	local node: R.Node = { id = "node" .. t, relicId = relicId, x = 1, z = 0 }
	check(R.TryPulse(h, t, 0, 0, { node }))
	local ok, gained = R.TryCollect(h, t, node, 0, 0)
	check(ok, tostring(gained))
	return gained :: number
end

return {
	["mastery levels follow base * L^2, cap at 20 and add 1% per level"] = function()
		local h = R.NewHunter()
		local base = Config.MASTERY.base.Cavern
		check(R.MasteryLevel(h, "Cavern") == 0)
		h.mastery.Cavern = base * 4 - 1
		check(R.MasteryLevel(h, "Cavern") == 1)
		h.mastery.Cavern = base * 4
		check(R.MasteryLevel(h, "Cavern") == 2)
		h.mastery.Cavern = base * 10000
		check(R.MasteryLevel(h, "Cavern") == Config.MASTERY.maxLevel)
	end,
	["collecting earns mastery XP and mastery raises the payout"] = function()
		local h = R.NewHunter()
		check(collectAt(h, "TideGlass", 0) == 12 and h.mastery.Cavern == 12)
		h.mastery.Cavern = Config.MASTERY.base.Cavern * 100 -- level 10
		check(collectAt(h, "TideGlass", 10) == math.floor(12 * 1.1))
		check(h.mastery.Cavern == Config.MASTERY.base.Cavern * 100 + 12, "XP uses the base value")
	end,
	["contracts are only generated for open zones and crackable rarities"] = function()
		local h = R.NewHunter()
		for i = 0, 99 do
			local c = P.NewContract(h, "x" .. i, i / 100, (i * 7 % 100) / 100, (i * 13 % 100) / 100)
			check(c.zone == "Cavern", "forest is locked")
			check(c.kind ~= "rarity", "strength 1 can't crack Rare or better")
			check(c.target >= 1 and c.reward >= 1 and c.progress == 0)
		end
		R.GrantNode(h, "Strength2") -- strength 3: Moon Pearl (Rare) and Storm Core (Epic) reachable
		local sawRarity = false
		for i = 0, 99 do
			local c = P.NewContract(h, "y" .. i, 0, i / 100, (i * 13 % 100) / 100)
			sawRarity = sawRarity or c.kind == "rarity"
		end
		check(sawRarity)
	end,
	["Fill tops up to 3; collecting advances matching contracts; claim pays once"] = function()
		local h = R.NewHunter()
		R.GrantNode(h, "Strength2")
		check(P.Fill(h, newId, seq({ 0, 0, 0 })) and #h.contracts == Config.CONTRACTS.active)
		check(not P.Fill(h, newId, seq({ 0 })))
		local c = h.contracts[1]
		check(c.kind == "collect" and c.zone == "Cavern" and c.target == Config.CONTRACTS.collectTargets[1])
		check(select(2, P.TryClaim(h, c.id)) == "not_done")
		for i = 1, c.target do
			collectAt(h, "EmberShard", i * 10)
			P.OnCollect(h, "EmberShard", 5)
		end
		check(c.progress == c.target)
		P.OnCollect(h, "EmberShard", 5)
		check(c.progress == c.target, "progress stops at the target")
		local before = h.shards
		check(P.TryClaim(h, c.id) and h.shards == before + c.reward)
		check(select(2, P.TryClaim(h, c.id)) == "unknown_contract" and h.shards == before + c.reward)
		check(#h.contracts == 2 and P.Fill(h, newId, seq({ 0.5 })) and #h.contracts == 3)
		check(select(2, P.TryClaim(h, 42)) == "unknown_contract")
	end,
	["rarity and shards contracts count the right events"] = function()
		local h = R.NewHunter()
		h.contracts = {
			{ id = "r", kind = "rarity", zone = "Cavern", target = 1, rarity = "Rare", progress = 0, reward = 10 },
			{ id = "s", kind = "shards", zone = "Cavern", target = 50, progress = 0, reward = 10 },
			{ id = "f", kind = "collect", zone = "Forest", target = 5, progress = 0, reward = 10 },
		}
		P.OnCollect(h, "TideGlass", 12)
		check(h.contracts[1].progress == 0 and h.contracts[2].progress == 12 and h.contracts[3].progress == 0)
		P.OnCollect(h, "StormCore", 120)
		check(h.contracts[1].progress == 1 and h.contracts[2].progress == 50)
		check(not P.OnCollect(h, "NotARelic", 5))
	end,
	["contracts and mastery survive a save, bad ones are dropped"] = function()
		local h = R.NewHunter()
		h.mastery.Forest = 777
		h.contracts = { { id = "k", kind = "shards", zone = "Cavern", target = 50, progress = 20, reward = 25 } }
		local back = SaveData.Load(SaveData.Serialize(h), newId)
		check(back.mastery.Forest == 777 and back.contracts[1].id == "k" and back.contracts[1].progress == 20)
		local bad = SaveData.Load({
			v = 2,
			contracts = {
				{ id = "a", kind = "hack", zone = "Cavern", target = 1, progress = 0, reward = 5 },
				{ id = "b", kind = "collect", zone = "Cavern", target = 5, progress = 9, reward = 5 },
				{ id = "c", kind = "collect", zone = "Moon", target = 5, progress = 0, reward = 5 },
				{ id = "d", kind = "collect", zone = "Cavern", target = 5, progress = 1, reward = 5 },
			},
			mastery = { Cavern = -4, Forest = 1.5 },
		}, newId)
		check(#bad.contracts == 1 and bad.contracts[1].id == "d")
		check(bad.mastery.Cavern == nil and bad.mastery.Forest == nil)
	end,
	["rarity contracts ignore pet strength, so unequipping can't strand one"] = function()
		local h = R.NewHunter()
		check(R.GrantPet(h, "Rockmole", "m", 0, "t") and R.GrantPet(h, "GeodeGolem", "g", 0, "t"))
		check(R.TryEquip(h, "m") and R.TryEquip(h, "g")) -- strength 3 with pets, 1 without
		for i = 0, 99 do
			check(P.NewContract(h, "z" .. i, 0, i / 100, 0.5).kind ~= "rarity")
		end
	end,
}
