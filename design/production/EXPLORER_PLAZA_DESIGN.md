# Explorer Plaza (replaces "Echo Haven")

Status: blockout built in the isolated test place. Before: [`evidence/audit/02_hub_overview.jpg`](evidence/audit/02_hub_overview.jpg). After (blockout): [`evidence/world_v2/01_spawn_view.jpg`](evidence/world_v2/01_spawn_view.jpg).

## Layout ([PROPOSED]; positions relative to the plaza centre)
| Element | Position | Purpose | Backed by an existing system? |
|---|---|---|---|
| Spawn | (0, 50), faces −Z | First view = the main path to the Meadows | yes (spawn) |
| Main path | z +62 → −95, 16 wide | Leads straight to the Meadows arch | — |
| **Echo Beacon** landmark | (−24, −18) | Fountain + white tower + crystal crown. It sits *beside* the path: in the first blockout it was centred and hid the gate. | decorative |
| **Scanner Workshop** | (−46, 10) | Scanner tiers + module crafting | yes: today's `Workshop` + `Crafting` stations, merged |
| **Pet Lab** | (46, 10) | Golden / Rainbow machines (transformation tank prop) | yes: `Golden` + `Rainbow` stations |
| **Collection Index** | (−42, −44) | Open-book landmark; opens the existing index/relic book UI | partly (index UI exists in Inventory/Relics) |
| **Daily Rewards** | (42, −44) | Gift-box landmark | **no system yet**: the building is placeholder dressing, labelled future (D9) |
| Trading area | (−40, 52) | Reserved empty square | **no** (trading is Phase 3–5, gated) |
| Event space | (40, 52) | Reserved lawn | **no** |

**Rule kept:**
- No new gameplay system is implied by a building.
- Stations only work for systems that exist.
- Unbuilt ones are signposted "reserved · future" in the blockout and listed here.

## Station migration
`Config.STATIONS` positions are hub-relative and checked by `nearStation()` with `Zone == "Hub"`.
- New positions: Golden/Rainbow at the Pet Lab door; Crafting/Workshop at the Scanner Workshop door.
- The zone check becomes the plaza volume. See [WORLD_MIGRATION_PLAN](WORLD_MIGRATION_PLAN.md) §3.

## Look ([PROPOSED] art pass, not done)
- Warm stylised cobble, rounded lawns, flower beds, banners (cyan/gold = Echo Hunters colours).
- Benches, lamp posts, trees in a ring.
- Each building with its own silhouette and roof: tech-blue workshop with a scanner-dish roof prop, gold-roofed lab with a glass tank, green-roofed library with an open book, red-roofed kiosk with a gift.
- **Lighting:** ClockTime 14.5, Atmosphere density 0.27 with a light haze (pale blue).
- **Avoid:** glowing discs, portals to zones, walls of tutorial text.

Weak spots in the blockout, to fix in the art pass:
- All buildings are boxes with the same gable roof.
- Signs are SurfaceGui text, not modelled signs.
- The plaza is a flat disc: it needs edges, steps and planters to stop looking like a platform.
