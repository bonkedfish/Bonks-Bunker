#!/usr/bin/env python3
"""build_hotel_prints.py - D-226 the pictures on the walls of the hotels: framed prints as hotels hang them (cranes, river, fields, shapes), house signs (hours, pool rules, way out) and the
sheets of Processing Site 3 (wristbands, buses, numbers). All drawn here, our own. Writes assets/places/hotel_prints.png (2048 x 2560) and data/landmarks/hotel_prints.json
{name: [x, y, w, h (0..1), aspect]}. Run from the project root; then import and build the hotels again."""
import json, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
import numpy as np
N, M = 2048, 2560; atlas = Image.new("RGB", (N, M), (120, 112, 96)); rects = {}; cur = [0, 0, 0]
FONT = lambda f, s: ImageFont.truetype("assets/fonts/%s.ttf" % f, s)


LIST = []
def put(name, im): LIST.append((name, im))


def pack():
    for name, im in sorted(LIST, key=lambda q: (-q[1].size[1], -q[1].size[0])):
        w, h = im.size
        if cur[0] + w > N: cur[0] = 0; cur[1] += cur[2] + 4; cur[2] = 0
        assert cur[1] + h <= M, name
        atlas.paste(im, (cur[0], cur[1])); rects[name] = [round((cur[0] + 1) / N, 5), round((cur[1] + 1) / M, 5), round((w - 2) / N, 5), round((h - 2) / M, 5), round(w / h, 4)]; cur[0] += w + 4; cur[2] = max(cur[2], h)


