# build_casino_textures - D-216 every picture of the Golden Loper Casino, drawn here from scratch (CC0, ours): carpet, wallpaper, pressed-tin
# ceiling, stained-glass light panels, the sky in the dome, the neon gallop frames, slot machine art (6 machines), the Wheel of Misfortune, posters.
# Usage: python3 build_casino_textures.py <assets/casino dir> [name ...]. Depends on: numpy, scipy, Pillow, pronghorn_shape.py, assets/fonts.
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pronghorn_shape as ps
OUT = sys.argv[1]; ONLY = sys.argv[2:]
FONTS = os.path.join(OUT, "..", "fonts")
rng = np.random.default_rng(216)
def font(n, s): return ImageFont.truetype(os.path.join(FONTS, n + ".ttf"), int(s))
def save(a, name, q=None):
    im = a if isinstance(a, Image.Image) else Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    im.save(os.path.join(OUT, name)); print(name, im.size)
def loper(pose, w, h, fit=0.9):
    """boolean side view of the pronghorn filling w x h"""
    P = ps.parts(pose); lo = np.min([np.minimum(a, b) - max(x, y) for a, b, x, y, _ in P], 0); hi = np.max([np.maximum(a, b) + max(x, y) for a, b, x, y, _ in P], 0)
    s = min(w / (hi[0] - lo[0]), h / (hi[1] - lo[1])) * fit
    return ps.silhouette(pose, w, h, s, w / 2 - (lo[0] + hi[0]) / 2 * s, h / 2 + (lo[1] + hi[1]) / 2 * s) * s   # px
def aa(d, w=1.0): return np.clip(0.5 - d / w, 0, 1)
def mix(a, b, m): return a * (1 - m[..., None]) + np.asarray(b) * m[..., None]
def seam_noise(n, sig, seed=0):
    r = np.random.default_rng(seed).normal(0, 1, (n, n)); g = gaussian_filter(r, sig, mode="wrap"); return g / g.std()
