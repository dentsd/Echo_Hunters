# Pet Design Direction: Blocky Collectible (owner-selected 2026-12-14)

**Decision (owner):** pets follow the *Blocky Collectible* style, inspired by the visual design principles of Pet Simulator 99 / Pet Simulator X.
- The crystal fox is **rejected** as an artistic benchmark.
- These are **concepts awaiting approval**, not production assets. Nothing in the game was replaced.

## 1. Reference study (what we looked at, and what we take)
**Images studied:** 6 public pet thumbnails served by BIG Games' own asset API (`ps99.biggamesapi.io/image/<id>`; dog, cat and dragon "Huge" icons + golden variants, fetched 2026-12-14). The fan wiki refused access (HTTP 402).

**Limits:** the images are tight face crops, so body proportions were *not* visible. No gameplay footage was available.

**Observed directly:**
- Heads are soft **rounded cubes**.
- The face is a **flat painted design on the front face**, not sculpted, and it fills most of that face.
- Eyes are oversized white shapes with dark outlined pupils; mouths are one small simple line.
- One saturated base colour with soft shading.
- The golden variant reuses the same shape and face in gold.

**Principles we adopt:**
- rounded-cube silhouettes
- painted faces that fill the front
- one saturated base colour + 1–2 accents
- same mesh for variants

**What we deliberately do *not* copy:**
- their eye shape (white eye + dark oval pupil)
- their fang-row mouth
- any specific pet's colours or features

All three variations below use original face designs.

## 2. The three variations
Each one has the same three pets, built in Blender (`PetConcepts_A` scene). The scale steps up with rarity: fox ×1.0, turtle ×1.1, dragon ×1.25. Common pets are about 2.6 studs tall against a 5-stud placeholder player.

Shared setup: identical lighting, camera and backdrop. Sheets are in [`evidence/pets_blocky/`](evidence/pets_blocky/).
- **Top row:** front · ¾ · side.
- **Bottom row:** in-game idle (pets facing the camera) · in-game follow (pets facing away), Roblox-like camera about 16 studs back.

| | V1 "Cube Buddy" | V2 "Toy Stack" | V3 "Plush Block" |
|---|---|---|---|
| Sheet | `SHEET_V1.png` | `SHEET_V2.png` | `SHEET_V3.png` |
| Build | One big head-and-body block, stub feet | Head block on a body block, 4 legs | Pillow-soft blocks, squat body |
| Face | Glossy black "bean" eyes with 2 highlights, blush, tiny mouth | Outlined white eyes with a **coloured iris** (species colour) + highlight | Button eyes, short brows, small open mouth with tongue, blush |
| Fox (common) | Cube + ears + cream muzzle patch | Adds chest patch, visible legs | Softest, most "toy" |
| Turtle (rare) | Shell caps the top-back of the cube, gold plates | Shell is the main mass; head forward | Same as V2, softer |
| Dragon (legendary) | Gold horns, stepped wings, back spikes, gold-tipped tail, glowing forehead gem | + gold belly plate | + gold belly plate |
| Triangles (fox / turtle / dragon) | 3,302 / 3,002 / 5,702 | 3,902 / 3,302 / 6,302 | 3,902 / 3,302 / 6,302 |
| Parts | 12 / 11 / 20 | 14 / 12 / 22 | 14 / 12 / 22 |

The triangle counts come mostly from 4-segment bevels. 2 segments would roughly halve them with little visible change at gameplay distance; to be tested.

## 3. Critique (looking for weaknesses)
**Readability at gameplay scale** (bottom rows):
- V1 reads best: the face covers the whole front, the eyes are high-contrast and there is no small detail.
- V2's coloured irises turn into dots at distance, so the face loses expression.
- V3 sits in between.
- In all three, the dragon is identifiable by size + horns + wings + gold, so rarity reads.

**Species read:**
- Fox: good in all three (ears + tail).
- Turtle: strong in V2/V3 (shell mass); **weak in V1**, where it reads like a green cube wearing a brown cap.
- Dragon: good in all three.

**Rarity differentiation:**
- Common is two colours with no trim.
- Rare adds gold plates and a pattern.
- Legendary is bigger, with gold horns, wings, spikes and a glowing gem.

The steps are clear, though a Rare-tier glow or texture detail could separate Rare from Common more.

