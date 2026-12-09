--!strict
local check = require("../check")
local Cavern = require("../../src/shared/CavernLayout")

-- Small seeded LCG standing in for Roblox's Random.
local function fakeRng(seed: number): Cavern.Rng
	local state = seed
	local function nextNumber(): number
		state = (state * 1103515245 + 12345) % 2147483648
		return state / 2147483648
	end
	return {
		NextNumber = function(_)
			return nextNumber()
		end,
		NextInteger = function(_, lo: number, hi: number)
			return lo + math.floor(nextNumber() * (hi - lo + 1))
		end,
	}
end

local function dist(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

return {
	["every seed fills all slots, inside the walls and clear of spawn"] = function()
		for seed = 1, 25 do
			local L = Cavern.Generate(fakeRng(seed))
			check(#L.pillars == Cavern.PILLARS, "pillars seed " .. seed)
			check(#L.nodeSpots == Cavern.NODE_SPOTS, "spots seed " .. seed)
			check(#L.crystals == Cavern.CRYSTALS, "crystals seed " .. seed)
			for _, s in L.nodeSpots do
				local d = dist(s.x, s.z, 0, 0)
				check(d >= L.spawnClear and d < L.radius, "spot out of bounds")
			end
			for _, p in L.pillars do
				check(dist(p.x, p.z, 0, 0) + p.radius < L.radius, "pillar in wall")
			end
		end
	end,
	["node spots keep their gap from each other and from pillars"] = function()
		for seed = 1, 25 do
			local L = Cavern.Generate(fakeRng(seed))
			for i, a in L.nodeSpots do
				for j = i + 1, #L.nodeSpots do
					local b = L.nodeSpots[j]
					check(dist(a.x, a.z, b.x, b.z) >= Cavern.NODE_GAP, "spots too close")
				end
				for _, p in L.pillars do
					check(dist(a.x, a.z, p.x, p.z) >= p.radius + Cavern.NODE_GAP, "spot inside pillar")
				end
			end
		end
	end,
	["same seed gives the same cavern"] = function()
		local a, b = Cavern.Generate(fakeRng(7)), Cavern.Generate(fakeRng(7))
		for i, s in a.nodeSpots do
			check(s.x == b.nodeSpots[i].x and s.z == b.nodeSpots[i].z)
		end
	end,
}
