# make_textures.py - D-219: textures of the Bunge elevator. 1) CC0 Poly Haven concrete_wall_006 and corrugated_iron_03 -> assets/textures/{silo_form,w_iron_sheet},
# 2) letters.png: the word on the silos, one letter a silo, 3) chalk.png: Dorn's maths on the headhouse wall. Prints the linear means for worn_materials.json.
# Run: python3 make_textures.py <folder with the Poly Haven downloads> <project folder>
import sys, os, random, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
SRC, PRJ = sys.argv[1], sys.argv[2]; T = PRJ + '/assets/textures/'; F = PRJ + '/assets/fonts/'
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
for src, dst, arm in (('concrete_wall_006', 'silo_form', False), ('corrugated_iron_03', 'w_iron_sheet', True)):
    a = Image.open(f'{SRC}/{src}/diffuse.jpg').convert('RGB').resize((1024, 1024)); a.save(T + dst + '/albedo.jpg', quality=92)
    Image.open(f'{SRC}/{src}/nor_gl.jpg').convert('RGB').resize((1024, 1024)).save(T + dst + '/normal.jpg', quality=93)
    r = Image.open(f'{SRC}/{src}/rough.jpg').convert('L').resize((1024, 1024)); m = lin(np.asarray(a) / 255.).reshape(-1, 3).mean(0)
    print(dst, 'mean', [round(float(x), 4) for x in m], 'rough', round(float(np.asarray(r).mean() / 255), 3))
    if arm:
        Image.merge('RGB', (Image.open(f'{SRC}/{src}/ao.jpg').convert('L').resize((1024, 1024)), r, Image.new('L', (1024, 1024), 0))).save(T + dst + '/arm.jpg', quality=92)
# letters: 5 cells of 5.85 x 6.6 m
W, H = 1280, 288; im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(F + 'overpass.ttf', 330)
for i, c in enumerate('BUNGE'):
    b = d.textbbox((0, 0), c, font=f, stroke_width=7); g = Image.new('L', (b[2] - b[0], b[3] - b[1]), 0)
    ImageDraw.Draw(g).text((-b[0], -b[1]), c, font=f, fill=255, stroke_width=7, stroke_fill=255); g = g.resize((172, 252), Image.LANCZOS); im.paste(g, (i * 256 + 42, 18))
im.filter(ImageFilter.GaussianBlur(.8)).save(T + 'elevator_art/letters.png')
# chalk
random.seed(219); W, H = 2048, 1024; im = Image.new('L', (W, H), 0); d = ImageDraw.Draw(im); fn = lambda s: ImageFont.truetype(F + 'marker.ttf', s)
def t(x, y, s, size=34, rot=0, v=215):
    g = Image.new('L', (int(size * len(s) * .75) + 40, size * 2), 0); ImageDraw.Draw(g).text((8, 8), s, font=fn(size), fill=v); g = g.rotate(rot + random.uniform(-1.6, 1.6), expand=True, resample=Image.BICUBIC); im.paste(255, (x, y), g)
def wob(p, w=4, v=205):
    q = []
    for a, b in zip(p, p[1:]):
        n = max(2, int(math.dist(a, b) / 14))
        q += [(a[0] + (b[0] - a[0]) * i / n + random.uniform(-1.6, 1.6), a[1] + (b[1] - a[1]) * i / n + random.uniform(-1.6, 1.6)) for i in range(n)]
    d.line(q + [p[-1]], fill=v, width=w, joint='curve')
t(40, 24, 'THE SIGNAL IS NOT NOISE.', 58); wob([(44, 108), (660, 100)], 5)
for i, s in enumerate(['f0 = 4.625 MHz', 'burst  1.7 s   gap 41 s', '41 is prime. of course it is.', 'S/N = 10 log (Ps / Pn) = 23 dB', 'E = 1/2 C V^2', 'F = B I L   ->   3.1 km/s', 'd = 2 pi (R + h) / T', 'sum 1/n^2 = pi^2 / 6   (for calm)']): t(56, 140 + i * 62, s, 38)
# waterfall of the transmission
x0, y0 = 760, 70
wob([(x0, y0), (x0, y0 + 380), (x0 + 560, y0 + 380)], 5)
for i in range(9):
    for j in range(13):
        if (i * 5 + j * j) % 7 < 3: d.rectangle([x0 + 20 + j * 42, y0 + 14 + i * 40, x0 + 20 + j * 42 + random.randint(18, 36), y0 + 14 + i * 40 + 20], fill=random.randint(120, 200))
t(x0 + 120, y0 + 392, 'time ->', 32); t(x0 + 20, y0 - 58, 'frame 0  frame 1  frame 2  (they repeat)', 30)
# town map with three relays
c = (1650, 260); wob([(1400, 420), (1540, 400), (1700, 430), (1900, 395), (2010, 410)], 7, 150); t(1420, 436, 'river', 28)
P = [(1440, 230), (1640, 90), (1930, 250)]; me = (1720, 210)
for p in P: d.ellipse([p[0] - 16, p[1] - 16, p[0] + 16, p[1] + 16], outline=220, width=5); wob([p, me], 3, 170)
d.polygon([(me[0], me[1] - 30), (me[0] - 24, me[1] + 16), (me[0] + 24, me[1] + 16)], outline=235); t(me[0] + 20, me[1] - 20, 'ME', 40)
for p, s in zip(P, 'ABC'): t(p[0] - 14, p[1] + 18, s, 44)
t(1400, 20, '3 relays. 120 deg. not negotiable.', 34)
# coil gun sketch
y = 720; wob([(80, y), (900, y)], 6); wob([(80, y + 60), (900, y + 60)], 6)
for i in range(9): x = 150 + i * 80; d.ellipse([x, y - 40, x + 34, y + 100], outline=205, width=4)
wob([(910, y + 30), (1080, y + 30)], 4); wob([(1050, y + 12), (1082, y + 30), (1050, y + 48)], 4); t(120, y + 112, 'stage n fires at x = n L - v t      8 x 40 F', 36); t(700, y - 100, 'one shot. everything in line.', 36)
t(1180, 560, 'DAYS SINCE SOMEONE ELSE WAS RIGHT', 38)
for g in range(24): x = 1190 + g * 34 + (g // 5) * 10; y1 = 640; wob([(x, y1), (x + 3, y1 + 70)], 5) if g % 5 != 4 else wob([(x - 150, y1 + 62), (x - 8, y1 + 6)], 5)
t(1200, 760, 'checkmate in 6 (me vs. me)', 40); t(1200, 840, 'population model:  dN/dt = -bN + hope', 36); t(1240, 900, 'hope = small, > 0', 36); t(120, 930, 'wash hands. label coffee. do NOT mix up with flux.', 32)
a = np.asarray(im).astype(np.float32); n = np.asarray(Image.fromarray(np.random.default_rng(3).integers(0, 255, (512, 1024), np.uint8)).resize((W, H), Image.BICUBIC)).astype(np.float32) / 255
a = a * np.clip(.35 + n * 1.0, 0, 1); im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); s = im.filter(ImageFilter.GaussianBlur(14)); a = np.maximum(np.asarray(im), np.asarray(s) * .55)
out = np.dstack([np.full((H, W), 232, np.uint8), np.full((H, W), 230, np.uint8), np.full((H, W), 220, np.uint8), a.astype(np.uint8)]); Image.fromarray(out, 'RGBA').save(T + 'elevator_art/chalk.png'); print('ok')
