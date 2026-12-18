# World 1 Zone Specifications

The owner's v2.0 brief defines each zone's identity, colours, landmark, transition and egg. Those are **[OWNER]** decisions and are not repeated in full here. This file adds what the build needs: **[PROPOSED]** numbers and systems, and **[OPEN]** questions.

## Gameplay content per zone
| # | Zone (id) | Shard nodes (5 rarities) | Relics (inventory) | Gate requirement | Lighting preset |
|---|---|---|---|---|---|
| 1 | Emerald Meadows (`Meadow`, **new**) | **new set**, names TBD (e.g. Leaf / Dew / Clover / Bloom / Emerald Shard); values *below* today's Cavern | **new**: 3 relics TBD | free (open arch) | Bright noon, warm sun |
| 2 | Crystal Cavern (`Cavern`) | **keep** Ember / Tide / Moon / Storm / Echo Heart Shard (ids unchanged for saves) | keep EchoStone, CrystalIdol, CavernHeart | **new gate**: Shards TBD + discover a Meadow **Rare** shard (easier first gate for onboarding) | Cool magical underground: purple/cyan fill, not dark |
| 3 | Enchanted Forest (`Forest`) | keep Moss … Elder Shard | keep FaeLantern, ElderRune, SylvanCrown | today: ◆1,000 + Storm Shard (Cavern Epic) | Dappled golden afternoon |
| 4 | Frozen Peaks (`Frozen`, **new**) | **new set** TBD, hardness 3–5 | **new**: 3 relics TBD | Shards TBD + discover a Fae Shard (Forest Epic) | Crisp bright white-blue |
| 5 | Volcanic Depths (`Volcanic`) | keep Cinder … Inferno Shard | keep ObsidianMask, PhoenixFeather, EmberCrown | today: ◆15,000 + Fae Shard. **[PROPOSED]** change the requirement to the Frozen Epic shard; price TBD | Warm orange key light, dark-red haze, still readable |
| 6 | Celestial Islands (`Celestial`, **new**) | **new set** TBD, hardness 5–6 | **new**: 3 relics TBD | Shards TBD + discover an Inferno Shard | Late-afternoon gold sky, lavender haze |

**Pattern:** every gate = Shard price + one discovery from the previous zone. This is today's `unlock = { cost, requires }` in `Config.ZONES`, so no new code.

**[OPEN] Prices are deliberately not set.** Inserting Meadows before the Cavern and Frozen before Volcanic changes the whole curve:
- Cavern becomes a paid gate.
- Volcanic's 15,000 now comes after Frozen.

Prices, node values, hardness, mastery bases (`MASTERY.base`) and contract scales (`CONTRACTS.scale`) must come from one economy simulation pass ([PRODUCTION_ROADMAP](PRODUCTION_ROADMAP.md) step V2-4). Owner decision D5.

## Zone amplifiers (keep today's mechanic)
- Forest Echo Trees ×1.5 and Volcanic heat vents ×0.6 (with a shorter reveal, 5 s) stay.
- **[PROPOSED]** for the new zones, one mechanical twist each, reusing the existing `amplifierRadius/amplifierMult/revealSeconds` fields:
  - Meadows: none (teach the core loop).
  - Frozen Peaks: ice crystals ×1.3 near the frozen lake.
  - Celestial: constellation pads ×1.6 with a short reveal (5 s).

## Landmarks, transitions, eggs
Positions: [WORLD_MAP_AND_LAYOUT](WORLD_MAP_AND_LAYOUT.md). Egg designs: [EGG_DESIGN_SPECIFICATION](EGG_DESIGN_SPECIFICATION.md). Pets: [WORLD_1_PET_COLLECTION](WORLD_1_PET_COLLECTION.md).

## Environment density rule (for the art pass)
Three layers in each zone:
1. **Foreground:** gameplay props (nodes, egg, gate) on open ground.
2. **Midground:** landmark plus clusters of trees, crystals and rocks at the field edges.
3. **Background:** ridges and peaks.

Keep the shard field clear: no prop inside the field radius is taller than 3 studs, so nodes stay visible and reachable.
