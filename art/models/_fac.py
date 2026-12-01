"""Shared helpers for factory art (machines, buildings, props). Toy-like and soft: every box is
bevelled, every round thing has 16-32 sides, one recolourable "Accent" mesh per model (the game
paints it the stage's colour). Mesh names are colour roles: one name = one MeshPart.

Blender: Z up, front faces -Y (Roblox -Z). 1 unit = 1 stud. Base at Z = 0 unless noted.
"""
import math

C = {
    "Steel": "#5E6F94", "SteelLight": "#A9BAD6", "SteelDark": "#46557A", "Accent": "#BBBBBB",
    "Cream": "#FFF1DA", "White": "#FFFFFF", "Ink": "#2B1B4A", "Wood": "#D9A066", "WoodDark": "#B56F4E",
    "Glass": "#BFE8FF", "Gold": "#FFD23F", "Coral": "#FF5C7A", "Pink": "#FF4FA3", "Sky": "#3EC5FF",
    "Grape": "#9B5CFF", "Lime": "#7CF25A", "Orange": "#FF8A3D", "Night": "#2E2468", "Leaf": "#3E9E4A",
    "LeafLight": "#5CC95A", "Rock": "#E0976A", "Stone": "#C9C2D6", "Path": "#F2D3A0", "Brick": "#C8643F",
    "Glow": "#FFE58A", "Blush": "#FF9EC7", "Water": "#7FD8FF", "Mint": "#3ED68A",
}
MATERIALS = {"Glass": "Glass", "Glow": "Neon", "Water": "Glass", "Brick": "Brick", "WoodDark": "Wood",
             "Wood": "Wood", "Stone": "Slate"}


