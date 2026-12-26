#!/usr/bin/env python3
"""build_worn_textures.py - D-218: the drawn, tiling texture sets of the worn-material library (looks in data/art/worn_materials.json).
Writes assets/textures/w_<name>/{albedo,normal,arm}.jpg (1024 px, arm = R height/occlusion, G roughness, B metal) and w_mask/mask.png
(R drips, G blotches, B water rings, A cracks), each with its .import (VRAM compressed + mipmaps), then puts the mean colour and
roughness of every set the library uses into worn_materials.json "sets" so a look keeps the colour the landmark asks for.
Everything is grey or nearly grey: the colour comes from the landmark. Needs numpy, scipy, Pillow. Run: python3 tools/assets/worn/build_worn_textures.py [names]"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
OUT = ROOT + "/assets/textures"
N = 1024
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N
W = dict(mode="wrap")


def norm(a):
    a = a - a.min()
    return a / max(a.max(), 1e-9)


def noise(seed, beta=2.0, sx=1.0, sy=1.0, lo=0.0, hi=1e9):
    """Tiling noise with a 1/f^beta spectrum; sx / sy > 1 stretch it along x / y. Mean 0, sd 1."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((N, N)))
    fy = np.fft.fftfreq(N)[:, None] * N * sy
    fx = np.fft.fftfreq(N)[None, :] * N * sx
    q = np.hypot(fx, fy)
    q[0, 0] = 1
    a = q ** (-beta / 2) * (q >= lo) * (q <= hi)
    a[0, 0] = 0
    n = np.fft.ifft2(f * a).real
    return (n / n.std()).astype(np.float32)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cells(seed, n, jitter=1.0):
    """Tiling Voronoi: (distance to nearest, to second, id)."""
    r = np.random.default_rng(seed)
    p = r.random((n, 2)).astype(np.float32)
    q = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, k = cKDTree(q).query(np.stack([X.ravel(), Y.ravel()], 1), k=2, workers=1)
    return d[:, 0].reshape(N, N) * np.sqrt(n), d[:, 1].reshape(N, N) * np.sqrt(n), (k[:, 0] % n).reshape(N, N)


def lines(seed, count, length, wob, width=1.0):
    """Random fine scratches, tiling."""
    from PIL import ImageDraw
    r = np.random.default_rng(seed)
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y = r.random(2) * N
        a = r.random() * np.pi * 2
        L = length * N * r.uniform(0.3, 1)
        pts = [(x, y)]
        for _ in range(6):
            a += r.normal() * wob
            x += np.cos(a) * L / 6
            y += np.sin(a) * L / 6
            pts.append((x, y))
        v = int(r.uniform(60, 255))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d.line([(px + ox, py + oy) for px, py in pts], fill=v, width=max(1, int(width)))
    return nd.gaussian_filter(np.asarray(im, np.float32) / 255, 0.6, **W)


def cracks(seed, n, thr):
    d1, d2, _ = cells(seed, n)
    wob = noise(seed + 1, 3.0, lo=4) * 0.02
    return step(thr, 0.0, np.abs(d2 - d1) + wob) * step(-0.2, 0.9, noise(seed + 2, 2.6))


def grid(nx, ny, gap, shift=0.0):
    """Tiles nx by ny: (distance to the joint in tile units of y, id). shift = offset of every other row."""
    row = np.floor(Y * ny)
    xx = X * nx + shift * (row % 2)
    fx, fy = xx % 1, (Y * ny) % 1
    asp = ny / nx
    d = np.minimum(np.minimum(fx, 1 - fx) * asp, np.minimum(fy, 1 - fy))
    return d, (row * nx + np.floor(xx) % nx).astype(int)


def per(seed, ids):
    return np.random.default_rng(seed).random(int(ids.max()) + 1).astype(np.float32)[ids]


