"""Flat "sticker" icons drawn in 2D: thick ink outlines, cel shading, a candy shine.

The Blender icons (tools/icon_build.py) are soft 3D renders; for menu buttons, store tiles and
badges a hand-drawn flat icon reads better at 40-60 px and looks designed rather than rendered.
Register one next to the 3D icons in any art/icons/<group>.py:

    from icon_kit import flat

    @flat("shop")
    def shop(c):                                   # c is a Flat canvas, 0..100 units each way
        bag = c.rrect(22, 30, 78, 90, 8)
        c.fill(bag, "#FF4FA3")                     # ink outline + cel shadow + shine
        c.fill(c.thick([(36, 32), (36, 20), (64, 20), (64, 32)], 6), "#FFD23F")
        c.fill(c.star(50, 60, 13, 6), "#FFD23F", gloss=False)

Painter's order: each fill draws its own outline first, so a later part gets an ink line where
it overlaps an earlier one. Masks are greyscale images; combine them with c.union, c.cut, c.clip.
Pure Pillow (no Blender needed): `python3 tools/icon_flat.py art/icons/<group>.py [names]`
writes previews to out/icons/flat/ for quick looks.
"""
import math
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

FONTS = [
    "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
]


def rgb(c):
    if isinstance(c, tuple):
        return c[:3]
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


