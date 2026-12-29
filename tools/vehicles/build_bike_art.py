# build_bike_art.py (D-223) - draws the motorcycles' own badges, plates and gauge faces (assets/bikes/decals.png, 2048 x 2048: one row of 256 px per bike, cells
# described in shaders/bike.gdshader) and the tyre treads (assets/bikes/tread.png, 512 x 512, R street, G touring, B sport). All makes are made up.
# Usage: python3 build_bike_art.py <project root>. Depends on: Pillow, numpy, assets/fonts.
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = sys.argv[1]
F = lambda n, s: ImageFont.truetype(os.path.join(ROOT, "assets/fonts", n + ".ttf"), s)
R, G, B = (255, 0, 0), (0, 255, 0), (0, 0, 255)  # trim, light, dark (tinted by the bike's colours)
S = 2


def fit(text, font, w, h):
    s = 400
    f = F(font, s)
    b = f.getbbox(text)
    return F(font, max(8, int(s * min(w / (b[2] - b[0]), h / (b[3] - b[1])))))


def put(img, text, font, box, col, edge=None, ew=0, slant=0.0):
    x0, y0, x1, y1 = [int(v * S) for v in box]
    f = fit(text, font, (x1 - x0) * (0.94 - abs(slant) * 0.35), (y1 - y0) * 0.94)
    b = f.getbbox(text)
    lay = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(lay)
    d.text(((x0 + x1 - b[0] - b[2]) / 2, (y0 + y1 - b[1] - b[3]) / 2), text, font=f, fill=col + (255,), stroke_width=int(ew * S), stroke_fill=(edge or col) + (255,))
    if slant:
        cy = (y0 + y1) / 2
        lay = lay.transform(lay.size, Image.AFFINE, (1, slant, -slant * cy, 0, 1, 0), Image.BICUBIC)
    img.alpha_composite(lay)


def cell(w):
    im = Image.new("RGBA", (w * S, 256 * S))
    return im, ImageDraw.Draw(im)


def star(d, c, r, col, n=5, inner=0.42, turn=0.0):
    p = []
    for i in range(n * 2):
        a = -math.pi / 2 + turn + i * math.pi / n
        rr = r if i % 2 == 0 else r * inner
        p.append((c[0] + rr * math.cos(a), c[1] + rr * math.sin(a)))
    d.polygon(p, fill=col)


def wheat(d, c, h, col, side):
    """An ear of wheat bending outward."""
    x, y = c
    pts = [(x + side * h * 0.35 * (t ** 2), y - h * t) for t in np.linspace(0, 1, 12)]
    d.line(pts, fill=col, width=3 * S)
    for i, (px, py) in enumerate(pts[4:]):
        for k in (-1, 1):
            q = (px + k * 9 * S, py - 12 * S)
            d.polygon([(px, py), (px + k * 11 * S, py - 4 * S), q, (px + k * 2 * S, py - 12 * S)], fill=col)


