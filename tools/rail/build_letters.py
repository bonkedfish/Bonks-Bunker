# build_letters.py (D-227) - everything written on trains and railway signs, in plain house fonts, invented car owners, no logos: python3 build_letters.py
#   -> assets/rail/letters.png (2048 x 2048, colour + how solid the paint is), assets/rail/graffiti.png (2048 x 1024, 8 pieces, own words), tools/rail/letters.json (places by name).
# Rows that vary by car (mark, data, name, number, board, box_*) are 8 high; the car's seed picks the same row in all of them. Depends on: Pillow, numpy, assets/fonts (OFL).
import json, math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")
F = lambda n, s: ImageFont.truetype(os.path.join(ROOT, "assets/fonts", n + ".ttf"), int(s))
S = 2
N = 2048
im = Image.new("RGBA", (N * S, N * S), (150, 150, 148, 0))
d = ImageDraw.Draw(im)
WHITE, BLACK = (226, 222, 210, 255), (22, 22, 24, 255)


def text(x0, y0, x1, y1, t, font, col, pad=4, left=False, dr=None, squeeze=True):
    dr = dr or d
    x0, y0, x1, y1 = [v * S for v in (x0, y0, x1, y1)]
    s = 400
    while True:
        f = F(font, s)
        b = dr.textbbox((0, 0), t, font=f)
        if (b[2] - b[0] <= x1 - x0 - 2 * pad and b[3] - b[1] <= y1 - y0 - 2 * pad) or s < 8:
            break
        s -= 3
    x = x0 + pad - b[0] if left else (x0 + x1) / 2 - (b[0] + b[2]) / 2
    dr.text((x, (y0 + y1) / 2 - (b[1] + b[3]) / 2), t, font=f, fill=col)


def bar(x0, y0, x1, y1, col):
    d.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=col)


rng = random.Random(227)
owners = [("PVGX", "PLATTE VALLEY GRAIN", "oswald", WHITE), ("SHLX", "SANDHILLS LEASING", "bebas", WHITE), ("UP", "UNION PACIFIC", "oswald", (222, 190, 60, 255)), ("BFOX", "BUFFALO COUNTY CO-OP", "anton", WHITE),
          ("UP", "UNION PACIFIC", "oswald", WHITE), ("NBKX", "NEBRASKA CORN SWEETENER", "bebas", (222, 190, 60, 255)), ("GIBX", "GIBBON FEED & SEED", "staatliches", WHITE), ("MVLX", "MISSOURI VALLEY LINES", "oswald", WHITE)]
nums = ["462117", "308227", "57093", "810017", "20604", "73341", "11846", "95002"]
eng = ["4127", "3908", "4127", "5310", "2264", "4127", "3908", "6071"]
for i in range(8):
    y = i * 64
    text(4, y + 6, 444, y + 58, "%s  %s" % (owners[i][0], nums[i]), "oswald", owners[i][3])
    w = rng.randrange(612, 690) * 100
    for k, l in enumerate(("CAPY %d LB  %d KG" % (rng.randrange(1980, 2210) * 100, 90000 + i * 71), "LD LMT %d LB" % (286000 - w), "LT WT %d LB   NEW %d-%d" % (w, rng.randrange(1, 13), rng.randrange(71, 99)))):
        text(452, y + 2 + k * 20, 764, y + 22 + k * 20, l, "roboto_condensed", owners[i][3], 2, True)
    text(772, y + 3, 956, y + 61, eng[i], "oswald", (150, 26, 22, 255), 2)
    bar(960, y, 1152, y + 64, (14, 14, 15, 255))
    text(966, y + 6, 1146, y + 58, eng[i], "overpass", (232, 226, 200, 255), 2)
    text(1156, y + 6, 1404, y + 34, "%s %06d %d" % (rng.choice(["PCLU", "NBLU", "HTLU", "OXLU"]), rng.randrange(10 ** 6), rng.randrange(10)), "roboto_condensed", WHITE, 2)
    text(1156, y + 36, 1300, y + 60, "45G1", "roboto_condensed", WHITE, 2)
    text(6, 512 + i * 128 + 10, 1018, 512 + i * 128 + 118, owners[i][1], owners[i][2], owners[i][3])
