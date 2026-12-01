"""Shared machine extras (Line.luau places them): gears and the crank wheel spin about their own
X axis in game (Spin attribute), so their axle runs along Blender X. Origin = the centre of round
spinning pieces; base centre for standing ones."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402

ROBLOX_MATERIALS = materials_for()


def gear(bpy, kit):
    # diameter 2, 0.7 thick: teeth, a recessed face, a hub, four holes suggested by dark studs
    f = F(bpy, kit)
    f.gear("Accent", 1.0, 0.7, teeth=12)
    f.cyl("SteelLight", 0.32, 0.9, 0, 0, 0, sides=20, axis="x")
    for j in range(4):
        a = j * math.pi / 2 + math.pi / 4
        f.cyl("SteelDark", 0.14, 0.76, 0, 0.55 * math.cos(a), 0.55 * math.sin(a), sides=12, axis="x")


def wheel(bpy, kit):
    # a crank wheel, diameter 2: rim, six spokes, hub, a handle knob
    f = F(bpy, kit)
    f.torus("Accent", 0.9, 0.12, 0, 0, 0, rot=(0, 90, 0), major=36, minor=10)
    for j in range(6):
        a = j * math.pi / 3
        f.tube("SteelLight", [(0, 0, 0), (0, 0.85 * math.cos(a), 0.85 * math.sin(a))], 0.06, smooth=False)
    f.cyl("Steel", 0.22, 0.4, 0, 0, 0, sides=16, axis="x")
    f.cyl("Ink", 0.1, 0.5, -0.25, 0.9, 0, sides=10, axis="x")


def tank(bpy, kit):
    # a 3-wide tank on short legs, 6 tall, domed, two accent bands and rivets
    f = F(bpy, kit)
    for j in range(3):
        a = j * 2 * math.pi / 3
        f.cyl("Steel", 0.16, 0.9, 1.1 * math.cos(a), 1.1 * math.sin(a), 0, sides=10)
    f.lathe("SteelLight", [(0, 0.8), (1.4, 0.8), (1.5, 1.0), (1.5, 4.9), (1.35, 5.4), (0.9, 5.85), (0.3, 6.0), (0, 6.0)], steps=28)
    for z in (1.6, 4.3):
        f.torus("Accent", 1.52, 0.16, 0, 0, z, major=32, minor=8)
    for j in range(8):
        a = j * math.pi / 4
        f.ball("SteelDark", 0.08, 1.52 * math.cos(a), 1.52 * math.sin(a), 3.0)
    f.cyl("Steel", 0.15, 0.6, 0, 0, 6.0, sides=10)


def chimney(bpy, kit):
    # a tapered stack 5 tall with a flared cap and two bands
    f = F(bpy, kit)
    f.lathe("SteelDark", [(0, 0), (0.75, 0), (0.62, 4.4), (0.82, 4.6), (0.82, 5.0), (0.55, 5.0), (0.55, 4.8), (0, 4.8)], steps=20)
    for z in (1.2, 3.0):
        f.torus("Accent", 0.72 - z * 0.025, 0.1, 0, 0, z, major=24, minor=6)


def star(bpy, kit):
    # a puffy star 2 across facing -Y (the game turns it so it spins about the vertical)
    f = F(bpy, kit)
    f.star("Gold", 1.0, 0.45)
    f.ball("White", 0.12, -0.25, -0.24, 0.25, scale=(1, 0.4, 1))


BUILDERS = {"mx_gear": gear, "mx_wheel": wheel, "mx_tank": tank, "mx_chimney": chimney, "mx_star": star}
