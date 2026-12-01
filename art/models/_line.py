"""Line pieces (Line.luau / Machines.luau place them): upgrader tops, the sprinkler arms, the
storage hopper, the catch mat and the thrower stand. Blender front = -Y; game X = Blender X,
game Z = Blender Y, up = Z."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402

ROBLOX_MATERIALS = materials_for()


def arch(f, role, R, t, length, a0=0.0, a1=math.pi, n=24):
    """A half-pipe over the X axis: inner radius R, thickness t, `length` along X."""
    verts, faces = [], []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        for rr in (R, R + t):
            for x in (-length / 2, length / 2):
                verts.append((x, rr * math.cos(a), rr * math.sin(a)))
    for i in range(n):
        q = i * 4
        nq = q + 4
        faces.append((q + 0, q + 1, nq + 1, nq + 0))  # inner
        faces.append((q + 2, nq + 2, nq + 3, q + 3))  # outer
        faces.append((q + 0, nq + 0, nq + 2, q + 2))  # -x end
        faces.append((q + 1, q + 3, nq + 3, nq + 1))  # +x end
    for q in (0, n * 4):
        faces.append((q, q + 2, q + 3, q + 1))
    o = f.poly(role, verts, faces, smooth=True)
    return o


def up_hood(bpy, kit):
    """Steam bath: a half-pipe hood over the belt (origin = belt top, centre), vents, bands."""
    f = F(bpy, kit)
    R = 4.5
    arch(f, "SteelLight", R, 0.7, 3.2)
    for x in (-1.45, 1.45):
        band = arch(f, "Accent", R - 0.05, 0.85, 0.45)
        band.location.x = x
        f._apply(band)
    for i in (-1, 0, 1):
        y = i * 2.3
        z = math.sqrt(max(0.0, (R + 0.6) ** 2 - y * y))
        f.lathe("Cream", [(0, z - 0.5), (0.5, z - 0.5), (0.5, z + 1.2), (0.65, z + 1.3), (0.65, z + 1.6), (0, z + 1.6)], steps=16, y=y)
        f.cyl("Accent", 0.75, 0.3, 0, y, z + 1.6, sides=16)
    for i in range(7):
        a = math.pi * (i + 0.5) / 7
        for x in (-1.6, 1.6):
            f.ball("SteelDark", 0.12, x, (R + 0.7) * math.cos(a), (R + 0.7) * math.sin(a), scale=(0.5, 1, 1))


def up_gantry(bpy, kit):
    """Sprinkler gantry top (origin = the beam's underside centre): a rounded beam across the
    belt, a banded tank with a domed top, the pipe down to the sprinkler."""
    f = F(bpy, kit)
    f.box("Accent", 1.9, 11.0, 1.1, 0, 0, 0, bevel=0.4)
    f.lathe("SteelLight", [(0, 1.1), (1.3, 1.1), (1.4, 1.3), (1.4, 3.6), (1.2, 4.1), (0.6, 4.4), (0, 4.45)], steps=28)
    f.torus("Accent", 1.42, 0.18, 0, 0, 2.4, major=32, minor=8)
    f.cyl("Steel", 0.3, 1.0, 0, 0, -1.0, sides=16)
    f.cyl("Steel", 0.5, 0.35, 0, 0, -1.2, sides=16)
    for y in (-4.2, 4.2):
        f.ball("SteelLight", 0.3, -0.98, y, 0.55, scale=(0.5, 1, 1))


def up_sprinkler(bpy, kit):
    """Sprinkler arms, centred (they spin about the game's vertical: the game stands the model's X
    axis up). Arms lie along Blender Y; X is the hub's axis."""
    f = F(bpy, kit)
    f.cyl("Accent", 0.5, 0.6, 0, 0, 0, sides=20, axis="x")
    for s in (-1, 1):
        f.tube("Accent", [(0, 0, 0), (0, s * 2.2, 0), (0, s * 3.0, 0.4 * s)], 0.17)
        f.cyl("Ink", 0.25, 0.45, 0, s * 3.0, 0.4 * s, sides=12, axis="x")


def up_portal(bpy, kit):
    """Glaze portal (origin = ring centre): a fat ring, a glowing inner ring, a gem on a setting."""
    f = F(bpy, kit)
    R = 5.1
    f.torus("Accent", R, 0.75, 0, 0, 0, rot=(0, 90, 0), major=40, minor=14)
    f.torus("Glow", R - 0.85, 0.2, -0.2, 0, 0, rot=(0, 90, 0), major=40, minor=8)
    for j in range(10):
        a = 2 * math.pi * j / 10
        f.ball("Gold", 0.28, 0.75, (R) * math.cos(a), R * math.sin(a))
    f.cyl("SteelLight", 0.8, 0.7, 0, 0, R + 0.6, sides=20)
    f.cone("Gold", 0.75, 0.0, 1.3, 0, 0, R + 1.3, sides=8)
    f.cone("Gold", 0.75, 0.25, 0.4, 0, 0, R + 0.95, sides=8)


def hopper(bpy, kit):
    """Storage hopper (w 5.2, bin 4 tall on 2.4 legs; the game stretches it per tier): a rounded
    bin with a rim, an accent band, a funnel bottom and round legs; goo on top."""
    f = F(bpy, kit)
    w, h, leg = 5.2, 4.0, 2.4
    for sx in (-1, 1):
        for sy in (-1, 1):
            f.cyl("Steel", 0.32, leg + 0.6, sx * (w / 2 - 0.5), sy * (w / 2 - 0.5), 0, sides=14)
            f.ball("SteelDark", 0.45, sx * (w / 2 - 0.5), sy * (w / 2 - 0.5), 0.1, scale=(1, 1, 0.5))
    f.box("SteelLight", w, w, h, 0, 0, leg, bevel=0.6)
    f.box("Accent", w + 0.25, w + 0.25, 0.8, 0, 0, leg + h - 1.1, bevel=0.3)
    r = w / 2 + 0.1
    f.kit.tube("Steel", [(-r, -r, leg + h + 0.05), (r, -r, leg + h + 0.05), (r, r, leg + h + 0.05), (-r, r, leg + h + 0.05)], 0.28, f.m("Steel"), closed=True, smooth=False, res=3)
    f.box("Goo", w - 0.6, w - 0.6, 0.25, 0, 0, leg + h - 0.1, bevel=0.1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            f.ball("SteelDark", 0.14, sx * (w / 2 + 0.05), sy * (w / 2 - 0.6), leg + h - 0.7, scale=(0.5, 1, 1))


def catch_mat(bpy, kit):
    """The catch field (origin = centre on the ground; the inside is 36 x 32): a bounce pad with a
    puffy striped inflatable rim, big round tufts, a bullseye in the middle and a banner across the
    back, so it reads as a target to throw at, not a floor tile."""
    f = F(bpy, kit)
    W, D = 36.0, 32.0
    f.box("Cream", W - 1.0, D - 1.0, 0.45, 0, 0, 0, bevel=0.2)
    # inflatable rim: fat lying tubes in alternating stripes, round balls at the corners
    R = 0.95
    hx, hy = W / 2 - 0.3, D / 2 - 0.3
    for side, (length, fixed, axis) in enumerate(((2 * hx, hy, "x"), (2 * hx, -hy, "x"), (2 * hy, hx, "y"), (2 * hy, -hx, "y"))):
        n = 6
        seg = length / n
        for k in range(n):
            c = -length / 2 + (k + 0.5) * seg
            role = "Accent" if k % 2 == 0 else "White"
            if axis == "x":
                f.cyl(role, R, seg + 0.02, c, fixed, R, sides=14, axis="x", bevel=0)
            else:
                f.cyl(role, R, seg + 0.02, fixed, c, R, sides=14, axis="y", bevel=0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            f.ball("Gold", R * 1.15, sx * hx, sy * hy, R - R * 1.15, segs=12)
    # big round tufts on the floor, leaving the middle for the bullseye
    nx, ny = 6, 5
    for i in range(nx):
        for j in range(ny):
            x = -W / 2 + 2.6 + (i + 0.5) * (W - 5.2) / nx
            y = -D / 2 + 2.6 + (j + 0.5) * (D - 5.2) / ny
            if abs(x) < 7 and abs(y) < 7:
                continue
            role = "Blush" if (i + j) % 2 == 0 else "Accent"
            f.ball(role, 1.0, x, y, 0.45, scale=(1.9, 1.9, 0.35), segs=12)
    # bullseye
    for r, role, z in ((6.0, "Accent", 0.45), (4.4, "White", 0.55), (2.8, "Accent", 0.65), (1.3, "Gold", 0.75)):
        f.cyl(role, r, 0.12, 0, 0, z, sides=32, bevel=0)
    # a banner across the back on two striped poles
    for sx in (-1, 1):
        x = sx * (W / 2 - 4)
        f.cyl("White", 0.3, 7.5, x, hy + 0.2, 0, sides=12)
        for z in (1.2, 3.0, 4.8):
            f.cyl("Accent", 0.32, 0.6, x, hy + 0.2, z, sides=12, bevel=0)
        f.ball("Gold", 0.5, x, hy + 0.2, 7.6, segs=12)
    f.box("Accent", W - 8.6, 0.3, 2.2, 0, hy + 0.2, 5.0, bevel=0.1)
    f.box("Gold", W - 8.6, 0.34, 0.3, 0, hy + 0.2, 4.9, bevel=0)
    for k in range(7):
        x = -(W - 9) / 2 + (k + 0.5) * (W - 9) / 7
        f.ball("White", 0.45, x, hy + 0.2, 4.4, scale=(1, 0.5, 1), segs=8)


def thrower_base(bpy, kit):
    """The thrower stand (diameter 9): a stepped round plinth with an accent ring and bolts."""
    f = F(bpy, kit)
    f.lathe("Steel", [(0, 0), (4.4, 0), (4.5, 0.1), (4.5, 0.45), (4.3, 0.55), (3.9, 0.55), (3.9, 0.8), (3.7, 0.9), (0, 0.9)], steps=40)
    f.torus("Accent", 4.35, 0.18, 0, 0, 0.5, major=48, minor=8)
    f.lathe("SteelLight", [(0, 0.9), (2.4, 0.9), (2.4, 1.0), (0, 1.0)], steps=32)
    for j in range(8):
        a = j * math.pi / 4
        f.ball("SteelLight", 0.2, 4.1 * math.cos(a), 4.1 * math.sin(a), 0.6, scale=(1, 1, 0.6))


BUILDERS = {"up_hood": up_hood, "up_gantry": up_gantry, "up_sprinkler": up_sprinkler, "up_portal": up_portal,
            "hopper": hopper, "catch_mat": catch_mat, "thrower_base": thrower_base}
