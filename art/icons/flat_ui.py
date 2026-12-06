"""Throw a Squishy menu, store and reward icons: hand-drawn flat stickers (tools/icon_flat.py).

One clear object per icon, the game's candy palette, an ink outline on every part.
"""
from icon_kit import flat

INK = "#2B1B4A"
PINK = "#FF4FA3"
LEMON = "#FFD23F"
LIME = "#7CF25A"
SKY = "#3EC5FF"
GRAPE = "#9B5CFF"
ORANGE = "#FF8A3D"
CREAM = "#FFF3DC"
GOLD = "#FFC93C"
GOLD_DARK = "#E89A00"
RED = "#FF5A6E"
TEAL = "#2EC4B6"
WHITE = "#FFFFFF"


def decal(c, m, color, a=1.0):
    c.paint(m, color, a)


def face(c, cx, cy, s=1.0):
    for dx in (-7, 7):
        e = c.ellipse(cx + dx * s, cy, 2.6 * s, 3.2 * s)
        c.paint(e, INK)
        c.paint(c.circle(cx + dx * s - 0.8 * s, cy - 1.2 * s, 0.9 * s), WHITE)
    c.paint(c.arc(cx, cy + 2.5 * s, 3 * s, 20, 160, 1.6 * s), INK)
    for dx in (-12, 12):
        c.paint(c.ellipse(cx + dx * s, cy + 4 * s, 3.2 * s, 2 * s), "#FF7FB6", 0.8)


def coin(c, cx, cy, r, star=True):
    c.fill(c.ellipse(cx, cy + r * 0.16, r, r * 0.97), GOLD_DARK, shine=0, gloss=False)
    face_ = c.ellipse(cx, cy, r, r * 0.97)
    c.fill(face_, GOLD)
    c.fill(c.ellipse(cx, cy, r * 0.72, r * 0.70), "#FFD84D", line=max(1.2, r * 0.06), shade=0, shine=0.35, gloss=False)
    if star:
        c.fill(c.star(cx, cy + r * 0.02, r * 0.42, r * 0.19), GOLD_DARK, line=0, shade=0, shine=0, gloss=False)


def squishy(c, cx, cy, s, color="#FFF1E6"):
    body = c.poly([(cx - 30 * s, cy + 16 * s), (cx - 28 * s, cy - 2 * s), (cx - 14 * s, cy - 16 * s), (cx, cy - 20 * s),
                   (cx + 14 * s, cy - 16 * s), (cx + 28 * s, cy - 2 * s), (cx + 30 * s, cy + 16 * s), (cx, cy + 20 * s)], smooth=True)
    c.fill(body, color)
    c.fill(c.poly([(cx - 5 * s, cy - 18 * s), (cx, cy - 27 * s), (cx + 6 * s, cy - 18 * s)], smooth=True), color, shade=0.15, gloss=False)
    face(c, cx, cy + 2 * s, s)


# ---------------------------------------------------------------- menu


@flat("shop")
def shop(c):
    c.fill(c.arc(50, 33, 15, 180, 360, 6), LEMON, gloss=False)
    bag = c.soften(c.poly([(20, 34), (80, 34), (86, 90), (14, 90)]), 3)
    c.fill(bag, PINK)
    c.fill(c.rrect(18, 31, 82, 42, 3), "#E0358A", shade=0.1, gloss=False)
    c.fill(c.star(50, 66, 15, 7, round_=1.0), LEMON)


@flat("home")
def home(c):
    c.fill(c.rrect(63, 12, 74, 38, 2), "#C9601C", gloss=False)
    c.fill(c.rrect(20, 44, 80, 92, 3), CREAM)
    c.fill(c.rrect(41, 62, 59, 92, 7), ORANGE, gloss=False)
    c.fill(c.circle(55, 78, 1.8), INK, line=0, shade=0, shine=0, gloss=False)
    c.fill(c.rrect(64, 54, 75, 65, 2), SKY, gloss=False)
    roof = c.soften(c.poly([(50, 8), (95, 50), (5, 50)]), 3.5)
    c.fill(roof, RED)


@flat("settings")
def settings(c):
    teeth = [c.rrect(43, 6, 57, 28, 3, rot=k * 45) for k in range(8)]
    teeth = [c.rotate(c.rrect(43, 6, 57, 28, 3), k * 45, 50, 50) for k in range(8)]
    gear = c.union(c.circle(50, 50, 32), *teeth)
    gear = c.cut(gear, c.circle(50, 50, 11))
    c.fill(gear, GRAPE)
    c.fill(c.cut(c.circle(50, 50, 17), c.circle(50, 50, 11)), LEMON, line=2.2, gloss=False)


