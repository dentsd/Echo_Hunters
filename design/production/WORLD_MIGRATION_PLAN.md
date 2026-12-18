# World Migration Plan (portals → connected world)

Goal: move to the v2.0 world with **no loss of player data** and no weaker server authority. Every item below was checked against the current code (**[VERIFIED]** file:line) unless marked [PROPOSED]. Nothing is implemented yet.

## 1. Save compatibility (highest risk)
| # | Risk | Evidence | Fix |
|---|---|---|---|
| S1 | Old pets vanish if their def is removed | `SaveData.luau:163` drops items whose `def` isn't in `Config.PETS` | **Never delete** the 18 current pet defs. They become Legacy (out of egg pools). Add a Lune test: "every def ever shipped still exists". |
| S2 | Existing players lose Cavern access when the Cavern gets an unlock price | `SaveData.luau:318` restores only zones with `unlock`; the Cavern was free, so no save contains it | **Grandfather rule** at load: if the save has any Cavern progress (`mastery.Cavern > 0`, `tutorial ≥ 2`, or any `Found` of a Cavern node), set `zones.Cavern = true`. Pure function + tests. Bump `SaveData.VERSION` 4 → 5. |
| S3 | Zone, node, relic and egg ids change | Saves key mastery, contracts, found counts and zones by id | **Keep every existing id** (`Cavern/Forest/Volcanic`, all node/relic ids, `CavernEgg/ForestEgg/VolcanicEgg`). New content only *adds* ids (`Meadow`, `Frozen`, `Celestial`, new nodes/relics/eggs). Display names may change (e.g. "Inferno Egg"). |
| S4 | Contracts for zones that move | `SaveData.luau:298` keeps a contract only if its zone exists | Ids are kept, so this is safe |
| S5 | Tutorial step 2 says "enter the Crystal Cavern"; the trigger is the `Travel` handler | `Echo.server.luau:1044` | Step 2 becomes "walk into Emerald Meadows", fired by the new zone-entry detection. `TUTORIAL.steps` stays 3, so saved values stay valid (`SaveData.luau:262`). |
| S6 | Pity, hatches, odds | `EggRules`; `SaveData.luau:323–327` | Unchanged |

Rollback: v5 saves stay readable by v4 code (v4 already keeps unknown fields: "kept unknown fields" in the `VERSION` comment). Still to verify with a test before release.

## 2. Zone membership (authority)
| Today | New |
|---|---|
| `player.Zone` is set only by `Travel` (`Echo.server.luau:1043`) | **[PROPOSED]** The server computes the zone from the character's position against zone volumes (a shared `WorldLayout` module = the blockout's `LAYOUT` plus bounds), on the existing movement sample loop that already feeds `tracks` and the speed check |
| Readers of `Zone`: reveal seconds (`:785`), stations (`:850`), equip-best hardness (`:859`), client lighting (`Zones.client`), arrival banner (`Portals.client:186`) | Same attribute, new source, so the readers need no change |
| Locked zones are separate places in space | The server pulls a player who stands inside a locked zone volume back to its gate. Rewards there are already refused (`EchoRules.luau:232`). The barrier is client-side collision only. |

## 3. Systems to retire or change
| Piece | Action |
|---|---|
| `Portals.client.luau` | Reuse its sign/status logic for **gate** signs. Delete the travel trigger and the arrival flash (keep the arrival banner, shown on walking in). |
| `Travel` remote | Keep for optional fast travel later (already checks `ZoneOpen`, rate limit, near-gate). Unused at first. |
| Zone origins (`Config.ZONES.*.origin`, ±1000 apart) | Replace with layout positions; node spawns use the zone's farm field instead of `origin` + random radius (`Echo.server.luau:673`). |
| `Cavern/Forest/Volcanic/Hub.server.luau` (each builds its own island) | Replaced by authored zone models in the place (after the art pass). Until then they stay. |
| `Config.STATIONS` + `nearStation` (`:847`) | New positions at the Plaza buildings; the check becomes "in the Plaza volume". |
| Egg stands (`Echo.server.luau:986`) | Look up `Egg_<id>` under the new zone models; add the new eggs to `EGG_ORDER` |
| Contracts / mastery tables | Add `Meadow/Frozen/Celestial` to `CONTRACTS.scale` and `MASTERY.base` (values from the economy pass) |
| `Config.Validate` | Extend: every zone has a layout volume, a gate and an egg |
| Streaming | Client scripts that scan the workspace switch to CollectionService tags (`EchoGate`, `EchoEgg`, `EchoStation`) |

## 4. Order of work (each step its own reviewed commit; production world untouched until the owner approves)
1. `WorldLayout` module + zone volumes + tests (pure).
2. Server position → zone + locked-zone pullback + tests; travel left in place.
3. Save v5 (grandfather Cavern) + legacy-def test.
4. Meadow zone content in config (nodes, relics, egg, pets), with values from the economy pass.
5. Gates: sign reuse + client collision + the tutorial step change.
6. Swap the islands for the connected world in a **test place**; full playtest, including old-save fixtures.
7. Owner approval, then merge (protected; CLAUDE.md gates).

Tests stay in the existing Lune suite (63 tests today). New tests: zone lookup at the borders, pullback, grandfather rule, legacy defs, odds sum incl. Secret, `Validate` for the new tables.
