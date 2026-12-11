# Echo Hunters — Development Blueprint

Source spec: the owner's "Complete Master Development Prompt" (2026-12-11). Studio rules in `CLAUDE.md` still apply on top of it: no spending, free/licensed assets only, human approval for publishing and for merging into main, at most 2 automatic fix attempts.

**Labels used below:** **[spec]** = established in the master spec. **[proto]** = already built and verified. **[rec]** = my recommendation, needs the owner's OK if it changes behaviour.

## 1. Vision (short)
An active relic-hunting simulator. PULSE is the game: scan, reveal, walk, collect. Shards buy better scanners, pets, modules and new zones. Collections, mastery and contracts keep players coming back. Trading is an optional late layer with very strict integrity rules. Active play always beats AFK.

## 2. Architecture
```
Client (untrusted)                  Server (authoritative)                    Persistence
------------------                  ----------------------                    -----------
Input (InputAction E/X/touch) --->  PulseService   (cooldown, reveal sets)
Effects (ring, reveal, popups)      RelicService   (spawn, states, respawn)
HUD / panels               <---     ProfileService (load, session lock, save) ---> DataStore "EchoHunters" key User_<id>
  reads player attributes           Economy        (Shards, Essence, grants)
  sends request remotes             Inventory      (unique items, protections)
                                    PetService / EggService / Crafting         (Phase 2)
                                    Zone / Mastery / Contracts                 (Phase 2)
                                    Trade / Listing / Negotiation / Ops        (Phase 3-5) ---> DataStore "Trades", "Ops"
Shared (pure, Lune-tested): EchoConfig, EchoRules, CurrencyRules, Guard, SaveData, CavernLayout (+ PetRules, EggRules ... later)
```
Rule: **every gameplay decision is a pure function in `src/shared`** with Lune tests. Server scripts only wire remotes, the clock, positions and DataStores to those functions.

## 3. Studio hierarchy (Rojo-mapped)
```
ReplicatedStorage.Shared      <- src/shared   (config + pure rules)
ReplicatedStorage.Remotes     (created by server: Pulse, Collect, Shop, later Hatch, Inventory, ...)
ServerScriptService.Server    <- src/server   (Cavern.server, Echo.server; later split into one script per service)
StarterPlayerScripts.Client   <- src/client   (Echo.client, Hud.client; later Pets.client, Inventory.client)
Workspace.Cavern / Workspace.Relics           (built at runtime from a fixed seed)
```
[rec] When Echo.server passes ~400 lines (Phase 2), split it into ModuleScripts under `src/server/services/` with one bootstrap script.

## 4. Modules
| Module | State | Phase |
|---|---|---|
| EchoConfig, EchoRules, CurrencyRules | [proto] | 1 |
| Guard (speed check, rate buckets) | [proto] | 1 |
| SaveData (validate, migrate, **session lock**) | lock added now | 1→2 |
| CavernLayout, Cavern.server | [proto] | 1 |
| Echo.server (relics, remotes, saving) | [proto] | 1 |
| Echo.client (input, effects), Hud.client | [proto] | 1 |
| Inventory (unique item ids, capacity 150, lock/favorite) | todo | 2.1 |
| PetRules (3→10 slots, capped stat stacking, XP, evolve 20/50) | todo | 2.2–2.4 |
| EggRules (rarity table, Secret roll, pity 200) | todo | 2.3 |
| Crafting / Essence (Golden, Rainbow, recycle) | todo | 2.4 |
| Collection index, Modules, Zones, Mastery, Contracts, Loadouts | todo | 2.5–2.11 |
| Trade, Listing, Negotiation, Draft, Ops | todo | 3–5 |

