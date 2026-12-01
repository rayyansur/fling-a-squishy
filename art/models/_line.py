"""Line pieces (Line.luau / Machines.luau place them): upgrader tops, the sprinkler arms, the
storage hopper, the catch mat and the thrower stand. Blender front = -Y; game X = Blender X,
game Z = Blender Y, up = Z."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402

ROBLOX_MATERIALS = materials_for()


def arch(f, role, R, t, length, a0=0.0, a1=math.pi, n=24, z=0.0):
    """A half-pipe over the X axis: inner radius R, thickness t, `length` along X, centre at z."""
    verts, faces = [], []
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        for rr in (R, R + t):
            for x in (-length / 2, length / 2):
                verts.append((x, rr * math.cos(a), z + rr * math.sin(a)))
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


# Upgraders share one frame (Line.upgrader scales them uniformly to the belt): origin = the belt
# top's centre, the belt runs along X, the clear inside is 6 wide (|Y| < 3) and 4.6 tall, and the
# two legs stand at Y = +-LEG_Y reaching down to Z = -1 (the game adds round posts to the floor).
LEG_Y = 3.9


def _legs(f, role="Steel", r=0.55):
    for s in (-1, 1):
        f.cyl(role, r, 1.2, 0, s * LEG_Y, -1.0, sides=18)


def up_hood(bpy, kit):
    """Steam Bath: two rounded boiler towers with portholes and gauges, a domed steam roof with
    candy bands, twin stacks puffing steam and a row of glowing shower nozzles inside."""
    f = F(bpy, kit)
    _legs(f)
    for s in (-1, 1):
        y = s * LEG_Y
        f.box("Accent", 2.4, 1.7, 5.0, 0, y, -0.4, bevel=0.55)
        f.box("SteelLight", 2.6, 1.85, 0.45, 0, y, 4.45, bevel=0.18)
        # a porthole on the outside face, a gauge above it
        f.cyl("SteelDark", 0.78, 0.2, 0, y + s * 0.92, 1.6, sides=24, axis="y", bevel=0)
        f.cyl("Glass", 0.58, 0.22, 0, y + s * 0.95, 1.6, sides=24, axis="y", bevel=0)
        f.cyl("White", 0.42, 0.2, 0, y + s * 0.93, 3.35, sides=20, axis="y", bevel=0)
        f.box("Ink", 0.08, 0.06, 0.36, 0.08, y + s * 1.04, 3.42, bevel=0, rot=(0, 35, 0))
        for x in (-0.95, 0.95):
            f.ball("SteelLight", 0.16, x, y + s * 0.88, 0.2, scale=(1, 0.5, 1), segs=10)
    # the dome: a half-pipe from tower to tower, banded
    D = 1.6  # the dome springs from the towers' middle
    arch(f, "SteelLight", 3.9, 0.55, 2.8, n=28, z=D)
    for x in (-1.15, 1.15):
        b = arch(f, "Accent", 3.86, 0.7, 0.4, n=28, z=D)
        b.location.x = x
        f._apply(b)
    # nozzles under the dome glow as the squishy passes
    for y in (-1.6, 0, 1.6):
        z = D + math.sqrt(3.9 ** 2 - y * y) - 0.3
        f.cyl("Steel", 0.12, 0.5, 0, y, z - 0.3, sides=10)
        f.ball("Glow", 0.28, 0, y, z - 0.35, scale=(1, 1, 0.6), segs=12)
    # stacks with puffs
    for y, hh in ((-1.5, 1.9), (1.3, 1.4)):
        z0 = D + math.sqrt(4.45 ** 2 - y * y) - 0.4
        f.lathe("Cream", [(0, 0), (0.45, 0), (0.45, hh), (0.62, hh + 0.12), (0.62, hh + 0.45), (0, hh + 0.45)], steps=18, y=y, z=z0)
        f.cyl("Accent", 0.66, 0.22, 0, y, z0 + hh * 0.45, sides=18, bevel=0)
        for j, (dx, dz, r) in enumerate(((0.1, 0.9, 0.55), (-0.35, 1.5, 0.45), (0.3, 2.0, 0.36))):
            f.ball("White", r, dx, y + 0.1 * j, z0 + hh + 0.45 + dz - 0.4, segs=12)


def up_gantry(bpy, kit):
    """Sprinkler: candy-striped posts on round feet, a fat rounded beam, a domed tank with a band,
    a dial and a lamp, the pipe down to the spinning sprinkler (up_sprinkler, placed by the game)."""
    f = F(bpy, kit)
    _legs(f)
    H = 6.8
    for s in (-1, 1):
        y = s * LEG_Y
        f.cyl("White", 0.5, H + 0.6, 0, y, -0.4, sides=18)
        for k in range(4):
            f.cyl("Accent", 0.53, 0.45, 0, y, 0.2 + k * 1.35, sides=18, bevel=0)
        f.ball("Gold", 0.62, 0, y, H + 0.4, segs=14)
    f.box("Accent", 1.6, 2 * LEG_Y + 1.6, 1.2, 0, 0, H - 0.6, bevel=0.5)
    f.box("White", 1.65, 2 * LEG_Y + 0.6, 0.24, 0, 0, H - 0.05, bevel=0)
    # the tank
    f.lathe("SteelLight", [(0, H + 0.6), (1.25, H + 0.6), (1.35, H + 0.8), (1.35, H + 2.7), (1.1, H + 3.2), (0.5, H + 3.45), (0, H + 3.5)], steps=28)
    f.torus("Accent", 1.38, 0.2, 0, 0, H + 1.7, major=32, minor=8)
    f.cyl("White", 0.48, 0.16, 0, -1.38, H + 2.4, sides=20, axis="y", bevel=0)
    f.box("Ink", 0.07, 0.05, 0.38, 0.1, -1.47, H + 2.45, bevel=0, rot=(0, -40, 0))
    f.cyl("Steel", 0.18, 0.45, 0, 0, H + 3.45, sides=12)
    f.ball("Glow", 0.32, 0, 0, H + 4.05, segs=12)
    # the pipe down to the sprinkler hub
    f.cyl("Steel", 0.28, 1.4, 0, 0, H - 1.9, sides=16)
    f.cyl("SteelDark", 0.45, 0.3, 0, 0, H - 1.95, sides=16)


def up_portal(bpy, kit):
    """Glaze arch: two columns with gold capitals, a fat arch over them with a glowing inner ring,
    gold studs, glaze drips and a gem crown."""
    f = F(bpy, kit)
    _legs(f, "SteelDark", 0.7)
    R = LEG_Y
    top = 3.0  # the arch springs from the column tops
    for s in (-1, 1):
        y = s * R
        f.lathe("Cream", [(0, -0.4), (0.95, -0.4), (0.95, 0), (0.7, 0.25), (0.6, 0.4), (0.6, top - 0.4), (0.8, top - 0.2), (0.95, top), (0, top)], steps=24, y=y)
        f.torus("Accent", 0.62, 0.12, 0, y, 1.2, major=24, minor=6)
        f.cyl("Gold", 1.0, 0.3, 0, y, top, sides=24, bevel=0)
    # the arch: a fat half-ring over the columns, a glowing inner ring
    arch(f, "Accent", R - 0.75, 1.5, 1.5, n=32, z=top)
    arch(f, "Glow", R - 0.9, 0.18, 1.55, n=32, z=top)
    for j in range(9):
        a = math.pi * (j + 0.5) / 9
        f.ball("Gold", 0.26, -0.78, (R + 0.05) * math.cos(a), top + (R + 0.05) * math.sin(a), segs=10)
        f.ball("Gold", 0.26, 0.78, (R + 0.05) * math.cos(a), top + (R + 0.05) * math.sin(a), segs=10)
    for j in range(5):
        a = math.pi * (j + 1) / 6
        f.ball("Accent", 0.22, 0, (R - 0.8) * math.cos(a), top + (R - 0.8) * math.sin(a) - 0.25, scale=(1, 1, 1.6), segs=10)
    # the crown
    f.cyl("SteelLight", 0.75, 0.5, 0, 0, top + R + 0.7, sides=20)
    f.cone("Gold", 0.8, 0.0, 1.4, 0, 0, top + R + 1.2, sides=8)
    f.cone("Gold", 0.8, 0.3, 0.35, 0, 0, top + R + 0.95, sides=8)


def up_sprinkler(bpy, kit):
    """Sprinkler arms, centred (they spin about the game's vertical: the game stands the model's X
    axis up). Arms lie along Blender Y; X is the hub's axis."""
    f = F(bpy, kit)
    f.cyl("Accent", 0.5, 0.6, 0, 0, 0, sides=20, axis="x")
    for s in (-1, 1):
        f.tube("Accent", [(0, 0, 0), (0, s * 2.2, 0), (0, s * 3.0, 0.4 * s)], 0.17)
        f.cyl("Ink", 0.25, 0.45, 0, s * 3.0, 0.4 * s, sides=12, axis="x")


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