class Flat:
    def __init__(self, size=1024, ink="#2B1B4A", line=3.0):
        self.size = size
        self.k = size / 100.0
        self.ink = rgb(ink)
        self.line = line
        self.im = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    # ------------------------------------------------------------------ masks
    def _blank(self):
        return Image.new("L", (self.size, self.size), 0)

    def _p(self, pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def circle(self, cx, cy, r):
        return self.ellipse(cx, cy, r, r)

    def ellipse(self, cx, cy, rx, ry, rot=0):
        m = self._blank()
        ImageDraw.Draw(m).ellipse([(cx - rx) * self.k, (cy - ry) * self.k, (cx + rx) * self.k, (cy + ry) * self.k], fill=255)
        return self.rotate(m, rot, cx, cy) if rot else m

    def rrect(self, x0, y0, x1, y1, r=0, rot=0):
        m = self._blank()
        ImageDraw.Draw(m).rounded_rectangle([x0 * self.k, y0 * self.k, x1 * self.k, y1 * self.k], radius=r * self.k, fill=255)
        return self.rotate(m, rot, (x0 + x1) / 2, (y0 + y1) / 2) if rot else m

    def poly(self, pts, smooth=False, steps=12):
        if smooth:
            pts = _catmull(pts, steps)
        m = self._blank()
        ImageDraw.Draw(m).polygon(self._p(pts), fill=255)
        return m

    def star(self, cx, cy, ro, ri, n=5, rot=-90, round_=0.0):
        pts = []
        for i in range(2 * n):
            r = ro if i % 2 == 0 else ri
            a = math.radians(rot + i * 180 / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        m = self.poly(pts)
        return self.soften(m, round_) if round_ else m

    def thick(self, pts, w, closed=False):
        """A stroke of width w through the points, with round joins and caps."""
        m = self._blank()
        d = ImageDraw.Draw(m)
        P = self._p(pts + ([pts[0]] if closed else []))
        d.line(P, fill=255, width=max(1, round(w * self.k)), joint="curve")
        r = w * self.k / 2
        for x, y in (P if closed else (P[0], P[-1])):
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        return m

    def arc(self, cx, cy, r, a0, a1, w):
        """A thick arc (degrees, 0 = east, clockwise because y points down)."""
        n = max(6, int(abs(a1 - a0) / 6))
        pts = [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
        return self.thick(pts, w)

    def text(self, s, cx, cy, h):
        m = self._blank()
        d = ImageDraw.Draw(m)
        font = None
        for f in FONTS:
            if os.path.exists(f):
                font = ImageFont.truetype(f, round(h * self.k * 1.3))
                break
        font = font or ImageFont.load_default(round(h * self.k * 1.3))
        d.text((cx * self.k, cy * self.k), s, font=font, fill=255, anchor="mm")
        return m

    def rotate(self, m, deg, cx=50, cy=50):
        return m.rotate(-deg, resample=Image.BICUBIC, center=(cx * self.k, cy * self.k))

    def move(self, m, dx, dy):
        return ImageChops.offset(m, round(dx * self.k), round(dy * self.k))

    def union(self, *ms):
        out = ms[0]
        for m in ms[1:]:
            out = ImageChops.lighter(out, m)
        return out

    def cut(self, a, b):
        return ImageChops.subtract(a, b)

    def clip(self, a, b):
        return ImageChops.multiply(a, b)

    def grow(self, m, units):
        return _grow(m, units * self.k)

    def shrink(self, m, units):
        return ImageChops.invert(_grow(ImageChops.invert(m), units * self.k))

    def soften(self, m, units):
        return self.grow(self.shrink(m, units), units)

    # ------------------------------------------------------------------ paint
    def paint(self, m, color, alpha=1.0):
        layer = Image.new("RGBA", self.im.size, rgb(color) + (0,))
        layer.putalpha(m.point(lambda v: round(v * alpha)) if alpha < 1 else m)
        self.im.alpha_composite(layer)

    def fill(self, m, color, line=None, shade=0.24, shine=0.5, gloss=True, ink=None):
        """Outline, flat colour, a cel shadow along the bottom-right, a light rim top-left and
        (gloss) a small white highlight. line=0 draws no outline (decals on a part)."""
        line = self.line if line is None else line
        if line:
            self.paint(self.grow(m, line), ink or self.ink)
        self.paint(m, color)
        box = m.getbbox()
        if not box:
            return m
        w, h = (box[2] - box[0]) / self.k, (box[3] - box[1]) / self.k
        if shade:
            off = max(1.2, min(w, h) * 0.12)
            band = self.cut(m, self.move(m, -off * 0.55, -off))
            self.paint(band, mix(color, "#1a0b2e", shade))
        if shine:
            inner = self.shrink(m, max(0.9, min(w, h) * 0.06))
            off = max(0.9, min(w, h) * 0.07)
            rim = self.cut(inner, self.move(inner, off * 0.6, off))
            self.paint(rim, mix(color, "#ffffff", shine))
        if gloss and min(w, h) > 14:
            x0, y0 = box[0] / self.k, box[1] / self.k
            g = self.clip(self.ellipse(x0 + w * 0.27, y0 + h * 0.22, w * 0.09, h * 0.055, rot=-35), self.shrink(m, 1.5))
            self.paint(g, "#ffffff", 0.9)
        return m

    def image(self):
        return self.im


def _grow(m, px):
    """Round dilation by px: a gaussian blur thresholded where an edge's tail is ~3% (1.88 sigma)."""
    if px < 0.5:
        return m
    return m.filter(ImageFilter.GaussianBlur(px / 1.88)).point(lambda v: 255 if v > 8 else 0)


def _catmull(pts, steps):
    out = []
    n = len(pts)
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * (2 * p1[j] + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in (0, 1)))
    return out


def render(fn, size=1024, ink="#2B1B4A", line=3.0):
    c = Flat(size, ink, line)
    fn(c)
    return c.image()


def finish(im, out_size=256, shadow=True):
    """Drop shadow, trim, centre in a square, resize: the same framing the 3D icons get."""
    if shadow:
        a = im.getchannel("A")
        sh = Image.new("RGBA", im.size, (20, 12, 8, 0))
        sh.putalpha(a.filter(ImageFilter.GaussianBlur(im.width / 200)).point(lambda v: round(v * 0.35)))
        base = Image.new("RGBA", im.size, (0, 0, 0, 0))
        base.alpha_composite(sh, (0, round(im.width * 5 / 256)))
        base.alpha_composite(im)
        im = base
    box = im.getbbox()
    if box:
        im = im.crop(box)
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
    return sq.resize((out_size, out_size), Image.LANCZOS)


if __name__ == "__main__":
    # preview: python3 tools/icon_flat.py art/icons/<group>.py [names...]
    import importlib.util
    import sys
    import types

    reg = {}
    kit = types.ModuleType("icon_kit")
    kit.icon = lambda *a, **k: (lambda fn: fn)
    kit.flat = lambda name, **k: (lambda fn: reg.setdefault(name, fn))
    sys.modules["icon_kit"] = kit
    path = sys.argv[1]
    sys.path.insert(0, os.path.dirname(os.path.abspath(path)))
    spec = importlib.util.spec_from_file_location("g", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    names = sys.argv[2:] or sorted(reg)
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "out", "icons", "flat")
    os.makedirs(out, exist_ok=True)
    cell = 192
    sheet = Image.new("RGBA", (cell * min(8, len(names)), cell * ((len(names) + 7) // 8)), (64, 52, 92, 255))
    for i, n in enumerate(names):
        im = finish(render(reg[n]))
        im.save(os.path.join(out, n + ".png"))
        sheet.alpha_composite(im.resize((cell - 16, cell - 16), Image.LANCZOS), ((i % 8) * cell + 8, (i // 8) * cell + 8))
    sheet.save(os.path.join(out, "_sheet.png"))
    print(f"{len(names)} flat icons -> {os.path.relpath(out, root)}/_sheet.png")
