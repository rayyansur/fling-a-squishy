"""Yard landmarks (DESIGN "Map": each stage reads from afar by its own silhouette): one tall themed
tower per stage, the stage's squishy stands on top as a statue (placed by the game at TOP[k]), a
themed gate over each yard's entrance, butterflies and the guide arrow.

Blender: Z up, front faces -Y (game -Z, the street). Base at Z = 0. "Accent" = the stage colour.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402

ROBLOX_MATERIALS = materials_for()

# where the statue stands on each landmark (studs above the base); the game reads this too
TOP = {1: 13.0, 2: 14.0, 3: 15.5, 4: 15.0, 5: 14.5, 6: 15.0, 7: 16.0, 8: 12.0}


def plinth(f, r=4.2):
    """A round stepped stone plinth every landmark stands on (0 .. 1.2)."""
    f.lathe("Stone", [(0, 0), (r, 0), (r, 0.5), (r - 0.4, 0.6), (r - 0.4, 1.0), (r - 0.7, 1.2), (0, 1.2)], steps=32)
    f.torus("Accent", r - 0.2, 0.18, 0, 0, 0.55, major=40, minor=8)


def lm1(f):  # a tower of steamer baskets with lids
    plinth(f)
    z = 1.2
    for j, (r, h) in enumerate(((3.4, 2.6), (3.1, 2.5), (2.8, 2.4), (2.5, 2.3))):
        f.cyl("Wood", r, h, 0, 0, z, sides=28)
        for dz in (0.35, h - 0.35):
            f.torus("WoodDark", r + 0.02, 0.14, 0, 0, z + dz, major=32, minor=6)
        f.cyl("Accent", r + 0.05, 0.4, 0, 0, z + h / 2 - 0.2, sides=28, bevel=0)
        z += h
    f.lathe("Wood", [(0, z), (2.7, z), (2.4, z + 0.8), (1.0, z + 1.3), (0, z + 1.4)], steps=28)
    f.ball("WoodDark", 0.4, 0, 0, z + 1.3, segs=12)
    for a in range(3):
        t = a * 2.1 + 0.4
        f.ball("White", 0.7 - a * 0.1, 1.5 * math.cos(t), 1.5 * math.sin(t), z + 1.2 + a * 0.5, segs=12)


def lm2(f):  # a butter churn windmill with sails
    plinth(f)
    f.lathe("Cream", [(0, 1.2), (3.0, 1.2), (3.1, 2.0), (2.5, 9.0), (2.6, 9.4), (0, 9.4)], steps=28)
    for z in (3.0, 6.0):
        f.torus("Accent", 2.95 - (z - 1.2) * 0.075, 0.18, 0, 0, z, major=32, minor=8)
    f.cone("Accent", 3.0, 0.2, 3.8, 0, 0, 9.4, sides=24)
    f.box("WoodDark", 1.2, 0.3, 1.8, 0, -2.7, 1.25, bevel=0.1)
    f.cyl("Steel", 0.4, 1.4, 0, -2.4, 7.2, sides=16, axis="y")
    for j in range(4):
        a = j * math.pi / 2 + math.pi / 4
        cx, cz = 3.4 * math.cos(a), 7.2 + 3.4 * math.sin(a)
        f.box("White", 1.3, 0.12, 5.0, cx, -3.1, cz - 2.5, bevel=0, rot=(0, -math.degrees(a) + 90, 0))
    f.ball("Gold", 0.55, 0, -3.15, 7.2, segs=12)


def lm3(f):  # a giant boba cup with a straw
    plinth(f)
    f.lathe("Glass", [(0, 1.2), (2.4, 1.2), (3.2, 11.0), (0, 11.0)], steps=32)
    f.lathe("Accent", [(0, 1.3), (2.35, 1.3), (2.9, 8.0), (0, 8.0)], steps=32)
    for j in range(14):
        a = j * 2.4
        r = 1.0 + (j % 3) * 0.55
        f.ball("Ink", 0.45, r * math.cos(a), r * math.sin(a) - 0.6, 1.8 + (j % 4) * 0.5, segs=10)
    f.lathe("White", [(0, 11.0), (3.35, 11.0), (3.35, 11.4), (2.6, 12.6), (0, 13.0)], steps=32)
    f.tube("Pink", [(0.8, 0.4, 8.0), (1.0, 0.5, 14.0), (2.0, 0.8, 16.0)], 0.4)


def lm4(f):  # a three-roof pagoda
    plinth(f)
    z = 1.2
    for j, (w, h) in enumerate(((5.6, 3.0), (4.6, 2.8), (3.6, 2.6))):
        f.box("Cream", w * 0.7, w * 0.7, h, 0, 0, z, bevel=0.3)
        f.lathe("Accent", [(0, z + h), (w * 0.72, z + h - 0.3), (w * 0.62, z + h + 0.1), (w * 0.3, z + h + 0.9), (0, z + h + 1.0)], steps=4)
        for sx in (-1, 1):
            for sy in (-1, 1):
                f.ball("Gold", 0.25, sx * w * 0.48, sy * w * 0.48, z + h - 0.15, segs=8)
        f.box("WoodDark", w * 0.25, 0.1, h * 0.6, 0, -w * 0.35 - 0.02, z + 0.3, bevel=0)
        z += h + 0.9
    f.cyl("Gold", 0.18, 1.4, 0, 0, z - 0.2, sides=10)
    f.ball("Gold", 0.4, 0, 0, z + 1.2, segs=10)


def lm5(f):  # a stack of gumdrops
    plinth(f)
    z = 1.2
    for j, (r, role) in enumerate(((3.2, "Accent"), (2.6, "Orange"), (2.1, "Coral"), (1.6, "Accent"))):
        f.lathe(role, [(0, z), (r, z), (r * 1.02, z + r * 0.4), (r * 0.75, z + r * 1.05), (r * 0.35, z + r * 1.3), (0, z + r * 1.35)], steps=28)
        for k in range(8):
            a = k * math.pi / 4 + j * 0.4
            f.ball("White", 0.16, r * 0.9 * math.cos(a), r * 0.9 * math.sin(a), z + r * 0.55, scale=(1, 1, 0.6), segs=6)
        z += r * 1.2


def lm6(f):  # a column of cloud puffs with a rainbow
    plinth(f)
    for j in range(6):
        z = 2.4 + j * 2.0
        r = 2.6 - j * 0.2
        for k in range(5):
            a = k * 2 * math.pi / 5 + j
            f.ball("White", r * 0.62, r * 0.55 * math.cos(a), r * 0.55 * math.sin(a), z, segs=14)
    for j, role in enumerate(("Coral", "Orange", "Gold", "Lime", "Sky", "Grape")):
        R = 5.6 - j * 0.42
        pts = [(R * math.cos(math.pi * t / 10), -0.4, 2.0 + R * math.sin(math.pi * t / 10)) for t in range(11)]
        f.kit.tube(role, pts, 0.22, f.m(role), res=1, steps=2)


def lm7(f):  # a crystal spire cluster
    plinth(f)

    def crystal(role, r, h, x, y, tilt):
        o = f.cone(role, r, 0.0, h, x, y, 1.0, sides=6)
        import mathutils
        m = (mathutils.Matrix.Translation((x, y, 1.0)) @ mathutils.Euler((math.radians(tilt[0]), math.radians(tilt[1]), 0)).to_matrix().to_4x4()
             @ mathutils.Matrix.Translation((-x, -y, -1.0)))
        o.data.transform(m)
        return o

    crystal("Accent", 1.8, 15.0, 0, 0, (0, 0))
    crystal("Glass", 1.2, 9.0, 1.9, 0.4, (8, 14))
    crystal("Accent", 1.0, 7.0, -1.8, 0.6, (10, -16))
    crystal("Glow", 0.8, 5.5, 0.3, -1.9, (-16, 4))
    crystal("Glass", 0.9, 6.0, -0.6, 2.0, (14, -4))


def lm8(f):  # a rocket on a launch pad
    plinth(f)
    f.lathe("White", [(0, 1.2), (1.9, 1.2), (2.2, 3.0), (2.2, 8.0), (1.6, 10.4), (0.6, 11.6), (0, 12.0)], steps=28)
    f.torus("Accent", 2.2, 0.22, 0, 0, 5.0, major=32, minor=8)
    f.torus("Accent", 2.12, 0.22, 0, 0, 8.0, major=32, minor=8)
    f.cyl("SteelDark", 0.85, 0.2, 0, -2.15, 6.5, sides=24, axis="y", bevel=0)
    f.cyl("Glass", 0.62, 0.22, 0, -2.2, 6.5, sides=24, axis="y", bevel=0)
    for j in range(3):
        a = j * 2 * math.pi / 3 + math.pi / 2
        f.box("Accent", 0.3, 1.8, 3.0, 2.4 * math.cos(a), 2.4 * math.sin(a), 1.2, bevel=0.1, rot=(0, 0, math.degrees(a) + 90))
    f.cone("Orange", 1.4, 0.6, 1.0, 0, 0, 0.2, sides=20)
    for j in range(6):
        a = j * math.pi / 3
        f.ball("Gold", 0.35, 3.8 * math.cos(a), 3.8 * math.sin(a), 1.4, segs=10)


def gate(f):
    """The yard's entrance gate (inner width 12, 9.5 tall): two round striped pillars with ball
    tops, a rounded beam with a sign panel (the game writes the stage name on a part there)."""
    for s in (-1, 1):
        x = s * 6.9
        f.lathe("Stone", [(0, 0), (1.25, 0), (1.25, 0.6), (1.0, 0.8), (0, 0.8)], steps=24, x=x)
        f.cyl("White", 0.85, 7.4, x, 0, 0.8, sides=24)
        for z in (1.8, 3.6, 5.4, 7.2):
            f.cyl("Accent", 0.88, 0.7, x, 0, z, sides=24, bevel=0)
        f.ball("Gold", 1.05, x, 0, 9.5, segs=16)
    f.box("Accent", 15.6, 1.4, 1.6, 0, 0, 7.9, bevel=0.6)
    f.box("White", 9.6, 0.5, 2.6, 0, -0.55, 7.4, bevel=0.25)
    for x in (-5.6, 5.6):
        f.ball("Gold", 0.35, x, -0.7, 8.7, segs=10)


def butterfly(f):
    """A butterfly (1.4 wide) with "Petal" wings the game recolours, wings slightly raised."""
    f.ball("Ink", 0.12, 0, 0, 0.3, scale=(1, 3.2, 1), segs=8)
    for s in (-1, 1):
        f.ball("Petal", 0.42, s * 0.42, -0.12, 0.42, scale=(1.0, 0.8, 0.12), segs=10)
        f.ball("Petal", 0.3, s * 0.34, 0.32, 0.36, scale=(1.0, 0.8, 0.12), segs=10)


def guide_arrow(f):
    """A puffy arrow pointing down (the next pad to buy), 3 wide, 4 tall, tip at Z = 0."""
    pts = [(0, 0), (1.5, 1.6), (0.6, 1.6), (0.6, 4.0), (-0.6, 4.0), (-0.6, 1.6), (-1.5, 1.6)]
    n = len(pts)
    v = [(x, -0.35, z) for x, z in pts] + [(x, 0.35, z) for x, z in pts]
    fc = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        fc.append((i, n + i, n + j, j))
    o = f.poly("Accent", v, fc)
    bev = o.modifiers.new("bev", "BEVEL")
    bev.width = 0.2
    bev.segments = 3
    f.bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    f.bpy.context.view_layer.objects.active = o
    f.bpy.ops.object.modifier_apply(modifier=bev.name)


BUILDERS = {**{f"lm{k}": globals()[f"lm{k}"] for k in range(1, 9)}, "d_gate": gate, "d_butterfly": butterfly,
            "guide_arrow": guide_arrow}


def build(bpy, kit, name):
    BUILDERS[name](F(bpy, kit))
