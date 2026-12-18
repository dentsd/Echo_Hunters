# Competitor Research: Roblox Simulators

Researched 2026-12-14. **This is a first pass with a hard limit: no video inspection was available** (see [TOOL_CAPABILITY_REPORT](TOOL_CAPABILITY_REPORT.md)). Nothing in this document was measured from footage. Every claim carries one of these labels:

- **[S] Sourced:** written in a cited page (quoted or closely paraphrased).
- **[I] Inference:** my technical or design reasoning, built on [S] items.
- **[M] Unverified memory:** general genre knowledge from training data. It may be outdated or wrong, so treat it as a lead to check, never as fact.
- **[J] Subjective judgement.**

## 1. Sources used
| # | Source | Date | What it gave |
|---|---|---|---|
| 1 | roblox.com/games/8737899170 (Pet Simulator 99 page) | read 2026-12-14 | Name "🎄 [RNG] Pet Simulator 99! 🎲", BIG Games Pets, "3,000+ pets" |
| 2 | roblox.com/games/6284583030 (Pet Simulator X page) | read 2026-12-14 | Loop wording: "Earn coins! Open eggs! Collect pets! Enchant and upgrade! Unlock worlds! Trade pets!", "1,000+ pets" |
| 3 | biggames.io/post/pet-simulator-99-update-7 | 2024-03-16 | Secret pets from any egg; shiny chance rises with repeat hatches; "buy button on screen for next area"; footer stats 2.8B+ visits / 2.26M favourites / 72,813 active **(snapshot, not retention)** |
| 4 | biggames.io/post/pet-simulator-99-update-61 | 2025-05-24 | Eggs transform into Golden/Rainbow/Shiny; "Added a Hotbar", "better starting tutorial", "quests on the main interface on the right side", "icons to the screen buttons" |
| 5 | holdtoreset.com update list (fan-run) | to 2026-07 | PS99 update cadence; e.g. Update 85 "3 New Tiers of Eggs" |
| 6 | allthings.how Tap Simulator REBORN guide | updated 2026-10-19 | Step-by-step quest-driven early game, egg odds, auto-clicker / auto-rebirth upgrades, "animated yellow hand" pointer |
| 7 | pockettactics.com tap simulator guide | updated 2026-01-29 | Pets are tap multipliers; contradicts #6 on whether pets survive rebirth |
| 8 | roblox.com/games/9498006165 | read 2026-12-14 | "Tapping Simulator!" by Zood Studios, so **not** the same game as Tap Simulator REBORN |
| 9 | game.guide / robloxden (Magnet Simulator) | — | Original Magnet Simulator by serverModule, released 2019-07-17, described elsewhere as "defunct" |
| 10 | roblox.com/games/8592863835 (Magnet Simulator 2) | read 2026-12-14 | Page returned "Error occurred", so **not confirmed** |
| 11 | DevForum threads on pet-follow performance | various | Single client loop, distance culling and moving root parts beat per-pet connections (anecdotal) |
| 12 | create.roblox.com docs (specs, importer, SurfaceAppearance, performance) | read 2026-12-14 | Technical facts; see [BLENDER_ROBLOX_PIPELINE](BLENDER_ROBLOX_PIPELINE.md) §1 |

Identity issues found:
- "Legacy Tap Simulator" could not be pinned to one experience. Several unrelated "Tap/Tapping Simulator" games exist. One listing claiming BIG Games assets is a fan project.
- "Tap Simulator REBORN" exists; source 6 covers it.
- The original Magnet Simulator is not live; source 9 calls it "defunct".

## 2. Per-game findings

### Pet Simulator 99 (BIG Games): primary reference
- **Loop:** pets that "help you get RICH", 3,000+ pets [S1]. Eggs can transform into Golden/Rainbow/Shiny [S4]. Shiny chance rises with repeat hatches [S3]. Secret pets can come from any egg once unlocked [S3].
- **UX direction from their own patch notes:**
  - "buy button on screen for next area" [S3]
  - hotbar, better tutorial, quests pinned on the right, icons on screen buttons [S4]

  [I] Even the market leader keeps moving goals *into the main HUD* and making the next purchase one click away. Echo Hunters' Goals menu is a separate window, the opposite direction.
- **Cadence:** a new numbered update roughly weekly to fortnightly through 2024–2026 [S5, by count]. [I] This supports CLAUDE.md's weekly live-ops hypothesis.
- **Visual identity** [M]:
  - bright saturated daylight worlds
  - very rounded, low-detail pets with big heads and tiny bodies
  - thick outlined UI with chunky fonts
  - large floating currency numbers
  - strong rarity colour coding
  - many on-screen pets at once

  **To verify with footage.**
- **Game feel** [M]: coins and breakables burst on hit, with an arc-and-magnet pickup into the player and a counter that ticks up. Egg hatch is a full-screen moment with the egg shaking, cracking and a rarity-coloured reveal. **Timing unmeasured.**

### Pet Simulator X (BIG Games): predecessor
- Loop: "Earn coins! Open eggs! Collect pets! Enchant and upgrade! Unlock worlds! Trade pets!" [S2].
- Early areas had escalating unlock costs (an older guide quotes Forest 10k, Beach 75k, Mine 400k; **dated, unverified**).
- Advice in community guides: don't rush to the next area; check pet strength first. [I] The pacing is gated by pet power, not just currency.

