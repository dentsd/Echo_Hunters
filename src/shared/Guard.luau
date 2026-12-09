--!strict
-- Server-side anti-cheat helpers: movement speed check and per-player rate limits. Pure.

local Guard = {}

-- True when moving from (ax, az) at time at to (bx, bz) at time bt is possible at maxSpeed.
-- Horizontal only (falling is fine). slack covers latency and physics jitter.
function Guard.MoveOk(ax: number, az: number, at: number, bx: number, bz: number, bt: number, maxSpeed: number, slack: number): boolean
	local dt = math.max(bt - at, 0)
	local dx, dz = bx - ax, bz - az
	local allowed = maxSpeed * dt + slack
	return dx * dx + dz * dz <= allowed * allowed
end

export type Bucket = { tokens: number, last: number }

-- Token bucket: up to burst calls at once, refilling perSecond. Returns true if the call is allowed.
function Guard.Take(b: Bucket, now: number, perSecond: number, burst: number): boolean
	b.tokens = math.min(burst, b.tokens + math.max(now - b.last, 0) * perSecond)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function Guard.NewBucket(now: number, burst: number): Bucket
	return { tokens = burst, last = now }
end

return Guard
