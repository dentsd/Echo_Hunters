# Echo Hunters v2.0 — Meadow Egg pet concepts (Dog, Cat, Bunny, Fox, Emerald Dragon).
# Run inside Blender 5.x (Blender Lab MCP):  g = {}; exec(open(PATH).read(), g); g["build"]()
# Builds everything in its own scene "MeadowV2"; other scenes are not touched.
# Faces are painted procedurally (numpy SDF shapes) into packed images, so no external textures are used.
import bpy, bmesh, math
import numpy as np
from mathutils import Vector

SCENE = "MeadowV2"
RARITY_SCALE = {"Common": 1.0, "Uncommon": 1.0, "Rare": 1.05, "Epic": 1.15, "Legendary": 1.3}


# ---------------------------------------------------------------- scene helpers
def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def mat(name, rgb, rough=0.5, metal=0.0, emit=0.0, spec=0.4):
    key = "MV2_" + name
    m = bpy.data.materials.get(key) or bpy.data.materials.new(key)
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = m.node_tree.nodes.get("Principled BSDF")
    col = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Specular IOR Level"].default_value = spec
    b.inputs["Emission Color"].default_value = col
    b.inputs["Emission Strength"].default_value = emit
    return m


def scene():
    sc = bpy.data.scenes.get(SCENE)
    if sc is None:
        sc = bpy.data.scenes.new(SCENE)
    return sc


def coll():
    sc = scene()
    return sc.collection


def link(ob):
    coll().objects.link(ob)
    return ob


def box(name, size, loc, m, parent=None, rot=(0, 0, 0), bevel=0.12, seg=3, taper=(1, 1), shift=(0, 0)):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
        if v.co.z > 0:
            v.co.x = v.co.x * taper[0] + shift[0]
            v.co.y = v.co.y * taper[1] + shift[1]
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(m)
    ob = link(bpy.data.objects.new(name, me))
    ob.parent = parent
    ob.location = loc
    ob.rotation_euler = [math.radians(a) for a in rot]
    if bevel > 0:
        md = ob.modifiers.new("Bevel", "BEVEL")
        md.width = bevel
        md.segments = seg
        md.use_clamp_overlap = True
        md.harden_normals = True
    return ob


def seg_box(name, a, b, thick, m, parent, bevel=0.1, taper=1.0):
    a, b = Vector(a), Vector(b)
    d = b - a
    tx, ty = (thick, thick) if not isinstance(thick, tuple) else thick
    ob = box(name, (tx, ty, d.length * 1.12), (a + b) / 2, m, parent, bevel=bevel, taper=(taper, taper))
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.normalized().to_track_quat("Z", "Y")
    return ob


def crystal(name, loc, size, m, parent, rot=(0, 0, 0)):
    # two tapered prisms = a faceted gem
    e = bpy.data.objects.new(name, None)
    link(e)
    e.parent = parent
    e.location = loc
    e.rotation_euler = [math.radians(a) for a in rot]
    w, h = size
    box(name + "_t", (w, w, h * 0.65), (0, 0, h * 0.32), m, e, bevel=0.02, seg=1, taper=(0.12, 0.12))
    box(name + "_b", (w, w, h * 0.35), (0, 0, -h * 0.17), m, e, rot=(180, 0, 0), bevel=0.02, seg=1, taper=(0.25, 0.25))
    return e


