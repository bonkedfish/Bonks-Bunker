#!/usr/bin/env python3
"""build_bar_textures.py - D-218 the pictures of the downtown bars, written to assets/bars/ (run from the project root).
penny (a floor of 1-cent coins), copper (hammered sheet with verdigris), herring (herringbone oak laid from the wood_floor photo), checker (dirty
black and cream tiles from the floor_tiles photo), art (24 posters, 6 x 4 cells), marks (16 stains, holes and scrawls with alpha, 4 x 4 cells).
Everything is drawn here or cut from our own CC0 photos; the names and jokes are ours. Depends on: Pillow, numpy, assets/fonts, assets/textures."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os, math
OUT = "assets/bars"; os.makedirs(OUT, exist_ok=True)
R = np.random.default_rng(218)
F = lambda n, s: ImageFont.truetype(f"assets/fonts/{n}.ttf", s)


def noise(n, cells, octaves=4, seed=0):
    """Tiling fractal noise 0..1."""
    r = np.random.default_rng(seed); out = np.zeros((n, n), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        c = cells * 2 ** o
        g = r.random((c, c), dtype=np.float32)
        p = np.arange(n) * c / n; i = p.astype(int); f = (p - i); f = f * f * (3 - 2 * f); j = (i + 1) % c
        a = g[np.ix_(i, i)] * (1 - f)[None] + g[np.ix_(i, j)] * f[None]
        b = g[np.ix_(j, i)] * (1 - f)[None] + g[np.ix_(j, j)] * f[None]
        out += (a * (1 - f)[:, None] + b * f[:, None]) * amp; tot += amp; amp *= 0.5
    out /= tot; return (out - out.min()) / (out.max() - out.min())


def normal(h, k):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8))


def save(name, a):
    (a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))).save(f"{OUT}/{name}.png")


def penny():
    n = 1024; cx, cy = 24, 28  # coins across / rows (rows sit in each other's gaps); one tile = 0.46 m
    col = np.zeros((n, n, 3), np.float32) + (26, 20, 16); h = np.zeros((n, n), np.float32)
    yy, xx = np.mgrid[0:n, 0:n]; sx = n / cx; sy = n / cy; rad = sx * 0.49
    tones = np.array([(150, 84, 48), (120, 66, 40), (92, 55, 36), (176, 104, 60), (70, 48, 36), (84, 104, 84), (196, 122, 72)], np.float32)
    for r in range(cy):
        for c in range(cx):
            px = (c + (0.5 if r % 2 else 0)) * sx + sx * .5; py = (r + .5) * sy
            x0, x1, y0, y1 = int(px - rad - 1), int(px + rad + 2), int(py - rad - 1), int(py + rad + 2)
            ix = np.arange(x0, x1) % n; iy = np.arange(y0, y1) % n
            gx, gy = np.meshgrid(np.arange(x0, x1) - px, np.arange(y0, y1) - py); d = np.hypot(gx, gy) / rad
            t = tones[R.choice(7, p=[.26, .24, .16, .12, .1, .06, .06])] * R.uniform(.85, 1.12)
            an = R.random() * 6.28; u = (gx * math.cos(an) + gy * math.sin(an)) / rad; v = (-gx * math.sin(an) + gy * math.cos(an)) / rad
            head = np.exp(-((u / .34) ** 2 + ((v + .08) / .5) ** 2) ** 2)          # a worn portrait blob: no real likeness
            rim = np.exp(-((d - .92) / .05) ** 2); m = d < 1
            hh = .45 + .3 * rim + .28 * head
            sub = np.ix_(iy, ix)
            cc = t * (0.78 + .3 * rim + .2 * head)[..., None]
            col[sub] = np.where(m[..., None], cc, col[sub]); h[sub] = np.where(m, hh, h[sub])
    g = noise(n, 6, 5, 3); grime = np.clip((g - .5) * 3, 0, 1)
    col = col * (1 - .45 * grime[..., None]) + np.array([30, 24, 18]) * .25 * grime[..., None]
    save("penny", col); normal(h * .8 + .1 * g, 3.0).save(f"{OUT}/penny_normal.png")


def copper():
    n = 1024; d = np.full((n, n), 9e9, np.float32); yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    h = np.zeros((n, n), np.float32)
    for i in range(900):  # hammer dents
        px, py = R.random(2) * n; r = R.uniform(18, 30); x0, x1, y0, y1 = int(px - r), int(px + r), int(py - r), int(py + r)
        gx, gy = np.meshgrid(np.arange(x0, x1) - px, np.arange(y0, y1) - py); q = np.clip(1 - (gx ** 2 + gy ** 2) / r ** 2, 0, 1)
        s = np.ix_(np.arange(y0, y1) % n, np.arange(x0, x1) % n); h[s] = np.minimum(h[s], -q * R.uniform(.5, 1)) 
    a = noise(n, 4, 5, 11); b = noise(n, 9, 5, 12); green = np.clip((a * .65 + b * .35 - .64) * 5, 0, 1); dark = np.clip((a * .7 + b * .3 - .36) * 1.5, 0, 1)
    base = np.array([186, 116, 80], np.float32); c = np.zeros((n, n, 3), np.float32) + base
    c = c * (1 - .34 * dark[..., None]) ; c = c * (1 - .6 * green[..., None]) + np.array([88, 138, 116]) * (.6 * green[..., None]) * (.75 + .4 * b[..., None])
    c *= (1 + .10 * h[..., None])
    save("copper", c); normal(h, 2.2).save(f"{OUT}/copper_normal.png")
    save("copper_orm", np.dstack([np.full((n, n), 255), 255 * np.clip(.30 + .18 * dark + .5 * green, 0, 1), 255 * (1 - .85 * green)]))


def herring():
    n = 1024; al = Image.open("assets/textures/wood_floor/albedo.jpg").convert("RGB").resize((2048, 2048)); src = np.asarray(al).astype(np.float32)
    W = 64; L = 256  # one plank 9 x 36 cm: 1024 px = 1.44 m
    out = np.zeros((n, n, 3), np.float32); h = np.zeros((n, n), np.float32); done = np.zeros((n, n), bool)
    def plank(x, y, w, hh, vert):
        s0 = R.integers(0, 2048 - L); row = R.integers(0, 14) * 146 + 14; p = src[row:row + W, s0:s0 + L]
        p = p * R.uniform(.72, 1.22) * np.array([R.uniform(.98, 1.08), 1, R.uniform(.88, 1)])
        e = np.ones((W, L), np.float32); e[:2] = 0; e[-2:] = 0; e[:, :2] = 0; e[:, -2:] = 0
        if vert: p = np.transpose(p, (1, 0, 2)); e = e.T
        s = np.ix_(np.arange(y, y + hh) % n, np.arange(x, x + w) % n)
        out[s] = p * (.35 + .65 * e[..., None]); h[s] = e * R.uniform(.8, 1); done[s] = True
    for x in range(n // W):  # the zigzag: along each diagonal 4 cells of a lying plank, then 4 of a standing one
        for y in range(n // W):
            q = (x - y) % 8
            if q == 0: plank(x * W, y * W, L, W, False)
            if q == 7: plank(x * W, y * W, W, L, True)
    c = out * np.array([1.62, 1.18, .82]); g = noise(n, 5, 5, 31); c *= (.82 + .3 * g[..., None])
    save("herring", c); normal(h + .12 * np.asarray(Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("L")) / 255, 1.6).save(f"{OUT}/herring_normal.png")
    print("herring uncovered", (~done).mean())


def checker():
    a = Image.open("assets/textures/floor_tiles/albedo.jpg").convert("RGB").resize((1024, 1024), Image.LANCZOS); x = np.asarray(a).astype(np.float32)
    l = x.mean(2); big = np.asarray(Image.fromarray(l.astype(np.uint8)).filter(ImageFilter.GaussianBlur(26))).astype(np.float32)
    p = np.arange(1024); X, Y = np.meshgrid(p // 256, (p - 184) // 256); t = ((X + Y) % 2).astype(np.float32)  # the photo's own grid
    if l[t > .5].mean() < l[t < .5].mean(): t = 1 - t
    t = t[..., None]
    g = noise(1024, 5, 5, 41)[..., None]; det = (l / np.maximum(big, 1))[..., None]
    c = (np.array([26, 25, 27]) * (1 - t) + np.array([205, 192, 160]) * t) * (det ** 1.3)
    c = c * (.72 + .4 * g) + np.array([60, 48, 32]) * .22 * np.clip((.5 - g) * 3, 0, 1)
    save("checker", c)


def text(d, xy, s, f, fill, anchor="mm", w=None, **k):
    if w:
        while d.multiline_textbbox((0, 0), s, font=f, **k)[2] > w and f.size > 8: f = f.font_variant(size=f.size - 2)
    d.multiline_text(xy, s, font=f, fill=fill, anchor=anchor, align="center", **k)


def art():
    CW, CH = 341, 512; at = Image.new("RGB", (2048, 2048), (90, 80, 66))
    def sheet(bg): return Image.new("RGB", (CW, CH), bg)
    def finish(i, im, wear=1.0):
        a = np.asarray(im).astype(np.float32); g = noise(512, 4, 5, 100 + i)[:CH, :CW]; b = noise(512, 9, 4, 200 + i)[:CH, :CW]
        yy, xx = np.mgrid[0:CH, 0:CW]; ed = np.minimum(np.minimum(xx, CW - xx), np.minimum(yy, CH - yy)) / 40
        k = np.clip(1 - ed, 0, 1) * .45 + np.clip((g - .55) * 2.5, 0, 1) * .4
        a = a * (1 - k[..., None] * wear) + a * np.array([.62, .50, .34]) * k[..., None] * wear
        a = a * (.90 + .14 * b[..., None])
        for f in (CW // 2, ) : a[:, f - 1:f + 1] *= .82; a[:, f + 1:f + 3] = a[:, f + 1:f + 3] * .7 + 255 * .2
        for f in (CH // 2, ) : a[f - 1:f + 1] *= .82; a[f + 1:f + 3] = a[f + 1:f + 3] * .7 + 255 * .2
        at.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), ((i % 6) * CW, (i // 6) * CH))
    c = CW // 2
    # --- Copperfields: fight bills
    im = sheet((222, 196, 146)); d = ImageDraw.Draw(im); d.rectangle((14, 14, CW - 15, CH - 15), outline=(120, 24, 16), width=5)
    text(d, (c, 48), "TONIGHT IN THE PIT", F("alfa_slab", 28), (120, 24, 16), w=290); text(d, (c, 128), "BIG\nDENNIS", F("anton", 66), (30, 22, 18), spacing=0); text(d, (c, 222), "vs.", F("lobster", 40), (120, 24, 16))
    text(d, (c, 318), "A SURPRISINGLY\nANGRY GOOSE", F("anton", 46), (30, 22, 18), w=300); d.line((40, 385, CW - 40, 385), fill=(120, 24, 16), width=4)
    text(d, (c, 432), "3 CAPS AT THE DOOR\nBRING YOUR OWN TEETH", F("staatliches", 26), (30, 22, 18)); finish(0, im)
    im = sheet((120, 26, 18)); d = ImageDraw.Draw(im)
    for r in range(18): d.polygon([(c, 230), (c + 500 * math.cos(r * math.pi / 9), 230 + 500 * math.sin(r * math.pi / 9)), (c + 500 * math.cos((r + .5) * math.pi / 9), 230 + 500 * math.sin((r + .5) * math.pi / 9))], fill=(150, 40, 24))
    d.ellipse((c - 95, 135, c + 95, 325), fill=(198, 112, 62)); p = [(c + 58 * math.sin(t * .32) * (1 - t / 60), 310 - t * 3.6) for t in range(46)]
    d.line(p, fill=(30, 18, 14), width=20, joint="curve"); d.ellipse((p[-1][0] - 16, p[-1][1] - 18, p[-1][0] + 16, p[-1][1] + 14), fill=(30, 18, 14))
    text(d, (c, 66), "COPPERHEAD", F("alfa_slab", 42), (238, 206, 150), w=310); text(d, (c, 382), "41 - 0", F("anton", 74), (238, 206, 150)); text(d, (c, 460), "the 0 is buried out back", F("lobster", 27), (238, 206, 150)); finish(1, im)
    im = sheet((214, 206, 186)); d = ImageDraw.Draw(im); text(d, (c, 70), "WANTED", F("rye", 62), (34, 28, 24), w=300); text(d, (c, 150), "ONE (1) REFEREE", F("alfa_slab", 30), (34, 28, 24), w=290)
    text(d, (c, 262), "The last one\nhad opinions.", F("marker", 34), (130, 24, 18)); text(d, (c, 390), "PAY: some\nHOURS: until\nDENTAL: ironic", F("typewriter", 24), (34, 28, 24)); finish(2, im)
    im = sheet((28, 32, 30)); d = ImageDraw.Draw(im); w = (222, 220, 206); text(d, (c, 44), "TALE OF THE TAPE", F("marker", 32), (232, 170, 110), w=300)
    for i, (l, m, r) in enumerate([("DENNIS", "", "GOOSE"), ("131 kg", "weight", "6 kg"), ("2.0 m", "reach", "beak"), ("9", "teeth", "none"), ("asleep", "mood", "ANGRY"), ("4 : 1", "odds", "1 : 4")]):
        y = 110 + i * 62; text(d, (72, y), l, F("marker", 25), w); text(d, (c, y), m, F("marker", 18), (150, 160, 150)); text(d, (CW - 72, y), r, F("marker", 25), w)
    text(d, (c, 484), "all bets final, so are most fights", F("marker", 17), w); finish(3, im, .3)
    im = sheet((206, 176, 120)); d = ImageDraw.Draw(im); text(d, (c, 50), "RULES OF THE PIT", F("rye", 34), (52, 26, 16), w=300)
    text(d, (c, 275), "1. No guns.\n2. Fine. One gun.\n3. The bell is not\n   a weapon.\n4. Losers mop.\n5. Winners also mop.\n6. Stools stay\n   OUTSIDE the ring.\n7. See rule 6, GARY.", F("typewriter", 25), (40, 26, 20), w=300, spacing=9); finish(4, im)
    im = sheet((232, 226, 210)); d = ImageDraw.Draw(im); text(d, (c, 70), "LOST TEETH", F("anton", 56), (30, 30, 34)); 
    for i in range(12):
        x = 60 + (i % 4) * 74; y = 160 + (i // 4) * 74; d.rounded_rectangle((x - 18, y - 22, x + 18, y + 8), 10, fill=(250, 244, 220), outline=(120, 110, 90), width=2); d.polygon([(x - 17, y), (x - 11, y + 26), (x - 3, y + 6), (x + 3, y + 6), (x + 11, y + 26), (x + 17, y)], fill=(250, 244, 220), outline=(120, 110, 90))
    text(d, (c, 425), "claim yours at the bar\n(bring proof of gap)", F("marker", 27), (120, 26, 20)); finish(5, im)
    # --- Brix
    im = sheet((236, 228, 206)); d = ImageDraw.Draw(im); d.rectangle((20, 20, CW - 21, CH - 21), outline=(96, 20, 36), width=3); d.rectangle((28, 28, CW - 29, CH - 29), outline=(168, 130, 60), width=2)
    text(d, (c, 80), "Chateau", F("playfair", 40), (96, 20, 36)); text(d, (c, 135), "PARKING LOT", F("playfair", 38), (96, 20, 36), w=280)
    d.rectangle((70, 190, CW - 70, 330), fill=(210, 196, 160)); 
    for i in range(6): d.line((84 + i * 32, 210, 70 + i * 32, 312), fill=(96, 20, 36), width=4)
    text(d, (c, 372), "2021", F("playfair", 50), (40, 30, 26)); text(d, (c, 440), "notes of tar, cherry\nand someone's truck", F("lobster", 24), (40, 30, 26)); finish(6, im)
    im = sheet((206, 200, 180)); d = ImageDraw.Draw(im); text(d, (c, 34), "RANGE CARD - WINDOW 2", F("typewriter", 21), (30, 30, 34), w=300); o = (c, 470)
    for i, m in enumerate((50, 100, 150, 200, 250)):
        r = 78 * (i + 1); d.arc((o[0] - r, o[1] - r, o[0] + r, o[1] + r), 205, 335, fill=(60, 60, 66), width=2); text(d, (o[0] + 8, o[1] - r - 10), str(m), F("typewriter", 14), (60, 60, 66))
    d.line((c - 26, 470, c - 60, 60), fill=(90, 90, 90), width=2); d.line((c + 26, 470, c + 60, 60), fill=(90, 90, 90), width=2)
    for x, y, s in ((74, 292, "red truck"), (258, 214, "bank clock\n(always 4:20)"), (92, 160, "mailbox = 140"), (250, 356, "Steve's hat"), (c, 98, "THE GOOSE")): text(d, (x, y), s, F("marker", 17), (150, 26, 20)); d.line((x - 7, y + 20, x + 7, y + 34), fill=(150, 26, 20), width=3); d.line((x + 7, y + 20, x - 7, y + 34), fill=(150, 26, 20), width=3)
    finish(7, im)
    def target(i, holes, note):
        im = sheet((218, 206, 178)); d = ImageDraw.Draw(im); k = (34, 32, 34); d.ellipse((c - 46, 60, c + 46, 170), fill=k); d.rounded_rectangle((c - 26, 150, c + 26, 200), 8, fill=k); d.rounded_rectangle((c - 118, 186, c + 118, 470), 60, fill=k); d.rectangle((c - 118, 300, c + 118, 470), fill=k)
        for r in (100, 74, 48, 22): d.ellipse((c - r, 310 - r, c + r, 310 + r), outline=(200, 190, 164), width=3)
        for _ in range(holes): x = c + R.normal(0, 62); y = 270 + R.normal(0, 90); d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(170, 156, 128)); d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(8, 6, 6))
        text(d, (c, 492), note, F("marker", 20), (150, 26, 20)); finish(i, im)
    target(8, 5, "wind. definitely the wind.")
    im = sheet((58, 74, 60)); d = ImageDraw.Draw(im); g = (226, 214, 176); d.rectangle((12, 12, CW - 13, CH - 13), outline=g, width=3); text(d, (c, 74), "COAT\nCHECK", F("playfair", 54), g, spacing=0)
    text(d, (c, 290), "one coat . . . . . 1 cap\none rifle . . . . 2 caps\none grenade . . 9 caps\n(pin must be IN)", F("typewriter", 22), g, w=296, spacing=14); text(d, (c, 440), "Do NOT mix up\nthe tickets. Again.", F("lobster", 28), (226, 160, 120)); finish(9, im)
    im = sheet((26, 30, 28)); d = ImageDraw.Draw(im); text(d, (c, 48), "Today's board", F("lobster", 40), (226, 214, 176)); text(d, (c, 270), "cheese (was)\ngrapes (were)\nbread, structural\nolives: 1 olive\n\npairs well with\nthe tan stuff\nin the bucket", F("marker", 26), (222, 220, 206), spacing=8); finish(10, im, .3)
    im = sheet((0, 0, 0)); a = np.zeros((CH, CW, 3), np.float32); yy, xx = np.mgrid[0:CH, 0:CW]; t = yy / CH; a[:] = np.array([226, 178, 112]) * (1 - t[..., None]) + np.array([232, 208, 160]) * t[..., None]
    for i, (y0, col) in enumerate(((210, (150, 140, 110)), (260, (120, 118, 76)), (320, (96, 104, 56)), (390, (74, 80, 40)))):
        ridge = y0 + 26 * np.sin(xx / (60 + 20 * i) + i * 2) + 14 * np.sin(xx / 23 + i); m = yy > ridge; a[m] = np.array(col, np.float32)
        if i >= 2: rows = (np.sin((xx + (yy - y0) * .8 * (1 if i % 2 else -1)) / 7) > .3) & m; a[rows] *= .74
    im = Image.fromarray(a.astype(np.uint8)).filter(ImageFilter.ModeFilter(7)); finish(11, im, .6)
    # --- The Other Side
    im = sheet((206, 40, 30)); d = ImageDraw.Draw(im); y_ = (246, 226, 90); text(d, (c, 110), "BUY 2\nGUNS", F("anton", 88), y_, spacing=0); text(d, (c, 268), "GET A", F("bebas", 40), (250, 246, 236)); text(d, (c, 362), "THIRD\nPARTY", F("anton", 74), y_, spacing=0); text(d, (c, 474), "involved", F("lobster", 38), (250, 246, 236)); finish(12, im)
    im = sheet((230, 224, 206)); d = ImageDraw.Draw(im); text(d, (c, 90), "LAYAWAY", F("alfa_slab", 54), (24, 60, 40), w=305); text(d, (c, 230), "PAY NOW\nSHOOT LATER", F("anton", 56), (30, 30, 34), w=300); text(d, (c, 400), "0% down\n0% interest\n100% remembered", F("typewriter", 26), (30, 30, 34)); finish(13, im)
    im = sheet((190, 160, 112)); d = ImageDraw.Draw(im); k = (40, 30, 24); [d.polygon([(x, 90), (x - 55, 170), (x - 22, 170), (x - 22, 320), (x + 22, 320), (x + 22, 170), (x + 55, 170)], fill=k) for x in (96, CW - 96)]; d.rectangle((40, 336, CW - 40, 350), fill=k); text(d, (c, 418), "THIS SIDE UP", F("stencil", 46), k, w=300); im = im.rotate(180); finish(14, im)
    target(15, 26, "GARY'S EX: FULL PRICE")
    im = sheet((238, 214, 60)); d = ImageDraw.Draw(im); k = (24, 22, 22); d.rectangle((12, 12, CW - 13, CH - 13), outline=k, width=8); text(d, (c, 130), "NO SHOOTING\nAT THE\nCEILING", F("anton", 58), k, spacing=2, w=296); d.line((40, 262, CW - 40, 262), fill=k, width=5); text(d, (c, 372), "Gary lives\nup there now", F("marker", 42), (170, 26, 20), w=296); finish(16, im)
    im = sheet((20, 22, 24)); d = ImageDraw.Draw(im); gg = (150, 230, 90); text(d, (c, 60), "AMMO BY\nTHE PINT", F("righteous", 46), gg, spacing=0); text(d, (c, 290), "9 MM  . . . . . 4\n.44  . . . . . . 7\n12 GA  . . . . 6\n5.56  . . . . . 9\nMIXED  . . . . 2\n(don't)", F("typewriter", 25), (226, 222, 206), spacing=12); text(d, (c, 476), "happy hour: 2 for 1 barrel", F("lobster", 22), (230, 90, 70)); finish(17, im, .4)
    # --- Gillies
    im = sheet((32, 46, 82)); d = ImageDraw.Draw(im); o_ = (240, 166, 62); d.ellipse((c - 120, 150, c + 120, 390), fill=o_); [d.line((c - 14 + 9 * i, 90, c - 14 + 9 * i, 420), fill=(32, 46, 82), width=2) for i in range(4)]
    text(d, (c, 58), "LIVE TONIGHT", F("rye", 34), (238, 226, 200)); text(d, (c, 270), "The\nMilo Stubble\nBand", F("lobster", 50), (120, 26, 22), w=236, spacing=2); text(d, (c, 446), "doors 8 - fists 9 - music 10", F("staatliches", 23), (238, 226, 200)); finish(18, im)
    im = sheet((226, 208, 170)); d = ImageDraw.Draw(im); text(d, (c, 66), "SADIE", F("alfa_slab", 60), (150, 40, 30)); text(d, (c, 116), "& the sandhill cranes", F("lobster", 28), (40, 40, 44))
    for x, s in ((90, .8), (180, 1.), (262, .7)):
        d.ellipse((x - 34 * s, 270 - 20 * s, x + 34 * s, 270 + 22 * s), fill=(92, 98, 108)); d.line((x + 22 * s, 262, x + 36 * s, 262 - 74 * s), fill=(92, 98, 108), width=int(10 * s)); d.ellipse((x + 28 * s, 180 + 60 * (1 - s), x + 48 * s, 200 + 60 * (1 - s)), fill=(150, 40, 30)); d.line((x + 46 * s, 190 + 60 * (1 - s), x + 72 * s, 196 + 60 * (1 - s)), fill=(40, 40, 44), width=4); [d.line((x + q * s, 288, x + q * s, 372), fill=(40, 40, 44), width=3) for q in (-6, 8)]
    text(d, (c, 432), "THE FAREWELL TOUR\n(everyone's)", F("staatliches", 32), (40, 40, 44)); finish(19, im)
    im = sheet((236, 180, 70)); d = ImageDraw.Draw(im); k = (54, 28, 18); text(d, (c, 52), "CAN YOU RIDE", F("rye", 32), k); text(d, (c, 108), "HAROLD?", F("alfa_slab", 60), (150, 32, 24), w=300)
    d.ellipse((70, 210, 250, 330), fill=k); d.ellipse((60, 170, 170, 300), fill=k); d.ellipse((34, 220, 104, 310), fill=k); [d.rectangle((x, 300, x + 16, 370), fill=k) for x in (96, 126, 206, 232)]; d.arc((40, 196, 84, 246), 90, 270, fill=(236, 226, 200), width=8)
    text(d, (c, 434), "8 SECONDS WINS\na can of peaches", F("staatliches", 34), k); finish(20, im)
    im = sheet((234, 230, 216)); d = ImageDraw.Draw(im); text(d, (c, 40), "SET LIST", F("marker", 34), (24, 24, 30)); text(d, (c, 268), "1 Gravel Road (slow)\n2 Gravel Road (fast)\n3 My Truck Is Haunted\n4 Corn Again\n5 (tune the banjo)\n6 (give up on banjo)\n7 She Left on Hwy 30\n8 So Did I\n\nENCORE:\nduck", F("marker", 24), (24, 24, 30), w=310, spacing=9); finish(21, im)
    im = sheet((196, 170, 120)); d = ImageDraw.Draw(im); text(d, (c, 60), "BUNK RULES", F("stencil", 44), (60, 24, 18), w=300); text(d, (c, 280), "boots OFF the amps\nno frying on the amps\nno sleeping IN the\ntuba (Mike)\nthe snare is NOT\na dinner bell\nwhoever feeds Harold\ncleans Harold", F("marker", 26), (36, 28, 24), w=310, spacing=10); finish(22, im)
    im = sheet((30, 24, 22)); d = ImageDraw.Draw(im); d.ellipse((40, 60, CW - 40, CW - 20), fill=(206, 160, 62)); [d.ellipse((40 + r, 60 + r, CW - 40 - r, CW - 20 - r), outline=(170, 124, 40), width=1) for r in range(6, 88, 6)]; d.ellipse((c - 40, 150, c + 40, 230), fill=(120, 30, 24)); d.ellipse((c - 6, 184, c + 6, 196), fill=(20, 16, 14))
    d.rectangle((60, 376, CW - 60, 470), fill=(206, 160, 62)); text(d, (c, 423), "CERTIFIED CORN\nfor 11 copies sold", F("staatliches", 24), (40, 28, 18)); finish(23, im, .4)
    at.save(f"{OUT}/art.png")


def marks():
    N = 256; at = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0)); yy, xx = np.mgrid[0:N, 0:N]; u = (xx - 128) / 128; v = (yy - 128) / 128; rr = np.hypot(u, v); th = np.arctan2(v, u)
    edge = np.clip((1 - np.maximum(abs(u), abs(v))) * 8, 0, 1)
    def put(i, rgb, a):
        rgb = np.broadcast_to(np.asarray(rgb, np.float32), (N, N, 3)); im = np.dstack([rgb, np.clip(a * edge, 0, 1) * 255]).clip(0, 255).astype(np.uint8); at.paste(Image.fromarray(im, "RGBA"), ((i % 4) * N, (i // 4) * N))
    q = lambda s, c=4: noise(N, c, 5, s)
    w = rr + (q(1) - .5) * .5; put(0, (74, 50, 26), np.exp(-((w - .72) / .05) ** 2) * .8 + np.exp(-((w - .45) / .07) ** 2) * .4 + np.clip(.75 - w, 0, 1) * .55)
    col = np.random.default_rng(2).random(N) ; k = np.convolve(col, np.ones(5) / 5, "same"); ln = np.interp(np.arange(N), np.arange(0, N, 8), np.random.default_rng(5).random(32) ** 2); put(1, (62, 40, 22), np.clip((ln[None] - (yy / N)) * 5, 0, 1) * (.35 + .65 * k[None]) * .75 + np.clip(.1 - yy / N, 0, 1) * 5 * .6)
    w = rr + (q(3, 6) - .5) * .9; put(2, (58, 14, 8), np.clip((.52 - w) * 9, 0, 1) * .85 + (q(33, 24) > .80) * np.clip(1 - rr, 0, 1) * .8)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); r = np.random.default_rng(4)
    for _ in range(46): x, y = r.integers(10, 240, 2); a = r.normal(0, .35); l = r.integers(12, 60); d.line((x, y, x + l * math.cos(a), y + l * math.sin(a)), fill=int(r.integers(70, 220)), width=int(r.integers(1, 4)))
    put(3, (24, 20, 18), np.asarray(im.filter(ImageFilter.GaussianBlur(.8))) / 255 * .7)
    rgb = np.zeros((N, N, 3), np.float32) + (120, 110, 98); a = np.zeros((N, N), np.float32); r = np.random.default_rng(6)
    for _ in range(9): x, y = r.uniform(-.75, .75, 2); s = r.uniform(.05, .085); dd = np.hypot(u - x, v - y) / s + (q(60 + _, 14) - .5) * .7; a = np.maximum(a, np.clip((1.9 - dd) * 2, 0, 1) * .85); rgb = np.where((dd < .85)[..., None], (8, 7, 7), rgb)
    put(4, rgb, a)
    w = np.hypot(u * (1.6 + .6 * v), v * .9) + (q(7) - .5) * .35; put(5, (10, 8, 7), np.clip(1 - w, 0, 1) ** 1.2 * .95)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); r = np.random.default_rng(8)
    def crack(x, y, a, l, wd):
        while l > 0: nx, ny = x + 6 * math.cos(a), y + 6 * math.sin(a); d.line((x, y, nx, ny), fill=230, width=wd); x, y = nx, ny; a += r.normal(0, .35); l -= 6; (r.random() < .1 and wd > 0) and crack(x, y, a + r.choice([-1, 1]) * .8, l * .5, max(1, wd - 1))
    crack(16, 30, .75, 270, 2); crack(128, 126, -.6, 120, 1); put(6, (18, 15, 13), np.asarray(im) / 255 * .85)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); r = np.random.default_rng(9)
    for row in range(4):
        for g in range(5):
            x0 = 14 + g * 48; y0 = 18 + row * 58
            if row == 3 and g > 2: break
            for s in range(4): d.line((x0 + s * 8 + r.normal(0, 1), y0 + r.normal(0, 2), x0 + s * 8 + r.normal(0, 1.5), y0 + 38 + r.normal(0, 2)), fill=235, width=3)
            d.line((x0 - 4, y0 + 30, x0 + 30, y0 + 8), fill=235, width=3)
    put(7, (222, 216, 200), np.asarray(im) / 255 * (.6 + .4 * q(70, 20)))
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); d.line((50, 46, 206, 210), fill=255, width=24); d.line((206, 46, 50, 210), fill=255, width=24); put(8, (178, 28, 18), np.asarray(im.filter(ImageFilter.GaussianBlur(4))) / 255 * .95)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); d.line((40, 200, 30, 70, 84, 130, 128, 50, 172, 130, 226, 70, 216, 200, 40, 200), fill=255, width=16, joint="curve"); [d.line((x, 200, x, 200 + l), fill=200, width=5) for x, l in ((70, 30), (140, 44), (200, 22))]; put(9, (214, 150, 40), np.asarray(im.filter(ImageFilter.GaussianBlur(3))) / 255 * .95)
    put(10, (150, 132, 104), np.clip(1 - rr - (q(12) - .5) * .8, 0, 1) * .55)
    im = Image.new("L", (N * 2, N * 2)); d = ImageDraw.Draw(im)
    for i in range(9): a = i / 8 * math.pi / 2; d.line((0, 0, 500 * math.cos(a), 500 * math.sin(a)), fill=190, width=2)
    for rad in range(50, 480, 38): pts = [(rad * (1 - .13 * math.sin(t % 1 * math.pi)) * math.cos(t / 8 * math.pi / 2), rad * (1 - .13 * math.sin(t % 1 * math.pi)) * math.sin(t / 8 * math.pi / 2)) for t in np.linspace(0, 8, 65)]; d.line(pts, fill=160, width=2)
    im = np.asarray(im.resize((N, N), Image.LANCZOS)) / 255; e2 = edge.copy(); edge[:] = 1; put(11, (205, 200, 190), im * np.clip(1.1 - np.hypot(xx, yy) / 256, 0, 1)); edge[:] = e2
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); d.line((128, 30, 128, 210), fill=255, width=22); d.line((60, 146, 128, 222, 196, 146), fill=255, width=22, joint="curve"); put(12, (178, 28, 18), np.asarray(im.filter(ImageFilter.GaussianBlur(4))) / 255 * .95)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im)
    for i, (x, y) in enumerate(((60, 190), (110, 120), (150, 60), (200, 10))): d.ellipse((x - 15, y - 4, x + 15, y + 44), fill=200); d.ellipse((x - 11, y + 46, x + 11, y + 68), fill=200); [d.line((x - 16, y + k, x + 16, y + k), fill=60, width=2) for k in range(2, 40, 7)]
    put(13, (40, 30, 22), np.asarray(im.filter(ImageFilter.GaussianBlur(1))) / 255 * (.35 + .5 * q(14, 9)))
    put(14, (16, 12, 10), np.clip(.95 - rr - (q(15, 5) - .5) * 1.1, 0, 1) * 1.1)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im); d.text((128, 128), "COPPER\nWUZ HERE", font=F("marker", 50), fill=255, anchor="mm", align="center"); put(15, (196, 110, 60), np.asarray(im.filter(ImageFilter.GaussianBlur(1.5))) / 255 * .95)
    at.save(f"{OUT}/marks.png")


import sys
for f in (penny, copper, herring, checker, art, marks):
    if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f(); print(f.__name__)
