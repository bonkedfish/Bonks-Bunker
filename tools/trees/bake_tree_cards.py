# bake_tree_cards - D-219: draws the leaf-card atlas every tree and bush shares (assets/nature/trees/):
#   tree_cards.png    2048^2, 4x4 tiles of 512: albedo + alpha. Each tile is a whole twig (15-90 leaves of the right
#                     species shape, or a needle spray, or bare dead twigs), its stem at the bottom centre, tip at the top.
#   tree_cards_n.png  the same tiles: R,G = the leaf's own tilt (x right, y up), B = how open to the sky (leaves behind
#                     others are darker).
#   cards.json        tile name -> [column, row]
# Every leaf is a real one (cut from a LeafSet sheet) put on a branching 3D twig and painted from back to front at twice the size.
# Colours: leaves average ~0.5 grey-green so that the species colour (vertex colour x 2) tints them, single leaves still
# differ (yellowed, brown edged, bright underside). Clear pixels carry the nearest leaf colour (no pale fringes).
# Usage: python3 bake_tree_cards.py <project dir> <folder with the ambientCG LeafSet014 016 013 021 022 023 1K-JPG>   Depends on: numpy, scipy, Pillow.
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

T = 512
SS = 2
S = T * SS
NAMES = ["elm_a", "elm_b", "cottonwood_a", "cottonwood_b",
         "maple_a", "maple_b", "oak", "ash",
         "locust", "willow", "olive", "catalpa",
         "spruce", "pine", "cedar", "dead"]
rng = np.random.default_rng(219)


def norm(v):
    return v / max(np.linalg.norm(v), 1e-9)


# --- leaf outlines: right half (x >= 0) from base (y 0) to tip (y 1); width in leaf lengths ---
def outline(kind):
    if kind == "oval":  # elm / hackberry: toothed, pointed, a little lopsided
        y = np.linspace(0, 1, 15)
        x = 0.27 * np.sin(np.pi * y ** 0.8) ** 0.8 + np.where(np.arange(15) % 2 == 1, 0.02, 0.0)
        return np.c_[x, y]
    if kind == "delta":  # cottonwood: wide triangle, long tip
        return np.array([[0, 0], [.2, .0], [.4, .1], [.47, .22], [.4, .4], [.27, .58], [.14, .76], [.05, .9], [0, 1]])
    if kind == "maple":
        return np.array([[0, 0], [.1, .06], [.28, -.02], [.26, .1], [.5, .16], [.42, .27], [.58, .44], [.4, .44], [.4, .52], [.2, .46],
                         [.24, .7], [.13, .7], [0, 1]])
    if kind == "oak":
        return np.array([[0, 0], [.06, .1], [.17, .2], [.1, .29], [.25, .38], [.13, .48], [.36, .6], [.27, .7], [.34, .8], [.2, .9], [.1, .98], [0, 1]])
    if kind == "heart":
        return np.array([[0, .04], [.12, -.04], [.3, .02], [.42, .2], [.4, .42], [.27, .66], [.1, .88], [0, 1]])
    if kind == "strap":  # willow, olive
        y = np.linspace(0, 1, 9)
        return np.c_[0.085 * np.sin(np.pi * y ** 0.85) ** 0.8, y]
    if kind == "leaflet":
        y = np.linspace(0, 1, 7)
        return np.c_[0.19 * np.sin(np.pi * y ** 0.9) ** 0.8, y]
    raise KeyError(kind)


# real leaves (ambientCG LeafSets, CC0) cut out of their sheets: base down, colour divided by its own mean
SHEETS = {"oval": ("LeafSet014", "up", 0), "delta": ("LeafSet023", "right", .05), "heart": ("LeafSet023", "right", .05), "oak": ("LeafSet016", "up", .04),
          "maple": ("LeafSet021", "up", .42), "strap": ("LeafSet013", "up", 0), "leaflet": ("LeafSet022", "up", .1)}
CUTS = {}


