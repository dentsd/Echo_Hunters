# Asset Rework Backlog (prioritised; nothing started)

**Priority** = impact on how the game looks and feels ÷ effort, using audit evidence.
- S/M/L = about 1 / 2–3 / 5+ sessions.
- "Approval" = needs an owner decision before work starts.

| # | Item | Audit evidence | Fix | Effort | Approval |
|---|---|---|---|---|---|
| 1 | **Lighting presets** (hub midnight, black zones, Neon blowout) | `02`, `06`, `10`, `11` | Dusk ambient, floor ≥ 25% value, bloom intensity ≤ 0.4 / high threshold, per-zone fog colour | S | Yes (dusk vs night) |
| 2 | **Portal placement and look** (white disc hides every landmark) | `06`, `10`, `11` | Move the return portal beside the arrival view; replace the Neon disc with Glass + emissive rim + swirl particles | S | No (layout) |
| 3 | **Hide other zones from the hub sky** | `02`, `04` | Move zones further out / below, fog, or stream them out | S | No |
| 4 | **Collect juice** (no burst, number, sound) | `08`, game-feel gap | Pickup flight + trail + "+N" + counter punch | M | Sounds: yes (licensing) |
| 5 | **Golden pet Sparkles flood** | `08` | Replace with a gold sheen + ≤ 6 small particles | S | No |
| 6 | **Pet formation overlapping the player** | `07`, `08` | Wider arc behind and beside; slot spacing by pet size | S | No |
| 7 | **Pet species silhouettes** (all same blob) | `07` | Blender remodel, 1 crystal feature each, greyscale line-up test; start with the 3 starter-zone species | L | Yes (art direction) |
| 8 | **PULSE scanner model** | `07` | Blender model ×3 tiers, lens + rings | M | Yes (art direction) |
| 9 | **Hub stations** (pot, ball, bench, table) | `03`, `04` | Blender machines with idle motion; label spacing fix | L | Yes |
| 10 | **Echo Spire landmark** (plain neon block) | `05` | Crystal-and-brass tower using the Shard rule | M | Yes |
| 11 | **Egg station + egg model** | `10`, `11` | Physical egg on a cradle; reduce the orb glow | M | Yes |
| 12 | **Hatch sequence** | v1.3 | Spec in [GAME_FEEL_SPECIFICATION](GAME_FEEL_SPECIFICATION.md) | M | Sounds: yes |
| 13 | **Relic signal beam** (static cylinder) | `09` | Rising beam with motion + approach reveal | S | No |
| 14 | **HUD number formatting** (`1000000`) | `10` | 1.0M style abbreviations | S | No |
| 15 | **Pinned next-goal line in HUD** | research P1 | One line under the currency pill + world pointer | M | **Yes (UI structure)** |
| 16 | **Dynamic light count (72)** | perf | ≤ 12 per zone in view | S | No |
| 17 | **Zone environment passes** (Cavern → Forest → Volcanic) | `06`, `10`, `11` | Composition, paths, landmark reveal, props in instanced sets | L each | Yes |
| 18 | **UI icon set + motion module** | audit UI | Icons on every button; shared tween presets | M | Yes (style) |
| 19 | **Audio identity** | no sound | Licensed or self-made chimes/clicks/whoosh | M | **Yes (licensing/cost)** |
| 20 | **Mobile pass** | not tested | Device simulator + real device profiling | M | No |

**Never in scope:** Shard models, economy numbers, odds/pity, server rules, DataStore format.

**Suggested first batch (no art-direction dependency, mostly owner-free):** 2, 3, 5, 6, 13, 14, 16, then 1 after the dusk/night decision.
