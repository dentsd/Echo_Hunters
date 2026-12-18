# Vertical Slice Plan: "Crystal Cavern, first 3 minutes" (proposal; do not start before approval)

## Goal
Prove that the AI-assisted pipeline can reach **7/10 (polished commercial Roblox)** on a small, complete piece of Echo Hunters. It also sets the reference look every later asset is checked against.

## Scope (exactly)
| Item | Content | Source |
|---|---|---|
| Environment | One Cavern section (~80 × 80 studs): arrival spot facing the Great Crystal landmark, a path, 2 shard clusters, 1 relic spot, egg station corner | Rework of the existing Cavern area, in an isolated test place |
| PULSE scanner | Starter tier, Blender model, lens + 1 ring, tip light | New |
| Companion pet | One polished pet (crystal fox successor or EchoPup redesign) + Golden variant | New |
| Egg station | Physical CavernEgg on a cradle with crystal growth | New |
| Shard interaction | Existing shards (unchanged models) + new reveal/attract/collect feedback | Feel spec |
| Relic discovery | Rising beam, approach reveal, hold-collect presentation | Feel spec |
| UI | HUD currency pill with punch/count-up, PULSE button with cooldown sweep, pinned next-goal line (if approved), hatch overlay | Feel spec |
| Sound | PULSE whoosh, shard chimes ×3 rarities, relic swell, hatch crack/burst, UI click | **Needs licensing approval** |
| VFX | Pulse rings, pickup trail + sparks, hatch burst, relic beam | Feel spec |
| Lighting | Cavern dusk preset (readable floor, teal fog, low bloom) | Art direction A |

**Out of scope:** other zones, economy changes, new mechanics, DataStore changes, publishing.

## Dependencies
1. Art direction approved (A/B/C).
2. Sound sourcing approved: free licensed library, self-made, or Roblox Creator Store audio checked for licence. **No purchase without approval.**
3. Import path approved for the slice's meshes: owner-run Importer test (Upload OFF), or Open Cloud upload with a key the owner creates.
4. Skills S1, S2 and S6 written (see [ROBLOX_AI_STUDIO_SKILLS_PLAN](ROBLOX_AI_STUDIO_SKILLS_PLAN.md)).

## Implementation sequence
1. Lighting preset + portal relocation in the test place (fast win; shows direction).
2. Scanner (Blender → preview → review loop).
3. Pet + Golden variant.
4. Egg + station.
5. Feel layer: shared `Motion` module, pulse/reveal/collect, relic, hatch (client-only cosmetics; server untouched).
6. Audio layer (after approval).
7. Environment dressing + landmark reveal.
8. Performance pass + mobile check.
9. Owner review session: a recorded playthrough + screenshots.

Each step passes the gates in [QUALITY_ACCEPTANCE_CRITERIA](QUALITY_ACCEPTANCE_CRITERIA.md).

## Testing
- **Visual:** the review skill at each asset; a side-by-side with today's audit screenshots.
- **Feel:** timing log vs the spec; latency at 0/150/300 ms.
- **Performance:**
  - 120-pet crowd
  - desktop p95 ≤ 18 ms
  - mobile ≥ 30 FPS on a real device (owner's phone, if available)
- **Regression:** Lune tests (82 today); Studio console clean; server-authority review of any remote changes (expected: none).

## Acceptance
- The owner rates the slice ≥ 7, or names what's missing.
- All items in scope are present.
- Budgets are met.
- No gameplay or server changes.

## Approval needed before start
Art direction · sound sourcing · import path · start of slice work.
