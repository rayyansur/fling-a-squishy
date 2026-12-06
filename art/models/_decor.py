"""Yard decor (10_plots scatters these per stage): generic garden and street props, one themed
plant and one themed lamp per stage. "Accent" is painted the stage's colour in game and "Petal"
a flower colour per placement. Origin = base centre; front = -Y."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402
import _props as P  # noqa: E402

ROBLOX_MATERIALS = materials_for()


def bush(f):
    for dx, dy, dz, r in ((0, 0, 1.0, 1.2), (0.9, 0.2, 0.8, 0.9), (-0.9, -0.1, 0.8, 0.95), (0.2, -0.6, 0.7, 0.8), (-0.2, 0.6, 1.5, 0.8)):
        f.ball("Leaf" if r > 0.9 else "LeafLight", r, dx, dy, dz, segs=12)
    for dx, dy, dz in ((0.6, -0.8, 1.1), (-0.7, -0.6, 1.3), (0.1, -0.7, 1.7)):
        f.ball("Petal", 0.16, dx, dy, dz, segs=8)


def flowerbed(f):
    f.box("WoodDark", 6, 2.4, 0.6, 0, 0, 0, bevel=0.15)
    f.box("Rock", 5.6, 2.0, 0.1, 0, 0, 0.55, bevel=0)
    for i in range(10):
        x = -2.3 + (i % 5) * 1.15
        y = -0.5 + (i // 5) * 1.0
        f.cyl("Leaf", 0.05, 0.6, x, y, 0.6, sides=6, bevel=0)
        f.ball("Petal" if i % 3 else "Gold", 0.28, x, y, 1.3, scale=(1, 1, 0.7), segs=8)
        f.ball("LeafLight", 0.18, x + 0.2, y, 0.8, scale=(1.4, 0.6, 0.5), segs=6)


def rock(f):
    f.ball("Stone", 1.3, 0, 0, 0.6, scale=(1.3, 1.0, 0.8), segs=10)
    f.ball("Stone", 0.8, 1.1, 0.4, 0.4, scale=(1.1, 1.0, 0.8), segs=8)
    f.ball("LeafLight", 0.5, -0.9, -0.6, 0.2, scale=(1.4, 1.0, 0.6), segs=8)


def fence(f):
    # a 6-stud picket run: posts, rails and rounded pickets
    for x in (-3, 3):
        f.box("White", 0.4, 0.4, 2.6, x, 0, 0, bevel=0.1)
        f.ball("Accent", 0.28, x, 0, 2.75, segs=8)
    for z in (0.7, 1.8):
        f.box("White", 6, 0.18, 0.3, 0, 0.12, z, bevel=0)
    for i in range(9):
        x = -2.4 + i * 0.6
        f.box("White", 0.35, 0.12, 2.0, x, -0.05, 0.2, bevel=0)
        f.ball("White", 0.17, x, -0.05, 2.2, scale=(1, 0.4, 1), segs=6)


def bench(f):
    P.bench(f, 0, 0, 0, 4, "Accent")


def picnic(f):
    P.table(f, 0, 0, 0, 4, 2.2, h=2.0, top="Wood", legs="WoodDark")
    for sy in (-1, 1):
        f.box("Wood", 4, 0.9, 0.25, 0, sy * 1.6, 1.0, bevel=0.06)
        for sx in (-1.5, 1.5):
            f.cyl("WoodDark", 0.1, 1.0, sx, sy * 1.6, 0, sides=6, bevel=0)
    f.box("Petal", 1.8, 1.8, 0.06, 0, 0, 2.0, bevel=0)
    P.cup(f, -0.5, 0, 2.06, "Accent")
    P.cup(f, 0.6, 0.3, 2.06, "Gold")


def signpost(f):
    f.cyl("WoodDark", 0.2, 5.0, 0, 0, 0, sides=10)
    for i, (z, yaw, role) in enumerate(((4.2, 15, "Accent"), (3.3, -20, "Cream"), (2.4, 30, "Gold"))):
        with P.turned(f, 0, 0, yaw):
            f.box(role, 3.0, 0.2, 0.7, 0.9, -0.2, z, bevel=0.05)
            f.poly(role, [(2.4, -0.3, z), (2.4, -0.3, z + 0.7), (2.9, -0.3, z + 0.35)], [(0, 1, 2)])
    f.ball("Accent", 0.3, 0, 0, 5.1, segs=8)


def crates(f):
    P.crates(f, -0.8, 0, 0)
    P.sack(f, 1.9, -0.9, 0)


def barrels(f):
    P.barrel(f, 0, 0, 0)
    P.barrel(f, 1.5, 0.4, 0, "Accent")
    f.box("Wood", 1.6, 1.6, 0.2, 0.75, 0.2, 2.0, bevel=0.05)


def planter(f):
    f.box("Accent", 3, 1.4, 1.2, 0, 0, 0, bevel=0.3)
    f.box("Cream", 3.2, 1.6, 0.25, 0, 0, 1.1, bevel=0.1)
    for i in range(5):
        x = -1.1 + i * 0.55
        f.ball("Leaf" if i % 2 else "LeafLight", 0.45, x, 0, 1.6, segs=8)
        f.ball("Petal", 0.2, x + 0.1, -0.35, 1.9, segs=6)


def fountain(f):
    f.lathe("Stone", [(0, 0), (3.2, 0), (3.3, 0.2), (3.3, 1.0), (3.0, 1.1), (2.8, 0.6), (0, 0.6)], steps=28)
    f.cyl("Water", 2.85, 0.3, 0, 0, 0.6, sides=28, bevel=0)
    f.lathe("Stone", [(0, 0.6), (0.5, 0.6), (0.35, 2.4), (1.3, 2.7), (1.4, 2.9), (0.3, 2.9), (0.25, 3.6), (0, 3.6)], steps=20)
    f.cyl("Water", 1.15, 0.12, 0, 0, 2.75, sides=20, bevel=0)
    f.ball("Water", 0.35, 0, 0, 3.9, scale=(1, 1, 1.4), segs=10)
    f.torus("Accent", 3.25, 0.12, 0, 0, 1.0, major=36, minor=6)


def flowers(f):
    for i in range(7):
        a = i * 2.4
        r = 0.3 + (i % 3) * 0.35
        x, y = r * math.cos(a), r * math.sin(a)
        h = 0.7 + (i % 3) * 0.25
        f.cyl("Leaf", 0.04, h, x, y, 0, sides=5, bevel=0)
        for j in range(5):
            b = j * 2 * math.pi / 5
            f.ball("Petal" if i % 2 else "White", 0.13, x + 0.15 * math.cos(b), y + 0.15 * math.sin(b), h, scale=(1, 1, 0.5), segs=6)
        f.ball("Gold", 0.08, x, y, h + 0.03, segs=6)


def cart(f):
    f.box("Accent", 3.2, 2, 1.2, 0, 0, 0.8, bevel=0.2)
    for sx in (-1, 1):
        f.cyl("WoodDark", 0.65, 0.3, sx * 1.1, -1.1, 0.65, sides=16, axis="y")
        f.cyl("WoodDark", 0.65, 0.3, sx * 1.1, 1.1, 0.65, sides=16, axis="y")
    f.tube("WoodDark", [(1.6, -0.6, 1.6), (3.0, -0.6, 1.2)], 0.08, smooth=False)
    f.tube("WoodDark", [(1.6, 0.6, 1.6), (3.0, 0.6, 1.2)], 0.08, smooth=False)
    P.sack(f, -0.6, 0, 2.0, "Cream")
    P.sack(f, 0.6, 0.2, 2.0, "Gold")


# ------------------------------------------------------------------ themed plants
def bamboo(f):
    for i, (x, y, h) in enumerate(((0, 0, 7), (0.8, 0.4, 5.6), (-0.6, 0.5, 6.2), (0.3, -0.7, 4.8))):
        f.cyl("LeafLight", 0.22, h, x, y, 0, sides=10, bevel=0)
        for z in range(1, int(h), 1):
            f.cyl("Leaf", 0.25, 0.12, x, y, z * 1.0, sides=10, bevel=0)
        for s in (-1, 1):
            f.ball("Leaf", 0.5, x + s * 0.5, y, h - 0.5 - (i % 2) * 1.2, scale=(1.5, 0.4, 0.3), segs=6)


def sunflower(f):
    for i, (x, y, h) in enumerate(((0, 0, 4.2), (1.2, 0.3, 3.4), (-1.1, 0.2, 3.7))):
        f.cyl("Leaf", 0.12, h, x, y, 0, sides=8, bevel=0)
        f.ball("LeafLight", 0.5, x + 0.4, y, h * 0.45, scale=(1.4, 0.3, 0.6), segs=6)
        for j in range(10):
            a = j * 2 * math.pi / 10
            f.ball("Gold", 0.32, x + 0.6 * math.cos(a), y - 0.1, h + 0.6 * math.sin(a), scale=(1.1, 0.25, 0.6), segs=6)
        f.cyl("WoodDark", 0.42, 0.25, x, y - 0.15, h, sides=14, axis="y")


def palm(f):
    pts = [(0, 0, 0), (0.4, 0, 2.5), (1.0, 0, 5.0), (1.3, 0, 6.6)]
    f.tube("Wood", pts, 0.38)
    for z in (1.0, 2.2, 3.4, 4.6):
        f.torus("WoodDark", 0.36, 0.08, 0.3 + z * 0.13, 0, z, rot=(0, -12, 0), major=12, minor=4)
    for j in range(7):
        a = j * 2 * math.pi / 7
        tip = (1.3 + 3.0 * math.cos(a), 3.0 * math.sin(a), 5.6)
        f.tube("Leaf" if j % 2 else "LeafLight", [(1.3, 0, 6.6), (1.3 + 1.8 * math.cos(a), 1.8 * math.sin(a), 7.1), tip], 0.28)
    for dx, dy in ((0.2, 0.25), (-0.2, 0.2), (0, -0.3)):
        f.ball("WoodDark", 0.28, 1.3 + dx, dy, 6.3, segs=8)


def blossom(f):
    f.tube("WoodDark", [(0, 0, 0), (0.2, 0, 2.5), (-0.3, 0, 4.0), (-0.8, 0.3, 5.2)], 0.4)
    f.tube("WoodDark", [(0.1, 0, 2.8), (1.4, 0.2, 4.4)], 0.22)
    for dx, dy, dz, r in ((-0.8, 0.3, 5.6, 1.8), (1.4, 0.2, 4.9, 1.4), (0.4, -0.6, 5.9, 1.3), (-1.8, -0.3, 4.8, 1.1), (0.3, 0.9, 6.3, 1.2)):
        f.ball("Pink" if r > 1.3 else "Blush", r, dx, dy, dz, segs=12)
    for dx, dy in ((0.8, -1.2), (-1.2, -0.9), (1.6, 0.6)):
        f.ball("Blush", 0.2, dx, dy, 0.05, scale=(1, 1, 0.3), segs=6)


def gumdrop(f):
    f.cyl("White", 0.3, 3.0, 0, 0, 0, sides=12)
    for z in (0.6, 1.4, 2.2):
        f.cyl("Coral", 0.32, 0.35, 0, 0, z, sides=12, bevel=0)
    for dx, dy, dz, r, role in ((0, 0, 3.8, 1.5, "Lime"), (1.0, 0.3, 3.2, 1.0, "Coral"), (-1.0, 0.2, 3.3, 1.0, "Sky"), (0.2, -0.9, 3.4, 0.9, "Gold"), (0, 0.4, 4.8, 0.9, "Grape")):
        f.lathe(role, [(0, 0), (r, 0), (r * 0.95, r * 0.6), (r * 0.6, r * 1.1), (0, r * 1.25)], steps=14, x=dx, y=dy, z=dz - r * 0.4)


def puffs(f):
    for dx, dy, dz, r in ((0, 0, 1.4, 1.6), (1.4, 0.3, 1.1, 1.2), (-1.4, 0.1, 1.2, 1.3), (0.4, -0.8, 2.3, 1.1), (-0.5, 0.6, 2.5, 1.0)):
        f.ball("White", r, dx, dy, dz, segs=12)
    f.ball("Blush", 0.9, 0, 0, 0.5, scale=(2.0, 1.2, 0.5), segs=10)


def crystals(f):
    P.crystal(f, 0, 0, 0, 1.6, "Grape")
    P.crystal(f, 1.6, 0.6, 0, 0.9, "Sky")
    f.ball("Stone", 1.0, -0.2, 0.3, 0.1, scale=(1.6, 1.3, 0.5), segs=10)


def moonrock(f):
    f.ball("Stone", 1.6, 0, 0, 0.9, scale=(1.3, 1.1, 0.85), segs=14)
    for dx, dy, dz, r in ((0.6, -1.3, 1.2, 0.35), (-0.8, -1.1, 1.6, 0.25), (0.1, -1.45, 0.6, 0.2)):
        f.ball("SteelLight", r, dx, dy, dz, scale=(1, 0.5, 1), segs=8)
    f.ball("Glow", 0.18, 1.0, 0.8, 2.2, segs=8)
    f.ball("Glow", 0.12, -1.2, 0.6, 1.9, segs=6)


# ------------------------------------------------------------------ one themed feature per stage
# (round 89: every stage's outside decor is its own; these sit on the yard's lawn corner)
def koi_pond(f):  # Dumpling Dell
    f.lathe("Stone", [(0, 0), (4.2, 0), (4.4, 0.3), (4.3, 0.8), (3.9, 0.9), (3.7, 0.35), (0, 0.35)], steps=32)
    f.cyl("Water", 3.75, 0.2, 0, 0, 0.35, sides=32, bevel=0)
    for i, (x, y, r) in enumerate(((-1.6, 0.8, 0.9), (1.2, -1.4, 0.7), (1.9, 1.3, 0.6))):
        f.cyl("LeafLight", r, 0.06, x, y, 0.58, sides=14, bevel=0)
        f.ball("Pink", 0.2, x + 0.2, y, 0.7, segs=8)
    for x, y, a, role in ((0.3, 0.2, 30, "Orange"), (-0.9, -1.2, -50, "White"), (1.4, 0.0, 120, "Orange")):
        with P.turned(f, x, y, a):
            f.ball(role, 0.45, x, y, 0.5, scale=(1.6, 0.6, 0.4), segs=10)
            f.cone(role, 0.3, 0.02, 0.5, x - 0.75, y, 0.5, sides=6)
    for j in range(9):
        a = j * 2 * math.pi / 9
        f.ball("Stone", 0.55 + (j % 3) * 0.12, 4.4 * math.cos(a), 4.4 * math.sin(a), 0.4, scale=(1.2, 1, 0.7), segs=8)
    for x, y in ((-3.2, 3.4), (3.6, -3.0)):
        for i, h in enumerate((4.5, 3.6)):
            f.cyl("LeafLight", 0.18, h, x + i * 0.5, y, 0, sides=8, bevel=0)
            f.ball("Leaf", 0.45, x + i * 0.5 + 0.4, y, h - 0.4, scale=(1.5, 0.4, 0.3), segs=6)


def hay_bales(f):  # Butter Bluffs
    for x, y, zz, yaw in ((-1.4, 0, 0, 0), (1.4, 0.2, 0, 8), (0, 0.1, 1.6, -6)):
        with P.turned(f, x, y, yaw):
            f.box("Gold", 2.6, 1.7, 1.6, x, y, zz, bevel=0.3)
            for sx in (-0.7, 0.7):
                f.box("WoodDark", 0.12, 1.75, 1.65, x + sx, y, zz, bevel=0.03)
    f.cyl("SteelLight", 0.55, 1.6, 3.6, -0.6, 0, sides=16)
    f.cyl("SteelLight", 0.35, 0.5, 3.6, -0.6, 1.6, sides=14)
    f.torus("Accent", 0.56, 0.06, 3.6, -0.6, 0.6, major=20, minor=6)
    f.cyl("SteelLight", 0.45, 1.3, -3.3, 0.4, 0, sides=16)
    f.cyl("SteelLight", 0.28, 0.4, -3.3, 0.4, 1.3, sides=14)
    f.torus("Accent", 0.46, 0.05, -3.3, 0.4, 0.5, major=20, minor=6)


def beach_umbrella(f):  # Boba Bay
    f.cyl("White", 0.12, 5.2, 0, 0, 0, sides=10)
    f.cone("Sky", 3.4, 0.2, 1.4, 0, 0, 4.4, sides=12)
    for j in range(6):
        a = j * 2 * math.pi / 6
        f.ball("White", 0.35, 3.2 * math.cos(a), 3.2 * math.sin(a), 4.35, scale=(1, 1, 0.4), segs=8)
    f.ball("Coral", 0.25, 0, 0, 5.85, segs=8)
    for sx in (-1, 1):
        with P.turned(f, sx * 2.2, -1.2, sx * 15):
            f.box("Coral" if sx < 0 else "Gold", 1.3, 3.2, 0.15, sx * 2.2, -1.2, 0.6, bevel=0.05)
            f.box("Coral" if sx < 0 else "Gold", 1.3, 1.4, 0.15, sx * 2.2, 0.6, 1.2, bevel=0.05, rot=(40, 0, 0))
            for dy in (-2.4, 0.0):
                f.cyl("White", 0.06, 0.6, sx * 2.2 - 0.55, -1.2 + dy + 0.8, 0, sides=5, bevel=0)
                f.cyl("White", 0.06, 0.6, sx * 2.2 + 0.55, -1.2 + dy + 0.8, 0, sides=5, bevel=0)
    P.cup(f, 0.4, -2.6, 0, "Pink")
    f.ball("Water", 0.6, -0.6, -3.0, 0.4, segs=10)


def zen_garden(f):  # Mochi Mountain
    f.box("WoodDark", 8, 6, 0.5, 0, 0, 0, bevel=0.12)
    f.box("Path", 7.4, 5.4, 0.1, 0, 0, 0.45, bevel=0)
    for i in range(7):
        f.box("Cream", 7.2, 0.08, 0.04, 0, -2.4 + i * 0.8, 0.56, bevel=0)
    for x, y, r in ((-2, 0.6, 0.9), (1.6, -0.8, 0.7), (2.4, 1.4, 0.5)):
        f.ball("Stone", r, x, y, 0.5 + r * 0.4, scale=(1.3, 1.1, 0.9), segs=10)
        f.torus("Cream", r * 1.6, 0.05, x, y, 0.56, major=24, minor=4)
    # a stone lantern at the corner
    f.box("Stone", 0.9, 0.9, 0.3, -3.2, 2.2, 0.5, bevel=0.06)
    f.cyl("Stone", 0.2, 1.6, -3.2, 2.2, 0.8, sides=8)
    f.box("Stone", 1.0, 1.0, 0.8, -3.2, 2.2, 2.4, bevel=0.08)
    f.box("Glow", 0.5, 1.02, 0.4, -3.2, 2.2, 2.6, bevel=0)
    f.cone("Stone", 0.9, 0.1, 0.7, -3.2, 2.2, 3.2, sides=4)


def lollipops(f):  # Gummy Gorge
    for i, (x, y, h, r, role) in enumerate(((0, 0, 5.4, 1.6, "Coral"), (2.2, 0.8, 4.0, 1.2, "Lime"), (-2.0, 0.6, 4.4, 1.3, "Sky"), (0.8, -1.8, 3.2, 1.0, "Grape"))):
        f.cyl("White", 0.14, h, x, y, 0, sides=8)
        f.cyl(role, r, 0.5, x, y - 0.0, h + r * 0.6, sides=24, axis="y")
        f.torus("White", r * 0.62, 0.12, x, y - 0.27, h + r * 0.6, rot=(90, 0, 0), major=24, minor=5)
        f.ball("White", r * 0.2, x, y - 0.27, h + r * 0.6, scale=(1, 0.3, 1), segs=8)
    for x, y, role in ((1.4, 1.8, "Gold"), (-1.0, -1.6, "Pink"), (2.8, -1.0, "Orange")):
        f.lathe(role, [(0, 0), (0.6, 0), (0.55, 0.4), (0.3, 0.75), (0, 0.85)], steps=14, x=x, y=y, z=0)


def rainbow_arch(f):  # Cloud Peaks
    # a half arch of six bands standing on two clouds
    for i, role in enumerate(("Coral", "Orange", "Gold", "Lime", "Sky", "Grape")):
        r = 4.6 - i * 0.42
        pts = [(r * math.cos(math.pi * j / 10), 0, 0.4 + r * math.sin(math.pi * j / 10)) for j in range(11)]
        f.tube(role, pts, 0.22, smooth=False)
    for sx in (-1, 1):
        for dx, dz, r in ((0, 0.6, 1.2), (0.9, 0.45, 0.95), (-0.9, 0.45, 0.95), (0, 1.4, 0.85)):
            f.ball("White", r, sx * 3.55 + dx, 0, dz, segs=12)


def glow_mushrooms(f):  # Crystal Caverns
    for x, y, h, r, role in ((0, 0, 3.4, 1.7, "Grape"), (2.2, 0.7, 2.2, 1.1, "Sky"), (-2.0, 0.5, 2.6, 1.2, "Mint"), (0.8, -1.8, 1.6, 0.8, "Pink")):
        f.cyl("Cream", r * 0.28, h, x, y, 0, sides=12)
        f.lathe(role, [(0, h), (r, h), (r * 0.95, h + r * 0.35), (r * 0.6, h + r * 0.7), (0, h + r * 0.8)], steps=18, x=x, y=y, z=0)
        for j in range(4):
            a = j * 1.7
            f.ball("Glow", r * 0.14, x + r * 0.55 * math.cos(a), y + r * 0.55 * math.sin(a), h + r * 0.45, segs=6)
    f.ball("Stone", 0.8, -1.0, -1.4, 0.2, scale=(1.5, 1.2, 0.5), segs=10)


def satellite(f):  # Galaxy Summit
    f.box("SteelDark", 2.4, 2.4, 0.6, 0, 0, 0, bevel=0.15)
    f.cyl("SteelLight", 0.35, 3.0, 0, 0, 0.6, sides=12)
    f.ball("SteelLight", 0.6, 0, 0, 3.6, segs=12)
    with P.turned(f, 0, 0, 0):
        f.lathe("White", [(0, 0), (2.8, 0.9), (2.9, 1.05), (0, 0.25)], steps=32, x=0, y=-0.4, z=3.6)
    f.cyl("SteelLight", 0.06, 2.2, 0, -0.4, 4.5, sides=6, bevel=0)
    f.ball("Glow", 0.3, 0, -0.4, 6.8, segs=8)
    f.torus("Accent", 2.85, 0.08, 0, -0.4, 4.6, major=40, minor=5)
    for x, y in ((1.8, 1.6), (-1.9, 1.4)):
        f.box("Night", 1.4, 1.0, 0.8, x, y, 0, bevel=0.1)
        f.box("Glow", 0.9, 0.05, 0.3, x, y - 0.5, 0.5, bevel=0)


# ------------------------------------------------------------------ themed lamps (about 6 tall)
def _post(f, h=5.0, role="SteelDark"):
    f.lathe(role, [(0, 0), (0.6, 0), (0.6, 0.3), (0.3, 0.5), (0.18, 0.7), (0.15, h), (0, h)], steps=12)


def lamp1(f):  # paper lantern post (dumpling)
    _post(f, 5.2, "WoodDark")
    f.tube("WoodDark", [(0, 0, 5.0), (0.6, 0, 5.6), (1.4, 0, 5.6)], 0.1)
    P.lantern(f, 1.4, 0, 4.3, "Accent")


def lamp2(f):  # toast lamp (butter)
    _post(f, 5.0)
    f.box("Gold", 1.6, 0.8, 1.4, 0, 0, 5.0, bevel=0.3)
    f.box("Glow", 1.2, 0.85, 0.9, 0, 0, 5.25, bevel=0.2)
    f.box("Cream", 0.7, 0.2, 0.45, 0, 0, 6.25, bevel=0.08)


def lamp3(f):  # bubble lamp (boba)
    _post(f, 4.8)
    f.ball("Glass", 0.85, 0, 0, 5.6, segs=16)
    for dx, dz in ((-0.25, 5.3), (0.2, 5.5), (0, 5.9), (0.3, 5.2)):
        f.ball("Ink", 0.18, dx, 0, dz, segs=8)
    f.cyl("Accent", 0.45, 0.3, 0, 0, 6.35, sides=14)


def lamp4(f):  # hanging paper lantern on a curved post (mochi)
    f.tube("WoodDark", [(0, 0, 0), (0, 0, 4.5), (0.4, 0, 5.6), (1.5, 0, 5.8)], 0.16)
    f.box("WoodDark", 1.2, 1.2, 0.4, 0, 0, 0, bevel=0.15)
    P.lantern(f, 1.5, 0, 4.4, "Accent")


def lamp5(f):  # candy cane lamp (gummy)
    pts = [(0, 0, 0), (0, 0, 4.6), (0.3, 0, 5.6), (1.1, 0, 5.8), (1.5, 0, 5.2)]
    f.tube("White", pts, 0.22)
    for z in (0.6, 1.6, 2.6, 3.6):
        f.cyl("Coral", 0.24, 0.4, 0, 0, z, sides=12, bevel=0)
    f.ball("Glow", 0.42, 1.5, 0, 4.85, segs=12)


def lamp6(f):  # star lamp (cloud)
    _post(f, 5.0, "SteelLight")
    f.star("Gold", 0.95, 0.4, 0, 0, 5.9)
    f.ball("White", 0.6, 0, 0.2, 5.0, scale=(1.5, 1, 0.6), segs=10)


def lamp7(f):  # glow crystal lamp (crystal)
    _post(f, 4.6)
    f.cone("Glow", 0.5, 0.45, 1.0, 0, 0, 4.6, sides=6)
    f.cone("Glow", 0.45, 0.02, 0.7, 0, 0, 5.6, sides=6)
    f.cone("Accent", 0.6, 0.6, 0.2, 0, 0, 4.45, sides=6)


def lamp8(f):  # planet lamp (galaxy)
    _post(f, 4.8, "Night")
    f.ball("Glow", 0.7, 0, 0, 5.6, segs=16)
    f.torus("Accent", 1.1, 0.09, 0, 0, 5.6, rot=(20, 0, 0), major=24, minor=6)


BUILDERS = {
    "d_bush": bush, "d_flowerbed": flowerbed, "d_rock": rock, "d_fence": fence, "d_bench": bench,
    "d_picnic": picnic, "d_signpost": signpost, "d_crates": crates, "d_barrels": barrels, "d_planter": planter,
    "d_fountain": fountain, "d_flowers": flowers, "d_cart": cart,
    "d_plant1": bamboo, "d_plant2": sunflower, "d_plant3": palm, "d_plant4": blossom, "d_plant5": gumdrop,
    "d_plant6": puffs, "d_plant7": crystals, "d_plant8": moonrock,
    "d_lamp1": lamp1, "d_lamp2": lamp2, "d_lamp3": lamp3, "d_lamp4": lamp4, "d_lamp5": lamp5,
    "d_lamp6": lamp6, "d_lamp7": lamp7, "d_lamp8": lamp8,
    "d_feat1": koi_pond, "d_feat2": hay_bales, "d_feat3": beach_umbrella, "d_feat4": zen_garden,
    "d_feat5": lollipops, "d_feat6": rainbow_arch, "d_feat7": glow_mushrooms, "d_feat8": satellite,
}


# --- trees (10 studs tall at scale 1; the game scales them 1-1.9x and recolours "Leaf"/"LeafLight")
def tree_round(f):
    """A chunky cartoon oak: a curved trunk with two boughs and a lumpy cloud of leaf balls."""
    f.tube("WoodDark", [(0, 0, 0), (0.25, 0.1, 2.0), (0.1, 0, 4.0), (-0.2, 0.1, 5.4)], 0.62)
    f.tube("WoodDark", [(0.1, 0, 3.2), (1.6, 0.2, 4.8)], 0.3)
    f.tube("WoodDark", [(0.0, 0, 3.6), (-1.5, -0.3, 5.0)], 0.28)
    for dx, dy, dz, r in ((0, 0, 7.0, 2.9), (1.9, 0.4, 6.0, 2.1), (-2.0, -0.2, 6.2, 2.2), (0.5, -1.4, 6.4, 1.9),
                          (-0.6, 1.5, 6.6, 2.0), (0.9, 0.5, 8.6, 1.8), (-0.9, -0.6, 8.3, 1.6)):
        f.ball("Leaf" if dz < 7.5 else "LeafLight", r, dx, dy, dz, segs=14)


def tree_pine(f):
    """A soft candy pine: three fat stacked cones, slightly offset, with a round tip."""
    f.cyl("WoodDark", 0.55, 2.4, 0, 0, 0, sides=12)
    for j, (r, z, h) in enumerate(((3.4, 1.8, 3.6), (2.7, 4.0, 3.2), (1.9, 6.0, 3.0))):
        f.cone("Leaf" if j % 2 == 0 else "LeafLight", r, 0.5, h, 0.12 * j, -0.08 * j, z, sides=12)
    f.ball("LeafLight", 0.75, 0.3, -0.2, 9.2, segs=10)


def tree_candy(f):
    """A cotton-candy tree: a striped twisty trunk and big soft puffs."""
    f.tube("White", [(0, 0, 0), (0.4, 0, 2.2), (-0.2, 0.1, 4.2), (0.2, 0, 5.6)], 0.5)
    for z in (0.6, 1.6, 2.6, 3.6, 4.6):
        f.torus("Petal", 0.5, 0.12, 0.15 * math.sin(z), 0, z, rot=(12, 0, 0), major=14, minor=5)
    for dx, dy, dz, r in ((0, 0, 7.2, 2.7), (1.8, 0.2, 6.4, 2.0), (-1.8, 0.1, 6.5, 2.0), (0.2, -1.3, 6.2, 1.8),
                          (0, 1.2, 8.4, 1.8), (0.4, -0.4, 9.1, 1.4)):
        f.ball("Leaf" if r > 1.9 else "LeafLight", r, dx, dy, dz, segs=14)


BUILDERS.update({"t_round": tree_round, "t_pine": tree_pine, "t_candy": tree_candy})


def build(bpy, kit, name):
    BUILDERS[name](F(bpy, kit))