def _oval(a, b, t, n=4.0):
    """A point on a rounded rectangle (superellipse) with half-sizes a, b at angle t."""
    c, s = math.cos(t), math.sin(t)
    return (a * math.copysign(abs(c) ** (2 / n), c), b * math.copysign(abs(s) ** (2 / n), s))


def catch_mat(bpy, kit):
    """The catch field (origin = centre on the ground): a padded bowl 34 x 30 to throw into. A flat
    quilted floor 27 x 23 with a bullseye and tufts, a soft bank rising to a fat striped inflatable
    rim, gold corner balls and a banner across the back."""
    f = F(bpy, kit)
    N = 64
    A0, B0, FZ = 13.5, 11.5, 0.45  # the floor
    A1, B1, RZ = 15.4, 13.4, 1.35  # the top of the bank
    ts = [2 * math.pi * i / N for i in range(N)]
    # floor: a slab with a flat top
    v = [(0, 0, FZ), (0, 0, 0)]
    for t in ts:
        x, y = _oval(A0, B0, t)
        v += [(x, y, FZ), (x, y, 0)]
    fc = []
    for i in range(N):
        a, b = 2 + 2 * i, 2 + 2 * ((i + 1) % N)
        fc += [(0, a, b), (1, b + 1, a + 1), (a, a + 1, b + 1, b)]
    f.poly("Cream", v, fc)
    # the bank: floor edge up to the rim, then down outside to the ground
    v, fc = [], []
    for t in ts:
        x0, y0 = _oval(A0, B0, t)
        x1, y1 = _oval(A1, B1, t)
        x2, y2 = _oval(A1 + 1.2, B1 + 1.2, t)
        v += [(x0, y0, FZ - 0.02), (x1, y1, RZ), (x2, y2, 0)]
    for i in range(N):
        a, b = 3 * i, 3 * ((i + 1) % N)
        fc += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2)]
    f.poly("Blush", v, fc, smooth=True)
    # the rim: fat tube segments in alternating stripes
    R = 0.95
    seg = 16
    for k in range(seg):
        pts = []
        for j in range(6):
            t = 2 * math.pi * (k + j / 5) / seg
            x, y = _oval(A1 + 0.5, B1 + 0.5, t)
            pts.append((x, y, RZ + 0.15))
        role = "Accent" if k % 2 == 0 else "White"
        f.kit.tube(role, pts, R, f.m(role), res=2, steps=3)
    for t in (math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4):
        x, y = _oval(A1 + 0.5, B1 + 0.5, t)
        f.ball("Gold", R * 1.25, x, y, RZ + 0.35, segs=14)
    # tufts on the floor, leaving the middle for the bullseye
    for i in range(6):
        for j in range(5):
            x = -A0 + 2.2 + (i + 0.5) * (2 * A0 - 4.4) / 6
            y = -B0 + 2.2 + (j + 0.5) * (2 * B0 - 4.4) / 5
            if abs(x) < 6.5 and abs(y) < 6.5:
                continue
            if (abs(x) / A0) ** 4 + (abs(y) / B0) ** 4 > 0.75:
                continue
            f.ball("Blush" if (i + j) % 2 == 0 else "Accent", 0.9, x, y, FZ, scale=(1.8, 1.8, 0.35), segs=12)
    for r, role, z in ((5.6, "Accent", FZ), (4.1, "White", FZ + 0.08), (2.6, "Accent", FZ + 0.16), (1.2, "Gold", FZ + 0.24)):
        f.cyl(role, r, 0.12, 0, 0, z, sides=32, bevel=0)
    # the banner across the back, on striped poles standing behind the rim
    yb = B1 + 1.9
    for sx in (-1, 1):
        x = sx * (A0 - 3)
        f.cyl("White", 0.3, 7.5, x, yb, 0, sides=12)
        for z in (1.2, 3.0, 4.8):
            f.cyl("Accent", 0.32, 0.6, x, yb, z, sides=12, bevel=0)
        f.ball("Gold", 0.5, x, yb, 7.6, segs=12)
    f.box("Accent", 2 * A0 - 6.6, 0.3, 2.2, 0, yb, 5.0, bevel=0.1)
    f.box("Gold", 2 * A0 - 6.6, 0.34, 0.3, 0, yb, 4.9, bevel=0)
    for k in range(6):
        x = -(2 * A0 - 7) / 2 + (k + 0.5) * (2 * A0 - 7) / 6
        f.ball("White", 0.45, x, yb, 4.4, scale=(1, 0.5, 1), segs=8)


