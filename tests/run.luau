--!strict
-- Dependency-free test runner: `lune run tests/run`. Exits 1 on any failure.
-- Add each spec file here, e.g. Wallet = require("./shared/Wallet.spec").
local process = require("@lune/process")

local SPECS: { [string]: { [string]: () -> () } } = {
	CavernLayout = require("./shared/CavernLayout.spec"),
	CurrencyRules = require("./shared/CurrencyRules.spec"),
	Echo = require("./shared/Echo.spec"),
	Egg = require("./shared/Egg.spec"),
	Gear = require("./shared/Gear.spec"),
	Guard = require("./shared/Guard.spec"),
	Pet = require("./shared/Pet.spec"),
	Progress = require("./shared/Progress.spec"),
	Relic = require("./shared/Relic.spec"),
}

local passed, failed = 0, 0
local specNames = {}
for name in SPECS do
	table.insert(specNames, name)
end
table.sort(specNames)

for _, specName in specNames do
	local tests = SPECS[specName]
	local names = {}
	for name in tests do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		local ok, err = pcall(tests[name])
		if ok then
			passed += 1
			print("PASS " .. specName .. " :: " .. name)
		else
			failed += 1
			print("FAIL " .. specName .. " :: " .. name .. " -- " .. tostring(err))
		end
	end
end

print(string.format("%d passed, %d failed", passed, failed))
process.exit(if failed > 0 then 1 else 0)
