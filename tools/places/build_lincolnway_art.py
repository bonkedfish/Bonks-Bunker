#!/usr/bin/env python3
"""build_lincolnway_art.py - D-227: the pictures of West Lincolnway Park and its futsal arena, all made here (no outside pictures):
  assets/textures/w_turf/{albedo,normal,arm}.jpg   one tile (1.2 m) of old artificial grass: flattened blades, rubber crumbs, sand
  assets/lincolnway/arena.png + data/landmarks/lincolnway/prints.json   one sheet with see-through edges: worn lines, seams, mud, bald spots, leaves,
     painted advertising, tags, chalk scores, banners, the notice boards of the park; prints.json = name -> [u, v, w, h, width / height]
Run: python3 tools/places/build_lincolnway_art.py [turf] [sheet]. Depends on: numpy, scipy, Pillow, assets/fonts."""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as nd

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
R = np.random.default_rng(227)
F = lambda name, size: ImageFont.truetype("assets/fonts/%s.ttf" % name, size)


def noise(h, w, cell, octaves=4, wrap=False, rng=R):
    """soft noise 0..1"""
    out = np.zeros((h, w)); amp = 1.0; tot = 0.0
    for o in range(octaves):
        c = max(2.0, cell / 2 ** o); gh, gw = max(2, int(round(h / c))), max(2, int(round(w / c)))
        g = rng.random((gh, gw))
        if wrap:
            g = np.pad(g, 2, mode="wrap"); z = nd.zoom(g, ((h * (gh + 4) / gh) / (gh + 4), (w * (gw + 4) / gw) / (gw + 4)), order=3)
            a, b = int(2 * h / gh), int(2 * w / gw); z = z[a:a + h, b:b + w]
        else:
            z = nd.zoom(np.pad(g, 1, mode="edge"), (h / (gh) , w / (gw)), order=3)[int(h / gh):int(h / gh) + h, int(w / gw):int(w / gw) + w]
        out += amp * z[:h, :w]; tot += amp; amp *= 0.55
    out /= tot; lo, hi = np.percentile(out, [1, 99]); return np.clip((out - lo) / (hi - lo), 0, 1)


def turf():
    n = 1024; H = np.zeros((n, n)); C = np.zeros((n, n, 3)); base = np.array([0.20, 0.21, 0.16]); C[:] = base * 0.42
    lay = noise(n, n, 300, 3, True); ang0 = noise(n, n, 420, 2, True) * 2.2 + 0.4  # which way the pile was trodden down
    for i in range(52000):
        x, y = R.integers(0, n, 2); l = int(R.uniform(14, 38)); a = ang0[y, x] + R.normal(0, 0.42) + (math.pi if R.random() < 0.12 else 0)
        t = np.arange(l); bend = R.normal(0, 0.010)
        xs = (x + np.cos(a + bend * t) * t); ys = (y + np.sin(a + bend * t) * t)
        z = 0.25 + 0.75 * (i / 52000.0) + 0.12 * R.random(); s = 0.55 + 0.75 * t / l
        g = R.uniform(0.72, 1.22); col = np.array([0.92, 1.04, 0.70]) * g
        if R.random() < 0.10: col = np.array([1.22, 1.15, 0.88]) * g   # bleached
        for d in (0, 1):
            xi = np.round(xs + d).astype(int) % n; yi = np.round(ys).astype(int) % n
            H[yi, xi] = z * s; C[yi, xi] = (col[None, :] * (0.26 * s[:, None] + 0.10)) * (1.0 if d == 0 else 0.82)
    cr = R.random((n, n)) > 0.985; cr = nd.binary_dilation(cr) & (H < 0.62); C[cr] = [0.045, 0.045, 0.045]
    sand = (R.random((n, n)) > 0.975) & (H < 0.7) & (lay > 0.45); C[sand] = [0.46, 0.41, 0.32]
    C *= (0.86 + 0.28 * noise(n, n, 200, 3, True))[..., None]
    H = nd.gaussian_filter(H, 0.8, mode="wrap"); gx = np.roll(H, -1, 1) - np.roll(H, 1, 1); gy = np.roll(H, -1, 0) - np.roll(H, 1, 0)
    N = np.dstack([-gx * 2.4, gy * 2.4, np.ones_like(H)]); N /= np.linalg.norm(N, axis=2, keepdims=True)
    ao = np.clip(0.35 + 0.8 * nd.gaussian_filter(H, 2, mode="wrap"), 0, 1)
    d = "assets/textures/w_turf"; os.makedirs(d, exist_ok=True)
    srgb = np.clip(C, 0, 1) ** (1 / 2.2)
    Image.fromarray((srgb * 255).astype(np.uint8)).save(d + "/albedo.jpg", quality=90)
    Image.fromarray(((N * 0.5 + 0.5) * 255).astype(np.uint8)).save(d + "/normal.jpg", quality=90)
    Image.fromarray((np.dstack([ao, 0.90 + 0.08 * R.random((n, n)), np.zeros((n, n))]) * 255).astype(np.uint8)).save(d + "/arm.jpg", quality=88)
    print("turf: linear mean", C.mean(axis=(0, 1)))