def normal_from(h, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * 0.5 + 0.5

def wheat(dr, x, y, ang, L, col, w):
    """an ear of bluestem / wheat on a stalk"""
    c, s = np.cos(ang), np.sin(ang)
    dr.line([(x, y), (x + c * L, y + s * L)], fill=col, width=max(1, int(w)))
    for i in range(7):
        t = 0.5 + i * 0.075; px, py = x + c * L * t, y + s * L * t; l = L * 0.13
        for sd in (-1, 1):
            a = ang + sd * 0.55; dr.line([(px, py), (px + np.cos(a) * l, py + np.sin(a) * l)], fill=col, width=max(1, int(w * 1.7)))

def carpet():
    N = 1024; S = 2048
    im = Image.new("RGB", (S, S), (54, 10, 26)); d = ImageDraw.Draw(im)
    gold, teal, orange, cream, navy = (201, 140, 44), (16, 84, 88), (196, 72, 26), (226, 196, 132), (22, 18, 48)
    def wrap(fn, cx, cy):
        for ox in (-S, 0, S):
            for oy in (-S, 0, S): fn(cx + ox, cy + oy)
    def fan(cx, cy):   # big half-lapped scallops: a prairie sunrise
        for r, c in ((700, gold), (680, (92, 18, 34)), (560, orange), (546, (70, 12, 30)), (430, gold), (418, navy)):
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c)
        for i in range(48):
            a = i * np.pi / 24; r0, r1 = 440, 670 if i % 2 else 545
            d.line([(cx + np.cos(a) * r0, cy + np.sin(a) * r0), (cx + np.cos(a) * r1, cy + np.sin(a) * r1)], fill=gold if i % 2 else cream, width=9 if i % 2 else 5)
    wrap(fan, 0, 0); wrap(fan, S // 2, S // 2)
    def med(cx, cy):
        for i in range(16):
            wheat(d, cx, cy, i * np.pi / 8 + 0.2, 405, (150, 100, 36) if i % 2 else teal, 7)
        d.ellipse([cx - 262, cy - 262, cx + 262, cy + 262], fill=gold); d.ellipse([cx - 246, cy - 246, cx + 246, cy + 246], fill=teal)
        d.ellipse([cx - 226, cy - 226, cx + 226, cy + 226], outline=cream, width=5)
    wrap(med, 0, 0); wrap(med, S // 2, S // 2)
    def dots(cx, cy):
        for r, c in ((92, gold), (78, navy), (56, orange), (26, cream)):
            d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=c)
    wrap(dots, S // 2, 0); wrap(dots, 0, S // 2)
    a = np.asarray(im).astype(float) / 255
    for k, (cx, cy) in enumerate(((0, 0), (S // 2, S // 2))):
        L = loper(ps.LEAP if k == 0 else ps.GALLOP[4], 400, 400, 0.96)
        m = np.zeros((S, S)); m[S // 2 - 200:S // 2 + 200, S // 2 - 200:S // 2 + 200] = aa(L, 2)
        if k: m = m[:, ::-1]
        m = np.roll(m, (cy - S // 2, cx - S // 2), (0, 1)); a = mix(a, np.array([236, 184, 74]) / 255, m)
    a = a.reshape(N, 2, N, 2, 3).mean((1, 3))
    tuft = 0.86 + 0.14 * np.sin(np.mgrid[0:N, 0:N][1] * np.pi / 2) * np.sin(np.mgrid[0:N, 0:N][0] * np.pi / 2) + seam_noise(N, 0.7, 1) * 0.07
    a = a * tuft[..., None] * (1 + 0.05 * seam_noise(N, 40, 2))[..., None]
    save(a, "carpet.png")

def wallpaper():
    N = 1024; h = np.zeros((N, N))
    L = aa(loper(ps.LEAP, 400, 330), 3)
    def put(m, cx, cy, flip):
        x = m[:, ::-1] if flip else m; hh, ww = x.shape
        t = np.zeros((N, N)); t[N // 2 - hh // 2:N // 2 - hh // 2 + hh, N // 2 - ww // 2:N // 2 - ww // 2 + ww] = x
        return np.roll(t, (cy - N // 2, cx - N // 2), (0, 1))
    im = Image.new("L", (N * 2, N * 2), 0); d = ImageDraw.Draw(im)
    for cx, cy in ((512, 1024), (1536, 0), (1536, 2048)):
        for i in range(-5, 6): wheat(d, cx, cy + 470, -np.pi / 2 + i * 0.2, 560 - abs(i) * 52, 255, 9)
        for s in (-1, 1):
            pts = [(cx + s * (430 * np.sin(t) ** 1.0) * (0.55 + 0.45 * np.cos(t * 0.5)), cy + 480 - t / np.pi * 1000) for t in np.linspace(0, np.pi, 60)]
            d.line(pts, fill=255, width=13, joint="curve"); d.line([(x + s * 34, y) for x, y in pts], fill=170, width=6)
        d.ellipse([cx - 34, cy + 440, cx + 34, cy + 508], fill=255)
    h = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255
    for cx, cy in ((256, 400), (768, 912)): h = np.maximum(h, put(L, cx, cy - 40, cx > 500))
    base = np.array([92, 12, 24]) / 255; pat = np.array([196, 134, 52]) / 255
    a = np.tile(base, (N, N, 1)) * (1 + 0.05 * seam_noise(N, 1.0, 3) + 0.05 * seam_noise(N, 60, 4))[..., None]
    a = a * (1 - 0.12 * ((np.mgrid[0:N, 0:N][1] // 64) % 2))[..., None]
    a = mix(a, pat, h * 0.8)
    save(a, "wallpaper.png")
    orm = np.stack([np.ones((N, N)), 0.82 - 0.42 * h, h * 0.75], -1); save(np.asarray(Image.fromarray((orm * 255).astype(np.uint8)).resize((512, 512))).astype(float) / 255, "wallpaper_orm.png")

def tin():
    N = 512; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1
    r = np.hypot(x, y); a = np.arctan2(y, x); e = np.maximum(abs(x), abs(y))
    h = np.clip((1 - e) * 14, 0, 1) * 0.35 + np.exp(-((e - 0.80) / 0.025) ** 2) * 0.25
    h += np.exp(-((r - 0.62) / 0.03) ** 2) * 0.4 + (r < 0.58) * (0.35 + 0.35 * np.abs(np.cos(a * 8)) * np.clip((0.58 - r) * 5, 0, 1)) + np.clip((0.16 - r) * 8, 0, 1) * 0.6
    c = np.hypot(abs(x) - 0.80, abs(y) - 0.80); h += np.clip((0.10 - c) * 12, 0, 1) * 0.5
    h = gaussian_filter(h, 1.3, mode="wrap")
    save(normal_from(h, 5.0), "tin_normal.png")
    rust = np.clip(seam_noise(N, 26, 8) * 0.5 - 0.35, 0, 1); a = np.array([0.36, 0.22, 0.11]) * (0.55 + 0.6 * h[..., None]); save(mix(a, [0.10, 0.06, 0.05], rust * 0.8), "tin_albedo.png")

def glass():
    W, H = 2048, 512; ya, xa = np.mgrid[0:H, 0:W].astype(float)
    cx, cy = W / 2, H * 0.98; an = np.arctan2(cy - ya, xa - cx); r = np.hypot(xa - cx, (ya - cy))
    k = np.floor(an / np.pi * 26).astype(int); band = np.floor(r / 105).astype(int)
    pal = np.array([[255, 196, 60], [255, 140, 26], [240, 92, 24], [255, 220, 120], [210, 50, 26], [120, 24, 50], [40, 60, 120], [20, 100, 120]]) / 255.
    idx = np.clip(band // 1 - 1 + (k % 2), 0, 7); a = pal[idx] * (0.8 + 0.25 * np.random.default_rng(5).random(4096)[(k * 37 + band * 11) % 4096])[..., None]
    lead = np.minimum(np.abs((an / np.pi * 26) % 1 - 0.5) * -1 + 0.5, 1) * r * np.pi / 26
    line = aa(lead - 4, 2) + aa(np.minimum(r % 105, 105 - r % 105) - 3.5, 2)
    hills = H * 0.80 - 40 * np.sin(xa / W * 9 + 1) - 16 * np.sin(xa / W * 23); hh = ya > hills
    g = np.where((np.floor((xa + ya * 0.6) / 70) % 2)[..., None] > 0, [0.62, 0.42, 0.08], [0.80, 0.60, 0.16]); a = np.where(hh[..., None], g, a)
    line = np.where(hh, aa(np.minimum((xa + ya * 0.6) % 70, 70 - (xa + ya * 0.6) % 70) - 2.5, 2), line); line = np.maximum(line, aa(np.abs(ya - hills) - 5, 2))
    a = mix(a, [0.02, 0.015, 0.01], np.clip(line, 0, 1))
    for i, p in enumerate((ps.GALLOP[4], ps.GALLOP[0], ps.GALLOP[2], ps.GALLOP[5])):
        L = loper(p, 420, 330); X = 130 + i * 480 + (i % 2) * 40; Y = 120
        s = a[Y:Y + 330, X:X + 420]; s[:] = mix(mix(s, [0.02, 0.015, 0.01], aa(L - 7, 2)), [1.0, 0.86, 0.42], aa(L, 2))
    a *= (0.9 + 0.1 * gaussian_filter(rng.normal(0, 1, (H, W)), 6) * 6)[..., None]
    a[:14] = a[-14:] = [0.02, 0.015, 0.01]; save(a, "stained_glass.png")

def dome():
    N = 1024; y, x = np.mgrid[0:N, 0:N] / N * 2 - 1; r = np.hypot(x, y)
    a = np.array([0.010, 0.018, 0.07]) * (1.2 - r)[..., None] + np.array([0.55, 0.20, 0.05]) * (np.clip((r - 0.62) / 0.4, 0, 1) ** 2)[..., None] + np.array([0.10, 0.03, 0.12]) * np.exp(-((r - 0.62) / 0.2) ** 2)[..., None]
    milky = np.exp(-((x * 0.8 + y * 0.6 + 0.12 * np.sin(y * 4)) / 0.16) ** 2); nz = gaussian_filter(rng.normal(0, 1, (N, N)), 14); nz /= nz.std()
    a += (np.clip(milky * (0.55 + 0.35 * nz), 0, 1) * np.clip(1.1 - r, 0, 1))[..., None] * np.array([0.10, 0.12, 0.20])
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for i in range(1500):
        px, py = rng.random(2) * N; b = rng.random() ** 6; s = 0.5 + b * 2.2; c = int(90 + 165 * rng.random()); d.ellipse([px - s, py - s, px + s, py + s], fill=(c, c, int(min(255, c * 1.1))))
    L = loper(ps.LEAP, 560, 560); e = np.abs(L); m = np.zeros((N, N)); m[232:792, 232:792] = aa(e - 1.2, 2); a = np.asarray(im).astype(float) / 255
    a = mix(a, [0.45, 0.62, 0.95], m * 0.55); im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for A, B, ra, rb, t in ps.parts(ps.LEAP):
        if t in ("leg", "horn", "nose") and A[2] >= 0:
            s = 560 / 1.8 * 0.93; px, py = 512 + (B[0] + 0.05) * s, 512 - (B[1] - 0.06) * s; d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(255, 244, 214))
    save(im, "dome_sky.png")

def neon():
    F = 256; H = 192; o = np.zeros((H, F * 8, 3))
    for i, p in enumerate(ps.GALLOP):
        d = ps.silhouette(p, F, H, 104, 122, 98); o[:, i * F:(i + 1) * F, 0] = np.clip(1 - np.abs(d + 0.012) / 0.12, 0, 1); o[:, i * F:(i + 1) * F, 1] = aa(d * 104, 1.5)
        k = [q for q in ps.parts(p) if q[4] in ("horn", "eye")]; ys, xs = np.mgrid[0:H, 0:F]; P = np.stack([(xs - 122) / 104, (98 - ys) / 104, np.zeros_like(xs, float)], -1)
        dh = np.min([ps.sdf(P, a * [1, 1, 0], b * [1, 1, 0], 0, 0) for a, b, _, _, _ in k], 0); o[:, i * F:(i + 1) * F, 2] = np.clip(1 - dh / 0.12, 0, 1)
    save(o, "neon_gallop.png")

THEMES = [("loper7s", "LOPER 7s", "rye", (12, 26, 92), (4, 8, 34), (255, 200, 60), (255, 240, 200)), ("stampede", "STAMPEDE", "alfa_slab", (190, 60, 10), (60, 8, 10), (255, 214, 70), (255, 250, 230)),
    ("crane_season", "Crane Season", "lobster", (240, 120, 60), (60, 26, 90), (255, 236, 200), (255, 180, 90)), ("twister", "TWISTER", "staatliches", (10, 90, 96), (8, 12, 34), (150, 255, 220), (255, 90, 160)),
    ("corn_cash", "CORN CA$H", "lilita", (26, 110, 30), (6, 34, 16), (255, 224, 60), (255, 250, 200)), ("hwy30", "HIGHWAY 30", "righteous", (120, 16, 96), (18, 6, 50), (90, 230, 255), (255, 120, 220))]

def theme_bg(W, H, c0, c1, rays, horizon):
    y, x = np.mgrid[0:H, 0:W].astype(float); a = np.array(c1) + (np.array(c0) - np.array(c1)) * np.clip(y / H * 1.3, 0, 1)[..., None]
    an = np.arctan2(horizon - y, x - W / 2); rr = (np.sin(an * rays) > 0) * np.clip(1 - np.hypot(x - W / 2, y - horizon) / W, 0, 1); return np.clip(a / 255 * (1 + 0.75 * rr[..., None]), 0, 1)

def text(d, xy, s, f, fill, stroke, sw, anchor="mm"):
    d.text((xy[0] + sw, xy[1] + sw * 1.4), s, font=f, fill=(0, 0, 0), stroke_width=sw, stroke_fill=(0, 0, 0), anchor=anchor); d.text(xy, s, font=f, fill=fill, stroke_width=sw, stroke_fill=stroke, anchor=anchor)

def fit(name, s, w, h):
    z = h
    while z > 8 and (font(name, z).getlength(s) > w): z -= 4
    return font(name, z)

def art(key, W, H, big):
    """a scene for machine `key`; big = the topper (with the name), else the belly glass"""
    _, title, fn, c0, c1, hi, lo_ = next(t for t in THEMES if t[0] == key)
    a = theme_bg(W, H, c0, c1, 14, H * 0.8); r = np.random.default_rng(len(key) + big)
    def stamp(pose, x, y, w, h, col, flip=False, rim=None):
        nonlocal a
        L = loper(pose, w, h, 0.96); L = L[:, ::-1] if flip else L
        x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, W), min(y + h, H); q = L[y0 - y:y1 - y, x0 - x:x1 - x]; s = a[y0:y1, x0:x1]
        if rim: s[:] = mix(s, np.array(rim) / 255, aa(np.abs(q) - W / 170, 2))
        s[:] = mix(s, np.array(col) / 255, aa(q, 2))
    def pil(fn2):
        nonlocal a
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); fn2(ImageDraw.Draw(im)); a = np.asarray(im).astype(float) / 255
    u = W / 512
    if key == "loper7s":
        if big: stamp(ps.LEAP, int(-20 * u), int(6 * u), int(230 * u), int(230 * u), (240, 178, 60), rim=(255, 244, 200))
        else:
            for i, s in enumerate("777"): pil(lambda d: text(d, (W * (0.2 + i * 0.3), H * 0.52), s, font("rye", 210 * u), (226, 30, 24), (255, 214, 80), int(7 * u)))
    elif key == "stampede":
        for i in range(5 if big else 9): stamp(ps.GALLOP[i % 8], int((i * (118 if big else 62) - 60) * u), int((96 if big else 30 + (i % 3) * 44) * u), int(170 * u), int(130 * u), (40, 10, 6) if (i % 2) else (92, 26, 8), rim=(255, 170, 50) if not big or i == 4 else None)
        pil(lambda d: [d.ellipse([x - s, y - s, x + s, y + s], fill=(220, 130, 60)) for x, y, s in zip(r.random(60) * W, H * (0.86 + 0.12 * r.random(60)), r.random(60) * 5 * u + 1)])
    elif key == "crane_season":
        def cr(d):
            d.ellipse([W * 0.62, H * 0.15, W * 0.62 + 150 * u, H * 0.15 + 150 * u], fill=(255, 226, 150))
            for i in range(7 if big else 12):
                x, y, s = r.random() * W, H * (0.12 + 0.6 * r.random()), (24 + 26 * r.random()) * u; k = 0.3 + 0.5 * r.random(); c = (44, 26, 50)
                d.line([(x - s, y - s * k), (x - s * 0.35, y - s * 0.1), (x, y), (x + s * 0.35, y - s * 0.1), (x + s, y - s * k)], fill=c, width=int(6 * u)); d.line([(x - s * 0.75, y + s * 0.16), (x, y), (x + s * 0.8, y - s * 0.02)], fill=c, width=int(4 * u)); d.ellipse([x + s * 0.76, y - s * 0.09, x + s * 0.88, y + s * 0.03], fill=(210, 40, 30))
            for i in range(9): d.rectangle([0, H * (0.84 + i * 0.02), W, H * (0.85 + i * 0.02)], fill=(110 + i * 8, 60 + i * 4, 90))
        pil(cr)
    elif key == "twister":
        def tw(d):
            for i in range(60):
                t = i / 60; w = (150 * (1 - t) ** 1.6 + 7) * u; x = W * (0.24 if big else 0.5) + np.sin(t * 7) * 24 * u; y = H * (0.02 + 0.9 * t); d.ellipse([x - w, y - 5 * u, x + w, y + 6 * u], fill=(int(70 + 120 * (i % 4 == 0)), int(150 + 60 * (i % 3 == 0)), 160))
            for i in range(16):
                x, y = r.random() * W, H * r.random(); s = 13 * u; d.ellipse([x - s, y - s, x + s, y + s], fill=(236, 190, 60), outline=(110, 70, 10), width=int(3 * u))
        pil(tw)
    elif key == "corn_cash":
        def co(d):
            for i in range(4 if big else 6):
                cx = W * (0.09 + i * (0.27 if big else 0.165)); cy = H * 0.52; L = 100 * u; w = 30 * u
                for j in range(13):
                    yy = cy - L + j * 2 * L / 13; ww = w * np.sqrt(max(0.05, 1 - ((j - 6) / 7.4) ** 2))
                    for k in range(4): xx = cx - ww + (k + 0.5) * ww / 2; d.ellipse([xx - ww * 0.26, yy, xx + ww * 0.26, yy + 14 * u], fill=(255, 206 + (j * k) % 40, 40), outline=(180, 110, 10))
                for sd in (-1, 1): d.polygon([(cx, cy + L * 1.15), (cx + sd * w * 1.9, cy - L * 0.25), (cx + sd * w * 0.9, cy + L * 0.5)], fill=(60, 160, 40), outline=(14, 60, 14))
        pil(co)
    else:
        def hw(d):
            for i in range(14): y = H * (0.62 + 0.38 * (i / 14) ** 2); d.line([(0, y), (W, y)], fill=(255, 70, 200), width=int(2 * u) + 1)
            for i in range(-9, 10): d.line([(W / 2 + i * 14 * u, H * 0.62), (W / 2 + i * 90 * u, H)], fill=(255, 70, 200), width=int(2 * u) + 1)
            d.polygon([(W * 0.485, H * 0.62), (W * 0.515, H * 0.62), (W * 0.68, H), (W * 0.32, H)], fill=(16, 10, 30)); d.pieslice([W / 2 - 110 * u, H * 0.62 - 110 * u, W / 2 + 110 * u, H * 0.62 + 110 * u], 180, 360, fill=(255, 190, 70))
            for i in range(5): d.rectangle([W / 2 - 112 * u, H * 0.62 - (14 + i * 18) * u, W / 2 + 112 * u, H * 0.62 - (10 + i * 18 - i) * u], fill=(70, 12, 80))
        pil(hw)
    if big:
        side = key in ("loper7s", "twister"); f = fit(fn, title, W * (0.60 if side else 0.92), 118 * u)
        pil(lambda d: text(d, (W * (0.67 if side else 0.5), H * 0.46), title, f, hi, tuple(int(v * 0.45) for v in c1), int(8 * u)))
        jack = {"loper7s": "PAYS IN PEACHES", "stampede": "RUN WITH IT", "crane_season": "THEY COME BACK EVERY YEAR", "twister": "TAKES THE LOT", "corn_cash": "AIN'T STALKING ANYBODY", "hwy30": "NO EXITS"}[key]
        pil(lambda d: text(d, (W * (0.67 if side else 0.5), H * 0.82), jack, fit("bebas", jack, W * 0.55, 34 * u), (255, 255, 255), (0, 0, 0), int(3 * u)))
    return a

def slots():
    W, H = 512, 640; o = np.zeros((H * 2, W * 3, 3))
    for i, t in enumerate(THEMES):
        c = np.zeros((H, W, 3)); c[0:256] = art(t[0], W, 256, True); c[256:512] = art(t[0], W, 256, False)
        im = Image.fromarray((c * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
        d.rectangle([0, 512, W, 576], fill=(14, 12, 16)); d.rectangle([0, 576, W, 640], fill=tuple(int(v * 0.35) for v in t[3]))   # button deck; win meter plate
        for k, (s, cc) in enumerate((("HELP", (70, 130, 220)), ("BET 1", (240, 170, 40)), ("LUCK", (60, 180, 80)), ("SPIN", (226, 40, 30)))):
            x = 14 + k * 112; w = 100 if k < 3 else 148; d.rounded_rectangle([x, 520, x + w, 568], 14, fill=tuple(int(v * 0.6) for v in cc), outline=(230, 225, 210), width=3); d.rounded_rectangle([x + 6, 524, x + w - 6, 548], 9, fill=tuple(min(255, int(v * 1.1) + 20) for v in cc)); d.text((x + w / 2, 545), s, font=font("bebas", 32), fill=(20, 10, 6), anchor="mm")
        for k, (s, v) in enumerate((("CREDIT", "0042"), ("BET", "1"), ("WINNER PAID", "0007"))):
            x = 20 + k * 166; d.rounded_rectangle([x, 584, x + 140, 634], 6, fill=(20, 4, 4)); d.text((x + 70, 596), s, font=font("oswald", 14), fill=(240, 220, 180), anchor="mm"); d.text((x + 70, 617), v, font=font("anton", 26), fill=(255, 60, 30), anchor="mm")
        o[(i // 3) * H:(i // 3 + 1) * H, (i % 3) * W:(i % 3 + 1) * W] = np.asarray(im) / 255.
    save(o, "slot_art.png")

def wheel():
    S = 2048; im = Image.new("RGB", (S, S), (20, 10, 8)); d = ImageDraw.Draw(im); c = S / 2
    names = ["2 CAPS", "BEANS", "NOTHING", "5 CAPS", "WARM BEER", "REGRET", "10 CAPS", "ONE SOCK", "TAXES", "2 CAPS", "RAW POTATO", "A HUG", "5 CAPS", "NOTHING", "BANDAGE", "TETANUS", "THE GOAT", "2 CAPS", "NOTHING", "SOUP?"]
    pal = [(150, 20, 24), (222, 160, 50), (18, 74, 80), (232, 214, 170), (24, 20, 52)]; n = len(names)
    for i in range(n):
        d.pieslice([24, 24, S - 24, S - 24], i * 360 / n - 90, (i + 1) * 360 / n - 90, fill=pal[i % 5], outline=(40, 22, 6), width=10)
    for i, s in enumerate(names):
        f = fit("rye", s, 560, 96); t = Image.new("RGBA", (1000, 130), (0, 0, 0, 0)); ImageDraw.Draw(t).text((980, 65), s, font=f, fill=(24, 10, 6) if i % 5 in (1, 3) else (255, 226, 160), anchor="rm")
        a = (i + 0.5) * 360 / n - 90; full = Image.new("RGBA", (S, S), (0, 0, 0, 0)); full.paste(t, (int(c) - 60, int(c) - 65)); full = full.rotate(-a, center=(c, c), resample=Image.BICUBIC); im.paste(full, (0, 0), full)
    d.ellipse([c - 290, c - 290, c + 290, c + 290], fill=(214, 156, 56)); d.ellipse([c - 262, c - 262, c + 262, c + 262], fill=(80, 10, 18)); a = np.asarray(im).astype(float) / 255
    L = loper(ps.LEAP, 460, 460); q = a[int(c) - 230:int(c) + 230, int(c) - 230:int(c) + 230]; q[:] = mix(q, [0.95, 0.72, 0.28], aa(L, 3)); im = Image.fromarray((a * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS); save(im, "wheel_of_misfortune.png")

def posters():
    W, H = 512, 768; o = Image.new("RGB", (W * 4, H))
    def base(c0, c1): return Image.fromarray((theme_bg(W, H, c0, c1, 12, H * 0.62) * 255).astype(np.uint8))
    A = [("loper", "THE GOLDEN\nLOPER", "EST. 1961\nSTILL OPEN. SOMEHOW.", (222, 150, 50), (110, 20, 24), "rye"), ("run", "LOOSE SLOTS\nTIGHT RATIONS", "BUFFET CLOSED\nUNTIL FURTHER CORN", (30, 120, 120), (10, 24, 50), "righteous"),
         ("piano", "TONIGHT\nTHE PIANO", "NOBODY PLAYS IT.\nNOBODY ASKS.", (120, 40, 110), (24, 8, 40), "lobster"), ("rules", "HOUSE RULES", "1. NO GUNS AT THE TABLES\n2. NO BITING\n3. BITTEN? CASH OUT FIRST\n4. DEALER STANDS ON 17\n5. DEALER RUNS ON GROANS\n6. TIP YOUR SERVER\n7. THE GOAT IS NOT A CHIP", (90, 60, 26), (46, 28, 12), "alfa_slab")]
    for i, (k, t, s, c0, c1, fn) in enumerate(A):
        im = base(c0, c1); a = np.asarray(im).astype(float) / 255
        if k != "rules":
            L = loper(ps.LEAP if k == "loper" else ps.GALLOP[3 if k == "run" else 0], 470, 360); s_ = a[230:590, 21:491]; s_[:] = mix(mix(s_, [0.1, 0.03, 0.02], aa(np.roll(L, (9, 7), (0, 1)), 3) * 0.7), [1.0, 0.80, 0.36], aa(L, 2))
        if k != "rules": a[590:] *= np.linspace(0.75, 0.22, H - 590)[:, None, None]
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); ls = t.split("\n")
        for j, l in enumerate(ls): text(d, (W / 2, 78 + j * 88), l, fit(fn, l, W * 0.88, 84), (255, 232, 176), (40, 10, 8), 4)
        sl = s.split("\n"); y0 = 620 if k != "rules" else 210; st = 52 if k != "rules" else 72
        for j, l in enumerate(sl): d.text((W / 2 if k != "rules" else 40, y0 + j * st), l, font=fit("oswald" if k == "rules" else "bebas", l, W * 0.86, 40), fill=(250, 232, 190), anchor="mm" if k != "rules" else "lm")
        d.rectangle([10, 10, W - 11, H - 11], outline=(230, 180, 90), width=5); o.paste(im, (i * W, 0))
    a = np.asarray(o).astype(float) / 255; n = gaussian_filter(rng.normal(0, 1, (H, W * 4)), 12); a *= (0.92 + 0.08 * n / n.std())[..., None]; save(a, "posters.png")

def walnut():
    N = 512; y, x = np.mgrid[0:N, 0:N] / N
    w = seam_noise(N, 30, 21) * 0.05; g = np.sin((x + w) * 2 * np.pi * 9) * 0.5 + 0.5; f = gaussian_filter(rng.normal(0, 1, (N, N)), (22, 0.8), mode="wrap"); f /= f.std()
    a = mix(np.tile([0.20, 0.085, 0.035], (N, N, 1)), [0.36, 0.17, 0.07], np.clip(g ** 2 * 0.6 + f * 0.13 + 0.2, 0, 1)); save(a, "walnut.png")

def tufted():
    N = 512; y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi
    u, v = (x + y), (x - y); h = np.sqrt(np.abs(np.sin(u) * np.sin(v)) + 1e-4); b = np.zeros((N, N))
    for i in range(3):
        for j in range(3):
            for o in (0, 0.5):
                cx, cy = (i + o) * N / 2, (j + o) * N / 2
                b = np.maximum(b, np.clip(1 - np.hypot(np.mgrid[0:N, 0:N][1] - cx, np.mgrid[0:N, 0:N][0] - cy) / 11, 0, 1))
    save(normal_from(gaussian_filter(h, 2, mode="wrap") * 1.0 + b * 0.35, 9.0), "tufted_normal.png")

def polaroids():
    W, H = 256, 256; o = Image.new("RGB", (W * 6, H * 4), (58, 34, 20)); d0 = ImageDraw.Draw(o); r = np.random.default_rng(42)
    for i in range(900): x, y = r.random(2) * [W * 6, H * 4]; d0.point((x, y), fill=(84, 52, 32))
    win = ["DARLA + GOAT", "Earl, once", "Big Ruth", "3 Lopers!!", "Not Dave", "The Twins", "40 caps!", "Nana Jo", "Slim", "Won a boat", "Cleaned us out", "Ask her how"]
    ban = ["DAVE", "Dave again", "counts out loud", "bit a dealer", "is a zombie", "Dave (wig)", "ate the dice", "no pants", "magnets", "his dog", "sang", "DAVE'S MOM"]
    skin = [(226, 180, 146), (196, 142, 104), (142, 94, 62), (98, 64, 44), (238, 200, 170), (130, 150, 100)]; hair = [(40, 26, 18), (90, 56, 28), (170, 150, 130), (150, 60, 24), (20, 18, 20), (200, 170, 90)]
    for n, cap in enumerate(win + ban):
        im = Image.new("RGB", (400, 440), (232, 226, 210)); d = ImageDraw.Draw(im); bad = n >= 12
        bg = [(120, 30, 34), (30, 74, 84), (150, 96, 40), (60, 40, 80)][r.integers(4)]; d.rectangle([24, 24, 376, 340], fill=bg)
        for k in range(14): x, y = 24 + r.random() * 350, 24 + r.random() * 200; q = 4 + r.random() * 16; d.ellipse([x - q, y - q, x + q, y + q], fill=tuple(int(min(255, v * 1.6 + 30)) for v in bg))
        cx, cy = 200 + int(r.integers(-20, 20)), 185; sk = skin[4 + 1 if cap == "is a zombie" else r.integers(5)]; hc = hair[r.integers(6)]; cl = [(40, 50, 80), (120, 40, 30), (70, 80, 50), (180, 160, 120), (30, 30, 34)][r.integers(5)]
        if cap != "his dog":
            d.ellipse([cx - 120, 262, cx + 120, 470], fill=cl); d.rectangle([24, 341, 376, 440], fill=(232, 226, 210)); d.rectangle([cx - 26, 235, cx + 26, 285], fill=tuple(int(v * .85) for v in sk))
            if r.random() < 0.5: d.ellipse([cx - 84, cy - 92, cx + 84, cy + 110], fill=hc)
            d.ellipse([cx - 62, cy - 78, cx + 62, cy + 76], fill=sk)
            k = r.integers(4)
            if k == 0: d.ellipse([cx - 110, cy - 72, cx + 110, cy - 38], fill=(110, 78, 40)); d.rounded_rectangle([cx - 58, cy - 128, cx + 58, cy - 50], 22, fill=(120, 86, 46))
            elif k == 1: d.pieslice([cx - 68, cy - 88, cx + 68, cy + 30], 180, 360, fill=(170, 40, 30)); d.rectangle([cx - 20, cy - 32, cx + 100, cy - 24], fill=(150, 30, 24))
            else: d.pieslice([cx - 68, cy - 88, cx + 68, cy + 40], 180, 360, fill=hc)
            for s in (-1, 1): d.ellipse([cx + s * 25 - 7, cy - 10, cx + s * 25 + 7, cy + 4], fill=(20, 16, 14)); d.line([(cx + s * 14, cy - 22), (cx + s * 38, cy - 24)], fill=hc, width=5)
            if r.random() < 0.35: d.pieslice([cx - 52, cy + 4, cx + 52, cy + 96], 0, 180, fill=hc)
            d.arc([cx - 26, cy + (16 if not bad else 34), cx + 26, cy + (46 if not bad else 64)], 10 if not bad else 190, 170 if not bad else 350, fill=(110, 30, 26), width=6); d.line([(cx, cy), (cx - 6, cy + 20)], fill=tuple(int(v * .7) for v in sk), width=4)
        else:
            d.ellipse([110, 110, 290, 300], fill=(150, 104, 60)); d.ellipse([84, 90, 150, 220], fill=(96, 62, 34)); d.ellipse([250, 90, 316, 220], fill=(96, 62, 34)); d.ellipse([155, 210, 245, 290], fill=(210, 180, 140)); d.ellipse([180, 210, 220, 240], fill=(16, 14, 14)); d.ellipse([148, 165, 172, 189], fill=(16, 14, 14)); d.ellipse([228, 165, 252, 189], fill=(16, 14, 14))
        if bad: d.line([(40, 40), (360, 325)], fill=(210, 20, 16), width=16); d.line([(360, 40), (40, 325)], fill=(210, 20, 16), width=16)
        a = np.asarray(im).astype(float); a[24:340, 24:376] = a[24:340, 24:376] * [1.0, 0.94, 0.78] * 0.9 + 10; im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); d.text((200, 388), cap, font=fit("marker", cap, 350, 50), fill=(30, 26, 60), anchor="mm")
        t = im.convert("RGBA").resize((200, 220), Image.LANCZOS).rotate(float(r.uniform(-7, 7)), expand=True, resample=Image.BICUBIC); x = (n % 6) * W + (W - t.width) // 2; y = (n // 6) * H + (H - t.height) // 2 + 4
        sh = Image.new("RGBA", t.size, (0, 0, 0, 150)); o.paste((20, 10, 6), (x + 5, y + 7), Image.merge("RGBA", t.split()).split()[3].point(lambda v: v // 2)); o.paste(t, (x, y), t); d0.ellipse([x + t.width / 2 - 5, y + 4, x + t.width / 2 + 5, y + 14], fill=(200, 30, 24))
    save(o, "polaroids.png")

def rug():
    N = 512; S = 1024; im = Image.new("RGB", (S, S), (14, 38, 30)); d = ImageDraw.Draw(im); g, l = (176, 128, 52), (24, 62, 46)
    for ox in (-S, 0, S):
        for oy in (-S, 0, S):
            for cx, cy in ((0, 0), (512, 512)):
                x, y = cx + ox, cy + oy
                d.polygon([(x, y - 500), (x + 500, y), (x, y + 500), (x - 500, y)], fill=l if cx else (12, 32, 27), outline=g); d.polygon([(x, y - 440), (x + 440, y), (x, y + 440), (x - 440, y)], outline=g)
                for i in range(8): wheat(d, x, y, i * np.pi / 4 + np.pi / 8, 260, g, 6)
                d.ellipse([x - 60, y - 60, x + 60, y + 60], fill=g); d.ellipse([x - 44, y - 44, x + 44, y + 44], fill=(90, 16, 24))
    a = np.asarray(im.resize((N, N), Image.LANCZOS)).astype(float) / 255; save(a * (1 + 0.08 * seam_noise(N, 0.7, 31))[..., None], "rug.png")

ALL = dict(polaroids=polaroids, rug=rug, walnut=walnut, tufted=tufted, carpet=carpet, wallpaper=wallpaper, tin=tin, glass=glass, dome=dome, neon=neon, slots=slots, wheel=wheel, posters=posters)
for k in (ONLY or ALL): ALL[k]()
