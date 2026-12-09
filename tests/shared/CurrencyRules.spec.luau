--!strict
local check = require("../check")
local C = require("../../src/shared/CurrencyRules")

local NAN = 0 / 0
local INF = math.huge
-- nil is checked separately: iteration would skip a nil entry.
local BAD = { NAN, INF, -INF, -1, 1.5, "5" :: any, C.MAX_BALANCE + 1 }

return {
	["TrySpend: normal spend"] = function()
		local ok, bal = C.TrySpend(10, 3)
		check(ok and bal == 7)
	end,
	["TrySpend: exact balance reaches zero"] = function()
		local ok, bal = C.TrySpend(5, 5)
		check(ok and bal == 0)
	end,
	["TrySpend: insufficient never goes negative"] = function()
		local ok, bal, reason = C.TrySpend(5, 6)
		check(not ok and bal == 5 and reason == "insufficient")
	end,
	["TrySpend: rejects bad cost"] = function()
		for _, v in BAD do
			local ok, bal = C.TrySpend(100, v)
			check(not ok and bal == 100, "accepted cost " .. tostring(v))
		end
		check(not C.TrySpend(100, nil :: any), "accepted nil cost")
		check(not C.TryGrant(0, nil :: any, "z", {}), "accepted nil grant")
	end,
	["TrySpend: rejects bad balance"] = function()
		for _, v in BAD do
			local ok = C.TrySpend(v, 0)
			check(not ok, "accepted balance " .. tostring(v))
		end
	end,
	["TryGrant: grants once, retry is rejected"] = function()
		local seen = {}
		local ok1, bal1 = C.TryGrant(0, 10, "req-1", seen)
		local ok2, bal2, reason = C.TryGrant(bal1, 10, "req-1", seen)
		check(ok1 and bal1 == 10)
		check(not ok2 and bal2 == 10 and reason == "duplicate_grant")
	end,
	["TryGrant: rejected grant does not consume the id"] = function()
		local seen = {}
		local ok1 = C.TryGrant(0, -5, "req-1", seen)
		local ok2, bal = C.TryGrant(0, 5, "req-1", seen)
		check(not ok1 and ok2 and bal == 5)
	end,
	["TryGrant: rejects bad amounts"] = function()
		for _, v in BAD do
			local ok, bal = C.TryGrant(1, v, "x", {})
			check(not ok and bal == 1, "accepted amount " .. tostring(v))
		end
	end,
	["TryGrant: rejects bad grant id"] = function()
		check(not C.TryGrant(0, 1, "", {}))
		check(not C.TryGrant(0, 1, 7 :: any, {}))
	end,
	["TryGrant: overflow past cap rejected"] = function()
		local ok, bal, reason = C.TryGrant(C.MAX_BALANCE, 1, "x", {})
		check(not ok and bal == C.MAX_BALANCE and reason == "over_cap")
		check((C.TryGrant(C.MAX_BALANCE - 1, 1, "y", {})))
	end,
	["Review fixes: nil ledger, long grant id, free upgrades"] = function()
		local ok, bal, reason = C.TryGrant(0, 5, "x", nil :: any)
		check(not ok and bal == 0 and reason == "invalid_ledger")
		check(not C.TryGrant(0, 5, string.rep("a", 129), {}))
		check(C.UpgradeCost(0, 2, 0) == nil, "base cost 0 makes upgrades free")
		check(not C.TryUpgrade(0, 0, 1000, 0, 2))
	end,
	["UpgradeCost: escalates and rejects bad input"] = function()
		check(C.UpgradeCost(10, 1.5, 0) == 10)
		check(C.UpgradeCost(10, 1.5, 2) == 22)
		check(C.UpgradeCost(10, 0.5, 1) == nil)
		check(C.UpgradeCost(10, NAN, 1) == nil)
		check(C.UpgradeCost(10, 1.5, -1) == nil)
		check(C.UpgradeCost(10, 10, 100) == nil) -- past cap
	end,
	["TryUpgrade: buys level and stops at max"] = function()
		local ok, bal, lvl = C.TryUpgrade(100, 0, 2, 10, 2)
		check(ok and bal == 90 and lvl == 1)
		ok, bal, lvl = C.TryUpgrade(bal, lvl, 2, 10, 2)
		check(ok and bal == 70 and lvl == 2)
		local ok3, bal3, lvl3, reason = C.TryUpgrade(bal, lvl, 2, 10, 2)
		check(not ok3 and bal3 == 70 and lvl3 == 2 and reason == "max_level")
	end,
	["TryUpgrade: unaffordable leaves state unchanged"] = function()
		local ok, bal, lvl, reason = C.TryUpgrade(5, 0, 3, 10, 2)
		check(not ok and bal == 5 and lvl == 0 and reason == "insufficient")
	end,
}
