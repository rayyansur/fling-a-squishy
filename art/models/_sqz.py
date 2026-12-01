"""Squeezers (DESIGN "The pipeline"): one family per stage, authored at tier 1 for that stage's
squishy size and scale. Two models each:
  sqz<k>_frame  everything that stands still (reaches the floor, so tier scaling keeps it grounded)
  sqz<k>_head   what moves (the game marks its parts Move and drives Motion)
Higher tiers place the same two models scaled: X/Z by b_t / b_1, Y by h_t / h_1 (game/map/lib/Line).
The motion numbers the game needs (head bottom at rest, strike clearance, pivot, travel) are
written to art/specs/squeezers.json by `python3 art/models/_sqz.py` (keep in step with these).

Coordinates below are the game's (x along the belt = the way squishies arrive, y up, z sideways);
R() turns them into Blender's (x, y = z, z = y). Origin = the plate centre on the floor.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402

PLATE_TOP = 2.3
SIZES = [2.1, 2.5, 2.8, 3.2, 4, 5, 6, 8]          # Config/Squishies sizes
SCALES = [1, 1.15, 1.3, 1.5, 1.7, 1.95, 2.2, 2.5]  # Config/Factory stage scale

ROBLOX_MATERIALS = materials_for()


def base_b(size, tier):
    w = size + 1.6
    return (w + 3) * min(1.25, 0.85 + tier * 0.08)


def dims(k, tier=1):
    size, sc = SIZES[k - 1], SCALES[k - 1]
    s = sc * (1 + (tier - 1) * 0.14)
    return size, base_b(size, tier), 8 * s


def spec(k):
    size, b, h = dims(k)
    if k == 1:
        return {"motion": "press", "bottom": PLATE_TOP + size * 0.75 + 2.6, "off": 0.25}
    if k == 2:
        lidT = 1.35
        return {"motion": "swing", "pivot": [b / 2 + 0.4, PLATE_TOP + size * 0.6 + lidT / 2, 0], "angle": 68, "off": 0}
    if k == 3:
        return {"motion": "press", "bottom": PLATE_TOP + size * 0.75 + 2.2, "off": 0.2, "cycle": 0.55}
    if k == 4:
        headD = 2.6 + 0.45 + size * 0.3
        reach = b / 2 + 3
        headY = PLATE_TOP + headD / 2 + 0.1
        return {"motion": "swing", "pivot": [0, headY + reach * 0.55 + 0.4, reach], "angle": 62, "cycle": 0.85}
    if k == 5:
        d = 2.4 + size * 0.45 + 0.3
        return {"motion": "press", "bottom": PLATE_TOP + size * 0.75 + 1.6, "off": 0.25, "roller": d}
    if k == 6:
        d = 2 + size * 0.35 + 0.25
        return {"motion": "press", "bottom": PLATE_TOP + size * 0.75 + 1.4, "off": 0.3, "roller": d}
    if k == 7:
        return {"motion": "jaw", "travel": b / 2 - size * 0.45, "cycle": 0.75}
    return {"motion": "press", "bottom": PLATE_TOP + size * 0.75 + 2, "off": 0.25, "cycle": 0.9}


class G:
    """Game-coordinate wrapper over F."""

    def __init__(self, f):
        self.f = f

    def box(self, role, x, y, z, sx, sy, sz, bevel=None, rot=None):
        # centre (x, y, z), size along game axes
        return self.f.box(role, sx, sz, sy, x, z, y - sy / 2, bevel=bevel, rot=rot)

    def ycyl(self, role, x, y, z, d, h, sides=24, bevel=None):
        return self.f.cyl(role, d / 2, h, x, z, y - h / 2, sides=sides, bevel=bevel)

    def xcyl(self, role, x, y, z, d, length, sides=24):
        return self.f.cyl(role, d / 2, length, x, z, y, sides=sides, axis="x")

    def zcyl(self, role, x, y, z, d, length, sides=24):
        return self.f.cyl(role, d / 2, length, x, z, y, sides=sides, axis="y")

    def ball(self, role, x, y, z, d, scale=(1, 1, 1)):
        return self.f.ball(role, d / 2, x, z, y, scale=scale)

    def lathe(self, role, profile, x, y, z, steps=28):
        # profile (r, dy) about a vertical axis at (x, z), base y
        return self.f.lathe(role, profile, steps=steps, x=x, y=z, z=y)

    def beam(self, role, a, b, d, sides=16):
        return self.f.tube(role, [(a[0], a[2], a[1]), (b[0], b[2], b[1])], d / 2, smooth=False)

    def torus_yz(self, role, x, y, z, R, r, sweep=None):
        """A ring standing in the game's YZ plane (facing along X), centre (x, y, z)."""
        if sweep is None:
            return self.f.torus(role, R, r, x, z, y, rot=(0, 90, 0), major=36, minor=12)
        a0, a1 = sweep
        pts = []
        n = 28
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            pts.append((x, z + R * math.cos(a), y + R * math.sin(a)))
        return self.f.tube(role, pts, r)


