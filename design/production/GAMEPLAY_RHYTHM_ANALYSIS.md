# Gameplay Rhythm Analysis

Labels as in [COMPETITOR_DEEP_RESEARCH](COMPETITOR_DEEP_RESEARCH.md). **No competitor timing here is measured**; the measurement plan is in §4.

## 1. The rhythm pattern (inference from sources + genre knowledge)
Successful simulators layer feedback loops of different lengths so something always completes:

| Loop | Typical length | Competitor example | Echo Hunters equivalent | Echo Hunters gap |
|---|---|---|---|---|
| Micro (action → feedback) | < 0.2 s | tap → number pop [S6/M] | PULSE → ring | No sound; no per-hit number; reveal is visual only |
| Short (collect a batch) | 2–10 s | coin pile → pets swarm → coins fly in [M] | reveal → walk/magnet → collect | Shards fly in, but there is no burst and the counter doesn't punch |
| Medium (buy something) | 30 s – 3 min | next egg / upgrade [S6] | tree node, egg | The tree is a separate window, so the purchase moment has no in-world payoff |
| Long (new area / tier) | 10–30 min | bridge break at 700 power [S6], new area button [S3] | zone unlock 1,000 / 15,000 + node | Portal unlock has no ceremony |
| Session goal | daily | quests on HUD [S4] | contracts | Hidden in the Goals window |

[I] The difference between "works" and "feels good" is mostly the micro and short loops: sound, a number, a burst and a counter punch, all landing within the same ~100 ms.

## 2. Echo Hunters first 30 minutes (from code + v1.3 playtest)
| Milestone | Echo Hunters (measured from config, not timed) | Tap REBORN [S6] |
|---|---|---|
| First action | PULSE in the tutorial step 1, immediately | Tap, immediately |
| First reward | Shards revealed on the first PULSE; first collect a few seconds later | Starter egg after 5 taps |
| First pet | EchoPup after the tutorial PULSE step | Starter pet (choice of 3) |
| First upgrade | Tree node AutoPickup at 15 shards | Basic Egg at 100 coins; first rebirth ~600–1.15k |
| First new zone | Forest: 1,000 shards + StormCore node | Bridge at 700 power |
| Guidance after tutorial | Goals window (contracts) | Quest bar always visible + pointer hand |

**Not timed:** a real stopwatch playthrough is needed (owner or recorded session) before anyone changes the economy. **The economy is unchanged by this document** (approval required).

## 3. Observations about our own feel (audit, [V])
- The reveal time (8 s base) is shorter than the time needed to walk to a far shard seen on the edge of a 16-stud pulse. That is fine for nearby shards, but a far rare shard can vanish first. Worth testing; not changed.
- Golden pet `Sparkles` hide the action (audit `08`), a negative-feedback effect.
- The portal arrival view is a white disc (audit `06`, `10`, `11`), which wastes the long-loop payoff moment of arriving in a new zone.

## 4. Measurement plan (once footage exists)
Step through each recording frame by frame at 60 fps and log:
- input frame → first visual response
- first audio (needs audio track)
- pickup flight duration
- counter update
- hatch: input → shake start → crack → reveal → back to control

Every figure gets a source and timestamp. Results replace the [M] rows here and calibrate the timings in [GAME_FEEL_SPECIFICATION](GAME_FEEL_SPECIFICATION.md), which until then are **proposed targets**, not observed values.