boxes = [("PACIFIC CREST", "anton", WHITE), ("NORTHBAY LINE", "bebas", WHITE), ("HARBOR & TIDE", "oswald", (30, 44, 84, 255)), ("OXBOW", "alfa_slab", WHITE), ("LONG REACH", "staatliches", WHITE), ("KESTREL", "righteous", (222, 190, 60, 255)),
         ("BLUE PORT", "anton", WHITE), ("TRANS PRAIRIE", "oswald", WHITE)]
for i, (t, f, c) in enumerate(boxes):
    text(1030, 512 + i * 128 + 6, 2042, 512 + i * 128 + 122, t, f, c)
text(4, 1536 + 4, 1276, 1536 + 124, "UNION PACIFIC", "oswald", (150, 26, 22, 255))
text(1284, 1536 + 8, 1532, 1536 + 120, "U.P.", "oswald", (150, 26, 22, 255))
text(1540, 1536 + 4, 2044, 1536 + 70, "DENATURED ALCOHOL", "oswald", BLACK)
text(1540, 1536 + 72, 2044, 1536 + 124, "FLAMMABLE - NO OPEN LIGHTS", "roboto_condensed", BLACK)
text(6, 1664 + 6, 506, 1664 + 78, "UNION PACIFIC", "oswald", WHITE)
text(6, 1664 + 80, 506, 1664 + 124, "25641   CREW ONLY", "roboto_condensed", WHITE)
q = [(576, 1668), (636, 1728), (576, 1788), (516, 1728)]
d.polygon([(a * S, b * S) for a, b in q], fill=(168, 30, 24, 255), outline=WHITE)
text(536, 1712, 616, 1744, "1987", "overpass", WHITE)
text(556, 1746, 596, 1774, "3", "overpass", WHITE)
bar(640, 1664, 1152, 1728, (222, 220, 210, 255))
text(648, 1668, 1144, 1724, "RAILROAD", "overpass", BLACK)
bar(640, 1728, 1152, 1792, (222, 220, 210, 255))
text(648, 1732, 1144, 1788, "CROSSING", "overpass", BLACK)
bar(1152, 1664, 1408, 1792, (222, 220, 210, 255))
text(1160, 1668, 1400, 1738, "3", "overpass", BLACK)
text(1160, 1738, 1400, 1788, "TRACKS", "overpass", BLACK)
bar(1408, 1664, 1536, 1792, (222, 220, 210, 255))
text(1412, 1672, 1532, 1784, "W", "overpass", BLACK)
for i, t in enumerate(("189", "190", "191", "192")):
    bar(1536 + i * 128, 1664, 1664 + i * 128, 1792, (216, 212, 200, 255))
    text(1540 + i * 128, 1684, 1660 + i * 128, 1772, t, "overpass", BLACK)

for i, t in enumerate(("187", "188")):
    bar(1408 + i * 128, 0, 1536 + i * 128, 128, (216, 212, 200, 255))
    text(1412 + i * 128, 20, 1532 + i * 128, 108, t, "overpass", BLACK)

# stencils on crates
bar(1664, 0, 1920, 128, (150, 116, 74, 255))
text(1672, 6, 1912, 74, "LOT 7", "stencil", (120, 24, 18, 255), 2)
text(1672, 76, 1912, 100, "5,000 DOSES - KEEP DRY", "stencil", BLACK, 1)
text(1672, 100, 1912, 124, "PROPERTY OF THE OFFICE", "stencil", BLACK, 1)
bar(1664, 128, 1920, 256, (150, 116, 74, 255))
text(1672, 134, 1912, 196, "FRAGILE", "stencil", BLACK, 2)
text(1672, 200, 1912, 250, "THIS SIDE UP", "stencil", BLACK, 2)


# chalk drawings, the way car knockers and hobos left them
def scribble(i, draw):
    lay = Image.new("RGBA", (256 * S, 128 * S), (0, 0, 0, 0))
    draw(ImageDraw.Draw(lay))
    a = np.asarray(lay).astype(float)
    n = np.random.default_rng(i).random(a.shape[:2])
    a[..., 3] *= 0.55 + 0.45 * (n > 0.35)
    im.paste(Image.fromarray(a.astype(np.uint8)), (i * 256 * S, 1792 * S))


