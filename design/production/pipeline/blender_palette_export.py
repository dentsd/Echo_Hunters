# Run inside Blender (via the Blender MCP execute tool or Blender's Text Editor).
# Verified on Blender 5.3.1 with the crystal fox test (2026-12-14).
#
# Exports every mesh object in COLLECTION to a JSON file that
# studio_editablemesh_preview.luau can rebuild inside Roblox Studio WITHOUT uploading anything.
# Faces take the colour of the palette swatch their first UV lands on (palette-atlas workflow:
# every face's UVs sit in the centre of one swatch of a small sRGB PNG).
#
# Axis conversion: Blender (x, y, z) -> Roblox (x, z, -y). Right-handed on both sides, so winding is kept.
# A model whose front faces Blender -Y arrives facing Roblox +Z; turn it 180 degrees about Y
# (Roblox forward is -Z), or author with the front facing Blender +Y.

import bpy, json

COLLECTION = "CrystalFox_Opt"            # collection holding the meshes to preview
PALETTE = "T_CrystalFox_Palette"         # the palette image used by their material
OUT = r"C:\Rdev\Blender_MCP_Test\optimized\preview_mesh.json"

img = bpy.data.images[PALETTE]
N = img.size[0]
px = list(img.pixels)                    # byte image: values are sRGB, which Roblox Color3 expects


def color_at(u, v):
    x, y = min(int(u * N), N - 1), min(int(v * N), N - 1)
    k = (y * N + x) * 4
    return [round(px[k], 4), round(px[k + 1], 4), round(px[k + 2], 4)]


out = {}
for o in bpy.data.collections[COLLECTION].objects:
    if o.type != 'MESH':
        continue
    me = o.data
    me.calc_loop_triangles()
    mw = o.matrix_world
    verts = []
    for v in me.vertices:
        w = mw @ v.co
        verts.append([round(w.x, 4), round(w.z, 4), round(-w.y, 4)])
    uv = me.uv_layers.active.data
    tris, cols = [], []
    for t in me.loop_triangles:
        tris.append(list(t.vertices))
        u, v = uv[t.loops[0]].uv
        cols.append(color_at(u, v))
    out[o.name] = {"verts": verts, "tris": tris, "colors": cols}

with open(OUT, "w") as f:
    json.dump(out, f)
result = {name: {"verts": len(m["verts"]), "tris": len(m["tris"])} for name, m in out.items()}
