--!strict
local check = require("../check")
local Guard = require("../../src/shared/Guard")
local SaveData = require("../../src/shared/SaveData")
local R = require("../../src/shared/EchoRules")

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
	["save round-trips a hunter"] = function()
		local h = R.NewHunter()
		h.shards, h.levels.Range, h.owned.Glowmoth, h.equipped, h.found.TideGlass = 77, 3, true, "Glowmoth", 4
		local back = SaveData.Load(SaveData.Serialize(h))
		check(back.shards == 77 and back.levels.Range == 3 and back.owned.Glowmoth and back.equipped == "Glowmoth")
		check(back.found.TideGlass == 4 and back.levels.Strength == 0)
	end,
	["load drops bad or forged data"] = function()
		local bad = SaveData.Load({
			shards = -5,
			levels = { Range = 99, Strength = 1.5, Fake = 2 },
			owned = { "Chimebat", "NotAPet", 7 },
			equipped = "Rockmole", -- not owned
			found = { EchoHeart = 0 / 0, MoonPearl = 2 },
		})
		check(bad.shards == 0 and bad.levels.Range == 0 and bad.levels.Strength == 0 and bad.levels.Fake == nil)
		check(bad.owned.Chimebat and bad.owned.NotAPet == nil and bad.equipped == nil)
		check(bad.found.EchoHeart == nil and bad.found.MoonPearl == 2)
		check(SaveData.Load(nil).shards == 0 and SaveData.Load("junk").shards == 0)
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
		check(SaveData.Load(saved).shards == 9, "load ignores the lock field")
	end,
}
