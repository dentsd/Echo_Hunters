# Blender → Roblox Asset Pipeline

Labels:
- **[V]** verified in this project on 2026-12-14, with evidence linked.
- **[D]** documented by Roblox or Blender but not run here.
- **[P]** proposed; needs a test before it counts as verified.

Tools: Blender 5.3.1 + Blender Lab MCP, and Roblox Studio + Studio MCP. Scripts are in [`pipeline/`](pipeline/).

## 1. Formats and hard limits
| Fact | Label | Source |
|---|---|---|
| Studio's Importer accepts `.fbx`, `.gltf`/`.glb` and `.obj`. Only fbx/gltf carry hierarchies, PBR textures, rigs, animation and vertex colours. | [D] | create.roblox.com/docs/art/modeling/3d-importer |
| Max **20,000 triangles per mesh**. Quads where possible, no n-gons. Watertight, no exposed backfaces. Max 4 bone influences per vertex. One animation track per export. | [D] | …/art/modeling/specifications |
| Importer "Upload to Roblox" is **on by default** and creates an inventory asset. Off = no inventory copy. Defaults: Scale Unit = Studs, World Forward = Front, World Up = Top, Set Pivot to Scene Origin = on, Merge Meshes = off, Double Sided = off. | [D] | importer page |
| glTF: each mesh becomes a Model with one MeshPart per primitive. FBX gives MeshParts directly under the top Model. | [D] | importer page |
| SurfaceAppearance has 5 maps: colour, normal (OpenGL tangent space), roughness, metalness, **emissive mask** (+ EmissiveTint/EmissiveStrength). One SurfaceAppearance per MeshPart. | [D] | …/art/modeling/surface-appearance |
| Identical meshes with identical SurfaceAppearance/texture are **instanced into one draw call**. The Importer does **not** de-duplicate meshes, so upload once and copy in Studio. | [D] | …/performance-optimization/improve |
| Textures: most props ≤ 512²; minor images ≤ 256². Memory scales with pixel count. | [D] | same |
| RenderFidelity Automatic/Performance lets meshes fall back to simpler LODs. CollisionFidelity Box is cheapest. | [D] | same |

## 2. Verified procedure (crystal fox test)

1. **Author in Blender** [V] (MCP `execute_blender_code`).
   - Make a separate scene per asset so the owner's scenes stay untouched.
   - Model in metres. The front faces −Y.
2. **Review in Blender** [V]
   - Use a 3-point area-light rig, a 60 mm camera and EEVEE renders from ≥4 angles. Look at every render and fix what you see.
   - Use `scene.render.filepath` + `bpy.ops.render.render(write_still=True)`. The MCP render tool ignores the path you give it.
   - Use the **Standard** view transform for palette work. AgX desaturated the colours.
3. **Optimise** [V] — results in [CRYSTAL_FOX_QUALITY_REVIEW](CRYSTAL_FOX_QUALITY_REVIEW.md) §2.
   - **Group meshes by animation part**, not one mesh per colour: body, head and tail are joined separately.
   - **Palette atlas**: one ≤64² PNG, with every face's UVs placed in the centre of a colour swatch. Write **sRGB** values; linear values came out too dark.
   - Decimate only large smooth surfaces. Parts under ~300 triangles went visibly faceted.
   - **Pivots** sit at the joint each group rotates around.
4. **Export** [V]
   - FBX: `use_selection`, `object_types={'MESH'}`, `apply_scale_options='FBX_SCALE_ALL'`, `mesh_smooth_type='FACE'`, `add_leaf_bones=False`, `path_mode='COPY'`, `embed_textures=True`.
   - GLB: `export_format='GLB'`, `use_selection`, **`use_active_scene=True`**. Without it, objects from other scenes leaked in: a `Cube` from the default scene.
5. **Validate the files outside Blender** [V]
   - Parse the GLB JSON chunk to count meshes, materials, images and triangles; check the FBX binary header and that the texture is embedded.
   - The counts must match Blender (3,356 = 3,356).