def column(g, role, x, z, d, top, ring_role="Accent"):
    """A round column from the floor with a footing, rings and a capital."""
    g.lathe(role, [(0, 0), (d * 0.75, 0), (d * 0.75, 0.5), (d * 0.55, 0.8), (d * 0.5, 1.0), (d * 0.5, top - 1.0),
                   (d * 0.6, top - 0.6), (d * 0.7, top - 0.2), (d * 0.7, top), (0, top)], x, 0, z, steps=20)
    for y in (1.6, top - 1.0):
        g.ycyl(ring_role, x, y, z, d * 1.12, 0.45, sides=20)


def bolts(g, xs, y, z, d=0.5):
    for x in xs:
        g.ball("SteelLight", x, y, z, d, scale=(1, 0.6, 1))


# ------------------------------------------------------------------ base (all families)
def build_base(bpy, kit):
    """The plinth and plate at b = 6 (the game scales X/Z by b / 6; Y stays)."""
    g = G(F(bpy, kit))
    b = 6
    g.box("Steel", 0, 0.6, 0, b + 2, 1.2, b + 2, bevel=0.3)
    g.box("Accent", 0, 1.3, 0, b + 2.3, 0.32, b + 2.3, bevel=0.12)
    g.lathe("SteelLight", [(0, 1.45), (b / 2 - 0.2, 1.45), (b / 2 - 0.2, 2.1), (b / 2 - 0.35, PLATE_TOP), (0, PLATE_TOP)], 0, 0, 0, steps=36)
    g.f.torus("SteelDark", b / 2 - 0.05, 0.2, 0, 0, 1.75, major=40, minor=8)
    for sx in (-1, 1):
        for sz in (-1, 1):
            g.ball("SteelLight", sx * (b / 2 + 0.45), 1.5, sz * (b / 2 + 0.45), 0.8, scale=(1, 0.55, 1))


# ------------------------------------------------------------------ families
def fam1(g, head):
    """Steam press: fluted columns, a crowned beam with a steam drum; a bamboo steamer head."""
    size, b, h = dims(1)
    col = 1.45
    sp = spec(1)
    rest = sp["bottom"]
    headH, hd = 1.8, b - 1.2
    if not head:
        for sz in (-1, 1):
            column(g, "Steel", 0, sz * (b / 2 + 0.3), col, h + 1.2)
        top = h + 1.2
        g.box("Accent", 0, top + 0.9, 0, col + 1.6, 1.8, b + col * 2 + 1.2, bevel=0.45)
        g.box("Cream", 0, top + 1.9, 0, col + 1.2, 0.3, b + col * 2 + 0.6, bevel=0.1)
        g.lathe("SteelLight", [(0, top + 1.8), (1.6, top + 1.8), (1.6, top + 2.8), (1.3, top + 3.3), (0.5, top + 3.5), (0.3, top + 4.1), (0.45, top + 4.3), (0, top + 4.3)], 0, 0, 0)
        bolts(g, [-0.9, 0.9], top + 0.9, -(b / 2 + col + 0.65))
        bolts(g, [-0.9, 0.9], top + 0.9, b / 2 + col + 0.65)
    else:
        g.ycyl("SteelLight", 0, (rest + headH + h + 1.2) / 2, 0, 1.3, h + 1.2 - rest - headH + 0.4, sides=20)
        # a bamboo steamer: two stacked trays with slat bands, a domed lid and a knob
        g.lathe("Wood", [(0, rest), (hd / 2 - 0.1, rest), (hd / 2, rest + 0.15), (hd / 2, rest + headH), (0, rest + headH)], 0, 0, 0, steps=32)
        for y in (rest + 0.35, rest + headH * 0.5, rest + headH - 0.25):
            g.f.torus("WoodDark", hd / 2 + 0.02, 0.14, 0, 0, y, major=40, minor=6)
        g.lathe("WoodDark", [(0, rest + headH), (hd / 2 + 0.15, rest + headH), (hd / 2, rest + headH + 0.3), (hd * 0.3, rest + headH + 0.7), (0.4, rest + headH + 0.8), (0, rest + headH + 0.8)], 0, 0, 0, steps=32)
        g.ycyl("Accent", 0, rest + headH * 0.5, 0, hd + 0.25, 0.4, sides=32)