def cutouts(src):
    for kind, (name, way, stem) in SHEETS.items():
        d = "%s/%s/%s_1K-JPG_" % (src, name, name)
        c = np.asarray(Image.open(d + "Color.jpg").convert("RGB"), float) / 255; a = np.asarray(Image.open(d + "Opacity.jpg").convert("L"), float) / 255
        lab, n = ndimage.label(a > .5); out = []
        for i, o in enumerate(ndimage.find_objects(lab)):
            m = lab[o] == i + 1
            if m.sum() < 8000:
                continue
            q = c[o].copy(); mean = q[m].mean(0)
            q = q / mean; q = .35 + .65 * q                        # veins and spots stay, a leaf's own colour goes
            idx = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True); q = q[idx[0], idx[1]]
            if way == "right":
                q, m = np.rot90(q), np.rot90(m)
            k = int(len(m) * (1 - stem)); q, m = q[:k], m[:k]
            cols = np.flatnonzero(m.any(0)); q, m = q[:, cols[0]:cols[-1] + 1], m[:, cols[0]:cols[-1] + 1]
            if kind == "delta":                                    # cottonwood: the heart leaf cut to a triangle with a flat foot
                h = len(m); m = m & (np.arange(h) < h * .9)[:, None]
            out.append((np.clip(q * .5, 0, 1), m))
        CUTS[kind] = [(Image.fromarray((q * 255).astype(np.uint8)), Image.fromarray((m * 255).astype(np.uint8))) for q, m in out]


