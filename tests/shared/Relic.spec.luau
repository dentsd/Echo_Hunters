--!strict
local check = require("../check")
local Config = require("../../src/shared/EchoConfig")
local R = require("../../src/shared/EchoRules")
local Relic = require("../../src/shared/RelicRules")
local SaveData = require("../../src/shared/SaveData")

local function newId(): string
	return "x"
end

return {
	["relic signals pick only from the zone, by weight"] = function()
		for i = 0, 99 do
			local id = Relic.Pick(i / 100, "Forest") :: string
			check(Config.RELICS[id].zone == "Forest")
		end
		check(Relic.Pick(0, "Cavern") == "EchoStone")
		check(Relic.Pick(0.9999, "Cavern") == "CavernHeart")
		check(Relic.Pick(0 / 0, "Cavern") == "EchoStone")
	end,
	["collecting a relic needs the zone and enough strength; counts discovery"] = function()
		local h = R.NewHunter()
		check(select(2, Relic.TryCollect(h, "FaeLantern")) == "zone_locked")
		check(select(2, Relic.TryCollect(h, "CrystalIdol")) == "too_hard")
		check(Relic.TryCollect(h, "EchoStone"))
		check(h.relics.EchoStone == 1 and h.relicsFound.EchoStone == 1 and h.relicsEver.EchoStone)
		check(select(2, Relic.TryCollect(h, "Nope")) == "unknown_relic")
	end,
	["selling is voluntary, all or nothing, and never sells locked relics"] = function()
		local h = R.NewHunter()
		h.relics.EchoStone, h.relics.CrystalIdol = 3, 1
		check(Relic.TrySetLock(h, "CrystalIdol", true))
		check(select(2, Relic.TrySell(h, { EchoStone = 1, CrystalIdol = 1 })) == "protected")
		check(h.relics.EchoStone == 3 and h.essence == 0)
		check(select(2, Relic.TrySell(h, { EchoStone = 4 })) == "not_owned")
		check(select(2, Relic.TrySell(h, { EchoStone = 1.5 })) == "bad_request")
		check(select(2, Relic.TrySell(h, {})) == "bad_request")
		local ok, gained = Relic.TrySell(h, { EchoStone = 3 })
		check(ok and gained == Config.RELICS.EchoStone.sell * 3 and h.relics.EchoStone == nil)
		check(h.relicsFound.EchoStone == nil, "selling never touches discovery records")
	end,
	["tutorial grants the starter pet exactly once"] = function()
		local h = R.NewHunter()
		check(Relic.TutorialEvent(h, "pulse") and h.tutorial == 1)
		check(not Relic.TutorialEvent(h, "pulse"))
		check(not Relic.TutorialEvent(h, "collect", 50) and h.tutorial == 1, "steps go in order")
		Relic.TutorialEvent(h, "enter_cavern")
		Relic.TutorialEvent(h, "collect", 9)
		check(h.tutorial == 2)
		Relic.TutorialEvent(h, "collect", 10)
		check(h.tutorial == Config.TUTORIAL.steps)
	end,
	["relics and tutorial survive a save; old players skip the tutorial"] = function()
		local h = R.NewHunter()
		h.relics.ElderRune, h.relicsFound.ElderRune, h.relicsEver.ElderRune, h.relicLocks.ElderRune = 2, 2, true, true
		h.tutorial = 2
		local back = SaveData.Load(SaveData.Serialize(h), newId)
		check(back.relics.ElderRune == 2 and back.relicsFound.ElderRune == 2 and back.relicLocks.ElderRune and back.tutorial == 2)
		check(SaveData.Load({ v = 2, shards = 50 }, newId).tutorial == Config.TUTORIAL.steps)
		check(SaveData.Load(nil, newId).tutorial == 0)
		local bad = SaveData.Load({ v = 3, relics = { ElderRune = -1, Fake = 3 }, relicLocks = { "Fake" } }, newId)
		check(next(bad.relics) == nil and next(bad.relicLocks) == nil)
	end,
}