def save(name, h, alb, rough, metal=0.0, relief=3.0):
    """h = height 0..1; relief = strength of the normals."""
    d = "%s/w_%s" % (OUT, name)
    os.makedirs(d, exist_ok=True)
    h = np.asarray(h, np.float32)
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * relief * 4
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * relief * 4
    z = 1 / np.sqrt(gx * gx + gy * gy + 1)
    nor = np.stack([-gx * z, gy * z, z], -1) * 0.5 + 0.5   # OpenGL: green up
    ao = np.clip(0.5 + 0.5 * norm(h) - 0.6 * np.clip(nd.gaussian_filter(h, 6, **W) - h, 0, 1), 0, 1)
    if np.ndim(alb) == 2:
        alb = np.repeat(np.asarray(alb)[..., None], 3, -1)
    arm = np.stack([ao, np.clip(rough, 0.03, 1) * np.ones_like(h), np.ones_like(h) * metal], -1)
    for f, a, q in (("albedo", alb, 92), ("normal", nor, 95), ("arm", arm, 92)):
        p = "%s/%s.jpg" % (d, f)
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(p, quality=q, subsampling=0)
        port(p, f == "normal")


def port(p, normal=False):
    with open(p + ".import", "w") as f:
        f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n[params]\n\n'
                'compress/mode=2\ncompress/high_quality=false\ncompress/normal_map=%d\nmipmaps/generate=true\nroughness/mode=0\ndetect_3d/compress_to=0\n'
                % (os.path.relpath(p, ROOT), 1 if normal else 2))


# --- the sets: tile size in the comment = tile_m in the data --------------------------------------------------------

def grain(seed, rows=1.0):
    """Finished wood, grain along x: 0..1 tone and pores."""
    bend = noise(seed, 3.0, 5, 1) * 0.02
    y = Y * rows + bend
    ring = np.sin((y * 21 + noise(seed + 1, 3.2, 6, 1) * 1.3) * 2 * np.pi * 1.0)
    fine = noise(seed + 2, 0.8, 34, 1, lo=12)
    pores = step(1.5, 2.6, noise(seed + 3, 0.5, 26, 1, lo=60))
    t = 0.52 + 0.17 * ring * step(-1, 1, noise(seed + 4, 3, 4, 1)) + 0.10 * fine + 0.10 * noise(seed + 5, 2.6, 5, 1)
    return np.clip(t, 0, 1), pores


def wood():      # 1.2 m
    t, p = grain(11)
    a = 0.60 + 0.62 * (t - 0.5) - 0.22 * p
    c = np.stack([a * 1.03, a * 0.985, a * 0.93], -1)
    save("wood", 0.6 + 0.12 * (t - 0.5) - 0.35 * p, c, 0.46 + 0.16 * (0.5 - t) + 0.22 * p, relief=1.2)


def strip():     # 1.44 m: 20 boards of 7.2 cm, grain along x
    t, p = grain(21)
    r = np.random.default_rng(5)
    row = np.floor(Y * 20).astype(int)
    off = r.random(20)[row]
    fx = (X * 2 + off) % 1 * 0.5   # two boards a row
    ids = row * 2 + np.floor(X * 2 + off).astype(int) % 2
    s = per(6, ids)
    ix = ((X * N + s * 700).astype(int)) % N
    iy = ((Y * N + (s * 977)).astype(int)) % N
    t, p = t[iy, ix], p[iy, ix]
    fy = (Y * 20) % 1
    d = np.minimum(np.minimum(fy, 1 - fy) * 0.072, np.minimum(fx, 0.5 - fx) * 1.44)
    gap = step(0.0016, 0.0004, d)
    a = (0.60 + 0.30 * (t - 0.5) - 0.12 * p + 0.16 * (s - 0.5)) * (1 - 0.62 * gap)
    c = np.stack([a * 1.04, a * (0.985 + 0.02 * (s - 0.5)), a * 0.90], -1)
    save("strip", 0.7 + 0.05 * (t - 0.5) - 0.05 * p - 0.6 * gap + 0.05 * (s - 0.5), c, 0.34 + 0.14 * p + 0.4 * gap + 0.06 * noise(7, 2.2), relief=1.6)


