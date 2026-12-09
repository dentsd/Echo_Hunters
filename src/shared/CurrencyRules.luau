--!strict
-- Pure wallet rules (S01). No Roblox services; callers own state and persistence.
-- Amounts are non-negative integers no larger than MAX_BALANCE.

local CurrencyRules = {}

-- Cap far below 2^53 so integer math on balances stays exact.
CurrencyRules.MAX_BALANCE = 1_000_000_000_000

local function isAmount(n: any): boolean
	return type(n) == "number" and n >= 0 and n <= CurrencyRules.MAX_BALANCE and math.floor(n) == n
end
CurrencyRules.IsAmount = isAmount

-- Returns success, newBalance (unchanged on failure), reason.
function CurrencyRules.TrySpend(balance: number, cost: number): (boolean, number, string?)
	if not isAmount(balance) then
		return false, balance, "invalid_balance"
	end
	if not isAmount(cost) then
		return false, balance, "invalid_cost"
	end
	if cost > balance then
		return false, balance, "insufficient"
	end
	return true, balance - cost, nil
end

-- Adds amount once per grantId. Records grantId in grantedIds (a set owned by the caller)
-- only when the grant succeeds, so a retried request cannot pay twice.
function CurrencyRules.TryGrant(
	balance: number,
	amount: number,
	grantId: string,
	grantedIds: { [string]: boolean }
): (boolean, number, string?)
	if type(grantedIds) ~= "table" then
		return false, balance, "invalid_ledger"
	end
	-- grantId must be built by the server from its own event, never taken from the client.
	if type(grantId) ~= "string" or grantId == "" or #grantId > 128 then
		return false, balance, "invalid_grant_id"
	end
	if grantedIds[grantId] then
		return false, balance, "duplicate_grant"
	end
	if not isAmount(balance) then
		return false, balance, "invalid_balance"
	end
	if not isAmount(amount) then
		return false, balance, "invalid_amount"
	end
	if balance + amount > CurrencyRules.MAX_BALANCE then
		return false, balance, "over_cap"
	end
	grantedIds[grantId] = true
	return true, balance + amount, nil
end

-- Escalating price: floor(baseCost * growth^level). Nil when inputs are invalid or the price passes the cap.
function CurrencyRules.UpgradeCost(baseCost: number, growth: number, level: number): number?
	if not isAmount(baseCost) or baseCost < 1 or not isAmount(level) then
		return nil
	end
	if type(growth) ~= "number" or not (growth >= 1 and growth <= 10) then
		return nil
	end
	local cost = math.floor(baseCost * growth ^ level)
	return if isAmount(cost) then cost else nil
end

-- Buys the next level. Returns success, newBalance, newLevel, reason.
function CurrencyRules.TryUpgrade(
	balance: number,
	level: number,
	maxLevel: number,
	baseCost: number,
	growth: number
): (boolean, number, number, string?)
	if not isAmount(level) or not isAmount(maxLevel) then
		return false, balance, level, "invalid_level"
	end
	if level >= maxLevel then
		return false, balance, level, "max_level"
	end
	local cost = CurrencyRules.UpgradeCost(baseCost, growth, level)
	if cost == nil then
		return false, balance, level, "invalid_cost"
	end
	local ok, newBalance, reason = CurrencyRules.TrySpend(balance, cost)
	if not ok then
		return false, balance, level, reason
	end
	return true, newBalance, level + 1, nil
end

return CurrencyRules