def logos(i):
    a, d = cell(512)
    b, e = cell(512)
    s = S
    if i == 0:
        put(a, "SANDHILLS", "anton", (20, 70, 492, 190), G, B, 5, 0.18)
        d.polygon([(30 * s, 214 * s), (470 * s, 214 * s), (482 * s, 200 * s), (42 * s, 200 * s)], fill=R + (255,))
        e.rounded_rectangle((60 * s, 20 * s, 452 * s, 236 * s), 40 * s, fill=G + (255,))
        put(b, "250", "alfa_slab", (80, 36, 432, 220), B)
    elif i == 1:
        put(a, "HOOLIGAN", "staatliches", (16, 40, 496, 176), R, B, 5, 0.22)
        for k in range(4):
            d.polygon([((40 + k * 24) * s, (226 - k * 0) * s), ((400 + k * 24) * s, 226 * s), ((404 + k * 24) * s, (218 - k * 0) * s), ((44 + k * 24) * s, 218 * s)], fill=(R if k % 2 else B) + (255,))
        put(b, "450", "anton", (50, 16, 462, 240), R, B, 7, 0.16)
    elif i == 2:
        d.ellipse((150 * s, 10 * s, 362 * s, 246 * s), outline=G + (255,), width=8 * s)
        put(a, "Cafe", "pacifico", (40, 20, 472, 236), G, B, 6)
        put(b, "500 TWIN", "playfair", (30, 70, 482, 190), G)
    elif i == 3:
        put(a, "RR600", "righteous", (10, 30, 502, 190), G, B, 6, 0.25)
        d.polygon([(20 * s, 226 * s), (490 * s, 206 * s), (500 * s, 214 * s), (30 * s, 240 * s)], fill=R + (255,))
        put(b, "600", "righteous", (40, 20, 472, 236), R, None, 0, 0.25)
    elif i == 4:
        put(a, "Prairie King", "lobster", (6, 60, 506, 226), G, B, 5)
        for x, h in ((206, 34), (256, 48), (306, 34)):
            d.polygon([((x - 22) * s, 62 * s), ((x + 22) * s, 62 * s), (x * s, (62 - h) * s)], fill=G + (255,))
        e.ellipse((136 * s, 8 * s, 376 * s, 248 * s), fill=B + (255,), outline=G + (255,), width=8 * s)
        put(b, "1200", "rye", (156, 80, 356, 180), G)
    elif i == 5:
        put(a, "Homesteader", "lobster", (4, 50, 508, 206), G, B, 5)
        d.line([(60 * s, 224 * s), (452 * s, 224 * s)], fill=R + (255,), width=6 * s)
        wheat(e, (150 * s, 236 * s), 190 * s, G + (255,), -1)
        wheat(e, (362 * s, 236 * s), 190 * s, G + (255,), 1)
        put(b, "1700", "alfa_slab", (150, 84, 362, 190), G, B, 4)
    elif i == 6:
        put(a, "POLICE", "anton", (30, 40, 482, 216), B)
        star(e, (256 * s, 134 * s), 124 * s, (0, 0, 255, 255), 7, 0.60)
        star(e, (256 * s, 134 * s), 108 * s, (0, 255, 0, 255), 7, 0.60)
        e.ellipse((196 * s, 74 * s, 316 * s, 194 * s), fill=B + (255,))
        put(b, "14", "anton", (212, 92, 300, 176), G)
    # printed vinyl: a little uneven, corners gone
    rng = np.random.default_rng(i + 5)
    out = []
    for im in (a, b):
        im = im.resize((512, 256), Image.LANCZOS)
        n = Image.fromarray((rng.random((32, 64)) * 255).astype(np.uint8)).resize((512, 256), Image.BICUBIC)
        q = np.array(im).astype(float)
        q[..., 3] *= np.clip((np.array(n).astype(float) - 34) / 22, 0, 1)
        out.append(Image.fromarray(q.astype(np.uint8)))
    return out


PLATES = ["9-K 2217", "9-M 408", "RVR R4T", "9-H 6 0 0", "KING 12", "9-B 1701", "EX 0014"]
ACCENT = [(150, 40, 30), (30, 60, 130), (30, 90, 60), (150, 40, 30), (30, 60, 130), (150, 90, 20), (20, 20, 20)]


def plate(i):
    im = Image.new("RGB", (512, 288), (206, 200, 184))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((8, 8, 503, 279), 24, outline=ACCENT[i], width=5)
    q = Image.new("RGBA", (512 * S, 288 * S))
    put(q, PLATES[i], "roboto_condensed", (34, 86, 478, 220), ACCENT[i])
    put(q, "NEBRASKA" if i != 6 else "EXEMPT", "overpass", (150, 22, 362, 66), ACCENT[i])
    put(q, "MOTORCYCLE", "overpass", (170, 232, 342, 264), ACCENT[i])
    q = q.resize((512, 288), Image.LANCZOS)
    im.paste(q, (0, 0), q)
    for x in (70, 442):
        for y in (40,):
            d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(60, 58, 54))
    return im.resize((256, 256), Image.LANCZOS)