class F:
    """Builder bound to one model: f.box("Steel", ...) etc. Names pick the colour."""

    def __init__(self, bpy, kit):
        self.bpy, self.kit = bpy, kit

    def m(self, role):
        hexc = C.get(role, C["Accent"])
        rough = 0.25 if role in ("Glass", "Water", "Glow") else 0.5
        return self.kit.mat("f_" + role, hexc, rough)

    # ---- primitives (centre x, y; base z) ----------------------------------------------------
    def box(self, role, sx, sy, sz, x=0, y=0, z=0, bevel=None, rot=None):
        b = min(sx, sy, sz) * 0.18 if bevel is None else bevel
        if min(sx, sy, sz) < 0.3 or b < 0.04:
            b = 0.0
        o = self.kit.box(role, sx, sy, sz, x, y, z, self.m(role), bevel=min(b, 0.6))
        if b and b < 0.2 and "bevel" in o.modifiers:
            o.modifiers["bevel"].segments = 1
        if rot:
            self._rot(o, rot, (x, y, z + sz / 2))
        return o

    def cyl(self, role, r, h, x=0, y=0, z=0, sides=24, bevel=None, axis="z", rot=None):
        """A cylinder; axis z = upright (base at z), x / y = lying with its centre at (x, y, z)."""
        b = min(r, h) * 0.15 if bevel is None else bevel
        if min(r, h) < 0.25 or b < 0.04:
            b = 0.0
        if axis == "z":
            o = self.kit.cylinder(role, r, h, z, verts=sides, mat=self.m(role), bevel=min(b, 0.5), x=x, y=y)
        else:
            o = self.kit.cylinder(role, r, h, -h / 2, verts=sides, mat=self.m(role), bevel=min(b, 0.5))
            o.rotation_euler = (0, math.pi / 2, 0) if axis == "x" else (math.pi / 2, 0, 0)
            o.location = (x, y, z)
            self.bpy.context.view_layer.update()
            self._apply(o)
        if b and b < 0.2 and "bevel" in o.modifiers:
            o.modifiers["bevel"].segments = 1
        if rot:
            self._rot(o, rot, (x, y, z))
        self._smooth_sides(o, axis)
        return o

    def cone(self, role, r1, r2, h, x=0, y=0, z=0, sides=24):
        o = self.kit.cone(role, r1, r2, h, z, verts=sides, mat=self.m(role), bevel=min(r1, h) * 0.08)
        o.location.x += x
        o.location.y += y
        self._apply(o)
        self._smooth_sides(o)
        return o

    def ball(self, role, r, x=0, y=0, z=0, scale=(1, 1, 1), segs=20):
        o = self.kit.sphere(role, r, z, self.m(role), segs=segs, x=x, y=y)
        o.scale = scale
        self._apply(o)
        return o

    def torus(self, role, R, r, x=0, y=0, z=0, rot=(0, 0, 0), major=32, minor=12):
        self.bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=major,
                                              minor_segments=minor, location=(x, y, z),
                                              rotation=tuple(math.radians(a) for a in rot))
        o = self.kit.finish(self.bpy.context.active_object, self.m(role), name=role)
        self._apply(o)
        return o

    def tube(self, role, pts, r, smooth=True):
        return self.kit.tube(role, pts, r, self.m(role), smooth=smooth, res=3)

    def lathe(self, role, profile, steps=28, x=0, y=0, z=0):
        o = self.kit.lathe(role, profile, self.m(role), steps=steps)
        o.location = (x, y, z)
        self._apply(o)
        return o

    def wedge(self, role, sx, sy, sz, x=0, y=0, z=0, rot=None):
        """A triangular prism (roof gables): the slope rises from -Y to +Y."""
        bpy = self.bpy
        hx, hy = sx / 2, sy / 2
        v = [(-hx, -hy, 0), (hx, -hy, 0), (hx, hy, 0), (-hx, hy, 0), (-hx, hy, sz), (hx, hy, sz)]
        f = [(0, 1, 2, 3), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1), (3, 2, 5, 4)]
        me = bpy.data.meshes.new(role)
        me.from_pydata(v, [], f)
        me.update()
        o = bpy.data.objects.new(role, me)
        bpy.context.collection.objects.link(o)
        o.location = (x, y, z)
        self.kit.finish(o, self.m(role), smooth=False)
        if rot:
            o.rotation_euler = tuple(math.radians(a) for a in rot)
        self._apply(o)
        return o

    def poly(self, role, verts, faces, smooth=False):
        me = self.bpy.data.meshes.new(role)
        me.from_pydata(verts, [], faces)
        me.update()
        o = self.bpy.data.objects.new(role, me)
        self.bpy.context.collection.objects.link(o)
        return self.kit.finish(o, self.m(role), smooth=smooth)

    # ---- shapes -----------------------------------------------------------------------------
    def gear(self, role, r, thick, teeth=12, x=0, y=0, z=0, axis="x"):
        """A toothed gear: teeth round a disc, axis along X (spins about X in game)."""
        verts, faces = [], []
        n = teeth * 4
        ro, ri = r, r * 0.84
        for j in range(n):
            a = 2 * math.pi * j / n
            rr = ro if (j % 4) in (1, 2) else ri
            for s in (-thick / 2, thick / 2):
                verts.append((s, rr * math.cos(a), rr * math.sin(a)))
        c0 = len(verts)
        verts += [(-thick / 2, 0, 0), (thick / 2, 0, 0)]
        for j in range(n):
            a0, a1 = 2 * j, 2 * ((j + 1) % n)
            faces.append((a0, a1, a1 + 1, a0 + 1))
            faces.append((c0, a1, a0))
            faces.append((c0 + 1, a0 + 1, a1 + 1))
        o = self.poly(role, verts, faces)
        o.location = (x, y, z)
        if axis == "z":
            o.rotation_euler = (0, math.pi / 2, 0)
        self._apply(o)
        return o

    def star(self, role, r, thick, x=0, y=0, z=0, points=5, plane="xz"):
        """A puffy star in the XZ plane (faces -Y)."""
        verts = [(0, -thick / 2, 0), (0, thick / 2, 0)]
        ring = []
        for j in range(points * 2):
            a = math.pi / 2 + math.pi * j / points
            rr = r if j % 2 == 0 else r * 0.48
            ring.append(len(verts))
            verts.append((rr * math.cos(a), 0, rr * math.sin(a)))
        faces = []
        k = len(ring)
        for j in range(k):
            a, b = ring[j], ring[(j + 1) % k]
            faces.append((0, a, b))
            faces.append((1, b, a))
        o = self.poly(role, verts, faces)
        o.location = (x, y, z)
        mod = o.modifiers.new("sol", "SOLIDIFY")
        mod.thickness = 0.01
        self._apply(o)
        return o

    def rbox_frame(self, role, w, d, h, post, x=0, y=0, z=0):
        """Four round posts and a bevelled top ring: a gantry or table frame."""
        for sx in (-1, 1):
            for sy in (-1, 1):
                self.cyl(role, post / 2, h, x + sx * (w / 2 - post / 2), y + sy * (d / 2 - post / 2), z, sides=16)

    # ---- internals ----------------------------------------------------------------------------
    def _apply(self, o):
        bpy = self.bpy
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    def _rot(self, o, rot, about):
        import mathutils
        self._apply(o)
        m = (mathutils.Matrix.Translation(about) @ mathutils.Euler(tuple(math.radians(a) for a in rot)).to_matrix().to_4x4()
             @ mathutils.Matrix.Translation(tuple(-c for c in about)))
        o.data.transform(m)

    def _smooth_sides(self, o, axis="z"):
        # smooth the round sides, keep flat caps flat
        i = {"x": 0, "y": 1, "z": 2}[axis]
        for p in o.data.polygons:
            p.use_smooth = abs(p.normal[i]) < 0.7
        o.data.update()


def materials_for(*extra):
    d = dict(MATERIALS)
    for e in extra:
        d.update(e)
    return d