class Tile:
    def __init__(self):
        self.items = []  # (z, polygons)

    # stem piece: a, b in tile units (x -0.5..0.5, y 0..1, z towards the viewer)
    def stick(self, a, b, r0, r1, col):
        d = norm(b - a)
        side = norm(np.array([-d[1], d[0], 0.0]))
        q = [a - side * r0, a + side * r0, b + side * r1, b - side * r1]
        m0, m1 = a, b
        lit = [a, a + side * r0, b + side * r1, b]
        self.items.append(((a[2] + b[2]) / 2, [(q, col * 0.75, side * -0.5 + np.array([0, 0, .8])), (lit, col * 1.15, side * 0.5 + np.array([0, 0, .8]))]))

    # leaf: base p, along d (unit), face normal n (unit), length l
    def leaf(self, kind, p, d, n, l, col, fold=0.35, droop=0.15):
        n = norm(n - d * np.dot(n, d))
        r = np.cross(d, n)
        if CUTS.get(kind):
            if n[2] < 0:
                n = -n; col = col * np.array([1.05, 1.04, 1.1])
            r = r * rng.choice([-1, 1])
            i = int(rng.integers(len(CUTS[kind]))); q, _ = CUTS[kind][i]; w = l * q.size[0] / q.size[1]
            tip = p + d * l - np.array([0, droop * l * .5, 0])
            self.items.append(((p + d * l * .5)[2], [((p, tip, r * w, (kind, i)), col, n)]))
            return
        half = outline(kind)
        polys = []
        if n[2] < 0:
            col = col * np.array([1.06, 1.05, 1.12]) * 1.04  # paler underside
        for s in (1, -1):
            nn = norm(n + r * s * fold)
            pts = [p + d * (y * l) + r * (s * x * l) + n * (abs(x) * fold * l - droop * l * y * y) for x, y in half]
            f = nn if nn[2] >= 0 else -nn
            polys.append((pts, col * (0.93 if s > 0 else 1.05), f))
        rib = [p, p + d * l * 0.9 - n * droop * l * 0.8]
        self.items.append(((p + d * l * 0.5)[2], polys + [(rib, col * 1.22, None)]))

    def needle(self, p, d, l, w, col):
        side = norm(np.array([-d[1], d[0], 0.0]) + 1e-6)
        q = [p - side * w, p + side * w, p + d * l + side * w * 0.3, p + d * l - side * w * 0.3]
        self.items.append(((p + d * l * 0.5)[2], [(q, col, norm(np.array([d[0] * .3, d[1] * .3, 1.0])))]))

    def photo(self, rgb, al, nx, pts, col, n, ao, px):
        p, tip, w, (kind, i) = pts; img, mask = CUTS[kind][i]
        a, b = np.array(px(p)), np.array(px(tip)); h = np.array([w[0], -w[1]]) * S / 2
        if np.linalg.norm(h) < 1.5:
            h = np.array([1.5, 0.])
        q = np.array([a - h, a + h, b + h, b - h]); lo = np.floor(q.min(0)).astype(int); hi = np.ceil(q.max(0)).astype(int) + 1
        W, H = img.size
        # screen -> leaf picture: u along h, v from the tip down
        M = np.array([[h[0] * 2, a[0] - b[0]], [h[1] * 2, a[1] - b[1]]]); det = np.linalg.det(M)
        if abs(det) < 4:
            return
        I = np.linalg.inv(M); o = lo - (b - h)
        co = (I[0, 0] * W, I[0, 1] * W, (I[0] @ o) * W, I[1, 0] * H, I[1, 1] * H, (I[1] @ o) * H)
        size = (int(hi[0] - lo[0]), int(hi[1] - lo[1]))
        s = max(1, int(min(W / max(np.linalg.norm(h) * 2, 1), H / max(np.linalg.norm(b - a), 1)) / 1.5))
        if s > 1:
            img, mask = img.reduce(s), mask.reduce(s); co = tuple(c / s for c in co)
        t = np.asarray(img.transform(size, Image.AFFINE, co, Image.BILINEAR), float) / 255 * 2 * col
        m = mask.transform(size, Image.AFFINE, co, Image.BILINEAR).point(lambda v: 255 if v > 110 else 0)
        box = (int(lo[0]), int(lo[1]))
        rgb.paste(Image.fromarray((np.clip(t, 0, 1) * 255).astype(np.uint8)), box, m); al.paste(255, box + (box[0] + size[0], box[1] + size[1]), m)
        nx.paste((int(np.clip(n[0] * .5 + .5, 0, 1) * 255), int(np.clip(n[1] * .5 + .5, 0, 1) * 255), int(ao * 255)), box + (box[0] + size[0], box[1] + size[1]), m)

    def paint(self):
        rgb = Image.new("RGB", (S, S)); al = Image.new("L", (S, S)); nx = Image.new("RGB", (S, S), (128, 128, 255))
        dr, da, dn = ImageDraw.Draw(rgb), ImageDraw.Draw(al), ImageDraw.Draw(nx)
        if not self.items:
            return
        zs = np.array([z for z, _ in self.items]); lo, hi = zs.min(), max(zs.max(), zs.min() + 1e-4)
        px = lambda q: (float((q[0] + 0.5) * S), float((1.0 - q[1]) * S))
        for z, polys in sorted(self.items, key=lambda i: i[0]):
            k = (z - lo) / (hi - lo)
            ao = 0.45 + 0.55 * k
            for pts, col, n in polys:
                if len(pts) == 4 and isinstance(pts[3], tuple):
                    self.photo(rgb, al, nx, pts, col, n, ao, px)
                    continue
                c = tuple(int(np.clip(v, 0, 1) * 255) for v in col)
                if n is None:
                    dr.line([px(q) for q in pts], fill=c, width=2)
                    continue
                pp = [px(q) for q in pts]
                dr.polygon(pp, fill=c); da.polygon(pp, fill=255)
                dn.polygon(pp, fill=(int(np.clip(n[0] * .5 + .5, 0, 1) * 255), int(np.clip(n[1] * .5 + .5, 0, 1) * 255), int(ao * 255)))
        return rgb, al, nx


# A twig: main stem with side twigs; calls put(point, direction, order) along it.
def twig(t, put, wood, length=0.9, sides=7, step=0.045, spread=0.9, depth=0.35, hang=0.0, side_len=0.42, r=0.007):
    def grow(p, d, l, r0, order):
        n = max(3, int(l / step))
        for i in range(n):
            f = i / n
            q = p + d * (l / n)
            t.stick(p, q, r0 * (1 - f * .8), r0 * (1 - (f + 1 / n) * .8), wood)
            yield q, d, f
            d = norm(d + rng.normal(0, 0.09, 3) * np.array([1, 1, .6]) + np.array([0, -hang, 0]))
            p = q
    side = 1
    every = 1.0 / (sides + 1)
    nxt = every * 0.6
    for q, d, f in grow(np.array([0.0, 0.0, 0.0]), norm(np.array([rng.normal(0, .08), 1, 0])), length, r, 0):
        if f >= nxt:
            nxt += every
            side = -side
            sd = norm(np.array([side * spread, 1.0 - hang * 4, rng.uniform(-1, 1) * depth * 1.8]) + rng.normal(0, .12, 3))
            for q2, d2, f2 in grow(q, sd, side_len * (1.05 - f * 0.75) * rng.uniform(.8, 1.15), r * .6, 1):
                put(q2, d2, 1, f2)
        if f > 0.12:
            put(q, d, 0, f)


