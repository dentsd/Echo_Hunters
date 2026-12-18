# Human Approval Register

Only the owner can mark an item approved: in the session, or by editing this file. Telegram messages are not approvals (CLAUDE.md §10).

| # | Decision | Options | Recommendation | Status | Date |
|---|---|---|---|---|---|
| P1 | Pet design direction | Blocky Collectible (PS99/PSX principles) | — | **Approved by owner** (crystal fox rejected as benchmark) | 2026-12-14 |
| P2 | Pet concept variation | V1 Cube Buddy / V2 Toy Stack / V3 Plush Block / mix | Owner: "V1 is good but lacks the sim vibe", so a V1b revision was made | **Pending (V1b to review)** | 2026-12-14 |
| P3 | Pet look | Owner rejected V1c (round); keep the block aesthetic (V1b look) | — | **Decided by owner** | 2026-12-14 |
| P4 | Pet model library (63 pets: 18 roster + 45 new) as the reference set | approve / revise individual pets | — | **Pending** | — |
| P6 | Add any of the 45 new pets (and new egg sets) to the game | which pets/sets, rarities, eggs | — | **Pending** (economy/odds change → owner decision) | — |
| P5 | Replace the in-game part-built pets with library models (needs the merge/atlas pass + Roblox import path A6) | yes / later | later, after P4 | **Pending** | — |
| A1 | Art direction (world/tech; the pet part is decided by P1) | A Lantern Expedition / B Prism Frontier / C Living Crystal / mix | A | **Pending** | — |
| A2 | Hub and zone time of day | keep midnight / dusk | dusk | **Superseded by the v2.0 brief:** bright daytime; per-zone presets | 2026-12-15 |
| A3 | Pet size increase (~50% of player height) | yes / no | yes | **Pending** | — |
| A4 | Pinned next-goal line in the HUD (UI structure change) | yes / no | yes | **Pending** | — |
| A5 | Sound sourcing | free licensed library / self-made / Creator Store (licence-checked) | Creator Store free audio, licence-checked, or self-made | **Pending** (no spend) | — |
| A6 | Mesh import path for the slice | owner-run Importer with Upload OFF / Open Cloud upload with an owner-created key | Importer test first | **Pending** | — |
| A7 | Skills plan (7 skills, studio/project split) and the `.claude/**` edit rule for project skills | approve / change | approve | **Pending** | — |
| A8 | Start quick-win batch (backlog 2, 3, 5, 6, 13, 14, 16) | yes / no | yes | **Pending** | — |
| A9 | Start vertical slice | after A1, A5, A6 | — | **Pending** | — |
| A10 | Server size for budgets (assumed 12) | number | — | **Pending** | — |
| A11 | Commit this documentation set on `echo-hunters/blueprint-phase2` (no push) | yes / no | yes | **Pending** | — |

## v2.0 World & Pet Redesign (2026-12-15)
Already decided by the owner in the v2.0 brief:
- Direction A blocky pets.
- Crystal fox rejected.
- Connected walkable world (no zone teleports).
- Physical hub "Explorer Plaza".
- 6 zones × egg × 5 pets, with the listed species and rarities.
- Shards kept.
- Bright lighting (this answers A2: no more midnight).

| # | Decision | Options | Recommendation | Status |
|---|---|---|---|---|
| P7 | Approve the 5 Meadow pet concepts. **Now v3**, after the owner's Tap Sim reference ([v3 sheet](evidence/pets_v3_meadow/SHEET_v3_closeups.png)); v2 is superseded | approve / revise named pets | review v3 | **Pending** |
| U1 | Pets window restyle to the reference layout ([TAP_SIM_STYLE_REFERENCE](TAP_SIM_STYLE_REFERENCE.md) §2), using only our existing stats | yes / no | yes (owner asked) | **Requested by owner**; build when the owner OKs touching `Inventory.client` on the branch |
| U2 | Add weight (kg) to pets (cosmetic random size) | yes / no | later | **Pending** |
| U3 | A Diamond variant tier above Golden (before or instead of Rainbow?) | yes / no / replace Rainbow | decide with the economy pass | **Pending** |
| U4 | Enchant/roll slots on pets | yes / no | later (new system) | **Pending** |
| D1 | World layout and route (snake: Plaza → Meadow → Cavern → Forest → Frozen → Volcanic → Celestial) ([map](evidence/world_v2/00_map_overview.jpg)) | approve / change | approve | **Pending** |
| D2 | Cavern becomes a gated zone 2, with old players grandfathered (migration S2) | yes / keep the Cavern free | yes | **Pending** |
| D3 | Keep existing ids (`CavernEgg` shows as "Crystal Egg", `VolcanicEgg` as "Inferno Egg") | yes / rename ids with a migration | yes (safer) | **Pending** |
| D4 | The 18 current pets become Legacy (kept, not hatchable) | yes / keep some in pools | yes | **Pending** |
| D5 | Zone prices and new shard values from an economy simulation pass (V2-4) before any build | yes | yes | **Pending** |
| D6 | Stat rule for the 30 new pets (later Common > earlier Uncommon, inside caps) | approve / change | approve, then simulate | **Pending** |
| D7 | Celestial islands visible from the Forest: keep as anticipation, or hide until Volcanic | keep / hide | hide until Volcanic (matches your "nothing floating in the distance" rule) | **Pending** |
| D8 | Secret pets: one shared World-1 Secret, or one per egg | shared / per egg | shared for now | **Pending** |
| D9 | Daily Rewards building: placeholder until a daily-rewards system is approved | placeholder / remove | placeholder | **Pending** |
| D10 | Pet formation radius ≥ 6 studs for 8–10 pets, or smaller pets | radius / size (links to A3) | radius 6–7, size unchanged | **Pending** |

Standing approvals from earlier rounds (unchanged): no spending, no publishing, no push, no merges without explicit OK.
