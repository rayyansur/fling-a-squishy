"""Squishies v2 (DESIGN "Art direction": soft and round, smooth shading, the same face on every
one). One model per type; the game recolours "Body" with the subtype's colour and "Accent" with
its garnish colour, so 8 models cover all 48 subtypes. Built about 2 studs wide with the base at
Z = 0 (the client scales each to its type's size). Front faces Blender -Y.

The face (two ink eyes with a white shine, blush, a small smile) is placed by ray casting onto the
finished body, so it sits on the surface of every shape.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _squishy import obj_from, xf  # noqa: E402

SIDES = 28
INK, WHITE, BLUSH = "#2B1B4A", "#FFFFFF", "#FF9EC7"
BODY_GREY, ACCENT_GREY = "#E8E8E8", "#BBBBBB"  # recoloured in game

ROBLOX_MATERIALS = {"Body": "SmoothPlastic", "Accent": "SmoothPlastic", "Eyes": "SmoothPlastic",
                    "Shine": "SmoothPlastic", "Blush": "SmoothPlastic", "Mouth": "SmoothPlastic"}


def M(kit, hexc, rough=0.45):
    return kit.mat(f"sq{hexc}{rough}", hexc, rough)


def smooth_profile(points, steps=4):
    """Catmull-Rom through (r, z) control points: a soft silhouette from a few numbers."""
    out = []
    pts = [points[0]] + points + [points[-1]]
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2
                                    + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in range(2)))
    out.append(points[-1])
    return [(max(0.0, r), z) for r, z in out]


def lathe(bpy, name, profile, mat, sides=SIDES, sx=1.0, sy=1.0, n=2.0, wobble=None, center=(0, 0, 0), rot=(0, 0, 0), smooth=True):
    """Revolve (r, z) rings; r = 0 at either end closes it. wobble(angle, z) -> radius factor
    (pleats, puffs). n = 2 round, 4 a rounded square."""
    verts, faces, rings = [], [], []
    for r, z in profile:
        if r <= 1e-6:
            rings.append([len(verts)])
            verts.append((0, 0, z))
            continue
        idx = []
        for j in range(sides):
            a = 2 * math.pi * j / sides
            c, s = math.cos(a), math.sin(a)
            f = wobble(a, z) if wobble else 1.0
            px = r * f * sx * math.copysign(abs(c) ** (2 / n), c)
            py = r * f * sy * math.copysign(abs(s) ** (2 / n), s)
            idx.append(len(verts))
            verts.append((px, py, z))
        rings.append(idx)
    for k in range(len(rings) - 1):
        a, b = rings[k], rings[k + 1]
        if len(a) == 1 and len(b) > 1:
            for j in range(sides):
                faces.append((a[0], b[(j + 1) % sides], b[j]))
        elif len(a) > 1 and len(b) == 1:
            for j in range(sides):
                faces.append((a[j], a[(j + 1) % sides], b[0]))
        elif len(a) > 1 and len(b) > 1:
            for j in range(sides):
                j1 = (j + 1) % sides
                faces.append((a[j], a[j1], b[j1], b[j]))
    verts = [xf(v, center, (1, 1, 1), rot) for v in verts]
    return obj_from(bpy, name, verts, faces, mat, smooth)


def blob(bpy, name, r, center, mat, scale=(1, 1, 1), rot=(0, 0, 0), sides=16, stacks=10):
    prof = []
    for i in range(stacks + 1):
        ph = -math.pi / 2 + math.pi * i / stacks
        prof.append((r * math.cos(ph) if 0 < i < stacks else 0.0, r * math.sin(ph)))
    o = lathe(bpy, name, prof, mat, sides=sides, center=(0, 0, 0))
    for v in o.data.vertices:
        x, y, z = v.co
        v.co = xf((x * scale[0], y * scale[1], z * scale[2]), center, (1, 1, 1), rot)
    return o


def torus(bpy, name, R, r, center, mat, rot=(0, 0, 0), sides=32, rsides=10, scale=(1, 1, 1)):
    verts, faces = [], []
    for i in range(sides):
        a = 2 * math.pi * i / sides
        for j in range(rsides):
            b = 2 * math.pi * j / rsides
            x = (R + r * math.cos(b)) * math.cos(a)
            y = (R + r * math.cos(b)) * math.sin(a)
            z = r * math.sin(b)
            verts.append(xf((x * scale[0], y * scale[1], z * scale[2]), center, (1, 1, 1), rot))
    for i in range(sides):
        for j in range(rsides):
            a0 = i * rsides + j
            a1 = ((i + 1) % sides) * rsides + j
            b1 = ((i + 1) % sides) * rsides + (j + 1) % rsides
            b0 = i * rsides + (j + 1) % rsides
            faces.append((a0, a1, b1, b0))
    return obj_from(bpy, name, verts, faces, mat, True)


# ------------------------------------------------------------------ the face
def front_hit(bpy, body_objs, x, z):
    """Where a ray from the front (-Y) at (x, z) meets the body: (y, normal)."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    best = None
    for o in body_objs:
        dg = bpy.context.evaluated_depsgraph_get()
        tree = BVHTree.FromObject(o, dg)
        hit = tree.ray_cast(Vector((x, -50, z)), Vector((0, 1, 0)))
        if hit[0] is not None and (best is None or hit[0].y < best[0].y):
            best = hit
    if best is None:
        return None, None
    return best[0].y, best[1]


