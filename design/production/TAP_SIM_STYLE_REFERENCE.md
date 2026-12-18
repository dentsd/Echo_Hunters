# Owner Style Reference: Tap Simulator (2026-12-15)

**[OWNER]** "This is more the pet style we want to go to … also the menu is like I want it."
- Source: 4 owner screenshots of the Tap Simulator inventory, in [`references/tap_sim/`](references/tap_sim/) (internal reference only, never shipped).
- Rule: we take **principles**. No models, textures, icons, names, fonts or layouts are copied pixel for pixel; every pet and UI element stays an original Echo Hunters design.

## 1. Pet style: what makes it read as "sim"
| Principle (observed) | Our v2 concepts | v3 change ([`pipeline/meadow_pets_v3.py`](pipeline/meadow_pets_v3.py)) |
|---|---|---|
| The cube is the whole pet; corners fairly crisp; feet barely visible | Softer bevel, visible stub legs | Bevel 0.16 (was 0.22), feet 0.2 tall and tucked under |
| The face sits in the **lower half**: big wide eyes, a small ":3" mouth between or below them | Eyes centred, high | Eyes 12 % bigger, moved down; mouth low |
| Eyes have **coloured irises** (blue, red, green) with a dark ring, a small pupil and 2 highlights; **half-lidded with a thick lid line** gives attitude (smug, sleepy, fierce) | White eye with a black "bean" pupil (kawaii) | New `sim_eye`: iris colour per species, lid height and slope per personality |
| Features are **big, curved and organic** and break the cube silhouette: antlers, horns, spiky hair, bat wings, tails | Small blocky add-ons | Smooth tapered curves for horns, tails, ears and a hair crest; thin scalloped bat-wing membranes |
| **Glossy** plastic with soft highlights and a top-to-bottom gradient; some species have painted fur strokes | Matte, flat colour | Glossier material + a vertical gradient on every part. Painted fur strokes: not done yet. |
| Golden = the same model in bright saturated gold with sharp highlights; eye colour kept | — | `goldify()` preview. **Finding:** the lid areas painted in body colour show as patches on gold, so each variant needs its own face texture (or transparent lid areas). The gold also looks olive; it needs to be brighter and more saturated. |
| There is also a **Diamond** tier (icy translucent blue) | Golden + Rainbow only | Not added: a new variant tier is a progression change (decision U3) |

**Personality per Meadow pet (v3):**
- Dog: relaxed half-lid, blue eyes, eye-patch marking.
- Cat: mischievous slanted lids, tongue "blep".
- Bunny: wide sweet eyes (Rare can stay cute).
- Fox: confident smirk.
- Dragon: fierce slanted lids, red eyes, fangs.

Renders: [`evidence/pets_v3_meadow/`](evidence/pets_v3_meadow/) (`SHEET_v3_closeups.png`, lineups, `lineup_golden_34.png`).

## 2. Menu (Pets window): structure to adopt
| Element in the reference | Our current `Inventory.client` | Plan |
|---|---|---|
| Big chunky title ("Pets") with a thick outline, on a framed panel with a themed top edge (snow in winter) | Plain header with tabs | Title in a bubbly font with a thick stroke; panel frame with a theme-able top trim |
| Search button + filter chips (currency icons) + big red **X** close | Mode button, close | Search + filter chips + big round X |
| **Grid of square tiles**: background coloured **by rarity** (blue / green / purple / gold), the 3D pet as an icon, the **multiplier as huge stroked text** bottom-left, a **variant ribbon** across a corner (GOLDEN), a stack badge (×4) | 118×150 cards, small level text | Square tiles, rarity background, big stroked stat number, corner variant ribbon, stack badge for duplicates |
| A section divider ("Other Pets") between equipped and unequipped | — | Equipped pets first, then a divider, then the rest |
| Bottom bar: **Unequip All** (red); a tool group (delete, merge, lock); **equipped 5/5 (+)**; **storage 120/150 (+)** | Partly (slots + buy, recycle mode, lock) | Same bar; the "+" buttons open the existing slot purchase / show the capacity |
| **Details card** on the right, coloured by rarity: name + edit pencil, a **star row**, a large 3D preview, a **rarity pill** + a second pill, stat rows with icons, a **level bar**, **Equip** (green) / **Delete** (red) | Details panel with text | Same layout. Stars = our evolution stage (0/20/50); stat rows = our stats (range, strength, cooldown, pickup, detect); level bar = pet XP |

**Elements that would be new game systems, not just UI (do not add silently; decisions U1–U4):**
- weight (kg)
- "Egg Luck" / "Gems" bonus stats
- enchant / roll slots ("Empty slot / Rolls can unlock")
- a Diamond tier
- a merge/fuse tool (we have crafting at the Pet Lab, which is similar)

## 3. World style: what I need from you
I can't play Roblox games myself. In this setup I have no Roblox client and no video tool, so the best input is **screenshots**, sent here or via Telegram. Most useful, in this order:
1. **Spawn/hub:** the first view after joining, plus a wide shot of the whole hub.
2. **A first-area farming field:** standing in it, and zoomed out.
3. **A zone gate:** locked, and the area behind it.
4. **The transition between two areas.**
5. **An egg station** close up, plus the hatch animation (2–3 frames).
6. **The HUD during normal play:** currency, buttons, side menus.
7. **Pets following you while you walk**, at the normal camera.
8. **Any area whose look you especially like.**

A short note per screenshot ("I like the colours", "this path layout") helps even more. Short videos work only as stills: I can read images, not play videos.
