# Echo Hunters: Production Framework (progress tracker)

v1.0 created 2026-12-14; **v2.0 World & Pet Redesign added 2026-12-15**. All files here are proposals or evidence; **no game files in `src/` were changed.** Labels in the v2.0 docs: [OWNER] decided · [PROPOSED] my detail · [VERIFIED] checked in code/Studio · [OPEN] unknown.

## v2.0 deliverables (World 1 "The Lost Realms")
| Document | State |
|---|---|
| [WORLD_ARCHITECTURE_V2](WORLD_ARCHITECTURE_V2.md) | ✅ one streamed place, gates, authority, performance plan |
| [WORLD_MAP_AND_LAYOUT](WORLD_MAP_AND_LAYOUT.md) + [`evidence/world_v2/`](evidence/world_v2/) | ✅ isolated blockout (840 parts) in the unsaved test place, 10 screenshots |
| [EXPLORER_PLAZA_DESIGN](EXPLORER_PLAZA_DESIGN.md) | ✅ blockout · art pass not started |
| [WORLD_1_ZONE_SPECIFICATIONS](WORLD_1_ZONE_SPECIFICATIONS.md) | ✅ · prices/values ⏳ economy pass (D5) |
| [WORLD_1_PET_COLLECTION](WORLD_1_PET_COLLECTION.md) | ✅ 30-pet index · 5 rendered · stats ⏳ (D6) |
| [EGG_DESIGN_SPECIFICATION](EGG_DESIGN_SPECIFICATION.md) | ✅ 6 eggs, odds maths, hatch beats |
| [PET_VISUAL_STANDARD](PET_VISUAL_STANDARD.md) + [`evidence/pets_v2_meadow/`](evidence/pets_v2_meadow/) | ✅ Meadow 5 concepts · ⏳ approval P7 |
| [WORLD_MIGRATION_PLAN](WORLD_MIGRATION_PLAN.md) | ✅ save-safe plan (not implemented) |
| [TAP_SIM_STYLE_REFERENCE](TAP_SIM_STYLE_REFERENCE.md) + [`evidence/pets_v3_meadow/`](evidence/pets_v3_meadow/) | ✅ owner reference analysed; pets v3 rendered; menu plan; world screenshot request |
| [PRODUCTION_ROADMAP](PRODUCTION_ROADMAP.md) | ✅ V2 track added |
| [HUMAN_APPROVAL_REGISTER](HUMAN_APPROVAL_REGISTER.md) | ⏳ P7, D1–D10 pending |

Reproducible builders:
- [`pipeline/world_v2_blockout.luau`](pipeline/world_v2_blockout.luau): Studio blockout.
- [`pipeline/meadow_pets_v2.py`](pipeline/meadow_pets_v2.py): Blender pets.

**Not done / blocked:**
- Visual benchmark (V2-5): needs approved pets + import path A6.
- Valid frame-time numbers: Studio must be in the foreground.
- Pet GLB export: Blender crashed during export on 2026-12-15; autosave backed up to `C:\Rdev\Backups\Blender_session_autosave_20261215_1106.blend`.

## v1.0 deliverables
| # | Document | State |
|---|---|---|
| 1 | [TOOL_CAPABILITY_REPORT](TOOL_CAPABILITY_REPORT.md) | ✅ complete |
| 2 | [BLENDER_ROBLOX_PIPELINE](BLENDER_ROBLOX_PIPELINE.md) + [`pipeline/`](pipeline/) scripts | ✅ Blender side + no-upload Roblox preview verified · ⛔ Importer step blocked on approval (A6) |
| 3 | [CRYSTAL_FOX_QUALITY_REVIEW](CRYSTAL_FOX_QUALITY_REVIEW.md) | ✅ complete |
| 4 | [COMPETITOR_DEEP_RESEARCH](COMPETITOR_DEEP_RESEARCH.md) | 🟡 written-source pass done · ⛔ footage analysis blocked (no video tool) |
| 5 | [COMPETITOR_COMPARISON_MATRIX](COMPETITOR_COMPARISON_MATRIX.md) | 🟡 low-confidence competitor scores until footage |
| 6 | [GAMEPLAY_RHYTHM_ANALYSIS](GAMEPLAY_RHYTHM_ANALYSIS.md) | 🟡 unmeasured timings |
| 7 | [ROBLOX_AI_STUDIO_SKILLS_PLAN](ROBLOX_AI_STUDIO_SKILLS_PLAN.md) | ✅ proposal · ⏳ install pending (A7) |
| 8 | [CURRENT_GAME_VISUAL_AUDIT](CURRENT_GAME_VISUAL_AUDIT.md) | ✅ live audit · 🟡 mobile, hatch and windows not re-verified |
| 9 | [ECHO_HUNTERS_ART_DIRECTION](ECHO_HUNTERS_ART_DIRECTION.md) | ⏳ proposal, pending (A1) |
| 10 | [GAME_FEEL_SPECIFICATION](GAME_FEEL_SPECIFICATION.md) | ✅ proposed targets |
| 11 | [TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md) | ✅ draft (mobile numbers to confirm) |
| 12 | [ASSET_REWORK_BACKLOG](ASSET_REWORK_BACKLOG.md) | ✅ |
| 13 | [VERTICAL_SLICE_PLAN](VERTICAL_SLICE_PLAN.md) | ⏳ pending (A9) |
| 14 | [QUALITY_ACCEPTANCE_CRITERIA](QUALITY_ACCEPTANCE_CRITERIA.md) | ✅ |
| 15 | [PRODUCTION_ROADMAP](PRODUCTION_ROADMAP.md) | ✅ proposal |
| 16 | [HUMAN_APPROVAL_REGISTER](HUMAN_APPROVAL_REGISTER.md) | ⏳ decisions pending (P1 approved) |
| 17 | [PET_DESIGN_DIRECTION](PET_DESIGN_DIRECTION.md) + [`evidence/pets_blocky/`](evidence/pets_blocky/) | ⏳ 3 concept variations, pending P2 |

## Evidence
- [`evidence/audit/`](evidence/audit/): 12 in-game screenshots (isolated Studio test place).
- [`evidence/import/`](evidence/import/): 5 screenshots of the fox rebuilt in Roblox via EditableMesh, including a 120-copy crowd.
- [`evidence/blender/`](evidence/blender/): fox renders, original vs optimised.
- Full Blender test files (outside the repo): `C:\Rdev\Blender_MCP_Test\` and `…\optimized\`.

## Blocked / waiting
- Importer and asset upload: approval A6.
- Competitor timing and feel measurement: needs footage or a video-capable tool.
- Mobile performance: needs a real device and MicroProfiler (simulator checks layout only).
- Sounds: approval A5.

## Evidence (v2.0)
- [`evidence/pets_v2_meadow/`](evidence/pets_v2_meadow/):
  - lineups (front, ¾, side, rear)
  - per-pet close-ups + `SHEET_meadow_closeups.png`
  - idle/follow with a player
  - 10 pets at the real Roblox camera
- [`evidence/world_v2/`](evidence/world_v2/): map overview + a walk from spawn to the Celestial islands (01–09).