def face(bpy, kit, body_objs, eye_z, eye_x=0.3, size=1.0):
    ink, white, blush = M(kit, INK, 0.35), M(kit, WHITE, 0.3), M(kit, BLUSH, 0.6)
    s = size
    for side in (-1, 1):
        ex = side * eye_x * s
        y, n = front_hit(bpy, body_objs, ex, eye_z)
        if y is None:
            continue
        # tilt each feature to lie on the surface: turn about Z by the normal's sideways lean
        tilt = math.degrees(math.atan2(n.x, -n.y)) if n else 0
        blob(bpy, "Eyes", 0.13 * s, (ex, y + 0.035, eye_z), ink, scale=(0.82, 0.42, 1.25), rot=(0, 0, tilt), sides=14, stacks=8)
        blob(bpy, "Shine", 0.05 * s, (ex - 0.035 * s, y - 0.025, eye_z + 0.07 * s), white, scale=(1, 0.5, 1), rot=(0, 0, tilt), sides=10, stacks=6)
        blob(bpy, "Shine", 0.022 * s, (ex + 0.04 * s, y - 0.02, eye_z - 0.05 * s), white, scale=(1, 0.5, 1), rot=(0, 0, tilt), sides=8, stacks=4)
        bx = side * (eye_x + 0.25) * s
        bz = eye_z - 0.16 * s
        by, bn = front_hit(bpy, body_objs, bx, bz)
        if by is not None:
            btilt = math.degrees(math.atan2(bn.x, -bn.y)) if bn else 0
            blob(bpy, "Blush", 0.12 * s, (bx, by + 0.045, bz), blush, scale=(1.3, 0.3, 0.75), rot=(0, 0, btilt), sides=14, stacks=6)
    # a small smile: a short arc of tiny balls joined as one mesh
    mz = eye_z - 0.17 * s
    for k in range(7):
        t = (k - 3) / 3
        x = t * 0.09 * s
        z = mz - (1 - t * t) * 0.045 * s
        y, _ = front_hit(bpy, body_objs, x, z)
        if y is not None:
            blob(bpy, "Mouth", 0.026 * s, (x, y + 0.012, z), ink, sides=8, stacks=5)


# ------------------------------------------------------------------ the 8 types
def dumpling(bpy, kit, body, acc):
    # a soft bao: a broad dome with pleats gathering to a twisted top knot
    prof = smooth_profile([(0.0, 0.0), (0.86, 0.0), (1.0, 0.16), (1.02, 0.42), (0.9, 0.78), (0.62, 1.08), (0.28, 1.26), (0.0, 1.32)], 5)

    def pleats(a, z):
        w = max(0.0, min(1.0, (z - 0.45) / 0.7))
        return 1 + 0.07 * w * math.sin(14 * a)
    b = lathe(bpy, "Body", prof, body, wobble=pleats)
    # the twist on top (accent)
    lathe(bpy, "Accent", smooth_profile([(0.0, 1.18), (0.2, 1.2), (0.17, 1.34), (0.08, 1.46), (0.0, 1.5)], 4), acc, sides=16,
          wobble=lambda a, z: 1 + 0.18 * math.sin(5 * a + z * 9))
    return [b], 0.62


