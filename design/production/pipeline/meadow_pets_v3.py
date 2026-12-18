# Echo Hunters — Meadow Egg pets v3 ("sim style", owner reference: Tap Simulator inventory screenshots, 2026-12-15).
# Principles taken (not copied): crisp rounded cube = whole pet, face painted LOW on the front with wide half-lidded
# "attitude" eyes + coloured irises + tiny mouth, glossy plastic with a soft top-to-bottom gradient, BIG curved organic
# features (horns, antlers, tails, wings, tufts) that break the cube silhouette, feet almost hidden.
# Run in Blender:  g = {}; exec(open(PATH).read(), g); g["build"]()   (needs meadow_pets_v2.py next to it)
import bpy, math, os
import numpy as np
from mathutils import Vector

HERE = r"C:\Rdev\Echo_Hunters\design\production\pipeline"
exec(open(os.path.join(HERE, "meadow_pets_v2.py")).read(), globals())
SCENE = "MeadowV3"


def scene():
    return bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)


def coll():
    return scene().collection


def link(ob):
    coll().objects.link(ob)
    return ob


def mat(name, rgb, rough=0.36, metal=0.0, emit=0.0, spec=0.55, grad=True):
    """Glossy toy plastic with a soft vertical gradient (darker at the bottom of each part)."""
    key = "MV3_" + name
    m = bpy.data.materials.get(key)
    if m:
        return m
    m = bpy.data.materials.new(key)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    col = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Specular IOR Level"].default_value = spec
    b.inputs["Emission Color"].default_value = col
    b.inputs["Emission Strength"].default_value = emit
    if grad:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["To Min"].default_value = 0.68
        mr.inputs["To Max"].default_value = 1.1
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs["A"].default_value = col
        nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
        nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
        nt.links.new(mr.outputs["Result"], mix.inputs["B"])
        nt.links.new(mix.outputs["Result"], b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = col
    return m


def tube(name, pts, radii, m, parent, res=3):
    """Smooth tapered tube through pts (curved horns, antlers, tails, tufts)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = 1.0
    cu.bevel_resolution = res
    cu.resolution_u = 10
    cu.use_fill_caps = True
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(pts) - 1)
    for bp, p, r in zip(sp.bezier_points, pts, radii):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = "AUTO"
        bp.radius = r
    cu.materials.append(m)
    ob = link(bpy.data.objects.new(name, cu))
    ob.parent = parent
    return ob


def membrane(name, outline, thick, m, parent):
    """Flat wing/fin membrane from a 2-D outline in the XZ plane (fan triangulated), given thickness."""
    me = bpy.data.meshes.new(name)
    verts = [(x, 0, z) for x, z in outline]
    me.from_pydata(verts, [], [list(range(len(verts)))])
    me.materials.append(m)
    ob = link(bpy.data.objects.new(name, me))
    ob.parent = parent
    s = ob.modifiers.new("Solid", "SOLIDIFY")
    s.thickness = thick
    s.offset = 0
    bv = ob.modifiers.new("Bevel", "BEVEL")
    bv.width = thick * 0.45
    bv.segments = 2
    for p in me.polygons:
        p.use_smooth = True
    return ob


# ---------------------------------------------------------------- the "sim" face
def sim_eye(p, cx, cy, rx, ry, skin, iris, lid=None, look=(0.0, 0.0), wide=False):
    """Wide eye low on the face: thin outline, shaded white, big coloured iris, small pupil, 2 highlights,
    and an optional thick upper lid line (lid = (height 0..1 of ry, slope)) for attitude."""
    rx, ry, cy = rx * 1.12, ry * 1.12, cy - 0.1  # reference faces: eyes big and low
    o = 0.03
    outer = p.ell(cx, cy, rx + o, ry + o)
    white = p.ell(cx, cy, rx, ry)
    p.paint(outer, (40, 30, 40))
    p.paint(white, (255, 255, 255))
    p.paint(np.maximum(p.ell(cx, cy - ry * 0.75, rx * 1.1, ry * 0.55), white), (205, 214, 232), 0.7)  # lower shade
    ix, iy = cx + look[0], cy + look[1] - ry * 0.05
    ir = ry * (0.82 if wide else 0.74)
    ring = np.maximum(p.ell(ix, iy, ir * 0.92, ir), white)
    p.paint(ring, tuple(int(c * 0.45) for c in iris))
    p.paint(np.maximum(p.ell(ix, iy, ir * 0.8, ir * 0.88), white), iris)
    p.paint(np.maximum(p.ell(ix, iy - ir * 0.35, ir * 0.62, ir * 0.42), white), tuple(min(255, int(c * 1.25 + 40)) for c in iris), 0.85)
    p.paint(np.maximum(p.ell(ix, iy + ir * 0.05, ir * 0.36, ir * 0.42), white), (25, 20, 30))
    p.paint(np.maximum(p.ell(ix - ir * 0.35, iy + ir * 0.4, ir * 0.3, ir * 0.24, -25), white), (255, 255, 255))
    p.paint(np.maximum(p.ell(ix + ir * 0.42, iy - ir * 0.32, ir * 0.12, ir * 0.12), white), (255, 255, 255))
    if lid:
        h, slope = lid
        line = cy + ry * h + slope * (p.X - cx)
        above = -(p.Y - line) / math.sqrt(1 + slope * slope)
        p.paint(np.maximum(outer, above), skin)
        x0, x1 = cx - rx - 0.05, cx + rx + 0.07
        ly = lambda x: cy + ry * h + slope * (x - cx)
        p.paint(np.maximum(p.seg(x0, ly(x0), x1, ly(x1), 0.042), p.ell(cx, cy, rx + 0.1, ry + 0.35)), (40, 26, 34))


def small_mouth(p, y, kind="cat", tongue=False, fangs=False, nose=(60, 40, 45)):
    p.paint(p.poly([(-0.05, y + 0.1), (0.05, y + 0.1), (0, y + 0.04)][::-1]), nose)
    p.paint(p.seg(0, y + 0.06, 0, y, 0.016), (40, 26, 34))
    if kind == "cat":
        p.paint(p.arc(-0.055, y, 0.055, 0.05, 190, 350, 0.016), (40, 26, 34))
        p.paint(p.arc(0.055, y, 0.055, 0.05, 190, 350, 0.016), (40, 26, 34))
    else:  # open little grin
        g = np.maximum(p.ell(0, y - 0.02, 0.12, 0.08), p.Y - (y - 0.005))
        p.paint(g + 0.014, (40, 26, 34))
        p.paint(g, (130, 40, 55))
    if tongue:
        p.paint(np.maximum(p.ell(0.03, y - 0.07, 0.04, 0.06), p.Y - (y - 0.035)), (240, 105, 130))
    if fangs:
        for s in (-1, 1):
            p.paint(p.poly([(s * 0.07 - 0.025, y - 0.005), (s * 0.07 + 0.025, y - 0.005), (s * 0.07, y - 0.075)][::-1]), (255, 255, 255))


def face(name, r, W, H, D, F, draw, img):
    fw, fh = W - 2 * F * 0.8, H - 2 * F * 0.8
    p = Painter(fw, fh)
    draw(p)
    decal(name + "_face", p.image(img), fw, fh, (0, -D / 2 - 0.004, F + H / 2 - 0.02), r)


def body(r, name, W, H, D, m, F=0.16):
    return box(name + "_body", (W, D, H), (0, 0, 0.14 + H / 2), m, r, bevel=F, seg=4)


def stubs(r, name, W, D, m):  # feet almost hidden under the cube
    for i, (x, y) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        box("%s_foot%d" % (name, i), (0.42, 0.42, 0.2), (x * (W / 2 - 0.36), y * (D / 2 - 0.36), 0.1), m, r, bevel=0.08)


def ear(name, r, x, z, w, h, outer, inner, tilt, lean=0.0):
    e = link(bpy.data.objects.new(name, None))
    e.parent = r
    e.location = (x, 0.1, z)
    e.rotation_euler = (math.radians(lean), math.radians(tilt), 0)
    box(name + "_o", (w, 0.16, h), (0, 0, h / 2), outer, e, bevel=0.05, taper=(0.12, 0.7))
    box(name + "_i", (w * 0.62, 0.06, h * 0.72), (0, -0.09, h * 0.38), inner, e, bevel=0.025, taper=(0.15, 1))
    return e


# ---------------------------------------------------------------- pets
def dog(name="Dog"):
    W, H, D = 2.0, 1.9, 1.85
    top = 0.14 + H
    r = root(name, "Common")
    fur, cream, dark = mat("dog_fur", (206, 136, 74)), mat("dog_cream", (250, 230, 196)), mat("dog_ear", (120, 72, 44))
    body(r, name, W, H, D, fur)
    stubs(r, name, W, D, cream)
    for s in (-1, 1):  # big soft floppy ears hanging down the sides, near the front so they frame the face
        tube(name + "_ear%d" % s, [(s * 0.62, -0.35, top - 0.02), (s * 1.08, -0.4, top - 0.25), (s * 1.14, -0.45, top - 0.95)], [0.32, 0.34, 0.24], dark, r)
    tube(name + "_tail", [(0, D / 2 - 0.1, 0.9), (0, D / 2 + 0.3, 1.2), (0.1, D / 2 + 0.35, 1.65)], [0.17, 0.15, 0.1], fur, r)
    tube(name + "_tuft", [(-0.15, -0.2, top - 0.05), (0.0, -0.3, top + 0.22), (0.18, -0.45, top + 0.28)], [0.15, 0.1, 0.03], fur, r)

    def draw(p):
        p.paint(np.minimum(p.ell(-0.17, -0.7, 0.3, 0.24), p.ell(0.17, -0.7, 0.3, 0.24)), (250, 230, 196))  # muzzle patch
        p.paint(p.ell(0.5, -0.08, 0.46, 0.44), (176, 110, 58))  # darker patch around one eye (dog marking)
        for s in (-1, 1):  # relaxed half-lidded "sure, buddy" look
            sim_eye(p, s * 0.47, -0.05, 0.31, 0.27, (206, 136, 74) if s < 0 else (176, 110, 58), (110, 170, 235), lid=(0.5, 0.0), look=(-s * 0.03, 0))
        p.paint(p.rbox(0, -0.5, 0.11, 0.07, 0.06), (45, 32, 36))
        p.paint(p.ell(-0.035, -0.47, 0.04, 0.02), (255, 255, 255), 0.8)
        small_mouth(p, -0.66, "cat", tongue=True, nose=(45, 32, 36))
    face(name, r, W, H, D, 0.16, draw, "MV3_dog_face")
    return r


def cat(name="Cat"):
    W, H, D = 2.0, 1.8, 1.8
    top = 0.14 + H
    r = root(name, "Uncommon")
    fur, stripe, cream, pink = mat("cat_fur", (255, 170, 80)), mat("cat_stripe", (222, 110, 40)), mat("cat_cream", (255, 238, 210)), mat("cat_pink", (255, 150, 172))
    body(r, name, W, H, D, fur)
    stubs(r, name, W, D, cream)
    for s in (-1, 1):
        ear(name + "_ear%d" % s, r, s * 0.6, top - 0.05, 0.72, 0.8, fur, pink, s * 14)
    for i, x in enumerate((-0.42, 0, 0.42)):
        box(name + "_stripe%d" % i, (0.15, D * 0.8, 0.05), (x, 0.08, top + 0.005), stripe, r, bevel=0.025)
    tube(name + "_tail", [(0.5, D / 2 - 0.05, 0.5), (0.75, D / 2 + 0.45, 0.8), (0.65, D / 2 + 0.5, 1.6), (0.35, D / 2 + 0.3, 2.05)], [0.2, 0.2, 0.18, 0.12], stripe, r)

    def draw(p):
        p.paint(np.minimum(p.ell(-0.18, -0.62, 0.3, 0.22), p.ell(0.18, -0.62, 0.3, 0.22)), (255, 238, 210))
        for x in (-0.2, 0, 0.2):
            p.paint(p.seg(x, 0.82, x * 1.25, 0.55, 0.04), (222, 110, 40))
        for s in (-1, 1):  # mischievous: lids slope up toward the outside
            sim_eye(p, s * 0.48, -0.08, 0.32, 0.28, (255, 170, 80), (90, 200, 110), lid=(0.5, s * 0.2), look=(s * 0.04, 0.02))
            for dy in (0.0, -0.08):
                p.paint(p.seg(s * 0.66, -0.55 + dy, s * 1.0, -0.5 + dy * 2.2, 0.014), (60, 40, 40), 0.85)
        small_mouth(p, -0.55, "cat", tongue=True, nose=(240, 110, 140))
    face(name, r, W, H, D, 0.16, draw, "MV3_cat_face")
    return r


def bunny(name="Bunny"):
    W, H, D = 1.9, 1.8, 1.75
    top = 0.14 + H
    r = root(name, "Rare")
    fur, inner = mat("bun_fur", (252, 248, 244)), mat("bun_inner", (255, 176, 198))
    body(r, name, W, H, D, fur)
    stubs(r, name, W, D, fur)
    tube(name + "_earL", [(-0.42, 0.1, top - 0.1), (-0.5, 0.12, top + 0.8), (-0.48, 0.1, top + 1.45)], [0.24, 0.26, 0.16], fur, r)
    tube(name + "_earR", [(0.42, 0.1, top - 0.1), (0.5, 0.12, top + 0.75), (0.85, -0.25, top + 1.05), (1.05, -0.55, top + 0.95)], [0.24, 0.26, 0.24, 0.15], fur, r)
    tube(name + "_earLin", [(-0.42, -0.08, top + 0.15), (-0.5, -0.1, top + 0.8), (-0.48, -0.08, top + 1.3)], [0.1, 0.13, 0.07], inner, r)
    tube(name + "_earRin", [(0.42, -0.08, top + 0.15), (0.5, -0.1, top + 0.72)], [0.1, 0.12], inner, r)
    box(name + "_tail", (0.62, 0.55, 0.58), (0, D / 2 + 0.12, 0.6), fur, r, bevel=0.26, seg=4)

    def draw(p):
        for s in (-1, 1):  # Rare but sweet: big open eyes, no lid
            sim_eye(p, s * 0.47, -0.08, 0.31, 0.31, (252, 248, 244), (230, 100, 160), wide=True, look=(-s * 0.03, 0))
        blush(p, 0.78, -0.42, 0.16, 0.08, a=0.6)
        small_mouth(p, -0.52, "cat", nose=(240, 110, 150))
        for x in (-0.04, 0.04):
            t = p.rbox(x, -0.63, 0.036, 0.055, 0.012)
            p.paint(t - 0.018, (40, 26, 34))
            p.paint(t, (255, 255, 255))
    face(name, r, W, H, D, 0.16, draw, "MV3_bunny_face")
    return r


def fox(name="Fox"):
    W, H, D = 2.0, 1.9, 1.85
    top = 0.14 + H
    r = root(name, "Epic")
    fur, cream, dark = mat("fox_fur", (255, 122, 32)), mat("fox_cream", (255, 242, 224)), mat("fox_dark", (60, 38, 44))
    body(r, name, W, H, D, fur)
    stubs(r, name, W, D, dark)
    for s in (-1, 1):
        e = ear(name + "_ear%d" % s, r, s * 0.6, top - 0.06, 0.8, 1.05, fur, cream, s * 12)
        box(name + "_eartip%d" % s, (0.24, 0.17, 0.32), (0, 0, 0.95), dark, e, bevel=0.03, taper=(0.1, 0.6))
    tube(name + "_tail", [(0.35, D / 2 - 0.1, 0.5), (0.9, D / 2 + 0.45, 0.7), (1.35, D / 2 + 0.55, 1.35)], [0.28, 0.52, 0.45], fur, r)
    tube(name + "_tailtip", [(1.35, D / 2 + 0.55, 1.3), (1.42, D / 2 + 0.5, 1.75), (1.3, D / 2 + 0.3, 2.05)], [0.45, 0.36, 0.05], cream, r)

    def draw(p):
        p.paint(p.poly([(-1.0, -0.2), (-0.08, -0.5), (0.0, -1.0), (-1.0, -1.0)]), (255, 242, 224))
        p.paint(p.poly([(1.0, -0.2), (1.0, -1.0), (0.0, -1.0), (0.08, -0.5)]), (255, 242, 224))
        for s in (-1, 1):  # confident smirk: lids slope down toward the centre a little
            sim_eye(p, s * 0.47, -0.04, 0.32, 0.27, (255, 122, 32), (255, 175, 40), lid=(0.45, s * 0.16), look=(s * 0.02, 0))
        small_mouth(p, -0.5, "grin", nose=(50, 32, 38))
    face(name, r, W, H, D, 0.16, draw, "MV3_fox_face")
    return r


def dragon(name="EmeraldDragon"):
    W, H, D = 2.0, 1.95, 1.9
    top = 0.14 + H
    r = root(name, "Legendary")
    skin, dark, belly = mat("drg_skin", (40, 196, 108)), mat("drg_dark", (22, 120, 74)), mat("drg_belly", (214, 246, 178))
    gold = mat("gold", (255, 196, 64), rough=0.22, metal=0.9, grad=False)
    gem = mat("emerald", (90, 255, 170), rough=0.1, emit=2.4, spec=0.9, grad=False)
    wingm = mat("drg_wing", (120, 232, 170))
    body(r, name, W, H, D, skin)
    stubs(r, name, W, D, dark)
    for s in (-1, 1):  # big curved golden horns
        tube(name + "_horn%d" % s, [(s * 0.55, 0.1, top - 0.08), (s * 0.72, 0.4, top + 0.35), (s * 0.82, 0.9, top + 0.55), (s * 0.75, 1.3, top + 0.5)], [0.19, 0.14, 0.07, 0.01], gold, r)
        # bat wing: bone + scalloped membrane, swept back and up
        w = link(bpy.data.objects.new(name + "_wing%d" % s, None))
        w.parent = r
        w.location = (s * (W / 2 - 0.05), 0.45, 1.25)
        w.rotation_euler = (0, 0, math.radians(s * -30))
        w.scale = (s, 1, 1)
        membrane(name + "_wmem%d" % s, [(0, 0.15), (0.6, 0.55), (1.35, 0.95), (1.6, 0.6), (1.25, 0.2), (1.05, 0.38), (0.8, -0.05), (0.55, 0.15), (0.3, -0.2), (0, -0.25)], 0.07, wingm, w)
        tube(name + "_wbone%d" % s, [(0, 0, 0.15), (0.6, 0, 0.6), (1.35, 0, 1.0)], [0.08, 0.07, 0.05], dark, w)
    for i in range(5):  # spiky hair crest on top
        x = -0.4 + i * 0.2
        tube(name + "_spike%d" % i, [(x, -0.1, top - 0.05), (x * 1.2, 0.1 + abs(x) * 0.2, top + 0.42 - abs(x) * 0.3)], [0.14, 0.01], dark, r)
    tube(name + "_tail", [(0, D / 2 - 0.1, 0.4), (0.4, D / 2 + 0.6, 0.35), (0.75, D / 2 + 0.85, 0.75), (0.6, D / 2 + 0.75, 1.15)], [0.32, 0.26, 0.18, 0.1], skin, r)
    crystal(name + "_tailgem", (0.6, D / 2 + 0.75, 1.32), (0.3, 0.5), gem, r, rot=(-10, 10, 0))
    crystal(name + "_browgem", (0, -D / 2 - 0.02, top - 0.32), (0.2, 0.28), gem, r, rot=(90, 0, 0))

    def draw(p):
        p.paint(p.rbox(0, -0.86, 0.55, 0.3, 0.28), (214, 246, 178))
        for s in (-1, 1):  # fierce but cute: steep lids toward the centre, red-gold iris
            sim_eye(p, s * 0.47, -0.08, 0.33, 0.29, (40, 196, 108), (235, 70, 60), lid=(0.4, s * 0.32), look=(-s * 0.03, 0))
            p.paint(p.ell(s * 0.09, -0.48, 0.03, 0.02), (16, 96, 60))
        small_mouth(p, -0.58, "cat", fangs=True, nose=(30, 110, 70))
    face(name, r, W, H, D, 0.16, draw, "MV3_dragon_face")
    return r


PETS = [dog, cat, bunny, fox, dragon]


def goldify():
    """Golden-variant preview: every body material → glossy gold, faces untouched (same meshes)."""
    g = mat("variant_gold", (255, 200, 60), rough=0.2, metal=0.85, grad=False)
    for ob in scene().collection.objects:
        base = ob.name.split(".")[0]  # names may carry .001 suffixes when other scenes hold the same names
        if ob.type in ("MESH", "CURVE") and not base.endswith(("_face", "_mouth")) and "gem" not in base and not base.startswith("MV2_"):
            for i in range(len(ob.data.materials)):
                ob.data.materials[i] = g


def build():
    sc = bpy.data.scenes.get(SCENE)
    if sc:
        for ob in list(sc.collection.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
    stage()
    for i, fn in enumerate(PETS):
        rt = fn()
        s = RARITY_SCALE[rt["rarity"]]
        rt.scale = (s, s, s)
        rt.location = (-7.6 + i * 3.8, 0, 0)
    return {"objects": len(scene().collection.objects)}