GREEN = np.array([0.50, 0.53, 0.36])   # sRGB, brought to an even mean afterwards


def leaf_col(yellow=0.05):
    c = GREEN * rng.uniform(0.8, 1.14)
    if rng.random() < yellow:
        c = np.array([0.62, 0.58, 0.3]) * rng.uniform(.8, 1.1)
    elif rng.random() < yellow * .5:
        c = np.array([0.46, 0.37, 0.24]) * rng.uniform(.8, 1.1)
    return c + rng.normal(0, .015, 3)


def cloud(n, put):  # loose leaves round the twig, thinner and thinner outwards: a clump without an outline
    for i in range(n):
        q = np.array([rng.normal(0, .17), .53 + rng.normal(0, .175), rng.normal(0, .16)])
        if abs(q[0]) < .46 and .06 < q[1] < .95:
            put(q, norm(np.array([q[0] * 1.5, q[1] - .3, rng.normal(0, .3)])))


def broad(kind, size, per=1.0, yellow=.05, loose=190, **kw):
    t = Tile()
    wood = np.array([.36, .3, .24])

    def put(q, d, order, f):
        for s in (1, -1):
            if rng.random() > per:
                continue
            out = norm(d * .55 + np.array([s * .9, rng.uniform(-.35, .3), rng.uniform(-.7, .9)]))
            n = norm(np.array([rng.normal(0, .45), rng.normal(.35, .4), 1.0 if rng.random() < .85 else -1.0]))
            l = size * rng.uniform(.7, 1.15) * (1 - .25 * f)
            st = q + out * l * .22
            t.stick(q, st, .0018, .0014, wood * 1.2)
            t.leaf(kind, st, out, n, l, leaf_col(yellow), droop=rng.uniform(.05, .3))
    twig(t, put, wood, **kw)
    cloud(loose, lambda q, d: put(q, d, 1, .4))
    return t


def compound(size, leaflet, pairs, per=.8, yellow=.1, **kw):  # ash, honey locust: rows of leaflets on a stalk
    t = Tile()
    wood = np.array([.36, .3, .24])

    def put(q, d, order, f):
        for s in (1, -1):
            if rng.random() > per:
                continue
            out = norm(d * .5 + np.array([s, rng.uniform(-.5, .3), rng.uniform(-.6, .8)]))
            n = norm(np.array([rng.normal(0, .35), rng.normal(.3, .3), 1.0]))
            r = norm(np.cross(out, n)); c = leaf_col(yellow); p = q.copy(); dd = out.copy()
            for i in range(pairs):
                p2 = p + dd * size / pairs
                t.stick(p, p2, .0013, .001, np.array([.5, .52, .32]))
                for k in (1, -1):
                    t.leaf("leaflet", p2, norm(dd * .55 + r * k), norm(n + rng.normal(0, .25, 3)), leaflet * rng.uniform(.8, 1.1), c * rng.uniform(.88, 1.12), droop=.1)
                dd = norm(dd + np.array([0, -.05, 0])); p = p2
            t.leaf("leaflet", p, dd, n, leaflet, c, droop=.1)
    twig(t, put, wood, **kw)
    cloud(36, lambda q, d: put(q, d, 1, .4))
    return t


