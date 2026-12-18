# Crystal Fox — Quality Review (test asset, not approved for production)

> **2026-12-14 owner decision:** the crystal fox is **rejected as an artistic benchmark**. Pets follow the Blocky Collectible direction ([PET_DESIGN_DIRECTION](PET_DESIGN_DIRECTION.md)). This review stays valid as a *pipeline* test (optimisation, export, Roblox preview).

Files: `C:\Rdev\Blender_MCP_Test\` (original) and `C:\Rdev\Blender_MCP_Test\optimized\` (duplicate). The original `CrystalFox_Test` scene in Blender was not changed by the optimisation pass; the duplicate lives in scene `CrystalFox_Opt`.

## 1. Critique of the original (renders `fox_front34.png`, `fox_front.png`, `fox_side.png`, `fox_back34.png`)

Score as a **production pet: 4/10** (functional prototype). As a *first MCP test* it did its job.

| Area | Finding | Severity |
|---|---|---|
| Silhouette | Reads as "fox" from front and ¾ thanks to ears + snout + crystal tail. From the **back** it reads as a generic orange blob: the back of the body and ears has no detail or colour break. | High |
| Proportions | Chibi ratio is right (head ≈ body). Legs are stubby cylinders with no taper; the body is one egg, with no chest/hip shape. | Medium |
| Recognisability at pet size | At ~80–120 px on screen (typical following-pet size) the crystal tail and ear shapes survive; the eyes, cheek tufts and forehead gem become noise. | Medium |
| Geometry | Built as **35 intersecting primitives**. Seams are visible where the parts meet (chest bib edge, tail cuff). There are hidden faces inside the body, and it isn't watertight. Roblox's spec asks for watertight meshes without exposed holes or backfaces, so this fails as-is. | High |
| Face | The eyes are the strongest element: glossy, with a highlight, readable. The cheek tufts read as extra ears from the side; I reduced them, but the fix is a compromise. The mouth is missing, so the face has no expression. | Medium |
| Materials | The emissive crystals look good in Blender, but **Roblox will not reproduce them** without SurfaceAppearance emissive maps or Neon. The fur has no gradient or texture, so it reads as plastic. | High |
| Colour | Orange fur, cyan crystal and plum accents are near-complementary and work. The cream is slightly too warm next to the orange. | Low |
| Angle consistency | Strong at front/¾, weak from side/back (see silhouette). | Medium |
| Animation potential | Separate head, tail and leg pieces make procedural animation possible. There is no rig. | Medium |
| Shape language vs Shards | The crystal tail matches the Shards' faceted Neon look. The body does not echo the Shards' glass-shell-over-glow idea. | Medium |

**What a production version needs:**
- A single sculpted or remeshed body with real UVs and a painted gradient.
- A distinct back silhouette, such as a crystal ridge along the spine.
- A mouth.
- Crystals made as an emissive-masked SurfaceAppearance.
- Three moving parts (head, body, tail).
- An owner-approved style sheet (see [ECHO_HUNTERS_ART_DIRECTION](ECHO_HUNTERS_ART_DIRECTION.md)).

## 2. Optimised duplicate (verified numbers)

| | Original | Optimised |
|---|---|---|
| Mesh objects | 35 | **3**: `Fox_Body`, `Fox_Head`, `Fox_TailCrystals` |
| Materials | 7 | **1**: `M_CrystalFox` + 32×32 palette PNG (`T_CrystalFox_Palette.png`) |
| Triangles | 6,268 | **3,356** (Body 1,754 / Head 1,458 / Tail 144) |
| Vertices | 3,204 | 1,748 |
| Pivots | All at parts | Body at floor centre (0,0,0); Head at neck (0,-0.32,0.74); Tail at its base (0,0.78,0.82), ready for procedural head-bob and tail-swish |
| FBX | 184 KB, 35 meshes | 111 KB, 3 meshes, texture embedded |
| GLB | 148 KB | 91 KB; re-parsed: 3 meshes, 1 material, 1 image, 3,356 triangles |

**How it was done** (reproducible script steps are in [BLENDER_ROBLOX_PIPELINE](BLENDER_ROBLOX_PIPELINE.md)):
1. **Palette atlas:** each source colour became an 8×8 swatch in a 32×32 PNG, and every face's UVs were collapsed to its swatch centre. One texture now drives every colour on the model. Roblox can share one texture across all copies.
2. **Colour-space bug caught:** the first atlas was written with linear values into an sRGB image, which would have made the colours too dark. I converted to sRGB before writing.
3. **Light decimation:** collapse ratio 0.55 on head and body, 0.5 on the other organic parts. Crystals, eyes and the gem were left untouched.
4. **Joined into 3 meshes** by animation group, with pivots set to the joints.

**Visible cost of optimisation** (renders `opt_front34.png`, `opt_side.png`, `opt_front.png`):
- Legs and paws became visibly faceted. They had ~200 triangles each, so halving them crossed the smoothness threshold. **Rule learned:** don't decimate parts below ~300 triangles; spend reductions on large smooth surfaces.
- The crystals lost their glow. This is accurate: it's how they will look in Roblox until emissive is set up.
- The eyes lost their gloss because there is one roughness for the whole model. A roughness map or a separate eye material would fix it.

## 3. Verdict

- **Pipeline:** the Blender side is proven. Consolidation, atlasing, pivots and export all worked and were verified by re-parsing the files.
- **The asset itself:** not production quality and should not be imported as a game pet. Its value is as a measured benchmark: ~3.4k triangles, 1 texture and 3 parts is a realistic common-pet budget (see [TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md)).
- **Not verified:**
  - How it looks inside Roblox.
  - Import scale and orientation. The GLB file stores the fox facing +Z, while Roblox's forward is −Z, so a 180° turn is likely.
  - Performance with many copies.

  All three need the Studio import test, which is approval-gated.