# ---------------------------------------------------------------- face painter (numpy SDF)
class Painter:
    def __init__(self, w, h, n=512):
        self.ax = w / h
        self.nx, self.ny = int(round(n * self.ax)), n
        xs = ((np.arange(self.nx) + 0.5) / self.nx * 2 - 1) * self.ax
        ys = (np.arange(self.ny) + 0.5) / self.ny * 2 - 1  # row 0 = bottom (Blender pixel order)
        self.X, self.Y = np.meshgrid(xs, ys)
        self.C = np.zeros((self.ny, self.nx, 3), np.float32)  # premultiplied
        self.A = np.zeros((self.ny, self.nx), np.float32)
        self.aa = 2.0 / n * 1.3

    # distances
    def ell(self, cx, cy, rx, ry, rot=0.0):
        x, y = self.X - cx, self.Y - cy
        if rot:
            c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
            x, y = x * c + y * s, -x * s + y * c
        return (np.sqrt((x / rx) ** 2 + (y / ry) ** 2) - 1) * min(rx, ry)

    def seg(self, ax, ay, bx, by, r):
        px, py, ex, ey = self.X - ax, self.Y - ay, bx - ax, by - ay
        h = np.clip((px * ex + py * ey) / (ex * ex + ey * ey), 0, 1)
        return np.sqrt((px - ex * h) ** 2 + (py - ey * h) ** 2) - r

    def poly(self, pts):  # convex, counter-clockwise
        d = None
        for i in range(len(pts)):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % len(pts)]
            ex, ey = bx - ax, by - ay
            L = math.hypot(ex, ey)
            di = ((self.X - ax) * ey - (self.Y - ay) * ex) / L
            d = di if d is None else np.maximum(d, di)
        return d

    def rbox(self, cx, cy, hx, hy, r):
        qx, qy = np.abs(self.X - cx) - (hx - r), np.abs(self.Y - cy) - (hy - r)
        return np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + np.minimum(np.maximum(qx, qy), 0) - r

    def arc(self, cx, cy, rx, ry, a0, a1, r, steps=20):
        d = None
        pts = [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / steps)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / steps))) for i in range(steps + 1)]
        for i in range(steps):
            di = self.seg(*pts[i], *pts[i + 1], r)
            d = di if d is None else np.minimum(d, di)
        return d

    def paint(self, d, rgb, a=1.0):
        m = (np.clip(0.5 - d / self.aa, 0, 1) * a).astype(np.float32)
        col = np.array(rgb, np.float32) / 255.0
        self.C = self.C * (1 - m[..., None]) + col * m[..., None]
        self.A = self.A * (1 - m) + m

    def image(self, name):
        img = bpy.data.images.get(name)
        if img:
            bpy.data.images.remove(img)
        img = bpy.data.images.new(name, self.nx, self.ny, alpha=True)
        rgb = np.where(self.A[..., None] > 1e-5, self.C / np.maximum(self.A[..., None], 1e-5), 0)
        px = np.dstack([rgb, self.A]).astype(np.float32)
        img.pixels.foreach_set(px.ravel())
        img.pack()
        return img


INK = (38, 26, 34)


def eye(p, cx, cy, rx, ry, skin, look=(0.0, -0.04), tint=(90, 150, 230), lid=None, sparkle=False, rot=0.0):
    """Original eye: white with thick dark outline, big pupil with a coloured lower crescent, two highlights.
    lid = (height, slope) draws a flat upper lid in skin colour (confident / sleepy looks)."""
    o = 0.045
    outer = p.ell(cx, cy, rx + o, ry + o, rot)
    white = p.ell(cx, cy, rx, ry, rot)
    p.paint(outer, INK)
    p.paint(white, (255, 255, 255))
    px, py = cx + look[0], cy + look[1]
    prx, pry = rx * 0.66, ry * 0.68
    pupil = np.maximum(p.ell(px, py, prx, pry), white)
    p.paint(pupil, (34, 24, 32))
    p.paint(np.maximum(p.ell(px, py - pry * 0.55, prx * 0.8, pry * 0.42), pupil), tint, 0.95)
    p.paint(np.maximum(p.ell(px - prx * 0.32, py + pry * 0.36, prx * 0.36, pry * 0.32, -20), white), (255, 255, 255))
    p.paint(np.maximum(p.ell(px + prx * 0.38, py - pry * 0.3, prx * 0.15, pry * 0.13), white), (255, 255, 255))
    if sparkle:
        sx, sy, s = px + prx * 0.05, py + pry * 0.62, prx * 0.16
        p.paint(np.maximum(np.minimum(p.seg(sx - s, sy, sx + s, sy, s * 0.18), p.seg(sx, sy - s, sx, sy + s, s * 0.18)), white), (255, 255, 255))
    if lid:
        h, slope = lid
        ly = lambda x: cy + ry * h + slope * (x - cx)
        above = -(p.Y - (cy + ry * h + slope * (p.X - cx))) / math.sqrt(1 + slope * slope)
        p.paint(np.maximum(outer, above), skin)
        x0, x1 = cx - rx - o, cx + rx + o
        p.paint(np.maximum(p.seg(x0, ly(x0), x1, ly(x1), o * 0.9), outer - o * 0.2), INK)