def aged(im, seed, dirt=.5):
    g = np.random.default_rng(seed); w, h = im.size; n = Image.fromarray((g.random((h // 40 + 2, w // 40 + 2)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); a = np.asarray(im).astype(float) / 255; m = np.asarray(n).astype(float)[..., None] / 255
    a = a * (1 - dirt * .45 * np.clip(m * 1.8 - .8, 0, 1)) ; a = a * (.90 + .10 * g.random((h, w, 1))); yy, xx = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(xx, w - xx) / w, np.minimum(yy, h - yy) / h)[..., None]; a *= .72 + .28 * np.clip(e * 9, 0, 1)
    a = a * np.array([1, .96, .86]); return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def text(d, x, y, t, f, s, fill, anchor="mm", fit=None):
    ft = FONT(f, s)
    while fit and d.textlength(t, font=ft) > fit and s > 8: s -= 2; ft = FONT(f, s)
    d.text((x, y), t, font=ft, fill=fill, anchor=anchor)


def grad(w, h, stops):
    y = np.linspace(0, 1, h); c = np.stack([np.interp(y, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)], -1); return Image.fromarray(np.repeat(c[:, None, :], w, 1).astype(np.uint8))


def crane(d, x, y, s, col, flip=1, fly=False):
    P = lambda pts: [(x + a * s * flip, y + b * s) for a, b in pts]
    if fly:
        d.line(P([(-1.6, .1), (-.4, 0), (1.1, -.1)]), fill=col, width=max(2, int(s * .10))); d.polygon(P([(-.5, 0), (.4, -.05), (-.3, -1.0), (-.9, -.8)]), fill=col); d.polygon(P([(-.3, 0), (.3, 0), (.5, .75), (.1, .9)]), fill=col); return
    d.ellipse([x - .55 * s, y - .9 * s, x + .55 * s, y - .35 * s], fill=col); d.polygon(P([(-.4, -.75), (-.95, -.3), (-.3, -.45)]), fill=col); d.line(P([(-.05, -.4), (-.05, .5)]), fill=col, width=max(2, int(s * .06))); d.line(P([(.12, -.4), (.12, .5)]), fill=col, width=max(2, int(s * .06)))
    d.line(P([(.42, -.7), (.62, -1.05), (.52, -1.4), (.66, -1.6)]), fill=col, width=max(3, int(s * .13)), joint="curve"); d.line(P([(.66, -1.6), (.98, -1.52)]), fill=col, width=max(2, int(s * .05))); d.ellipse([x + (.66 * flip - .09) * s, y - 1.72 * s, x + (.66 * flip + .09) * s, y - 1.52 * s], fill=(150, 40, 30))


def cranes(w=420, h=290):
    im = grad(w, h, [(0, (196, 122, 70)), (.5, (226, 176, 112)), (.62, (150, 130, 110)), (1, (74, 78, 80))]); d = ImageDraw.Draw(im); d.ellipse([w * .62, h * .30, w * .74, h * .30 + w * .12], fill=(244, 206, 140))
    for i in range(40): y = h * (.64 + .36 * random.random()); x = random.random() * w; d.line([(x, y), (x + 20 + 50 * random.random(), y)], fill=(190, 150, 110), width=1)
    for x, y, s, f in ((90, 250, 44, 1), (160, 238, 36, -1), (230, 256, 50, 1), (330, 246, 40, -1)): crane(d, x, y, s, (40, 40, 46), f)
    for i in range(9): crane(d, 60 + i * 38, 60 + 26 * math.sin(i * 1.3), 10, (60, 50, 50), 1, True)
    return im


def river(w=420, h=290):
    im = grad(w, h, [(0, (150, 176, 190)), (.45, (214, 210, 190)), (.46, (120, 128, 80)), (1, (88, 92, 52))]); d = ImageDraw.Draw(im)
    for i in range(5):
        pts = []
        for t in np.linspace(0, 1, 40): pts.append((w * (.5 + (.42 * math.sin(t * 5 + i) + (i - 2) * .16) * t), h * (.47 + .53 * t)))
        for a, b in zip(pts, pts[1:]): d.line([a, b], fill=(176, 196, 202), width=int(3 + 22 * (a[1] / h - .45)))
    for i in range(26): x = random.random() * w; r = 6 + 12 * random.random(); d.ellipse([x - r, h * .455 - r, x + r, h * .455 + r * .5], fill=(60 + random.randint(0, 25), 78, 46))
    return im.filter(ImageFilter.GaussianBlur(.8))


def field(w=420, h=290):
    im = grad(w, h, [(0, (62, 96, 140)), (.55, (206, 206, 196)), (.56, (196, 160, 74)), (1, (136, 96, 34))]); d = ImageDraw.Draw(im); hz = h * .555
    for i in range(-30, 31): d.line([(w * .5 + i * 6, hz), (w * .5 + i * 60, h)], fill=(120, 84, 28), width=2)
    d.rectangle([w * .70, hz - 34, w * .74, hz], fill=(200, 198, 190)); d.rectangle([w * .745, hz - 40, w * .785, hz], fill=(186, 184, 178)); d.polygon([(w * .16, hz), (w * .16, hz - 26), (w * .20, hz - 40), (w * .24, hz - 26), (w * .24, hz)], fill=(134, 44, 34)); return im


def windmill(w=290, h=420):
    im = grad(w, h, [(0, (30, 34, 58)), (.6, (190, 104, 70)), (.85, (236, 180, 110)), (.86, (24, 22, 24)), (1, (14, 13, 15))]); d = ImageDraw.Draw(im); c = (w * .5, h * .34)
    for i in range(14): a = i * 6.283 / 14; d.polygon([c, (c[0] + 78 * math.cos(a), c[1] + 78 * math.sin(a)), (c[0] + 78 * math.cos(a + .3), c[1] + 78 * math.sin(a + .3))], fill=(18, 16, 20))
    d.ellipse([c[0] - 30, c[1] - 30, c[0] + 30, c[1] + 30], fill=(150, 86, 66)); d.line([c, (c[0] - 44, h * .87)], fill=(14, 13, 15), width=5); d.line([c, (c[0] + 44, h * .87)], fill=(14, 13, 15), width=5)
    for k in range(6): y = c[1] + 40 + k * 32; s = 44 * (y - c[1]) / (h * .87 - c[1]); d.line([(c[0] - s, y), (c[0] + s, y)], fill=(14, 13, 15), width=3)
    return im


def shapes(seed, pal, w=290, h=290):
    g = random.Random(seed); im = Image.new("RGB", (w, h), pal[0]); d = ImageDraw.Draw(im)
    for i in range(7):
        c = pal[1 + g.randrange(len(pal) - 1)]; x, y, s = g.random() * w, g.random() * h, 40 + 90 * g.random()
        if i % 3 == 0: d.ellipse([x - s, y - s, x + s, y + s], fill=c)
        elif i % 3 == 1: d.rectangle([x - s, y - s * .3, x + s, y + s * .3], fill=c)
        else: d.arc([x - s, y - s, x + s, y + s], g.randrange(360), g.randrange(360) + 200, fill=c, width=int(8 + 12 * g.random()))
    for i in range(3): y = g.random() * h; d.line([(0, y), (w, y + g.uniform(-60, 60))], fill=pal[1], width=3)
    return im


def bison(w=420, h=290):
    im = grad(w, h, [(0, (206, 194, 170)), (1, (170, 150, 118))]); d = ImageDraw.Draw(im); c = (52, 38, 30); d.ellipse([96, 90, 250, 220], fill=c); d.ellipse([190, 116, 334, 214], fill=c); d.ellipse([60, 130, 140, 214], fill=(40, 28, 22)); d.polygon([(70, 200), (104, 252), (130, 200)], fill=(40, 28, 22))
    for x in (122, 150, 278, 306): d.rectangle([x, 190, x + 16, 262], fill=c)
    d.arc([56, 112, 92, 148], 150, 320, fill=(220, 210, 180), width=6); text(d, w * .5, 276, "STILL HERE", "oswald", 18, (90, 70, 50)); return im


def sheet(w, h, col=(224, 218, 200)): im = Image.new("RGB", (w, h), col); return im, ImageDraw.Draw(im)


def sign(name, w, h, rows, bg=(34, 36, 40), seed=1, border=None, extra=None):
    im, d = sheet(w, h, bg)
    if border: d.rectangle([8, 8, w - 9, h - 9], outline=border, width=4)
    for x, y, t, f, s, c, *a in rows: text(d, x * w, y * h, t, f, s, c, a[0] if a else "mm", w * .9 if not a or a[0] == "mm" else None)
    if extra: extra(d)
    put(name, aged(im, seed))


def rings(d):
    for y, c in ((.325, (70, 120, 60)), (.525, (206, 166, 40)), (.725, (230, 228, 220))): d.ellipse([50, y * 560 - 44, 138, y * 560 + 44], outline=(40, 36, 34), width=2); d.ellipse([54, y * 560 - 40, 134, y * 560 + 40], outline=c, width=15)


def plan(d):
    d.rectangle([40, 120, 380, 235], outline=(28, 26, 26), width=3); d.line([(40, 178), (380, 178)], fill=(28, 26, 26), width=2); d.ellipse([196, 168, 214, 186], fill=(150, 32, 26))
    for i in range(11): d.line([(40 + i * 34, 120), (40 + i * 34, 235)], fill=(28, 26, 26), width=1)


random.seed(4); K = (28, 26, 26); RED = (150, 32, 26); W_ = (226, 220, 204)
put("art_cranes", aged(cranes(), 1, .3)); put("art_river", aged(river(), 2, .3)); put("art_field", aged(field(), 3, .3)); put("art_bison", aged(bison(), 5, .3))
put("art_mill", aged(windmill(), 4, .3))
for i, pal in enumerate([[(206, 196, 172), (48, 58, 66), (176, 108, 52), (120, 134, 130)], [(60, 66, 70), (200, 178, 130), (150, 74, 50), (110, 124, 120)], [(214, 206, 188), (36, 78, 110), (226, 176, 40), (190, 60, 90)], [(196, 202, 180), (96, 120, 60), (52, 60, 44), (214, 170, 80)]]): put("art_shapes_%d" % i, aged(shapes(i + 2, pal), 7 + i, .3))
sign("site_bands", 420, 560, [(.5, .08, "PROCESSING SITE 3", "oswald", 40, K), (.5, .155, "KNOW YOUR WRISTBAND", "oswald", 28, RED), (.40, .30, "GREEN", "oswald", 40, K, "lm"), (.40, .355, "You may stay. Be useful.", "typewriter", 19, K, "lm"), (.40, .50, "YELLOW", "oswald", 40, K, "lm"), (.40, .555, "Hospital, 22nd Avenue.", "typewriter", 19, K, "lm"), (.40, .70, "WHITE", "oswald", 40, K, "lm"), (.40, .755, "The bus. Bring nothing.", "typewriter", 19, K, "lm"), (.5, .90, "Bands are not jewellery. Do not swap.", "typewriter", 17, RED), (.5, .945, "Have a clean day.", "typewriter", 17, K)], (222, 216, 198), 21, K, rings)
sign("site_buses", 420, 560, [(.5, .07, "DEPARTURES", "oswald", 46, K)] + [(.08, .17 + i * .075, a, "typewriter", 24, K, "lm") for i, a in enumerate(["BUS 1   06:00", "BUS 2   06:20", "BUS 3   09:00", "BUS 4   09:40", "BUS 5   13:00", "BUS 6   13:15", "BUS 7   17:00", "BUS 8   17:30", "BUS 9   21:00"])] + [(.60, .17 + i * .075, a, "marker", 24, (40, 60, 110) if i < 7 else RED, "lm") for i, a in enumerate(["left", "left", "left", "left (late)", "left", "left, empty??", "left", "came BACK", "never came"])] + [(.5, .90, "Please wait to be waited for.", "typewriter", 20, K), (.5, .95, "SITE 3 TRANSPORT", "oswald", 22, K)], (222, 216, 198), 22, K)
sign("site_number", 420, 300, [(.5, .2, "TAKE A NUMBER", "oswald", 60, W_), (.5, .47, "NOW SERVING", "oswald", 30, W_), (.5, .74, "4117", "oswald", 110, (240, 150, 60))], (40, 56, 44), 23)
sign("site_rules", 420, 560, [(.5, .08, "SITE RULES", "oswald", 48, K)] + [(.08, .2 + i * .078, a, "typewriter", 21, K, "lm") for i, a in enumerate(["1. One blanket per head.", "2. One head per blanket.", "3. Do not count the staff.", "4. Pets are families' problem.", "5. The slide is closed.", "6. Fever is not a secret.", "7. Do not ask about Bus 6.", "8. Singing until 20:00.", "9. We are here to help you."])] + [(.5, .93, "- the staff", "marker", 26, RED)], (222, 216, 198), 24, K)
sign("breakfast_hours", 420, 420, [(.5, .16, "BREAKFAST", "oswald", 62, W_), (.5, .38, "WEEKDAYS 6 - 9:30", "oswald", 30, W_), (.5, .50, "WEEKENDS 7 - 10", "oswald", 30, W_), (.5, .70, "END OF THE WORLD:", "marker", 30, (230, 180, 70)), (.5, .82, "until the batter's gone", "marker", 30, (230, 180, 70))], (62, 44, 34), 25)
sign("pool_rules", 420, 560, [(.5, .08, "POOL RULES", "oswald", 54, W_)] + [(.07, .20 + i * .075, a, "oswald", 25, W_, "lm") for i, a in enumerate(["NO RUNNING", "NO DIVING", "NO GLASS", "NO LIFEGUARD ON DUTY", "SHOWER FIRST", "CHILDREN WITH AN ADULT", "MAX. 120 PERSONS"])] + [(.62, .20, "unless chased", "marker", 24, (240, 170, 60), "lm"), (.72, .425, "(he's in it)", "marker", 24, (240, 120, 60), "lm"), (.72, .65, "HA", "marker", 34, (240, 120, 60), "lm"), (.5, .84, "DO NOT DRINK THE", "marker", 34, (240, 120, 60)), (.5, .92, "LAZY RIVER", "marker", 34, (240, 120, 60))], (30, 74, 98), 26)
sign("way_out", 420, 300, [(.5, .13, "IN CASE OF FIRE", "oswald", 40, RED), (.5, .28, "USE THE STAIRS", "oswald", 40, K), (.5, .92, "YOU ARE HERE. SORRY.", "marker", 24, (40, 60, 110))], (222, 216, 198), 27, RED, plan)
sign("directory", 420, 560, [(.5, .08, "YOUR STAY", "oswald", 50, W_)] + [(.08, .20 + i * .08, a, "oswald", 26, W_, "lm") for i, a in enumerate(["LOBBY, BAR & GRILL", "MARKET, COFFEE", "WATER PARK", "CONFERENCE NORTH", "FITNESS, LAUNDRY", "ROOMS", "SUITES"])] + [(.92, .20 + i * .08, a, "oswald", 26, (220, 180, 100), "rm") for i, a in enumerate(["1", "1", "1", "1", "1", "2 - 4", "5"])] + [(.5, .84, "5 = NO. ask Tilley", "marker", 34, (230, 90, 60))], (36, 34, 32), 28)
sign("missing_bus", 290, 420, [(.5, .10, "HAVE YOU SEEN", "oswald", 38, K), (.5, .28, "BUS 9", "oswald", 90, RED), (.5, .47, "White. 44 seats.", "typewriter", 22, K), (.5, .54, "41 people.", "typewriter", 22, K), (.5, .61, "One of them", "typewriter", 22, K), (.5, .68, "is my mother.", "typewriter", 22, K), (.5, .85, "Room 318. Knock.", "marker", 28, (40, 60, 110))], (228, 222, 204), 29)
sign("vending_expo", 290, 420, [(.5, .12, "PLAINS STATES", "oswald", 34, W_), (.5, .22, "VENDING", "alfa_slab", 50, (240, 190, 60)), (.5, .33, "EXPO", "alfa_slab", 58, (240, 190, 60)), (.5, .50, "3 days, 212 machines", "typewriter", 18, W_), (.5, .57, "EXACT CHANGE ONLY", "oswald", 28, W_), (.5, .76, "Friday: panel", "typewriter", 18, W_), (.5, .82, '"Is Row E Dead?"', "typewriter", 18, W_)], (120, 34, 34), 30)
sign("wedding", 290, 420, [(.5, .16, "Together at last", "lobster", 34, (120, 90, 60)), (.5, .34, "JUNE & WALT", "playfair", 40, (60, 50, 44)), (.5, .46, "Ballroom North", "playfair", 24, (60, 50, 44)), (.5, .54, "five o'clock", "playfair", 24, (60, 50, 44)), (.5, .70, "Dinner, dancing", "playfair", 22, (60, 50, 44)), (.5, .77, "and whatever happens", "playfair", 22, (60, 50, 44))], (232, 226, 212), 31, (176, 146, 90))
sign("compact", 420, 560, [(.5, .07, "THE CANDLEWOOD COMPACT", "stencil", 32, K)] + [(.07, .17 + i * .078, a, "marker", 24, K, "lm") for i, a in enumerate(["We keep each other's keys.", "We cook on the 2nd floor.", "Tomatoes are money.", "Nobody opens for a clean shirt.", "Roof watch: two, always two.", "If they count us, we miscount.", "Rent is due. Rent is a story.", "Checkout is never."])] + [(.5, .88, "signed: 41 thumbs and a paw", "marker", 24, (60, 90, 50))], (214, 204, 176), 32)
sign("team_tru", 420, 200, [(.5, .5, "TRU SIDE", "righteous", 84, (240, 236, 220))], (38, 88, 150), 33); sign("team_home", 420, 200, [(.5, .5, "HOME2 SIDE", "righteous", 76, (40, 48, 24))], (150, 178, 60), 34)
sign("pit_boss", 290, 420, [(.5, .12, "CABANA RATES", "oswald", 36, K), (.5, .28, "shade ........ 2 caps", "typewriter", 18, K), (.5, .36, "no shade ..... 3 caps", "typewriter", 18, K), (.5, .44, "a towel ...... ha", "typewriter", 18, K), (.5, .62, "ASK FOR", "oswald", 30, K), (.5, .74, "THE DEEP END", "alfa_slab", 32, RED), (.5, .88, "he is not a metaphor", "marker", 20, (40, 60, 110))], (224, 214, 190), 35, K)
pack(); atlas.save("assets/places/hotel_prints.png"); json.dump({"note": "D-226 written by tools/places/build_hotel_prints.py: where each picture lies in assets/places/hotel_prints.png (x, y, w, h in 0..1, width / height).", "prints": rects}, open("data/landmarks/hotel_prints.json", "w"), indent=0)
print(len(rects), "prints, used to y", cur[1] + cur[2]); atlas.resize((1100, 1375)).save("/tmp/o_hp.jpg")