## 5. Data schemas
**Profile v2** (one DataStore key per player, `User_<UserId>`):
```
v=2, lock={job, t}                 session lock (server JobId + os.time)
shards, essence                    whole numbers, capped
levels {Range, Strength}           scanner upgrades
discovered {relicId -> count}      personally found ONLY (never from trades)   [was "found" in v1]
everOwned {defId -> true}
items {itemId -> Item}             unique pets/relics/modules
stacks {materialId -> qty}         stackable materials
equipped {itemId...}  slots=3      pet slots, max 10
loadouts [{itemId...}]  3 → 5
pity {legendary=n}
zones {zoneId -> true}, mastery {zoneId -> xp}
contracts [{id, progress, grantId}] max 3
appliedOps {opId -> true}          idempotency ledger for trades/purchases (pruned)
settings {...}
```
**Item:** `id` (GUID from server), `def`, `kind` (pet/relic/module), `variant` (normal/golden/rainbow), `level`, `xp`, `locked`, `favorite`, `origin` {how, zone, t}, `rev` (bumped on every change).
**Trading records** (Phase 3+, separate keys): Listing {listingId, itemId, sellerId, rev, status, expiresAt}; Negotiation {id, listingId, participants, rev, status, actor, expiresAt, proposals}; Op {opId, actor, type, payloadHash, state, result}.
Migration v1→v2: `found` → `discovered`; each owned companion becomes a pet item; `equipped` → `equipped[1]`.

## 6. Dependency order
Profile v2 + session lock → Inventory → Pets (starter companions as pets) → Eggs → Pet XP/evolution → Essence/Crafting → Collection index → Modules → Forest zone + zone unlock → Volcanic zone → Mastery → Contracts → Loadouts → (fun check + real save test on a published place) → Trading.

## 7. Phase 1 plan — status
Phase 1 acceptance ("join, scan, discover, collect, earn, upgrade and notice it") is **met by the existing prototype** [proto]. Remaining Phase 1 gaps:
1. **Session lock** (spec §43) — done in this branch (see `SaveData.Claim` / `SaveData.Owns`).
2. **Sounds** (spec §41) — needs free, licensed audio. [rec] I search the Creator Store for free Roblox-uploaded sounds, record provenance in `design/ASSETS.md`, and you approve the list before import.
3. **Pulse wave polish** (spec §3: cyan, distortion, strong-signal emphasis) — client-only visuals.
4. **Onboarding hints** (spec §37: first pulse, first collect, first upgrade) — small, contextual.
5. **Real save test** — needs the place published (private). Your decision.

## 8. Prototype balance (kept as-is in `EchoConfig.luau`)
Pulse radius 14, strength 1, cooldown 1.2 s, reveal 8 s, reach 12. Relics: Ember 5/1/50, Tide 12/1/28, Moon 40/2/14, Storm 120/3/6, Echo Heart 400/4/2 (shards/hardness/weight). Range +5 ×5 levels, cost 15 ×1.6. Strength +1 ×2 levels, cost 60 ×3. Glowmoth 50 (Tide) range ×1.3, Rockmole 150 (Moon) +1 strength, Chimebat 300 (Storm) cooldown ×0.6. Echo Heart = max Strength + Rockmole.

## 9. PULSE security and collect logic [proto]
- Server reads the character position itself; client only sends "pulse" or a node id (max 16 chars).
- Cooldown is checked on the server against `os.clock()`.
- Reveals are per player, with an expiry. Collect needs: node exists, revealed for *this* player, not expired, within reach, hardness ≤ strength.
- Node id is unique per spawn and is also the grant id, so a node pays once; it is removed from `nodes` before respawn, so two players can't both collect it.
- Speed check every 0.25 s; an impossible move blocks actions for 10 s. Token buckets: Pulse 3/s, Collect 10/s, Shop 4/s.
- Relic states: Hidden (per player) → Revealed (per player, timed) → Collected (removed) → Awaiting respawn (8 s timer) → new node with a new id.

**Deviation to decide:** the spec says strength gates the *reveal*. The prototype reveals every relic in range and blocks the *collect* with "Too hard!". [rec] Keep the prototype: seeing a relic you can't crack yet is a clear goal and sells the Strength upgrade.

## 10. UI layout
Now: shard counter (top centre), UPGRADES / COMPANIONS tabs (left), PULSE button (bottom right), popups at the relic.
Phase 2 adds: a bottom-left icon bar (Inventory, Pets, Eggs, Index, Contracts), a pet slot strip above the PULSE button, and a zone banner. One panel open at a time; scale-based sizes; text labels plus icons (not colour alone).

## 11. Expected playable behaviour (Phase 1)
Spawn in the cavern → press E/X/button → cyan ring → relics in range appear outlined for 8 s → walk close → auto-collect, "+N" popup → shards rise → buy Range → ring visibly bigger → find a Moon Pearl → "Too hard!" → buy Strength → collect it → unlock Rockmole.

