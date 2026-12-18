# Production Roadmap (proposal)

## v2.0 World & Pet Redesign track (2026-12-15; supersedes stages 3 and 5 below for world/pets)
| Step | Content | Gate to enter | State |
|---|---|---|---|
| V2-1 | Architecture, world map, isolated blockout ([WORLD_ARCHITECTURE_V2](WORLD_ARCHITECTURE_V2.md)) | — | ✅ blockout in the test place; docs |
| V2-2 | Meadow Egg pets: 5 concepts ([PET_VISUAL_STANDARD](PET_VISUAL_STANDARD.md)) | — | ✅ concepts · ⏳ owner approval P7 |
| V2-3 | Meadow pet polish: merge to ≤ 3 meshes + atlas, Golden/Rainbow, blink/bob test, in-Roblox preview (EditableMesh, no upload) | P7 | not started |
| V2-4 | Economy pass: zone prices, new node values, pet stats for 30 pets, mastery/contract scales (simulation, like v1–v7) | D5, D6 | not started |
| V2-5 | Visual benchmark: Plaza main path + Meadow entrance + farm + Meadow Egg station + 5 pets + Shards + one gate + feedback + lighting | P7, A5 (sound) or silent, A6 (mesh import) | **blocked**: approved pets and the import path needed |
| V2-6 | Code migration steps 1–5 ([WORLD_MIGRATION_PLAN](WORLD_MIGRATION_PLAN.md) §4), tests first | D1, V2-4 | not started |
| V2-7 | Quality verification: frame time in the foreground with the MicroProfiler, 10-pet test in Roblox, UI scaling, before/after | V2-5 | not started |
| V2-8 | **Approval gate**: owner reviews the blockout + pets + benchmark; nothing merges before it | V2-7 | — |
| V2-9 | Remaining 5 zones + 25 pets in batches of one egg (5 pets) each, each batch reviewed | V2-8 | — |

## Earlier stages (v1.0 framework)
| Stage | Content | Gate to enter | Rough size |
|---|---|---|---|
| **0. Framework** (this pass) | Audit, pipeline, research, specs, standards | — | done, pending approval |
| 1. Quick wins | Backlog items 2, 3, 5, 6, 13, 14, 16 (+1 after the dusk decision); merged via a normal reviewed commit | Owner OK on the backlog | 2–3 sessions |
| 2. Skills | Write S1, S2, S6; test each on a real task | Skills plan approved | 1–2 sessions |
| 3. Vertical slice | [VERTICAL_SLICE_PLAN](VERTICAL_SLICE_PLAN.md) | Art direction + sound + import path approved | 6–10 sessions |
| 4. Slice review | Owner playthrough, revisions | Slice complete | 1–2 sessions |
| 5. Rollout | Apply the approved look zone by zone: Cavern → hub → Forest → Volcanic; pets in families | Slice ≥ 7 accepted | multi-week |
| 6. Footage research | Competitor timing measurement, then retune the feel spec | Owner provides recordings or a video-capable session | 1 session |
| 7. Real-save + mobile validation | Private publish by the owner, DataStore test, device profiling | Owner publishes | — |

Session counts are estimates from this pass's pace, not commitments.
