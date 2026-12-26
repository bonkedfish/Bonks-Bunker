#!/usr/bin/env python3
# build_club_marks.py - D-217 paints assets/club/club_marks.png, the 4 x 4 atlas of small signs of use in Sweet Sensations (tape on a
# seat, water rings, hairline cracks, scuffs, chips, burns ...). All drawn here, no outside pictures. Cell names: CELLS (the same list is
# in tools/landmarks/club_wear.gd). Run: python3 tools/landmarks/build_club_marks.py. Depends on: numpy, Pillow.
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELLS = ["tape_x", "tape", "rings", "ring", "crack_long", "crack_fork", "crack_star", "scuffs",
         "heels", "chips", "scratches", "peel", "burns", "smudge", "tide", "poster_rest"]
C, S = 256, 4            # cell size, supersampling
N = C * S
R = random.Random(217)
NP = np.random.default_rng(217)


def noise(cells):
    a = (NP.random((cells, cells)) * 255).astype(np.uint8)
    return np.asarray(Image.fromarray(a).resize((C, C), Image.BICUBIC), np.float32) / 255


def cloud():
    return noise(5) * 0.5 + noise(13) * 0.3 + noise(40) * 0.2


def mask():
    im = Image.new("L", (N, N), 0)
    return im, ImageDraw.Draw(im)


def down(im, blur=0.0):
    im = im.resize((C, C), Image.LANCZOS)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)) if blur else im, np.float32) / 255


def cell(rgb, a):
    out = np.zeros((C, C, 4), np.float32)
    out[..., :3] = rgb
    out[..., 3] = np.clip(a, 0, 1)
    return out


def strip(d, cx, cy, w, h, ang):  # a hand-torn piece of tape
    c, s = math.cos(ang), math.sin(ang)
    pts = [(-w, -h), (w, -h)] + [(w + R.uniform(-9, 9), -h + 2 * h * i / 7) for i in range(1, 7)] + [(w, h), (-w, h)]
    pts += [(-w + R.uniform(-9, 9), h - 2 * h * i / 7) for i in range(1, 7)]
    d.polygon([((cx + (x * c - y * s)) * 1.0, (cy + (x * s + y * c)) * 1.0) for x, y in pts], fill=255)


def tape(strips):
    rgb = np.zeros((C, C, 3), np.float32)
    a = np.zeros((C, C), np.float32)
    yy, xx = np.mgrid[0:C, 0:C]
    for i, t in enumerate(strips):
        im, d = mask()
        strip(d, *t)
        m = down(im)
        sh = np.roll(down(im, 3), 3, 0) * 0.45 * (1 - m)
        weave = 0.93 + 0.07 * (((xx + yy) % 4) < 2)
        crease = 0.88 + 0.24 * noise(9)
        v = (0.115 + 0.015 * i) * weave * crease
        col = np.stack([v, v * 0.98, v * 1.0], -1)
        rgb = rgb * (1 - m[..., None]) + col * m[..., None]
        a = np.maximum(np.maximum(a, sh), m * 0.96)
    return cell(rgb, a)


def rings(list_):
    a = np.zeros((C, C), np.float32)
    yy, xx = np.mgrid[0:C, 0:C]
    for cx, cy, r, w, k in list_:
        d = np.hypot(xx - cx, yy - cy)
        ang = np.arctan2(yy - cy, xx - cx)
        gap = 0.55 + 0.45 * np.sin(ang * 1.0 + cx) * np.sin(ang * 2.0 + cy)
        a = np.maximum(a, np.exp(-((d - r) / w) ** 2) * k * gap)
        a = np.maximum(a, (d < r) * 0.05)
    return cell((0.36, 0.33, 0.31), a * (0.6 + 0.6 * noise(24)))


