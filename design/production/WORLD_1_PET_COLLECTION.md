# World 1 Pet Collection (30 pets)

- **[OWNER]** 6 eggs × 5 pets.
- **[OWNER]** Rarity per egg: Common 50 % · Uncommon 30 % · Rare 15 % · Epic 4.5 % · Legendary 0.5 %.
- **[OWNER]** Species, colours and features are set in the v2.0 brief; this table indexes them.

**Visual status:**
- ✅ concept rendered: Meadow 5 only, awaiting owner approval (P7).
- ⏳ not started: the other 25 (owner rule: only after the Meadow 5 are approved).

| Egg | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| Meadow | ✅ Dog | ✅ Cat | ✅ Bunny | ✅ Fox | ✅ Emerald Dragon |
| Crystal | ⏳ Bat | ⏳ Mole | ⏳ Crystal Turtle | ⏳ Amethyst Wolf | ⏳ Crystal Golem |
| Enchanted | ⏳ Hedgehog | ⏳ Owl | ⏳ Deer | ⏳ Mushroom Spirit | ⏳ Forest Guardian |
| Frost | ⏳ Penguin | ⏳ Arctic Fox | ⏳ Polar Bear | ⏳ Frost Yeti | ⏳ Ice Dragon |
| Inferno | ⏳ Salamander | ⏳ Fire Boar | ⏳ Magma Rhino | ⏳ Phoenix | ⏳ Inferno Hydra |
| Celestial | ⏳ Cloud Sheep | ⏳ Star Bunny | ⏳ Moon Owl | ⏳ Celestial Griffin | ⏳ Galaxy Leviathan |

## Silhouette-overlap watch list (for later batches)
| Pair | Risk | Planned separation |
|---|---|---|
| Fox (Meadow) / Arctic Fox (Frost) | Same species | Arctic Fox: white-blue palette, round ears with blue inner, a much fluffier "cloud" tail, a calmer face |
| Bunny / Star Bunny | Same species | Star Bunny: lavender, both ears upright with gold tips, a star tail, floating idle |
| Owl / Moon Owl | Same species | Moon Owl: deep blue, crescent forehead, luminous eyes, hovering; the Owl sits, brown, with tufts |
| Emerald Dragon / Ice Dragon | Same family | Ice Dragon: translucent wings, icicle tail, frost horns, a calmer "cool" face |
| Bat / Phoenix / Griffin | All winged | Body shape and palette carry the difference; wing shapes differ (membrane / flame / feather) |

## Gameplay stats — [OPEN], owner decision D6
Today every pet carries bounded stats (range, strength, cooldown, pickup, detect), capped by `PET_CAPS`. The 30 new pets need stats. **[PROPOSED]** rule:
- Commons in later eggs are slightly better than the previous egg's Uncommon.
- Legendaries give +1 strength or a detect role.
- Every stack stays inside the existing caps.

This needs the same economy pass as the zone prices.

## Existing 18 pets (legacy)
`SaveData` drops any inventory pet whose id is missing from `Config.PETS` ([VERIFIED] `SaveData.luau:163`). The 18 current defs therefore **stay in the config** even when they leave the egg pools, or players would lose them.

**[PROPOSED]** They become "Legacy" pets, not hatchable. Their appearance gets updated later, in the same blocky style, as a separate approval (P5).
