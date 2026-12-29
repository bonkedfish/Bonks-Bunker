#!/usr/bin/env python3
"""build_hotel_textures.py - D-226 the patterns only the hotels use, drawn here from noise and rules (our own work, CC0): stacked ledge stone, three hotel carpets, a woven wall covering
and a leaf wallpaper. Writes assets/textures/<id>/{albedo,normal,arm}.jpg (1024 px, all tile). Used by data/landmarks/place_materials.json. Run from the project root."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
N = 1024
R = np.random.default_rng(226)


def noise(freqs, seed=0):
    """Tiling noise 0..1: random phases in the frequency domain, power falling with frequency."""
    g = np.random.default_rng(seed); f = np.fft.fftfreq(N) * N; fx, fy = np.meshgrid(f, f); k = np.hypot(fx, fy); lo, hi, p = freqs
    a = np.where((k >= lo) & (k <= hi), 1 / np.maximum(k, 1) ** p, 0) * np.exp(2j * np.pi * g.random((N, N)))
    n = np.fft.ifft2(a).real; return np.clip((n - n.mean()) / (n.std() * 5) + .5, 0, 1)


def blur(a, s): 
    f = np.fft.fftfreq(N); fx, fy = np.meshgrid(f, f); g = np.exp(-2 * (np.pi * s) ** 2 * (fx ** 2 + fy ** 2))
    return np.fft.ifft2(np.fft.fft2(a, axes=(0, 1)) * (g if a.ndim == 2 else g[..., None]), axes=(0, 1)).real


def save(name, alb, height, depth, rough, ao=None):
    d = "assets/textures/%s" % name; os.makedirs(d, exist_ok=True)
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * depth; gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * depth
    n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    arm = np.stack([ao if ao is not None else np.ones_like(height), np.broadcast_to(rough, height.shape), np.zeros_like(height)], -1)
    for f, a in (("albedo", alb), ("normal", n * .5 + .5), ("arm", arm)): Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save("%s/%s.jpg" % (d, f), quality=88)
    print(name, "mean", [round(float(v), 3) for v in np.clip(alb, 0, 1).mean((0, 1))])


def ledgestone():
    h = np.zeros((N, N)); alb = np.zeros((N, N, 3)); ao = np.ones((N, N)); fine = noise((20, 400, 1.0), 1); big = noise((3, 40, 1.4), 2)
    y = 0; rows = []
    while y < N: q = int(R.choice([34, 42, 50, 58, 66])); q = q if N - y - q > 30 else N - y; rows.append((y, q)); y += q
    tones = np.array([[.52, .47, .40], [.44, .40, .35], [.60, .54, .45], [.38, .35, .32], [.55, .45, .35], [.48, .46, .43]])
    for y, q in rows:
        off = int(R.integers(0, N)); x = 0; cuts = []
        while x < N: w = int(R.integers(80, 330)); w = w if N - x - w > 70 else N - x; cuts.append((x, w)); x += w
        for x, w in cuts:
            xs = (np.arange(w) + x + off) % N; ys = np.arange(y, y + q); u = np.minimum(np.arange(w), np.arange(w)[::-1])[None, :]; v = np.minimum(np.arange(q), np.arange(q)[::-1])[:, None]
            wob = 2.5 * (big[np.ix_(ys, xs)] - .5) * 4; e = np.minimum(u + wob, v + wob * .6); body = np.clip(e / 5.0, 0, 1)
            lift = R.uniform(.35, 1.0); tilt = R.uniform(-.25, .25) * (np.arange(q)[:, None] / q - .5)
            h[np.ix_(ys, xs)] = body * (lift + tilt + .5 * (big[np.ix_(ys, xs)] - .5) + .35 * (fine[np.ix_(ys, xs)] - .5))
            c = tones[int(R.integers(0, 6))] * R.uniform(.82, 1.14); t = (.72 + .56 * fine[np.ix_(ys, xs)]) * (.8 + .4 * big[np.ix_(ys, xs)])
            alb[np.ix_(ys, xs)] = (c * t[..., None]) * (.45 + .55 * body[..., None]); ao[np.ix_(ys, xs)] = .55 + .45 * np.clip(e / 9.0, 0, 1)
    save("w_ledgestone", alb, h, 3.2, .88, ao)


def pattern(draw_fn, ss=2):
    im = Image.new("L", (N * ss, N * ss), 0); draw_fn(ImageDraw.Draw(im), N * ss); return np.asarray(im.resize((N, N), Image.LANCZOS)) / 255.0


def pile(seed): return noise((90, 480, .35), seed)


def carpet(name, layers, base, seed):
    f = pile(seed); alb = np.ones((N, N, 3)) * np.array(base); h = .3 * f
    for m, c in layers: alb = alb * (1 - m[..., None]) + np.array(c) * m[..., None]; h = h + .05 * m
    alb *= (.62 + .76 * f)[..., None] * (.9 + .2 * noise((2, 14, 1.2), seed + 5))[..., None]
    save(name, alb, h, 2.2, .96)


def swirl(d, S):  # big broken arcs, as hotel corridors have
    g = np.random.default_rng(5)
    for i in range(26):
        x, y, r = g.random() * S, g.random() * S, (.08 + .17 * g.random()) * S; a = g.random() * 360; w = int(S * (.006 + .016 * g.random()))
        for ox in (-S, 0, S):
            for oy in (-S, 0, S): d.arc([x - r + ox, y - r + oy, x + r + ox, y + r + oy], a, a + 90 + 150 * g.random() if False else a + 140, fill=255, width=w)


def lattice(d, S):
    q = S // 4; w = S // 90
    for i in range(-4, 9):
        d.line([(i * q, 0), (i * q + S, S)], fill=255, width=w); d.line([(i * q, 0), (i * q - S, S)], fill=255, width=w)


def dots(d, S):
    q = S // 4; s = S // 34
    for i in range(5):
        for j in range(5):
            for ox, oy in ((0, 0), (q / 2, q / 2)): x, y = i * q + ox, j * q + oy; d.polygon([(x, y - s), (x + s, y), (x, y + s), (x - s, y)], fill=255)


def dashes(d, S):  # carpet squares: bundles of stripes, every square turned
    q = S // 4; g = np.random.default_rng(8)
    for i in range(4):
        for j in range(4):
            for n in range(9):
                t = q * n / 9 + g.random() * q / 22; w = int(q / 9 * (.25 + .6 * g.random())); a, b = sorted(g.random(2) * q)
                box = [i * q + t, j * q + a * .6, i * q + t + w, j * q + min(q, b + q * .3)] if (i + j) % 2 else [i * q + a * .6, j * q + t, i * q + min(q, b + q * .3), j * q + t + w]
                d.rectangle(box, fill=int(90 + 165 * g.random()))


def grid(d, S):
    q = S // 4
    for i in range(5): d.line([(i * q, 0), (i * q, S)], fill=255, width=S // 300); d.line([(0, i * q), (S, i * q)], fill=255, width=S // 300)


def leaves(d, S):
    import math
    for sx in range(3):
        for sy in range(-1, 5):
            x0 = S * (sx + .5) / 3; y0 = S * (sy + (.5 if sx % 2 else 0)) / 4
            for ox in (-S, 0, S):
                pts = [(x0 + ox + S * .035 * math.sin(t * 6.2832), y0 + S / 4 * t) for t in np.linspace(0, 1, 30)]; d.line(pts, fill=230, width=S // 260)
                for k in range(6):
                    t = (k + .3) / 6; px, py = x0 + ox + S * .035 * math.sin(t * 6.2832), y0 + S / 4 * t; s = 1 if k % 2 else -1; L = S * .06; a = -.7
                    tip = (px + s * L * math.cos(a), py + L * math.sin(a)); m = (.5 * (px + tip[0]), .5 * (py + tip[1])); nx, ny = -(tip[1] - py) * .28, (tip[0] - px) * .28
                    d.polygon([(px, py), (m[0] + nx, m[1] + ny), tip, (m[0] - nx, m[1] - ny)], fill=200)


ledgestone()
carpet("w_carpet_swirl", [(pattern(swirl), (.62, .55, .42)), (np.roll(pattern(swirl), (310, 190), (0, 1)) * .8, (.30, .36, .42))], (.30, .28, .27), 11)
carpet("w_carpet_lattice", [(pattern(lattice), (.66, .55, .36)), (pattern(dots), (.72, .64, .48))], (.40, .20, .17), 12)
carpet("w_carpet_tiles", [(pattern(dashes) * .85, (.58, .60, .58)), (pattern(grid) * .5, (.12, .12, .13))], (.28, .30, .33), 13)
# a woven covering: threads upright, slubs
u = np.arange(N); f = noise((60, 480, .5), 21); warp = noise((170, 420, .3), 41).mean(0)[None, :]; warp = np.clip((warp - warp.mean()) / (warp.std() * 4) + .5, 0, 1); weft = noise((170, 420, .3), 42).mean(1)[:, None]; weft = np.clip((weft - weft.mean()) / (weft.std() * 4) + .5, 0, 1)
slub = blur((np.random.default_rng(3).random((N, N)) > .9995).astype(float), 1.0); slub = np.clip(sum(np.roll(slub, k, 0) for k in range(0, 60, 2)) * 4, 0, 1)
t = .64 + .10 * warp * np.ones((N, 1)) + .06 * weft + .14 * (f - .5) + .10 * slub; save("w_wall_weave", np.stack([t, t * .985, t * .95], -1), blur(.3 * warp + .2 * weft + .4 * slub, .8), .8, .85)
l = pattern(leaves); l = np.clip(l, 0, 1); b = .62 + .10 * noise((80, 400, .5), 31); a = b[..., None] * np.array([1, .98, .93]); a = a * (1 - .42 * l[..., None] * np.array([1.0, .8, .95])); save("w_wallpaper_leaf", a, .6 * l, 1.0, .8)
# porcelain in running bond, 60 x 120 cm (the picture is 2.4 m)
v = noise((2, 30, 1.3), 51); f = noise((60, 400, .6), 52); alb = np.ones((N, N, 3)); h = np.ones((N, N)); g = np.random.default_rng(6); yy, xx = np.mgrid[0:N, 0:N]
for j in range(4):
    off = 256 * (j % 2)
    for i in range(2):
        m = (yy // 256 == j) & (((xx + off) % N) // 512 == i); alb[m] *= g.uniform(.86, 1.08)
        ex = np.minimum((xx + off) % 512, 511 - (xx + off) % 512); ey = np.minimum(yy % 256, 255 - yy % 256); e = np.minimum(ex, ey); h = np.where(m, np.clip(e / 2.5, 0, 1), h)
alb = alb * np.array([.60, .565, .50]) * (.80 + .3 * v + .12 * (f - .5))[..., None]; alb = np.where(h[..., None] < .75, np.array([.24, .22, .20]), alb); save("w_stone_floor", alb, h * .6 + .1 * f, 1.4, .42 + .25 * v)