def fam2(g, head):
    """Waffle iron: a rounded body with a hinge and a dial panel; a gridded lid (built closed)."""
    size, b, h = dims(2)
    sp = spec(2)
    hx, hy, _ = sp["pivot"]
    lidT = 1.35
    if not head:
        ph = h * 0.75
        g.box("Steel", hx + 0.8, (hy + 0.4) / 2, 0, 1.8, hy + 0.4, b * 0.62, bevel=0.35)
        g.zcyl("SteelLight", hx, hy, 0, 1.3, b * 0.78)
        g.box("Steel", hx + 1.9, (ph + 1.2) / 2, 0, 1.1, ph + 1.2, b, bevel=0.4)
        g.box("Accent", hx + 1.9, ph + 1.3, 0, 1.4, 0.5, b + 0.3, bevel=0.15)
        g.xcyl("Cream", hx + 1.3, ph * 0.7 + 1.2, 0, 2.4, 0.3, sides=32)
        g.xcyl("Accent", hx + 1.35, ph * 0.7 + 1.2, 0, 2.7, 0.2, sides=32)
        # the griddle on the plate: a raised waffle grid
        for i in range(-2, 3):
            g.box("Gold", i * (b - 1.4) / 5, PLATE_TOP + 0.1, 0, 0.25, 0.2, b - 1.4, bevel=0.05)
            g.box("Gold", 0, PLATE_TOP + 0.1, i * (b - 1.4) / 5, b - 1.4, 0.2, 0.25, bevel=0.05)
    else:
        L = b + 0.4
        cx = hx - L / 2
        g.box("Accent", cx, hy, 0, L, lidT, b, bevel=0.5)
        # the waffle grid underneath
        for i in range(-2, 3):
            g.box("Gold", cx + i * (L - 1.4) / 5, hy - lidT / 2 - 0.08, 0, 0.3, 0.2, b - 1, bevel=0.05)
            g.box("Gold", cx, hy - lidT / 2 - 0.08, i * (b - 1.4) / 5, L - 1, 0.2, 0.3, bevel=0.05)
        g.box("SteelLight", cx, hy + lidT / 2 + 0.2, 0, L * 0.7, 0.4, b * 0.7, bevel=0.15)
        g.zcyl("Ink", cx - L / 2 - 0.9, hy + 0.3, 0, 0.8, b * 0.5)
        for zz in (-b * 0.25, b * 0.25):
            g.xcyl("SteelLight", cx - L / 2 - 0.45, hy + 0.3, zz, 0.5, 1.2, sides=12)
        g.zcyl("SteelLight", hx, hy, 0, 1.0, b * 0.5)


