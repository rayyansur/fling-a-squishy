"""Throw a Squishy 3D icons (older screens). Menu, store and reward icons are flat: flat_ui.py."""
import math
import os
import sys

from icon_kit import icon

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "models"))
import _squishy as S  # noqa: E402


@icon("sp", view=(16, -24))
def sp(bpy, kit):
    # a slingshot fork with a glowing star: Sling Power
    wood = S.M(kit, "#FF4FA3")
    S.stick(bpy, "Frame", (0, 0, 0), (0, 0, 1.4), 0.22, wood, sides=8)
    for s in (-1, 1):
        S.stick(bpy, "Frame", (0, 0, 1.4), (s * 0.8, 0, 2.6), 0.2, wood, sides=8)
        S.ball(bpy, "Tips", 0.24, (s * 0.8, 0, 2.65), S.M(kit, "#FFD23F"), sides=8, stacks=4)
    S.ball(bpy, "Frame", 0.24, (0, 0, 1.4), wood, sides=8, stacks=4)
    S.star(bpy, "Star", 0.55, (0.95, -0.3, 1.2), S.M(kit, "#FFD23F", emit=0.6), thick=0.18)


@icon("upgrades", view=(14, -22))
def upgrades(bpy, kit):
    # a bubbling goo flask
    glass = S.M(kit, "#E6F7FF", rough=0.1)
    S.rings(bpy, "Flask", [(0.0, 0.0), (1.0, 0.0), (1.1, 0.6), (0.8, 1.4), (0.35, 1.9), (0.35, 2.6), (0.0, 2.6)], glass, sides=12)
    S.rings(bpy, "Goo", [(0.0, 0.02), (1.02, 0.02), (1.12, 0.6), (0.85, 1.2), (0.0, 1.2)], S.M(kit, "#7CF25A", emit=0.3), sides=12, scale=(1.03, 1.03, 1))
    S.ball(bpy, "Bubble", 0.22, (0.05, 0, 2.95), S.M(kit, "#7CF25A", emit=0.3), sides=8, stacks=4)
    S.ball(bpy, "Bubble", 0.14, (0.25, 0, 3.35), S.M(kit, "#7CF25A", emit=0.3), sides=8, stacks=4)
    S.cone(bpy, "Arrow", 0.55, 0.7, (1.15, -0.2, 1.6), S.M(kit, "#FF4FA3"), sides=4)
    S.cyl(bpy, "Arrow", 0.2, 0.7, (1.15, -0.2, 0.9), S.M(kit, "#FF4FA3"), sides=6)


@icon("shelf", view=(16, -24))
def shelf(bpy, kit):
    board = S.M(kit, "#FFB3D9")
    lip = S.M(kit, "#FF4FA3")
    for k in range(3):
        kit.box("Boards", 3.2, 0.9, 0.25, 0, 0.6 * k, 1.1 * k, board)
        kit.box("Lips", 3.3, 0.2, 0.35, 0, 0.6 * k - 0.5, 1.1 * k - 0.05, lip)
    cols = ["#7CF25A", "#3EC5FF", "#FFD23F", "#9B5CFF", "#FF8A3D"]
    i = 0
    for k, xs in enumerate(((-1.0, 0.0, 1.0), (-0.5, 0.5), (0.0,))):
        for x in xs:
            S.ball(bpy, "Squishy" + str(i % 5 + 1), 0.38, (x, 0.6 * k, 1.1 * k + 0.55), S.M(kit, cols[i % 5]), scale=(1, 1, 0.85), sides=10, stacks=5)
            i += 1


@icon("resquish", view=(14, -22))
def resquish(bpy, kit):
    m = S.M(kit, "#FFD23F")
    S.body_mesh(bpy, "blob", m)
    S.face(bpy, kit, "blob")
    arrow = S.M(kit, "#9B5CFF")
    pts = []
    for k in range(9):
        a = math.radians(-30 + 250 * k / 8)
        pts.append((1.45 * math.cos(a), -0.2, 0.9 + 1.45 * math.sin(a)))
    S.polyline(bpy, "Arrow", pts, 0.13, arrow, sides=6)
    S.cone(bpy, "Arrow", 0.32, 0.55, pts[0], arrow, sides=6, rot=(0, 160, 0))


# ---------------------------------------------------------------- shop (passes + products)
def _coin(kit, name, x, y, z, r=0.7, tilt=90, gold=None):
    gold = gold or kit.mat("gold", "#FFC93C", rough=0.3, metal=0.5)
    o = kit.cylinder(name, r, r * 0.28, 0, verts=20, mat=gold, bevel=0.05)
    o.rotation_euler = (math.radians(tilt), 0, 0)
    o.location = (x, y, z)
    return o


def _gear(bpy, kit, name, r, center, color="#FFFFFF", rot=(90, 0, 0)):
    """A small flat gear (the 'auto' badge), flat in local XZ when rot=(90,0,0)."""
    n = 8
    pts = []
    for k in range(n * 4):
        a = 2 * math.pi * k / (n * 4)
        rr = r if (k % 4) in (1, 2) else r * 0.76
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    verts, faces = [], []
    for y in (-0.12 * r, 0.12 * r):
        for x, z in pts:
            verts.append((center[0] + x, center[1] + y, center[2] + z))
    m = len(pts)
    for k in range(m):
        k1 = (k + 1) % m
        faces.append((k, k1, m + k1, m + k))
    faces.append(tuple(range(m - 1, -1, -1)))
    faces.append(tuple(range(m, 2 * m)))
    S.obj_from(bpy, name, verts, faces, S.M(kit, color))
    S.cyl(bpy, name + "Hub", r * 0.32, r * 0.3, (center[0], center[1] - 0.16 * r, center[2]), S.M(kit, "#2B1B4A"), sides=10, rot=(90, 0, 0))