def butter(bpy, kit, body, acc):
    # a rounded butter block (a soft superellipse) with a melting pat on top
    prof = smooth_profile([(0.0, 0.0), (0.92, 0.0), (1.0, 0.08), (1.02, 0.3), (1.02, 0.82), (0.98, 1.0), (0.86, 1.06), (0.0, 1.08)], 4)
    b = lathe(bpy, "Body", prof, body, n=4.5, sy=0.78, sides=32)
    pat = smooth_profile([(0.0, 1.03), (0.62, 1.03), (0.66, 1.08), (0.58, 1.16), (0.3, 1.2), (0.0, 1.21)], 4)
    lathe(bpy, "Accent", pat, acc, n=3.0, sy=0.85, sides=24, wobble=lambda a, z: 1 + 0.08 * math.sin(3 * a + 1.3))
    # two drips running down the front edge
    for x, l in ((-0.42, 0.32), (0.28, 0.22)):
        blob(bpy, "Accent", 0.09, (x, -0.79, 1.02 - l / 2), acc, scale=(1, 0.8, 1 + l * 5), sides=10, stacks=6)
    return [b], 0.6


def boba(bpy, kit, body, acc):
    # a round glossy pearl, a little squashed, with a syrup drizzle cap
    prof = [(math.cos(-math.pi / 2 + math.pi * i / 16) * 1.0 if 0 < i < 16 else 0.0, 0.96 + 0.96 * math.sin(-math.pi / 2 + math.pi * i / 16)) for i in range(17)]
    b = lathe(bpy, "Body", prof, body, sides=SIDES)
    cap = smooth_profile([(0.0, 1.62), (0.48, 1.56), (0.62, 1.42), (0.56, 1.5), (0.3, 1.78), (0.0, 1.86)], 4)
    lathe(bpy, "Accent", cap, acc, sides=24, wobble=lambda a, z: 1 + 0.16 * max(0.0, math.sin(6 * a)) * (1.7 - z) * 3)
    # a big soft highlight
    blob(bpy, "Shine", 0.2, (-0.42, -0.72, 1.36), M(kit, WHITE, 0.3), scale=(0.9, 0.3, 0.6), rot=(0, 0, -30), sides=12, stacks=6)
    return [b], 0.9


def mochi(bpy, kit, body, acc):
    # a soft daifuku: wide, low, slumped, with a little blossom on top
    prof = smooth_profile([(0.0, 0.0), (0.98, 0.0), (1.1, 0.12), (1.06, 0.36), (0.86, 0.72), (0.5, 0.98), (0.0, 1.06)], 5)
    b = lathe(bpy, "Body", prof, body)
    for i in range(5):
        a = 2 * math.pi * i / 5
        blob(bpy, "Accent", 0.15, (0.15 * math.cos(a), 0.15 * math.sin(a) + 0.12, 1.06), acc, scale=(1, 1, 0.38), sides=12, stacks=6)
    blob(bpy, "Pollen", 0.07, (0, 0.12, 1.1), M(kit, "#FFD23F", 0.4), sides=10, stacks=6)
    return [b], 0.46


def gummy(bpy, kit, body, acc):
    # a gummy bear: belly, head, ears, stubby arms and feet (all one "Body")
    bel = smooth_profile([(0.0, 0.18), (0.62, 0.2), (0.78, 0.48), (0.74, 0.9), (0.52, 1.16), (0.0, 1.22)], 4)
    parts = [lathe(bpy, "Body", bel, body, sy=0.84)]
    parts.append(blob(bpy, "Body", 0.58, (0, 0, 1.52), body, scale=(1.05, 0.9, 0.92), sides=24, stacks=12))
    for s in (-1, 1):
        parts.append(blob(bpy, "Body", 0.2, (s * 0.42, 0.04, 1.98), body, scale=(1, 0.7, 1), sides=14, stacks=8))
        parts.append(blob(bpy, "Body", 0.22, (s * 0.72, -0.12, 0.86), body, scale=(0.85, 0.85, 1.25), rot=(0, s * -35, 0), sides=14, stacks=8))
        parts.append(blob(bpy, "Body", 0.27, (s * 0.38, -0.1, 0.2), body, scale=(1, 1.15, 0.8), sides=14, stacks=8))
    # a lighter belly patch and a muzzle (accent)
    blob(bpy, "Accent", 0.36, (0, -0.55, 0.66), acc, scale=(1, 0.32, 1.2), sides=16, stacks=8)
    blob(bpy, "Accent", 0.2, (0, -0.47, 1.36), acc, scale=(1.3, 0.55, 0.8), sides=14, stacks=8)
    return parts, 1.58


