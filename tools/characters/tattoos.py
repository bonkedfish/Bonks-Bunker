# tattoos - ink painted into a person's skin picture (D-217): old-school motifs of our own (crowned goat, cards, dice,
# horseshoe, poker chip, stars, a G.O.A.T. banner), drawn flat and wrapped round forearm, upper arm, neck, hands and
# fingers by where on the plain body each texel sits. The arms also get a bigger place in the picture (bigger_arms): the
# trunk and legs are always under clothes, so their room gives the arms 2.1 x finer texels without a bigger picture.
# Used by build_people.py for skins with "ink" (people.json: {motif list per place}, amount, fade). A person wearing such a
# skin needs "arm_room": true. Depends on: numpy, Pillow, scipy, uv_raster, cast_textures (cloud, step).
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import map_coordinates

import cast_textures as ct
from uv_raster import uv_map

MM = 5            # canvas pixels per mm
INK, RED = np.array([7, 15, 30], np.float32), np.array([140, 26, 26], np.float32)   # skin's light turns them warmer in game
FONT = "/usr/share/texmf/fonts/opentype/public/tex-gyre/texgyrebonum-bold.otf"
FONT2 = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"

# --- the arms' place in the picture ---------------------------------------------------------------------------------
GROW = 2.1
# left of the picture = the person's right arm: [u0, u1, v0, v1] (v up) -> the lower left corner of the new place
ARMS = [([0.004, 0.205, 0.755, 0.905], [0.135, 0.475]), ([0.555, 0.756, 0.755, 0.905], [0.135, 0.155])]


def bigger_arms(uv):
    """Corner UVs (t, 3, 2) of a skin whose trunk is dressed: the arms' triangles moved to their bigger place."""
    uv = uv.copy()
    for (u0, u1, v0, v1), to in ARMS:
        k = ((uv[..., 0] > u0) & (uv[..., 0] < u1) & (uv[..., 1] > v0) & (uv[..., 1] < v1)).all(1)
        uv[k] = (uv[k] - [u0, v0]) * GROW + to
    return uv


def move_arms(im):
    """The skin picture with the arms copied to their bigger place."""
    n, src = im.width, im.copy()
    for (u0, u1, v0, v1), (a, b) in ARMS:
        box = [u0 * n, (1 - v1) * n, u1 * n, (1 - v0) * n]
        w, h = int(round((u1 - u0) * GROW * n)), int(round((v1 - v0) * GROW * n))
        im.paste(src.resize((w, h), Image.BICUBIC, box=box), (int(round(a * n)), int(round((1 - b) * n)) - h))
    return im