def tiles(name, n, gap, speck, bevel, rough, seed, tone):
    d, i = grid(n, n, gap)
    s = per(seed, i)
    j = step(gap, gap * 0.45, d)
    chip = step(0.7, 1.5, noise(seed + 1, 1.8, lo=6)) * step(gap * 5, gap, d)
    crk = cracks(seed + 3, 40, 0.012) * (per(seed + 2, i) > 0.82)
    a = 0.74 + tone * (s - 0.5) + speck * noise(seed + 4, 1.2, lo=20) + 0.02 * noise(seed + 5, 2.4)
    a = a * (1 - 0.55 * j) * (1 - 0.35 * np.maximum(chip, crk))
    h = step(0, bevel, d - gap) * 0.7 + 0.04 * noise(seed + 6, 3, lo=2) * 0.3 - 0.3 * chip - 0.25 * crk + 0.05 * (s - 0.5)
    save(name, h, a, rough + 0.5 * j + 0.3 * chip + 0.05 * noise(seed + 7, 2), relief=2.0)


def ceiling_tile():   # 1.2 m: 2 x 2 tiles of 60 cm in a metal grid
    d, i = grid(2, 2, 0.02)
    bar = step(0.024, 0.018, d)
    lip = step(0.018, 0.030, d) * step(0.044, 0.030, d)
    holes = step(1.25, 2.0, noise(31, 0.3, 1.0, 1.0, lo=70)) + step(1.7, 2.3, noise(32, 1.2, 3, 1, lo=25))
    holes = np.clip(holes, 0, 1) * (1 - bar)
    s = per(33, i)
    a = (0.80 + 0.07 * (s - 0.5) + 0.02 * noise(34, 2.4)) * (1 - 0.5 * holes) * (1 - 0.35 * lip)
    a = a * (1 - bar) + bar * 0.78
    save("ceiling_tile", 0.6 - 0.35 * holes - 0.25 * lip + 0.35 * bar, a, 0.95 - 0.5 * bar, relief=1.8)


def cmu():       # 1.6 m: 4 x 8 painted concrete blocks
    d, i = grid(4, 8, 0.03, 0.5)
    j = step(0.055, 0.02, d)
    pits = step(1.3, 2.4, noise(41, 0.9, lo=40))
    s = per(42, i)
    a = 0.74 + 0.05 * (s - 0.5) + 0.02 * noise(43, 2.2) - 0.10 * j - 0.16 * pits
    save("cmu", 0.7 - 0.45 * j - 0.22 * pits * (1 - j) + 0.035 * noise(44, 1.6, lo=16), a, 0.62 + 0.12 * j + 0.05 * noise(45, 2), relief=2.2)


def metal():     # 1.0 m, painted or bare sheet: fine drawn lines, dents, scratches
    br = noise(51, 0.6, 60, 1, lo=20)
    sc = lines(52, 170, 0.12, 0.05)
    dent = noise(53, 3.4, lo=3, hi=14)
    a = 0.76 + 0.018 * br + 0.02 * noise(54, 2.4) + 0.10 * sc
    save("metal", 0.5 + 0.10 * norm(dent) - 0.05 * sc + 0.006 * br, a, 0.40 + 0.035 * br + 0.06 * noise(55, 2.2) + 0.18 * sc, relief=1.6)


def leather():   # 0.6 m
    d1, d2, i = cells(61, 5200)
    g = step(0.0, 0.42, d2 - d1)
    fold = np.abs(noise(62, 2.8, 1.0, 2.2, lo=2))
    fold = step(0.16, 0.0, fold) * step(-0.3, 1.0, noise(63, 2.6))
    a = 0.70 + 0.05 * (g - 0.5) + 0.03 * noise(64, 2.2) - 0.14 * fold
    save("leather", 0.5 * g + 0.4 - 0.30 * fold + 0.10 * norm(noise(65, 3)), a, 0.42 + 0.14 * (1 - g) + 0.20 * fold + 0.04 * noise(66, 2), relief=1.0)