def cloud(bpy, kit, body, acc):
    # a cloud: a cluster of puffs on a flat-ish base, a rainbow tint underneath
    puffs = [((0.0, 0.0, 0.78), 0.72), ((-0.62, 0.05, 0.56), 0.5), ((0.62, 0.05, 0.58), 0.52),
             ((-0.32, 0.12, 1.2), 0.46), ((0.34, 0.1, 1.22), 0.5), ((0.0, 0.3, 1.45), 0.4)]
    parts = [blob(bpy, "Body", r, c, body, scale=(1, 0.88, 0.9), sides=22, stacks=11) for c, r in puffs]
    blob(bpy, "Accent", 0.72, (0, 0.05, 0.3), acc, scale=(1.45, 0.75, 0.42), sides=22, stacks=10)
    return parts, 0.86


def crystal(bpy, kit, body, acc):
    # a cut gem: an octagonal crown and pavilion (flat facets), a gold setting band
    def ring(r, z, k, twist=0.0):
        return [(r * math.cos(2 * math.pi * (j + twist) / k), r * 0.82 * math.sin(2 * math.pi * (j + twist) / k), z) for j in range(k)]
    k = 8
    verts = [(0, 0, 0.0)] + ring(0.98, 0.78, k) + ring(0.98, 1.02, k) + ring(0.6, 1.5, k, 0.5) + [(0, 0, 1.56)]
    faces = []
    for j in range(k):
        j1 = (j + 1) % k
        faces.append((0, 1 + j1, 1 + j))
        faces.append((1 + j, 1 + j1, 1 + k + j1, 1 + k + j))
        faces.append((1 + k + j, 1 + k + j1, 1 + 2 * k + j))
        faces.append((1 + k + j1, 1 + 2 * k + j1, 1 + 2 * k + j))
        faces.append((1 + 2 * k + j, 1 + 2 * k + j1, 1 + 3 * k))
    b = obj_from(bpy, "Body", verts, faces, body, False)
    lathe(bpy, "Accent", [(0.0, 0.75), (1.03, 0.76), (1.03, 0.9), (0.0, 0.9)], acc, sides=8, sy=0.82, smooth=False)
    return [b], 1.18


def galaxy(bpy, kit, body, acc):
    # a little planet with a tilted ring and two stars
    prof = [(math.cos(-math.pi / 2 + math.pi * i / 16) * 0.9 if 0 < i < 16 else 0.0, 0.92 + 0.9 * math.sin(-math.pi / 2 + math.pi * i / 16)) for i in range(17)]
    b = lathe(bpy, "Body", prof, body)
    torus(bpy, "Accent", 1.22, 0.08, (0, 0, 0.98), acc, rot=(14, 18, 0), scale=(1, 1, 0.35))
    for c, r in (((0.62, 0.3, 1.66), 0.1), ((-0.7, 0.25, 0.5), 0.08)):
        blob(bpy, "Accent", r, c, acc, sides=8, stacks=4)
    return [b], 1.05


TYPES = {"dumpling": dumpling, "butter": butter, "boba": boba, "mochi": mochi, "gummy": gummy,
         "cloud": cloud, "crystal": crystal, "galaxy": galaxy}


def build_type(bpy, kit, kind):
    body, acc = M(kit, BODY_GREY), M(kit, ACCENT_GREY)
    objs, eye_z = TYPES[kind](bpy, kit, body, acc)
    face(bpy, kit, objs, eye_z, size=1.3)  # bigger faces read from the slingshot (critic R61, R65)