# --- drawing --------------------------------------------------------------------------------------------------------
class Pen:
    """A flat canvas in mm (x right, y down, middle at 0) with two layers: dark ink and red."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.ink, self.red = (Image.new("L", (int(w * MM), int(h * MM)), 0) for _ in range(2))
        self.di, self.dr = ImageDraw.Draw(self.ink), ImageDraw.Draw(self.red)
        self.at = (0.0, 0.0, 1.0, 0.0)
        self.bold = 1.0

    def put(self, x, y, size, turn=0.0):
        self.at = (x, y, size, np.radians(turn))
        return self

    def pt(self, p):
        x, y, s, a = self.at
        p = np.asarray(p, float) * s
        q = np.stack([p[:, 0] * np.cos(a) - p[:, 1] * np.sin(a) + x + self.w / 2, p[:, 0] * np.sin(a) + p[:, 1] * np.cos(a) + y + self.h / 2], 1) * MM
        return [tuple(c) for c in q]

    def line(self, p, mm=1.4, shade=255, closed=False):
        q = self.pt(list(p) + ([p[0]] if closed else []))
        mm *= self.bold
        r = mm * MM / 2
        self.di.line(q, fill=shade, width=max(int(round(mm * MM)), 1), joint="curve")
        for c in (q[0], q[-1]):
            self.di.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=shade)

    def fill(self, p, shade=255, red=0):
        q = self.pt(p)
        self.di.polygon(q, fill=shade)
        self.dr.polygon(q, fill=red)

    def shape(self, p, mm=1.4, shade=0, red=0):
        """Outline over whatever lies behind it, filled."""
        self.fill(p, shade, red)
        self.line(p, mm, closed=True)

    def ring(self, c, r, n=40, a0=0.0, a1=2 * np.pi):
        a = np.linspace(a0, a1, n)
        return np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a)], 1)

    def dots(self, p, mm, shade=255):
        r = mm * MM / 2
        for c in self.pt(p):
            self.di.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=shade)

    def whip(self, a, b, edge, n=26, seed=1, mm=0.55):
        """Whip shading: dots along the line a - b, thinning out towards `edge` (an offset)."""
        rng = np.random.default_rng(seed)
        t, k = rng.random(n * 5), rng.random(n * 5) ** 2.0
        a, b, edge = np.array(a, float), np.array(b, float), np.array(edge, float)
        self.dots(a + (b - a) * t[:, None] + edge * k[:, None], mm, 215)

    def text(self, s, c, size, turn=0.0, font=FONT, red=False):
        x, y, k, a = self.at
        f = ImageFont.truetype(font, int(size * k * MM))
        b = f.getbbox(s)
        im = Image.new("L", (b[2] - b[0] + 12, b[3] - b[1] + 12), 0)
        ImageDraw.Draw(im).text((6 - b[0], 6 - b[1]), s, fill=255, font=f)
        im = im.rotate(-np.degrees(a) - turn, expand=True, resample=Image.BICUBIC)
        q = self.pt([c])[0]
        (self.red if red else self.ink).paste(255, (int(q[0] - im.width / 2), int(q[1] - im.height / 2)), im)


def curve(p, n=8, closed=False):
    """A smooth line through points (Catmull-Rom)."""
    p = np.array(p, float)
    q = np.vstack([p[-1:], p, p[:2]]) if closed else np.vstack([2 * p[:1] - p[1:2], p, 2 * p[-1:] - p[-2:-1]])
    out = []
    for i in range(len(q) - 3):
        a, b, c, d = q[i:i + 4]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + ([] if closed else [p[-1]]))


def mirror(p):
    return np.array(p, float) * [-1, 1]


# every motif is drawn about 2 units wide
def goat(d):
    horn = [(-0.16, -0.38), (-0.30, -0.72), (-0.62, -0.92), (-0.94, -0.72), (-1.0, -0.36), (-0.82, -0.12), (-0.64, -0.20), (-0.72, -0.40), (-0.72, -0.58), (-0.56, -0.62), (-0.42, -0.44), (-0.36, -0.22)]
    ear = [(-0.36, -0.20), (-0.62, -0.10), (-0.92, 0.10), (-0.70, 0.17), (-0.38, 0.04)]
    face = [(0, -0.46), (0.26, -0.40), (0.38, -0.16), (0.32, 0.16), (0.22, 0.48), (0.17, 0.70), (0, 0.78)]
    face = curve(face + [tuple(mirror([q])[0]) for q in face[-2:0:-1]], closed=True)
    for m in (lambda p: np.array(p, float), mirror):
        h = curve(m(horn), closed=True)
        d.shape(h, 1.5)
        for a, b in (((-0.27, -0.66), (-0.45, -0.46)), ((-0.46, -0.86), (-0.55, -0.62)), ((-0.72, -0.88), (-0.66, -0.60)), ((-0.93, -0.70), (-0.73, -0.54)), ((-1.0, -0.42), (-0.72, -0.42)), ((-0.92, -0.20), (-0.70, -0.30))):
            d.line(m([a, b]), 1.1)
        d.shape(curve(m(ear), closed=True), 1.4)
        d.fill(curve(m([(-0.44, -0.08), (-0.66, 0.0), (-0.78, 0.09), (-0.6, 0.10), (-0.44, 0.0)]), closed=True), 60, 190)
    beard = [(-0.15, 0.68), (-0.17, 0.92), (-0.05, 1.12), (0.03, 1.34), (0.08, 1.10), (0.17, 0.90), (0.15, 0.68)]
    d.shape(curve(beard), 1.2, 90)
    d.shape(face, 1.6)
    for m in (lambda p: np.array(p, float), mirror):
        d.fill(curve(m([(-0.30, -0.10), (-0.18, -0.17), (-0.08, -0.06), (-0.18, -0.02)]), closed=True), 255)
        d.line(m([(-0.33, -0.20), (-0.10, -0.15)]), 1.3)
        d.line(curve(m([(-0.11, 0.02), (-0.14, 0.24), (-0.09, 0.44)])), 0.9)
        d.dots(m([(-0.08, 0.56)]), 2.0)
        d.whip(m([(-0.33, 0.0)])[0], m([(-0.2, 0.55)])[0], m([(0.14, 0)])[0], 20, 5)
    d.line(curve([(-0.11, 0.66), (0, 0.62), (0.11, 0.66)]), 1.1)
    crown = [(-0.34, -0.48), (-0.44, -0.98), (-0.20, -0.74), (0, -1.10), (0.20, -0.74), (0.44, -0.98), (0.34, -0.48)]
    d.shape(crown, 1.5, 0, 200)
    d.line([(-0.36, -0.58), (0.36, -0.58)], 1.1)
    d.dots([(-0.44, -1.03), (0, -1.16), (0.44, -1.03)], 2.6)


def banner(d, s="G.O.A.T."):
    for m in (lambda p: np.array(p, float), mirror):
        d.shape(m([(-0.72, -0.02), (-1.12, 0.06), (-0.98, 0.24), (-1.14, 0.44), (-0.72, 0.36)]), 1.3, 70, 150)
    top = curve([(-0.86, -0.10), (-0.4, -0.22), (0, -0.25), (0.4, -0.22), (0.86, -0.10)])
    d.shape(np.vstack([top, (top + [0, 0.46])[::-1]]), 1.5)
    n = len(s)
    for i, ch in enumerate(s):
        x = (i - (n - 1) / 2) * 0.196
        d.text(ch, (x, -0.01 + 0.17 * x * x + (0.12 if ch == "." else 0)), 0.36, turn=8 * x)


def spade(d, c=(0, 0), k=1.0, shade=255, red=0):
    p = curve([(0, -1), (0.35, -0.55), (0.78, -0.1), (0.72, 0.38), (0.32, 0.46), (0.06, 0.24)])
    q = np.vstack([p, [(0.22, 0.95), (-0.22, 0.95)], mirror(p)[::-1]])
    d.fill(q * k + c, shade, red)
    return q * k + np.array(c)


def heart(d, c=(0, 0), k=1.0, shade=40, red=255):
    p = curve([(0, -0.45), (0.28, -0.86), (0.76, -0.74), (0.86, -0.25), (0.45, 0.35), (0, 0.95)])
    q = np.vstack([p, mirror(p)[::-1]]) * k + np.array(c)
    d.fill(q, shade, red)
    return q


def diamond(d, c=(0, 0), k=1.0, shade=40, red=255):
    q = np.array([(0, -1), (0.66, 0), (0, 1), (-0.66, 0)]) * k + np.array(c)
    d.fill(q, shade, red)
    return q


def club(d, c=(0, 0), k=1.0, shade=255):
    d.fill(d.ring((c[0], c[1]), 0.2 * k), shade)
    for x, y in ((0, -0.48), (-0.46, 0.18), (0.46, 0.18)):
        d.fill(d.ring((x * k + c[0], y * k + c[1]), 0.42 * k), shade)
    d.fill(np.array([(0.05, 0), (0.24, 0.95), (-0.24, 0.95), (-0.05, 0)]) * k + c, shade)


def cards(d):
    """A fan of four aces."""
    x, y, s, a = d.at
    for i, suit in enumerate((heart, club, diamond, spade)):
        t = (i - 1.5) * 21
        r = np.radians(t)
        ox, oy = 1.25 * np.sin(r), 0.95 - 1.25 * np.cos(r)
        d.at = (x + s * (ox * np.cos(a) - oy * np.sin(a)), y + s * (ox * np.sin(a) + oy * np.cos(a)), s, a + r)
        w, h = 0.40, 0.60
        d.shape([(-w, -h), (w, -h), (w, h), (-w, h)], 1.4)
        d.text("A", (-w + 0.13, -h + 0.17), 0.25, red=suit in (heart, diamond), font=FONT2)
        if i == 3:
            suit(d, (0, 0.02), 0.27)
        else:
            suit(d, (-w + 0.14, -h + 0.44), 0.10)
            suit(d, (0.0, 0.0), 0.16)
    d.at = (x, y, s, a)


def die(d, c, k, turn, faces):
    x, y, s, a = d.at
    d.at = (x + s * (c[0] * np.cos(a) - c[1] * np.sin(a)), y + s * (c[0] * np.sin(a) + c[1] * np.cos(a)), s * k, a + np.radians(turn))
    top, left, right = np.array([(0, -1), (0.9, -0.5), (0, 0), (-0.9, -0.5)]), np.array([(-0.9, -0.5), (0, 0), (0, 1), (-0.9, 0.5)]), np.array([(0, 0), (0.9, -0.5), (0.9, 0.5), (0, 1)])
    spots = {1: [(0.5, 0.5)], 2: [(0.25, 0.25), (0.75, 0.75)], 3: [(0.22, 0.22), (0.5, 0.5), (0.78, 0.78)], 4: [(0.27, 0.27), (0.27, 0.73), (0.73, 0.27), (0.73, 0.73)],
             5: [(0.25, 0.25), (0.25, 0.75), (0.75, 0.25), (0.75, 0.75), (0.5, 0.5)], 6: [(0.27, 0.2), (0.27, 0.5), (0.27, 0.8), (0.73, 0.2), (0.73, 0.5), (0.73, 0.8)]}
    for f, q, red in ((faces[0], top, 0), (faces[1], left, 0), (faces[2], right, 210)):
        d.shape(q, 1.4, 0 if not red else 25, red)
        for u, v in spots[f]:
            p = q[0] + (q[1] - q[0]) * u + (q[3] - q[0]) * v
            d.fill(d.ring(p, 0.115, 14), 255)
    d.at = (x, y, s, a)


def dice(d):
    die(d, (-0.42, 0.22), 0.62, -14, (5, 3, 6))
    die(d, (0.52, -0.30), 0.55, 16, (6, 4, 2))
    for p, q in (((-0.95, -0.55), (-0.75, -0.40)), ((-0.62, -0.78), (-0.52, -0.58)), ((1.12, 0.28), (0.98, 0.14)), ((0.78, 0.55), (0.74, 0.34))):
        d.line([p, q], 1.1)


def horseshoe(d):
    a = np.linspace(np.radians(118), np.radians(422), 34)   # open end down... the luck stays in: drawn open to the top by turn
    out, inn = np.stack([0.95 * np.cos(a) * 0.86, 0.98 * np.sin(a)], 1), np.stack([0.58 * np.cos(a) * 0.84, 0.62 * np.sin(a)], 1)
    d.shape(np.vstack([out, inn[::-1]]), 1.6, 30, 60)
    m = (out + inn) / 2
    d.dots(m[[3, 8, 13, 20, 25, 30]], 2.0)


def chip(d):
    d.shape(d.ring((0, 0), 1.0), 1.7, 0, 210)
    for i in range(8):
        a = i * np.pi / 4 + 0.2
        r = d.ring((0, 0), 1.0, 8, a, a + 0.40)
        d.fill(np.vstack([r, (r * 0.72)[::-1]]), 0, 0)
        d.line([r[0], r[0] * 0.72], 0.9)
        d.line([r[-1], r[-1] * 0.72], 0.9)
    d.line(d.ring((0, 0), 1.0), 1.7, closed=True)
    d.shape(d.ring((0, 0), 0.70), 1.3)
    d.line(d.ring((0, 0), 0.60), 0.6, closed=True)
    spade(d, (0, -0.02), 0.40)


def star(d, shade=255, red=0, half=True):
    """A nautical star: every point half dark, half red."""
    a = -np.pi / 2 + np.arange(10) * np.pi / 5
    p = np.stack([np.cos(a), np.sin(a)], 1) * np.where(np.arange(10) % 2 == 0, 1.0, 0.42)[:, None]
    for i in range(0, 10, 2):
        d.fill([p[i], p[(i + 1) % 10], (0, 0)], shade, red)
        d.fill([p[i], p[i - 1], (0, 0)], 0 if half else shade, 230 if half else red)
    d.line(p, 1.0, closed=True)


def small_star(d):
    star(d, half=False)


def dots3(d):
    d.dots([(0, -0.6), (-0.55, 0.45), (0.55, 0.45)], 1.8)


def swirl(d):
    """Filler: a curl of smoke."""
    d.line(curve([(-1, 0.55), (-0.3, 0.75), (0.45, 0.45), (0.62, -0.15), (0.2, -0.5), (-0.2, -0.25), (0.0, 0.05), (0.22, -0.02)]), 1.2)
    d.line(curve([(-0.75, 0.25), (-0.1, 0.42), (0.28, 0.2)]), 0.9, 190)


def haze(d):
    """Dotwork behind a motif (put it first): dense at the middle, thinning out."""
    rng = np.random.default_rng(int(abs(d.at[0] * 7 + d.at[1])) + 1)
    r, a = 1.05 * rng.random(int(260 * (d.at[2] / 30) ** 2)) ** 0.75, rng.random(int(260 * (d.at[2] / 30) ** 2)) * 6.283
    d.dots(np.stack([r * np.cos(a), r * np.sin(a) * 1.2], 1), 1.15, 225)


def cuff(d):
    """A band round the wrist: rope between two lines."""
    for y in (-0.052, 0.052):
        d.line([(-1.1, y), (1.1, y)], 1.3)
    for x in np.arange(-1.1, 1.1, 0.05):
        d.line([(x, 0.036), (x + 0.032, -0.036)], 1.0)


MOTIFS = {k: v for k, v in globals().items() if k in ("goat", "banner", "spade", "heart", "diamond", "club", "cards", "dice", "horseshoe", "chip", "star", "small_star", "dots3", "swirl", "cuff", "haze")}


# --- onto the body --------------------------------------------------------------------------------------------------
def limb(p, a, b, side, hand):
    """(along 0..1, angle in degrees: 0 the back of the hand's side, 90 the thumb's side, off-axis distance) round a -> b."""
    ax = b - a
    ln = np.linalg.norm(ax)
    ax = ax / ln
    back = hand["back"] - (hand["back"] @ ax) * ax
    back /= np.linalg.norm(back)
    thumb = np.cross(ax, back)
    thumb *= np.sign(thumb @ hand["thumb"])
    q = p - a
    return (q @ ax) / ln, np.degrees(np.arctan2(q @ thumb, q @ back)), np.linalg.norm(q - (q @ ax)[:, None] * ax, axis=1), ln


def hand_axes(at, s):
    """Wrist, directions to the fingers, the thumb and out of the back of the hand of side s ("l" / "r")."""
    w, m = at("joint-%s-hand" % s), at("joint-%s-finger-3-1" % s)
    f = (m - w) / np.linalg.norm(m - w)
    t = at("joint-%s-finger-2-1" % s) - at("joint-%s-finger-5-1" % s)
    t -= (t @ f) * f
    t /= np.linalg.norm(t)
    back = np.cross(f, t) * (1 if s == "r" else -1)
    return {"wrist": w, "fingers": f, "thumb": t, "back": back, "knuckle": m}


def sample(pic, x, y):
    """Values 0..1 of a canvas picture at mm places (middle = 0)."""
    a = np.asarray(pic.filter(ImageFilter.GaussianBlur(0.16 * MM))).astype(np.float32) / 255
    return map_coordinates(a, [(y * MM + pic.height / 2), (x * MM + pic.width / 2)], order=1, mode="constant")


def draw(items, w, h, bold=1.0):
    d = Pen(w, h)
    d.bold = bold
    for m, x, y, size, *turn in items:
        MOTIFS[m](d.put(x, y, size / 2, turn[0] if turn else 0))
    return d


def ink(p, n, spec, at):
    """(dark, red) 0..1 for body places p with outward normals n."""
    out = np.zeros((2, len(p)), np.float32)
    def lay(k, d, x, y, soft=None):
        for i, pic in enumerate((d.ink, d.red)):
            v = sample(pic, x, y) * (soft if soft is not None else 1)
            out[i, k] = np.maximum(out[i, k], v)
    for s, word in (("l", "left"), ("r", "right")):
        h = hand_axes(at, s)
        el, sh = at("joint-%s-elbow" % s), at("joint-%s-shoulder" % s)
        mine = (p[:, 0] > 0) == (s == "l")
        flip = -1 if s == "l" else 1   # so that writing reads the right way round; x of arm motifs counts towards the thumb
        for name, a, b in (("forearm", el, h["wrist"]), ("upper_arm", sh, el)):
            items = spec.get(word + "_" + name)
            if not items:
                continue
            t, ang, off, ln = limb(p, a, b, s, h)
            k = mine & (t > -0.1) & (t < 1.12) & (off < 0.075)
            r = 38.0 if name == "forearm" else 48.0
            d = draw([[m, flip * x, *rest] for m, x, *rest in items], 2 * np.pi * r, ln * 1000 * 1.25, float(spec.get("bold", 1)))
            y = (t[k] - 0.5) * ln * 1000
            lay(k, d, flip * np.radians(ang[k]) * r, y)
        items = spec.get(word + "_hand")
        if items:
            c = h["wrist"] * 0.45 + h["knuckle"] * 0.55
            q = p - c
            k = mine & (n @ h["back"] > 0.25) & (np.abs(q @ h["fingers"]) < 0.05) & (np.linalg.norm(q, axis=1) < 0.07)
            lay(k, draw(items, 100, 100), flip * (q[k] @ h["thumb"]) * 1000, (q[k] @ h["fingers"]) * 1000)
        for i, m in enumerate(spec.get(word + "_fingers", [])):   # index .. little finger, on the first bone
            a, b = at("joint-%s-finger-%d-1" % (s, i + 2)), at("joint-%s-finger-%d-2" % (s, i + 2))
            f = (b - a) / np.linalg.norm(b - a)
            c = a * 0.42 + b * 0.58
            side = np.cross(f, h["back"])
            side *= np.sign(side @ h["thumb"]) / np.linalg.norm(side)
            q = p - c
            k = mine & (n @ h["back"] > 0.3) & (np.abs(q @ f) < 0.012) & (np.abs(q @ side) < 0.0085) & (np.linalg.norm(q, axis=1) < 0.02)
            lay(k, draw([[m, 0, 0, 9.5]], 24, 24), flip * (q[k] @ side) * 1000, (q[k] @ f) * 1000)
        items = spec.get(word + "_neck")
        if items:   # seen from the side: x forward, y down from the neck joint
            c = at("joint-neck")
            k = mine & (np.abs(p[:, 0]) > 0.02) & (np.abs(p[:, 1] - c[1]) < 0.09)
            fw = -1 if s == "l" else 1
            lay(k, draw(items, 200, 200), fw * (p[k, 2] - c[2]) * 1000, -(p[k, 1] - c[1]) * 1000)
    return out


def paint(path, dst, s, pos_tri, uv_tri, at):
    """Inks a finished skin picture (any size) and moves the arms to their bigger place."""
    im = move_arms(Image.open(path).convert("RGB"))
    a = np.asarray(im).astype(np.float32)
    n = im.width
    uv = bigger_arms(uv_tri)
    over = np.zeros(len(uv), bool)   # trunk and legs that lie where the arms are now: never seen
    for (u0, u1, v0, v1), (x, y) in ARMS:
        over |= ((uv[..., 0] > x) & (uv[..., 0] < x + (u1 - u0) * GROW) & (uv[..., 1] > y) & (uv[..., 1] < y + (v1 - v0) * GROW)).any(1) & (uv == uv_tri).all((1, 2))
    pos_tri, uv = pos_tri[~over], uv[~over]
    p, used = uv_map(uv, pos_tri, n)
    e = np.cross(pos_tri[:, 1] - pos_tri[:, 0], pos_tri[:, 2] - pos_tri[:, 0])
    nn, _ = uv_map(uv, np.repeat((e / (np.linalg.norm(e, axis=1, keepdims=True) + 1e-12))[:, None], 3, 1), n)
    q = p[used].astype(float)
    dark, red = ink(q, nn[used], s["ink"], at)
    age = float(s["ink"].get("fade", 0.3))
    amount = float(s["ink"].get("amount", 0.9)) * (1 - age * 0.5 * ct.cloud(q, 0.03, 31))   # healed ink is a little patchy
    c = a[used]
    lum = c.mean(1, keepdims=True) / max(float(c.mean()), 1)
    k = (np.clip(red, 0, 1) * amount * 0.66)[:, None]
    c = c * (1 - k) + RED * lum * k
    k = (np.clip(dark, 0, 1) * amount)[:, None]
    a[used] = c * (1 - k) + (INK * (1 + 0.5 * age) * lum + c * 0.05) * k
    Image.fromarray(np.clip(ct.spread(a, used), 0, 255).astype(np.uint8)).save(dst)
