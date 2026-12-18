# Echo Hunters: Art Direction Proposal (NOT final; owner approval required)

This extends `design/ART_DIRECTION.md`, the current approved rules: currency language, rarity colours, three menu buttons, glow for energy only. It replaces none of them.

## 0. Pet style: decided
**2026-12-14, owner:** pets use the **Blocky Collectible** style: rounded-cube bodies, painted full-front faces, saturated colours, rarity by size + features + gold. See [PET_DESIGN_DIRECTION](PET_DESIGN_DIRECTION.md).

This overrides the "Pets" row in §4 below, which described soft spheres with a crystal feature. The overall world/tech direction (§3) is still open.

## 1. Why the Shards work (our internal reference)
From the code (`NodeModels.luau`) and the audit (score 6, the best in the game):
1. **Light inside, shell outside.** A Neon core inside a semi-transparent Glass shell gives depth and "precious" value with two parts.
2. **Rarity = silhouette escalation, not just colour:** cluster → orb+ring → orb+2 rings → caged orb with spikes → haloed orb. Readable even for colour-blind players.
3. **Constant gentle motion:** bob and spin on the client draw the eye without noise.
4. **Light emission:** each shard has a PointLight that colours its surroundings, so it lights the world as well as glowing itself.
5. **Few, bold shapes.** No surface detail; it reads at distance.

**Transferable rules:**
- *glow lives inside, solid forms outside*
- *rarity adds rings/geometry*
- *everything precious moves a little*
- *precious things light their surroundings*
- *big shapes over detail*

## 2. Evaluating "Stylised Crystal Fantasy × Exploration Technology"
**Verdict: keep it, and make technology the "frame" and crystal the "content".**
- Crystal alone (current) gives no reason for the player's role: why scan? Tech alone fights the cosy pet tone.
- The combination maps to the core loop: **tech finds (PULSE, scanner, stations) → crystal is found (shards, relics, eggs, pet features).** That split is a clear colour and shape rule: tech = warm metal + one signal colour; crystal = cool glow.

## 3. Three coherent directions (pick one)

### A. "Lantern Expedition" (recommended)
- **Mood:** cosy explorers with brass-and-lantern gear in luminous crystal worlds. Dusk, not midnight.
- **Shapes:**
  - tech: rounded, chunky, riveted (brass, warm leather, glass lenses)
  - crystal: hexagonal, faceted, clustered
  - pets: soft and round, with *one* crystal feature each
- **Colour:**
  - world mid-values (readable floors)
  - tech warm (brass #C98A3E, leather #7A4A2E)
  - crystal cool and saturated (cyan #3FE0FF, teal #22C7A9, violet #9A6BFF)
  - rewards gold
- **Why:** strongest contrast between "finder" and "found"; warm tech also keeps the hub cosy; closest to the existing scanner/egg/station props.

### B. "Prism Frontier"
- **Mood:** clean, bright sci-fi survey; white/silver rounded tech; daylight; saturated rainbow crystals.
- **Shapes:** smooth capsules, beveled panels, holographic UI.
- **Risk:** the white tech competes with UI and glow, and the look drifts toward generic "sci-fi sim". Brighter worlds lose the "hidden things revealed" drama.

### C. "Living Crystal"
- **Mood:** bioluminescent nature where crystals grow out of everything, pets included. Tech is minimal (the scanner is a crystal wand).
- **Risk:** weakens the "hunter with gear" identity and the scanner progression (3 tiers). The highest art cost (organic forms) for our pipeline.

## 4. Standards for direction A (draft)
| Topic | Standard |
|---|---|
| Shape language | Tech: rounded boxes, cylinders, rivets, lenses. Crystal: hex prisms + pyramids, clusters of 3–7, never a single cube. Creatures: spheres/ovals, head ≥ body, one hero feature. |
| Geometry style | Smooth-shaded organics, flat-shaded crystals (facets catch light), bevels on tech edges. No n-gons, no visible intersections on hero assets. |
| Colour hierarchy | 1) Reward/interactive (gold, cyan glow) → 2) creatures/pets (saturated mids) → 3) tech props (warm mids) → 4) world (desaturated, mid-value). The **floor is never darker than 25% value**. |
| Materials | Organics: palette atlas + subtle gradient. Tech: metal/roughness maps, small. Crystal: Glass shell + emissive core (the Shard rule) or a SurfaceAppearance emissive mask. Neon only for cores, signals and VFX. |
| Crystal treatment | Inner glow + outer shell; cool hue per zone (Cavern teal/violet, Forest green-cyan, Volcanic amber-crystal against red rock). |
| Technology | Brass + glass + one signal colour (cyan = PULSE). Scanner tiers add lenses/rings (the Shard rarity rule applied to gear). |
| Environment | Landmark visible from arrival; three depth layers (floor play space, mid props, far silhouette); zones fully enclosed or fogged so no other zone is visible. |
| Pets | One readable crystal feature per species (tail, horns, back ridge, ears); distinct silhouettes in a greyscale line-up; ~45–55% of player height for common pets. |
| Relics | Museum pieces: pedestal-worthy, one material story each (stone + crystal, metal + gem); larger than shards; a slow rotation when shown. |
| Scanner | Hand-held, readable at gameplay distance: a big lens/tip, tier ring count = tier. |
| Egg stations | Physical egg on a brass cradle, crystal growths showing the zone; odds card on approach (existing). |
| Interface | Dark navy glass cards (existing), brass/gold trims for rewards, cyan for PULSE only; icons on every button; abbreviated numbers. |
| Typography | Keep the current bold rounded family for headings; regular weight for body; never all-caps body text. |
| Iconography | Thick 2-colour icons, 1 silhouette each; currency icons fixed (◆ shards, ✨ essence). |
| Lighting | Per-zone presets: dusk ambient (not black), coloured fog for depth, bloom low (≤ 0.4 intensity, threshold high) so Neon doesn't blow out. |
| VFX | Short (≤ 0.6 s), bright, upward or inward (toward the player for rewards). Particle textures soft-round + 4-point star. |
| Animation | Anticipation → action → settle; squash/stretch on pets (≤ 10%); everything idle-breathes. |
| Sound identity | Crystal chimes (pentatonic, pitch rises with rarity), soft mechanical clicks for tech, warm whoosh for PULSE. **Licensed audio needs owner approval.** |

## 5. Concept previews
Not produced in this pass. The Blender pipeline is ready for them. **Proposal:** after you pick a direction, render 3 quick concept boards in Blender (one hub corner, the scanner in 3 tiers, one pet line-up in greyscale + colour). About 1 session; no cost.

## 6. Decisions needed
1. Direction A, B or C (or a mix).
2. Whether the hub moves from midnight to dusk (affects all lighting presets).
3. Pet size increase (~50% of player height), which changes the pet-follow formation spacing.
