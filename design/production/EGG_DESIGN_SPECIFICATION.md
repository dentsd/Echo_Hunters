# Egg Design Specification

## 1. Six eggs
**Shell designs are [OWNER]**, from the v2.0 brief. Pedestals are **[PROPOSED]**, each one different. Station positions: [WORLD_MAP_AND_LAYOUT](WORLD_MAP_AND_LAYOUT.md).

| Egg (proposed id) | Zone | Shell | Pedestal (themed, not a recoloured copy) | Idle |
|---|---|---|---|---|
| Meadow Egg (`MeadowEgg`, new) | Meadow | Cream, large green patches, small leaf on top | Wooden ring on a stone base; flowers and grass tufts | Slow bob, a leaf sways |
| Crystal Egg (`CavernEgg`, kept id) | Cavern | Polished purple, cyan crystal growths | Raised slate column ringed by crystals | Bob + crystal glint |
| Enchanted Egg (`ForestEgg`, kept id) | Forest | Forest green, golden vines, pink flowers | Enchanted tree stump with glowing roots | Bob + firefly orbit (2–3) |
| Frost Egg (`FrostEgg`, new) | Frozen | Pale blue, snowflake marks, frozen crystal edges | Carved ice pedestal with icicles | Bob + light snow puff |
| Inferno Egg (`VolcanicEgg`, kept id, renamed) | Volcanic | Black stone, glowing orange cracks | Ancient volcanic altar with ember cracks | Crack glow pulses |
| Celestial Egg (`CelestialEgg`, new) | Celestial | Deep blue, gold constellations, stars | Gold-trimmed marble plinth | Floating gold ring slowly orbits |

Blockout status: all six stations exist as primitives (egg shape + band + themed base + preview board + price label). Final eggs: one mesh each, ≤ 1.5k triangles, built in Blender with the same face-free toy finish as the pets.

**Station contents** (every egg):
- interaction prompt (existing egg remote, `EGG_REACH` 18)
- floating name + price
- preview board: the five pets with their rarity colours, and the odds
- idle animation
- one subtle zone effect

## 2. Odds — integrated, never above 100 % ([VERIFIED] in `EggRules.RollRarity`)
Order per hatch:
1. **Secret** if a separate roll is below 1/25,000.
2. Otherwise **Legendary pity**: forced Legendary if the previous 199 hatches had no Legendary or Secret (`LEGENDARY_PITY` 200).
3. Otherwise the rarity table.

The Secret check comes first, so the effective chances are each table value × (1 − 1/25,000):

| Rarity | Table | Effective (before pity) |
|---|---|---|
| Secret | — | 0.004 % |
| Common | 50 % | 49.998 % |
| Uncommon | 30 % | 29.9988 % |
| Rare | 15 % | 14.9994 % |
| Epic | 4.5 % | 4.49982 % |
| Legendary | 0.5 % | 0.49998 % (+ pity guarantee at hatch 200) |
| **Total** | | **100 %** |

**Notes:**
- `Config.Validate()` already rejects a table that doesn't sum to 100.
- **[PROPOSED]** Show the effective values in the preview, rounded ("Legendary 0.5 %, Secret 1 in 25,000"), plus the pity counter.
- **[OPEN] D8:** the Secret pool today is one pet (Echo Sovereign) shared by all eggs. Keep a single World-1 Secret, or one per egg? Each extra Secret is a new design plus an approval.

**Unchanged:** single hatch, triple after 25 hatches, auto-hatch (largest affordable batch ≤ 3), inventory cap 150.

## 3. Hatching experience ([PROPOSED]; extends today's `Eggs.client`)
| Beat | Ordinary hatch | Legendary / Secret |
|---|---|---|
| Anticipation | 0.6 s: egg wobble ×3, rising pitch | 1.6 s: slower wobble, screen-edge glow in the rarity colour, a short "silence" |
| Reveal | Shell pops, pet scales in with an overshoot, rarity-coloured burst | Light column, larger burst, camera nudge, banner "LEGENDARY!" |
| Info card | Name, rarity, "NEW!" tag if first owned | Same + index progress |
| Repeat | "Hatch again" stays focused; triple hatch shows 3 eggs side by side | — |
| Fast mode | After 25 hatches, an optional skip: reveal-only, 0.4 s total | Legendary/Secret are never skipped |

**Sound** (one cue per beat) needs approved licensed audio. Approval A5 is still pending; no audio is used or bought.