@flat("view")
def view(c):
    c.fill(c.rrect(19, 18, 41, 40, 5), "#1E9AD6", gloss=False)
    c.fill(c.rrect(59, 18, 81, 40, 5), "#1E9AD6", gloss=False)
    c.fill(c.rrect(40, 40, 60, 60, 4), "#5A4A8A", gloss=False)
    c.fill(c.rrect(10, 34, 46, 88, 15), SKY)
    c.fill(c.rrect(54, 34, 90, 88, 15), SKY)
    for x in (28, 72):
        c.fill(c.circle(x, 74, 11), "#24306E", line=2.2, gloss=False)
        c.paint(c.ellipse(x - 3.5, 70, 3.5, 2.4, rot=-30), WHITE, 0.85)


@flat("dex")
def dex(c):
    c.fill(c.rrect(22, 14, 88, 92, 6), CREAM, gloss=False)
    for y in (30, 50, 70):
        c.paint(c.thick([(80, y), (86, y)], 1.4), "#D8C6A8")
    c.fill(c.rrect(12, 8, 80, 88, 7), TEAL)
    c.fill(c.rrect(12, 8, 25, 88, 5), "#1F9C90", shade=0.1, gloss=False)
    squishy(c, 52, 52, 0.62, "#FFE3EF")
    c.fill(c.star(70, 20, 7, 3.2), LEMON, line=2, gloss=False)


@flat("pets")
def pets(c):
    # a spotted egg, cracked open at the top, a squishy pet peeking out
    c.fill(c.ellipse(50, 60, 32, 36), CREAM)
    for x, y, r in ((34, 70, 6), (62, 82, 5), (68, 58, 4.5), (40, 88, 3.5)):
        c.fill(c.circle(x, y, r), LIME, line=1.6, shade=0, shine=0, gloss=False)
    c.paint(c.thick([(20, 46), (30, 40), (38, 48), (48, 38), (58, 47), (68, 39), (80, 46)], 2.4), INK)
    squishy(c, 50, 34, 0.5, "#FFE3EF")


@flat("rewards")
def rewards(c):
    c.fill(c.ellipse(36, 22, 13, 8.5, rot=-28), LEMON, gloss=False)
    c.fill(c.ellipse(64, 22, 13, 8.5, rot=28), LEMON, gloss=False)
    c.fill(c.rrect(16, 46, 84, 92, 4), PINK)
    c.fill(c.rrect(43, 46, 57, 92, 0), LEMON, line=2.2, shade=0.1, gloss=False)
    c.fill(c.rrect(9, 32, 91, 50, 5), "#FF73B8")
    c.fill(c.rrect(42, 32, 58, 50, 0), LEMON, line=2.2, shade=0.1, gloss=False)
    c.fill(c.circle(50, 28, 7), "#FFC21A", gloss=False)


# ---------------------------------------------------------------- reward tabs


@flat("daily")
def daily(c):
    c.fill(c.rrect(10, 18, 90, 92, 8), WHITE)
    c.fill(c.union(c.rrect(10, 18, 90, 42, 8), c.rrect(10, 30, 90, 42, 0)), RED, gloss=False)
    for x in (30, 70):
        c.fill(c.rrect(x - 5, 8, x + 5, 30, 5), "#B9B3D1", gloss=False)
    c.fill(c.star(50, 66, 18, 8.5, round_=1.0), LEMON)


@flat("gifts")
def gifts(c):
    c.fill(c.circle(24, 22, 11), ORANGE, gloss=False)
    c.fill(c.circle(76, 22, 11), ORANGE, gloss=False)
    c.fill(c.circle(50, 55, 38), SKY)
    c.fill(c.circle(50, 55, 29), WHITE, line=2.2, shade=0.08, shine=0, gloss=False)
    c.paint(c.thick([(50, 55), (50, 34)], 5), INK)
    c.paint(c.thick([(50, 55), (64, 62)], 5), INK)
    c.paint(c.circle(50, 55, 4.5), PINK)


@flat("quests")
def quests(c):
    c.fill(c.rrect(14, 14, 86, 94, 7), "#D9824B")
    c.fill(c.rrect(22, 24, 78, 86, 3), WHITE, shade=0.08, gloss=False)
    c.fill(c.rrect(36, 6, 64, 22, 5), "#B9B3D1", gloss=False)
    for i, y in enumerate((38, 54, 70)):
        if i < 2:
            c.fill(c.thick([(28, y), (32, y + 4), (40, y - 4)], 4), LIME, line=1.6, gloss=False)
        else:
            c.fill(c.rrect(27, y - 5, 39, y + 5, 2), WHITE, line=1.6, shade=0, shine=0, gloss=False)
        c.paint(c.thick([(46, y), (70, y)], 3.2), "#C8BEDC")


