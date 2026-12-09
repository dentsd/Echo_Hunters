--!strict
-- Echo Hunters M2: the starting cavern as pure data. The server builds parts from it
-- and spawns relic nodes on nodeSpots. Same seeded rng -> same cavern.

local CavernLayout = {}

export type Pillar = { x: number, z: number, radius: number, height: number }
export type Crystal = { x: number, z: number, height: number, tilt: number, colorIndex: number }
export type Spot = { x: number, z: number }
export type Layout = {
	radius: number, -- floor is a disc of this radius, walls ring it
	height: number, -- ceiling height
	spawnClear: number, -- nothing is placed within this radius of the center spawn
	pillars: { Pillar },
	crystals: { Crystal },
	nodeSpots: { Spot },
}

CavernLayout.RADIUS = 90
CavernLayout.HEIGHT = 45
CavernLayout.SPAWN_CLEAR = 16
CavernLayout.PILLARS = 14
CavernLayout.CRYSTALS = 40
CavernLayout.NODE_SPOTS = 30
CavernLayout.NODE_GAP = 8 -- min distance between node spots and from pillar edges

-- Random point in the ring between minR and maxR, uniform by area.
-- Roblox's Random fits this; Lune tests pass a stand-in (Lune has no Random global).
export type Rng = { NextNumber: (any) -> number, NextInteger: (any, number, number) -> number }

local function ringPoint(rng: Rng, minR: number, maxR: number): (number, number)
	local a = rng:NextNumber() * math.pi * 2
	local r = math.sqrt(minR * minR + rng:NextNumber() * (maxR * maxR - minR * minR))
	return math.cos(a) * r, math.sin(a) * r
end

local function blocked(x: number, z: number, gap: number, pillars: { Pillar }, spots: { Spot }): boolean
	for _, p in pillars do
		local dx, dz = x - p.x, z - p.z
		if dx * dx + dz * dz < (p.radius + gap) ^ 2 then
			return true
		end
	end
	for _, s in spots do
		local dx, dz = x - s.x, z - s.z
		if dx * dx + dz * dz < gap * gap then
			return true
		end
	end
	return false
end

function CavernLayout.Generate(rng: Rng): Layout
	local R, clear = CavernLayout.RADIUS, CavernLayout.SPAWN_CLEAR
	local wallBand = R - 6 -- keep things off the wall foot

	local pillars: { Pillar } = {}
	local tries = 0
	while #pillars < CavernLayout.PILLARS and tries < 500 do
		tries += 1
		local radius = 3 + rng:NextNumber() * 4
		local x, z = ringPoint(rng, clear + radius + 6, wallBand - radius)
		if not blocked(x, z, 10, pillars, {}) then
			table.insert(pillars, { x = x, z = z, radius = radius, height = CavernLayout.HEIGHT })
		end
	end

	local spots: { Spot } = {}
	tries = 0
	while #spots < CavernLayout.NODE_SPOTS and tries < 2000 do
		tries += 1
		local x, z = ringPoint(rng, clear, wallBand)
		if not blocked(x, z, CavernLayout.NODE_GAP, pillars, spots) then
			table.insert(spots, { x = x, z = z })
		end
	end

	-- Crystals are decoration: clustered near the wall and around pillars, never on node spots.
	local crystals: { Crystal } = {}
	tries = 0
	while #crystals < CavernLayout.CRYSTALS and tries < 2000 do
		tries += 1
		local x, z
		if rng:NextNumber() < 0.6 then
			x, z = ringPoint(rng, wallBand - 4, R - 2)
		else
			local p = pillars[rng:NextInteger(1, #pillars)]
			local a = rng:NextNumber() * math.pi * 2
			x, z = p.x + math.cos(a) * (p.radius + 1.5), p.z + math.sin(a) * (p.radius + 1.5)
		end
		if x * x + z * z > clear * clear and not blocked(x, z, 4, {}, spots) then
			table.insert(crystals, {
				x = x,
				z = z,
				height = 3 + rng:NextNumber() * 7,
				tilt = (rng:NextNumber() - 0.5) * 40,
				colorIndex = rng:NextInteger(1, 3),
			})
		end
	end

	return {
		radius = R,
		height = CavernLayout.HEIGHT,
		spawnClear = clear,
		pillars = pillars,
		crystals = crystals,
		nodeSpots = spots,
	}
end

return CavernLayout