def fabric():    # 0.5 m: heavy upholstery weave
    n = 72
    u, v = X * n * np.pi * 2, Y * n * np.pi * 2
    over = (np.sin(u / 2) * np.sin(v / 2)) > 0
    h = np.where(over, np.abs(np.sin(u / 2)) ** 0.6 * (0.7 + 0.3 * np.abs(np.cos(v / 2))), np.abs(np.sin(v / 2)) ** 0.6 * (0.7 + 0.3 * np.abs(np.cos(u / 2))))
    pill = step(1.2, 2.2, noise(71, 1.4, lo=30))
    a = 0.56 + 0.22 * h + 0.05 * noise(72, 1.0, 1, 12, lo=20) * over + 0.05 * noise(73, 1.0, 12, 1, lo=20) * ~over + 0.03 * noise(74, 2.4) + 0.05 * pill
    save("fabric", h * 0.7 + 0.2 * pill, a, 0.94 - 0.05 * h, relief=1.2)


def carpet():    # 0.8 m: commercial loop pile
    d1, d2, i = cells(81, 9000)
    h = 1 - step(0.0, 0.75, d1)
    s = per(82, i)
    worn = norm(noise(83, 2.8))
    a = 0.44 + 0.26 * h + 0.18 * (s - 0.5) + 0.05 * noise(84, 2.2)
    save("carpet", h * (0.5 + 0.5 * worn), a, 0.97, relief=1.6)


def terrazzo():  # 1.0 m
    d1, d2, i = cells(91, 2600)
    s = per(92, i)
    big = step(0.02, 0.10, d2 - d1 - 0.22) * (s > 0.35)
    a = 0.66 + big * (per(93, i) - 0.45) * 0.55 + 0.03 * noise(94, 1.4, lo=10)
    crk = cracks(95, 14, 0.010)
    a = a * (1 - 0.4 * crk)
    warm = per(96, i) * big
    c = np.stack([a * (1 + 0.10 * warm), a, a * (1 - 0.10 * warm)], -1)
    save("terrazzo", 0.6 - 0.3 * crk + 0.02 * big, c, 0.24 + 0.05 * noise(97, 2.2) + 0.4 * crk, relief=0.9)


def chalkboard():  # 2.4 m: wiped slate, ghost of old lessons
    r = np.random.default_rng(101)
    swipe = noise(102, 1.8, 14, 1, lo=3) * 0.5 + noise(103, 2.2, 5, 1, lo=2) * 0.5
    arcs = noise(104, 1.6, 1, 9, lo=4)
    ghost = lines(105, 260, 0.035, 0.9, 2)
    dust = step(-0.4, 2.2, swipe) * 0.55 + step(0.4, 2.4, arcs) * 0.25
    a = 0.50 + 0.30 * dust + 0.16 * ghost + 0.02 * noise(106, 0.6)
    save("chalkboard", 0.5 + 0.02 * noise(107, 1.0, lo=60), a, 0.80 + 0.1 * dust, relief=0.8)


def locker():    # 1.2 x 1.8 m: four doors, vents above and below, handle, number plate (y down: top of the door at v = 0)
    fx = (X * 4) % 1
    i = np.floor(X * 4).astype(int)
    m = np.minimum(np.minimum(fx, 1 - fx) * 0.30, np.minimum(Y, 1 - Y) * 1.8)     # metres to the frame
    gap = step(0.012, 0.007, m) * step(0.002, 0.005, m)
    door = step(0.012, 0.020, m)
    h = 0.45 + 0.30 * door - 0.35 * gap
    ym = Y * 1.8
    vent = np.zeros_like(X)
    for y0 in (0.14, 1.50):
        for k in range(5):
            c = y0 + k * 0.032
            inside = (np.abs((fx - 0.5) * 0.30) < 0.085)
            vent = np.maximum(vent, step(0.009, 0.004, np.abs(ym - c)) * inside)
    h = h - 0.4 * vent
    hx = (fx - 0.84) * 0.30
    cup = step(0.026, 0.020, np.abs(hx)) * step(0.072, 0.064, np.abs(ym - 0.86))
    lever = step(0.011, 0.008, np.abs(hx)) * step(0.045, 0.040, np.abs(ym - 0.86))
    h = h - 0.30 * cup + 0.55 * lever
    plate = step(0.030, 0.027, np.abs((fx - 0.5) * 0.30)) * step(0.012, 0.010, np.abs(ym - 0.36))
    h = h + 0.10 * plate
    dent = noise(111, 3.0, lo=3, hi=12) * door
    sc = lines(112, 120, 0.06, 0.05)
    s = per(113, i)
    a = 0.74 + 0.08 * (s - 0.5) + 0.02 * noise(114, 2.2) + 0.08 * sc - 0.45 * gap - 0.50 * vent - 0.18 * cup + 0.10 * lever + 0.10 * plate
    save("locker", h + 0.05 * dent, a, 0.42 + 0.05 * noise(115, 2.2) + 0.15 * sc - 0.12 * lever, relief=2.4)