def dial(top, step, minor, unit, red=None, face=(14, 14, 15), ink=(232, 226, 205), extra=None, font="overpass"):
    n = 1024
    im = Image.new("RGB", (n, n), face)
    d = ImageDraw.Draw(im)
    c = n / 2
    ang = lambda v: math.radians(-220 + 260 * v / top)
    pt = lambda v, r: (c + r * math.cos(ang(v)), c + r * math.sin(ang(v)))
    if red is not None:
        d.arc((c - 452, c - 452, c + 452, c + 452), math.degrees(ang(red)), math.degrees(ang(top)), fill=(190, 30, 20), width=46)
    v = 0.0
    while v <= top + 1e-6:
        big = abs(v / step - round(v / step)) < 1e-6
        d.line([pt(v, 455), pt(v, 385 if big else 418)], fill=ink, width=13 if big else 6)
        if big:
            t = "%d" % round(v)
            f = F(font, 92)
            b = f.getbbox(t)
            p = pt(v, 312)
            d.text((p[0] - (b[0] + b[2]) / 2, p[1] - (b[1] + b[3]) / 2), t, font=f, fill=ink)
        v += minor
    f = F(font, 60)
    b = f.getbbox(unit)
    d.text((c - (b[0] + b[2]) / 2, c + 140), unit, font=f, fill=ink)
    if extra:
        d.rounded_rectangle((c - 130, c + 236, c + 130, c + 306), 10, fill=(35, 34, 32), outline=ink, width=4)
        b = f.getbbox(extra)
        d.text((c - (b[0] + b[2]) / 2, c + 226), extra, font=f, fill=(225, 222, 210))
    return im.resize((256, 256), Image.LANCZOS)


SPEEDO = [120, 160, 180, 260, 180, 200, 220]
TACHO = [(12, 10.5), (13, 11.5), (10, 9), (16, 14.5), (8, 6.5), (8, 6), (9, 7.5)]
ODO = ["31407", "08812", "47290", "26155", "61338", "93021", "88764"]


def main():
    A = Image.new("RGBA", (2048, 2048))
    for i in range(7):
        a, b = logos(i)
        A.paste(a, (0, i * 256))
        A.paste(b, (512, i * 256))
        A.paste(plate(i).convert("RGBA"), (1024, i * 256))
        white = i in (2, 4, 6)
        kw = {"face": (216, 208, 186), "ink": (24, 22, 20)} if white else {}
        A.paste(dial(SPEEDO[i], 20 if SPEEDO[i] <= 200 else 40, 5 if SPEEDO[i] <= 200 else 10, "km/h", None, extra=ODO[i], **kw).convert("RGBA"), (1280, i * 256))
        t, r = TACHO[i]
        A.paste(dial(t, 1 if t < 11 else 2, 0.5, "x1000 rpm", r, **kw).convert("RGBA"), (1536, i * 256))
    q = np.array(A)
    empty = q[..., 3] == 0
    q[empty, 1] = 200  # what mip-mapping mixes in at the rim of the letters is light, not black
    os.makedirs(os.path.join(ROOT, "assets/bikes"), exist_ok=True)
    Image.fromarray(q).save(os.path.join(ROOT, "assets/bikes/decals.png"))
    # treads: height 0 = bottom of the groove; u runs round the tyre (0.24 m), v across (0.24 m, middle 0.5)
    n = 512
    k = 3
    out = []
    px = lambda m: m / 0.24 * n * k
    for kind in range(3):
        im = Image.new("L", (n * k, n * k), 255)
        d = ImageDraw.Draw(im)

        def groove(pts, w):
            for off in (-n * k, 0, n * k):
                p = [(px(u) + off, n * k / 2 + px(v)) for u, v in pts]
                d.line(p, fill=0, width=int(px(w)), joint="curve")
        if kind == 0:
            for i in range(6):
                u = i * 0.04
                for s in (1, -1):
                    o = 0.02 if s < 0 else 0
                    groove([(u + o, s * 0.004), (u + o + 0.022, s * 0.022), (u + o + 0.030, s * 0.055)], 0.0042)
                    groove([(u + o + 0.022, s * 0.030), (u + o + 0.012, s * 0.050)], 0.003)
        elif kind == 1:
            for v in (-0.030, 0.0, 0.030):
                groove([(-0.01, v), (0.25, v)], 0.005)
            for i in range(8):
                for s in (1, -1):
                    groove([(i * 0.03, s * 0.036), (i * 0.03 + 0.018, s * 0.075)], 0.0035)
                    groove([(i * 0.03 + 0.008, s * 0.006), (i * 0.03 + 0.016, s * 0.024)], 0.0025)
        else:
            for i in range(2):
                for s in (1, -1):
                    o = i * 0.12 + (0.06 if s < 0 else 0)
                    groove([(o, s * 0.006), (o + 0.05, s * 0.020), (o + 0.085, s * 0.045)], 0.005)
                    groove([(o + 0.045, s * 0.038), (o + 0.060, s * 0.062)], 0.004)
        out.append(im.filter(ImageFilter.GaussianBlur(k * 1.2)).resize((n, n), Image.LANCZOS))
    Image.merge("RGB", out).save(os.path.join(ROOT, "assets/bikes/tread.png"))


main()
