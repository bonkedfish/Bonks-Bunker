#!/usr/bin/env python3
# build_plant_atlas.py <source dir> - D-219 paints the one shared picture of all ground plants (grass tufts, corn, soy, reeds,
# flowers, fallen leaves) out of CC0 photo scans (ambientCG Foliage / LeafSet, Poly Haven sorrel; see CREDITS.md) and a few
# drawn parts nobody scanned (corn stalk, ear, tassel, cattails, petals). Late summer: olive greens, dry tips, straw.
# Writes assets/plants/ground_plants.png (RGBA, colours bled under the edges) and data/art/plant_atlas.json (where each picture
# lies: [x, y, w, h] in pixels, roots at the bottom). Only this script knows the sources. Needs numpy, opencv.
import json, os, sys
import cv2
import numpy as np

SRC = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
N = 2048
rng = np.random.default_rng(219)
REG = {}
atlas = np.zeros((N, N, 4), np.float32)


def scan(name, res="2K"):
    d = f"{SRC}/{name}/{name}_{res}-JPG_"
    c = cv2.imread(d + "Color.jpg").astype(np.float32)[:, :, ::-1] / 255
    a = cv2.imread(d + "Opacity.jpg", 0).astype(np.float32) / 255
    return np.dstack([c, a])


def parts(img, least=4000):
    """Every separate piece, turned upright (long side up)."""
    m = (img[:, :, 3] > 0.5).astype(np.uint8)
    n, lab, st, cen = cv2.connectedComponentsWithStats(m)
    out = []
    for i in range(1, n):
        x, y, w, h, area = st[i]
        if area < least:
            continue
        p = img[y:y + h, x:x + w].copy()
        p[:, :, 3] *= lab[y:y + h, x:x + w] == i
        out.append((x, y, p))
    out.sort(key=lambda t: (t[1] // 400, t[0]))
    return [p for _, _, p in out]


def straighten(p, w=48, h=700):
    """A blade as a straight strip: row by row its own middle and width."""
    a = p[:, :, 3] > 0.5
    ys = np.where(a.any(1))[0]
    out = np.zeros((h, w, 4), np.float32)
    lo = np.array([np.where(a[y])[0].min() if a[y].any() else -1 for y in range(p.shape[0])], np.float32)
    hi = np.array([np.where(a[y])[0].max() if a[y].any() else -1 for y in range(p.shape[0])], np.float32)
    k = np.ones(15) / 15
    good = ys
    lo_s = np.interp(np.arange(p.shape[0]), good, np.convolve(np.pad(lo[good], 7, "edge"), k, "valid"))
    hi_s = np.interp(np.arange(p.shape[0]), good, np.convolve(np.pad(hi[good], 7, "edge"), k, "valid"))
    widest = np.percentile(hi_s[good] - lo_s[good], 95) + 1
    yy = np.linspace(good[0], good[-1], h)
    mid = np.interp(yy, np.arange(p.shape[0]), (lo_s + hi_s) / 2)
    xx = mid[:, None] + (np.arange(w)[None] / (w - 1) - 0.5) * widest * 1.06
    out = cv2.remap(p, xx.astype(np.float32), np.repeat(yy[:, None], w, 1).astype(np.float32), cv2.INTER_LINEAR)
    return out, (good[-1] - good[0]) / widest


def lum(c):
    return c @ np.array([0.3, 0.59, 0.11], np.float32)


def shade(p, green, straw, dry):
    """Late summer: the photo's light and dark, coloured from green to straw by dry (0..1, can be per row, tip = row 0)."""
    l = lum(p[:, :, :3])
    m = l[p[:, :, 3] > 0.5]
    l = (l / max(np.median(m) if len(m) else 0.4, 0.05))[:, :, None]
    l = np.clip(l, 0.35, 1.7) ** 0.75
    d = np.broadcast_to(np.asarray(dry, np.float32).reshape(-1, 1), l.shape[:2])[:, :, None]
    noise = cv2.resize(rng.random((max(p.shape[0] // 60, 2), 2)).astype(np.float32), (p.shape[1], p.shape[0]))[:, :, None]
    d = np.clip(d + (noise - 0.5) * 0.5 * (d > 0.02) * (d < 0.98), 0, 1)
    col = np.array(green, np.float32) * (1 - d) + np.array(straw, np.float32) * d
    own = p[:, :, :3] / np.maximum(lum(p[:, :, :3])[:, :, None], 0.02) * lum(col)[:, :, None]
    k = 0.14 * (1 - d) + 0.03
    col = col * (1 - k) + np.clip(own, 0, 1) * k
    return np.dstack([np.clip(col * l, 0, 1), p[:, :, 3]])


class Card:
    def __init__(s, w, h, ss=2):
        s.w, s.h, s.ss = w, h, ss
        s.px = np.zeros((h * ss, w * ss, 4), np.float32)  # premultiplied

    def over(s, x0, y0, rgb, a):
        h, w = a.shape
        X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + w, s.px.shape[1]), min(y0 + h, s.px.shape[0])
        if X1 <= X0 or Y1 <= Y0:
            return
        sl = np.s_[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
        d = s.px[Y0:Y1, X0:X1]
        al = a[sl][:, :, None]
        d[:, :, :3] = d[:, :, :3] * (1 - al) + rgb[sl] * al
        d[:, :, 3:] = d[:, :, 3:] * (1 - al) + al

    def ribbon(s, tex, pts, width, bright=1.0, foot=1.0):
        """tex (tip in row 0) along pts (root first, card pixels, y down), width in pixels; foot = brightness at the root."""
        pts = np.asarray(pts, np.float32) * s.ss
        width *= s.ss
        n = len(pts) - 1
        th, tw = tex.shape[:2]
        tan = np.gradient(pts, axis=0)
        tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-4)
        nor = np.stack([-tan[:, 1], tan[:, 0]], 1)
        w = np.broadcast_to(np.asarray(width, np.float32), (n + 1,))
        for i in range(n):
            a, b = pts[i], pts[i + 1]
            t0, t1 = i / n, (i + 1) / n
            v0, v1 = (1 - t0) * th, (1 - t1) * th
            quad = np.float32([a - nor[i] * w[i] / 2, a + nor[i] * w[i] / 2, b + nor[i + 1] * w[i + 1] / 2, b - nor[i + 1] * w[i + 1] / 2])
            x0, y0 = np.floor(quad.min(0)).astype(int) - 1
            x1, y1 = np.ceil(quad.max(0)).astype(int) + 2
            if x1 - x0 < 2 or y1 - y0 < 2 or x1 - x0 > 4000 or y1 - y0 > 4000:
                continue
            src0 = np.float32([[0, v0], [tw, v0], [tw, v1], [0, v1]])
            r0, r1 = int(max(v1 - 2, 0)), int(min(v0 + 2, th))
            if r1 - r0 < 2:
                continue
            M = cv2.getPerspectiveTransform(src0 - np.float32([0, r0]), quad - np.float32([x0, y0]))
            piece = cv2.warpPerspective(tex[r0:r1], M, (x1 - x0, y1 - y0), flags=cv2.INTER_AREA)
            mask = np.zeros((y1 - y0, x1 - x0), np.uint8)
            grow = (quad - quad.mean(0)) * 1.0 + quad.mean(0) - np.float32([x0, y0])
            cv2.fillConvexPoly(mask, np.round(grow).astype(np.int32), 1)
            k = bright * (foot + (1 - foot) * min(t0 * 2.2, 1.0))
            s.over(x0, y0, np.clip(piece[:, :, :3] * k, 0, 1), np.clip(piece[:, :, 3] * mask, 0, 1))

    def leaf(s, tex, root, angle, length, width=None, bright=1.0, bend=0.0):
        """A flat piece laid from root at angle (radians, 0 = up), curving by bend."""
        t = np.linspace(0, 1, 9)
        a = angle + bend * t
        d = np.stack([np.sin(a), -np.cos(a)], 1) * length / 8
        pts = np.array(root, np.float32) + np.vstack([[0, 0], np.cumsum(d[:-1], 0)])
        s.ribbon(tex, pts, width or length * tex.shape[1] / tex.shape[0], bright)

    def line(s, pts, w0, w1, col, bright=1.0):
        """A round stem: lighter in the middle."""
        W = 9
        x = np.linspace(-1, 1, W)
        sh = (0.62 + 0.45 * np.sqrt(1 - x ** 2 * 0.9))[None, :, None]
        n = rng.random((60, 1, 1)).astype(np.float32) * 0.25 + 0.87
        tex = np.dstack([np.clip(np.array(col, np.float32) * sh * n, 0, 1), np.ones((60, W), np.float32)]).astype(np.float32)
        s.ribbon(tex, pts, np.linspace(w0, w1, len(pts)) , bright)

    def dot(s, c, r, col, squash=1.0):
        c = np.asarray(c) * s.ss
        r = max(r * s.ss, 0.8)
        R = int(r + 2)
        y, x = np.mgrid[-R:R + 1, -R:R + 1].astype(np.float32)
        d = np.sqrt(x * x + (y / squash) ** 2)
        a = np.clip(r - d + 0.5, 0, 1)
        l = 1.08 - 0.4 * np.clip((x + y) / (2 * r) + 0.3, 0, 1)
        s.over(int(c[0]) - R, int(c[1]) - R, np.clip(np.array(col, np.float32) * l[:, :, None], 0, 1).astype(np.float32), a)

    def put(s, name, x, y):
        im = cv2.resize(s.px, (s.w, s.h), interpolation=cv2.INTER_AREA)
        a = im[:, :, 3:]
        atlas[y:y + s.h, x:x + s.w, :3] = im[:, :, :3] / np.maximum(a, 1e-3)
        atlas[y:y + s.h, x:x + s.w, 3:] = a
        REG[name] = [x, y, s.w, s.h]


def arc(root, angle, length, droop, n=14):
    """A grass blade's line: starts at angle from upright, bows over by droop (radians) towards the tip."""
    t = np.linspace(0, 1, n + 1)
    a = angle + np.sign(angle if angle else 1) * droop * t ** 1.7
    d = np.stack([np.sin(a), -np.cos(a)], 1) * length / n
    return np.array(root, np.float32) + np.vstack([[0, 0], np.cumsum(d[:-1], 0)])


GREEN = [(0.40, 0.44, 0.19), (0.34, 0.41, 0.17), (0.46, 0.47, 0.22), (0.37, 0.40, 0.20)]
STRAW = [(0.72, 0.62, 0.40), (0.64, 0.54, 0.34), (0.78, 0.69, 0.47), (0.60, 0.48, 0.29)]
pick = lambda l: l[rng.integers(len(l))]

blades = [straighten(p) for p in parts(scan("Foliage001"), 9000)]
heads2 = parts(scan("Foliage002"), 9000)
heads3 = parts(scan("Foliage003"), 9000)
heads4 = parts(scan("Foliage004"), 3000)
f5 = [np.rot90(p) for p in parts(scan("Foliage005"), 9000)]  # tips were to the right: now up
lance = [straighten(p, 90, 500)[0] for p in parts(scan("LeafSet013", "1K"), 3000)]
print("pieces", len(blades), len(heads2), len(heads3), len(heads4), len(f5), len(lance))


def tuft(w, h, count, tall, dry, wide, droop=(0.2, 1.3), root_w=0.16, lean=0.5, heads=None, n_heads=0, head_dry=0.9, head_h=(0.75, 0.98), blow=0.0, fan=0.28, x0=0.0):
    """A bunch of blades: the ones behind darker and drawn first. tall = share of the card's height, dry = (least, most)."""
    c = Card(w, h)
    jobs = []
    for i in range(count):
        z = i / count
        side = rng.normal(0, 1)
        x = w * (0.5 + x0) + np.clip(side, -2, 2) * w * root_w
        a = np.clip(side * fan + rng.normal(0, 0.25), -1, 1) * lean + blow
        L = h * rng.uniform(tall[0], tall[1])
        d = rng.uniform(*dry)
        jobs.append((z, "b", x, a, L, d))
    for i in range(n_heads):
        side = rng.normal(0, 0.8)
        jobs.append((rng.uniform(0.3, 1.0), "h", w / 2 + side * w * root_w, np.clip(side * 0.12 + rng.normal(0, 0.09), -0.3, 0.3), h * rng.uniform(*head_h), head_dry))
    jobs.sort(key=lambda j: j[0])
    for z, kind, x, a, L, d in jobs:
        b = 0.62 + 0.42 * z
        if kind == "b":
            tex, _ = blades[rng.integers(len(blades))]
            t = np.linspace(1, 0, tex.shape[0])  # tips dry first
            tip = rng.uniform(0.35, 0.95)
            dd = np.clip(d + np.clip((t - tip) / 0.25, 0, 1) * (1 - d), 0, 1)
            p = shade(tex, pick(GREEN), pick(STRAW), dd)
            dr = rng.uniform(*droop) * (0.5 + 0.9 * L / h)
            c.ribbon(p, arc((x, h + 2), a, min(L * (1 + 0.18 * dr), h * 1.25), dr), rng.uniform(*wide) * w / 512, b, 0.45)
        else:
            src = heads[rng.integers(len(heads))]
            t = np.linspace(1, 0, src.shape[0])
            p = shade(src, pick(GREEN), pick(STRAW), np.clip(d - 0.25 + t * 0.6, 0, 1))
            c.ribbon(p, arc((x, h + 2), a, L, rng.uniform(0.1, 0.45)), L * src.shape[1] / src.shape[0] * 1.15, b, 0.5)
    return c


# --- grass: 512 px = about 0.75 m ------------------------------------------------------------------------------------------
# five different habits, so that no two patches look alike: a stand, blown to one side, open with seed heads, a broad low
# mound, straw that has fallen over
tuft(512, 512, 150, (0.3, 0.9), (0.0, 0.12), (6, 11), droop=(0.1, 0.8), lean=0.35, root_w=0.21, fan=0.1).put("lush", 0, 0)
tuft(512, 512, 120, (0.3, 0.85), (0.0, 0.4), (6, 11), droop=(0.5, 1.5), root_w=0.15, lean=0.4, blow=0.26, fan=0.12, x0=-0.16).put("mixed", 512, 0)
tuft(512, 512, 85, (0.22, 0.55), (0.0, 0.35), (6, 10), root_w=0.2, lean=0.4, heads=heads2, n_heads=9, head_h=(0.6, 0.97)).put("seed", 1024, 0)
tuft(512, 512, 130, (0.22, 0.52), (0.0, 0.35), (6, 10), droop=(0.4, 1.8), lean=0.9, root_w=0.19, heads=heads3 + heads4, n_heads=12, head_dry=0.55, head_h=(0.45, 0.8)).put("wild", 1536, 0)
tuft(512, 512, 120, (0.3, 0.8), (0.75, 1.0), (6, 10), droop=(1.0, 2.6), lean=1.0, root_w=0.12, blow=-0.15).put("dead", 0, 512)

# --- short: lawn gone rough, with clover ------------------------------------------------------------------------------------
sorrel = cv2.imread(f"{SRC}/shrub_sorrel_01/textures/shrub_sorrel_01_diff_1k.jpg").astype(np.float32)[:, :, ::-1] / 255
S = sorrel.shape[0]
tri = []
for cx, cy, r in [(0.196, 0.18, 0.165), (0.645, 0.19, 0.17), (0.196, 0.605, 0.17)]:
    x, y, r = int(cx * S), int(cy * S), int(r * S)
    x0, y0 = max(x - r, 0), max(y - r, 0)
    p = sorrel[y0:y + r, x0:x + r]
    yy, xx = np.mgrid[y0:y + r, x0:x + r][:, :p.shape[0], :p.shape[1]].astype(np.float32)
    an = np.arctan2(yy - y, xx - x)
    lob = r * (0.62 + 0.36 * np.abs(np.cos(1.5 * an + 0.6)) ** 0.6)
    tri.append(np.dstack([p, (np.hypot(xx - x, yy - y) < lob).astype(np.float32)]))
for k in range(2):
    c = Card(512, 256)
    for i in range(210):
        z = i / 210
        tex, _ = blades[rng.integers(len(blades))]
        x = rng.uniform(40, 472)
        L = 256 * rng.uniform(0.4, 1.0) * (1 - 0.35 * abs(x - 256) / 256)
        d = rng.choice([rng.uniform(0, 0.3), rng.uniform(0.7, 1.0)], p=[0.78, 0.22])
        c.ribbon(shade(tex, pick(GREEN), pick(STRAW), d), arc((x, 258 - rng.uniform(0, 46) * (1 - z)), rng.normal(0, 0.24), L * (0.8 + 0.2 * z), rng.uniform(0.1, 1.0)), rng.uniform(5, 9), 0.62 + 0.42 * z, 0.45)
        if k == 1 and i % 12 == 3:
            y = 256 - rng.uniform(30, 120)
            c.line([(x, 258), (x + rng.uniform(-10, 10), y)], 2.5, 2, (0.38, 0.42, 0.18))
            c.leaf(shade(tri[rng.integers(3)], (0.34, 0.42, 0.17), STRAW[0], 0.0), (x - 0, y + 17), rng.uniform(-0.4, 0.4), 36, 40, 0.8 + 0.25 * z)
    c.put(["short", "clover"][k], 512, 512 + 256 * k)

# --- flowers and weeds: 256 x 512 -------------------------------------------------------------------------------------------
serr = [straighten(p, 200, 400)[0] for p in parts(scan("LeafSet014", "1K"), 3000)]
heart = [np.rot90(p) for p in parts(scan("LeafSet023", "1K"), 3000)]
OL = (0.33, 0.39, 0.17)


def stalk(c, x, lean, top, w, col, n=10):
    p = arc((x, c.h + 2), lean, top, rng.uniform(0.05, 0.3), n)
    c.line(p, w, w * 0.45, col)
    return p


def daisy(c, at, r, petals, col, mid, squash):
    for ring in range(2):
        for i in range(petals):
            a = (i + ring * 0.5) / petals * 6.283 + rng.normal(0, 0.07)
            tip = np.array(at) + np.array([np.cos(a), np.sin(a) * squash]) * r * rng.uniform(0.85, 1.05)
            t = np.linspace(-1, 1, 12)[None, :]
            v = np.linspace(0, 1, 30)[:, None]
            al = (np.abs(t) < np.sin(np.clip(v * 2.6 + 0.35, 0, 3.0)) * 0.95).astype(np.float32)
            tex = np.dstack([np.clip(np.array(col, np.float32) * (0.72 + 0.35 * (1 - v)[:, :, None]) * (1 - 0.13 * (np.abs(t) < 0.18))[:, :, None], 0, 1) * np.ones((30, 12, 1)), al]).astype(np.float32)
            c.ribbon(tex, [at, (np.array(at) + tip) / 2, tip], r * 5.2 / petals, 0.8 + 0.25 * ring)
    c.dot(at, r * 0.36, mid, max(squash, 0.6))


c = Card(256, 512)  # goldenrod
for i in range(5):
    p = stalk(c, 128 + rng.normal(0, 22), rng.normal(0, 0.16), rng.uniform(330, 440), 5, (0.42, 0.42, 0.2))
    for q in p[1:-1]:
        for s in (-1, 1):
            c.leaf(shade(lance[rng.integers(len(lance))], OL, STRAW[1], rng.choice([0.0, 0.1, 0.8], p=[0.6, 0.25, 0.15])), q + rng.normal(0, 8, 2), s * rng.uniform(0.7, 1.3), rng.uniform(40, 66), 9, rng.uniform(0.7, 1.0), s * 0.5)
    for b in range(11):
        a = rng.uniform(-1.3, 1.3)
        q = arc(p[-1] + np.array([0, b * 7.0 - 14]), a, 26 + 34 * (b / 11), 1.0, 9)
        for u in q:
            for m in range(5):
                c.dot(u + rng.normal(0, 3.2, 2), rng.uniform(1.0, 2.3), pick([(0.84, 0.66, 0.13), (0.74, 0.55, 0.12), (0.9, 0.75, 0.25)]))
c.put("goldenrod", 1024, 512)

c = Card(256, 512)  # wild sunflowers
for i in range(4):
    p = stalk(c, 128 + rng.normal(0, 16), (i - 1.5) * 0.17 + rng.normal(0, 0.04), rng.uniform(330, 440), 7, (0.4, 0.42, 0.22))
    for q in p[1:-1]:
        s = rng.choice([-1, 1])
        lf = heart[rng.integers(len(heart))]
        c.leaf(shade(lf, OL, STRAW[3], rng.choice([0.0, 0.7], p=[0.8, 0.2])), q, s * rng.uniform(1.0, 1.7), rng.uniform(44, 78), None, rng.uniform(0.65, 1.0), s * 0.5)
    daisy(c, p[-1], rng.uniform(26, 34), 13, (0.93, 0.68, 0.1), (0.2, 0.12, 0.07), rng.uniform(0.55, 0.95))
    if i % 2 == 0:
        q = arc(p[5], -0.7 if i else 0.7, 90, 0.3)
        c.line(q, 4, 3, (0.4, 0.42, 0.22))
        daisy(c, q[-1], 21, 12, (0.9, 0.64, 0.1), (0.24, 0.14, 0.07), 0.6)
c.put("sunflower", 1280, 512)

c = Card(256, 512)  # purple asters / ironweed
for i in range(8):
    p = stalk(c, 128 + rng.normal(0, 26), rng.normal(0, 0.24), rng.uniform(230, 400), 4, (0.38, 0.36, 0.2))
    for q in p[1:-1]:
        for s in (-1, 1):
            c.leaf(shade(lance[rng.integers(len(lance))], OL, STRAW[1], 0.1), q, s * rng.uniform(0.6, 1.2), rng.uniform(26, 46), 7, rng.uniform(0.7, 1.0), s * 0.3)
    for b in range(5):
        q = arc(p[-3 + b % 3], rng.uniform(-1, 1), rng.uniform(20, 52), 0.2, 4)
        c.line(q, 2, 2, (0.38, 0.36, 0.2))
        daisy(c, q[-1], rng.uniform(10, 14), 14, pick([(0.55, 0.38, 0.68), (0.63, 0.5, 0.76), (0.48, 0.3, 0.6)]), (0.8, 0.62, 0.2), rng.uniform(0.6, 1.0))
c.put("aster", 1536, 512)

c = Card(256, 512)  # broad-leaved weed (nettle-like, going to seed)
for i in range(5):
    p = stalk(c, 128 + rng.normal(0, 20), rng.normal(0, 0.18), rng.uniform(320, 480), 6, (0.4, 0.36, 0.2), 12)
    for j, q in enumerate(p[2:-1]):
        for s in (-1, 1):
            c.leaf(shade(serr[rng.integers(len(serr))], (0.3, 0.37, 0.15), STRAW[3], rng.choice([0.0, 0.15, 0.85], p=[0.6, 0.2, 0.2])), q, s * rng.uniform(1.0, 1.6), (78 - j * 4.5) * rng.uniform(0.8, 1.1), None, rng.uniform(0.6, 1.05), s * 0.6)
    for b in range(26):
        c.dot(p[-1] + np.array([rng.normal(0, 5), rng.uniform(-6, 60)]), rng.uniform(1.5, 3), pick([(0.5, 0.42, 0.22), (0.42, 0.3, 0.17)]))
c.put("weed", 1792, 512)

# --- reeds and cattails: 512 x 1024 = 1.2 x 2.4 m ----------------------------------------------------------------------------
c = Card(512, 1024)
for i in range(64):
    z = i / 64
    side = np.clip(rng.normal(0, 1), -2, 2)
    x = 256 + side * 70
    if i % 9 == 3:
        p = arc((x, 1026), side * 0.05, rng.uniform(720, 930), 0.12, 20)
        c.line(p, 7, 5, (0.46, 0.45, 0.25), 0.7 + 0.35 * z)
        up = p[-1] - p[-4]
        h0, h1 = p[-5], p[-2]
        c.line([h0, (h0 + h1) / 2, h1], 24, 23, pick([(0.36, 0.22, 0.12), (0.42, 0.27, 0.15), (0.3, 0.18, 0.1)]), 0.75 + 0.3 * z)
        c.dot(h0, 11.5, (0.33, 0.2, 0.11)); c.dot(h1, 11.5, (0.4, 0.25, 0.14))
        for m in range(9):  # fluff coming off
            c.dot(h0 + (h1 - h0) * rng.random() + rng.normal(0, 8, 2) * [1, 0.4], rng.uniform(0.8, 1.6), (0.56, 0.44, 0.3))
    else:
        tex, _ = blades[rng.integers(len(blades))]
        t = np.linspace(1, 0, tex.shape[0])
        d = rng.choice([0.0, 0.25, 0.95], p=[0.45, 0.25, 0.3])
        c.ribbon(shade(tex, pick([(0.36, 0.42, 0.19), (0.42, 0.45, 0.22), (0.33, 0.38, 0.2)]), pick(STRAW), np.clip(d + np.clip((t - 0.6) / 0.35, 0, 1), 0, 1)),
                 arc((x, 1026), side * 0.13 + rng.normal(0, 0.06), rng.uniform(560, 960), rng.uniform(0.1, 1.0), 22), rng.uniform(11, 19), 0.6 + 0.45 * z, 0.5)
c.put("reeds", 0, 1024)

# --- corn --------------------------------------------------------------------------------------------------------------------
corn = [straighten(p, 128, 1024)[0] for p in f5]
corn.sort(key=lambda p: -float(np.median((p[:, :, 1] - p[:, :, 0])[p[:, :, 3] > 0.5])))
print("corn leaf greenness", [round(float(np.median((p[:, :, 1] - p[:, :, 0])[p[:, :, 3] > 0.5])), 3) for p in corn])


def corn_leaf(k, dry):
    """Long, tapering at both ends, pale midrib, veins, wavy torn edge; the photo gives the light and dark."""
    p = corn[k % len(corn)].copy()
    h, w = p.shape[:2]
    v = np.linspace(1, 0, h)[:, None]  # 1 = tip
    x = np.linspace(-1, 1, w)[None]
    wide = np.clip(np.minimum(0.62 + v * 1.6, 1.0) * (1 - np.clip((v - 0.45) / 0.55, 0, 1) ** 1.6), 0.0, 1)
    edge = cv2.GaussianBlur(rng.random((h, 2)).astype(np.float32), (0, 0), 14)
    edge = (edge - edge.min()) / (np.ptp(edge) + 1e-6)
    wl, wr = wide * (0.86 + 0.14 * edge[:, :1]), wide * (0.86 + 0.14 * edge[:, 1:])
    a = ((x > -wl) & (x < wr)).astype(np.float32)
    for i in range(int(3 + dry * 9)):  # tears
        y0 = rng.integers(60, h - 60); s = rng.choice([-1, 1]); dp = rng.uniform(0.2, 0.55); ln = rng.integers(6, 26)
        yy = np.arange(h)[:, None]
        a[(np.abs(yy - y0 - np.abs(x) * 30) < ln * (np.abs(x) - 1 + dp) / dp * 0.5) & (x * s > 1 - dp)] = 0
    src = cv2.resize(p[int(h * 0.12):int(h * 0.8), int(w * 0.2):int(w * 0.8)], (w, h))
    src[:, :, 3] = 1
    d = np.clip(dry + np.clip((v[:, 0] - (0.9 - dry * 0.5)) / 0.3, 0, 1), 0, 1)
    out = shade(src, (0.37, 0.42, 0.17), (0.68, 0.6, 0.35), d)
    side = np.clip(np.abs(x) - 0.3, 0, 1) * dry * 0.5
    out[:, :, :3] = out[:, :, :3] * (1 - side[:, :, None]) + np.array([0.7, 0.58, 0.36]) * side[:, :, None]
    veins = 1 + 0.07 * np.sin(x * 60) * (np.abs(x) > 0.08)
    fold = 1 - 0.16 * np.clip(1 - np.abs(np.abs(x) - 0.16) / 0.12, 0, 1)
    out[:, :, :3] *= (veins * fold)[:, :, None]
    rib = np.clip(1 - np.abs(x) / (0.075 * (1.15 - v)), 0, 1)[:, :, None]
    out[:, :, :3] = out[:, :, :3] * (1 - rib * 0.75) + np.array([0.78, 0.74, 0.5]) * rib * 0.75
    spots = cv2.GaussianBlur(rng.random((h, w)).astype(np.float32), (0, 0), 3)
    out[:, :, :3] *= (1 - 0.35 * dry * (spots > 0.56))[:, :, None]
    out[:, :, 3] = a
    return np.clip(out, 0, 1).astype(np.float32)


leaves = [corn_leaf(0, 0.05), corn_leaf(1, 0.35), corn_leaf(2, 0.8), corn_leaf(2, 1.0)]
for i, p in enumerate(leaves):
    c = Card(128, 1024, 1)
    c.over(0, 0, p[:, :, :3], p[:, :, 3])
    c.put(f"corn_leaf_{i}", 512 + 128 * i, 1024)

# the stalk: internodes with a groove, a ring and dry sheath at every node; 0.045 x 2.0 m
W, H = 96, 1024
x = np.linspace(-1, 1, W)[None]
y = np.arange(H)[:, None]
stalk_t = np.zeros((H, W, 3), np.float32)
fib = cv2.GaussianBlur(rng.random((H, W)).astype(np.float32), (0, 0), sigmaX=0.7, sigmaY=18)
fib = (fib - fib.mean()) / fib.std()
col = np.array([0.47, 0.46, 0.22]) * (1 - y / H)[:, :, None] * 0.6 + np.array([0.62, 0.53, 0.31]) * (0.4 + 0.6 * y / H)[:, :, None]
stalk_t[:] = col
stalk_t *= (1 + 0.09 * fib)[:, :, None]
nodes = [60, 170, 290, 415, 540, 660, 775, 880, 965]
for n in nodes:
    g = np.exp(-((y - n) / 5.0) ** 2)[:, :, None]
    stalk_t = stalk_t * (1 - g * 0.55) + np.array([0.36, 0.25, 0.14]) * g * 0.55
    sh = ((y < n) & (y > n - 70 - 26 * np.sin(x * 2.2)))[:, :, None]
    stalk_t = np.where(sh, stalk_t * 0.45 + np.array([0.72, 0.63, 0.43]) * (1 + 0.05 * fib)[:, :, None] * 0.55, stalk_t)
c = Card(W, H, 1)
c.over(0, 0, np.clip(stalk_t, 0, 1).astype(np.float32), np.ones((H, W), np.float32))
c.put("corn_stalk", 1024, 1024)

# tassel
c = Card(256, 512)
for i in range(9):
    a = 0.0 if i == 0 else rng.uniform(0.15, 0.75) * (1 if i % 2 else -1)
    src = heads2[rng.integers(len(heads2))]
    src = src[: int(src.shape[0] * 0.62)]
    L = 330 if i == 0 else rng.uniform(190, 270)
    c.ribbon(shade(src, GREEN[2], pick([(0.74, 0.66, 0.43), (0.66, 0.57, 0.36), (0.7, 0.6, 0.4)]), 1.0), arc((128, 370 - i * 9 if i else 400), a, L, rng.uniform(0.2, 0.9)), 38, rng.uniform(0.75, 1.05))
c.line([(128, 514), (128, 440), (128, 360)], 9, 6, (0.6, 0.52, 0.3))
c.put("tassel", 1152, 1024)

# ears: husks wrapped round, silk at the tip; the second one is open and shows its kernels
for k in range(2):
    c = Card(128, 400)
    if k == 1:
        for r in range(34):
            for q in range(9):
                u = (q - 4) / 4.6
                r0 = 34 * np.sin(np.clip((r + 4) / 38, 0, 1) ** 0.7 * 1.9 + 0.35)
                c.dot((64 + np.sin(u * 1.5) * r0, 70 + r * 6.4 + (q % 2) * 1.5), 4.3 * (1 - 0.4 * abs(u)), np.array(pick([(0.86, 0.63, 0.2), (0.8, 0.56, 0.17), (0.88, 0.69, 0.3)])) * (1 - 0.35 * abs(u)))
    for i in range(15):
        z = i / 15
        s = (-1) ** i * (1 - z) * rng.uniform(0.6, 1.0)
        L = rng.uniform(290, 350) if k == 0 else rng.uniform(190, 300)
        tex = shade(leaves[3], GREEN[2], pick([(0.8, 0.72, 0.52), (0.74, 0.65, 0.44), (0.7, 0.6, 0.4)]), 1.0)
        tex[:, :, :3] *= (1 + 0.08 * np.sin(np.linspace(-40, 40, 128)))[None, :, None]
        open_ = 0.0 if k == 0 else np.sign(s) * 0.5
        c.leaf(tex, (64 + s * 24, 392), s * -0.05 + open_ * 0.5, L, rng.uniform(44, 62), 0.62 + 0.42 * z, s * 0.05 + open_)
    for i in range(40 if k == 0 else 18):
        q = arc((64 + rng.normal(0, 5), 66), rng.normal(0, 0.45), rng.uniform(28, 60), rng.uniform(0, 1.6), 7)
        c.line(q, 1.6, 1.2, pick([(0.35, 0.2, 0.1), (0.45, 0.28, 0.14), (0.27, 0.15, 0.08)]))
    c.put(f"corn_ear_{k}", 1152 + 128 * k, 1536)

# far row: whole plants side by side, wraps round; 640 x 512 = 3.4 x 2.75 m. Separate stalks at very different heights with
# air between them, green leaves low, tan ones above, tassels as a ragged line
c = Card(640, 512)
TAS = np.dstack([atlas[1024:1536, 1152:1408, :3], atlas[1024:1536, 1152:1408, 3]]).astype(np.float32)
EAR = np.dstack([atlas[1536:1936, 1152:1280, :3], atlas[1536:1936, 1152:1280, 3]]).astype(np.float32)
PL = 13
for i in range(PL):
    z = i / PL
    x = (i * 5 % PL + 0.5) * 640 / PL + rng.uniform(-13, 13)
    h = rng.uniform(300, 415) * (0.8 if i in (4, 9) else 1.0)
    tilt = rng.normal(0, 9)
    seed = rng.integers(1 << 30)
    for wx in (x - 640, x, x + 640):
        st = np.random.default_rng(seed)
        c.line([(wx, 514), (wx + tilt * 0.4, 514 - h / 2), (wx + tilt, 514 - h)], 9, 4.5, (0.5, 0.47, 0.25), 0.62 + 0.38 * z)
        for l in range(8):
            f = 0.14 + 0.105 * l
            s = 1 if l % 2 else -1
            pic = st.integers(0, 2) if l < 4 else st.integers(1, 4)
            c.ribbon(leaves[pic], arc((wx + tilt * f, 514 - h * f), s * st.uniform(0.35, 0.8), st.uniform(95, 150) * (1.1 - 0.4 * abs(f - 0.5)), st.uniform(1.1, 2.3), 12), st.uniform(11, 16), (0.6 + 0.45 * z) * (0.55 + 0.45 * min(f * 1.5, 1)))
        c.leaf(TAS, (wx + tilt, 520 - h), st.uniform(-0.2, 0.2), st.uniform(72, 98), 46, 0.75 + 0.3 * z)
        if i % 3:
            c.leaf(EAR, (wx + tilt * 0.4, 514 - h * 0.42), 0.4 * (1 if i % 2 else -1), 80, 25, 0.62 + 0.38 * z)
c.put("corn_row", 1408, 1024)

# --- soy: turning, pods on the stems ------------------------------------------------------------------------------------------
oval = [straighten(p, 260, 360)[0] for p in parts(scan("LeafSet022", "1K"), 3000)]
for k in range(2):
    c = Card(320, 256)
    for i in range(9 if k == 0 else 7):
        p = arc((160 + rng.normal(0, 24), 258), rng.normal(0, 0.42), rng.uniform(150, 225), 0.2, 8)
        c.line(p, 4, 2.5, (0.45, 0.38, 0.2))
        for j, q in enumerate(p[2:]):
            for m in range(2):
                c.leaf(shade(lance[rng.integers(len(lance))], (0.55, 0.47, 0.26), (0.6, 0.47, 0.28), 0.8), q, rng.uniform(-2.6, 2.6), 22, 6, 0.8)
    n = 74 if k == 0 else 46
    for i in range(n):
        z = i / n
        a = rng.uniform(-1.15, 1.15)
        r = rng.uniform(0.25, 1.0) * 185
        at = (160 + np.sin(a) * r * 0.78, 245 - np.cos(a) * r)
        d = rng.choice([0.0, 0.3, 0.75, 1.0], p=[0.35, 0.25, 0.25, 0.15]) if k == 0 else rng.choice([0.4, 0.8, 1.0])
        for m in (-1, 0, 1):
            c.leaf(shade(oval[rng.integers(len(oval))], (0.38, 0.42, 0.16), pick([(0.7, 0.6, 0.24), (0.62, 0.48, 0.26), (0.76, 0.66, 0.3)]), d), at, a * 0.6 + m * 1.1 + rng.normal(0, 0.2), rng.uniform(25, 36), None, (0.55 + 0.5 * z), 0.2)
    c.put(f"soy_{k}", 1408 + 320 * k, 1536)

# --- fallen leaves, 128 px each -----------------------------------------------------------------------------------------------
fallen = []
for name, cols in [("LeafSet021", [(0.62, 0.45, 0.2), (0.5, 0.33, 0.16)]), ("LeafSet016", [(0.45, 0.31, 0.17), (0.38, 0.26, 0.15)]), ("LeafSet009", [(0.6, 0.5, 0.24), (0.44, 0.33, 0.18)])]:
    ps = parts(scan(name, "1K"), 2500)
    for q in range(2):
        fallen.append(shade(ps[q * 2 + 1], cols[q], cols[1 - q], np.linspace(0, 0.8, ps[q * 2 + 1].shape[0])))
for i, p in enumerate(fallen):
    h, w = p.shape[:2]
    c = Card(120, 120, 2)
    k = 230 / max(h, w)
    q = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
    c.over((240 - q.shape[1]) // 2, (240 - q.shape[0]) // 2, q[:, :, :3], (q[:, :, 3] > 0.5).astype(np.float32))
    c.put(f"fallen_{i}", 1412 + 128 * (i % 5) if i < 5 else 1412, 1796 if i < 5 else 1924)

# bark for twigs and fallen branches
b = cv2.imread(f"{SRC}/Bark012/" + [f for f in os.listdir(f"{SRC}/Bark012") if "Color" in f][0]).astype(np.float32)[:, :, ::-1] / 255
b = cv2.resize(b, (512, 512), interpolation=cv2.INTER_AREA)[:112, :496]
c = Card(496, 112, 1)
c.over(0, 0, b, np.ones(b.shape[:2], np.float32))
c.put("bark", 1544, 1928)

g = cv2.imread(f"{SRC}/concrete_wall_006/" + [f for f in os.listdir(f"{SRC}/concrete_wall_006") if "diff" in f or "Color" in f][0]).astype(np.float32)[:, :, ::-1] / 255
g = cv2.resize(g, (512, 512), interpolation=cv2.INTER_AREA)[:104, :248]
g = np.clip(g / g.mean() * (0.52 + 0.1 * (cv2.GaussianBlur(rng.random(g.shape[:2]).astype(np.float32), (0, 0), 5) - 0.5)[:, :, None] * 8), 0, 1).astype(np.float32)
c = Card(248, 104, 1)  # stone
c.over(0, 0, g, np.ones(g.shape[:2], np.float32))
c.put("stone", 1156, 1940)

# --- colours run on under the edges, so no fringe at any size -------------------------------------------------------------------
rgb, a = atlas[:, :, :3], np.clip(atlas[:, :, 3], 0, 1)
fill, wgt = rgb * a[:, :, None], a.copy()
pyr = [(fill, wgt)]
for _ in range(9):
    fill, wgt = cv2.resize(fill, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA), cv2.resize(wgt, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA)
    pyr.append((fill, wgt))
cur = pyr[-1][0] / np.maximum(pyr[-1][1], 1e-3)[:, :, None]
for f, w in reversed(pyr[:-1]):
    up = cv2.resize(cur, (f.shape[1], f.shape[0]), interpolation=cv2.INTER_LINEAR)
    k = np.clip(w * 1.6, 0, 1)[:, :, None]
    cur = f / np.maximum(w, 1e-3)[:, :, None] * k + up * (1 - k)
out = np.dstack([np.clip(cur, 0, 1), a])
os.makedirs(f"{ROOT}/assets/plants", exist_ok=True)
cv2.imwrite(f"{ROOT}/assets/plants/ground_plants.png", (out[:, :, [2, 1, 0, 3]] * 255 + 0.5).astype(np.uint8))
json.dump({"note": "D-219 where each picture lies in assets/plants/ground_plants.png: [x, y, w, h] in pixels, roots at the bottom. Written by tools/plants/build_plant_atlas.py.", "size": N, "regions": REG},
          open(f"{ROOT}/data/art/plant_atlas.json", "w"), indent="\t")
bg = np.full((N, N, 3), (0.47, 0.41, 0.27), np.float32)
prev = bg * (1 - a[:, :, None]) + out[:, :, :3] * a[:, :, None]
cv2.imwrite("/tmp/atlas.jpg", (cv2.resize(prev, (1400, 1400), interpolation=cv2.INTER_AREA)[:, :, ::-1] * 255).astype(np.uint8))
print("coverage", {k: round(float(a[y:y + h, x:x + w].mean()), 2) for k, (x, y, w, h) in REG.items()})