def paint():     # 2.4 m: rolled wall paint, patched, hairlines
    st = noise(121, 0.9, lo=90, hi=330)
    patch = step(0.9, 1.05, noise(122, 3.2, lo=2)) * 1.0
    edge = np.abs(nd.gaussian_filter(patch, 2, **W) - patch)
    crk = cracks(123, 16, 0.0075)
    a = 0.74 + 0.012 * st + 0.028 * noise(124, 2.6) + 0.035 * patch - 0.20 * crk
    save("paint", 0.5 + 0.030 * st + 0.10 * patch + 0.05 * norm(noise(125, 3)) - 0.35 * crk, a, 0.66 + 0.05 * patch + 0.04 * noise(126, 2.4), relief=1.5)


def rust():      # 1.2 m
    b = noise(131, 2.0) * 0.7 + noise(132, 1.1, lo=20) * 0.45
    fl = step(-0.1, 0.9, b)
    pit = step(1.1, 2.0, noise(133, 0.9, lo=50))
    a = 0.44 + 0.13 * b * 0.6 - 0.12 * pit
    c = np.stack([a * (1.08 + 0.25 * fl), a * (0.86 + 0.05 * fl), a * (0.76 - 0.18 * fl)], -1)
    save("rust", 0.5 + 0.16 * fl + 0.05 * b - 0.2 * pit, c, 0.80 + 0.10 * fl, metal=0.0, relief=1.6)


def bead():      # 0.72 m: beadboard, eight boards of 9 cm standing up
    f = (X * 8) % 1
    d = np.minimum(f, 1 - f) * 0.09
    groove = step(0.004, 0.0015, d)
    bead2 = step(0.0135, 0.010, np.abs(d - 0.0)) * step(0.004, 0.006, d)
    t, p = grain(141)
    t, p = t.T, p.T
    s = per(142, np.floor(X * 8).astype(int))
    a = 0.72 + 0.05 * (t - 0.5) - 0.06 * p + 0.07 * (s - 0.5) - 0.42 * groove - 0.05 * step(0.0145, 0.012, d) * step(0.010, 0.012, d)
    h = 0.6 + 0.12 * np.sqrt(np.clip(1 - ((d - 0.008) / 0.006) ** 2, 0, 1)) - 0.5 * groove - 0.04 * p
    save("bead", h, a, 0.5 + 0.08 * p + 0.2 * groove, relief=1.8)


