# World Architecture v2.0: World 1 "The Lost Realms"

Status: **proposal + isolated blockout**. Nothing in `src/` was changed. The production world, pets and saves are untouched.

Legend: **[OWNER]** approved owner decision · **[PROPOSED]** my design detail, open to change · **[VERIFIED]** checked in code or in Studio · **[OPEN]** uncertainty.

## 1. What changes
| Today ([VERIFIED] in `src/`) | v2.0 |
|---|---|
| Hub "Echo Haven" at the origin; zones 1,000 studs apart, reached only by portals (`Portals.client`, `Travel` remote) | **[OWNER]** One continuous walkable world: Explorer Plaza → Meadows → Cavern → Forest → Frozen → Volcanic → Celestial. No portals between zones. |
| The server sets `player.Zone` only on `Travel` | **[PROPOSED]** The server derives `Zone` from the character's position (zone volumes), sampled by the existing movement tracker (`tracks`) |
| 3 farming zones (Cavern free; Forest and Volcanic paid) | **[OWNER]** 6 farming zones, each with a gate, an egg, ≥5 pets, its own shards and relics, and a landmark |
| Midnight lighting everywhere | **[OWNER]** Bright daytime in the plaza; per-zone lighting (the existing `Zones.client` mechanism, new presets) |

## 2. One place, streamed
**[PROPOSED]** All seven areas live in one place. Reasons:
- Walking progression needs physical continuity.
- Saves and the server authority logic stay in one server.
- The current world (~2,500 parts) fits easily.

Performance comes from streaming, not from loading everything:

| Lever | Plan |
|---|---|
| `Workspace.StreamingEnabled` | On ([VERIFIED] on in the test place). Target radius **~512 studs** for mobile (default 1,024); tune with device tests. |
| Zone models | One `Model` per zone. Default streaming mode for scenery; **Atomic** for egg stations and gates, so a prompt never arrives without its sign. |
| Distant landmarks | `Model.LevelOfDetail = SLIM` (Roblox beta) on static landmarks, so they stay visible as silhouettes when streamed out. **[OPEN]** It needs a published place with Team Create, so only the owner can enable it. Fallback: low-part "skyline" proxies that are always kept. |
| Sightlines | Ridges and tunnels (the meadow "Spine", the cavern shell, the Frozen→Volcanic passage) block long views. They are both performance boundaries and anticipation devices. |
| Client scripts | `Eggs.client` and `Portals.client` scan `workspace:GetDescendants()` once at start. With streaming they must use CollectionService tags plus `GetInstanceAddedSignal`. **[VERIFIED]** both already also listen to `DescendantAdded`; tags make this robust. |
| Server scripts | The server always has every part, so the egg-stand lookup in `Echo.server` keeps working. |
| Lighting | One directional sun + Atmosphere per zone preset; no dozens of PointLights. Glow uses Neon on a few parts. |
| Collision | Decorative parts set `CanCollide=false`/`CanQuery=false` where nobody walks; big rock tiers stay collidable as boundaries. Terrain carries the ground. |
| Pets | Already client-rendered followers. Budget: ≤3 MeshParts per pet after the merge pass ([PET_VISUAL_STANDARD](PET_VISUAL_STANDARD.md)). |
| Multiplayer distribution | Players spread naturally across zones by progression. Every farming field needs enough shard nodes for ~12 players (A10 still pending) without crowding. |

## 3. Gates (physical progression)
- **[PROPOSED]** A gate = arch + sign (zone name, Shard price, discovery requirement, ✅/❌ ticks: today's portal sign logic, reused) + a translucent barrier.
- **Client:** if `Zone_<id>` is true, the barrier is non-collidable *for that client only*. Each client simulates its own character, so this is enough to walk through.
- **Server (authority):**
  1. Rewards in a locked zone are already refused: `EchoRules` checks `ZoneOpen(h, relic.zone)` on collect ([VERIFIED] `EchoRules.luau:232`).
  2. **New:** if the sampled position is inside a locked zone's volume, the server moves the character back to that zone's gate and does not set `Zone` there. An exploiter who removes the barrier gains nothing and gets returned.
- Unlocking uses the existing `Shop("zone", id)` → `Rules.TryUnlockZone`. Nothing new to buy.

## 4. Fast travel (later, optional)
**[OWNER]** Allowed only as a convenience to *already unlocked* zones; never a replacement for walking. **[PROPOSED]** Implement it later by reusing the `Travel` remote, which already checks `ZoneOpen`, rate limits and distance to a gate. Not part of this assignment.

## 5. Mobile-performance strategy (credible, not yet measured)
1. Streaming radius 512.
2. ≤ ~1,500 parts per zone after art.
3. Instanced mesh reuse (same MeshId) for trees, rocks and crystals.
4. Pets ≤ 3 meshes each.
5. ≤ 10 visible own pets; other players' pets culled beyond ~80 studs (`Pets.client` already renders on the client).
6. No real-time shadows from small props (`CastShadow=false`).

**[OPEN]** Real device numbers need a published test place and the MicroProfiler (CLAUDE.md quality gates).

## 6. Measured in this pass
- Blockout: **840 parts** in total (Plaza 177, Meadows 170, Cavern 90, Forest 92, Frozen 100, Volcanic 50, Celestial 82, backdrop/labels 79) + terrain.
- World footprint about 860 × 1,420 studs. Walking the main path from spawn to the observatory is about 2,240 studs (summed path segments), ≈ **2 min 20 s** at the default 16 studs/s ([PROPOSED] target: 15–30 s across each zone).
- Frame time: **NOT VALID.** The playtest sample read a flat 66.7 ms (15 fps). That flat value is Studio's frame cap for an unfocused window, not render cost. Re-measure with Studio in the foreground, plus the MicroProfiler.