def fam3(g, head):
    """Boba plunger: round posts, a domed top, a glass pearl tank; a cup on a striped straw."""
    size, b, h = dims(3)
    rest = spec(3)["bottom"]
    hd = b - 1.6
    if not head:
        for sx in (-1, 1):
            for sz in (-1, 1):
                column(g, "Steel", sx * (b / 2 - 0.2), sz * (b / 2 - 0.2), 1.1, h + 1.2)
        g.box("Accent", 0, h + 1.5, 0, b + 1, 1.0, b + 1, bevel=0.4)
        g.lathe("SteelLight", [(0, h + 2), (b * 0.32, h + 2), (b * 0.3, h + 2.5), (b * 0.18, h + 2.9), (0, h + 3)], 0, 0, 0)
        tx = -(b / 2 + 2.2)
        g.lathe("Glass", [(0, 0), (1.6, 0), (1.7, 0.4), (1.7, h * 0.55), (1.4, h * 0.6), (0, h * 0.6)], tx, 0, b / 4)
        g.ycyl("Accent", tx, h * 0.6 + 0.2, b / 4, 3.6, 0.5)
        g.ycyl("Accent", tx, 0.3, b / 4, 3.8, 0.6)
        for j in range(9):
            a = j * 2.1
            g.ball("Ink", tx + math.cos(a) * 0.8, 0.9 + (j % 3) * 0.9, b / 4 + math.sin(a) * 0.8, 1.0)
    else:
        straw = h + 1.2 - rest
        g.lathe("Accent", [(0, rest), (hd / 2 - 0.3, rest), (hd / 2, rest + 0.3), (hd / 2 + 0.15, rest + 1.4), (0, rest + 1.4)], 0, 0, 0, steps=32)
        g.f.torus("White", hd / 2 + 0.15, 0.2, 0, 0, rest + 1.45, major=40, minor=8)
        g.lathe("White", [(0, rest + 1.4), (0.55, rest + 1.4), (0.55, rest + 1.4 + straw), (0, rest + 1.4 + straw)], 0, 0, 0, steps=16)
        n = int(straw / 1.4)
        for j in range(n):
            y = rest + 1.4 + (j + 0.5) * straw / n
            g.f.cyl("Accent", 0.58, 0.45, 0, 0, y - 0.22, sides=16, bevel=0.05)


def fam4(g, head):
    """Mochi mallet: a wooden A-frame and axle, a wooden mortar round the plate; the mallet
    (built at the moment it hits)."""
    size, b, h = dims(4)
    sp = spec(4)
    _, pivY, reach = sp["pivot"]
    headD = 2.6 + 0.45 + size * 0.3
    headL = headD * 1.5
    headY = PLATE_TOP + headD / 2 + 0.1
    if not head:
        for sx in (-1, 1):
            g.beam("WoodDark", (sx * 2.6, 0, reach + 1.3), (sx * 0.9, pivY + 0.3, reach), 1.2)
            g.beam("WoodDark", (sx * 2.6, 0, reach - 1.3), (sx * 0.9, pivY + 0.3, reach), 1.0)
        g.box("Steel", 0, 0.4, reach, 6.8, 0.8, 3.4, bevel=0.3)
        g.xcyl("SteelLight", 0, pivY, reach, 0.9, 3.6)
        for sx in (-1, 1):
            g.xcyl("Accent", sx * 1.9, pivY, reach, 1.4, 0.4)
        # the mortar (usu): a fat wooden tub round the plate
        g.lathe("Wood", [(0, 0), (b / 2 + 0.5, 0), (b / 2 + 0.7, 0.4), (b / 2 + 0.55, 1.6), (b / 2 + 0.65, 2.0), (b / 2 - 0.1, 2.15), (b / 2 - 0.15, 1.2), (0, 1.2)], 0, 0, 0, steps=32)
        for y in (0.5, 1.6):
            g.f.torus("Accent", b / 2 + 0.62, 0.12, 0, 0, y, major=40, minor=6)
    else:
        a = (0, pivY, reach)
        c = (0, headY, 0)
        dx, dy, dz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
        L = math.sqrt(dx * dx + dy * dy + dz * dz)
        e = (c[0] + dx / L * headD * 0.1, c[1] + dy / L * headD * 0.1, c[2] + dz / L * headD * 0.1)
        g.beam("Wood", a, e, 0.8)
        g.lathe("Cream", [(0, -headL / 2), (headD / 2 - 0.25, -headL / 2), (headD / 2, -headL / 2 + 0.25), (headD / 2, headL / 2 - 0.25), (headD / 2 - 0.25, headL / 2), (0, headL / 2)], 0, 0, 0, steps=28)
        o = g.f.bpy.context.view_layer.objects.active
        _lay_x(g, o, (0, headY, 0))
        for xx in (-headL * 0.3, headL * 0.3):
            g.xcyl("Accent", xx, headY, 0, headD + 0.2, 0.45)


def _lay_x(g, o, centre):
    """Turn a lathe built about the vertical (at the origin) to lie along X at `centre` (game)."""
    import mathutils
    m = mathutils.Matrix.Translation((centre[0], centre[2], centre[1])) @ mathutils.Matrix.Rotation(math.pi / 2, 4, "Y")
    o.data.transform(m)
    o.data.update()