def wallpaper():  # 1.06 m: two strips, a wheat-and-diamond damask, faded
    u, v = (X * 4) % 1 - 0.5, (Y * 4) % 1 - 0.5
    u2, v2 = (X * 4 + 0.5) % 1 - 0.5, (Y * 4 + 0.5) % 1 - 0.5
    pat = np.zeros_like(X)
    for a, b in ((u, v), (u2, v2)):
        stem = step(0.012, 0.004, np.abs(a)) * (np.abs(b) < 0.30)
        leaf = np.zeros_like(X)
        for k in range(5):
            y0 = -0.20 + 0.085 * k
            for sg in (-1, 1):
                dx, dy = sg * a - 0.055 + 0.004 * k, b + y0 + 0.5 * (sg * a - 0.055)
                leaf = np.maximum(leaf, step(1.0, 0.75, (dx / 0.050) ** 2 + (dy / 0.018) ** 2))
        pat = np.maximum(pat, np.maximum(stem, leaf))
        pat = np.maximum(pat, step(0.012, 0.004, np.abs(np.abs(a) + np.abs(b) * 0.72 - 0.40)))
    seam = step(0.0016, 0.0004, np.abs((X * 2) % 1 - 0.0) / 2)
    fade = noise(151, 2.6)
    a = 0.62 + (0.15 + 0.03 * fade) * pat + 0.035 * fade - 0.15 * seam + 0.012 * noise(152, 0.6)
    c = np.stack([a * 1.01, a, a * 0.95], -1)
    save("wallpaper", 0.5 + 0.05 * pat - 0.25 * seam + 0.02 * noise(153, 1.8, lo=12), c, 0.80 - 0.16 * pat, relief=1.1)


def osb():       # 1.2 m: chipboard sheet
    a = np.full((N, N), 0.5, np.float32)
    h = np.zeros((N, N), np.float32)
    from PIL import ImageDraw
    r = np.random.default_rng(161)
    im = Image.new("F", (N, N), 0.5)
    ih = Image.new("F", (N, N), 0.0)
    d, dh = ImageDraw.Draw(im), ImageDraw.Draw(ih)
    for k in range(5200):
        x, y = r.random(2) * N
        an = r.normal(0, 0.8)
        L, w = r.uniform(18, 62), r.uniform(5, 17)
        c, s = np.cos(an), np.sin(an)
        poly = [(x + c * L * i - s * w * j, y + s * L * i + c * w * j) for i, j in ((-1, -1), (1, -0.8), (0.9, 1), (-0.9, 0.9))]
        t, hh = r.uniform(0.46, 0.80), r.random()
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -80 < x + ox < N + 80 and -80 < y + oy < N + 80:
                    q = [(px + ox, py + oy) for px, py in poly]
                    d.polygon(q, fill=float(t))
                    dh.polygon(q, fill=float(hh))
    a, h = np.asarray(im), np.asarray(ih)
    a = a + 0.03 * noise(162, 1.0, 8, 1, lo=20)
    c = np.stack([a * 1.10, a * 0.96, a * 0.72], -1)
    save("osb", 0.4 + 0.25 * h, c, 0.78 + 0.05 * h, relief=0.9)


def siding():    # 1.44 m: twelve painted lap boards of 12 cm, butt joints, nail heads
    row = np.floor(Y * 12)
    f = (Y * 12) % 1
    off = np.random.default_rng(190).random(12)[row.astype(int)]
    fx = (X + off) % 1
    joint = step(0.0020, 0.0006, np.minimum(fx, 1 - fx)) * step(0.02, 0.06, f)
    lap = step(0.955, 0.985, f)
    t, p = grain(191)
    s = per(192, row.astype(int))
    nail = step(0.0045, 0.002, np.hypot(((X * 3.6 + off) % 1 - 0.5) / 3.6, (f - 0.86) / 12))
    a = 0.76 + 0.03 * (s - 0.5) + 0.025 * (t - 0.5) - 0.05 * p + 0.03 * noise(193, 2.4) - 0.46 * lap - 0.35 * joint - 0.14 * nail - 0.10 * step(0.10, 0.0, f)
    save("siding", 0.30 + 0.55 * f * (1 - lap) - 0.4 * joint - 0.03 * p, a, 0.58 + 0.06 * p + 0.1 * lap, relief=2.2)