# --- the sheet ---------------------------------------------------------------------------------------------------
W, HT = 2048, 3584
sheet = Image.new("RGBA", (W, HT), (0, 0, 0, 0)); rects = {}


def put(name, x, y, im):
    im = im.convert("RGBA"); sheet.paste(im, (x, y)); rects[name] = [round((x + 1) / W, 5), round((y + 1) / HT, 5), round((im.width - 2) / W, 5), round((im.height - 2) / HT, 5), round(im.width / im.height, 4)]


def rgba(rgb, a):
    rgb = np.asarray(rgb, float)
    if rgb.ndim == 1: rgb = np.broadcast_to(rgb, a.shape + (3,))
    return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255).astype(np.uint8), "RGBA")


def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def line_strip(wear):  # 1024 x 48 for 3 m x 0.14 m: paint on turf, rubbed away in lengths, its edge frayed
    h, w = 48, 1024; v = np.abs((np.arange(h) + .5) / h - .5)[:, None] * 2
    fray = noise(h, w, 9, 2, True); gone = noise(h, w, 170, 3, True); fine = noise(h, w, 5, 2, True)
    a = ss(0.98, 0.62, v + fray * 0.34 - 0.10) * (0.98 - 0.12 * fine)
    a = a * (1 - ss(1 - wear, 1 - wear + 0.34, gone * 0.75 + fine * 0.25))
    c = np.array([0.93, 0.92, 0.86]) * (0.86 + 0.16 * noise(h, w, 60, 3, True))[..., None]
    return rgba(c, a)


def seam():
    h, w = 24, 1024; v = np.abs((np.arange(h) + .5) / h - .5)[:, None] * 2; wob = noise(h, w, 120, 3, True)
    a = ss(0.55, 0.05, v + (wob - .5) * .6) * (0.35 + 0.6 * wob); return rgba(np.array([0.05, 0.05, 0.045]), a)