def line(dr, pts, w=5, col=(230, 228, 218, 255)):
    dr.line([(x * S, y * S) for x, y in pts], fill=col, width=w * S // 2, joint="curve")


def lab(dr, t, x, y, s, f="marker"):
    dr.text((x * S, y * S), t, font=F(f, s * S), fill=(230, 228, 218, 255))


arc = lambda cx, cy, r, a, b, n=30: [(cx + r * math.cos(math.radians(a + (b - a) * k / n)), cy + r * math.sin(math.radians(a + (b - a) * k / n))) for k in range(n + 1)]
scribble(0, lambda q: (line(q, arc(60, 60, 34, 0, 360)), line(q, [(48, 52), (50, 58)]), line(q, [(70, 52), (72, 58)]), line(q, arc(60, 58, 18, 20, 160)), line(q, [(22, 38), (100, 38), (84, 36), (78, 12), (42, 12), (38, 36)]), lab(q, "COLFAX", 112, 40, 34)))
scribble(1, lambda q: (line(q, [(20, 90), (60, 30), (100, 90)]), line(q, [(60, 30), (60, 100)]), lab(q, "SLIM '94", 110, 44, 34)))
scribble(2, lambda q: (lab(q, "BAD ORDER", 14, 20, 40), lab(q, "door", 60, 66, 40)))
scribble(3, lambda q: (line(q, arc(56, 64, 30, 200, 520)), line(q, [(86, 64), (150, 64), (140, 52)]), line(q, [(150, 64), (140, 76)]), lab(q, "WEST", 160, 44, 34)))
scribble(4, lambda q: (lab(q, "they took", 20, 14, 38), lab(q, "the crew", 40, 60, 38)))
scribble(5, lambda q: (line(q, [(20, 84), (44, 60), (120, 56), (150, 70), (170, 84), (20, 84)]), line(q, arc(52, 90, 9, 0, 360)), line(q, arc(140, 90, 9, 0, 360)), lab(q, "1-MILE JOE", 60, 10, 32)))
scribble(6, lambda q: (lab(q, "INSP 10-23", 12, 14, 38), lab(q, "OK  LOT 7", 12, 62, 40)))
scribble(7, lambda q: (line(q, [(30, 100), (30, 40), (56, 16), (82, 40), (82, 100), (30, 100)]), line(q, [(48, 100), (48, 70), (64, 70), (64, 100)]), lab(q, "soup here", 96, 50, 34)))

signs = [("NO|TRESPASSING", (222, 220, 210, 255), (150, 26, 22, 255)), ("YARD|LIMIT", (206, 170, 40, 255), BLACK), ("STOP|ON RED", (222, 220, 210, 255), BLACK), ("PRIVATE|CROSSING", (222, 220, 210, 255), BLACK), ("MEN AT|WORK", (34, 62, 128, 255), WHITE),
         ("EXEMPT", (206, 170, 40, 255), BLACK)]
for i, (t, bg, fg) in enumerate(signs):
    x = i * 256
    bar(x, 1920, x + 256, 2048, bg)
    ls = t.split("|")
    for k, l in enumerate(ls):
        text(x + 12, 1926 + k * 116 / len(ls), x + 244, 1926 + (k + 1) * 116 / len(ls), l, "overpass", fg)
bar(1536, 1920, 2048, 2048, (30, 62, 44, 255))
text(1548, 1930, 2036, 2038, "KEARNEY", "oswald", WHITE)

spots = {"mark": [0, 0, 448, 64], "data": [448, 0, 768, 64], "number": [768, 0, 960, 64], "board": [960, 0, 1152, 64], "box_id": [1152, 0, 1408, 64], "name": [0, 512, 1024, 640], "box_name": [1024, 512, 2048, 640],
         "up_long": [0, 1536, 1280, 1664], "up_short": [1280, 1536, 1536, 1664], "tank": [1536, 1536, 2048, 1664], "caboose": [0, 1664, 512, 1792], "placard": [512, 1664, 640, 1792], "railroad": [640, 1664, 1152, 1728],
         "crossing": [640, 1728, 1152, 1792], "tracks3": [1152, 1664, 1408, 1792], "whistle": [1408, 1664, 1536, 1792], "lot7": [1664, 0, 1920, 128], "fragile": [1664, 128, 1920, 256], "mile187": [1408, 0, 1536, 128], "mile188": [1536, 0, 1664, 128], "mile189": [1536, 1664, 1664, 1792], "mile190": [1664, 1664, 1792, 1792], "mile191": [1792, 1664, 1920, 1792],
         "mile192": [1920, 1664, 2048, 1792], "chalk": [0, 1792, 256, 1920], "graffiti": [0, 0, 1024, 256], "notres": [0, 1920, 256, 2048], "yard": [256, 1920, 512, 2048], "stopred": [512, 1920, 768, 2048], "private": [768, 1920, 1024, 2048],
         "menwork": [1024, 1920, 1280, 2048], "exempt": [1280, 1920, 1536, 2048], "kearney": [1536, 1920, 2048, 2048]}
json.dump({"note": "D-227 places in assets/rail/letters.png by name [x0, y0, x1, y1] in pixels of 2048 (graffiti: of graffiti.png, 2048 x 1024). Written by build_letters.py.", "spots": spots},
          open(os.path.join(ROOT, "tools/rail/letters.json"), "w"), indent=1)
im = im.resize((N, N), Image.LANCZOS)
out = os.path.join(ROOT, "assets/rail/letters.png")
im.save(out)

# --- graffiti: fat letters, each one leaning its own way, outlined, with a cast side and a cloud behind -----------------------------------------------------------
G = Image.new("RGBA", (2048, 1024), (120, 120, 120, 0))
pieces = [("RUSTY", "lilita", (222, 92, 36), (246, 196, 60), (28, 30, 52), (70, 150, 170)), ("CORNFED", "lilita", (240, 200, 60), (120, 160, 50), (30, 40, 24), (150, 60, 50)), ("MOTH", "righteous", (170, 176, 184), (238, 238, 232), (26, 26, 30), (120, 60, 130)),
          ("LOST 308", "anton", (60, 130, 180), (170, 214, 226), (18, 26, 48), (210, 120, 40)), ("NO SOUP", "marker", (196, 40, 36), (230, 90, 60), (20, 18, 20), None), ("HUSK", "alfa_slab", (150, 34, 34), (214, 90, 70), (236, 230, 216), (36, 36, 40)),
          ("DUSTY K", "lilita", (112, 62, 140), (214, 130, 190), (24, 18, 40), (90, 170, 120)), ("STAY OFF|THE TRAIN", "marker", (228, 226, 216), (228, 226, 216), (30, 30, 30), None)]
for i, (word, font, c0, c1, line_c, cloud) in enumerate(pieces):
    r = random.Random(40 + i)
    W, H = 2048, 512
    mask = Image.new("L", (W, H), 0)
    rows = word.split("|")
    if cloud is None:  # quick roller letters
        for k, t in enumerate(rows):
            s = 420 if len(rows) == 1 else 220
            f = F(font, s)
            b = f.getbbox(t)
            sc = min(1.0, 1880 / (b[2] - b[0]))
            f = F(font, s * sc)
            b = f.getbbox(t)
            lay = Image.new("L", (W, H), 0)
            ImageDraw.Draw(lay).text(((W - b[2] + b[0]) / 2 - b[0], H * (k + 0.5) / len(rows) - (b[1] + b[3]) / 2), t, font=f, fill=255)
            mask = Image.fromarray(np.maximum(np.asarray(mask), np.asarray(lay.rotate(r.uniform(-2, 2), Image.BICUBIC))))
        a = np.asarray(mask).astype(float) / 255
        drip = np.zeros_like(a)
        for _ in range(16):
            x = r.randrange(80, W - 80)
            ys = np.flatnonzero(a[:, x] > 0.5)
            if len(ys):
                y, l, w = ys[-1], r.randrange(20, 110), r.randrange(3, 6)
                drip[y:min(H, y + l), x - w:x + w] = 0.9
        a = np.maximum(a, drip)
        g = np.random.default_rng(i).random((H, W))
        a *= 0.80 + 0.2 * np.asarray(Image.fromarray((g * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(float) / 128
        rgb = np.zeros((H, W, 3)) + np.array(c0)
        out_a = np.clip(a, 0, 1)
    else:
        n = len(word)
        x = 0.0
        glyphs = []
        for ch in word:
            f = F(font, 430)
            b = f.getbbox(ch if ch != " " else "o")
            gl = Image.new("L", (b[2] - b[0] + 80, 560), 0)
            if ch != " ":
                ImageDraw.Draw(gl).text((40 - b[0], 280 - (b[1] + b[3]) / 2), ch, font=f, fill=255)
            gl = gl.resize((int(gl.width * r.uniform(0.95, 1.15)), int(560 * r.uniform(0.95, 1.18))), Image.BICUBIC).rotate(r.uniform(-11, 11), Image.BICUBIC, expand=True)
            glyphs.append((gl, x, r.uniform(-26, 26)))
            x += gl.width * (0.74 if ch != " " else 0.4)
        sc = min(1840 / x, 0.80)
        rgb = np.zeros((H, W, 3))
        tot = np.zeros((H, W))
        body = np.zeros((H, W))

        def lay_of(gl, gx, gy):
            lay = Image.new("L", (W, H), 0)
            q = gl.resize((max(1, int(gl.width * sc)), max(1, int(gl.height * sc))), Image.LANCZOS)
            lay.paste(q, (int(W / 2 - x * sc / 2 + gx * sc) - 10, int(H / 2 - q.height / 2 + gy)))
            return lay
        lays = [lay_of(*g) for g in glyphs]
        allm = Image.fromarray(np.max([np.asarray(l) for l in lays], 0))
        cl = np.asarray(allm.filter(ImageFilter.GaussianBlur(26))).astype(float) / 255
        wob = np.asarray(Image.fromarray((np.random.default_rng(i).random((9, 33)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)).astype(float) / 255
        ca = np.clip((cl + 0.22 * wob - 0.20) * 9, 0, 1) * 0.85
        rgb[:] = np.array(cloud) * (0.75 + 0.35 * wob)[..., None]
        tot = ca
        fat = np.asarray(allm.filter(ImageFilter.MaxFilter(15))).astype(float) / 255
        side = np.zeros_like(fat)
        for k in range(1, 26, 2):
            side = np.maximum(side, np.roll(np.roll(fat, k, 0), -k, 1))
        rgb = rgb * (1 - side[..., None]) + np.array(line_c) * 0.8 * side[..., None]
        tot = np.maximum(tot, side)
        for l in lays:
            a1 = np.asarray(l.filter(ImageFilter.MaxFilter(19)).filter(ImageFilter.GaussianBlur(1.2))).astype(float) / 255
            a0 = np.asarray(l).astype(float) / 255
            rgb = rgb * (1 - a1[..., None]) + np.array(line_c) * a1[..., None]
            yy = np.linspace(0, 1, H)[:, None]
            k = np.clip((yy - 0.25) / 0.5 + (wob - 0.5) * 0.5, 0, 1)[..., None]
            fill = np.array(c1) * (1 - k) + np.array(c0) * k
            hi = np.asarray(l.filter(ImageFilter.MinFilter(23))).astype(float) / 255
            edge = np.clip(np.roll(np.roll(hi, -4, 0), 4, 1) * 0 + (np.roll(np.roll(hi, 9, 0), -9, 1) < 0.4) * (hi > 0.6), 0, 1)
            fill = fill * (1 - 0.55 * edge[..., None]) + 255 * 0.55 * edge[..., None]
            rgb = rgb * (1 - a0[..., None]) + fill * a0[..., None]
            tot = np.maximum(tot, a1)
        out_a = tot
        spray = np.random.default_rng(50 + i).random((H, W)) > 0.9993
        sp = np.asarray(Image.fromarray((spray * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1))).astype(float) / 255 * (cl > 0.03)
        out_a = np.maximum(out_a, sp * 0.8)
    px = np.dstack([np.clip(rgb, 0, 255), np.clip(out_a, 0, 1) * 255]).astype(np.uint8)
    G.paste(Image.fromarray(px).resize((1024, 256), Image.LANCZOS), ((i % 2) * 1024, (i // 2) * 256))
gp = os.path.join(ROOT, "assets/rail/graffiti.png")
G.save(gp)
print("written", os.path.getsize(out) // 1024, os.path.getsize(gp) // 1024, "KB")
bg = Image.new("RGB", (2048, 3072), (110, 60, 45))
bg.paste(im, (0, 0), im)
bg.paste(G, (0, 2048), G)
bg.resize((1024, 1536), Image.LANCZOS).save("/tmp/T_letters.jpg", quality=88)
