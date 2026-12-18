# Technical Asset Standards (draft)

**Basis:**
- Roblox docs, labelled [D]. Hard limit: 20k triangles per mesh; instancing of identical mesh + texture; ≤512² textures for most props.
- This pass's measurements, labelled [V]. The fox: 3,356 triangles, 1 texture, 3 parts; 120 copies cost nothing measurable on desktop.
- Design reasoning, labelled [P]. Every [P] budget gets confirmed or revised by the mobile profiling in the vertical slice.

## 1. Worst-case visibility model [P]
- Server size: **12 players assumed** (owner to confirm at publish).
- Pets visible:
  - own: up to 10
  - others: up to 10 each, but beyond 60 studs others' pets render at reduced update rate, and beyond 150 studs they are hidden.
  - Typical: ~10 own + ~30 others = 40 detailed pets. Worst case (crowd at an egg): 120.
- **Draw calls matter more than triangles** [D]. One mesh + one texture per species makes all copies of that species one draw call. A species with 5 materials costs 5 per copy group.

## 2. Category budgets [P unless marked]
Pet style is Blocky Collectible ([PET_DESIGN_DIRECTION](PET_DESIGN_DIRECTION.md)). Measured concept blockouts:
- **Common:** 3.0–3.9k triangles; **legendary:** 5.7–6.3k. Most of that is 4-segment bevels.
- Production target: 2-segment bevels, faces UV-mapped onto the head (no decal planes), one palette + face atlas per family.
| Category | Tris (total model) | MeshParts | Textures | Size (studs) | Pivot | Animation |
|---|---|---|---|---|---|---|
| Common pet | 1.5k–3.5k (fox: 3.4k [V]) | ≤ 3 (body/head/tail-or-wings) | 1 palette ≤ 64² shared across the species family | height 2.5–3.5 | ground centre; joints at neck/tail | procedural bob/breathe/tilt (no rig) |
| Rare pet | ≤ 4.5k | ≤ 4 | 1 palette + optional 128² detail | 3–4 | same | + one secondary motion (ears/tail) |
| Legendary pet | ≤ 6k | ≤ 5 | ≤ 256² + emissive mask | 3.5–4.5 | same | + aura VFX (≤ 20 particles) |
| Secret pet | ≤ 8k | ≤ 6 | ≤ 256² + emissive | 4–5 | same | unique idle |
| Golden/Rainbow variant | same mesh (instancing) | same | variant texture/tint only, **no** extra particles beyond 6 | — | — | — |
| Scanner (per tier) | ≤ 2k | ≤ 3 (body, lens, rings) | 1 ≤ 128² | fits hand, tip at +Z end | grip | tip light, ring spin |
| Egg (model) | ≤ 1.5k | 1–2 | 1 ≤ 128² | 3–4 | base | shake (procedural) |
| Egg station | ≤ 8k | ≤ 8 | ≤ 2 × 256² | 10–14 wide | base centre | idle crystal pulse |
| Relic | ≤ 3k | ≤ 3 | ≤ 128² + emissive | 2–3 | centre | slow spin |
| Shard (node) | **existing, preserved** | — | — | — | — | — |
| Prop (small, repeated) | ≤ 500 | 1 | shared zone atlas | — | base | none |
| Prop (hero/landmark) | ≤ 15k (per mesh < 20k [D]) | ≤ 10 | ≤ 2 × 512² | landmark readable at 100 studs | base | optional idle |
| Building/machine | ≤ 10k | ≤ 8 | ≤ 2 × 256² | — | base | 1 idle loop |
| UI icon | — | — | 128² (≤ 256² for hero) PNG, 2-colour style | 44 pt min touch | — | — |
| Particle texture | — | — | ≤ 128², shared sheet | — | — | ≤ 0.6 s life typical |

**Naming:**
- Meshes: `<Category>_<Name>_<Part>` (`Pet_CrystalFox_Head`).
- Textures: `T_<Name>_<Map>`.
- Materials: `M_<Name>`.

Blender scenes are one per asset.

## 3. Optimisation rules
- Decimate only large smooth surfaces; parts < ~300 triangles stay as they are [V].
- Identical meshes are uploaded **once** and copied in Studio [D].
- RenderFidelity **Automatic** for pets and props; CollisionFidelity **Box** and `CanCollide/CanQuery/CanTouch = false` for cosmetic pets and VFX [D].
- `CastShadow = false` on small pets and particles [P].
- No legacy `Sparkles` or `Fire`. Use ParticleEmitters with capped Rate [V: audit `08`].
- Dynamic lights: ≤ 12 per zone in view; shards keep theirs (preserved) but zone decoration lights go [P]. Today: 72 in the world [V].
- StreamingEnabled with zones as separate stream units, so only the current zone loads in detail [P].

## 4. Performance validation (every visual milestone)
| Metric | Target | How |
|---|---|---|
| Desktop frame time | p95 ≤ 18 ms with 120 pets | RenderStepped sampling (method in [CURRENT_GAME_VISUAL_AUDIT](CURRENT_GAME_VISUAL_AUDIT.md)) [V method] |
| Mobile frame time | ≥ 30 FPS sustained on a mid-range phone | **Real device** + MicroProfiler (`rbx-perf-profiling`). The device simulator checks layout, not GPU speed [P] |
| Client memory | no growth over 10 min of play | Stats / scene analysis [P] |
| Instance count per zone | tracked per release; no regression > 10% without a reason | `rbx-scene-analysis` [P] |
| Particles | ≤ 300 active | debug counter [P] |

## 5. Import validation
Follow the checklist in [BLENDER_ROBLOX_PIPELINE](BLENDER_ROBLOX_PIPELINE.md) §5.
