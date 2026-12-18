# World Map and Layout: World 1

All numbers come from `LAYOUT` in [`pipeline/world_v2_blockout.luau`](pipeline/world_v2_blockout.luau), the script that builds the isolated blockout.
- Units: studs.
- Forward progression is **−Z**, Roblox's default camera direction, so the spawn camera already faces the way to go.
- **[PROPOSED]** All positions and sizes are blockout values, not final.

Overview: [`evidence/world_v2/00_map_overview.jpg`](evidence/world_v2/00_map_overview.jpg). The route snakes through the world, so zones sit close together and the next one is always nearby, yet ridges separate them:

```
                 ▲ −Z (forward)
   [6 CELESTIAL]≈≈(islands y120)          stair rises from Volcanic →
        ↑ golden stair
   [5 VOLCANIC] ◄─ rocky passage ─ [4 FROZEN (plateau y30)] ◄── ramp ── [3 FOREST]
                                                                         ↑ stone arch + ramp
   ═══ the "Spine" ridge ═══                              [2 CRYSTAL CAVERN (y −24, inside a mountain)]
   [1 EMERALD MEADOWS] ─────────── rocky tunnel ───────────►┘
        ↑ wooden arch
   [EXPLORER PLAZA]  (spawn faces −Z)
```

## Zones
| # | Zone | Centre / ground Y | Gate (position · faces) | Egg station | Landmark | Farming field |
|---|---|---|---|---|---|---|
| 0 | Explorer Plaza | (0, 0, 0), r≈72 paved, y 0 | — | — | Echo Beacon (−24, −18) | none |
| 1 | Emerald Meadows | (0, −240), y 0 | (0, −84), open arch | (−48, −138) | Emerald crystal + pond (62, −250) | (−10, −245) r48 |
| 2 | Crystal Cavern | (300, −365), y −24 | (146, −330) at the tunnel mouth | (238, −300) | Crystal formation (330, −380) | (300, −330) |
| 3 | Enchanted Forest | (380, −640), y 0 | (360, −452) at the cavern exit | (320, −566) | Ancient tree (455, −700) | (370, −640) |
| 4 | Frozen Peaks | (15, −720), y 30 | (262, −720), foot of the ramp | (130, −650) | Frozen waterfall (−60, −866) | (40, −740) |
| 5 | Volcanic Depths | (−150, −1050), y 0 | (−125, −884), top of the passage | (−70, −955) | Temple under a volcano (−215, −1150) | (−140, −1040) |
| 6 | Celestial Islands | 4 islands around (235, −1150), y 120 | (−44, −1112), foot of the stair | (222, −1046) | Observatory (345, −1225) | (235, −1160) |

**Egg placement rule:** the egg sits right after each gate, on the main path, so a new arrival sees it first. Meadow and Cavern eggs are visible from their gates in the screenshots.

## Physical transitions
| From → to | Transition | Boundary that stops shortcuts |
|---|---|---|
| Plaza → Meadows | Straight paved path, wooden arch | Wooded hills ring the plaza |
| Meadows → Cavern | Meadow gets rockier; tunnel with purple/cyan crystals ramps down 24 studs | Cavern mountain shell |
| Cavern → Forest | Roots and greenery appear; natural stone arch, ramp up | Shell + forest edge mountains |
| Forest → Frozen | Evergreens, snow patches; ramp climbs 30 studs west | Plateau cliff edge |
| Frozen → Volcanic | Dark rocks, glowing cracks, steam; rocky passage down | Basalt walls on both sides |
| Volcanic → Celestial | 24-step rising marble stair with ruin pillars and brightening crystals (Y 0 → 120) | Height: islands are only reachable by the stair and bridges |
| Meadows ↔ Frozen | Not connected | The "Spine" ridge (snow-capped) |

## Sightlines and anticipation (verified in screenshots)
- **Spawn:** the path runs straight to the Emerald Meadows arch; services line both sides ([`01_spawn_view`](evidence/world_v2/01_spawn_view.jpg)).
- **Meadows entry:** the egg (left), the emerald landmark and the Cavern gate at the far end are all visible ([`02`](evidence/world_v2/02_meadow_entry.jpg)).
- **Cavern gate:** cyan crystals glow inside the tunnel ([`03`](evidence/world_v2/03_cavern_gate.jpg)). In the cavern, the Forest gate is visible across the floor ([`04`](evidence/world_v2/04_cavern_inside.jpg)).
- **Forest:** the giant tree is the focal point; snowy peaks show what comes next ([`05`](evidence/world_v2/05_forest.jpg)).
- **⚠ [OPEN]** From the Forest, the Celestial islands show high in the distance. That is good anticipation, but the owner rule says "no floating zones visible". Decision D7 in the [register](HUMAN_APPROVAL_REGISTER.md).

## Known blockout gaps
- Large open grass between zone clusters: a player could walk off-route. Final art needs ridges or forest walls there.
- The cavern has no ceiling, so the overhead map stays readable; the final version is enclosed.
- Volcanic temple and Celestial observatory are under-scaled next to the backdrop mountains.
- Terrain plates are rectangular (Frozen, the cloud sea).
- Primitive placeholders only; no final art.