def willow():
    t = Tile(); wood = np.array([.5, .47, .27])
    for k in range(10):  # strands: the tile's base is where they hang from
        x = rng.uniform(-.14, .14); p = np.array([x, 0.0, rng.uniform(-.2, .2)]); d = norm(np.array([rng.uniform(-.35, .35), 1, 0]))
        n = int(rng.uniform(42, 52))
        for i in range(n):
            q = p + d * (.96 / 50); t.stick(p, q, .003, .0025, wood)
            d = norm(d * np.array([.9, 1, .9]) + rng.normal(0, .03, 3))
            for s in (1, -1):
                if rng.random() < .85:
                    t.leaf("strap", q, norm(d * 1.1 + np.array([s * rng.uniform(.5, 1), 0, rng.uniform(-.4, .5)])), norm(np.array([rng.normal(0, .5), .2, 1])), rng.uniform(.06, .095), leaf_col(.1))
            p = q
    return t


def spruce(cols, needle, gap, side_n, spread, brush=1.0, sidelen=.34, dens=5):
    t = Tile(); wood = np.array([.34, .27, .22])

    def put(q, d, order, f):
        for i in range(dens):
            a = rng.uniform(0, 2 * math.pi); side = norm(np.cross(d, np.array([math.cos(a), .3, math.sin(a)])))
            nd = norm(d * .75 + side * brush)
            t.needle(q - d * rng.uniform(0, gap), nd, needle * rng.uniform(.75, 1.1), .0026, cols * rng.uniform(.65, 1.3) + rng.normal(0, .012, 3))
    twig(t, put, wood, sides=side_n, step=gap, spread=spread, depth=.2, side_len=sidelen, hang=.0, r=.006)
    return t


def pine():
    t = Tile(); wood = np.array([.42, .32, .24])

    def tuft(q, d, big):
        for i in range(int(110 * big)):
            nd = norm(d * rng.uniform(.2, 1.1) + rng.normal(0, .55, 3))
            t.needle(q - d * rng.uniform(0, .1), nd, .21 * big * rng.uniform(.7, 1.1), .0024, np.array([.44, .52, .33]) * rng.uniform(.6, 1.35))
    for (bx, l) in ((0, .72), (-.5, .55), (.55, .58), (-.25, .7), (.28, .66), (-.75, .34), (.8, .36)):
        p = np.array([0, 0.02, 0.0]); d = norm(np.array([bx, 1, rng.uniform(-.4, .4)]))
        for i in range(9):
            q = p + d * l / 9; t.stick(p, q, .008 * (1 - i / 12), .008 * (1 - (i + 1) / 12), wood); p = q
            d = norm(d + np.array([0, .06, 0]))
            if i > 4:
                tuft(p, d, .62)
        tuft(p, d, 1.0)
    return t


def cedar():
    t = Tile(); wood = np.array([.4, .28, .2])

    def fan(p, d, l, order):
        n = max(3, int(l / .03))
        for i in range(n):
            q = p + d * l / n
            c = np.array([.45, .5, .34]) * rng.uniform(.6, 1.3) + (np.array([.08, .04, -.02]) if rng.random() < .15 else 0)
            t.stick(p, q, .0065 if order else .008, .0055, c if order else wood)
            if order < 3:
                for s in (1, -1):
                    if rng.random() < .8:
                        fan(q, norm(d + np.array([s * .8, 0, rng.uniform(-.7, .7)])), l * (.42 if order else .4) * (1.1 - i / n), order + 1)
            p = q; d = norm(d + rng.normal(0, .06, 3))
    fan(np.array([0., 0, 0]), np.array([0., 1, 0]), .82, 0)
    return t


def dead():
    t = Tile()

    def go(p, d, l, r, order):
        n = 5
        for i in range(n):
            q = p + d * l / n
            t.stick(p, q, r * (1 - i / n * .6), r * (1 - (i + 1) / n * .6), np.array([.5, .46, .42]) * rng.uniform(.8, 1.15))
            if order < 3 and i > 0:
                go(q, norm(d + np.array([rng.choice([-1, 1]) * rng.uniform(.5, 1.0), rng.uniform(-.2, .3), rng.uniform(-.6, .6)])), l * rng.uniform(.4, .62), r * .55, order + 1)
            p = q; d = norm(d + rng.normal(0, .12, 3))
    go(np.array([0., 0, 0]), np.array([0., 1, 0]), .85, .011, 0)
    return t