**Known defects:**
1. Faces are flat decal planes. On V3's rounded heads, the decal edge floats slightly off the surface at steep angles. Production needs the face UV-mapped onto the head.
2. Colours are still a bit muted by the blue studio ambient; in-game lighting will change them again.
3. The dragon wings are simple stepped blocks: functional, not yet charming.
4. Textures are flat colour + gradient. There is no painted detail yet (fur tufts, shell pattern, scale texture).
5. The fox's chest patch (V2/V3) looks like a sticker.
6. In the in-game shots the turtle is partly hidden behind the player's arm.
7. Golden/Rainbow variants are not shown yet.
8. There's no animation test (idle bounce, walk hop).

## 4. Recommendation (for the owner to decide)
**V1's face + V2's body.** This keeps the most readable face and the strongest species silhouettes:
- the full-front glossy-eye face (best readability)
- V2's head-on-body structure (better species read, room for tails, shells and wings)
- V3's slightly softer bevels as a middle ground

If you prefer the purest "cube pet" look, V1 alone is the most iconic, but it needs a turtle redesign.

## 4b. Revision V1b (owner feedback: "V1 is good but doesn't give the Tap Sim / Pet Sim vibe")
Sheet: [`evidence/pets_blocky/SHEET_V1b.png`](evidence/pets_blocky/SHEET_V1b.png). What caused the missing vibe, and the fix:

| Cause | V1 | V1b |
|---|---|---|
| Eyes | Glossy black "bean" eyes read as kawaii plush | **Big white eyes with a thick dark outline**, large pupils looking slightly inward and down, one highlight. Eyes take ~40% of the face width each. Original shapes; not copied. |
| Colour and material | Gradient + coat gloss + sheen, muted | **Flat, saturated, matte plastic** (close to Roblox SmoothPlastic) |
| Presentation | Dim blue studio | **Sunny simulator setting:** grass, sky, one strong sun with crisp shadows |
| Fox | Plain ears | Flat triangle ears with a lighter inner colour; stubbier legs |
| Turtle | Shell "cap" on a cube (weak) | **Head-cube in front of a shell-cube**, gold plates on top. Reads as a turtle from every angle. |
| Dragon | Stick-and-flag wings | Stepped block wings + bigger angry brows and fangs |

**Self-critique of V1b:**
- Faces now read at in-game distance.
- The fox's ears are thin from the side.
- The turtle is still partly hidden by the player in the in-game shots (a staging problem, not a pet problem).
- Golden/Rainbow, animation and an in-Roblox render are not shown yet.
- The decal-plane faces are still a concept shortcut.

Triangles are unchanged from V1 (fox 3.3k, dragon 5.7k; the turtle is now 11 parts).

## 4c. Revision V1c (owner feedback: "smoother, more new-gen")
Sheet: [`evidence/pets_blocky/SHEET_V1c.png`](evidence/pets_blocky/SHEET_V1c.png); hero view: `V1c_threequarter.png`.

| Change | How |
|---|---|
| Smoother "squircle" blocks | Bevel radius ≈ 36–48% of the smallest side with 7 segments (was a small 4-segment bevel); legs are soft pebbles |
| Face hugs the head | Subdivided face plane shrink-wrapped onto the rounded head (no more flat sticker edges) |
| Deeper eyes | Pupil with a soft blue depth glow at the bottom, a main highlight plus a small second highlight |
| Toy-plastic finish | Subtle top-lit gradient, light clearcoat, a little sheen, so it catches highlights like vinyl |
| Modern lighting | Softer, wider sun, warm rim light from behind, ray-traced shadows/AO |
| Dragon wings | Rounded three-feather fan (purple lead feather + two pink), reads clearly from the front |

**Self-critique:**
- **Cost:** triangles went up about 3× (fox 11.1k, turtle 8.8k, dragon 15.8k) because of the extra bevel segments and the face grid. That is still under Roblox's 20k-per-mesh limit, but **over our pet budget** (common ≤ 3.5k).
- **Production fix (to test):** keep the silhouette, then bake the smooth bevels into a normal map on a 2–3-segment mesh, or let Roblox's automatic LOD take the far copies.
- **Shape:** the dragon's head now reads almost round, so it is less "cube" than the fox and turtle.
- **Still not shown:** Golden/Rainbow variants, animation, and how it looks in Roblox.

## 4d. Pet model library (owner: "keep the block aesthetic … create a lot of different pets … a pet model storage")
V1c's round look was dropped; the library uses the **V1b block look**:
- moderate 3-segment bevels
- flat saturated toy plastic
- white outlined eyes, with faces shrink-wrapped onto the head