6. **Preview in the real Roblox renderer without uploading** [V]
   - Run [`pipeline/blender_palette_export.py`](pipeline/blender_palette_export.py) in Blender, serve the JSON on 127.0.0.1, then run [`pipeline/studio_editablemesh_preview.luau`](pipeline/studio_editablemesh_preview.luau) in an isolated unsaved place.
   - Result: correct size (3.0 studs tall at ×1.6), vertex colours and smooth shading. Evidence: [`evidence/import/`](evidence/import/).
   - Gotchas found:
     - Leave the created parts' CFrame at the origin; moving them to their bounding-box centre doubled the offsets (`01_first_attempt_misplaced.jpg`).
     - With axis conversion (x, z, −y) the model **faces +Z**, so it needs a 180° turn (`02_assembled_faces_plusZ.jpg`).
     - Set `Model.WorldPivot` before `PivotTo`, or the turn is silently skipped.
     - The fox's colours look browner under Roblox lighting than in Blender, so judge colour in Roblox, not Blender.
7. **Performance smoke test** [V, desktop only]
   - 120 copies (12 players × 10 pets, 402,720 triangles): desktop frame time unchanged (avg 16.85 ms vs 16.66, p95 17.7 ms, vsync-capped).
   - This proves nothing about mobile.
8. **Studio is the visual-QA step** [V]
   - 3D screenshots need the Studio window visible and not minimized.

## 3. Rebuilding Blender effects that Roblox doesn't carry over
| Blender look | Roblox equivalent | Label |
|---|---|---|
| Emissive crystals | SurfaceAppearance EmissiveMaskContent + EmissiveTint/Strength on the crystal MeshPart, or Material = Neon for all-over glow (it was the Shards' approach) | [D] → test in slice |
| Transmission/glass | Material = Glass + Transparency 0.2–0.5 (Shards' shell approach) | [V in-game, Shards] |
| Gloss eyes | Roughness map in SurfaceAppearance, or a separate small eye MeshPart | [P] |
| Rim light / bloom | Lighting Bloom + an Atmosphere preset per zone; no per-object rim light | [P] |
| Sparkle / glow halo | ParticleEmitter with a soft texture + a capped `Rate`; avoid legacy `Sparkles` (it flooded the screen in the audit) | [P] |

## 4. The importer step (approval-gated)

The real asset path is the Studio Importer, which is a Studio UI action the MCP can't drive.

**Owner-run test procedure** [P], in an isolated unsaved place:
1. File → Import 3D → `C:\Rdev\Blender_MCP_Test\optimized\CrystalFox_opt.fbx`.
2. **Turn "Upload to Roblox" OFF** first. Per the docs this keeps it out of your inventory; whether anything is uploaded when the place is saved or published is **not verified**.
3. Leave Scale Unit = Studs and World Forward = Front. Note whether the fox faces −Z (expected to need a 180° turn, as in step 6).
4. Check that the result is 3 MeshParts with the palette texture and pivots at neck and tail. Screenshot from the front and ¾.
5. Report back. I'll compare it with the EditableMesh preview and update this document.

**Needs owner approval:** any import with Upload on, any Open Cloud asset upload (needs an API key), and publishing. Each is an account action (CLAUDE.md §2 and §12).

## 5. Validation checklist (every asset)
- [ ] Renders from ≥4 angles, back view included, checked and critiqued.
- [ ] Triangle count per mesh ≤ its category budget ([TECHNICAL_ASSET_STANDARDS](TECHNICAL_ASSET_STANDARDS.md)), and < 20k hard limit.
- [ ] 1 material/texture per MeshPart group; texture ≤ budget; sRGB colour.
- [ ] Pivots at joints; base at y = 0; forward checked in Roblox.
- [ ] Exported files re-parsed: counts match Blender.
- [ ] Roblox preview screenshot (EditableMesh, or Importer once approved) at gameplay distance **and** close-up.
- [ ] Crowd test if the asset repeats (pets, shards, props).
- [ ] Before/after comparison against the asset it replaces.
- [ ] Owner sign-off logged in [HUMAN_APPROVAL_REGISTER](HUMAN_APPROVAL_REGISTER.md).

## 6. Troubleshooting
| Symptom | Cause | Fix |
|---|---|---|
| Studio screenshots are black | Studio window minimized or behind other windows | Bring it to the front, then capture again |
| Colours too dark after atlasing | Linear values written into an sRGB PNG | Convert to sRGB before writing |
| Extra objects in the GLB | glTF exports every scene by default | `use_active_scene=True` |
| Render saved to `%TEMP%` | MCP render tool ignores the path | Set `scene.render.filepath` and use the `bpy.ops.render.render` operator |
| Model faces backwards in Roblox | Blender −Y front becomes Roblox +Z | Turn 180° about Y, or author facing +Y |
| Parts flying apart in the EditableMesh preview | Parts moved to their bounding-box centres | Keep the parts' CFrame at the origin |
