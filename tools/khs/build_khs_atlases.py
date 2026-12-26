# D-218 S: Kearney High's own pictures, all drawn here (no outside art): posters.png (8 x 6 cells: posters, notices, papers), boards.png (2 x 8 chalkboard
# writings), books.png (4 shelves of spines), signs.png (door plates). Cell numbers: tools/landmarks/khs/khs_props.gd. Run: python3 tools/khs/build_khs_atlases.py
import random, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = "assets/khs/"
F = lambda n, s: ImageFont.truetype("assets/fonts/%s.ttf" % n, s)
random.seed(218); NP = np.random.default_rng(218)

def noise(w, h, cell, seed=0):
    g = np.random.default_rng(seed).random((max(2, h // cell), max(2, w // cell)))
    g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((w + w // max(1, g.shape[1] - 1), h + h // max(1, g.shape[0] - 1)), Image.BICUBIC)
    return np.asarray(im.crop((0, 0, w, h)), dtype=np.float32) / 255

def fit(d, text, font, box, fill, maxs=90, align="center", sp=1.05):
    x0, y0, x1, y1 = box
    for s in range(maxs, 7, -1):
        f = F(font, s); w = max(d.textlength(l, font=f) for l in text.split("\n")); h = s * sp * len(text.split("\n"))
        if w <= x1 - x0 and h <= y1 - y0: break
    y = y0 + (y1 - y0 - h) / 2
    for l in text.split("\n"):
        w = d.textlength(l, font=f)
        d.text((x0 + ((x1 - x0 - w) / 2 if align == "center" else 0), y), l, font=f, fill=fill); y += s * sp

# --- posters: title, body, paper colour, ink, art
def art(d, kind, W, y0, y1, ink, ink2):
    cx, cy = W / 2, (y0 + y1) / 2; r = (y1 - y0) / 2 * .92
    if kind == "paw":
        d.ellipse([cx - r * .5, cy - r * .1, cx + r * .5, cy + r * .75], fill=ink)
        for a in (-60, -22, 22, 60): x = cx + math.sin(math.radians(a)) * r * .75; y = cy - math.cos(math.radians(a)) * r * .62 + r * .12; d.ellipse([x - r * .19, y - r * .26, x + r * .19, y + r * .22], fill=ink)
    elif kind == "sun":
        for i in range(16):
            a = math.pi * i / 8; d.polygon([(cx + math.cos(a - .09) * r * .5, cy + math.sin(a - .09) * r * .5), (cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(a + .09) * r * .5, cy + math.sin(a + .09) * r * .5)], fill=ink)
        d.ellipse([cx - r * .45, cy - r * .45, cx + r * .45, cy + r * .45], fill=ink2)
    elif kind == "desk":
        d.rectangle([cx - r, cy - r * .1, cx + r, cy + r * .08], fill=ink); [d.line([cx + s * r * .8, cy, cx + s * r * .9, cy + r * .9], fill=ink, width=7) for s in (-1, 1)]
        d.ellipse([cx - r * .2, cy + r * .1, cx + r * .2, cy + r * .5], fill=ink2); d.rectangle([cx - r * .3, cy + r * .5, cx + r * .3, cy + r * .9], fill=ink2)
    elif kind == "atom":
        for a in (0, 60, 120):
            e = Image.new("L", (300, 300)); ImageDraw.Draw(e).ellipse([20, 105, 280, 195], outline=255, width=8); e = e.rotate(a, Image.BICUBIC).resize((int(2 * r), int(2 * r))); d._image.paste(Image.new("RGB", e.size, ink), (int(cx - r), int(cy - r)), e)
        d.ellipse([cx - 13, cy - 13, cx + 13, cy + 13], fill=ink2)
    elif kind == "book":
        d.polygon([(cx, cy - r * .4), (cx + r, cy - r * .65), (cx + r, cy + r * .45), (cx, cy + r * .7)], fill=ink); d.polygon([(cx, cy - r * .4), (cx - r, cy - r * .65), (cx - r, cy + r * .45), (cx, cy + r * .7)], fill=ink2)
    elif kind == "face":
        d.ellipse([cx - r * .5, cy - r * .85, cx + r * .5, cy + r * .35], fill=ink); d.pieslice([cx - r * .95, cy + r * .3, cx + r * .95, cy + r * 1.9], 180, 360, fill=ink)
    elif kind == "stop": d.regular_polygon((cx, cy, r), 8, rotation=22.5, fill=ink); d.rectangle([cx - r * .6, cy - r * .12, cx + r * .6, cy + r * .12], fill=ink2)
    elif kind == "bar":
        for i, h in enumerate((.3, .5, .42, .8, .1)): d.rectangle([cx - r * 1.1 + i * r * .46, cy + r * .8 - h * r * 1.6, cx - r * 1.1 + i * r * .46 + r * .34, cy + r * .8], fill=ink if i < 4 else ink2)
        d.line([cx - r * 1.25, cy + r * .82, cx + r * 1.25, cy + r * .82], fill=ink, width=4)
    elif kind == "photo":
        d.rectangle([20, y0, W - 20, y1], fill=ink2)
        for i in range(4): x = 48 + i * (W - 96) / 3.; d.ellipse([x - 16, cy - 32, x + 16, cy + 4], fill=ink); d.pieslice([x - 30, cy + 2, x + 30, cy + 80], 180, 360, fill=ink)
    elif kind == "lines":
        y = y0
        while y < y1 - 5: d.line([24, y, W - 24 - random.random() * W * .35, y], fill=ink, width=3); y += 13
    elif kind == "grid":
        for i in range(6): d.line([24, y0 + i * (y1 - y0 - 2) / 5, W - 24, y0 + i * (y1 - y0 - 2) / 5], fill=ink, width=2)
        for i in range(6): d.line([24 + i * (W - 48) / 5, y0, 24 + i * (W - 48) / 5, y1 - 2], fill=ink, width=2)
        for i in range(9): x = 24 + (random.randrange(5) + .5) * (W - 48) / 5; y = y0 + (random.randrange(5) + .5) * (y1 - y0) / 5; d.text((x - 7, y - 11), "X", font=F("marker", 18), fill=ink2)
    elif kind == "ball": d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=ink); d.arc([cx - r * 1.7, cy - r, cx - r * .3, cy + r], -65, 65, fill=ink2, width=5); d.arc([cx + r * .3, cy - r, cx + r * 1.7, cy + r], 115, 245, fill=ink2, width=5); d.line([cx - r, cy, cx + r, cy], fill=ink2, width=5)
    elif kind == "masks":
        for s in (-1, 1): x = cx + s * r * .55; d.pieslice([x - r * .5, cy - r * .9, x + r * .5, cy + r * .9], 0, 180, fill=ink if s < 0 else ink2); d.rectangle([x - r * .5, cy - r * .6, x + r * .5, cy + 2], fill=ink if s < 0 else ink2)
    elif kind == "food": d.ellipse([cx - r * 1.2, cy - r * .5, cx + r * 1.2, cy + r * .8], fill=ink2); d.pieslice([cx - r * .8, cy - r * .8, cx + r * .8, cy + r * .7], 180, 360, fill=ink)
    elif kind == "earth": d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=ink); [d.ellipse([cx + x * r, cy + y * r, cx + (x + a) * r, cy + (y + b) * r], fill=ink2) for x, y, a, b in ((-.7, -.5, .7, .6), (.1, -.1, .6, .8), (-.3, .5, .4, .3))]
N, B, R, K, G, C = (28, 48, 100), (30, 90, 150), (165, 40, 34), (40, 38, 36), (40, 98, 62), (225, 216, 192)
Y, O, P, W_ = (222, 176, 52), (208, 108, 40), (102, 54, 110), (238, 234, 222)
PO = [("GO BEARCATS", "FRIDAY 7 PM\nHOME", N, Y, "paw", W_), ("HANG IN\nTHERE", "FIVE MORE\nYEARS", C, G, "sun", O), ("DUCK\nAND COVER", "THE DESK IS\nCERTIFIED", Y, K, "desk", R), ("SCIENCE!", "IT WAS SCIENCE\nTHAT DID THIS", W_, B, "atom", R),
("READ", "THE EVACUATION\nPLAN", G, W_, "book", C), ("VOTE KYLE", "HE HAS A PLAN\n(HE HAD A PLAN)", R, W_, "face", Y), ("NO RUNNING", "UNLESS\nCHASED", W_, R, "stop", W_), ("ATTENDANCE", "WE CAN\nDO BETTER", W_, B, "bar", R),
("CLASS PHOTO", "FRONT ROW:\nMISSING", C, K, "photo", (150, 140, 120)), ("LOST CAT", "ANSWERS TO\nNOTHING", W_, K, "face", K), ("CHESS CLUB", "NOW A\nMILITIA", K, W_, "stop", R), ("BASKETBALL", "TRYOUTS\nBRING ARMOR", O, K, "ball", K),
("SPRING PLAY", "OUR TOWN\n(WHAT IS LEFT)", P, Y, "masks", W_), ("TODAY'S LUNCH", "MEAT.\nDO NOT ASK", W_, G, "food", O), ("EARTH DAY", "POSTPONED", C, G, "earth", B), ("PROM", "A NIGHT TO\nSURVIVE", P, W_, "sun", Y),
("HALL PASS", "GOOD FOR ONE\nBATHROOM", Y, K, "lines", K), ("MISSING", "LAST SEEN IN\nTHE GYM", W_, K, "face", K), ("MISSING", "WENT TO THE\nOFFICE", W_, K, "face", K), ("SCHEDULE", "PERIOD 9:\nSURVIVAL", W_, K, "grid", R),
("BE KIND", "RELOAD\nQUIETLY", (120, 170, 190), W_, "sun", N), ("WASH YOUR\nHANDS", "OF THE WHOLE\nTHING", W_, B, "food", B), ("GEOMETRY", "FIND X.\nX IS ARMED", N, W_, "stop", B), ("FIRE DRILL", "THIS IS\nNOT ONE", R, W_, "sun", Y),
("PERIODIC\nTABLE", "ABRIDGED", C, N, "grid", R), ("EYE CHART", "E\nF P\nT O Z\nR U N", W_, K, None, K), ("THE HUMAN\nBODY", "MOSTLY\nREPLACEABLE", C, R, "face", R), ("FOOD\nPYRAMID", "CANS", W_, O, "bar", G),
("NOTICE", "ALL TARDIES\nREPORT TO\nMR. CONNER", W_, K, "lines", R), ("LIBRARY", "OVERDUE FINES:\n$4,182 AND\nCLIMBING", C, G, "book", O), ("WRESTLING", "STATE CHAMPS\nX4", N, Y, "ball", W_), ("YEARBOOK", "SIGN MINE\nWHILE YOU CAN", Y, R, "photo", K),
("STUDENT OF\nTHE MONTH", "STILL\nPAM", B, W_, "face", Y), ("KANSAS", "WHY", Y, B, "earth", R), ("FFA", "THE COWS\nWON", G, Y, "paw", W_), ("MATHLETES", "WE DID NOT\nSEE THIS\nCOMING", W_, P, "bar", R),
("CAREER DAY", "SCAVENGER\nGUARD\nBAIT", O, W_, "face", K), ("BAKE SALE", "2 CAPS\nCASH ONLY", (225, 160, 170), R, "food", W_), ("CHOIR", "SING LIKE\nNOBODY IS\nHUNTING", N, W_, "masks", C), ("DETENTION", "IS A STATE\nOF MIND", K, R, "stop", W_)]
paper = [(236, 230, 212), (230, 226, 214), (214, 206, 170), (206, 220, 226), (238, 214, 206), (228, 220, 196), (216, 226, 204), (232, 226, 214)]
CW, CH = 256, 341
im = Image.new("RGB", (2048, 2048), (120, 90, 60))
for i in range(48):
    c = Image.new("RGB", (CW, CH), (255, 255, 255)); d = ImageDraw.Draw(c)
    if i < 40:
        t, b, bg, ink, a, i2 = PO[i]; d.rectangle([0, 0, CW, CH], fill=bg); d.rectangle([9, 9, CW - 10, CH - 10], outline=ink, width=3)
        fit(d, t, random.choice(["anton", "bebas", "alfa_slab", "staatliches", "oswald"]), (20, 18, CW - 20, 92), ink)
        if a: art(d, a, CW, 104, 224, ink, i2)
        fit(d, b, random.choice(["oswald", "bebas", "roboto_condensed"]), (22, 234 if a else 100, CW - 22, CH - 20), ink, 44)
    else:
        d.rectangle([0, 0, CW, CH], fill=paper[i - 40])
        ink = [(60, 60, 80), (150, 40, 40), (40, 60, 120)][i % 3]
        for j in range(17): d.line([0, 44 + j * 17, CW, 44 + j * 17], fill=(170, 190, 205), width=1)
        d.line([34, 0, 34, CH], fill=(205, 140, 140), width=1)
        txt = ["I will not\nfeed the\nbiology lab.\n" * 3, "F-\nsee me\n(if alive)", "Dear Diary,\nday 212.\nThey took\nthe vending\nmachine.", "Q: 6 x 7\nA: yes", "MOM\nI am in the\nlibrary.\nupstairs.\nbring soup.", "x = 4\nx = 4\nx = teeth", "THE GYM\nIS NOT SAFE\nDON'T TRUST\nTHE WHISTLE", "to do:\n- water\n- door\n- door\n- DOOR"][i - 40]
        fit(d, txt, "marker", (42, 40, CW - 14, CH - 20), ink, 40, "left", 1.18)
    a = np.asarray(c, dtype=np.float32); n = noise(CW, CH, 40, i); m = noise(CW, CH, 6, 100 + i)
    a = a * (0.80 + 0.22 * n + 0.06 * m)[..., None]
    fade = np.array([1.0, .97, .88]); a = a * fade * .92 + np.array([24, 20, 12]); 
    if i % 3 == 0: yy = int(CH * (.3 + .4 * random.random())); a[yy:yy + 2] *= .8; a[yy + 2:yy + 3] = np.minimum(255, a[yy + 2:yy + 3] * 1.12)   # a fold
    if i % 4 == 1:  # a water stain
        X, Y_ = np.meshgrid(np.arange(CW), np.arange(CH)); D = np.hypot(X - random.random() * CW, Y_ - random.random() * CH) + 30 * n; a *= (1 - .22 * np.exp(-((D - 70) / 5) ** 2) - .07 * (D < 70))[..., None]
    im.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), ((i % 8) * 256, (i // 8) * 341))
im.save(OUT + "posters.png")

# --- chalkboards, 1024 x 256 each
BO = [("FRENCH REVOLUTION\n1789: bread\n1792: no bread\n2nd bomb: no France", "l"), ("I WILL NOT RUN FROM THE HALL MONITORS\n" * 6, "l"), ("  x + y = 9 cans\n  3x - y = 3 cans\n  x = 3   y = 6\n  who ate y", "l"), ("DAY 41   water: 12 L   people: 9\nDAY 58   water: 6 L    people: 7\nDAY 63   water: 9 L    people: 4\nDAY 64   we are leaving. take the stairs.", "l"),
("DO NOT OPEN\nTHE DOOR\nFOR MR. HALE", "c"), ("MENU\nmonday: beans\ntuesday: beans, but sad\nwednesday: ???", "l"), ("PHOTOSYNTHESIS\nlight + water + CO2 -> plant\nplant + glow -> plant that hates you", "l"), ("FINAL EXAM   9:00 - 11:00\nNO TALKING.  EYES ON YOUR OWN PAPER.\nTIME LEFT: 0:04", "c"),
("H2O2 + KI -> foam\nfoam + Todd -> no eyebrows\nWEAR YOUR GOGGLES", "l"), ("DETENTION\n1. sit  2. be quiet  3. be collected\nthe Suits come on Thursdays - H.C.", "l"), ("a^2 + b^2 = c^2\ndistance to the fence = 212 m\nzombie: 1.4 m/s     you: 5 m/s\nyou have to be right once", "l"), ("Allegro con molto panico\nALTOS: you are the loud ones. stop.", "c"),
("REFUND POLICY\nno", "c"), ("SAFETY RULES\n1. safety glasses\n2. ten fingers in\n3. ten fingers out", "l"), ("PLAY 14: 'RUN'\nPLAY 15: 'RUN FASTER'\nPLAY 16: see play 14", "l"), ("GOODBYE CLASS OF '21\nyou were all fine", "c")]
im = Image.new("RGB", (2048, 2048))
for i, (t, al) in enumerate(BO):
    base = noise(1024, 256, 90, 300 + i); fine = noise(1024, 256, 14, 330 + i)
    col = np.array([44, 66, 54] if i % 3 else [46, 50, 52], dtype=np.float32)
    sw = Image.new("L", (1024, 256)); sd = ImageDraw.Draw(sw)   # the eraser's arcs
    for j in range(26): x, y, r = random.random() * 1024, 330 + random.random() * 80, 150 + random.random() * 260; sd.arc([x - r, y - r, x + r, y + r], 215, 325, fill=random.randrange(20, 70), width=26)
    sw = np.asarray(sw.filter(ImageFilter.GaussianBlur(9)), dtype=np.float32) / 255
    a = col * (.8 + .3 * base)[..., None] + (sw * 75 * (.5 + fine) + 9 * fine)[..., None]
    tx = Image.new("L", (1024, 256)); td = ImageDraw.Draw(tx); fit(td, t.strip("\n"), "marker", (40, 14, 984, 238), 235, 74, "center" if al == "c" else "left", 1.12)
    if i in (2, 10): td.polygon([(780, 210), (960, 210), (960, 70)], outline=220, width=5); td.text((860, 214), "b", font=F("marker", 30), fill=220)
    if i == 6: td.ellipse([830, 40, 940, 130], outline=230, width=6); td.line([885, 130, 885, 220], fill=230, width=6); td.line([860, 75, 872, 90], fill=230, width=6); td.line([910, 75, 898, 90], fill=230, width=6); td.arc([858, 92, 912, 124], 180, 360, fill=230, width=5)
    if i == 14: [td.text((620 + random.random() * 330, 30 + random.random() * 160), c, font=F("marker", 40), fill=230) for c in "XXXOOOO"]; td.line([650, 200, 760, 90, 900, 60], fill=230, width=5)
    tn = np.asarray(tx.rotate(random.uniform(-.8, .8)).filter(ImageFilter.GaussianBlur(.7)), dtype=np.float32) / 255 * (.55 + .6 * noise(1024, 256, 3, 360 + i))
    a = a * (1 - tn[..., None]) + np.array([226, 224, 210]) * tn[..., None]
    im.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)), ((i % 2) * 1024, (i // 2) * 256))
im.save(OUT + "boards.png")

# --- books: 4 rows of spines, 1024 x 256 each row, black gaps on top
im = Image.new("RGB", (1024, 1024), (16, 12, 9)); d = ImageDraw.Draw(im)
pal = [(112, 40, 34), (38, 58, 92), (46, 84, 58), (150, 122, 66), (72, 50, 38), (120, 116, 104), (60, 60, 66), (146, 88, 44), (86, 60, 96), (178, 168, 142)]
for r in range(4):
    x = 0
    while x < 1024:
        if random.random() < .05: x += random.randrange(20, 60); continue
        w = random.randrange(13, 34); h = random.randrange(168, 240); c = random.choice(pal); y = r * 256 + 256 - h
        k = random.uniform(.75, 1.15); c = tuple(int(v * k) for v in c)
        d.rectangle([x, y, x + w - 2, r * 256 + 255], fill=c); d.line([x, y, x, r * 256 + 255], fill=tuple(int(v * .55) for v in c), width=2); d.line([x + w // 3, y, x + w // 3, r * 256 + 255], fill=tuple(min(255, int(v * 1.25)) for v in c), width=1)
        g = (200, 176, 110) if random.random() < .5 else (210, 206, 196)
        for q in (.12, .2, .82): d.line([x + 2, y + h * q, x + w - 4, y + h * q], fill=g, width=2)
        d.rectangle([x + 4, y + h * .3, x + w - 6, y + h * (.45 + .25 * random.random())], fill=tuple(int(v * .6 + 60) for v in c)); x += w
a = np.asarray(im, dtype=np.float32) * (.75 + .35 * noise(1024, 1024, 30, 9))[..., None]; Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(OUT + "books.png")

# --- the plates beside the doors: 4 x 24 cells in the order of the rooms in the plan
import json
plan = json.load(open("data/landmarks/kearney_high_plan.json"))
im = Image.new("RGB", (1024, 1536), (60, 60, 60)); d = ImageDraw.Draw(im); up = 200; dn = 100
for i, r in enumerate(plan["rooms"]):
    x, y = (i % 4) * 256, (i // 4) * 64; d.rectangle([x, y, x + 255, y + 63], fill=(24, 40, 84)); d.rectangle([x + 3, y + 3, x + 252, y + 60], outline=(196, 190, 170), width=2)
    if r["level"] == "U": up += 1; n = up
    else: dn += 1; n = dn
    d.rectangle([x + 6, y + 6, x + 66, y + 57], fill=(200, 160, 50)); fit(d, str(n), "oswald", (x + 8, y + 6, x + 64, y + 54), (24, 34, 66), 40)
    fit(d, r.get("plate", r["name"].split(" (")[0]).upper(), "oswald", (x + 72, y + 8, x + 248, y + 54), (236, 232, 218), 34)
a = np.asarray(im, dtype=np.float32) * (.72 + .36 * noise(1024, 1536, 60, 77))[..., None]; Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(OUT + "signs.png")
print("ok")