def blush(p, x, y, rx=0.16, ry=0.08, col=(255, 140, 160), a=0.55):
    p.paint(p.ell(-x, y, rx, ry), col, a)
    p.paint(p.ell(x, y, rx, ry), col, a)


def decal(name, img, w, h, loc, parent, rot=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    me.from_pydata([(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for i, c in enumerate([(0, 0), (1, 0), (1, 1), (0, 1)]):
        uv.data[i].uv = c
    m = bpy.data.materials.new("MV2_" + name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    t.interpolation = "Cubic"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
    b.inputs["Roughness"].default_value = 0.45
    b.inputs["Specular IOR Level"].default_value = 0.4
    try:
        m.surface_render_method = "BLENDED"
    except Exception:
        pass
    me.materials.append(m)
    ob = link(bpy.data.objects.new(name, me))
    ob.parent = parent
    ob.location = loc
    ob.rotation_euler = [math.radians(a) for a in rot]
    return ob


def root(name, rarity):
    e = link(bpy.data.objects.new(name, None))
    e["rarity"] = rarity
    return e


def feet(r, W, D, m_front, m_back=None, h=0.3, s=0.46):
    for i, (x, y) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        box("%s_foot%d" % (r.name, i), (s, s, h), (x * (W / 2 - s / 2 - 0.08), y * (D / 2 - s / 2 - 0.1), h / 2), m_front if y < 0 else (m_back or m_front), r, bevel=0.1)


# ---------------------------------------------------------------- pets
def dog(name="Dog"):
    W, H, D, F = 2.0, 1.85, 1.75, 0.22
    zc = F + H / 2
    r = root(name, "Common")
    fur, cream, ear, nose = mat("dog_fur", (214, 140, 72)), mat("dog_cream", (252, 234, 200)), mat("dog_ear", (112, 66, 40)), mat("ink", INK, 0.35)
    box(name + "_body", (W, D, H), (0, 0, zc), fur, r, bevel=0.22)
    feet(r, W, D, cream)
    # muzzle block + nose
    mz_y = -D / 2 - 0.12
    box(name + "_muzzle", (0.98, 0.42, 0.5), (0, mz_y, zc - 0.42), cream, r, bevel=0.15)
    box(name + "_nose", (0.36, 0.2, 0.2), (0, mz_y - 0.2, zc - 0.25), nose, r, bevel=0.08)
    # floppy ears hanging off the top edges
    for s in (-1, 1):  # soft floppy ears: fold over the top edge, then hang away from the head
        box(name + "_earcap%d" % s, (0.56, 0.7, 0.22), (s * (W / 2 - 0.16), -0.05, zc + H / 2 + 0.02), ear, r, rot=(0, s * 18, 0), bevel=0.1)
        box(name + "_ear%d" % s, (0.26, 0.64, 1.05), (s * (W / 2 + 0.2), -0.05, zc + 0.3), ear, r, rot=(0, s * -22, 0), bevel=0.12, taper=(1, 0.85))
    # short curved tail
    seg_box(name + "_tail1", (0, D / 2 - 0.05, zc + 0.1), (0, D / 2 + 0.3, zc + 0.45), 0.3, fur, r)
    seg_box(name + "_tail2", (0, D / 2 + 0.3, zc + 0.45), (0, D / 2 + 0.38, zc + 0.8), 0.26, cream, r)
    # face: eyes + brows on the body front, mouth on the muzzle front
    fw, fh = W - 2 * F * 0.85, H - 2 * F * 0.85
    p = Painter(fw, fh)
    for s in (-1, 1):
        eye(p, s * 0.43, 0.2, 0.28, 0.33, (214, 140, 72), look=(-s * 0.03, -0.05), tint=(140, 90, 50))
        p.paint(p.ell(s * 0.42, 0.72, 0.13, 0.075, s * -12), (120, 70, 40))  # friendly round brows
    blush(p, 0.72, -0.2)
    decal(name + "_face", p.image("MV2_dog_face"), fw, fh, (0, -D / 2 - 0.004, zc), r)
    q = Painter(0.78, 0.36)
    q.paint(q.arc(-0.2, 0.15, 0.2, 0.3, 200, 340, 0.06), INK)
    q.paint(q.arc(0.2, 0.15, 0.2, 0.3, 200, 340, 0.06), INK)
    q.paint(q.seg(0, 0.5, 0, 0.12, 0.06), INK)
    q.paint(np.maximum(q.ell(0.12, -0.38, 0.16, 0.24), q.Y + 0.2), (240, 100, 120))  # tongue
    decal(name + "_mouth", q.image("MV2_dog_mouth"), 0.78, 0.36, (0, mz_y - 0.215, zc - 0.47), r)
    return r


def cat(name="Cat"):
    W, H, D, F = 2.0, 1.7, 1.7, 0.22
    zc = F + H / 2
    r = root(name, "Uncommon")
    fur, stripe, cream, pink = mat("cat_fur", (255, 176, 92)), mat("cat_stripe", (226, 118, 50)), mat("cat_cream", (255, 240, 210)), mat("cat_pink", (255, 150, 172))
    box(name + "_body", (W, D, H), (0, 0, zc), fur, r, bevel=0.22)
    feet(r, W, D, cream, fur, h=0.26, s=0.4)
    for s in (-1, 1):  # triangular ears with pink inner
        box(name + "_ear%d" % s, (0.66, 0.32, 0.62), (s * 0.6, 0.05, zc + H / 2 + 0.24), fur, r, rot=(0, s * 10, 0), bevel=0.06, taper=(0.08, 0.5), shift=(s * 0.08, 0))
        box(name + "_earin%d" % s, (0.4, 0.08, 0.4), (s * 0.6, -0.12, zc + H / 2 + 0.2), pink, r, rot=(0, s * 10, 0), bevel=0.03, taper=(0.1, 1), shift=(s * 0.05, 0))
    for i, x in enumerate((-0.42, 0, 0.42)):  # tabby stripes over the head and down the back
        box(name + "_stripe%d" % i, (0.16, D * 0.72, 0.06), (x, 0.1, zc + H / 2 + 0.005), stripe, r, bevel=0.03)
        box(name + "_bstripe%d" % i, (0.16, 0.06, H * 0.5), (x, D / 2 + 0.005, zc + 0.25), stripe, r, bevel=0.03)
    pts = [(0.55, D / 2 - 0.1, zc - 0.45), (0.62, D / 2 + 0.38, zc - 0.25), (0.65, D / 2 + 0.5, zc + 0.3), (0.6, D / 2 + 0.32, zc + 0.78), (0.5, D / 2 + 0.05, zc + 0.95)]
    for i in range(4):
        seg_box(name + "_tail%d" % i, pts[i], pts[i + 1], 0.3 if i < 3 else 0.28, stripe if i % 2 else fur, r, bevel=0.09)
    fw, fh = W - 2 * F * 0.85, H - 2 * F * 0.85
    p = Painter(fw, fh)
    p.paint(np.minimum(p.ell(-0.24, -0.5, 0.34, 0.27), p.ell(0.24, -0.5, 0.34, 0.27)), (255, 240, 210))  # cheeks
    for x, a in ((-0.22, -14), (0, 0), (0.22, 14)):  # forehead tabby marks
        p.paint(p.seg(x, 0.78, x * 1.2, 0.58, 0.045), (226, 118, 50))
    for s in (-1, 1):
        eye(p, s * 0.46, 0.12, 0.29, 0.33, (255, 176, 92), look=(0.06, 0.07), tint=(110, 200, 120), sparkle=True)
        for k, dy in enumerate((0.03, -0.06)):  # whiskers
            p.paint(p.seg(s * 0.62, -0.42 + dy, s * 1.0, -0.36 + dy * 2.2, 0.018), INK, 0.8)
    p.paint(p.poly([(-0.09, -0.3), (0.09, -0.3), (0, -0.4)][::-1]), (240, 110, 140))
    p.paint(p.arc(-0.09, -0.42, 0.09, 0.08, 190, 350, 0.025), INK)
    p.paint(p.arc(0.09, -0.42, 0.09, 0.08, 190, 350, 0.025), INK)
    p.paint(np.maximum(p.ell(0.07, -0.57, 0.07, 0.1), p.Y + 0.5), (245, 105, 130))  # blep
    blush(p, 0.78, -0.22, 0.12, 0.07)
    decal(name + "_face", p.image("MV2_cat_face"), fw, fh, (0, -D / 2 - 0.004, zc), r)
    return r


def bunny(name="Bunny"):
    W, H, D, F = 1.9, 1.75, 1.7, 0.24
    zc = F + H / 2
    r = root(name, "Rare")
    fur, pink, inner = mat("bun_fur", (252, 248, 242)), mat("bun_pink", (255, 160, 186)), mat("bun_inner", (255, 182, 200))
    box(name + "_body", (W, D, H), (0, 0, zc), fur, r, bevel=0.26)
    feet(r, W, D, fur, h=0.26, s=0.44)
    top = zc + H / 2
    # left ear straight, right ear bends forward at the tip (signature silhouette)
    box(name + "_earL", (0.42, 0.26, 1.45), (-0.45, 0.05, top + 0.62), fur, r, rot=(0, -8, 0), bevel=0.19)
    box(name + "_earLin", (0.22, 0.06, 1.05), (-0.45, -0.1, top + 0.62), inner, r, rot=(0, -8, 0), bevel=0.09)
    box(name + "_earR", (0.42, 0.26, 0.95), (0.47, 0.05, top + 0.4), fur, r, rot=(0, 8, 0), bevel=0.17)
    box(name + "_earRin", (0.22, 0.06, 0.7), (0.47, -0.1, top + 0.42), inner, r, rot=(0, 8, 0), bevel=0.08)
    seg_box(name + "_earRtip", (0.53, 0.0, top + 0.78), (0.95, -0.12, top + 1.12), (0.42, 0.26), fur, r, bevel=0.17)
    box(name + "_tail", (0.6, 0.55, 0.55), (0, D / 2 + 0.12, zc - 0.25), fur, r, bevel=0.25, seg=4)
    fw, fh = W - 2 * F * 0.85, H - 2 * F * 0.85
    p = Painter(fw, fh)
    for s in (-1, 1):
        eye(p, s * 0.45, 0.14, 0.29, 0.34, (252, 248, 242), look=(-s * 0.02, -0.03), tint=(230, 110, 160), sparkle=True)
    blush(p, 0.74, -0.22, 0.17, 0.09, a=0.75)
    p.paint(p.ell(0, -0.3, 0.1, 0.07), (240, 110, 150))
    p.paint(p.seg(0, -0.34, 0, -0.44, 0.022), INK)
    p.paint(p.arc(-0.08, -0.44, 0.08, 0.07, 190, 350, 0.022), INK)
    p.paint(p.arc(0.08, -0.44, 0.08, 0.07, 190, 350, 0.022), INK)
    for x in (-0.045, 0.045):  # two little front teeth
        t = p.rbox(x, -0.56, 0.042, 0.06, 0.015)
        p.paint(t - 0.02, INK)
        p.paint(t, (255, 255, 255))
    decal(name + "_face", p.image("MV2_bunny_face"), fw, fh, (0, -D / 2 - 0.004, zc), r)
    return r


def fox(name="Fox"):
    W, H, D, F = 2.0, 1.85, 1.8, 0.22
    zc = F + H / 2
    r = root(name, "Epic")
    fur, cream, dark = mat("fox_fur", (255, 128, 36)), mat("fox_cream", (255, 242, 222)), mat("fox_dark", (62, 40, 44))
    box(name + "_body", (W, D, H), (0, 0, zc), fur, r, bevel=0.22)
    feet(r, W, D, dark, h=0.3, s=0.46)
    top = zc + H / 2
    for s in (-1, 1):  # big pointed ears: orange base, dark tip, cream inside
        box(name + "_ear%d" % s, (0.74, 0.34, 0.72), (s * 0.58, 0.05, top + 0.3), fur, r, rot=(0, s * 12, 0), bevel=0.06, taper=(0.42, 0.6))
        box(name + "_eartip%d" % s, (0.32, 0.22, 0.42), (s * 0.64, 0.05, top + 0.84), dark, r, rot=(0, s * 12, 0), bevel=0.04, taper=(0.05, 0.4))
        box(name + "_earin%d" % s, (0.42, 0.08, 0.5), (s * 0.58, -0.13, top + 0.28), cream, r, rot=(0, s * 12, 0), bevel=0.03, taper=(0.3, 1))
    # big swept tail: chunky orange segments ending in a cream tip
    # sweeps out to the side so it shows from the front and doesn't poke up between the ears
    # one bushy tapered tail (thin root, fat middle) + cream tip
    a, b = Vector((0.35, D / 2 - 0.1, zc - 0.5)), Vector((1.05, D / 2 + 0.7, zc + 0.55))
    c = b + (b - a).normalized() * 0.55
    seg_box(name + "_tail", a, b, 0.5, fur, r, bevel=0.2, taper=1.7)
    seg_box(name + "_tailtip", b, c, 0.85, cream, r, bevel=0.25, taper=0.45)
    fw, fh = W - 2 * F * 0.85, H - 2 * F * 0.85
    p = Painter(fw, fh)
    # cream triangular cheek markings meeting at the nose
    p.paint(p.poly([(-1.0, -0.02), (-0.06, -0.48), (0.0, -1.0), (-1.0, -1.0)]), (255, 242, 222))
    p.paint(p.poly([(1.0, -0.02), (1.0, -1.0), (0.0, -1.0), (0.06, -0.48)]), (255, 242, 222))
    for s in (-1, 1):
        eye(p, s * 0.45, 0.18, 0.29, 0.33, (255, 128, 36), look=(s * 0.03, 0.0), tint=(250, 170, 60))
        p.paint(p.arc(s * 0.47, 0.6, 0.2, 0.1, 30, 150, 0.04), (150, 60, 20))  # raised, sure-of-itself brows
    p.paint(p.rbox(0, -0.42, 0.12, 0.075, 0.06), INK)
    grin = np.maximum(p.ell(0.04, -0.52, 0.26, 0.2), p.Y + 0.52 - 0.12 * (p.X - 0.04))  # confident open grin, higher on one side
    p.paint(grin + 0.025, INK)
    p.paint(grin, (130, 40, 50))
    p.paint(np.maximum(p.ell(0.06, -0.7, 0.14, 0.07), grin), (240, 100, 120))
    blush(p, 0.74, -0.14, 0.12, 0.06, a=0.4)
    decal(name + "_face", p.image("MV2_fox_face"), fw, fh, (0, -D / 2 - 0.004, zc), r)
    return r


def dragon(name="EmeraldDragon"):
    W, H, D, F = 2.0, 1.85, 1.85, 0.22
    zc = F + H / 2
    r = root(name, "Legendary")
    skin, dark, belly = mat("drg_skin", (44, 196, 112)), mat("drg_dark", (24, 132, 84)), mat("drg_belly", (214, 246, 178))
    gold = mat("gold", (255, 198, 70), rough=0.3, metal=0.85)
    gem = mat("emerald", (90, 255, 170), rough=0.12, emit=2.2, spec=0.8)
    wingm = mat("drg_wing", (120, 232, 186))
    box(name + "_body", (W, D, H), (0, 0, zc), skin, r, bevel=0.22)
    feet(r, W, D, dark, h=0.3, s=0.46)
    for x in (-0.66, 0.66):  # gold claws on the front feet
        for k in (-1, 0, 1):
            box(name + "_claw%.1f%d" % (x, k), (0.08, 0.1, 0.1), (x + k * 0.13, -D / 2 + 0.06, 0.06), gold, r, bevel=0.03)
    box(name + "_belly", (W * 0.7, D * 0.7, 0.08), (0, 0, F + 0.005), belly, r, bevel=0.03)  # underside (front belly is painted)
    top = zc + H / 2
    for s in (-1, 1):  # small gold horns, swept back
        box(name + "_horn%d" % s, (0.24, 0.26, 0.62), (s * 0.5, 0.18, top + 0.22), gold, r, rot=(-28, s * 14, 0), bevel=0.05, taper=(0.18, 0.18))
        # short stepped wings: a bar plus three membrane "feathers"
        wing = link(bpy.data.objects.new(name + "_wing%d" % s, None))
        wing.parent = r
        wing.location = (s * (W / 2 - 0.1), 0.35, zc + 0.5)
        wing.rotation_euler = (math.radians(-5), math.radians(s * -28), math.radians(s * 35))
        box(name + "_wbar%d" % s, (0.85, 0.16, 0.18), (s * 0.42, 0, 0.3), dark, wing, bevel=0.07)
        box(name + "_wtip%d" % s, (0.2, 0.2, 0.2), (s * 0.86, 0, 0.32), gold, wing, bevel=0.07)
        for k, (x, h) in enumerate(((0.16, 0.6), (0.44, 0.5), (0.7, 0.38))):  # one solid scalloped membrane
            box(name + "_wmem%d_%d" % (s, k), (0.3, 0.09, h), (s * x, 0, 0.3 - h / 2), wingm, wing, bevel=0.08, taper=(1.05, 1))
    for i, (y, z) in enumerate(((-0.35, top), (0.15, top), (0.62, top - 0.08), (D / 2 + 0.02, zc + 0.45), (D / 2 + 0.02, zc + 0.05))):  # dorsal spikes
        back = i >= 3
        box(name + "_spike%d" % i, (0.12, 0.3, 0.3) if not back else (0.12, 0.3, 0.26), (0, y + (0.1 if back else 0), z + (0 if back else 0.1)), dark, r, rot=(90 if back else 0, 0, 0), bevel=0.03, taper=(0.3, 0.15))
    pts = [(0, D / 2 - 0.1, zc - 0.5), (0.25, D / 2 + 0.45, zc - 0.55), (0.55, D / 2 + 0.8, zc - 0.3), (0.62, D / 2 + 0.85, zc + 0.15)]
    for i, t in enumerate((0.5, 0.4, 0.3)):
        seg_box(name + "_tail%d" % i, pts[i], pts[i + 1], t, skin if i != 1 else dark, r, bevel=0.1)
    crystal(name + "_tailgem", (0.63, D / 2 + 0.86, zc + 0.36), (0.32, 0.55), gem, r, rot=(-10, 10, 0))
    crystal(name + "_browgem", (0, -D / 2 - 0.02, zc + 0.66), (0.22, 0.3), gem, r, rot=(90, 0, 0))
    fw, fh = W - 2 * F * 0.85, H - 2 * F * 0.85
    p = Painter(fw, fh)
    p.paint(p.rbox(0, -0.82, 0.62, 0.36, 0.3), (214, 246, 178))  # light belly / chin panel
    for z in (-0.72, -0.9):
        p.paint(p.seg(-0.42, z, 0.42, z, 0.012), (170, 215, 140))
    for s in (-1, 1):
        eye(p, s * 0.44, 0.14, 0.3, 0.34, (44, 196, 112), look=(-s * 0.02, -0.02), tint=(255, 196, 70), sparkle=True)
        p.paint(p.arc(s * 0.46, 0.6, 0.2, 0.1, 25, 155, 0.045), (16, 96, 60))  # eager raised brows
        p.paint(p.ell(s * 0.1, -0.34, 0.035, 0.025), (16, 96, 60))  # nostrils
    mouth = np.maximum(p.ell(0, -0.5, 0.3, 0.16), p.Y + 0.5)  # open happy grin
    p.paint(mouth + 0.03, INK)
    p.paint(mouth, (120, 30, 50))
    p.paint(np.maximum(p.ell(0, -0.68, 0.17, 0.08), mouth), (240, 100, 120))
    for s in (-1, 1):
        p.paint(p.poly([(s * 0.2 - 0.05, -0.5), (s * 0.2 + 0.05, -0.5), (s * 0.2, -0.6)][:: (1 if s < 0 else 1)][::-1]), (255, 255, 255))
    blush(p, 0.72, -0.28, 0.12, 0.06, a=0.35)
    decal(name + "_face", p.image("MV2_dragon_face"), fw, fh, (0, -D / 2 - 0.004, zc), r)
    return r


PETS = [dog, cat, bunny, fox, dragon]


# ---------------------------------------------------------------- staging
def player(name="Player", loc=(0, 0, 0)):
    r = link(bpy.data.objects.new(name, None))
    r.location = loc
    skin, shirt, pants = mat("pl_skin", (245, 205, 150)), mat("pl_shirt", (70, 140, 230)), mat("pl_pants", (60, 70, 90))
    box(name + "_legL", (0.95, 0.95, 2.0), (-0.5, 0, 1.0), pants, r, bevel=0.03)
    box(name + "_legR", (0.95, 0.95, 2.0), (0.5, 0, 1.0), pants, r, bevel=0.03)
    box(name + "_torso", (2.0, 1.0, 2.0), (0, 0, 3.0), shirt, r, bevel=0.03)
    box(name + "_armL", (0.95, 0.95, 2.0), (-1.5, 0, 3.0), skin, r, bevel=0.03)
    box(name + "_armR", (0.95, 0.95, 2.0), (1.5, 0, 3.0), skin, r, bevel=0.03)
    box(name + "_head", (1.2, 1.2, 1.2), (0, 0, 4.6), skin, r, bevel=0.12)
    return r


def stage():
    sc = scene()
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    sc.render.image_settings.file_format = "PNG"
    sc.view_settings.view_transform = "Standard"
    try:
        sc.eevee.taa_render_samples = 64
    except Exception:
        pass
    w = bpy.data.worlds.get("MV2_World") or bpy.data.worlds.new("MV2_World")
    try:
        w.use_nodes = True
    except Exception:
        pass
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.42, 0.66, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.9
    sc.world = w
    sun = bpy.data.lights.new("MV2_Sun", "SUN")
    sun.energy = 3.6
    sun.angle = math.radians(4)
    sun.color = (1.0, 0.96, 0.88)
    so = link(bpy.data.objects.new("MV2_Sun", sun))
    so.rotation_euler = (math.radians(42), math.radians(-18), math.radians(-32))
    g = box("MV2_Ground", (400, 400, 1), (0, 0, -0.5), mat("grass", (118, 204, 96), rough=0.95, spec=0.2), bevel=0)
    cam = bpy.data.cameras.new("MV2_Cam")
    co = link(bpy.data.objects.new("MV2_Cam", cam))
    sc.camera = co
    return co


def aim(cam, loc, target, lens=50):
    cam.location = loc
    cam.data.lens = lens
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y")


def build():
    sc = bpy.data.scenes.get(SCENE)
    if sc:  # rebuild from scratch: remove only this scene's own objects
        for ob in list(sc.collection.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
    stage()
    roots = []
    for i, fn in enumerate(PETS):
        r = fn()
        s = RARITY_SCALE[r["rarity"]]
        r.scale = (s, s, s)
        r.location = (-7.6 + i * 3.8, 0, 0)
        roots.append(r.name)
    return {"pets": roots, "objects": len(scene().collection.objects)}


def set_yaw(deg):
    for ob in scene().collection.objects:
        if ob.type == "EMPTY" and "rarity" in ob.keys():
            ob.rotation_euler = (0, 0, math.radians(deg))


def render(path):
    sc = scene()
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True, scene=sc.name)
    return path