def mud(kind, n=448):
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1; r = np.hypot(x, y); b = noise(n, n, 150, 5); f = noise(n, n, 26, 4); g = noise(n, n, 6, 2)
    if kind == "bald":    # the pile is worn off: backing cloth and dust
        a = ss(0.98, 0.30, r + (b - .5) * 0.95 + (f - .5) * .25) * (0.35 + 0.65 * ss(0.25, 0.62, f * .6 + g * .4)); weave = 0.9 + 0.1 * np.sin(np.arange(n) * 1.6)[None, :] * np.sin(np.arange(n) * 1.6)[:, None]
        c = np.array([0.42, 0.37, 0.29]) * ((0.72 + 0.4 * b) * weave)[..., None]
    elif kind == "mud":
        a = ss(0.95, 0.35, r + (b - .5) * 1.1) * (0.62 + 0.38 * f); c = np.array([0.20, 0.145, 0.095]) * (0.65 + 0.6 * f + 0.25 * g)[..., None]
    elif kind == "stain":
        rim = np.exp(-((r + (b - .5) * .7 - 0.62) / 0.06) ** 2); a = np.clip(ss(0.72, 0.5, r + (b - .5) * .7) * 0.30 + rim * 0.42, 0, 1); c = np.array([0.12, 0.11, 0.07]) * (0.8 + .4 * f)[..., None]
    else:                # leaves blown into a corner
        im = Image.new("RGBA", (n, n), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        for i in range(520):
            t = R.random() ** 0.65; q = R.random() * math.tau; px, py = n / 2 + math.cos(q) * t * n * .47, n / 2 + math.sin(q) * t * n * .47; l = R.uniform(7, 15); an = R.random() * math.tau
            col = [(122, 78, 34), (150, 104, 44), (96, 62, 34), (138, 118, 62), (84, 74, 40), (164, 86, 30)][R.integers(6)]; k = R.uniform(.6, 1.05)
            pts = [(px + math.cos(an) * l * u - math.sin(an) * l * v2, py + math.sin(an) * l * u + math.cos(an) * l * v2) for u, v2 in ((-1, 0), (-.4, .42), (.3, .34), (1, 0), (.3, -.36), (-.4, -.42))]
            d.polygon([(a + 2, b2 + 3) for a, b2 in pts], fill=(10, 9, 6, 120)); d.polygon(pts, fill=tuple(int(v * k) for v in col) + (255,))
            d.line([pts[0], pts[3]], fill=tuple(int(v * k * .7) for v in col) + (255,), width=1)
        return im
    return rgba(c, a * ss(0.99, 0.80, np.maximum(np.abs(x), np.abs(y))))


def weathered(im, strength=1.0, seed=0, flake=0.35):
    """paint on a board after some winters: sun-bleached, streaked, flaked off in places (alpha)"""
    g = np.random.default_rng(seed + 9); a = np.asarray(im.convert("RGBA")).astype(float) / 255; h, w = a.shape[:2]
    b = noise(h, w, w * .30, 4, False, g); f = noise(h, w, 26, 4, False, g); st = nd.gaussian_filter1d(noise(h, w, 18, 3, False, g), h * .18, axis=0); st = (st - st.min()) / (np.ptp(st) + 1e-6)
    grey = a[..., :3].mean(axis=2, keepdims=True); c = a[..., :3] * (1 - .30 * strength * b[..., None]) + (grey * .5 + .30) * (.30 * strength * b[..., None])
    c *= 1 - (0.34 * strength * ss(.55, .95, st) * np.linspace(1, .5, h)[:, None])[..., None]
    foot = np.linspace(0, 1, h)[:, None] ** 5 * (0.5 + .5 * f); c = c * (1 - .55 * strength * foot[..., None]) + np.array([.16, .12, .08]) * (.55 * strength * foot[..., None])
    al = a[..., 3] * (1 - ss(1 - flake * strength, 1 - flake * strength + .06, f * .72 + b * .28)); return Image.fromarray((np.clip(np.dstack([c, al]), 0, 1) * 255).astype(np.uint8), "RGBA")


def centred(d, box, text, font, fill, dy=0):
    x0, y0, x1, y1 = box; b = d.textbbox((0, 0), text, font=font); d.text(((x0 + x1 - b[2] - b[0]) / 2, (y0 + y1 - b[3] - b[1]) / 2 + dy), text, font=font, fill=fill)


def fit(text, name, size, width):
    while size > 8 and ImageDraw.Draw(Image.new("L", (4, 4))).textlength(text, font=F(name, size)) > width: size -= 2
    return F(name, size)


def ad(text, sub, bg, ink, seed, font="oswald"):
    im = Image.new("RGBA", (1020, 252), bg + (255,)); d = ImageDraw.Draw(im); d.rectangle((9, 9, 1010, 242), outline=ink + (255,), width=5)
    centred(d, (30, 18, 990, 168), text, fit(text, font, 128, 940), ink + (255,)); centred(d, (30, 172, 990, 236), sub, fit(sub, "roboto_condensed", 50, 930), ink + (235,)); return weathered(im, 1.0, seed, .30)


def brush(text, col, size, w, h, seed, font="marker", drips=True, tilt=0, lost=.86):
    """spray can or brush: soft, a bit uneven, with runs"""
    im = Image.new("RGBA", (w, h), col + (0,)); d = ImageDraw.Draw(im); L = text.split("\n"); f = fit(max(L, key=len), font, size, w - 64); lh = f.size * 1.08; y = (h - lh * len(L)) / 2
    for t in L:
        centred(d, (0, y, w, y + lh), t, f, col + (255,)); y += lh
    if drips:
        g = np.random.default_rng(seed); A = np.asarray(im)[..., 3]; ys, xs = np.nonzero(A > 200)
        for i in g.integers(0, len(xs), 9): d.line((xs[i], ys[i], xs[i], min(h - 6, ys[i] + int(g.uniform(18, 70)))), fill=col + (200,), width=int(g.integers(2, 5)))
    im = im.rotate(tilt, Image.BICUBIC, fillcolor=col + (0,)).filter(ImageFilter.GaussianBlur(1.1)); a = np.asarray(im).astype(float) / 255; n2 = noise(h, w, 34, 4, False, np.random.default_rng(seed)); a = a.copy()
    a[..., 3] *= 0.62 + .38 * ss(.15, .5, n2); a[..., 3] *= 1 - ss(lost, lost + .08, n2); return Image.fromarray((a * 255).astype(np.uint8), "RGBA")


def paper(w, h, tone, seed):
    g = np.random.default_rng(seed); b = noise(h, w, w * .4, 4, False, g); f = noise(h, w, 20, 3, False, g); c = np.array(tone) / 255 * (0.80 + .22 * b + .08 * f)[..., None]
    y, x = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(x, w - x) / w, np.minimum(y, h - y) / h); c *= (1 - .35 * ss(.07, 0, e + (b - .5) * .05))[..., None]; return rgba(c, np.ones((h, w)))