**Storage (outside the repo):** `C:\Rdev\EchoHunters_PetLibrary\`
- `.blend` asset library with 18 asset-marked pets
- one GLB per pet
- thumbnails
- `catalog.json`
- `README.md`

Catalogue pages: [`evidence/pets_blocky/catalogue_1_Roster.png`](evidence/pets_blocky/catalogue_1_Roster.png) … `catalogue_4_Tech_Sweet.png`.

**Expansion (owner: "make way more"): 63 pets in total.**
- 45 new pets are grouped in sets for future eggs/zones (Meadow 17, Ocean 9, Mythic 9, Tech 4, Sweet 6). Names and rarities are proposals; nothing is in the game or the economy.
- They are built by a feature generator: ears (cat/round/long/floppy/fin/frills), tails (fluffy/short/curly/long/fin/stinger/spade/multi), snouts (pig/beak/duck), 3D patterns (stripes/spots), painted face extras (muzzle/mask/whiskers/face stripes/glasses) and about 40 extras (horns, wings ×3 kinds, shells, crowns, halos, hats, headphones, goggles, propeller, mane, tentacles, cap, flower, flame, crystals, puffs…).
- 764–6,216 triangles (NebulaCat, Secret, is the highest). All 63 GLBs re-parsed OK.
- **Weaker designs to revise:**
  - Leo: the mane reads as a flat board.
  - Frosty: the ice cap reads as a lid.
  - Starling: the star points barely show.
  - Kitsu: the three tails are hidden behind the body from the front.
  - Octo: the tentacles are too small.

**All 18 pets of the current game roster** (`EchoConfig.PETS` ids), each with its own feature set:

| Pet | Rarity | Signature features |
|---|---|---|
| Pebblit | Common | Stone cube, glowing crystal sprouts, happy closed eyes |
| Dustmite | Common | 6 legs, ball antennae, "o" mouth |
| EchoPup | Common | Floppy ears, red collar with glowing Echo tag |
| Mossling | Common | Moss cap, leaf sprout, tiny mushroom |
| Cindermite | Common | Charcoal body, glowing cracks, flame tuft |
| Glowmoth | Uncommon | Hovers, glowing fan wings, fluffy collar, feather antennae |
| Shardling | Uncommon | Crystal ears + crystal back spikes, cat mouth |
| Echofinch | Uncommon | Beak, crest, wings, tail feathers |
| Rockmole | Rare | Mining helmet with lamp, pink nose, claws |
| Crystalback | Rare | Glowing purple crystal cluster on its back |
| Magmaw | Rare | Obsidian body, lava stripes, toothy grin, angry eyes |
| Chimebat | Epic | Hovers, bat wings, gold ear tips, hanging gold bell |
| GeodeGolem | Epic | Two-legged golem, arms with gold bands, geode chest |
| Fernstag | Epic | Leafy antlers with gold tips |
| CavernWyrm | Legendary | Segmented serpent body, crystal spines, gold horns, forehead gem |
| ElderTreant | Legendary | Leaf canopy, branch arms, fireflies, golden acorn, glowing eyes |
| PhoenixDrake | Legendary | Flame crest, fire-feather wings and tail, gold horns |
| EchoSovereign | Secret | Gold crown with gems, cape, orbiting crystals, glowing eyes |

**Rarity language:**
- size grows with rarity (×1.0 → ×1.4)
- gold appears from Epic up
- glow appears from Rare/Legendary up
- the Secret pet gets a crown, cape and orbiting crystals

**Measured triangles:** 1,516 (Pebblit) to 3,772 (PhoenixDrake). All 18 sit inside the pet budgets; only PhoenixDrake (3,772) slightly exceeds the 3.5k common target, and it is Legendary. All 18 GLBs were re-parsed and their counts match.

**Self-critique:**
- Pets are 8–20 parts with 4–10 materials each, so they need merging (≤ 3 meshes + palette atlas) before a Roblox import.
- Some features are small at gameplay distance: the Mossling mushroom, the Dustmite antennae.
- The Common rarity has no visual marker beyond size.
- Golden/Rainbow variants, animation and an in-Roblox look are still not done.
- These pets **do not replace** the current in-game part-built pets; that swap needs approval.

## 5. Next steps after approval (not started)
1. Lock the chosen face style as a reusable face kit (eye/mouth sets) on a texture atlas.
2. Rebuild the three pets as clean single meshes with UVs (faces mapped, no decal planes), 2-segment bevels, palette texture. Target: common ≤ 2.5k triangles.
3. Golden and Rainbow variants (same mesh, texture swap).
4. Idle and follow animation test, then an in-Roblox preview (EditableMesh) and the crowd test.