def fam5(g, head):
    """Gummy roller: two rounded towers with slots, a crown beam, a mould tray; the roller drum
    (its stripes are parts in game: they spin)."""
    size, b, h = dims(5)
    sp = spec(5)
    d = sp["roller"]
    rest = sp["bottom"] + d / 2
    if not head:
        for sz in (-1, 1):
            z = sz * (b / 2 + 0.7)
            g.box("Steel", 0, (h + 1.2) / 2, z, 2.4, h + 1.2, 1.8, bevel=0.6)
            g.box("SteelDark", -1.22, (h + 1.2) / 2 + 0.4, z, 0.15, h - 2, 0.8, bevel=0.05)
            g.ball("Accent", 0, h + 1.4, z, 2.0, scale=(1.1, 0.6, 0.9))
        g.box("Accent", 0, h + 1.9, 0, 2.6, 1.4, b + 3.6, bevel=0.55)
        hx = b / 2 + 2.6
        g.box("Pink", hx, 1.4, 0, 3.2, 2.8, b * 0.8, bevel=0.5)
        for j in (-1, 0, 1):
            g.ball(("Coral", "Lime", "Sky")[j + 1], hx, 3.3, j * b * 0.22, 1.3, scale=(1, 1.1, 1))
    else:
        g.zcyl("SteelLight", 0, rest, 0, 0.9, b + 1.8)
        for zz in (-(b / 2 + 0.1), b / 2 + 0.1):
            g.box("SteelLight", 0, (rest + h + 1.2) / 2, zz, 0.9, h + 1.2 - rest, 0.7, bevel=0.25)
        g.zcyl("Accent", 0, rest, 0, d, b - 1)
        for zz in (-(b / 2 - 0.9), b / 2 - 0.9):
            g.zcyl("White", 0, rest, zz, d + 0.35, 0.5)


def fam6(g, head):
    """Cloud wringer: curvy cast side frames on feet, a top bar and spring screw; the top roller
    with its bearings (crank wheel and stripes are parts: they spin)."""
    size, b, h = dims(6)
    sp = spec(6)
    d = sp["roller"]
    rest = sp["bottom"] + d / 2
    if not head:
        for sz in (-1, 1):
            z = sz * (b / 2 + 0.6)
            # an arch-shaped frame: two curved legs meeting at the top
            for sx in (-1, 1):
                g.beam("SteelLight", (sx * 1.9, 0, z), (sx * 0.9, h * 0.55, z), 1.0)
                g.beam("SteelLight", (sx * 0.9, h * 0.55, z), (0, h + 1.2, z), 1.0)
            g.box("Steel", 0, 0.5, z, 5.2, 1.0, 1.8, bevel=0.35)
            g.ball("Accent", 0, h + 1.6, z, 1.5)
        g.box("Steel", 0, h + 1.2, 0, 1.4, 1.1, b + 1.4, bevel=0.45)
        g.lathe("SteelDark", [(0, rest), (0.45, rest), (0.45, h + 1.2), (0, h + 1.2)], 0, 0, 0, steps=12)
        for y in range(int(rest + 1), int(h + 1)):
            g.f.torus("SteelDark", 0.55, 0.1, 0, 0, y, major=16, minor=6)
    else:
        for zz in (-(b / 2 - 0.2), b / 2 - 0.2):
            g.box("Steel", 0, rest, zz, 1.7, 1.7, 0.9, bevel=0.35)
        g.zcyl("Cream", 0, rest, 0, d, b - 0.6, sides=32)