## 12. Phase 1 tests
Lune: pulse range and cooldown, reveal expiry, reach, hardness, single payout per node, upgrade costs and caps, companion unlock/swap, weighted pick, layout, speed check, rate buckets, save validation, session lock.
Studio (MCP): collect loop, too-hard stays, respawn count, forged collect rejected, upgrade effect, teleport refused, spam limited.
Not yet: real DataStore, phone performance, panel clicks by hand, sounds.

## 13. Provisional values to playtest
Respawn 8 s; reveal 8 s; cooldown 1.2 s; reach 12; upgrade cost curves; relic values; speed limit 20 + 6 slack; flag 10 s; lock expiry 300 s; inventory 150; pet slots 3→10; pity 200; Secret 1/25 000; Secret luck cap 2×; egg prices (not set yet); zone unlock costs (not set yet); mastery 20 levels; draft and negotiation limits (Phase 4).

## 13b. Phase 2 status (2026-12-11)
All Phase 2 milestones are built on `echo-hunters/blueprint-phase2`, unit-tested (63 Lune tests) and checked in Studio via MCP with a playing bot and forged requests.
| Step | What shipped | Deviation / note |
|---|---|---|
| 2.1 | Unique pet items (GUID), capacity 150, lock/favourite, save v2 + v1 migration | `found` kept as the name for "discovered" |
| 2.2 | Shop pets, 3 slots, capped stacking, pets follow players (client-drawn) | |
| 2.3 | Cavern Egg 100 Shards, 50/30/15/4.5/0.5, Secret 1/25 000 first, pity 200, triple after 25, odds shown | No luck boosts yet, so no luck cap needed yet; no auto hatch |
| 2.4 | Pet XP from collects, evolve 20/50, Essence, recycle, Golden/Rainbow craft | Craft/recycle rows pick the lowest-level unprotected copies and say so; locking a pet keeps it out (no per-item picker yet) |
| 2.5 | INDEX: discovered relics, pets owned now / before | |
| 2.6 | Modules Wide Band / Deep Probe / Resonator, Lv 1-5, one active | Modules are account-bound, not tradeable items yet |
| 2.7 | Enchanted Forest, unlock 1000 + Storm Core, Echo Trees x1.5 | Moved ahead of 2.6 ("more levels" first) |
| 2.8 | Volcanic Depths, unlock 15000 + Fae Bloom, heat vents x0.6, 5 s reveals | |
| 2.9 | Mastery per zone, 20 levels, +1% Shards/level | |
| 2.10 | 3 contracts (collect / earn / find rarity), claim once | |
| 2.11 | Pet slots 4-10 for Shards, 3 loadouts with exact ids | |
Decided: keep "reveal everything, Too hard! on collect" (owner OK 2026-12-11).
Still open: real DataStore test (place must be published), sounds, phone check, zone eggs, auto hatch, Phase 3+ trading.

## 14. Roadmap
**Phase 2 milestones** (each = branch, tests, Studio check, Telegram report; you check the starred ones by hand):
- 2.1 Profile v2 + migration + Inventory (unique ids, capacity, lock/favorite)
- 2.2 Pets: starter companions become Shard-bought pets, 3 slots, capped stacking, follow visuals ★
- 2.3 Shard eggs: table 50/30/15/4.5/0.5, Secret 1/25 000 rolled first, Legendary pity 200, single/triple hatch, odds shown ★
- 2.4 Pet XP from collecting, evolve at 20/50, Essence, Golden/Rainbow crafting, recycle (protected items never consumed)
- 2.5 Collection index (discovered vs owned vs ever-owned)
- 2.6 Modules (1 slot, 5 levels)
- 2.7 Enchanted Forest + zone unlocks ★
- 2.8 Volcanic Depths ★
- 2.9 Zone mastery (20 levels), 2.10 Contracts (3 active), 2.11 Loadouts

**Gate before Phase 3:** you confirm Phase 2 is fun, and the place is published privately so real saving and the session lock are proven.

**Phases 3–5 (trading):** escrow design. Both items first move into a durable trade record. Each profile then applies the trade by op id, which is idempotent because applied ids are recorded in `appliedOps`. A crash at any step can then be finished or rolled back from the record. No claim of cross-key atomicity. Built and tested only after the gate.

**Monetization:** none until Phase 6. Any Robux random item needs PolicyService checks and shown odds; cosmetics first.
