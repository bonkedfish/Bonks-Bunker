# build_letters.py (D-225) - the one picture with everything written on cars: python3 build_letters.py  -> assets/cars/letters.png (1024 x 1024, colour + how solid the paint is).
# Rows of 128: 0-3 = work vans (the car's seed picks one), 4 = school bus, 5 = police / ambulance / movers, 6 = clocks + farm co-op, 7 = sixteen number plates. Invented firms.
# Depends on: Pillow, assets/fonts (OFL).
import os, random
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")
F = lambda n, s: ImageFont.truetype(os.path.join(ROOT, "assets/fonts", n + ".ttf"), s)
S = 2
im = Image.new("RGBA", (1024 * S, 1024 * S), (128, 128, 128, 0))
d = ImageDraw.Draw(im)


def text(x0, y0, x1, y1, t, font, col, pad=4):
    """Text as large as fits in the box, in the middle."""
    x0, y0, x1, y1 = [v * S for v in (x0, y0, x1, y1)]
    s = 200
    while True:
        f = F(font, s)
        b = d.textbbox((0, 0), t, font=f)
        if (b[2] - b[0] <= x1 - x0 - 2 * pad and b[3] - b[1] <= y1 - y0 - 2 * pad) or s < 8:
            break
        s -= 2
    d.text(((x0 + x1) / 2 - (b[0] + b[2]) / 2, (y0 + y1) / 2 - (b[1] + b[3]) / 2), t, font=f, fill=col)


def bar(x0, y0, x1, y1, col):
    d.rectangle([x0 * S, y0 * S, x1 * S - 1, y1 * S - 1], fill=col)


firms = [("PLATTE VALLEY PLUMBING", "Drains - Water Heaters - Honest Prices", "anton", (20, 40, 92, 255), (150, 30, 24, 255)),
         ("SANDHILL ELECTRIC", "We Know Watt's Wrong", "bebas", (140, 26, 20, 255), (30, 30, 32, 255)),
         ("Crane Trust Carpet Care", "Steam Cleaning Since 1981", "lobster", (22, 82, 48, 255), (40, 40, 40, 255)),
         ("BUFFALO LOCK & KEY", "Locked out? Us too.", "oswald", (28, 28, 30, 255), (160, 100, 14, 255))]
for i, (a, b, f, c1, c2) in enumerate(firms):
    y = i * 128
    text(8, y + 6, 1016, y + 84, a, f, c1)
    bar(40, y + 87, 984, y + 91, c2)
    text(8, y + 94, 1016, y + 124, b, "overpass", c2, 2)
text(6, 512 + 8, 506, 512 + 120, "SCHOOL BUS", "overpass", (14, 14, 14, 255))
text(518, 512 + 24, 1018, 512 + 104, "KEARNEY SCHOOLS", "overpass", (14, 14, 14, 255))
text(4, 640 + 6, 330, 640 + 122, "POLICE", "overpass", (16, 22, 48, 255))
text(340, 640 + 6, 700, 640 + 122, "AMBULANCE", "overpass", (150, 20, 16, 255))
text(708, 640 + 4, 1020, 640 + 70, "GOOD LIFE MOVERS", "anton", (24, 60, 40, 255))
text(708, 640 + 74, 1020, 640 + 120, "We Lift, You Leave", "overpass", (60, 60, 60, 255))
# clocks (384 x 128)
bar(0, 768, 384, 896, (10, 10, 10, 255))
for cx, r, n, lab in ((96, 52, 12, "MPH"), (240, 52, 8, "RPM")):
    d.ellipse([(cx - r) * S, (832 - r) * S, (cx + r) * S, (832 + r) * S], fill=(16, 16, 17, 255), outline=(90, 90, 88, 255), width=3)
    import math
    for k in range(n + 1):
        a = math.radians(225 - 270 * k / n)
        p = lambda q: ((cx + math.cos(a) * q) * S, (832 - math.sin(a) * q) * S)
        d.line([p(r * 0.78), p(r * 0.93)], fill=(210, 206, 190, 255), width=4)
    d.line([(cx * S, 832 * S), ((cx - r * 0.6) * S, (832 + r * 0.5) * S)], fill=(190, 60, 20, 255), width=5)
    text(cx - 20, 848, cx + 20, 862, lab, "overpass", (200, 196, 180, 255), 0)
for k in range(2):
    d.ellipse([(310) * S, (776 + k * 58) * S, (362) * S, (828 + k * 58) * S], fill=(16, 16, 17, 255), outline=(80, 80, 78, 255), width=3)
    d.line([(336 * S, (802 + k * 58) * S), (322 * S, (814 + k * 58) * S)], fill=(200, 196, 180, 255), width=4)
text(400, 772, 700, 892, "911", "overpass", (16, 22, 48, 255))
text(712, 776, 1016, 846, "GIBBON GRAIN CO-OP", "oswald", (24, 60, 36, 255))
text(712, 850, 1016, 892, "Farmer Owned", "overpass", (60, 50, 30, 255))
# plates
rng = random.Random(9)
for k in range(16):
    x, y = (k % 8) * 128, 896 + (k // 8) * 64
    bg, fg, top = [((214, 208, 190, 255), (28, 44, 92, 255), "NEBRASKA"), ((196, 204, 212, 255), (120, 24, 20, 255), "NEBRASKA"), ((224, 220, 206, 255), (30, 70, 44, 255), "the good life"),
                   ((206, 184, 120, 255), (30, 30, 30, 255), "NEBRASKA")][k % 4]
    bar(x, y, x + 128, y + 64, bg)
    d.rounded_rectangle([(x + 2) * S, (y + 2) * S, (x + 126) * S, (y + 62) * S], 8, outline=fg, width=3)
    text(x + 20, y + 4, x + 108, y + 18, top, "overpass", fg, 0)
    n = ["9-%s%03d" % (rng.choice("ABCDEFGH"), rng.randrange(1000)), "%s%s%s %03d" % (rng.choice("RSTUV"), rng.choice("ABKLM"), rng.choice("DEFGH"), rng.randrange(1000)), "GO BIG" if k == 5 else "%d-%d" % (rng.randrange(1, 93), rng.randrange(1000, 9999))][k % 3]
    text(x + 6, y + 18, x + 122, y + 60, {11: "BONK 1", 6: "CORN FED"}.get(k, n), "bebas", fg, 2)
out = os.path.join(ROOT, "assets/cars/letters.png")
im = im.resize((1024, 1024), Image.LANCZOS)
im.save(out)
print("written", out, os.path.getsize(out) // 1024, "KB")