def mask():      # shared by every look: R drips running down, G blotches, B water rings, A cracks
    top = noise(171, 2.2, 1, 1, lo=2)
    dr = np.zeros((N, N), np.float32)
    r = np.random.default_rng(172)
    for _ in range(150):
        x, y0, L, w = r.random(), r.random(), r.uniform(0.06, 0.5), r.uniform(0.0015, 0.012)
        dx = np.abs((X - x + 0.004 * np.sin(Y * 12 + x * 40) + 0.5) % 1 - 0.5)
        yy = (Y - y0) % 1
        dr = np.maximum(dr, step(w, w * 0.2, dx) * step(L, 0, yy) * step(0, 0.006, yy) * r.uniform(0.3, 1))
    dr = norm(dr * (0.7 + 0.2 * noise(173, 1.2, 1, 6, lo=8)))
    bl = np.clip(0.5 + 0.17 * (noise(174, 2.3) + 0.35 * noise(175, 1.2, lo=24)), 0, 1)
    ring = np.zeros((N, N), np.float32)
    wob = noise(176, 2.6, lo=2) * 0.018
    for _ in range(9):
        cx, cy, R = r.random(), r.random(), r.uniform(0.05, 0.17)
        d = np.hypot((X - cx + 0.5) % 1 - 0.5, (Y - cy + 0.5) % 1 - 0.5) + wob
        ring = np.maximum(ring, (0.35 * step(R, R * 0.7, d) + step(0.016, 0.002, np.abs(d - R)) * 0.9) * r.uniform(0.5, 1))
        ring = np.maximum(ring, step(0.010, 0.002, np.abs(d - R * 0.62)) * 0.5)
    crk = np.maximum(cracks(177, 26, 0.014), 0.6 * cracks(180, 90, 0.02))
    a = np.stack([np.clip(dr, 0, 1), bl, np.clip(ring, 0, 1), np.clip(crk, 0, 1)], -1)
    os.makedirs(OUT + "/w_mask", exist_ok=True)
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT + "/w_mask/mask.png")
    port(OUT + "/w_mask/mask.png")


SETS = {"wood": wood, "strip": strip,
        "wall_tile": lambda: tiles("wall_tile", 8, 0.045, 0.0, 0.05, 0.16, 200, 0.07),          # 0.88 m, 11 cm glazed
        "vct": lambda: tiles("vct", 4, 0.006, 0.040, 0.012, 0.36, 210, 0.10),                   # 1.22 m, 30 cm vinyl
        "ceiling_tile": ceiling_tile, "cmu": cmu, "metal": metal, "leather": leather, "fabric": fabric, "carpet": carpet, "terrazzo": terrazzo,
        "chalkboard": chalkboard, "locker": locker, "paint": paint, "rust": rust, "bead": bead, "wallpaper": wallpaper, "osb": osb, "siding": siding, "mask": mask}


def means():
    """Mean linear colour and roughness of every texture set a look names."""
    p = ROOT + "/data/art/worn_materials.json"
    if not os.path.exists(p):
        return
    d = json.load(open(p))
    out = {}
    for s in sorted({l["set"] for l in d["looks"].values()} | {"w_" + n for n in SETS if n != "mask"} | {"pavement", "concrete_floor_worn"}):
        f = "%s/%s" % (OUT, s)
        a = np.asarray(Image.open(f + "/albedo.jpg").convert("RGB").resize((256, 256), Image.BOX), np.float32) / 255
        lin = np.where(a < 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4).mean((0, 1))
        g = 0.75
        if os.path.exists(f + "/arm.jpg"):
            g = float(np.asarray(Image.open(f + "/arm.jpg").convert("RGB").resize((64, 64), Image.BOX))[..., 1].mean() / 255)
        out[s] = {"mean": [round(float(v), 4) for v in lin], "rough": round(g, 3)}
    txt = open(p).read()
    i = txt.index('"sets"')
    j = txt.index("{", i)
    k, depth = j, 0
    while True:
        depth += {"{": 1, "}": -1}.get(txt[k], 0)
        k += 1
        if depth == 0:
            break
    body = "{\n" + ",\n".join('\t\t"%s": %s' % (s, json.dumps(v)) for s, v in out.items()) + "\n\t}"
    open(p, "w").write(txt[:j] + body + txt[k:])


if __name__ == "__main__":
    for n in (sys.argv[1:] or SETS):
        if n in SETS:
            SETS[n]()
            print(n)
    means()