def path_stone(bpy, kit):
    """A stepping stone for the path from the street to the thrower (diameter 2.2): a soft
    stage-colour pebble with a white rim."""
    f = F(bpy, kit)
    f.lathe("White", [(0, 0), (1.1, 0), (1.12, 0.08), (1.05, 0.16), (0, 0.16)], steps=28)
    f.lathe("Accent", [(0, 0.12), (0.9, 0.12), (0.92, 0.2), (0.8, 0.27), (0, 0.29)], steps=28)


def path_arrow(bpy, kit):
    """A puffy arrow painted on the ground, pointing +X (2.6 long)."""
    f = F(bpy, kit)
    pts = [(-1.3, -0.4), (0.2, -0.4), (0.2, -0.95), (1.3, 0), (0.2, 0.95), (0.2, 0.4), (-1.3, 0.4)]
    for role, grow, z0, z1 in (("White", 0.18, 0.0, 0.14), ("Accent", 0.0, 0.1, 0.24)):
        cx = sum(p[0] for p in pts) / len(pts)
        ring = []
        for x, y in pts:
            # push each point away from the centre for the white outline
            dx, dy = x - cx, y
            d = math.hypot(dx, dy) or 1
            ring.append((x + dx / d * grow, y + dy / d * grow))
        n = len(ring)
        v = [(x, y, z0) for x, y in ring] + [(x, y, z1) for x, y in ring]
        fc = [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
        for i in range(n):
            j = (i + 1) % n
            fc.append((i, j, n + j, n + i))
        o = f.poly(role, v, fc)
        tri = o.modifiers.new("tri", "TRIANGULATE")
        f._apply(o)
        bpy.ops.object.modifier_apply(modifier=tri.name)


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
            "hopper": hopper, "catch_mat": catch_mat, "thrower_base": thrower_base,
            "path_stone": path_stone, "path_arrow": path_arrow}
