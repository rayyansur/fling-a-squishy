"""Pet eggs (round 89): the egg on the podium and its two cracked halves for the hatch, plus the
podium's pedestal. Mesh roles "Shell" and "Spot" are recoloured per egg in the game
(Config/Pets Eggs color/accent). Egg: 3 studs tall, base at Z = 0.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, MATERIALS  # noqa: E402

ROBLOX_MATERIALS = dict(MATERIALS)

H = 3.0  # egg height
R = 1.05  # widest radius


def radius(z):
    """Egg profile: a fatter bottom, a narrower top."""
    t = max(0.0, min(1.0, z / H))
    k = 0.42  # where it is widest
    if t <= k:
        u = t / k
        return R * math.sqrt(max(0.0, 1 - (1 - u) ** 2))
    u = (t - k) / (1 - k)
    return R * math.sqrt(max(0.0, 1 - u ** 2)) * (1 - 0.12 * u)


def profile(z0, z1, n=12):
    pts = []
    for i in range(n + 1):
        z = z0 + (z1 - z0) * i / n
        pts.append((radius(z), z))
    return pts


SPOTS = [(0.35, 20), (0.35, 140), (0.35, 260), (0.62, 80), (0.62, 200), (0.62, 320), (0.82, 30), (0.82, 150), (0.82, 270)]


def spots(f, zmin=0.0, zmax=H):
    for t, a in SPOTS:
        z = t * H
        if not (zmin + 0.15 < z < zmax - 0.15):
            continue
        r = radius(z)
        x, y = r * math.cos(math.radians(a)), r * math.sin(math.radians(a))
        s = 0.34 if t < 0.8 else 0.24
        sink = (r - s * 0.78) / r  # only a flat cap shows above the shell
        f.ball("Spot", s, x * sink, y * sink, z, segs=12)


def egg(f):
    f.lathe("Shell", [(0, 0)] + profile(0.0, H)[1:] + [(0, H)], steps=32)
    spots(f)


CUT = 0.5 * H  # where it cracks
TEETH = 10


def half(f, top):
    """One half: a shell cup with a zig-zag rim of teeth."""
    if top:
        prof = [(0.0, H)] + list(reversed(profile(CUT, H)))
        inner = [(r * 0.9, z) for r, z in profile(CUT + 0.05, H - 0.15)]
        f.lathe("Shell", prof[:-1] + [(radius(CUT), CUT)] + list(reversed(inner)) + [(0, H - 0.15)], steps=24)
        spots(f, CUT, H)
    else:
        prof = [(0.0, 0.0)] + profile(0.0, CUT)[1:]
        inner = [(r * 0.9, z) for r, z in reversed(profile(0.15, CUT - 0.05))]
        f.lathe("Shell", prof + inner + [(0, 0.15)], steps=24)
        spots(f, 0, CUT)
    rc = radius(CUT)
    for i in range(TEETH):
        a = 2 * math.pi * (i + (0.5 if top else 0)) / TEETH
        x, y = rc * 0.96 * math.cos(a), rc * 0.96 * math.sin(a)
        if top:
            f.cone("Shell", 0.02, 0.24, 0.3, x, y, CUT - 0.3, sides=4)  # points down
        else:
            f.cone("Shell", 0.24, 0.02, 0.3, x, y, CUT, sides=4)


def pedestal(f):
    f.cyl("White", 1.9, 0.5, 0, 0, 0, sides=28)
    f.cyl("Accent", 1.7, 0.3, 0, 0, 0.5, sides=28)
    f.lathe("White", [(0, 0.8), (1.0, 0.8), (0.75, 1.3), (0.7, 2.6), (1.15, 3.0), (1.3, 3.25), (0, 3.25)], steps=28)
    f.torus("Accent", 0.74, 0.1, 0, 0, 1.9, major=28, minor=6)
    f.torus("Gold", 1.2, 0.1, 0, 0, 3.2, major=28, minor=6)


def build(bpy, kit, name):
    f = F(bpy, kit)
    {"pet_egg": egg, "egg_pedestal": pedestal}.get(name, lambda f: half(f, name == "pet_egg_top"))(f)
