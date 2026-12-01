"""Props: furniture and odds and ends for building interiors and yard decor. Each function takes an
F builder and a position (x, y = Blender ground plane, z = floor height) and optional yaw in
degrees (turns what it built about its own spot). Low segment counts: interiors hold dozens."""
import math


class turned:
    """with turned(f, x, y, yaw): everything built inside turns `yaw` degrees about (x, y)."""

    def __init__(self, f, x, y, yaw):
        self.f, self.x, self.y, self.yaw = f, x, y, yaw

    def __enter__(self):
        self.before = set(o.name for o in self.f.bpy.context.scene.objects)
        return self

    def __exit__(self, *a):
        if not self.yaw:
            return
        import mathutils
        m = (mathutils.Matrix.Translation((self.x, self.y, 0)) @ mathutils.Matrix.Rotation(math.radians(self.yaw), 4, "Z")
             @ mathutils.Matrix.Translation((-self.x, -self.y, 0)))
        for o in self.f.bpy.context.scene.objects:
            if o.name not in self.before and o.type == "MESH":
                o.data.transform(m)
                o.data.update()


# ------------------------------------------------------------------ furniture
def table(f, x, y, z=0, w=3, d=2, h=2.2, top="Wood", legs="WoodDark", yaw=0):
    with turned(f, x, y, yaw):
        f.box(top, w, d, 0.3, x, y, z + h - 0.3, bevel=0.1)
        for sx in (-1, 1):
            for sy in (-1, 1):
                f.cyl(legs, 0.14, h - 0.3, x + sx * (w / 2 - 0.3), y + sy * (d / 2 - 0.3), z, sides=8, bevel=0.02)


def stool(f, x, y, z=0, seat="Accent"):
    f.cyl("SteelLight", 0.1, 1.4, x, y, z, sides=8, bevel=0.02)
    f.cyl("SteelLight", 0.45, 0.1, x, y, z, sides=12, bevel=0.02)
    f.cyl(seat, 0.5, 0.3, x, y, z + 1.4, sides=14, bevel=0.1)


def chair(f, x, y, z=0, seat="Accent", yaw=0):
    with turned(f, x, y, yaw):
        f.box(seat, 1.2, 1.2, 0.25, x, y, z + 1.2, bevel=0.1)
        f.box(seat, 1.2, 0.25, 1.4, x, y + 0.5, z + 1.4, bevel=0.1)
        for sx in (-1, 1):
            for sy in (-1, 1):
                f.cyl("WoodDark", 0.08, 1.2, x + sx * 0.45, y + sy * 0.45, z, sides=6, bevel=0.01)


def bench(f, x, y, z=0, length=4, seat="Wood", yaw=0):
    with turned(f, x, y, yaw):
        for i in range(3):
            f.box(seat, length, 0.38, 0.18, x, y - 0.45 + i * 0.45, z + 1.2, bevel=0.06)
        f.box(seat, length, 0.25, 0.7, x, y + 0.75, z + 1.6, bevel=0.06)
        for sx in (-1, 1):
            f.box("SteelDark", 0.25, 1.3, 1.2, x + sx * (length / 2 - 0.4), y, z, bevel=0.06)
            f.box("SteelDark", 0.25, 0.25, 1.1, x + sx * (length / 2 - 0.4), y + 0.75, z + 1.2, bevel=0.06)


