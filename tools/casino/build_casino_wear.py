# build_casino_wear - D-217 the two pictures of the Golden Loper's light wear, drawn here from scratch (CC0, ours):
# wear_mask.png  1024, tiles (1.6 m): R fine scratches, G streaky scuffs, B chip noise, A leather craze lines (shaders/casino_worn.gdshader)
# wear_marks.png 2048, 4 x 4 cells of marks with alpha (tools/landmarks/casino/wear.gd CELLS): cracks, water stain, drips, tape, heel marks, torn paper ...
# Usage: python3 build_casino_wear.py <assets/casino dir>. Depends on: numpy, scipy, Pillow.
import sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree
OUT = sys.argv[1]
R = np.random.default_rng(217)
def u8(a): return (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
def noise(n, sig, seed, wrap=True):
    g = gaussian_filter(np.random.default_rng(seed).normal(0, 1, (n, n)), sig, mode="wrap" if wrap else "reflect"); return g / g.std()
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def mask():
    N = 1024
    S = N * 2; im = Image.new("L", (S, S), 0); d = ImageDraw.Draw(im)
    for i in range(420):   # scratches: short, nearly straight, most of them faint
        x, y = R.uniform(0, S, 2); a = R.normal(0, 0.9) + (0 if R.random() < 0.7 else 1.57); L = R.exponential(150) + 30; c = R.normal(0, 0.15); v = int(255 * R.uniform(0.15, 1) ** 1.6)
        p = [(x + np.cos(a + c * t) * L * t, y + np.sin(a + c * t) * L * t) for t in np.linspace(0, 1, 8)]
        for ox in (-S, 0, S):
            for oy in (-S, 0, S): d.line([(q[0] + ox, q[1] + oy) for q in p], fill=v, width=2)
    r = np.asarray(im).astype(float).reshape(N, 2, N, 2).mean((1, 3)) / 255 * 1.6
    g = gaussian_filter(np.random.default_rng(2).normal(0, 1, (N, N)), (2.2, 26), mode="wrap"); g /= g.std()
    g = 0.5 + 0.16 * (g * 0.65 + noise(N, 30, 3) * 0.8)
    b = 0.5 + 0.17 * (noise(N, 2.2, 4) * 0.6 + noise(N, 9, 5) * 0.7 + noise(N, 40, 6) * 0.5)
    pts = R.uniform(0, N, (1500, 2)); t = cKDTree(np.concatenate([pts + (i * N, j * N) for i in (-1, 0, 1) for j in (-1, 0, 1)]))
    yy, xx = np.mgrid[0:N, 0:N]; w = 5.0
    q = np.stack([yy + noise(N, 5, 7) * w, xx + noise(N, 5, 8) * w], -1).reshape(-1, 2)
    dd, _ = t.query(q, k=2); a = (1 - ss(0.2, 1.7, dd[:, 1] - dd[:, 0])).reshape(N, N) * ss(-0.2, 0.9, noise(N, 24, 9))
    Image.fromarray(np.stack([u8(r), u8(g), u8(b), u8(a)], -1), "RGBA").save(os.path.join(OUT, "wear_mask.png"))

C = 512
yy, xx = np.mgrid[0:C, 0:C].astype(float); X = (xx + 0.5) / C * 2 - 1; Y = (yy + 0.5) / C * 2 - 1
RIM = ss(1.0, 0.86, np.maximum(abs(X), abs(Y)))
def cell(rgb, a): return np.dstack([np.broadcast_to(np.asarray(rgb, float), (C, C, 3)) if np.ndim(rgb) == 1 else rgb, np.clip(a, 0, 1) * RIM])
def crack(seed, start, ang, forks):
    r = np.random.default_rng(seed); S = C * 3; im = Image.new("L", (S, S), 0); d = ImageDraw.Draw(im)
    def go(x, y, a, L, w, dep):
        a0 = a
        while L > 0:
            st = r.uniform(10, 34); a = a0 + r.normal(0, 0.5); nx, ny = x + np.cos(a) * st, y + np.sin(a) * st
            d.line([(x, y), (nx, ny)], fill=255, width=max(1, int(round(w)))); x, y = nx, ny; L -= st; w = max(1.0, w * 0.985)
            if dep < 2 and r.random() < forks: go(x, y, a0 + r.choice([-1, 1]) * r.uniform(0.5, 1.1), L * r.uniform(0.2, 0.55), w * 0.7, dep + 1)
    go(start[0] * S, start[1] * S, ang, S * 0.95, 5.5, 0)
    m = np.asarray(im).astype(float).reshape(C, 3, C, 3).mean((1, 3)) / 255
    lit = np.roll(m, (1, 1), (0, 1)) * (1 - m)     # a hair of light on the lower lip
    col = np.where((lit > m)[..., None], np.array([0.62, 0.54, 0.44]), np.array([0.07, 0.045, 0.035])); return cell(col, np.maximum(m * 0.85, lit * 0.3))
def blob(seed, rough, r0=0.62):
    th = np.arctan2(Y, X); r = np.hypot(X, Y); e = r0 + rough * noise(C, 34, seed, False) + rough * 0.35 * noise(C, 9, seed + 1, False); return r - e
def stain_ceiling():
    a = np.zeros((C, C)); col = np.array([0.30, 0.17, 0.07])
    for s, r0, k in ((11, 0.60, 1.0), (13, 0.42, 0.7)):
        b = blob(s, 0.055, r0); a = np.maximum(a, (np.exp(-(b / 0.022) ** 2) * 0.55 + (b < 0) * (0.16 + 0.10 * ss(-0.3, 0, b))) * k)
    return cell(col, gaussian_filter(a, 1.2))
def drips():
    a = np.zeros((C, C)); r = np.random.default_rng(21)
    for i in range(26):
        x = r.uniform(-0.85, 0.85); L = r.uniform(0.3, 1.75); w = r.uniform(0.008, 0.035); wob = 0.01 * noise(C, 60, 100 + i, False)
        a = np.maximum(a, np.exp(-((X - x + wob) / w) ** 2) * ss(-1.0 + L, -1.0 + L * 0.25, Y) * r.uniform(0.15, 0.5))
    return cell([0.12, 0.075, 0.05], a * ss(-1.0, -0.9, Y) * (0.8 + 0.15 * noise(C, 8, 22, False)))
def tape_strip(cx, cy, ang, L, W, seed):
    u = (X - cx) * np.cos(ang) + (Y - cy) * np.sin(ang); v = -(X - cx) * np.sin(ang) + (Y - cy) * np.cos(ang)
    tear = 0.018 * noise(C, 3, seed, False); inside = ss(0.006, -0.006, np.maximum(abs(u + tear) - L, abs(v) - W))
    weave = 0.03 * np.sin(u * C * 0.55) + 0.02 * np.sin(v * C * 0.55); crease = 0.05 * noise(C, (2, 14) if abs(np.cos(ang)) > 0.7 else (14, 2), seed + 1, False)
    edge = ss(W * 0.80, W, abs(v)); return inside, 0.34 + weave + crease - edge * 0.12 + 0.05 * noise(C, 40, seed + 2, False)
def tape(strips, tint=(1.0, 0.97, 0.90)):
    a = np.zeros((C, C)); c = np.zeros((C, C))
    for i, s in enumerate(strips):
        m, v = tape_strip(*s, 31 + i * 5); sh = gaussian_filter(m, 3); c = c * (1 - sh * 0.4); c = c * (1 - m) + v * m; a = np.maximum(a, m)
    return cell(np.clip(c, 0, 1)[..., None] * np.array(tint), a)
def heels():
    S = C * 2; im = Image.new("L", (S, S), 0); d = ImageDraw.Draw(im); r = np.random.default_rng(41)
    for i in range(22):
        x, y = r.uniform(0.1, 0.9, 2) * S; y = S * (0.98 - 0.75 * r.random() ** 1.7); L = r.uniform(30, 190); a = r.normal(0, 0.35); w = r.uniform(3, 13); v = int(r.uniform(90, 235)); k = r.normal(0, 0.9)
        d.line([(x + np.cos(a + k * t) * L * t, y + np.sin(a + k * t) * L * t) for t in np.linspace(0, 1, 9)], fill=v, width=int(w))
    m = np.asarray(im).astype(float).reshape(C, 2, C, 2).mean((1, 3)) / 255; m = gaussian_filter(m, (0.8, 2.5)) * np.clip(0.6 + 0.5 * noise(C, (1.2, 5), 42, False), 0, 1)
    return cell([0.045, 0.035, 0.035], m * 0.85)
def bare():       # a strip of wall where the paper let go: open at the top (the cornice), ragged at the sides and the foot
    e = np.maximum(abs(X) - 0.66, Y - 0.62) + 0.035 * noise(C, 26, 46, False) + 0.012 * noise(C, 5, 47, False)
    col = np.array([0.47, 0.40, 0.31]) * (1 + 0.035 * noise(C, 60, 48, False) + 0.015 * noise(C, 2, 49, False))[..., None]; l = ss(-0.05, -0.02, e)[..., None]
    return np.dstack([col * (1 - l) + np.array([0.66, 0.57, 0.44]) * l, ss(0.008, -0.008, e)])
def paper_back():
    c = np.array([0.52, 0.44, 0.33]) * (1 + 0.05 * noise(C, (30, 3), 51, False) + 0.05 * noise(C, 50, 52, False))[..., None]; return np.dstack([c, np.ones((C, C))])
def dust(): return cell([0.34, 0.28, 0.21], np.clip(ss(1.0, 0.1, np.hypot(X, Y)) * (0.30 + 0.09 * noise(C, 3, 61, False) + 0.10 * noise(C, 30, 62, False)), 0, 1))
def burn():
    r = np.hypot(X * 1.0, Y * 1.7) + 0.05 * noise(C, 12, 71, False); return cell(np.where((r < 0.36)[..., None], np.array([0.012, 0.010, 0.010]), np.array([0.13, 0.065, 0.025])), np.where(r < 0.36, 0.95, 0.8 * ss(0.72, 0.36, r)))
def residue():
    inside = ss(0.01, -0.01, np.maximum(abs(X) - 0.6, abs(Y) - 0.42) + 0.02 * noise(C, 6, 81, False)); return cell([0.55, 0.47, 0.34], inside * np.clip(0.16 + 0.22 * noise(C, 7, 82, False), 0, 0.6))
def spill():
    b = blob(91, 0.10, 0.55); return cell([0.035, 0.014, 0.012], gaussian_filter(np.exp(-(b / 0.03) ** 2) * 0.35 + (b < 0) * 0.42, 2.5))
def rub(): return cell([0.62, 0.45, 0.30], np.clip(ss(1.0, 0.2, np.hypot(X, Y * 1.1)) * (0.16 + 0.16 * noise(C, (2, 12), 95, False)), 0, 1))
def chips():
    n = noise(C, 6, 97, False) * 0.6 + noise(C, 26, 98, False) * 0.8; f = ss(1.0, 0.2, np.hypot(X, Y)); a = ss(1.25, 1.32, n + f * 0.9 - 0.25)
    sh = np.roll(a, (3, 3), (0, 1)) * (1 - a) * 0.4; return cell(np.where((sh > a)[..., None], np.array([0.05, 0.03, 0.02]), np.array([0.62, 0.52, 0.40]) * (1 + 0.06 * noise(C, 3, 99, False))[..., None]), np.maximum(a, sh))

mask()
cells = [crack(3, (0.06, 0.10), 0.72, 0.11), crack(8, (0.5, 0.02), 1.55, 0.09), stain_ceiling(), drips(),
         tape([(0, 0, 0.04, 0.80, 0.24)]), tape([(0, 0.02, 0.7, 0.74, 0.17), (0.02, 0, -0.75, 0.72, 0.17)]), heels(), bare(),
         paper_back(), dust(), burn(), residue(), spill(), rub(), chips(), tape([(0, -0.28, 0.05, 0.78, 0.17), (0.03, 0.10, -0.04, 0.74, 0.17), (-0.02, 0.45, 0.03, 0.66, 0.17)])]
at = np.concatenate([np.concatenate(cells[i * 4:i * 4 + 4], 1) for i in range(4)], 0)
Image.fromarray(u8(at), "RGBA").save(os.path.join(OUT, "wear_marks.png"))
if len(sys.argv) > 2:
    bg = Image.new("RGBA", (2048, 2048), (110, 70, 55, 255)); bg.alpha_composite(Image.fromarray(u8(at), "RGBA")); bg.convert("RGB").resize((1024, 1024)).save(sys.argv[2])
    m = np.asarray(Image.open(os.path.join(OUT, "wear_mask.png"))); Image.fromarray(np.concatenate([m[:512, :512, i] for i in range(4)], 1)).save(sys.argv[2] + ".mask.png")
