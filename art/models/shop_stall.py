"""The Robux shop stall on the hub plaza (Rayyan: "add a micro transaction robux shop in there").
A candy market stall: a counter, a striped scalloped awning on four posts, a back wall with
shelves of treat jars and a big gold coin on top. The name sign is a part with a SurfaceGui
placed in front of the sign board by the map (game/map/00_world.luau).
Origin = base centre; front = -Y. About 14 wide, 8 deep, 14 tall.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, MATERIALS  # noqa: E402

ROBLOX_MATERIALS = dict(MATERIALS)

W = 13.0  # between the outer posts
FRONT, BACK = -3.4, 3.2
EAVE, RIDGE = 8.6, 10.6  # awning height at the front and the back


def build(bpy, kit):
    f = F(bpy, kit)
    # floor plinth
    f.box("Stone", W + 1.2, BACK - FRONT + 1.6, 0.4, 0, (FRONT + BACK) / 2, 0, bevel=0.12)
    # counter: wood front, cream top with a coral trim
    f.box("Wood", W - 1.0, 2.2, 3.4, 0, FRONT + 1.4, 0.4, bevel=0.15)
    f.box("Cream", W - 0.6, 2.8, 0.35, 0, FRONT + 1.4, 3.8, bevel=0.1)
    f.box("Coral", W - 0.9, 0.25, 0.5, 0, FRONT + 0.25, 2.6, bevel=0.08)
    # back wall and two shelves of treat jars
    f.box("Cream", W - 0.4, 0.5, 8.4, 0, BACK - 0.25, 0.4, bevel=0.12)
    colors = ["Pink", "Sky", "Lime", "Gold", "Grape", "Orange"]
    for row, z in enumerate((3.6, 6.0)):
        f.box("WoodDark", W - 1.6, 1.3, 0.25, 0, BACK - 1.0, z, bevel=0.06)
        for i in range(6):
            x = -W / 2 + 1.7 + i * (W - 3.4) / 5
            c = colors[(i + row * 3) % len(colors)]
            f.cyl("Glass", 0.5, 1.2, x, BACK - 1.0, z + 0.25, sides=14)
            for j in range(3):
                a = j * 2.1 + i
                f.ball(c, 0.22, x + 0.2 * math.cos(a), BACK - 1.0 + 0.2 * math.sin(a), z + 0.55 + j * 0.25, segs=8)
            f.cyl("Coral", 0.52, 0.18, x, BACK - 1.0, z + 1.45, sides=14)
    # four candy-cane posts
    for x in (-W / 2, W / 2):
        for y, h in ((FRONT, EAVE), (BACK, RIDGE)):
            f.cyl("White", 0.32, h, x, y, 0.4, sides=12)
            for k in range(int(h / 1.4)):
                f.torus("Coral", 0.33, 0.09, x, y, 0.4 + 0.7 + k * 1.4, major=12, minor=5)
    # striped awning: sloped boards from the back (high) to the front (low)
    n = 8
    depth = BACK - FRONT + 1.4
    slope = math.atan2(RIDGE - EAVE, BACK - FRONT)
    for i in range(n):
        x = -W / 2 - 0.4 + (i + 0.5) * (W + 0.8) / n
        role = "Coral" if i % 2 == 0 else "White"
        f.box(role, (W + 0.8) / n, depth / math.cos(slope), 0.3, x, (FRONT + BACK) / 2 - 0.7,
              (EAVE + RIDGE) / 2 + 0.4, rot=(slope, 0, 0))
        # a scallop hanging off the front edge
        f.cyl(role, (W + 0.8) / n / 2, 0.3, x, FRONT - 1.35, EAVE + 0.1, sides=16, axis="y")
    # sign board over the awning and a big coin on top
    f.box("Gold", 10.0, 0.5, 2.8, 0, BACK - 0.2, RIDGE + 0.6, bevel=0.2)
    f.box("Ink", 9.4, 0.3, 2.3, 0, BACK - 0.5, RIDGE + 0.85, bevel=0.1)
    f.cyl("Gold", 1.5, 0.45, 0, BACK - 0.2, RIDGE + 4.9, sides=28, axis="y")
    f.cyl("Glow", 1.05, 0.5, 0, BACK - 0.2, RIDGE + 4.9, sides=28, axis="y")