@flat("codes")
def codes(c):
    t = c.rrect(8, 26, 92, 74, 7)
    t = c.cut(t, c.circle(8, 50, 9))
    t = c.cut(t, c.circle(92, 50, 9))
    t = c.rotate(t, -12)
    c.fill(t, LEMON)
    for k in range(5):
        c.paint(c.rotate(c.rrect(63.5, 30 + k * 8.5, 66.5, 35 + k * 8.5, 1), -12), "#E0A800")
    c.fill(c.rotate(c.star(38, 50, 14, 6.5, round_=0.8), -12), PINK, line=2.4, gloss=False)


# ---------------------------------------------------------------- store


@flat("coin")
def coin_icon(c):
    coin(c, 50, 48, 40)


@flat("pass_coins")
def pass_coins(c):
    coin(c, 36, 38, 30)
    coin(c, 60, 56, 33)
    c.fill(c.rrect(52, 70, 96, 96, 13), LIME)
    c.fill(c.text("x2", 74, 83, 19), WHITE, line=2.2, shade=0.12, shine=0, gloss=False)


@flat("pass_fling")
def pass_fling(c):
    for y, x0 in ((20, 40), (31, 30), (42, 38)):
        c.fill(c.thick([(x0, y + 8), (x0 + 22, y)], 4.5), SKY, line=1.8, shade=0, shine=0.3, gloss=False)
    squishy(c, 76, 22, 0.5, "#FFD0E4")
    c.fill(c.thick([(34, 94), (34, 66)], 12), "#C9601C", gloss=False)
    c.fill(c.thick([(34, 68), (14, 40)], 10), PINK, gloss=False)
    c.fill(c.thick([(34, 68), (54, 40)], 10), PINK, gloss=False)
    c.fill(c.thick([(14, 40), (30, 50), (54, 40)], 3.5), WHITE, line=1.6, shade=0, gloss=False)
    for x in (14, 54):
        c.fill(c.circle(x, 39, 7), LEMON, gloss=False)


@flat("pass_squeeze")
def pass_squeeze(c):
    c.fill(c.rrect(42, 4, 58, 24, 3), "#8A80B0", gloss=False)
    c.fill(c.rrect(14, 20, 78, 36, 5), "#6C7BD8")
    s = c.poly([(10, 66), (16, 54), (36, 48), (56, 48), (74, 54), (82, 66), (46, 72)], smooth=True)
    c.fill(s, "#FFD0E4")
    face(c, 46, 59, 0.75)
    c.fill(c.rrect(4, 70, 88, 86, 5), "#6C7BD8")
    c.fill(c.soften(c.poly([(86, 18), (72, 50), (84, 50), (76, 80), (98, 40), (85, 40), (94, 18)]), 0.8), LEMON, gloss=False)


@flat("pass_rainbow")
def pass_rainbow(c):
    def band(ro, ri, col):
        m = c.cut(c.circle(50, 66, ro), c.circle(50, 66, ri))
        m = c.clip(m, c.rrect(0, 0, 100, 66, 0))
        c.fill(m, col, line=2.4, gloss=False)

    band(46, 37, RED)
    band(37, 28, LEMON)
    band(28, 19, LIME)
    band(19, 11, SKY)
    for cx in (14, 86):
        cloud = c.union(c.circle(cx - 9, 70, 9), c.circle(cx, 64, 11), c.circle(cx + 9, 70, 9), c.rrect(cx - 16, 68, cx + 16, 79, 5))
        c.fill(cloud, WHITE)


@flat("party")
def party(c):
    conf = [(12, 20, LIME, 20), (84, 16, SKY, -30), (90, 52, PINK, 40), (10, 58, LEMON, -15), (22, 86, GRAPE, 25), (82, 84, ORANGE, -40)]
    for x, y, col, r in conf:
        c.fill(c.rrect(x - 5, y - 2.5, x + 5, y + 2.5, 1.5, rot=r), col, line=1.8, shade=0, shine=0, gloss=False)
    hat = c.soften(c.poly([(50, 10), (76, 82), (24, 82)]), 2)
    c.fill(hat, GRAPE)
    stripes = c.union(*[c.rotate(c.rrect(10, y, 90, y + 7, 0), -18) for y in (34, 52, 70)])
    c.fill(c.clip(stripes, c.shrink(hat, 0.1)), LEMON, line=0, shade=0.12, shine=0, gloss=False)
    c.fill(c.rrect(18, 76, 82, 90, 7), PINK)
    c.fill(c.circle(50, 11, 8), LEMON)