### Magnet Simulator (original, serverModule, 2019)
- Collect coins with a magnet, upgrade the magnet, convert to cash [S9]. Described as defunct.
- [I] This is the clearest ancestor of Echo Hunters' **reveal → magnet collect** action. Its legacy: the satisfaction of *pulling* many small items toward you.

### Magnet Simulator 2
- The official page failed to load [S10]. Guides describe "collect, sell, repeat", magnet upgrades, pets that help collect, and a Volcanic Island world [search snippets only, low confidence].
- **Needs a working source before any design use.**

### Tap Simulator REBORN (and the "Tapping Simulator" family)
Early-game script [S6], the most concrete onboarding evidence found:
1. Tap 5 times to get a starter egg.
2. Pick Dog/Cat/Bunny and name it.
3. Reach 100 coins to buy a Basic Egg.
4. Equip, then hatch again.
5. First rebirth costs ~600–1.15k coins; gems buy upgrades (Auto Clicker 20 gems, Auto Rebirth 10).
6. Equip 4 Spotted pets ("Equip Best").
7. Reach 700 power to break the first bridge.

Other details:
- Basic Egg odds: Doggy 55%, Kitty 35%, Bunny 10% [S6].
- A quest bar sits at the top, and "an animated yellow hand" points at buttons [S6].

[I] The quest bar gives one next action at all times, and a pointer resolves "where do I click". Automation (auto-clicker) is an early reward, not a late one.

## 3. Cross-game principles (with evidence strength)
| # | Principle | Strength | Echo Hunters today |
|---|---|---|---|
| P1 | **One visible next step at all times** (quest bar, pointer hand, next-area buy button) | [S3][S4][S6] | Tutorial card for 3 steps, then goals hide in a menu |
| P2 | **First reward within seconds** (5 taps to a starter egg) | [S6] | First PULSE reveals shards immediately; starter pet after the tutorial. Comparable, but the reward is invisible until revealed. |
| P3 | **Automation is a reward early**, not a late-game unlock | [S6] | AutoPickup costs 15, AutoPulse 75 in the tree. Already early. |
| P4 | **Transformations of eggs/pets** (Golden/Rainbow/Shiny) give repeat hatching a second goal | [S3][S4] | Golden/Rainbow machines exist; no Shiny |
| P5 | **Power gates, not just price gates**, for new areas | [S6] (700 power bridge), [S-guide PSX] | Zones gated by Shards + node; Strength gates hard relics. Already aligned. |
| P6 | **Big, readable reward feedback** (numbers, bursts, sound) | [M], needs footage | Weak: 1 particle emitter, no sound |
| P7 | **Pets are the visual hero**: many, large, distinct | [S1] (3,000+) + [M] | Pets small and same-silhouette |
| P8 | **Frequent content cadence** | [S5] | Planned (CLAUDE.md), not started |

## 4. What Echo Hunters should **not** copy
- Specific pet designs, names, UI art, fonts or logos from any game above (IP).
- RNG framing aimed at children without odds disclosure. Echo Hunters already shows % odds, which is required for paid random items (see best-practice note on PolicyService).
- The rebirth reset loop. It isn't in the approved design, and adding it is an owner decision.

## 5. Gameplay rhythm and early game
See [GAMEPLAY_RHYTHM_ANALYSIS](GAMEPLAY_RHYTHM_ANALYSIS.md) and the matrix in [COMPETITOR_COMPARISON_MATRIX](COMPETITOR_COMPARISON_MATRIX.md).

## 6. Technical research summary
| Topic | Finding | Label |
|---|---|---|
| Pet following | One client-side loop over all pets; update only nearby pets; move root parts (or use constraints) rather than `PivotTo` on whole models; per-pet lerp is cheap up to very high counts | [S11] anecdotal |
| Draw calls | Identical mesh + identical texture/SurfaceAppearance = instanced. **One shared texture per pet species family** matters more than raw triangles. | [S12] |
| LOD | RenderFidelity Automatic; Model.LevelOfDetail SLIM with instance streaming for distant models | [S12] |
| Textures | ≤512² for large, ≤256² for minor; palette atlases (32–64²) for stylised assets | [S12] + [V] fox test |
| Glow | SurfaceAppearance emissive mask instead of Neon-everything | [S12] |
| Tweening | TweenService for UI and simple props; springs (custom, per RenderStepped) for pet follow and camera | [M] standard practice |
| Profiling | MicroProfiler (Studio + device), the Roblox `rbx-perf-profiling` skill available in this Studio | [S] skill list |
| Streaming | StreamingEnabled with per-zone models; zones 1,000 studs apart suit streaming | [I] |

## 7. Footage needed to finish this research
I can't analyse video here. To measure timing and feel, the owner (or a session with video tools) should provide 1080p60 screen recordings, each 3–5 minutes from a fresh account, of:
1. **PS99:** the first 10 minutes (spawn → first egg → first area unlock), one egg hatch ×1 and ×3 (auto), breaking a coin pile with 5+ pets.
2. **Tap Simulator REBORN:** the first 10 minutes following the quest bar.
3. **Magnet Simulator 2:** the first 5 minutes (magnet pickup feel).
4. **Echo Hunters**, same structure, for a side-by-side comparison.

From those, I'd measure frame by frame:
- input-to-feedback latency
- pickup flight time
- hatch sequence length
- number-popup duration
- time to first pet, upgrade and zone

These would replace every [M] in this document.
