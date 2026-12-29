#!/usr/bin/env python3
"""build_brick_prints.py - D-227 the printed things of downtown (The Bricks): rows of book spines, covers, records, fight posters, the barber's prices, the soda fountain's board, sheet music, piano keys,
paintings of the museum, cards in shop windows, flyers. All drawn here, our own; every name is made up. Writes assets/places/brick_prints.png (2048 x 2560) and
data/landmarks/brick_prints.json {name: [x, y, w, h (0..1), aspect]}. Usage: python3 tools/bricks/build_brick_prints.py (project root); then import."""
import json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
N, M = 2048, 2560; random.seed(1915); LIST = []; FONT = lambda f, s: ImageFont.truetype("assets/fonts/%s.ttf" % f, s)
put = lambda name, im: LIST.append((name, im))


def aged(im, seed, dirt=.5, edge=.25):
    g = np.random.default_rng(seed); w, h = im.size
    n = np.asarray(Image.fromarray((g.random((h // 40 + 2, w // 40 + 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(float)[..., None] / 255
    a = np.asarray(im).astype(float) / 255; a = a * (1 - dirt * .45 * np.clip(n * 1.8 - .8, 0, 1)) * (.91 + .09 * g.random((h, w, 1)))
    yy, xx = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(xx, w - xx) / w, np.minimum(yy, h - yy) / h)[..., None]; a *= 1 - edge + edge * np.clip(e * 9, 0, 1)
    return Image.fromarray((np.clip(a * np.array([1, .96, .87]), 0, 1) * 255).astype(np.uint8))


def text(d, x, y, t, f, s, fill, anchor="mm", fit=None):
    ft = FONT(f, s)
    while fit and d.textlength(t, font=ft) > fit and s > 7: s -= 1; ft = FONT(f, s)
    d.text((x, y), t, font=ft, fill=fill, anchor=anchor)


def new(w, h, c): im = Image.new("RGB", (w, h), c); return im, ImageDraw.Draw(im)


COL = [(96, 30, 26), (34, 52, 78), (40, 70, 50), (120, 92, 44), (60, 44, 36), (150, 138, 112), (78, 34, 54), (30, 30, 34), (142, 76, 34), (62, 82, 92), (104, 108, 92), (164, 150, 118)]
WORDS = ["PLATTE", "CORN", "SOD", "RAILS", "HYMNS", "WIND", "LAW", "HOGS", "POEMS", "DUST", "TAXES", "BIRDS", "WELLS", "OZ", "KNOTS", "RIVER", "ATLAS", "SOUP", "GERMS", "LOVE", "FROST", "MAPS", "STARS", "BEES", "WAR", "SONGS"]


def spines(seed, thin=False):
    random.seed(seed); w, h = 640, 158; im, d = new(w, h, (16, 13, 11)); x = 2
    while x < w - 6:
        if random.random() < .06: x += random.randint(8, 34); continue
        bw = random.randint(9, 22) if not thin else random.randint(5, 12); bh = random.randint(108, 152); c = random.choice(COL); f = random.uniform(.8, 1.2); c = tuple(int(min(255, v * f)) for v in c); y = h - bh
        if random.random() < .06:  # leans
            d.polygon([(x, h), (x + bw, h), (x + bw + 14, y + 4), (x + 14, y)], fill=c); x += bw + 16; continue
        d.rectangle([x, y, x + bw - 1, h], fill=c); d.line([x, y, x, h], fill=tuple(int(v * .6) for v in c)); d.line([x + bw // 3, y, x + bw // 3, h], fill=tuple(min(255, int(v * 1.18)) for v in c))
        gold = (182, 156, 92) if sum(c) < 330 else (50, 40, 34)
        for yy in (y + 9, y + 14, h - 18): d.line([x + 1, yy, x + bw - 2, yy], fill=gold)
        if bw > 11:
            t = Image.new("L", (bh - 40, bw), 0); td = ImageDraw.Draw(t); td.text(((bh - 40) // 2, bw // 2), random.choice(WORDS), font=FONT("oswald", bw - 4), fill=220, anchor="mm"); t = t.rotate(270, expand=True); im.paste(gold, (x, y + 18), t)
        x += bw + (1 if random.random() < .3 else 0)
    return aged(im, seed, .5, .1)


for i in range(8): put("spines_%d" % i, spines(100 + i, i == 7))


def cover(seed, title, sub, c, motif):
    im, d = new(150, 214, c); lite = tuple(min(255, int(v * 1.9 + 40)) for v in c)
    if motif == "silo": d.rectangle([54, 70, 74, 140], fill=lite); d.rectangle([78, 60, 98, 140], fill=lite); d.rectangle([20, 140, 130, 144], fill=lite)
    if motif == "sun": d.ellipse([45, 60, 105, 120], fill=lite); [d.line([10, 126 + 6 * k, 140, 126 + 6 * k], fill=lite, width=2) for k in range(4)]
    if motif == "crane": d.arc([40, 60, 110, 130], 180, 360, fill=lite, width=5); d.line([75, 60, 60, 40], fill=lite, width=4); d.line([60, 100, 60, 146], fill=lite, width=2); d.line([88, 100, 88, 146], fill=lite, width=2)
    if motif == "wheel": d.ellipse([42, 62, 108, 128], outline=lite, width=6); [d.line([75, 95, 75 + 32 * math.cos(a), 95 + 32 * math.sin(a)], fill=lite, width=3) for a in np.arange(0, 6.3, .785)]
    if motif == "eye": d.ellipse([30, 74, 120, 116], outline=lite, width=4); d.ellipse([62, 80, 90, 110], fill=lite)
    d.rectangle([8, 8, 141, 205], outline=lite, width=2); text(d, 75, 30, title, "oswald", 26, lite, fit=122); text(d, 75, 176, sub, "oswald", 13, lite, fit=122); return aged(im, seed)


for i, q in enumerate([("SOD & STATIC", "A PRAIRIE RADIO READER", (52, 40, 70), "wheel"), ("FIFTY WAYS WITH CORN", "THE LADIES AID, 1961", (128, 92, 24), "sun"), ("CRANES AT DUSK", "A BIRDER'S YEAR", (40, 66, 80), "crane"), ("THE LONG FREIGHT", "A NOVEL", (96, 32, 26), "silo"), ("WHO TURNED THE LIGHTS OFF", "A MYSTERY", (28, 34, 30), "eye"), ("ACCOUNTS RECEIVABLE", "A LOVE STORY", (112, 60, 66), "sun")]): put("cover_%d" % i, cover(300 + i, *q))


def record(seed, a, b, c, c2, k):
    im, d = new(190, 190, c); random.seed(seed)
    if k == 0: [d.ellipse([95 - r, 104 - r, 95 + r, 104 + r], outline=c2, width=5) for r in (14, 30, 46, 62)]
    if k == 1: [d.polygon([(random.randint(0, 190), random.randint(40, 170)) for _ in range(3)], fill=tuple(int(v * random.uniform(.6, 1.2)) % 256 for v in c2)) for _ in range(8)]
    if k == 2: [d.rectangle([0, 60 + i * 14, 190, 66 + i * 14], fill=c2) for i in range(8)]; d.ellipse([60, 66, 130, 136], fill=c)
    if k == 3: d.rectangle([60, 60, 130, 170], fill=c2); d.ellipse([72, 74, 118, 128], fill=c); d.rectangle([50, 56, 140, 66], fill=c)
    text(d, 95, 24, a, "bebas", 32, c2, fit=176); text(d, 95, 176, b, "oswald", 13, c2, fit=170); return aged(im, seed)


for i, q in enumerate([("THE GRAIN ELEVATORS", "GOING UP", (150, 60, 34), (228, 206, 150), 0), ("LOW PRESSURE", "LIVE AT THE COOP", (34, 54, 82), (202, 180, 120), 1), ("NORMA JEAN & THE CULVERTS", "DRAINAGE", (60, 84, 58), (220, 206, 160), 2), ("TWIN ROTORS", "HAIL SEASON", (34, 30, 34), (190, 70, 50), 3), ("DALE", "JUST DALE", (170, 140, 80), (60, 36, 28), 3), ("THE UNION PACIFISTS", "SLOW FREIGHT", (100, 36, 50), (216, 190, 150), 0)]): put("record_%d" % i, record(400 + i, *q))


def poster(seed, w, h, bg, lines, ink, motif=None):
    im, d = new(w, h, bg)
    if motif == "gloves":
        for sx in (-1, 1): cx = w // 2 + sx * 52; d.ellipse([cx - 40, 150, cx + 40, 236], fill=(140, 30, 24)); d.rectangle([cx - 24, 226, cx + 24, 268], fill=(214, 204, 180)); d.ellipse([cx - sx * 34 - 15, 178, cx - sx * 34 + 15, 214], fill=(120, 24, 20))
    if motif == "belt": d.rectangle([20, 170, w - 20, 206], fill=(40, 30, 26)); d.ellipse([w // 2 - 46, 142, w // 2 + 46, 234], fill=(186, 150, 70)); text(d, w // 2, 188, "KC", "alfa_slab", 40, (60, 40, 24))
    if motif == "note": [d.ellipse([60 + 70 * i, 180 - 14 * i, 92 + 70 * i, 204 - 14 * i], fill=ink) for i in range(3)]; [d.line([90 + 70 * i, 192 - 14 * i, 90 + 70 * i, 120 - 14 * i], fill=ink, width=5) for i in range(3)]; d.line([90, 120, 230, 92], fill=ink, width=10)
    if motif == "cat": d.ellipse([w // 2 - 50, 130, w // 2 + 50, 220], fill=(90, 80, 70)); [d.polygon([(w // 2 + s * 46, 160), (w // 2 + s * 40, 100), (w // 2 + s * 8, 138)], fill=(90, 80, 70)) for s in (-1, 1)]; [d.ellipse([w // 2 + s * 20 - 7, 160, w // 2 + s * 20 + 7, 178], fill=(220, 210, 120)) for s in (-1, 1)]
    for y, t, f, s, *c in lines: text(d, w // 2, y, t, f, s, c[0] if c else ink, fit=w - 26)
    return aged(im, seed, .7)


R, K, CR = (150, 34, 26), (34, 28, 24), (222, 208, 176)
put("fight_a", poster(501, 280, 420, CR, [(38, "SATURDAY", "bebas", 60, R), (84, "NIGHT FIGHTS", "bebas", 46), (118, "ON THE MATS - 2219 CENTRAL", "oswald", 17), (300, "THE ACCOUNTANT", "bebas", 40, R), (332, "vs", "oswald", 18), (360, "BIG ROW", "bebas", 44, R), (400, "ENTRY: ONE CAN, UNOPENED", "oswald", 16)], K, "gloves"))
put("fight_b", poster(502, 280, 420, (34, 34, 38), [(40, "THE BELT", "bebas", 70, (206, 168, 84)), (92, "STILL HAS TO BE WON", "oswald", 22, CR), (290, "HOUSE RULES", "bebas", 34, (206, 168, 84)), (322, "NO GUNS. NO TEETH.", "oswald", 20, CR), (350, "NO CRYING ON THE MAT", "oswald", 20, CR), (392, "TAP MEANS TAP", "bebas", 36, R)], CR, "belt"))
put("barber_prices", poster(503, 260, 340, (218, 214, 198), [(34, "BARBER", "alfa_slab", 42, R), (78, "HAIRCUT ....... 4 CAPS", "oswald", 20), (108, "SHAVE ......... 3 CAPS", "oswald", 20), (138, "BOTH, STILL ... 7 CAPS", "oswald", 20), (168, "LICE .......... 2 CAPS", "oswald", 20), (198, "THE CHILLER ... ASK", "oswald", 20), (238, "NO ADVICE BEFORE NOON", "oswald", 16), (262, "NO POLITICS. NO KNIVES", "oswald", 16), (284, "BUT MINE.", "oswald", 16), (318, "NEXT!", "bebas", 34, R)], K))
put("soda_board", poster(504, 460, 300, (30, 44, 38), [(30, "SODA FOUNTAIN", "bebas", 50, (226, 214, 176)), (72, "GREEN RIVER ............ 2", "typewriter", 21), (100, "CHERRY PHOSPHATE ....... 2", "typewriter", 21), (128, "PINK LADY MALT ......... 4", "typewriter", 21), (156, "ROOT BEER FLOAT ........ 3", "typewriter", 21), (184, "HOT FUDGE (COLD) ....... 3", "typewriter", 21), (212, "BROMIDE ................ 1", "typewriter", 21), (250, "PIE: YESTERDAY'S", "oswald", 24, (214, 150, 110)), (280, "PLEASE RETURN THE SPOONS", "oswald", 16)], (214, 214, 196)))
put("rx_board", poster(505, 460, 120, (222, 214, 190), [(42, "PRESCRIPTIONS", "oswald", 56, (30, 70, 60)), (94, "FILLED WHILE YOU SIT AT THE FOUNTAIN", "oswald", 20)], K))
put("coffee_board", poster(506, 300, 420, (28, 28, 28), [(40, "TODAY", "marker", 44), (92, "COFFEE . . . 2", "marker", 28), (130, "STRONGER . . 3", "marker", 28), (168, "CHICORY . . 1", "marker", 28), (206, "HOT WATER . FREE", "marker", 28), (262, "BEANS FROM BEFORE", "marker", 25, (210, 160, 90)), (296, "WHEN THEY ARE GONE", "marker", 25, (210, 160, 90)), (330, "WE ARE GONE", "marker", 25, (210, 160, 90)), (386, "tips: ammo ok", "marker", 20)], (220, 216, 204)))
put("beer_board", poster(507, 300, 420, (40, 28, 22), [(38, "ON TAP", "alfa_slab", 42, (222, 178, 90)), (88, "CORNSTALKER ALE", "oswald", 26), (124, "PLATTE MUD PORTER", "oswald", 26), (160, "HAIL MARY IPA", "oswald", 26), (196, "SOMETHING RED", "oswald", 26), (232, "THE LAST KEG (ASK)", "oswald", 26), (300, "NO TABS", "bebas", 46, R), (346, "THE WORLD ENDED", "oswald", 20), (372, "PAY FIRST", "oswald", 20)], (222, 206, 170)))
put("missing_cat", poster(508, 260, 340, (226, 222, 208), [(40, "MISSING", "bebas", 62, R), (82, "ANSWERS TO 'SERGEANT'", "oswald", 19), (252, "LAST SEEN: ROOF OF", "oswald", 19), (276, "THE 2100 BLOCK", "oswald", 19), (312, "DO NOT SHOOT HIM", "oswald", 24, R)], K, "cat"))
put("show_flyer", poster(509, 260, 340, (196, 168, 88), [(40, "BASEMENT SHOW", "bebas", 46), (84, "BRING YOUR OWN CHAIR", "oswald", 18), (250, "NORMA JEAN", "bebas", 40, R), (282, "& THE CULVERTS", "bebas", 34, R), (320, "UNDER YANDA'S - WHEN IT'S DARK", "oswald", 14)], K, "note"))
put("market_flyer", poster(510, 260, 340, (150, 60, 40), [(44, "THE BRICKS", "alfa_slab", 40, CR), (90, "MARKET DAY", "bebas", 46, (232, 196, 110)), (140, "SATURDAY, IF THERE IS ONE", "oswald", 18, CR), (190, "SEED - SHOT - SOCKS", "oswald", 22, CR), (222, "SHARPENING - SONGS", "oswald", 22, CR), (268, "GUNS STAY HOLSTERED", "oswald", 22, (232, 196, 110)), (310, "SO DO OPINIONS", "oswald", 18, CR)], CR))
put("raider_notice", poster(511, 260, 340, (206, 196, 172), [(50, "THIS SIDE", "stencil", 40, R), (96, "OF CENTRAL", "stencil", 36, R), (140, "IS BRIX SIDE", "stencil", 34, R), (200, "THE OTHER SIDE", "stencil", 26), (232, "IS COPPERHEAD'S", "stencil", 26), (280, "THE MIDDLE IS", "stencil", 24), (312, "WHERE YOU DIE", "stencil", 26, R)], K))
put("radio_grid", poster(512, 340, 420, (214, 208, 190), [(30, "PROGRAM", "alfa_slab", 34, (36, 60, 90)), (70, "05:00 HOGS, CATTLE, SILENCE", "typewriter", 17), (98, "06:00 WEATHER (LOOK OUT)", "typewriter", 17), (126, "07:00 NAMES OF THE LIVING", "typewriter", 17), (154, "08:00 MUSIC", "typewriter", 17), (182, "12:00 NOON WHISTLE", "typewriter", 17), (210, "12:01 LOST AND FOUND", "typewriter", 17), (238, "15:12 *** DO NOT RELAY ***", "typewriter", 17, R), (266, "18:00 SWAP SHOP", "typewriter", 17), (294, "21:00 THE LONG FREIGHT", "typewriter", 17), (322, "22:00 NAMES, AGAIN", "typewriter", 17), (380, "IF YOU HEAR A HUM: TAKE THE", "typewriter", 15), (400, "HEADPHONES OFF. LEAVE.", "typewriter", 15)], K))
put("on_air", poster(513, 220, 84, (120, 20, 16), [(42, "ON AIR", "bebas", 68, (250, 226, 190))], CR))
put("pawn_rules", poster(514, 280, 340, (216, 206, 178), [(34, "PAWN", "alfa_slab", 44, R), (84, "WE HOLD IT 30 DAYS.", "oswald", 21), (112, "OR SO.", "oswald", 21), (152, "WEDDING RINGS: NO.", "oswald", 21), (180, "TOO MANY ALREADY.", "oswald", 17), (216, "GUNS: UNLOADED, PLEASE.", "oswald", 21), (244, "TROMBONES: PLEASE STOP.", "oswald", 21), (300, "ALL SALES FINAL", "bebas", 34, R)], K))
put("lib_hours", poster(515, 280, 340, (224, 220, 204), [(36, "LIBRARY", "oswald", 46, (36, 62, 80)), (84, "OPEN WHEN THE LAMP IS LIT", "oswald", 19), (120, "FINES: ONE CAP A DAY", "oswald", 20), (148, "NO FINES FOR THE DEAD", "oswald", 20), (190, "NO FIRES", "bebas", 44, R), (232, "RETURN BOOKS TO THE", "oswald", 18), (254, "SHELF YOU SLEPT UNDER", "oswald", 18), (306, "SHHH.", "alfa_slab", 40, (36, 62, 80))], K))
put("dewey_a", poster(516, 200, 230, (44, 62, 74), [(40, "000 - 299", "oswald", 34), (90, "KNOWING THINGS", "oswald", 22), (122, "DOUBTING THINGS", "oswald", 22), (154, "GOD", "oswald", 22), (200, "<", "alfa_slab", 40)], CR))
put("dewey_b", poster(517, 200, 230, (44, 62, 74), [(40, "300 - 699", "oswald", 34), (90, "PEOPLE, WORDS", "oswald", 22), (122, "GERMS, STARS", "oswald", 22), (154, "TRACTORS", "oswald", 22), (200, "> >", "alfa_slab", 40)], CR))
put("dewey_c", poster(518, 200, 230, (44, 62, 74), [(40, "700 - 999", "oswald", 34), (90, "BANJOS, POEMS", "oswald", 22), (122, "WARS", "oswald", 22), (154, "HOW WE GOT HERE", "oswald", 22), (200, ">", "alfa_slab", 40)], CR))
put("kids_corner", poster(519, 340, 200, (190, 150, 60), [(50, "STORY HOUR", "alfa_slab", 46, (60, 40, 90)), (106, "SIT ON A FROG", "oswald", 30), (150, "NOBODY READS ALONE HERE", "oswald", 22)], K))
put("read_poster", poster(520, 240, 340, (46, 70, 66), [(56, "READ", "alfa_slab", 80, (232, 210, 150)), (270, "THEY CAN'T LOOT", "oswald", 26), (302, "YOUR HEAD", "oswald", 30)], CR, "note"))
for i, (a, b, c) in enumerate([("SALE", "EVERYTHING, FOREVER", R), ("WE BUY", "SILVER - SHOES - STORIES", (30, 60, 80)), ("CLOSED", "FOR INVENTORY SINCE OCTOBER", K), ("TO LET", "ASK THE PIGEONS", (40, 70, 46)), ("OPEN", "PUSH HARDER", (40, 90, 60)), ("HELP WANTED", "BADLY", R)]): put("card_%d" % i, poster(530 + i, 200, 130, (222, 212, 186), [(48, a, "alfa_slab", 44, c), (102, b, "oswald", 18)], K))


def sheet(seed):
    im, d = new(200, 270, (224, 216, 192)); random.seed(seed); text(d, 100, 20, random.choice(["Prairie Waltz", "Slow Freight", "The Hum"]), "playfair", 20, K)
    for r in range(6):
        y = 44 + r * 37; [d.line([10, y + 5 * k, 190, y + 5 * k], fill=(70, 60, 50)) for k in range(5)]
        for x in range(26, 186, 11):
            if random.random() < .85: yy = y + random.randint(0, 20); d.ellipse([x - 3, yy - 2, x + 3, yy + 3], fill=K); d.line([x + 3, yy, x + 3, yy - 14], fill=K)
    return aged(im, seed)


put("sheet_0", sheet(601)); put("sheet_1", sheet(602))
im, d = new(1040, 120, (24, 22, 20)); w = 20  # 52 white keys
for i in range(52): c = random.randint(196, 226); d.rectangle([i * w + 1, 0, i * w + w - 2, 117], fill=(c, c - 8, c - 30))
for i in range(51):
    if i % 7 in (0, 2, 3, 5, 6): d.rectangle([i * w + 13, 0, i * w + 26, 74], fill=(20, 18, 18)); d.rectangle([i * w + 15, 0, i * w + 24, 66], fill=(44, 42, 42))
d.rectangle([22 * w + 1, 0, 23 * w - 2, 117], fill=(60, 50, 44)); put("piano_keys", aged(im, 610, .5, .05))


def painting(seed, kind):
    random.seed(seed); g = np.random.default_rng(seed); w, h = 300, 210; im, d = new(w, h, (170, 140, 90))
    def sky(a, b, hz):
        for y in range(hz): t = y / hz; d.line([0, y, w, y], fill=tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3)))
    if kind == "plain": sky((70, 90, 120), (222, 180, 120), 120); d.rectangle([0, 120, w, h], fill=(150, 112, 50)); [d.line([random.randint(0, w), 124 + random.randint(0, 80), random.randint(0, w), 124 + random.randint(0, 80)], fill=(110 + random.randint(0, 70), 90, 40), width=3) for _ in range(60)]; d.rectangle([220, 84, 236, 122], fill=(216, 206, 190)); d.rectangle([238, 76, 254, 122], fill=(200, 190, 174))
    if kind == "sod": sky((120, 130, 130), (206, 196, 160), 110); d.rectangle([0, 110, w, h], fill=(104, 96, 52)); d.polygon([(80, 130), (90, 92), (196, 92), (210, 130)], fill=(80, 60, 40)); d.rectangle([132, 104, 150, 130], fill=(30, 22, 18)); [d.rectangle([60 + 26 * i, 122, 68 + 26 * i, 146], fill=(40, 34, 36)) for i in range(5)]
    if kind == "cranes": sky((60, 40, 60), (226, 120, 70), 140); d.rectangle([0, 140, w, h], fill=(70, 70, 90)); [(lambda x, y: (d.line([x - 14, y - 6, x, y, x + 14, y - 7], fill=(40, 26, 30), width=3)))(random.randint(10, 290), random.randint(16, 110)) for _ in range(18)]; [d.line([0, 146 + 9 * i, w, 146 + 9 * i], fill=(196, 110, 80)) for i in range(7)]
    if kind == "abstract": [d.rectangle(sorted([random.randint(0, w), random.randint(0, w)])[:1] + [random.randint(0, 100)] + [random.randint(150, w), random.randint(110, h)], fill=random.choice(COL)) for _ in range(7)]; [d.line([random.randint(0, w), 0, random.randint(0, w), h], fill=(226, 212, 180), width=3) for _ in range(4)]
    if kind == "portrait": d.rectangle([0, 0, w, h], fill=(50, 40, 32)); d.ellipse([112, 40, 188, 140], fill=(176, 136, 104)); d.polygon([(70, h), (100, 146), (200, 146), (232, h)], fill=(34, 34, 40)); d.arc([104, 28, 196, 110], 180, 360, fill=(70, 56, 46), width=16); [d.ellipse([132 + 30 * i, 82, 140 + 30 * i, 90], fill=(30, 24, 22)) for i in range(2)]; d.line([134, 116, 166, 116], fill=(110, 60, 50), width=3)
    if kind == "train": sky((90, 104, 120), (210, 190, 160), 130); d.rectangle([0, 130, w, h], fill=(120, 96, 50)); d.rectangle([60, 96, 270, 134], fill=(40, 36, 36)); d.polygon([(30, 134), (60, 100), (60, 134)], fill=(40, 36, 36)); [d.ellipse([70 + 30 * i, 124, 92 + 30 * i, 146], fill=(24, 20, 20)) for i in range(7)]; [d.ellipse([60 + 34 * i, 40 - 4 * i, 110 + 40 * i, 80 - 2 * i], fill=(190, 184, 176)) for i in range(5)]
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.0))).astype(float); n = np.asarray(Image.fromarray((g.random((h // 3, w // 9)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)).astype(float)[..., None] / 255  # brush strokes
    return aged(Image.fromarray(np.clip(a * (.82 + .36 * n), 0, 255).astype(np.uint8)), seed, .3, .1)


for i, k in enumerate(["plain", "sod", "cranes", "abstract", "portrait", "train"]): put("art_%d" % i, painting(700 + i, k))
atlas = Image.new("RGB", (N, M), (120, 112, 96)); rects = {}; shelves = []; foot = 0  # shelves: [y, height, used]
for name, im in sorted(LIST, key=lambda q: (-q[1].size[1], -q[1].size[0])):
    w, h = im.size; s = next((q for q in shelves if q[2] + w <= N and q[1] >= h), None)
    if s is None: s = [foot, h, 0]; shelves.append(s); foot += h + 4; assert foot <= M + 4, name
    atlas.paste(im, (s[2], s[0])); rects[name] = [round((s[2] + 1) / N, 5), round((s[0] + 1) / M, 5), round((w - 2) / N, 5), round((h - 2) / M, 5), round(w / h, 4)]; s[2] += w + 4
atlas.save("assets/places/brick_prints.png"); json.dump({"note": "D-227 written by tools/bricks/build_brick_prints.py", "prints": rects}, open("data/landmarks/brick_prints.json", "w"), indent="\t"); print(len(rects), "prints, used height", foot)
