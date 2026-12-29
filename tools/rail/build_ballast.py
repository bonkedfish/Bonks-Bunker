# build_ballast.py (D-227) - crushed-rock ballast as a tiling texture, made here (no photo): some ten thousand angular stones laid over one another, seen from above.
# python3 build_ballast.py -> assets/textures/ballast/{albedo.jpg (stone colours, light between the stones gone), detail.png (RG = normal, B = height, A = stone tone)}.
# One tile = 1.7 m. Depends on: numpy, Pillow, scipy.
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, uniform_filter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
S, TILE = 1024, 1.7
rng = np.random.default_rng(227)
Z = np.full((S, S), -0.05, np.float32)
ID = np.zeros((S, S), np.int32)
px = TILE / S
N = 9500
size = np.clip(rng.lognormal(np.log(0.021), 0.28, N), 0.009, 0.036)
order = np.argsort(rng.random(N) + (size < 0.014) * 0.35)  # chips lie on top
layer = np.linspace(-0.035, 0.0, N)
tone = np.zeros((N + 1, 3), np.float32)
PAL = np.array([[128, 122, 116], [146, 132, 124], [104, 101, 100], [152, 120, 108], [88, 84, 82], [160, 152, 142], [118, 104, 94], [134, 126, 112]], np.float32) / 255
for k, i in enumerate(order):
    r = size[i]
    c = rng.random(2) * TILE
    m = int(r * 1.45 / px) + 2
    x0, y0 = int(c[0] / px), int(c[1] / px)
    gx = (np.arange(x0 - m, x0 + m + 1) + 0.5) * px - c[0]
    gy = (np.arange(y0 - m, y0 + m + 1) + 0.5) * px - c[1]
    X, Y = np.meshgrid(gx, gy)
    f = 11
    d = rng.normal(size=(f, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    d[:, 2] = np.abs(d[:, 2])
    d[:4, 2] *= 0.25  # upright sides: a chunky outline
    stretch = np.array([1.0, rng.uniform(0.62, 0.95)])
    a = rng.random() * np.pi
    U, V = (X * np.cos(a) + Y * np.sin(a)) / stretch[0], (-X * np.sin(a) + Y * np.cos(a)) / stretch[1]
    d /= np.linalg.norm(d, axis=1)[:, None]
    h = np.full(U.shape, np.inf)
    ring = np.linspace(0, 2 * np.pi, 6, endpoint=False) + rng.random(6) * 0.8
    for q in ring:  # the outline: a rough polygon
        h = np.where(U * np.cos(q) + V * np.sin(q) > r * rng.uniform(0.72, 1.0), -np.inf, h)
    for n in d:
        if n[2] > 0.12:
            h = np.minimum(h, (r * rng.uniform(0.62, 0.95) - U * n[0] - V * n[1]) / n[2])
    h = np.minimum(h, r * 1.1) * 0.62 + layer[k]
    iy, ix = np.arange(y0 - m, y0 + m + 1) % S, np.arange(x0 - m, x0 + m + 1) % S
    I = np.ix_(iy, ix)
    up = h > Z[I]
    z = Z[I]; z[up] = h[up]; Z[I] = z
    j = ID[I]; j[up] = k + 1; ID[I] = j
    tone[k + 1] = PAL[rng.integers(len(PAL))] * rng.uniform(0.72, 1.12)
tone[0] = [0.20, 0.17, 0.14]
wrap = lambda f, *a: f(np.tile(Z if len(a) == 0 else a[0], (1, 1)), 1.0)
g = gaussian_filter(Z, 0.6, mode="wrap")
dx, dy = (np.roll(g, -1, 1) - np.roll(g, 1, 1)) / (2 * px), (np.roll(g, -1, 0) - np.roll(g, 1, 0)) / (2 * px)
grain = gaussian_filter(rng.normal(size=(S, S)), 0.7, mode="wrap")
n = np.stack([-dx + grain * 0.35, dy + np.roll(grain, 7, 0) * 0.35, np.full_like(dx, 1.15)], -1)
n /= np.linalg.norm(n, axis=2)[..., None]
occ = np.zeros((S, S))
for s, w in ((2.5, 0.3), (7, 0.4), (18, 0.3)):
    occ += w * np.clip(1 + (Z - gaussian_filter(Z, s, mode="wrap")) / (px * s * 0.9), 0, 1)
occ = np.clip(occ, 0, 1)
blot = gaussian_filter(rng.normal(size=(S, S)), 60, mode="wrap")
blot = (blot - blot.min()) / np.ptp(blot)
speck = gaussian_filter(rng.normal(size=(S, S)), 1.1, mode="wrap")
col = tone[ID] * (0.92 + 0.10 * np.clip(speck * 2.2, -1, 1))[..., None] * (0.90 + 0.2 * blot)[..., None]
dust = np.clip((n[..., 2] - 0.6) * 1.2, 0, 1)[..., None] * 0.22
col = col * (1 - dust) + np.array([0.52, 0.46, 0.38]) * dust
col *= (0.22 + 0.78 * occ)[..., None]
out = os.path.join(ROOT, "assets/textures/ballast")
os.makedirs(out, exist_ok=True)
Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(out + "/albedo.jpg", quality=90)
hh = np.clip((Z - np.percentile(Z, 0.5)) / (np.percentile(Z, 99.8) - np.percentile(Z, 0.5)), 0, 1)
D = np.stack([n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, hh], -1)
Image.fromarray((np.clip(D, 0, 1) * 255).astype(np.uint8)).save(out + "/detail.png")
Image.fromarray((np.clip(np.tile(col, (1, 1, 1)), 0, 1) * 255).astype(np.uint8)).save("/tmp/T_ballast.png")
print("ballast", [os.path.getsize(out + "/" + f) // 1024 for f in ("albedo.jpg", "detail.png")], "KB, mean", col.mean((0, 1)))
