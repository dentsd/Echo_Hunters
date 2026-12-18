# Pet Visual Standard (World 1)

> **Update 2026-12-15:** the owner chose Tap Simulator as the style reference. The face, material and feature rules below are superseded by [TAP_SIM_STYLE_REFERENCE](TAP_SIM_STYLE_REFERENCE.md) §1 and the v3 generator:
> - faces low, with coloured irises and attitude lids
> - glossy gradient material
> - big curved features
> - feet hidden
>
> Construction, rarity, budgets and the review checklist still apply.

- Applies to all 30 World-1 pets.
- Base: the owner-chosen **Blocky Collectible** direction (P1) and the V1b block look (P3).
- Proven on the five Meadow concepts.
- Reference set: [`evidence/pets_v2_meadow/`](evidence/pets_v2_meadow/).
- Generator (reproducible): [`pipeline/meadow_pets_v2.py`](pipeline/meadow_pets_v2.py).

## 1. Construction rules
| Rule | Spec |
|---|---|
| Main mass | One rounded block = head and body together. Width 1.9–2.0, height 1.7–1.85, depth 1.7–1.85 studs at ×1 scale. Bevel 0.22–0.26 (3 segments, hardened normals). |
| Feet | Four short stubs (0.26–0.30 tall), tucked under the body |
| Species features | Ears, tails, horns, wings, shells and muzzles are separate rounded blocks *attached* to the body (no floating parts, no stacks of spheres and cylinders) |
| Silhouette test | Each species must be recognisable in solid black from the front **and** the side. Meadow results: floppy ears (dog), triangle ears + upright striped tail (cat), tall ears with one bent (bunny), big dark-tipped ears + bushy side tail (fox), horns + wings + spikes + gem tail (dragon). |
| Rarity scale | Common/Uncommon ×1.0 · Rare ×1.05 · Epic ×1.15 · Legendary ×1.3 |
| Rarity language | Common: 2–3 colours, no trim. Uncommon: a pattern (stripes) or a playful prop. Rare: a signature silhouette feature. Epic: a bigger feature (fox tail) and a confident expression. Legendary: gold accents, one or two glowing gems, wings or crest. Never a Common made ugly. |

## 2. Faces (the most important part)
- **Painted, not sculpted.** One texture fills the front face, generated as clean vector shapes. Eyes are white with a thick dark outline (original shape, not a copy of any competitor's eye), a large pupil with a species-tinted lower crescent, and two highlights; a sparkle on cute species.
- Each species gets its own expression from brows, lids and mouth:

| Pet | Brows | Mouth | Extras |
|---|---|---|---|
| Dog | Round brown dots | "w" + tongue on a 3-D muzzle | Blush |
| Cat | Forehead tabby marks | ω with a tongue "blep", pink triangle nose | Whiskers, cheek patch |
| Bunny | — | Tiny nose, "w", two front teeth | Strong blush, sparkle eyes |
| Fox | Raised arches | Open grin, one side higher | Cream V-shaped cheek marks |
| Dragon | Eager arches | Open grin with two fangs | Nostrils, belly/chin panel, gem |

- **Readability check:** the eyes take ~30 % of face width each, so the face still reads at the real Roblox camera (70° FOV, ~12 studs) — verified in [`gameplay_10pets_robloxcam.png`](evidence/pets_v2_meadow/gameplay_10pets_robloxcam.png).

## 3. Materials
- Flat saturated matte toy plastic (roughness ~0.5, low specular).
- Gold (metallic) only on Legendary trim; glowing gems emit only on Legendary/Epic.
- No photo textures, no neon on whole bodies.

## 4. Golden and Rainbow
- **Golden:** same mesh; body colours swapped for a warm gold ramp (3 tones from the base palette's value levels); the face texture is unchanged, so the face stays readable.
- **Rainbow:** same mesh; a slow hue-cycling gradient texture or a vertex-colour ramp, lightly desaturated (S ≤ 0.75) so it isn't garish.
- No separate models. **Not rendered yet** (next step after P7).

## 5. Movement ([PROPOSED]; `Pets.client` already follows on the client)
- Smoothed follow (critically damped spring) with a per-pet phase offset.
- Idle bob of 0.15 studs at 1.2–1.6 Hz.
- A hop on walk; blink every 3–6 s (swap the face texture); wings flap on winged pets.
- **Legendary idle:** dragon tail sway + gem pulse.
- **Formation:** ring radius ≥ 6 studs when 8–10 pets are out. **[VERIFIED] finding:** at 5 studs, ten pets of this size bury the player in the Roblox camera view.

## 6. Budgets (measured on the Meadow concepts, after bevels)
| Pet | Triangles | Parts | Materials | Budget |
|---|---|---|---|---|
| Dog (C) | 2,448 | 15 | 6 | ≤ 3,500 ✅ |
| Cat (U) | 3,574 | 20 | 5 | ≤ 3,500 ⚠ slightly over (the striped tail is 4 segments) |
| Bunny (R) | 2,182 | 12 | 3 | ✅ |
| Fox (E) | 2,446 | 14 | 4 | ≤ 4,500 ✅ |
| Emerald Dragon (L) | 6,194 | 37 | 7 | ≤ 6,000 ⚠ over (wings + claws) |

**Production step:** merge into ≤ 3 meshes per pet with a palette atlas, and use a 2-segment bevel on small parts. This roughly halves the triangles of the small parts. Not done yet.

## 7. Review checklist (every pet, every batch)
- [ ] Front, side, ¾ and rear renders
- [ ] Real Roblox camera view
- [ ] 10-pet group
- [ ] Recognisable in silhouette
- [ ] Different from every other pet in its family
- [ ] Face readable at gameplay distance
- [ ] Inside budget
- [ ] Golden and Rainbow previews
- [ ] Owner approval recorded
