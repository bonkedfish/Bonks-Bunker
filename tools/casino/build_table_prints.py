# build_table_prints.py - D-216 the printed felts of the gaming tables: assets/casino/felt_blackjack.png (2.56 x 1.6 m: circles,
# "BLACKJACK PAYS 3 TO 2" on an arc, the house rule) and felt_holdem.png (2.7 x 1.7 m: betting line, five card boxes, name).
# Texture = the table's own xz rectangle (see "PRINT" in the table scripts). Our own drawing, fonts from the system.
# Usage: python3 tools/casino/build_table_prints.py   Depends on: Pillow, numpy.
import math, glob
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FONT = next(iter(glob.glob('/usr/share/fonts/**/*Serif*Bold.ttf', recursive=True) + glob.glob('/usr/share/fonts/**/*Bold.ttf', recursive=True)))
GOLD = (214, 178, 96)


def cloth(w, h, col, seed):
    r = np.random.default_rng(seed)
    n = r.normal(0, 1, (h, w))
    fine = np.asarray(Image.fromarray((n * 40 + 128).clip(0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8)), float) / 128 - 1
    big = np.asarray(Image.fromarray((r.random((h // 64 + 2, w // 64 + 2)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC), float) / 255 - 0.5
    k = 1 + fine * 0.35 + big * 0.22
    return Image.fromarray((np.array(col)[None, None] * k[..., None]).clip(0, 255).astype('uint8'))


def arc_text(im, text, cx, cy, r, size, mid=90.0, spread=1.0):
    f = ImageFont.truetype(FONT, size)
    total = sum(f.getlength(c) * spread for c in text)
    a = mid + math.degrees(total / r) / 2
    for c in text:
        w = f.getlength(c) * spread
        a -= math.degrees(w / r) / 2
        t = Image.new('L', (size * 2, size * 2), 0)
        ImageDraw.Draw(t).text((size, size), c, 255, font=f, anchor='mm')
        t = t.rotate(90 - a, resample=Image.BICUBIC)
        x, y = cx + math.cos(math.radians(a)) * r, cy + math.sin(math.radians(a)) * r
        im.paste(GOLD, (int(x - size), int(y - size)), t)
        a -= math.degrees(w / r) / 2


def line(d, pts, w):
    d.line(pts, GOLD, w, joint='curve')


def blackjack():
    # x -1.28..1.28, z -0.4..1.2 : 640 px / m; the players sit at +z and read the print from there (letters upright for them)
    s = 640
    im = cloth(int(2.56 * s), int(1.6 * s), (18, 74, 46), 3)
    d = ImageDraw.Draw(im)
    X = lambda x: (x + 1.28) * s
    Y = lambda z: (z + 0.4) * s
    for i in range(5):
        a = math.radians(155 + (25 - 155) * i / 4)
        x, y = X(math.cos(a) * 0.82), Y(math.sin(a) * 0.82)
        for r, w in ((0.07, 6), (0.058, 2)):
            d.ellipse([x - r * s, y - r * s, x + r * s, y + r * s], outline=GOLD, width=w)
    for r, w in ((0.5, 5), (0.33, 5)):
        pts = [(X(math.cos(math.radians(a)) * r * 1.12), Y(-0.04 + math.sin(math.radians(a)) * r)) for a in range(22, 159, 2)]
        line(d, pts, w)
    im2 = im
    arc_text(im2, 'BLACKJACK PAYS 3 TO 2', X(0), Y(-0.04), 0.43 * s, 44, 90, 1.12)
    arc_text(im2, 'Dealer stands on 17', X(0), Y(-0.04), 0.27 * s, 26, 90, 1.05)
    im.save('assets/casino/felt_blackjack.png')


def holdem():
    s = 600
    im = cloth(int(2.7 * s), int(1.7 * s), (24, 40, 84), 5)
    d = ImageDraw.Draw(im)
    X = lambda x: (x + 1.35) * s
    Y = lambda z: (z + 0.85) * s
    for k, w in ((0.7, 7), (0.685, 2)):
        d.ellipse([X(-1.35 * k), Y(-0.85 * k), X(1.35 * k), Y(0.85 * k)], outline=GOLD, width=w)
    for i in range(5):
        x, z = -0.15 + 0.075 * i, -0.05
        d.rounded_rectangle([X(x - 0.034), Y(z - 0.047), X(x + 0.034), Y(z + 0.047)], 8, outline=GOLD, width=3)
    f = ImageFont.truetype(FONT, 54)
    d.text((X(0), Y(-0.24)), 'THE SALT LICK', GOLD, font=f, anchor='mm')
    d.text((X(0), Y(0.36)), "no limit  -  no mercy", GOLD, font=ImageFont.truetype(FONT, 26), anchor='mm')
    im.save('assets/casino/felt_holdem.png')


blackjack()
holdem()