def board(w, h, tone, lines, seed, flake=0.0):  # lines = [(text, font, size, colour, y 0..1)]
    im = paper(w, h, tone, seed); d = ImageDraw.Draw(im)
    for t, f, s, c, y in lines: centred(d, (20, y * h - 60, w - 20, y * h + 60), t, fit(t, f, s, w - 60), c + (255,))
    return weathered(im, .5, seed, flake)


def make_sheet():
    y = 0
    for i, w in enumerate((0.22, 0.42, 0.66, 0.30)): put("line_%d" % i, (i % 2) * 1024, y + (i // 2) * 52, line_strip(w))
    y = 104; put("seam_0", 0, y, seam()); put("seam_1", 1024, y, seam()); y = 132
    for i, k in enumerate(("bald", "mud", "stain", "leaves")): put(k, i * 512 + 32, y, mud(k))
    y = 588
    ads = [("GOLDEN LOPER CASINO", "the house wins. the house is open.", (72, 22, 26), (226, 184, 92)), ("CHILLERS HQ", "we were here first", (34, 66, 74), (214, 224, 206)),
           ("BIG APPLE FUN CENTER", "shoes: one size left", (150, 40, 34), (238, 226, 200)), ("COPPERFIELDS", "cold ones, mostly", (38, 50, 34), (208, 150, 84)),
           ("BONK BUILDS IT", "if it falls down, he builds it again", (196, 150, 44), (34, 28, 24)), ("THIS SPACE FOR RENT", "since the day it happened", (206, 200, 184), (52, 50, 48))]
    for i, (a, b, bg, ink) in enumerate(ads): put("ad_%d" % i, (i % 2) * 1024 + 2, y + (i // 2) * 256, ad(a, b, bg, ink, 40 + i))
    y = 1360
    tags = [("NO REF\nNO MERCY", (176, 40, 32)), ("CAGE RULES", (224, 210, 176)), ("LAPLATTE\nFC", (40, 92, 150)), ("GARY WAS\nOFFSIDE", (206, 140, 40)), ("RAILROAD ST\n4 EVER", (70, 120, 70)), ("NOT A SHOT\nOFF THE POST", (36, 34, 34)),
            ("bring back\nthrow-ins", (150, 60, 130)), ("KTOWN", (190, 74, 30))]
    for i, (t, c) in enumerate(tags): put("tag_%d" % i, (i % 4) * 512, y + (i // 4) * 260, brush(t, c, 120, 508, 256, 60 + i, "marker", i % 3 != 1, [-4, 3, 2, -6, 5, -2, 7, -5][i]))
    y = 1884
    ch = ["BLUE ||||  RED |||\nloser fetches water", "ODDS 3:1\nno dogs, no grenades", "GAMES NIGHTLY\nwinner stays on", "WATER RIGHTS\nTHURS: best of 3"]
    for i, t in enumerate(ch): put("chalk_%d" % i, (i % 4) * 512, y, brush(t, (226, 224, 214), 74, 508, 200, 80 + i, "marker", False, [1, -2, 0, 2][i], .97))
    y = 2088
    ban = Image.new("RGBA", (2044, 252), (176, 168, 146, 255)); d = ImageDraw.Draw(ban); d.rectangle((0, 0, 2044, 20), fill=(40, 74, 58, 255)); d.rectangle((0, 232, 2044, 252), fill=(40, 74, 58, 255))
    centred(d, (0, 20, 2044, 232), "WEST LINCOLNWAY FUTSAL", F("oswald", 160), (34, 44, 40, 255)); b2 = weathered(ban, 1.3, 91, .10); put("banner_0", 2, y, b2)
    y = 2344
    ban = Image.new("RGBA", (1020, 220), (126, 44, 36, 255)); d = ImageDraw.Draw(ban); centred(d, (0, 0, 1020, 150), "3 v 3   4 MINUTES", F("bebas", 130), (226, 212, 180, 255)); centred(d, (0, 140, 1020, 214), "all disputes settled here", F("marker", 54), (226, 212, 180, 255)); put("banner_1", 2, y, weathered(ban, 1.3, 92, .12))
    ban = Image.new("RGBA", (1020, 220), (38, 62, 92, 255)); d = ImageDraw.Draw(ban); centred(d, (0, 0, 1020, 150), "THE LINCOLNWAY OPEN", F("bebas", 120), (222, 216, 196, 255)); centred(d, (0, 140, 1020, 214), "year 21 of the first tournament", F("marker", 54), (222, 216, 196, 255)); put("banner_2", 1026, y, weathered(ban, 1.3, 93, .12))
    y = 2568
    ink = (40, 34, 30); red = (150, 34, 26)
    br = paper(1020, 760, (214, 204, 178), 101); d = ImageDraw.Draw(br); centred(d, (0, 14, 1020, 110), "THE LINCOLNWAY OPEN", F("oswald", 72), ink + (255,)); centred(d, (0, 100, 1020, 150), "adult rec soccer, both fields, bring a chair", F("roboto_condensed", 34), ink + (255,))
    L = ["Grain Elevator Utd", "Highway 30 Rovers", "Tuesday Is Fine FC", "Dentists", "Union Pacific Utd", "The Bye", "Real Kearney", "Sod Farm SC"]; R2 = ["Hwy 30 Rovers", "Tuesday Is Fine", "Union Pacific", "Real Kearney"]
    for i, t in enumerate(L): yy = 190 + i * 66; d.text((40, yy), t, font=F("typewriter", 30), fill=ink + (255,)); d.line((36, yy + 42, 380, yy + 42), fill=ink + (255,), width=3)
    for i in range(4): a, b = 232 + i * 132, 298 + i * 132; d.line((380, a, 380, b), fill=ink + (255,), width=3); d.line((380, (a + b) / 2, 660, (a + b) / 2), fill=ink + (255,), width=3); d.text((394, (a + b) / 2 - 42), R2[i], font=F("marker", 32), fill=(30, 50, 110, 255))
    for i in range(2): a, b = 265 + i * 264, 397 + i * 264; d.line((660, a, 660, b), fill=ink + (255,), width=3); d.line((660, (a + b) / 2, 980, (a + b) / 2), fill=ink + (255,), width=3); d.text((672, (a + b) / 2 - 46), ["2 - 2, 61st min.", "1 - 1, half time"][i], font=F("marker", 34), fill=red + (255,))
    centred(d, (640, 690, 1010, 750), "to be continued", F("marker", 44), red + (255,)); put("bracket", 2, y, weathered(br, .7, 101, .04))
    put("rules", 1028, y, board(500, 760, (208, 200, 176), [("PARK RULES", "oswald", 84, ink, .09), ("Open sunrise to 11 pm", "roboto_condensed", 40, ink, .22), ("No glass containers", "roboto_condensed", 40, ink, .30), ("No golf", "roboto_condensed", 40, ink, .38), ("Leash your dog", "roboto_condensed", 40, ink, .46), ("Leash your neighbor", "marker", 40, red, .56), ("Fires: yes", "marker", 40, red, .65), ("Golf: ask the raiders", "marker", 40, red, .74), ("CITY OF KEARNEY PARKS", "oswald", 34, ink, .92)], 102))
    put("menu", 1534, y, board(510, 760, (34, 40, 36), [("CONCESSIONS", "bebas", 96, (226, 214, 176), .09), ("walking taco ..... 4", "marker", 42, (226, 214, 176), .22), ("nachos ......... 3", "marker", 42, (226, 214, 176), .30), ("ring candy ..... 1", "marker", 42, (226, 214, 176), .38), ("coffee ......... 1", "marker", 42, (226, 214, 176), .46), ("NEW: rat (large) 2 caps", "marker", 42, (236, 160, 70), .58), ("rat (honest) 1 cap", "marker", 42, (236, 160, 70), .66), ("nacho cheese: do not", "marker", 42, (236, 90, 70), .76), ("NO TABS. NO TIMEOUTS.", "bebas", 56, (226, 214, 176), .91)], 103))
    y = 3332
    put("arrow", 2, y, brush("FUTSAL  >>>", (206, 60, 34), 120, 760, 200, 111, "marker", True, 1, .97)); put("moved", 766, y, brush("GAME MOVED WEST\n30th Ave + the park", (222, 212, 184), 90, 760, 200, 112, "marker", True, -1, .97)); put("full", 1530, y, brush("LOT FULL\n(since then)", (222, 212, 184), 90, 512, 200, 113, "marker", True, 2, .97))
    a = np.asarray(sheet).copy(); mask = a[..., 3] == 0; idx = nd.distance_transform_edt(mask, return_distances=False, return_indices=True); a[..., :3] = a[idx[0], idx[1], :3]  # colour runs on under the clear parts: no dark fringes
    Image.fromarray(a, "RGBA").save("assets/lincolnway/arena.png"); json.dump({"note": "Made by tools/places/build_lincolnway_art.py (assets/lincolnway/arena.png): name -> [u, v, w, h, width / height].", "prints": rects}, open("data/landmarks/lincolnway/prints.json", "w"), indent=0)
    print("sheet", sheet.size, len(rects))


what = sys.argv[1:] or ["turf", "sheet"]
if "turf" in what: turf()
if "sheet" in what: make_sheet()