@flat("coin_bag")
def coin_bag(c):
    coin(c, 18, 84, 11, star=False)
    body = c.poly([(50, 32), (78, 44), (90, 72), (74, 94), (26, 94), (10, 72), (22, 44)], smooth=True)
    c.fill(body, "#E8B06A")
    c.fill(c.poly([(38, 34), (28, 12), (50, 20), (72, 12), (62, 34)], smooth=True), "#E8B06A", gloss=False)
    c.fill(c.rrect(32, 28, 68, 38, 5), "#B5673A", gloss=False)
    coin(c, 50, 68, 15)


@flat("coin_jar")
def coin_jar(c):
    jar = c.rrect(16, 24, 84, 94, 16)
    c.fill(jar, "#CFEFFF", shade=0.08, shine=0.2, gloss=False)
    inside = c.shrink(jar, 3.5)
    pile = c.clip(c.union(c.rrect(0, 50, 100, 100, 0), *[c.ellipse(x, 50, 9, 6) for x in (26, 42, 58, 74)]), inside)
    c.fill(pile, GOLD, line=0, shade=0.22, shine=0, gloss=False)
    for x, y in ((30, 62), (54, 58), (70, 70), (40, 78), (62, 84), (26, 84)):
        c.fill(c.clip(c.ellipse(x, y, 8, 5), inside), "#FFD84D", line=1.4, shade=0, shine=0, gloss=False)
    c.paint(c.rrect(24, 32, 30, 80, 3), WHITE, 0.6)
    c.fill(c.rrect(12, 10, 88, 28, 6), PINK)


@flat("coin_tub")
def coin_tub(c):
    for x, y, r in ((10, 86, 9), (90, 84, 10), (80, 94, 8)):
        coin(c, x, y, r, star=False)
    pile = c.union(c.ellipse(50, 44, 40, 26), c.circle(36, 30, 14), c.circle(62, 28, 15), c.circle(50, 18, 12))
    c.fill(pile, GOLD, shade=0.2)
    for x, y in ((34, 30), (58, 24), (48, 14), (70, 40), (28, 46), (50, 40)):
        c.fill(c.ellipse(x, y, 7, 4.5), "#FFD84D", line=1.4, shade=0, shine=0, gloss=False)
    tub = c.soften(c.poly([(8, 50), (92, 50), (82, 94), (18, 94)]), 2.5)
    c.fill(tub, "#C97A3D")
    for y in (60, 82):
        c.fill(c.clip(c.rrect(0, y, 100, y + 6, 0), tub), "#8E5A92", line=1.6, shade=0, shine=0, gloss=False)
    c.fill(c.rrect(4, 44, 96, 56, 6), "#E39A5B", gloss=False)
    for x, y, s in ((84, 14, 8), (16, 20, 6)):
        c.fill(c.star(x, y, s, s * 0.38, n=4, rot=0), WHITE, line=1.8, shade=0, shine=0, gloss=False)


@flat("squishy")
def squishy_icon(c):
    squishy(c, 50, 54, 1.25)


@flat("set_music")
def set_music(c):
    # two beamed eighth notes
    c.fill(c.thick([(38, 26), (76, 16)], 10), PINK, gloss=False)
    c.fill(c.thick([(38, 26), (38, 70)], 7), PINK, gloss=False)
    c.fill(c.thick([(76, 16), (76, 60)], 7), PINK, gloss=False)
    c.fill(c.ellipse(29, 72, 12, 9.5, rot=-20), PINK)
    c.fill(c.ellipse(67, 62, 12, 9.5, rot=-20), PINK)


@flat("set_sfx")
def set_sfx(c):
    # a speaker with sound waves
    body = c.union(c.rrect(14, 38, 34, 62, 4), c.poly([(30, 40), (56, 18), (56, 82), (30, 60)]))
    c.fill(body, SKY)
    c.fill(c.arc(56, 50, 16, -45, 45, 6), LEMON, gloss=False, shade=0)
    c.fill(c.arc(56, 50, 30, -50, 50, 6), LEMON, gloss=False, shade=0)


@flat("set_offers")
def set_offers(c):
    # a little offer card with a star
    c.fill(c.rrect(22, 14, 78, 86, 8, rot=8), ORANGE)
    c.fill(c.rrect(30, 24, 70, 76, 5, rot=8), CREAM, gloss=False, shade=0.1)
    c.fill(c.star(50, 50, 16, 7, round_=1.2), LEMON, gloss=False)