def crack(d, x, y, ang, n, w, fork=0.0):
    for i in range(n):
        ang += R.uniform(-0.45, 0.45)
        l = R.uniform(18, 46)
        x2, y2 = x + math.cos(ang) * l, y + math.sin(ang) * l
        if not (30 < x2 < N - 30 and 30 < y2 < N - 30):
            return
        ww = max(1.6, w * (1 - i / n))
        d.line((x, y, x2, y2), fill=255, width=max(2, round(ww)))
        if R.random() < fork:
            crack(d, x2, y2, ang + R.choice([-1, 1]) * R.uniform(0.5, 1.1), n // 3, ww * 0.6)
        x, y = x2, y2


def cracks(starts, fork):
    im, d = mask()
    for s in starts:
        crack(d, *s, fork)
    m = down(im)
    lit = np.clip(np.roll(m, (1, 1), (0, 1)) - m, 0, 1)
    rgb = np.where(lit[..., None] > 0.12, 0.75, 0.05)
    return cell(np.repeat(rgb, 3, -1) if rgb.shape[-1] == 1 else rgb, np.maximum(m * 0.72, lit * 0.12))


def strokes(n, col, a, l, w, spread, arc=0.0, blur=0.6, base=0.0):
    im, d = mask()
    for _ in range(n):
        x, y = R.gauss(N / 2, N * 0.17), R.gauss(N / 2, N * 0.17)
        t = base + R.gauss(0, spread)
        L = R.uniform(0.4, 1.0) * l
        px = None
        bend = R.uniform(-arc, arc)
        for i in range(13):
            f = i / 12 - 0.5
            q = (x + math.cos(t + bend * f) * L * f, y + math.sin(t + bend * f) * L * f)
            if px:
                d.line((*px, *q), fill=int(255 * (1 - abs(f) * 1.6)), width=max(1, round(w * R.uniform(0.5, 1.2) * (1 - abs(f)))))
            px = q
    m = down(im, blur) * edge()
    return cell(col, m * a * (0.55 + 0.7 * noise(50)))


def edge():
    yy, xx = np.mgrid[0:C, 0:C]
    e = np.minimum(np.minimum(xx, C - 1 - xx), np.minimum(yy, C - 1 - yy)) / 22.0
    return np.clip(e, 0, 1)


def chips():  # paint knocked off along an edge: the edge runs along the bottom of the cell
    im, d = mask()
    for _ in range(26):
        x = R.uniform(40, N - 40)
        r = abs(R.gauss(0, 1)) * 26 + 8
        pts = [(x + math.cos(t) * r * R.uniform(0.7, 1.5), N - 6 - abs(math.sin(t)) * r * R.uniform(0.5, 1.2)) for t in np.linspace(math.pi, 0, 9)]
        d.polygon(pts + [(x + r, N), (x - r, N)], fill=255)
    m = down(im)
    inner = np.roll(m, 2, 0) * m
    rgb = np.repeat((0.24 + 0.26 * inner * (0.7 + 0.6 * noise(40)))[..., None], 3, -1) * np.array([1.0, 0.9, 0.8])
    return cell(rgb, m * 0.8)


def peel():  # a corner of wall skin gone: top right corner of the cell, torn edge, old plaster and glue under it
    yy, xx = np.mgrid[0:C, 0:C]
    d = (xx + (C - yy)) - C * 1.36 + (noise(7) - 0.5) * 46 + (noise(34) - 0.5) * 14
    m = np.clip(d / 1.5, 0, 1)
    rim = np.clip(1 - np.abs(d - 3) / 4, 0, 1)
    shade = np.clip(1 - d / 16, 0, 1) * m
    v = 0.6 + 0.16 * (cloud() - 0.5) - 0.1 * shade
    rgb = v[..., None] * np.array([1.0, 0.92, 0.84])
    rgb = rgb * (1 - rim[..., None]) + np.array([0.78, 0.72, 0.66]) * rim[..., None]
    return cell(rgb, np.maximum(m * 0.9, 0.0))


def burns():
    a = np.zeros((C, C), np.float32); rgb = np.zeros((C, C, 3), np.float32) + np.array([0.09, 0.055, 0.035])
    yy, xx = np.mgrid[0:C, 0:C]
    for cx, cy, r, st, t in [(80, 90, 13, 1.0, 0), (165, 120, 11, 2.4, 0.6), (120, 185, 12, 1.0, 0)]:
        u = (xx - cx) * math.cos(t) + (yy - cy) * math.sin(t); v = -(xx - cx) * math.sin(t) + (yy - cy) * math.cos(t)
        d = np.hypot(u / st, v) / r + (noise(30) - 0.5) * 0.25
        a = np.maximum(a, np.clip(1.6 - d, 0, 1) * 0.85)
        rgb = np.where((d < 0.6)[..., None], np.array([0.16, 0.14, 0.125]), rgb)
    return cell(rgb, a)


def smudge():
    yy, xx = np.mgrid[0:C, 0:C]
    r = np.hypot((xx - 128) / 118, (yy - 128) / 118)
    return cell((0.1, 0.075, 0.07), np.clip(1 - r, 0, 1) ** 1.2 * (0.2 + 0.5 * cloud()) * 0.75)


def tide():  # where water once came through: a pale stain with a darker rim
    yy, xx = np.mgrid[0:C, 0:C]
    r = np.hypot((xx - 128) / 112, (yy - 128) / 104) + (noise(6) - 0.5) * 0.5
    a = np.clip((0.9 - r) * 6, 0, 1) * 0.12 + np.exp(-((r - 0.84) / 0.03) ** 2) * 0.38 + np.exp(-((r - 0.6) / 0.03) ** 2) * 0.16
    return cell((0.34, 0.23, 0.15), a * edge() * (0.6 + 0.6 * noise(20)))


def poster_rest():  # four corners of a poster that was torn down, with their tape
    im, d = mask()
    for sx, sy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
        x, y = 170 + sx * (N - 340), 90 + sy * (N - 180)
        k = R.uniform(50, 130)
        d.polygon([(x, y), (x + (k if not sx else -k), y), (x + (k * 0.5 if not sx else -k * 0.5), y + (k * 0.35 if not sy else -k * 0.35)), (x, y + (k if not sy else -k))], fill=255)
    m = down(im)
    yy, xx = np.mgrid[0:C, 0:C]
    ghost = ((xx > 43) & (xx < C - 43) & (yy > 23) & (yy < C - 23)) * 0.1
    rgb = np.where(m[..., None] > 0.05, np.array([0.62, 0.57, 0.47]), np.array([0.75, 0.68, 0.72]))
    return cell(rgb, np.maximum(m * 0.9, ghost * (0.7 + 0.6 * cloud())))


def build():
    H = N / 2
    p = {"tape_x": tape([(H, H, 330, 62, 0.62), (H + 14, H, 330, 62, -0.5)]),
         "tape": tape([(H, H - 34, 400, 60, 0.06), (H + 20, H + 62, 390, 60, -0.05)]),
         "rings": rings([(92, 104, 52, 3.0, 0.5), (150, 150, 55, 2.4, 0.42), (168, 84, 44, 2.2, 0.3)]),
         "ring": rings([(128, 128, 78, 3.4, 0.5)]),
         "crack_long": cracks([(60, H, 0.0, 60, 7)], 0.1),
         "crack_fork": cracks([(H, 50, 1.5, 60, 8)], 0.22),
         "crack_star": cracks([(H, H, i * 1.3 + R.uniform(-0.3, 0.3), 12, 6) for i in range(5)], 0.12),
         "scuffs": strokes(26, (0.42, 0.38, 0.38), 0.5, 420, 9, 0.16),
         "heels": strokes(14, (0.02, 0.02, 0.02), 0.6, 330, 13, 0.7, 1.6),
         "chips": chips(),
         "scratches": strokes(22, (0.34, 0.32, 0.33), 0.3, 520, 3, 0.45, 0.8, 0.0),
         "peel": peel(), "burns": burns(), "smudge": smudge(), "tide": tide(), "poster_rest": poster_rest()}
    img = np.zeros((C * 4, C * 4, 4), np.float32)
    for i, n in enumerate(CELLS):
        img[i // 4 * C:i // 4 * C + C, i % 4 * C:i % 4 * C + C] = p[n]
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "club")
    os.makedirs(root, exist_ok=True)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), "RGBA").save(os.path.join(root, "club_marks.png"))


if __name__ == "__main__":
    build()