def fam7(g, head):
    """Crystal jaw crusher: ram housings on rails, a gantry with a gem; the two jaws (closed
    position in the spec; the game slides them apart to rest)."""
    size, b, h = dims(7)
    travel = spec(7)["travel"]
    jawH = size * 0.8 + 1.5
    gh = max(h * 0.8, jawH + 4)
    if not head:
        for sz in (-1, 1):
            for xx in (-b / 3, b / 3):
                g.box("SteelDark", xx, PLATE_TOP + 0.2, sz * (b / 2 + 1.5), 0.6, 0.4, b + 3, bevel=0.12)
            g.box("Steel", 0, (jawH + 2.4) / 2, sz * (b / 2 + travel + 2.4), b * 0.72, jawH + 2.4, 2.6, bevel=0.6)
            g.box("Accent", 0, jawH + 2.5, sz * (b / 2 + travel + 2.4), b * 0.76, 0.4, 2.8, bevel=0.15)
        for sx in (-1, 1):
            column(g, "Steel", sx * (b / 2 + 0.7), 0, 1.1, gh + 1.2)
        g.box("Accent", 0, gh + 1.6, 0, b + 2.8, 1.0, 1.8, bevel=0.4)
        g.f.cone("Grape", 0.9, 0.0, 1.6, 0, 0, gh + 2.1, sides=6)
        g.f.cone("Grape", 0.9, 0.2, 0.6, 0, 0, gh + 1.6, sides=6)
    else:
        # jaws at rest (open): each sits travel further out than at the strike; each side's meshes
        # get their own names (L / R) so the game can slide them apart
        for sz in (-1, 1):
            before = set(o.name for o in g.f.bpy.context.scene.objects)
            zc = sz * (b / 2 + travel - 0.6)
            g.box("Accent", 0, PLATE_TOP + jawH / 2 + 0.1, zc, b * 0.8, jawH, 2.2, bevel=0.5)
            # crystal teeth on the inner face
            for i in range(-1, 2):
                for yy in (0.3, 0.65):
                    o = g.f.cone("Glass", 0.55, 0.05, 1.0, 0, 0, 0, sides=6)
                    import mathutils
                    rot = mathutils.Matrix.Rotation(sz * math.pi / 2, 4, "X")
                    pos = mathutils.Matrix.Translation((i * b * 0.25, zc - sz * 1.1, PLATE_TOP + jawH * yy + 0.1))
                    o.data.transform(pos @ rot)
            g.xcyl("SteelLight", 0, PLATE_TOP + jawH / 2 + 0.1, sz * (b / 2 + travel + 1.0), 1.3, 1.2)
            for o in list(g.f.bpy.context.scene.objects):
                if o.name not in before:
                    o.name = o.name.split(".")[0] + ("R" if sz > 0 else "L")


def fam8(g, head):
    """Galaxy press: a smooth ring frame with a glowing inner ring on two legs, a black-hole core
    with a disc on top; a dark round press head with a glowing rim on a rod."""
    size, b, h = dims(8)
    rest = spec(8)["bottom"]
    r = b / 2 + 1.6
    cy = PLATE_TOP + r * 0.95
    hd, headH = b - 1.4, 2.05
    if not head:
        g.torus_yz("Accent", 0, cy, 0, r, 0.85, sweep=(-0.45, math.pi + 0.45))
        g.torus_yz("Glow", -1.0, cy, 0, r - 0.5, 0.22, sweep=(-0.4, math.pi + 0.4))
        for sz in (-1, 1):
            zz = sz * r * math.cos(-0.45)
            top = cy + r * math.sin(-0.45)
            g.box("Steel", 0, (top + 0.5) / 2, zz, 3.0, top + 0.5, 3.0, bevel=0.6)
        core = cy + r + 2.6
        g.ycyl("SteelLight", 0, (cy + r + core) / 2, 0, 1.2, core - cy - r)
        g.ball("Night", 0, core, 0, 3.4)
        g.f.torus("Orange", 2.8, 0.35, 0, 0, core, rot=(12, 0, 0), major=36, minor=8)
    else:
        g.lathe("Night", [(0, rest), (hd / 2 - 0.3, rest), (hd / 2, rest + 0.3), (hd / 2, rest + headH - 0.3), (hd / 2 - 0.4, rest + headH), (0, rest + headH)], 0, 0, 0, steps=32)
        g.f.torus("Glow", hd / 2 + 0.05, 0.22, 0, 0, rest + 0.35, major=40, minor=8)
        top = PLATE_TOP + (b / 2 + 1.6) * 1.95
        g.ycyl("SteelLight", 0, (rest + headH + top) / 2, 0, 1.35, top - rest - headH)


FAMILIES = [fam1, fam2, fam3, fam4, fam5, fam6, fam7, fam8]


def build(bpy, kit, k, head):
    FAMILIES[k - 1](G(F(bpy, kit)), head)


def write_spec(path):
    out = {}
    for k in range(1, 9):
        size, b, h = dims(k)
        s = spec(k)
        s["b"], s["h"], s["size"] = b, h, size
        out[str(k)] = s
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(out, f, indent=1, sort_keys=True)


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    write_spec(os.path.join(here, "..", "specs", "squeezers.json"))
    print("wrote art/specs/squeezers.json")