def main(root):
    if len(sys.argv) > 2:
        cutouts(sys.argv[2])
    out = os.path.join(root, "assets/nature/trees"); os.makedirs(out, exist_ok=True)
    k = dict(side_len=.36, r=.004)
    tiles = {
        "elm_a": broad("oval", .062, sides=9, step=.03, **k), "elm_b": broad("oval", .057, sides=10, step=.03, spread=1.3, loose=230, **k),
        "cottonwood_a": broad("delta", .054, sides=9, step=.03, **k), "cottonwood_b": broad("delta", .05, sides=10, step=.03, spread=1.3, loose=230, **k),
        "maple_a": broad("maple", .08, sides=8, step=.04, loose=130, **k), "maple_b": broad("maple", .074, sides=9, step=.04, spread=1.3, loose=150, **k),
        "oak": broad("oak", .08, sides=8, step=.04, loose=140, **k), "ash": compound(.12, .04, 4, per=.55, sides=8, step=.06, **k),
        "locust": compound(.12, .02, 8, per=.55, sides=9, step=.055, yellow=.1, **k), "willow": willow(),
        "olive": broad("strap", .075, sides=10, step=.026, yellow=.02, loose=260, **k), "catalpa": broad("heart", .105, sides=7, step=.05, loose=80, **k),
        "spruce": spruce(np.array([.42, .5, .44]), .05, .011, 20, 1.0, sidelen=.5, dens=7), "pine": pine(), "cedar": cedar(), "dead": dead()}
    A = np.zeros((T * 4, T * 4, 4), np.uint8); N = np.zeros((T * 4, T * 4, 3), np.uint8); meta = {}
    for i, name in enumerate(NAMES):
        rgb, al, nx = tiles[name].paint()
        a = np.asarray(al, np.float32) / 255; c = np.asarray(rgb, np.float32) / 255; n = np.asarray(nx, np.float32) / 255
        c = c * (0.55 + 0.45 * n[..., 2:3])  # leaves behind others are darker in the colour as well (mid + impostor use it)
        lin = c ** 2.2
        mean = (lin * a[..., None]).sum((0, 1)) / a.sum()
        lum = float(mean @ np.array([.3, .59, .11])); lin *= .5 / lum
        keep = np.array([.5, .5, .5]) / (mean * .5 / lum); lin *= 1 + (keep - 1) * .75  # mostly neutral, the tint colours it
        # shrink premultiplied, then bleed
        f = lambda x: x.reshape(T, SS, T, SS, -1).mean((1, 3))
        sa = f(a[..., None]); pc = f(lin * a[..., None]) / np.maximum(sa, 1e-3); pn = f(n * a[..., None]) / np.maximum(sa, 1e-3)
        idx = ndimage.distance_transform_edt(sa[..., 0] < .5, return_distances=False, return_indices=True)
        solid = sa[..., 0:1] >= .5
        pc = np.where(solid, pc, pc[idx[0], idx[1]]); pn = np.where(solid, pn, pn[idx[0], idx[1]])
        sa[:3] = 0; sa[:, :3] = 0; sa[:, -3:] = 0
        x, y = (i % 4) * T, (i // 4) * T
        A[y:y + T, x:x + T, :3] = np.clip(pc, 0, 1) ** (1 / 2.2) * 255; A[y:y + T, x:x + T, 3] = np.clip(sa[..., 0] * 255, 0, 255)
        N[y:y + T, x:x + T] = np.clip(pn, 0, 1) * 255
        meta[name] = [i % 4, i // 4]
        print(name, "coverage %.2f" % float(sa.mean()))
    Image.fromarray(A).save(out + "/tree_cards.png"); Image.fromarray(N).save(out + "/tree_cards_n.png")
    json.dump({"tiles": meta, "grid": 4}, open(out + "/cards.json", "w"))
    g = Image.new("RGB", (2048, 2048), (150, 170, 200)); im = Image.fromarray(A); g.paste(im.convert("RGB"), mask=im.split()[3])
    g.resize((1400, 1400)).save("/tmp/cards.jpg", quality=85)


if __name__ == "__main__":
    main(sys.argv[1])
