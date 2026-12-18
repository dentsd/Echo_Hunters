# Current Game Visual Audit (v1.3, commit `acbd3b5`)

**Method:**
- Ran Echo Hunters live in an isolated, unsaved Studio Baseplate place, synced from `src/`. I removed the template Baseplate and SpawnLocation so only game content showed.
- Used dev presets (`fresh`, `pets`, `max`) and dev teleports, so every zone was seen with its own lighting preset.
- Screenshots are in [`evidence/audit/`](evidence/audit/). Desktop Studio window, client viewport 923×368 pt (rendered 1385×552).
- Desktop performance was measured over 240 frames with `RenderStepped`.

**Not covered:**
- Mobile: the device simulator was not run.
- Sound: there is none in the game.
- Hatch animation and window transitions: I can't click buttons through MCP, so these are rated from the v1.3 build session and marked *not re-verified*.

**Scale:** 0–2 placeholder · 3–4 functional prototype · 5–6 acceptable indie · 7–8 polished commercial · 9–10 leading.

## Ratings

| Component | Score | Evidence | Main defects |
|---|---|---|---|
| **Shards** | **6** | `09_shard_revealed.jpg` | The best asset in the game: a Neon core in a Glass shell, a spinning ring, and a silhouette that grows with rarity. Defects: shards are small at play distance (~2 studs), and the reveal fades before the player can walk to it from 20+ studs away. |
| Spawn / Echo Haven hub | 3 | `01`, `02`, `03`, `04`, `05` | Lighting is `ClockTime = 0` with environment diffuse/specular at 0, giving a flat midnight look. The 190-stud grass disc is mostly empty. The Echo Spire is a plain neon block. The **Cavern and Forest are visible floating in the sky** from the hub (`02`, `04`). The Crafting and Workshop labels overlap (`04`). |
| Hub stations (Golden/Rainbow/Crafting/Workshop) | 3 | `03`, `04` | Each is 3–8 primitives: a pot, a ball, a bench, a table. Their purpose isn't readable without the floating label. They have no motion or idle effects, apart from Sparkles on the Golden pot. |
| Portals | 3 | `05`, `06`, `10`, `11` | The Neon disc plus Bloom blows out to pure white (`06`, `10`, `11`). In every zone **the return portal stands directly in front of the landmark**, so the first view of each world is a white disc. |
| Crystal Cavern | 4 | `06` | Strongest zone mood: teal fog, Neon crystals. The Great Crystal is hidden behind the portal. The floor reads as flat and empty. The wall ring has gaps that show open sky behind the pillars (seen in a capture taken under hub lighting). |
| Enchanted Forest | 3 | `10`, `12` | The glowing mushrooms and teal pools are good ideas. The trunks are huge plain cylinders that fill the screen. The canopy is a set of dark green blobs. The World Tree is hidden behind the portal. |
| Volcanic Depths | 4 | `11` | Clear identity: red/orange, glowing cracks, ruin columns. Very dark. The lava pool reads as a flat red disc. Blocky walls. |
| Relic signals / discovery | 4 | `09` | The tall green beam is easy to spot. It is a plain cylinder with no motion, so it reads more like a debug marker than a magical signal. |
| PULSE scanner (hand model) | 3 | `07` | Small in the hand, built from primitives. The tip light is the only feature you can read. The three tiers aren't distinguishable at gameplay distance. |
| Pet models | 4 | `07`, `08` | Chibi proportions and big glossy eyes work. **Every species is the same sphere-body + sphere-head blob.** Wings are flat wedges and features are tiny. They are hard to tell apart at 20 studs. |
| Golden / Rainbow look | 3 | `08` | Golden uses legacy `Sparkles`, and with several golden pets **the sparkles flood the screen** in the default camera (`08`). Rainbow pastel tint is fine but subtle. |
| Pet following | 4 | `07`, `08` | The arc formation works. From the default camera, pets overlap the player's body. Pets are about 1/3 of the player's height, which is small for a "hero" collectible. |
| Egg stations | 4 | `10`, `11` | The orb overexposes like the portals. The egg itself isn't shown (no egg model). The compact billboard works. |
| Egg hatching | 3 *(not re-verified)* | v1.3 session | Card animation and reveal with no sound, no screen shake and no rarity build-up. |
| HUD | 5 | `01`, `10` | Clean, consistent rounded cards and readable fonts; the three main buttons follow the rules. Currency shows `1000000` instead of `1M`. The PULSE button is a flat circle with no charge or cooldown visual. The tutorial card is clear. |
| Pets / Goals / Tree windows | 4 *(not re-verified)* | v1.3 session | Functional and consistent. Mostly text and grid, with few icons, little hierarchy and no transitions. |
| Machine panels | 4 *(not re-verified)* | v1.3 session | Clear confirm step. Visually just lists. |
| Lighting (overall) | 3 | all | Night everywhere, Bloom on everything Neon, no ambient occlusion feel. The Lighting objects (Bloom, SunRays, DOF, Atmosphere) come from the Studio template. Echo Hunters only sets clock/ambient/fog per zone. |
| Particles / VFX | 2 | measurement | **1 ParticleEmitter in the whole world.** The PULSE ring is the only real effect. There is no collect burst, no trail and no hatch burst. |
| Sound | 0 | — | No sound assets at all (needs owner-approved licensed audio). |
| UI animation | 3 *(not re-verified)* | code | A few tweens, no consistent motion system. |
| Mobile | **not rated** | — | Not tested this pass. The Studio viewport was desktop 923×368. |

**Overall: ~3.5 / 10, a functional prototype.**
- The game systems are ahead of the presentation.
- The Shards show the style can reach about 6 with the current part-based method.
- Getting to 7+ needs Blender meshes, a lighting and VFX pass, and sound.

## Performance (desktop, Studio, one player)
- **Frame time:** 240 frames, avg 16.7 ms, p50 16.6, p95 17.9, max 18.9, so a steady 60 FPS (vsync).
- **World:** 786 BaseParts, 16 MeshParts, **72 dynamic lights**, 1 particle emitter.
- **Loading:** all four areas are loaded at once. Instance streaming is not configured by the game.
- **Risk:** the light count and the always-loaded zones are the main mobile concerns. Not measured on mobile; needs the device simulator and the MicroProfiler (see [TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md)).

## Console
- **Expected:** `DataStore unavailable` in an unpublished place.
- **Not ours:** 3× `rbxassetid://203785492 failed: Asset type does not match` comes from the Studio Baseplate template.
- No script errors.

## Tooling notes from this audit
- 3D screenshots are black whenever the Studio window is minimized or hidden. That was the cause of the earlier "flaky" captures.
- `video_capture` failed with `OtherError`.
- Forcing every ScreenGui on corrupts UI state, so for UI audits use the real buttons, or the owner clicks.