def counter(f, x, y, z=0, w=6, d=1.8, h=2.6, front="Accent", top="Cream", yaw=0):
    with turned(f, x, y, yaw):
        f.box(front, w, d, h - 0.25, x, y, z, bevel=0.2)
        f.box(top, w + 0.3, d + 0.3, 0.25, x, y, z + h - 0.25, bevel=0.1)
        for i in range(int(w // 1.5)):
            f.box("White", 0.12, 0.05, h - 0.9, x - w / 2 + 0.75 + i * 1.5, y - d / 2 - 0.02, z + 0.3, bevel=0.02)


def shelf(f, x, y, z=0, w=4, h=5, yaw=0, jars=("Coral", "Gold", "Sky", "Lime", "Grape", "Pink")):
    with turned(f, x, y, yaw):
        for sx in (-1, 1):
            f.box("WoodDark", 0.25, 1.1, h, x + sx * (w / 2 - 0.12), y, z, bevel=0.05)
        for k in range(4):
            zz = z + 0.4 + k * (h - 0.6) / 3
            f.box("Wood", w, 1.1, 0.18, x, y, zz, bevel=0.04)
            if k < 3:
                n = int(w // 0.9)
                for i in range(n):
                    role = jars[(i + k * 2) % len(jars)]
                    jx = x - w / 2 + 0.6 + i * (w - 1.2) / max(1, n - 1)
                    if (i + k) % 2 == 0:
                        f.box(role, 0.6, 0.6, 0.7, jx, y, zz + 0.18, bevel=0.1)
                    else:
                        f.cyl(role, 0.28, 0.75, jx, y, zz + 0.18, sides=8, bevel=0)


def crate(f, x, y, z=0, s=1.4, yaw=0, role="Wood"):
    with turned(f, x, y, yaw):
        f.box(role, s, s, s, x, y, z, bevel=0.08)
        for sy in (-1, 1):
            f.box("WoodDark", s + 0.04, 0.06, 0.18, x, y + sy * s / 2, z + s * 0.2, bevel=0.02)
            f.box("WoodDark", s + 0.04, 0.06, 0.18, x, y + sy * s / 2, z + s * 0.75, bevel=0.02)


def crates(f, x, y, z=0, yaw=0):
    with turned(f, x, y, yaw):
        crate(f, x, y, z, 1.5)
        crate(f, x + 1.6, y + 0.1, z, 1.4, yaw=8)
        crate(f, x + 0.8, y, z + 1.5, 1.3, yaw=-10)


def barrel(f, x, y, z=0, role="Wood", band="SteelDark"):
    f.lathe(role, [(0, 0), (0.6, 0), (0.75, 0.5), (0.8, 1.0), (0.75, 1.5), (0.6, 2.0), (0, 2.0)], steps=10, x=x, y=y, z=z)
    for zz in (0.35, 1.65):
        f.torus(band, 0.72, 0.06, x, y, z + zz, major=16, minor=4)


def sack(f, x, y, z=0, role="Cream"):
    f.ball(role, 0.7, x, y, z + 0.55, scale=(1, 0.85, 0.85), segs=8)
    f.cone(role, 0.3, 0.12, 0.45, x, y, z + 1.05, sides=8)
    f.torus("WoodDark", 0.22, 0.05, x, y, z + 1.08, major=12, minor=4)


def rug(f, x, y, z=0, w=5, d=3.5, role="Accent", border="Cream"):
    f.box(border, w, d, 0.06, x, y, z, bevel=0.02)
    f.box(role, w - 0.5, d - 0.5, 0.08, x, y, z, bevel=0.02)


def lantern(f, x, y, z, role="Accent", hang=True):
    if hang:
        f.cyl("Ink", 0.03, 1.0, x, y, z + 0.9, sides=4, bevel=0)
    f.ball(role, 0.5, x, y, z + 0.5, scale=(1, 1, 1.2), segs=8)
    f.cyl("Ink", 0.25, 0.12, x, y, z + 1.05, sides=10, bevel=0.02)
    f.cyl("Ink", 0.25, 0.12, x, y, z - 0.05, sides=10, bevel=0.02)


def pendant(f, x, y, z, role="Glow"):
    """A hanging lamp from the ceiling at z (its bottom about 1.6 lower)."""
    f.cyl("Ink", 0.03, 1.2, x, y, z - 1.2, sides=4, bevel=0)
    f.cone("SteelDark", 0.55, 0.15, 0.5, x, y, z - 1.6, sides=14)
    f.ball(role, 0.25, x, y, z - 1.65, segs=8)


def plant(f, x, y, z=0, s=1.0, pot="Coral", leaf="Leaf"):
    f.lathe(pot, [(0, 0), (0.45 * s, 0), (0.6 * s, 0.9 * s), (0.68 * s, 1.0 * s), (0, 1.0 * s)], steps=10, x=x, y=y, z=z)
    for i, (dx, dy, dz, r) in enumerate(((0, 0, 1.6, 0.6), (0.35, 0.1, 1.3, 0.45), (-0.3, -0.15, 1.35, 0.45), (0.05, 0.25, 2.0, 0.4))):
        f.ball(leaf if i % 2 == 0 else "LeafLight", r * s, x + dx * s, y + dy * s, z + dz * s, segs=8)


def jar(f, x, y, z=0, role="Coral", s=1.0):
    f.lathe("Glass", [(0, 0), (0.4 * s, 0), (0.45 * s, 0.2 * s), (0.45 * s, 0.9 * s), (0.3 * s, 1.0 * s), (0, 1.0 * s)], steps=10, x=x, y=y, z=z)
    f.cyl(role, 0.32 * s, 0.2 * s, x, y, z + 1.0 * s, sides=12, bevel=0.03)
    for i in range(3):
        f.ball(role, 0.16 * s, x + (i - 1) * 0.15 * s, y, z + 0.25 * s + i * 0.18 * s, segs=6)


def machine(f, x, y, z=0, role="Accent", yaw=0):
    """A small mixer machine: a body, a bowl, an arm and a dial."""
    with turned(f, x, y, yaw):
        f.box("SteelLight", 1.6, 1.4, 1.0, x, y, z, bevel=0.25)
        f.box(role, 0.5, 1.2, 2.6, x + 0.55, y, z + 1.0, bevel=0.2)
        f.box(role, 1.6, 1.0, 0.5, x + 0.1, y, z + 3.2, bevel=0.2)
        f.lathe("White", [(0, 0), (0.45, 0), (0.75, 0.8), (0.65, 0.85), (0, 0.85)], steps=10, x=x - 0.2, y=y, z=z + 1.0)
        f.cyl("SteelDark", 0.08, 0.8, x - 0.2, y, z + 2.4, sides=6, bevel=0)
        f.ball("Gold", 0.15, x + 0.82, y - 0.62, z + 2.5, segs=6)


def sofa(f, x, y, z=0, role="Accent", yaw=0, w=4):
    with turned(f, x, y, yaw):
        f.box(role, w, 1.8, 1.0, x, y, z, bevel=0.35)
        f.box(role, w, 0.6, 1.4, x, y + 0.7, z + 1.0, bevel=0.3)
        for sx in (-1, 1):
            f.box(role, 0.6, 1.8, 0.9, x + sx * (w / 2 - 0.3), y, z + 1.0, bevel=0.3)
        for i in range(2):
            f.box("Cream", w / 2 - 0.7, 1.3, 0.35, x + (i - 0.5) * (w / 2 - 0.5), y - 0.15, z + 1.0, bevel=0.15)


def balloon(f, x, y, z, role="Coral"):
    f.ball(role, 0.55, x, y, z, scale=(1, 1, 1.18), segs=8)
    f.tube("Ink", [(x, y, z - 0.6), (x + 0.1, y, z - 1.4), (x - 0.05, y, z - 2.3)], 0.02)


def flask(f, x, y, z=0, role="Lime"):
    f.lathe("Glass", [(0, 0), (0.45, 0), (0.5, 0.15), (0.4, 0.55), (0.14, 0.85), (0.14, 1.3), (0, 1.3)], steps=10, x=x, y=y, z=z)
    f.lathe(role, [(0, 0.02), (0.42, 0.02), (0.46, 0.15), (0.36, 0.5), (0, 0.5)], steps=10, x=x, y=y, z=z)


def crystal(f, x, y, z=0, s=1.0, role="Grape"):
    for i, (dx, dy, h, r, lean) in enumerate(((0, 0, 2.2, 0.45, 0), (0.5, 0.2, 1.4, 0.32, 18), (-0.45, 0.15, 1.6, 0.35, -16), (0.1, -0.45, 1.1, 0.28, 12))):
        with turned(f, x, y, 0):
            o1 = f.cone(role, r * s, r * 0.9 * s, h * 0.75 * s, x + dx * s, y + dy * s, z, sides=6)
            o2 = f.cone(role, r * 0.9 * s, 0.02, h * 0.3 * s, x + dx * s, y + dy * s, z + h * 0.75 * s, sides=6)
            if lean:
                import mathutils
                m = (mathutils.Matrix.Translation((x + dx * s, y + dy * s, z)) @ mathutils.Matrix.Rotation(math.radians(lean), 4, "X" if i % 2 else "Y")
                     @ mathutils.Matrix.Translation((-(x + dx * s), -(y + dy * s), -z)))
                for o in (o1, o2):
                    o.data.transform(m)


def console(f, x, y, z=0, role="Accent", yaw=0):
    with turned(f, x, y, yaw):
        f.box("SteelLight", 2.4, 1.2, 2.0, x, y, z, bevel=0.2)
        f.box(role, 2.4, 0.8, 0.5, x, y - 0.05, z + 2.0, bevel=0.15, rot=(25, 0, 0))
        f.box("Night", 2.0, 0.15, 1.2, x, y + 0.45, z + 2.3, bevel=0.05)
        for i in range(4):
            f.ball(("Coral", "Gold", "Lime", "Sky")[i], 0.1, x - 0.75 + i * 0.5, y - 0.35, z + 2.25, segs=6)


def telescope(f, x, y, z=0, yaw=0):
    with turned(f, x, y, yaw):
        for j in range(3):
            a = j * 2 * math.pi / 3
            f.tube("SteelDark", [(x + 0.9 * math.cos(a), y + 0.9 * math.sin(a), z), (x, y, z + 2.2)], 0.08, smooth=False)
        f.cyl("White", 0.45, 4.0, x, y, z + 2.4, sides=16, rot=(-40, 0, 0))
        f.cyl("Accent", 0.55, 0.5, x, y, z + 2.4, sides=16, rot=(-40, 0, 0))


def globe(f, x, y, z=0, role="Sky"):
    f.cyl("WoodDark", 0.45, 0.2, x, y, z, sides=12)
    f.cyl("Gold", 0.06, 1.0, x, y, z + 0.2, sides=6, bevel=0)
    f.ball(role, 0.6, x, y, z + 1.5, segs=8)
    f.torus("Gold", 0.68, 0.04, x, y, z + 1.5, rot=(90, 0, 23), major=20, minor=4)


def steamer_stack(f, x, y, z=0, n=3):
    for i in range(n):
        f.cyl("Wood", 0.7, 0.42, x, y, z + i * 0.44, sides=16, bevel=0.05)
    f.lathe("WoodDark", [(0, 0), (0.72, 0), (0.4, 0.3), (0, 0.35)], steps=10, x=x, y=y, z=z + n * 0.44)


def tray(f, x, y, z=0, role="Cream", items=6, item="White"):
    f.box("SteelLight", 1.8, 1.2, 0.12, x, y, z, bevel=0.04)
    for i in range(items):
        f.ball(item, 0.22, x - 0.6 + (i % 3) * 0.6, y - 0.25 + (i // 3) * 0.5, z + 0.25, scale=(1, 1, 0.8), segs=8)


def cup(f, x, y, z=0, role="Accent"):
    f.lathe("Glass", [(0, 0), (0.28, 0), (0.35, 0.9), (0, 0.9)], steps=10, x=x, y=y, z=z)
    f.cyl(role, 0.3, 0.45, x, y, z + 0.05, sides=10, bevel=0.02)
    f.cyl("White", 0.06, 0.7, x + 0.1, y, z + 0.8, sides=6, bevel=0)


def urn(f, x, y, z=0, role="SteelLight"):
    f.lathe(role, [(0, 0), (0.6, 0), (0.7, 0.3), (0.7, 1.6), (0.45, 1.9), (0.2, 2.1), (0, 2.1)], steps=10, x=x, y=y, z=z)
    f.cyl("Ink", 0.07, 0.4, x + 0.6, y - 0.1, z + 0.4, sides=6, axis="x", bevel=0)


def cushion(f, x, y, z=0, role="Accent"):
    f.box(role, 1.3, 1.3, 0.4, x, y, z, bevel=0.18)


def bonsai(f, x, y, z=0):
    f.box("Ink", 1.2, 0.8, 0.4, x, y, z, bevel=0.1)
    f.tube("WoodDark", [(x, y, z + 0.4), (x + 0.2, y, z + 0.9), (x - 0.1, y, z + 1.3)], 0.1)
    f.ball("Pink", 0.45, x - 0.1, y, z + 1.5, scale=(1.3, 1, 0.7), segs=8)
    f.ball("Blush", 0.3, x + 0.35, y, z + 1.1, scale=(1.3, 1, 0.7), segs=8)


def churn(f, x, y, z=0, role="Accent"):
    f.lathe("Wood", [(0, 0), (0.6, 0), (0.55, 1.8), (0.4, 2.0), (0, 2.0)], steps=10, x=x, y=y, z=z)
    for zz in (0.3, 1.5):
        f.torus(role, 0.6, 0.06, x, y, z + zz, major=16, minor=4)
    f.cyl("WoodDark", 0.07, 1.4, x, y, z + 2.0, sides=6, bevel=0)
    f.ball("WoodDark", 0.15, x, y, z + 3.4, segs=6)


def toaster(f, x, y, z=0, role="Accent"):
    f.box(role, 1.6, 1.0, 1.1, x, y, z, bevel=0.3)
    for sx in (-0.35, 0.35):
        f.box("Ink", 0.2, 0.7, 0.1, x + sx, y, z + 1.05, bevel=0.03)
        f.box("Gold", 0.6, 0.15, 0.6, x + sx * 1.0, y, z + 1.05, bevel=0.1, rot=(0, 0, 90))
    f.box("SteelDark", 0.15, 0.08, 0.5, x + 0.7, y - 0.52, z + 0.4, bevel=0.03)


def mould(f, x, y, z=0, role="Pink"):
    f.box(role, 2.4, 1.6, 0.4, x, y, z, bevel=0.15)
    for i in range(6):
        f.ball(("Coral", "Lime", "Sky", "Gold", "Grape", "Orange")[i], 0.22, x - 0.8 + (i % 3) * 0.8, y - 0.35 + (i // 3) * 0.7, z + 0.5, scale=(1, 1, 1.2), segs=8)


def tank(f, x, y, z=0, role="Accent", h=4):
    f.lathe("SteelLight", [(0, 0), (1.0, 0), (1.0, h - 0.4), (0.7, h), (0, h)], steps=10, x=x, y=y, z=z)
    f.torus(role, 1.02, 0.1, x, y, z + h * 0.35, major=20, minor=4)
    f.lathe("Glass", [(0, 0.6), (0.3, 0.6), (0.3, h - 1.0), (0, h - 1.0)], steps=8, x=x, y=y - 0.85, z=z)
