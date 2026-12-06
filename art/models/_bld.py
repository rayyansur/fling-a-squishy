"""Stage buildings (DESIGN "Map": each grander as the hill climbs), open at the front like a doll's
house so you see the workshop inside. Three models per stage, the build steps the game drops in one
after another when the building is bought (Buttons.assemble):
  bld<k>_1 floor   plinth, floor, steps, rug
  bld<k>_2 walls   back and side walls with windows, pillars, the header beam for the sign
  bld<k>_3 roof    the stage's roof and its pendant lights
  (and three furniture sets, bld<k>_in1..in3, each its own buy once the house is up)
Origin = the front-centre on the yard floor; the building runs back along +Y (game +Z, uphill).
Sizes are in art/specs/buildings.json (written by `python3 art/models/_bld.py`) for the sign.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _fac import F, materials_for  # noqa: E402
import _props as P  # noqa: E402

ROBLOX_MATERIALS = materials_for()

HALF = [14.5, 15, 17.5, 16.5, 19.5, 12, 20.5, 21.5]  # Config/Map.BuildingHalf
D = 17.0
H = [9, 9.5, 10, 10, 9.5, 14, 11, 10.5]
WALL = ["Accent", "Cream", "White", "Cream", "White", "White", "White", "White"]
TRIM = ["Cream", "Accent", "Accent", "WoodDark", "Accent", "Accent", "Accent", "Accent"]


def dims(k):
    w = HALF[k - 1] * 2 - 2
    return w, D, H[k - 1]


# ------------------------------------------------------------------ step 1: floor
def floor(f, k):
    w, d, h = dims(k)
    f.box("Stone", w + 1.2, d + 1.0, 0.6, 0, d / 2, 0, bevel=0.25)
    # planks / tiles
    tile = "Wood" if k in (1, 2, 4) else "Cream"
    alt = "WoodDark" if k in (1, 2, 4) else "SteelLight"
    f.box(tile, w - 0.4, d - 0.6, 0.12, 0, d / 2 + 0.1, 0.6, bevel=0.03)
    n = int(w // 2.2)
    for i in range(n + 1):
        x = -w / 2 + 0.4 + i * (w - 0.8) / n
        f.box(alt, 0.1, d - 0.8, 0.14, x, d / 2 + 0.1, 0.6, bevel=0.0)
    # the front steps across the opening
    for j, (yy, zz) in enumerate(((-1.0, 0.0), (-0.4, 0.0))):
        f.box("Stone", w * 0.6 - j * 1.2, 1.2 - j * 0.4, 0.3 + j * 0.3, 0, yy + 0.4, zz, bevel=0.1)
    P.rug(f, 0, d * 0.42, 0.72, w * 0.32, d * 0.3)


# ------------------------------------------------------------------ step 2: walls
def window(f, x, y, z, ww, wh, face, trim):
    """A framed window on a wall face: face "back" (on y) or "side" (on x)."""
    if face == "back":
        f.box("Glass", ww, 0.95, wh, x, y, z, bevel=0.05)
        f.box(trim, ww + 0.5, 1.05, 0.3, x, y, z - 0.25, bevel=0.1)
        f.box(trim, ww + 0.5, 1.05, 0.25, x, y, z + wh, bevel=0.08)
        f.box(trim, 0.2, 1.0, wh, x, y, z, bevel=0.04)
    else:
        f.box("Glass", 0.95, ww, wh, x, y, z, bevel=0.05)
        f.box(trim, 1.05, ww + 0.5, 0.3, x, y, z - 0.25, bevel=0.1)
        f.box(trim, 1.05, ww + 0.5, 0.25, x, y, z + wh, bevel=0.08)
        f.box(trim, 1.0, 0.2, wh, x, y, z, bevel=0.04)


def walls(f, k):
    w, d, h = dims(k)
    wall, trim = WALL[k - 1], TRIM[k - 1]
    t = 0.8
    z0 = 0.6
    f.box(wall, w, t, h, 0, d - t / 2, z0, bevel=0.2)
    for sx in (-1, 1):
        f.box(wall, t, d - 0.4, h, sx * (w / 2 - t / 2), d / 2 + 0.2, z0, bevel=0.2)
    # a skirting band and a top band
    f.box(trim, w + 0.2, t + 0.15, 0.6, 0, d - t / 2, z0, bevel=0.15)
    for sx in (-1, 1):
        f.box(trim, t + 0.15, d - 0.4, 0.6, sx * (w / 2 - t / 2), d / 2 + 0.2, z0, bevel=0.15)
    # windows: back wall row, two per side
    nb = max(2, int(w // 7))
    for i in range(nb):
        x = -w / 2 + (i + 0.5) * w / nb
        window(f, x, d - t / 2, z0 + h * 0.35, min(3.4, w / nb - 2), h * 0.4, "back", trim)
    for sx in (-1, 1):
        for yy in (d * 0.35, d * 0.72):
            window(f, sx * (w / 2 - t / 2), yy, z0 + h * 0.35, 3.0, h * 0.4, "side", trim)
    # front pillars and the header beam (the game hangs the name board on it)
    for sx in (-1, 1):
        f.lathe(trim, [(0, 0), (0.95, 0), (0.95, 0.5), (0.75, 0.8), (0.7, h - 0.6), (0.9, h - 0.3), (0.9, h), (0, h)], steps=20, x=sx * (w / 2 - 0.3), y=0.4, z=z0)
    f.box(trim, w + 0.6, 1.4, 1.4, 0, 0.4, z0 + h - 1.4, bevel=0.35)
    # a striped awning under the header
    n = int(w // 2)
    for i in range(n):
        role = "Accent" if i % 2 == 0 else "White"
        x = -w / 2 + 1 + (i + 0.5) * (w - 2) / n
        f.box(role, (w - 2) / n, 1.8, 0.25, x, -0.6, z0 + h - 2.0, bevel=0.05, rot=(-18, 0, 0))


# ------------------------------------------------------------------ step 3: roofs
def gable(f, w, d, top, role, trim, pitch=26, over=1.2):
    hd = d / 2 + over
    rise = math.tan(math.radians(pitch)) * hd
    sl = hd / math.cos(math.radians(pitch))
    for s in (-1, 1):
        f.box(role, w + over * 2, sl, 0.7, 0, d / 2 + s * hd / 2, top + rise / 2 - 0.2, bevel=0.25, rot=(-s * pitch, 0, 0))
    f.cyl(trim, 0.55, w + over * 2 + 0.3, 0, d / 2, top + rise + 0.25, sides=16, axis="x")
    # gable ends
    for sx in (-1, 1):
        x0, x1 = sx * (w / 2 - 0.8), sx * (w / 2)
        v = [(x0, -0.2, top), (x0, d + 0.2, top), (x0, d / 2, top + rise - 0.1),
             (x1, -0.2, top), (x1, d + 0.2, top), (x1, d / 2, top + rise - 0.1)]
        f.poly("Cream", v, [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])
    return rise


def roof(f, k):
    w, d, h = dims(k)
    top = 0.6 + h
    trim = TRIM[k - 1]
    if k == 1:  # barn: a gable roof with a ridge roll and a chimney
        rise = gable(f, w, d, top, "SteelLight", "Cream", 26)
        f.lathe("Brick", [(0, 0), (0.9, 0), (0.9, 4), (1.1, 4.1), (1.1, 4.5), (0, 4.5)], steps=16, x=w / 3, y=d * 0.7, z=top + rise * 0.4)
    elif k == 2:  # warehouse: sawtooth roof with glass on the steep faces
        teeth = 4
        tw = d / teeth
        for j in range(teeth):
            y0 = j * tw
            f.wedge("Accent", w + 1.0, tw, 3.0, 0, y0 + tw / 2, top)
            f.box("Glass", w + 0.6, 0.25, 2.8, 0, y0 + tw - 0.15, top, bevel=0.05)
        f.box("Cream", w + 1.4, d + 0.6, 0.4, 0, d / 2, top - 0.3, bevel=0.15)
    elif k == 3:  # pavilion: a deep flat roof, glass lantern and a rooftop tank
        f.box("SteelLight", w + 3, d + 2.5, 0.8, 0, d / 2 - 0.4, top, bevel=0.35)
        f.box("Accent", w + 3.2, d + 2.7, 0.35, 0, d / 2 - 0.4, top + 0.1, bevel=0.15)
        f.box("Glass", w * 0.4, d * 0.4, 1.6, -w * 0.15, d * 0.55, top + 0.8, bevel=0.2)
        P.tank(f, w * 0.3, d * 0.6, top + 0.8, "Accent", 4.5)
    elif k == 4:  # pagoda: two tiers of eaves with upturned corners and a finial
        for tier, (ww, dd, zz) in enumerate(((w + 4, d + 4, top), (w * 0.6, d * 0.65, top + 3.2))):
            f.box("Accent", ww, dd, 0.7, 0, d / 2, zz, bevel=0.3)
            f.box("Accent", ww * 0.8, dd * 0.8, 1.4, 0, d / 2, zz + 0.7, bevel=0.5)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    f.cone("Accent", 0.45, 0.05, 1.4, sx * ww / 2, d / 2 + sy * dd / 2, zz + 0.3, sides=8)
            if tier == 0:
                f.box("WoodDark", w * 0.62, d * 0.66, 1.2, 0, d / 2, zz + 2.0, bevel=0.2)
        f.cyl("Gold", 0.25, 2.5, 0, d / 2, top + 5.3, sides=10)
        for zz in (0.6, 1.2, 1.8):
            f.torus("Gold", 0.5, 0.12, 0, d / 2, top + 5.3 + zz, major=16, minor=6)
    elif k == 5:  # workshop: flat roof with candy-cane vents and a pipe run
        f.box("White", w + 1.6, d + 1.4, 0.8, 0, d / 2, top, bevel=0.3)
        f.box("Accent", w + 1.8, d + 1.6, 0.3, 0, d / 2, top + 0.15, bevel=0.1)
        for x in (-w / 3, 0, w / 3):
            f.cyl("White", 0.55, 3.0, x, d * 0.6, top + 0.8, sides=14)
            for zz in (0.5, 1.4, 2.3):
                f.cyl("Coral", 0.58, 0.4, x, d * 0.6, top + 0.8 + zz, sides=14)
            f.ball("Coral", 0.65, x, d * 0.6, top + 3.9, segs=12)
        f.cyl("SteelLight", 0.4, w * 0.9, 0, d * 0.3, top + 1.3, sides=12, axis="x")
    elif k == 6:  # sky station: a glass dome with a ring and an antenna with a beacon
        f.box("SteelLight", w + 1.6, d + 1.4, 0.8, 0, d / 2, top, bevel=0.3)
        r = min(w, d) * 0.42
        f.lathe("Glass", [(r * math.cos(a * math.pi / 16), top + 0.8 + r * math.sin(a * math.pi / 16)) for a in range(9)] + [(0, top + 0.8 + r)], steps=28, x=0, y=d / 2)
        f.torus("Accent", r + 0.1, 0.3, 0, d / 2, top + 0.9, major=32, minor=8)
        f.cyl("SteelDark", 0.15, 5.0, 0, d / 2, top + 0.8 + r, sides=8)
        f.ball("Glow", 0.5, 0, d / 2, top + 6.0 + r, segs=12)
    elif k == 7:  # geode lab: flat roof, skylight prisms, vents
        f.box("SteelLight", w + 1.4, d + 1.2, 0.8, 0, d / 2, top, bevel=0.3)
        f.box("Accent", w + 1.6, d + 1.4, 0.3, 0, d / 2, top + 0.15, bevel=0.1)
        for x in (-w / 4, w / 4):
            f.wedge("Glass", 5, 3, 2, x, d * 0.45, top + 0.8)
        for x in (-w / 2 + 3, w / 2 - 3):
            f.cyl("SteelDark", 0.6, 2.2, x, d * 0.75, top + 0.8, sides=14)
            f.cone("SteelDark", 0.95, 0.2, 0.6, x, d * 0.75, top + 3.0, sides=14)
        P.crystal(f, 0, d * 0.75, top + 0.8, 1.6, "Grape")
    else:  # observatory: a big dome with an opening slit, a telescope poking out
        f.box("SteelLight", w + 1.4, d + 1.2, 0.8, 0, d / 2, top, bevel=0.3)
        r = min(w, d) * 0.48
        f.lathe("SteelLight", [(r * math.cos(a * math.pi / 16), top + 0.8 + r * math.sin(a * math.pi / 16)) for a in range(9)] + [(0, top + 0.8 + r)], steps=32, x=0, y=d / 2)
        f.torus("Accent", r + 0.05, 0.35, 0, d / 2, top + 1.0, major=36, minor=8)
        # the slit: a dark band over the dome
        f.tube("Night", [(0, d / 2 - r * math.cos(a), top + 0.8 + r * math.sin(a)) for a in [i * math.pi / 12 for i in range(1, 7)]], 0.9)
        f.cyl("White", 0.8, 6.0, 0, d / 2 - r * 0.4, top + 0.8 + r * 0.7, sides=16, rot=(-50, 0, 0))
        f.cyl("Accent", 0.95, 0.6, 0, d / 2 - r * 0.4, top + 0.8 + r * 0.7, sides=16, rot=(-50, 0, 0))


# ------------------------------------------------------------------ step 4: inside
def inside(f, k, g):
    """One of the stage's three furniture sets (bought one at a time once the house is up):
    g = 1 the centrepiece, 2 the second station, 3 the shelves and plants corner."""
    w, d, h = dims(k)
    z = 0.72
    top = 0.6 + h
    hw = w / 2 - 1.6
    if g == 3:
        # shelves on the back wall, a plant by each front pillar (every workshop has them)
        for x in (-hw * 0.55, hw * 0.55):
            P.shelf(f, x, d - 1.5, z, w=min(5, w * 0.2), h=min(5.5, h - 2.5))
        for sx in (-1, 1):
            P.plant(f, sx * (w / 2 - 1.8), 1.6, z, 0.9, pot="Accent" if k != 5 else "Coral")
    if k == 1:  # dumplings
        if g == 1:  # Steamer Counter
            P.counter(f, 0, d * 0.62, z, w=w * 0.38)
            for x in (-2.5, 0, 2.5):
                P.steamer_stack(f, x, d * 0.62, z + 2.6, 3 if x else 4)
            P.lantern(f, hw - 1, d * 0.8, top - 2.2)
            P.lantern(f, -hw + 1, d * 0.8, top - 2.2)
        elif g == 2:  # Prep Table
            P.table(f, -hw + 2.5, d * 0.35, z, 3.4, 2.2)
            P.tray(f, -hw + 2.5, d * 0.35, z + 2.2)
            for x in (-2.0, 2.0):
                P.stool(f, x, d * 0.45, z)
        else:  # Pantry
            P.crates(f, hw - 2.5, d * 0.3, z, yaw=15)
            P.sack(f, hw - 0.8, d * 0.62, z)
    elif k == 2:  # butter
        if g == 1:  # Butter Churns
            for x in (-hw + 1.5, -hw + 3.2, -hw + 4.9):
                P.churn(f, x, d * 0.6, z)
        elif g == 2:  # Toaster Bench
            P.table(f, 2, d * 0.62, z, 6, 2.2, top="Cream")
            for x in (0.2, 3.8):
                P.toaster(f, x, d * 0.62, z + 2.2)
            P.barrel(f, -2, d * 0.3, z, "Gold")
        else:  # Grain Store
            P.crates(f, hw - 3, d * 0.3, z, yaw=-10)
            for x in (hw - 1, hw - 2.2):
                P.sack(f, x, d * 0.65, z, "Gold")
    elif k == 3:  # boba
        if g == 1:  # Tea Bar
            P.counter(f, 0, d * 0.5, z, w=w * 0.5)
            for i in range(6):
                P.cup(f, -w * 0.2 + i * w * 0.08, d * 0.5, z + 2.6, ("Coral", "Gold", "Sky", "Lime", "Grape", "Pink")[i])
            for x in (-w * 0.18, -w * 0.06, w * 0.06, w * 0.18):
                P.stool(f, x, d * 0.36, z)
        elif g == 2:  # Tea Urns
            for x in (-w * 0.15, w * 0.05, w * 0.22):
                P.urn(f, x, d * 0.75, z)
            P.barrel(f, -hw + 1, d * 0.6, z, "Ink")
        else:  # Menu Shelves
            P.plant(f, hw - 0.5, d * 0.55, z, 1.3, pot="Sky")
    elif k == 4:  # mochi
        if g == 1:  # Tea Tables
            for x in (-w * 0.2, w * 0.2):
                P.table(f, x, d * 0.45, z, 3.2, 2.2, h=1.1, top="WoodDark", legs="WoodDark")
                P.tray(f, x, d * 0.45, z + 1.1, item="White")
                for sx in (-1, 1):
                    P.cushion(f, x + sx * 2.2, d * 0.45, z, "Accent")
        elif g == 2:  # Mochi Mortar
            P.barrel(f, 0, d * 0.72, z, "Wood", "Accent")
            for x in (-w * 0.3, 0, w * 0.3):
                P.lantern(f, x, d * 0.25, top - 2.0, "Accent")
        else:  # Bonsai Corner
            P.bonsai(f, hw - 1.5, d * 0.7, z)
            P.bonsai(f, -hw + 1.5, d * 0.7, z)
    elif k == 5:  # gummy
        if g == 1:  # Gummy Moulds
            for x in (-w * 0.22, w * 0.05):
                P.table(f, x, d * 0.5, z, 5, 2.2, top="White", legs="SteelLight")
                P.mould(f, x, d * 0.5, z + 2.2)
        elif g == 2:  # Candy Mixer
            P.machine(f, w * 0.3, d * 0.55, z, "Accent")
            P.crates(f, hw - 2.5, d * 0.2, z)
        else:  # Jar Shelves
            for i, role in enumerate(("Coral", "Lime", "Sky", "Gold")):
                P.jar(f, -hw + 0.8 + i * 1.2, d * 0.25, z, role, 1.1)
    elif k == 6:  # cloud
        if g == 1:  # Cloud Sofas
            P.sofa(f, -w * 0.2, d * 0.55, z, "Sky", w=5)
            P.sofa(f, w * 0.2, d * 0.55, z, "Blush", w=5)
            P.table(f, 0, d * 0.35, z, 2.4, 1.6, h=1.3, top="White", legs="SteelLight")
        elif g == 2:  # Cotton Machine
            P.machine(f, hw - 1.5, d * 0.7, z, "Accent")
        else:  # Balloon Bunch
            for i in range(5):
                P.balloon(f, -hw + 1 + i * 0.9, d * 0.75, z + 4.5 + (i % 2) * 0.6, ("Coral", "Gold", "Sky", "Lime", "Pink")[i])
            for x in (-w * 0.25, 0, w * 0.25):
                P.balloon(f, x, d * 0.2, top - 1.8, "White")
    elif k == 7:  # crystal lab
        if g == 1:  # Lab Benches
            for x in (-w * 0.22, w * 0.12):
                P.table(f, x, d * 0.45, z, 5, 2, top="White", legs="SteelLight")
                for i in range(4):
                    P.flask(f, x - 1.5 + i, d * 0.45, z + 2.2, ("Lime", "Grape", "Sky", "Pink")[i])
        elif g == 2:  # Lab Consoles
            P.console(f, w * 0.33, d * 0.62, z, "Accent")
            P.console(f, -w * 0.38, d * 0.62, z, "Accent")
            P.tank(f, hw - 0.5, d * 0.3, z, "Accent", 4)
        else:  # Crystal Racks
            for x in (-w * 0.05, w * 0.25):
                P.crystal(f, x, d * 0.75, z, 1.1, ("Grape", "Sky")[int(x > 0)])
    else:  # observatory
        if g == 1:  # Big Telescope
            P.telescope(f, 0, d * 0.55, z, yaw=0)
            for x in (-w * 0.12, w * 0.12):
                P.chair(f, x, d * 0.4, z, "Accent", yaw=180)
        elif g == 2:  # Star Consoles
            P.console(f, -w * 0.25, d * 0.62, z, "Accent")
            P.console(f, w * 0.25, d * 0.62, z, "Accent")
            P.globe(f, -hw + 1.5, d * 0.3, z, "Sky")
            P.globe(f, hw - 1.5, d * 0.3, z, "Grape")
        else:  # Planet Mobile
            for i, role in enumerate(("Orange", "Sky", "Gold", "Pink")):
                f.ball(role, 0.35 + i * 0.1, -w * 0.3 + i * w * 0.2, d * 0.3, top - 2.0, segs=12)
                f.cyl("Ink", 0.02, 1.4, -w * 0.3 + i * w * 0.2, d * 0.3, top - 1.6, sides=4, bevel=0)


def roof_and_lights(f, k):
    roof(f, k)
    w, d, h = dims(k)
    for x in (-w / 4, w / 4):
        P.pendant(f, x, d * 0.45, 0.6 + h - 0.2)


STEPS = {1: floor, 2: walls, 3: roof_and_lights}


def build(bpy, kit, k, step):
    STEPS[step](F(bpy, kit), k)


def build_inside(bpy, kit, k, g):
    inside(F(bpy, kit), k, g)


def write_spec(path):
    out = {}
    for k in range(1, 9):
        w, d, h = dims(k)
        out[str(k)] = {"w": w, "d": d, "h": h, "sign": [0.6 + h - 0.7, -0.35, min(10, w * 0.45)]}
    with open(path, "w") as f:
        json.dump(out, f, indent=1, sort_keys=True)


if __name__ == "__main__":
    here = os.path.dirname(os.path.abspath(__file__))
    write_spec(os.path.join(here, "..", "specs", "buildings.json"))
    print("wrote art/specs/buildings.json")
