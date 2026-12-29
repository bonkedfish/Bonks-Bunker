#!/usr/bin/env python3
"""build_place_prints.py - D-224 the printed things of the restaurants, stores, motels, hospital, police station and cinemas (run from the project root).
assets/places/goods.png  : 128 package fronts, 16 x 8 cells of 128 x 192 (rows 0-3 boxes, 4-5 bags, 6 can labels, 7 bottle labels and cartons).
assets/places/prints.png : menu boards, posters, notices, charts, boards; where each one lies is written to data/landmarks/place_prints.json (name -> x, y, w, h in 0..1, aspect).
All names, jokes and drawings are ours; no logos. Depends on: Pillow, numpy, assets/fonts."""
import json, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = random.Random(224)
F = lambda n, s: ImageFont.truetype(f"assets/fonts/{n}.ttf", int(s))
OUT = "assets/places/"


def fit(d, text, font, w, h, start=200):
    """Biggest size of font in which text (lines) fits w x h."""
    s = start
    while s > 6:
        f = F(font, s); b = d.multiline_textbbox((0, 0), text, font=f, spacing=s * .08, align="center")
        if b[2] - b[0] <= w and b[3] - b[1] <= h: return f, b, s
        s = int(s * .93) if s > 12 else s - 1
    f = F(font, s); return f, d.multiline_textbbox((0, 0), text, font=f), s


def put(d, text, font, box, fill, align="c", start=200, stroke=0, sfill=None):
    x, y, w, h = box; f, b, s = fit(d, text, font, w - 2 * stroke, h - 2 * stroke, start)
    tw, th = b[2] - b[0], b[3] - b[1]
    px = x + (w - tw) / 2 if align == "c" else (x if align == "l" else x + w - tw)
    d.multiline_text((px - b[0], y + (h - th) / 2 - b[1]), text, font=f, fill=fill, spacing=s * .08, align={"c": "center", "l": "left", "r": "right"}[align], stroke_width=stroke, stroke_fill=sfill)


def age(im, k=1.0, seed=0, yellow=(214, 196, 150)):
    """Sun, damp and dirt on a print."""
    n = np.random.default_rng(seed); a = np.asarray(im.convert("RGB")).astype(np.float32); h, w = a.shape[:2]
    def blot(c):
        g = Image.fromarray((n.random((max(2, h // c), max(2, w // c))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); return np.asarray(g).astype(np.float32)[..., None] / 255
    b1, b2 = blot(90), blot(14); grey = a.mean(2, keepdims=True)
    a = a * (1 - .22 * k) + grey * .22 * k                                   # faded
    a = a * (1 - .20 * k * b1) + np.array(yellow, np.float32) * .20 * k * b1   # yellowed
    a *= 1 - .24 * k * np.clip((b1 * .6 + b2 * .4 - .5) * 3, 0, 1)             # dirty patches
    yy, xx = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(xx, w - 1 - xx) / 14, np.minimum(yy, h - 1 - yy) / 14); a *= (.72 + .28 * np.clip(e, 0, 1))[..., None]
    a += n.normal(0, 3.5, (h, w, 1))
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


# --- packages ---------------------------------------------------------------------------------------------------------
PAL = [((176, 34, 28), (250, 220, 90)), ((24, 74, 140), (245, 240, 225)), ((32, 110, 58), (250, 236, 150)), ((228, 158, 30), (110, 24, 18)), ((92, 38, 110), (250, 205, 90)), ((236, 230, 212), (170, 30, 30)),
       ((30, 34, 40), (236, 180, 60)), ((214, 88, 30), (252, 242, 220)), ((86, 160, 176), (24, 40, 70)), ((240, 206, 70), (30, 60, 120)), ((196, 60, 98), (255, 244, 230)), ((120, 74, 40), (248, 228, 180))]
BOXES = ["CORN\nPUFFS", "Oat\nRings", "BRAN\nREGRET", "Prairie\nCrisp", "MAC &\nCHZ", "Instant\nSpuds", "SALTINE\nSQUARES", "Husker\nFlakes", "PLAIN\nBOX", "Sad\nCookies", "RICE,\nPROBABLY", "Bisket\nMix",
         "Hot Dish\nHelper", "CAKE\n(just add\neverything)", "Raisins\nAgain", "NUTRI\nBRICK", "Pudding\nPowder", "Dusty\nWheat", "GRITS", "Soap\nFlakes", "Tide\nof Suds", "Dish\nTabs", "Cracker\nJacob", "Toaster\nSlabs",
         "FISH\nSTICKS", "Pizza\nPuck", "TV\nDINNER", "Waffles\nof Doom", "Corn Dog\n12 CT", "Tater\nOrbs", "Trash\nBags", "Lite\nBulbs"]
BAGS = ["Tater\nCHIPS", "CORN\nTWISTS", "Ranch\nDUST", "Cheez\nCurls", "Pork\nPuffs", "JERKY", "Dog\nChow", "Cat\nRocks", "Flour", "SUGAR", "Beans\n(dry)", "Pretzel\nNubs", "Popcorn", "ICE\nSALT", "Lawn\nFood", "Coffee\nDark"]
CANS = ["BEANS", "CORN", "More\nCORN", "Peaches", "Chili\nNo. 5", "TUNA?", "Beets", "SOUP", "Green\nBEANS", "Gravy", "Pumpkin", "Tomato", "SPAM-ISH", "Hominy", "Dog\nStew", "Kraut"]
BOTS = ["COLA", "Root\nBeer", "Lemon\nFizz", "Ranch", "Ketchup", "Mustard", "Bleach", "Motor\nOil", "MILK", "O.J.", "Syrup", "Shampoo", "Salsa", "Water", "Coolant", "Dish\nSoap"]
FONTS = ["lilita", "alfa_slab", "bebas", "righteous", "anton", "lobster", "oswald", "staatliches", "pacifico"]


def swirl(d, x, y, r, c, c2, kind):
    if kind == 0:    # bowl of something
        for i in range(26):
            a = R.random() * 6.28; q = R.random() ** .5 * r * .8; s = r * R.uniform(.12, .22); d.ellipse((x + math.cos(a) * q - s, y - r * .1 + math.sin(a) * q * .5 - s, x + math.cos(a) * q + s, y - r * .1 + math.sin(a) * q * .5 + s), fill=tuple(int(v * R.uniform(.75, 1.1)) if v * 1.1 < 255 else 255 for v in (222, 160, 70)))
        d.pieslice((x - r, y - r * .9, x + r, y + r), 0, 180, fill=c2)
    elif kind == 1:  # sun rays
        for i in range(14): d.polygon([(x, y), (x + r * 1.5 * math.cos(i * .449), y + r * 1.5 * math.sin(i * .449)), (x + r * 1.5 * math.cos(i * .449 + .2), y + r * 1.5 * math.sin(i * .449 + .2))], fill=c2)
        d.ellipse((x - r * .6, y - r * .6, x + r * .6, y + r * .6), fill=(236, 196, 110))
    elif kind == 2:  # ear of corn
        d.ellipse((x - r * .38, y - r, x + r * .38, y + r), fill=(240, 200, 60))
        for i in range(9):
            for j in range(4): d.ellipse((x - r * .3 + j * r * .18, y - r * .8 + i * r * .18, x - r * .16 + j * r * .18, y - r * .66 + i * r * .18), fill=(250, 226, 120))
        for s in (-1, 1): d.polygon([(x, y + r), (x + s * r * .8, y - r * .2), (x + s * r * .2, y + r * .1)], fill=(70, 130, 50))
    else:            # plate
        d.ellipse((x - r, y - r * .6, x + r, y + r * .6), fill=(240, 236, 224)); d.ellipse((x - r * .7, y - r * .42, x + r * .7, y + r * .42), fill=(190, 110, 50)); d.ellipse((x - r * .3, y - r * .3, x + r * .5, y + r * .2), fill=(110, 150, 60))


def goods():
    im = Image.new("RGB", (2048, 1536)); W, H = 128, 192
    for i in range(128):
        row = i // 16; c, c2 = PAL[(i * 5 + i // 12) % len(PAL)]
        cell = Image.new("RGB", (W * 2, H * 2), c); d = ImageDraw.Draw(cell); w, h = W * 2, H * 2
        for y in range(h): d.line((0, y, w, y), fill=tuple(int(v * (1.1 - .35 * y / h)) if v * 1.1 < 255 else 255 for v in c))
        if row < 4:
            t = BOXES[i % 32]; swirl(d, w * .5, h * .70, w * .32, c, c2, (i * 7) % 4)
            if i % 3 == 0: d.rectangle((0, h * .06, w, h * .44), fill=c2); put(d, t, FONTS[i % 9], (12, h * .08, w - 24, h * .33), c, start=80)
            elif i % 3 == 1: d.ellipse((-w * .2, -h * .1, w * 1.2, h * .47), fill=c2); put(d, t, FONTS[i % 9], (20, h * .07, w - 40, h * .32), c, start=80)
            else: put(d, t, FONTS[i % 9], (12, h * .06, w - 24, h * .36), c2, start=80, stroke=3, sfill=(20, 16, 14))
            put(d, R.choice(["NOW WITH LESS", "SAME AS LAST YEAR", "SERVES 1 (ONE)", "PART OF A BREAKFAST", "NET WT. SOME", "NO REFUNDS", "BEST BEFORE THE BOMBS"]), "roboto_condensed", (10, h * .925, w - 20, h * .05), c2, start=22)
        elif row < 6:
            t = BAGS[i % 16]; swirl(d, w * .5, h * .72, w * .30, c, c2, (i * 3 + 1) % 4)
            d.rectangle((0, 0, w, 20), fill=(190, 188, 180)); d.rectangle((0, h - 20, w, h), fill=(190, 188, 180))
            for x in range(0, w, 7): d.line((x, 0, x, 20), fill=(150, 148, 142)); d.line((x, h - 20, x, h), fill=(150, 148, 142))
            put(d, t, FONTS[(i * 2) % 9], (12, h * .10, w - 24, h * .36), c2, start=90, stroke=4, sfill=tuple(v // 3 for v in c))
        elif row == 6:
            d.rectangle((0, h * .12, w, h * .20), fill=c2); d.rectangle((0, h * .80, w, h * .88), fill=c2)
            put(d, CANS[i % 16], FONTS[i % 5], (14, h * .24, w - 28, h * .28), c2, start=90); swirl(d, w * .5, h * .67, w * .2, c, c2, (i % 2) * 2)
        else:
            d.rectangle((0, h * .1, w, h * .9), fill=c2); d.rectangle((0, h * .14, w, h * .86), fill=c); put(d, BOTS[i % 16], FONTS[(i + 2) % 9], (12, h * .24, w - 24, h * .34), c2, start=90); swirl(d, w * .5, h * .72, w * .18, c, c2, i % 4)
        cell = age(cell.resize((W, H), Image.LANCZOS), 0.75, i)
        im.paste(cell, (i % 16 * W, row * H))
    im.save(OUT + "goods.png")


# --- prints -----------------------------------------------------------------------------------------------------------
P = {}


def new(name, w, h, bg):
    im = Image.new("RGB", (w, h), bg); P[name] = im; return im, ImageDraw.Draw(im)


def burger(d, x, y, r, kind="burger"):
    if kind == "burger":
        d.chord((x - r, y - r * .9, x + r, y + r * .5), 180, 360, fill=(206, 132, 58)); d.rounded_rectangle((x - r * 1.05, y - r * .18, x + r * 1.05, y - r * .02), 6, fill=(110, 160, 60)); d.rounded_rectangle((x - r, y - r * .04, x + r, y + r * .2), 8, fill=(96, 54, 32)); d.polygon([(x - r, y - r * .06), (x + r, y - r * .06), (x + r * .3, y + r * .12)], fill=(240, 190, 60)); d.rounded_rectangle((x - r, y + r * .2, x + r, y + r * .5), 10, fill=(200, 128, 56))
        for i in range(9): q = x + (i - 4) * r * .16; v = y - r * .72 + abs(i - 4) * r * .06; d.ellipse((q, v, q + 5, v + 4), fill=(240, 214, 160))
    elif kind == "fries":
        for i in range(12): d.line((x - r * .5 + i * r * .09, y, x - r * .7 + i * r * .125, y - r * R.uniform(.7, 1.0)), fill=(236, 190, 80), width=int(r * .09) + 1)
        d.polygon([(x - r * .6, y - r * .2), (x + r * .6, y - r * .2), (x + r * .45, y + r * .5), (x - r * .45, y + r * .5)], fill=(186, 36, 30))
    elif kind == "taco":
        d.chord((x - r, y - r, x + r, y + r), 180, 360, fill=(110, 160, 60)); d.chord((x - r, y - r * .8, x + r, y + r * .9), 180, 360, fill=(226, 172, 70))
    elif kind == "roll":
        d.rounded_rectangle((x - r, y - r * .4, x + r, y + r * .4), int(r * .3), fill=(196, 128, 60)); d.rounded_rectangle((x - r * .9, y - r * .34, x + r * .9, y - r * .1), int(r * .1), fill=(222, 162, 88))
    elif kind == "cup":
        d.polygon([(x - r * .45, y - r * .8), (x + r * .45, y - r * .8), (x + r * .32, y + r * .6), (x - r * .32, y + r * .6)], fill=(236, 232, 224)); d.rectangle((x - r * .5, y - r * .9, x + r * .5, y - r * .76), fill=(250, 250, 246)); d.line((x + r * .1, y - r * .8, x + r * .25, y - r * 1.4), fill=(200, 40, 40), width=5)
    elif kind == "pizza":
        d.ellipse((x - r, y - r * .7, x + r, y + r * .7), fill=(204, 140, 66)); d.ellipse((x - r * .85, y - r * .58, x + r * .85, y + r * .58), fill=(236, 186, 80))
        for i in range(9):
            a = i * 2.4; q = .6 * (i / 9) ** .5; d.ellipse((x + math.cos(a) * q * r - r * .12, y + math.sin(a) * q * r * .7 - r * .09, x + math.cos(a) * q * r + r * .12, y + math.sin(a) * q * r * .7 + r * .09), fill=(168, 40, 30))
    elif kind == "lobster":
        d.ellipse((x - r * .3, y - r * .5, x + r * .3, y + r * .4), fill=(196, 48, 34)); d.polygon([(x - r * .2, y + r * .3), (x + r * .2, y + r * .3), (x + r * .4, y + r * .8), (x - r * .4, y + r * .8)], fill=(196, 48, 34))
        for s in (-1, 1): d.ellipse((x + s * r * .7 - r * .25, y - r * .9, x + s * r * .7 + r * .25, y - r * .3), fill=(210, 60, 40)); d.line((x + s * r * .2, y - r * .3, x + s * r * .65, y - r * .5), fill=(196, 48, 34), width=8)


def menu(name, bg, hd, tx, title, items, pics, foot):
    im, d = new(name, 640, 360, bg); d.rectangle((0, 0, 640, 58), fill=hd); put(d, title, "lilita", (14, 6, 612, 46), (250, 242, 222), start=60)
    for i, k in enumerate(pics): burger(d, 548, 130 + i * 112, 52, k)
    y = 72
    for a, b in items:
        put(d, a, "roboto_condensed", (18, y, 372, 30), tx, "l", 28); put(d, b, "roboto_condensed", (396, y, 78, 30), hd if sum(hd) > 260 else tx, "r", 28); y += 34
    put(d, foot, "roboto_condensed", (14, 334, 612, 20), tx, start=17); P[name] = age(im, .8, len(P))


def poster(name, bg, big, small, art=None, font="anton", fg=(240, 230, 205), w=256, h=384):
    im, d = new(name, w, h, bg)
    if art: art(d, w, h)
    put(d, big, font, (14, 16, w - 28, h * .34), fg, start=110, stroke=2, sfill=tuple(v // 3 for v in bg)); put(d, small, "roboto_condensed", (14, h * .88, w - 28, h * .10), fg, start=22); P[name] = age(im, 1.0, len(P))


def notice(name, w, h, bg, fg, text, font="roboto_condensed", border=None, k=.9):
    im, d = new(name, w, h, bg)
    if border: d.rectangle((5, 5, w - 6, h - 6), outline=border, width=5)
    put(d, text, font, (18, 14, w - 36, h - 28), fg, start=120); P[name] = age(im, k, len(P))


def prints():
    menu("menu_a", (38, 26, 22), (206, 60, 34), (246, 236, 214), "THE BURGERS", [("1  One Patty", "2.89"), ("2  Two Patties", "3.89"), ("3  Patty, Regret", "4.49"), ("4  Fish (Platte)", "5.19"), ("5  Nuggets, 6 or so", "3.99"), ("6  Kid Box + sad toy", "3.49"), ("7  Large Everything", "9.99")], ["burger", "fries"], "Ice cream machine: broken. It was broken before, too.")
    menu("menu_b", (30, 24, 22), (232, 170, 40), (246, 236, 214), "BREAKFAST ALL DAY (ALL NIGHT, ALL YEAR)", [("Egg on a Muffin", "2.79"), ("Egg Off a Muffin", "1.99"), ("Hash Oval", "1.29"), ("Hot Cakes, cold", "3.29"), ("Coffee, hot", "1.00"), ("Coffee, lawsuit hot", "1.25"), ("Senior Coffee, 4 hours", "0.50")], ["cup", "burger"], "Prices good until the bombs. They were good until the bombs.")
    menu("menu_runza", (236, 230, 206), (24, 104, 54), (30, 46, 32), "SANDWICHES", [("The Original", "4.99"), ("Original with cheese", "5.49"), ("The Other Original", "5.29"), ("Swiss, Mushroom", "5.69"), ("Frings (you want both)", "2.99"), ("Chili + cinnamon roll", "5.49"), ("Yes, together.", "-")], ["roll", "fries"], "Not from here? It's beef, cabbage and onion in a bun. Sit down.")
    menu("menu_taco", (52, 26, 66), (214, 88, 160), (250, 236, 220), "THE SAME FIVE THINGS, FOLDED", [("Crunchy", "1.49"), ("Soft", "1.49"), ("Crunchy inside Soft", "2.49"), ("Flat", "2.99"), ("Flat, folded 6 times", "4.79"), ("Box of 12, no witnesses", "17.99"), ("Sauce packets, fistful", "0.00")], ["taco", "cup"], "Open late. Later than anybody expected.")
    menu("menu_wendys", (240, 232, 214), (186, 34, 30), (60, 30, 22), "OLD FASHIONED ORDERS", [("Square, single", "4.19"), ("Square, double", "5.39"), ("Square, triple", "6.59"), ("Chili (today's)", "2.39"), ("Chili (yesterday's)", "1.99"), ("Baked potato", "2.29"), ("Frozen thing, spoon", "1.79")], ["burger", "cup"], "We never cut corners. Look at the burger.")
    menu("menu_arbys", (62, 30, 22), (200, 48, 34), (244, 228, 200), "MEAT, SLICED", [("Roast Beef", "4.29"), ("More Roast Beef", "5.49"), ("All the Roast Beef", "8.99"), ("Turkey, technically", "5.99"), ("Curly Fries", "2.69"), ("Straight Fries, out", "-"), ("Horse Sauce (no horse)", "0.00")], ["burger", "fries"], "Yes, we still have it. Do not ask what it is.")
    menu("menu_qdoba", (34, 30, 28), (196, 84, 36), (240, 230, 210), "PICK A BOWL. ANY BOWL.", [("Burrito", "8.75"), ("Burrito, naked", "8.75"), ("Queso (included!)", "0.00"), ("Guac (also included)", "0.00"), ("Rice, both kinds", "1.00"), ("Beans, both kinds", "1.00"), ("Student discount: UNK", "-10%")], ["taco", "roll"], "Assembly line idea by Henry Ford.")
    menu("menu_pizza", (92, 52, 28), (226, 168, 60), (250, 236, 208), "BUFFET  -  ALL YOU CAN", [("Adult", "13.99"), ("Kid: 85c per year", "x age"), ("Senior", "12.49"), ("Chicken", "yes"), ("Dessert pizza", "yes"), ("Leaving", "discouraged"), ("Plates: take a clean one", "0.00")], ["pizza", "pizza"], "The buffet closed at 9. We mean it this time.")
    menu("menu_perkins", (238, 226, 200), (32, 96, 62), (54, 38, 28), "BOTTOMLESS", [("Coffee, bottomless", "2.79"), ("Pancakes, five", "6.99"), ("Pancakes, stack to chin", "9.49"), ("Omelet, everything", "10.99"), ("French Silk Pie", "4.29"), ("Wednesday: free pie", "Wed."), ("It is not Wednesday", "-")], ["cup", "pizza"], "Please wait to be seated. Somebody may still come.")
    menu("menu_lobster", (28, 44, 66), (190, 50, 36), (240, 232, 214), "1,300 MILES FROM ANY OCEAN", [("Lobster, whole", "market"), ("Lobster, half", "market/2"), ("Shrimp, endless", "24.99"), ("Shrimp, ended", "0.00"), ("Biscuits, basket", "free"), ("Biscuits, purse", "free"), ("Walleye (local)", "17.49")], ["lobster", "cup"], "Tank lobsters have been released into Kearney. Good luck to them.")
    menu("menu_okelly", (166, 74, 36), (244, 196, 70), (252, 240, 214), "IRISH-MEXICAN SINCE WICHITA", [("Fajitas, loud", "13.99"), ("Fajitas, quiet", "12.99"), ("Chips + salsa", "keep coming"), ("Fried ice cream", "4.99"), ("Margarita, large", "8.50"), ("Margarita, regrettable", "11.50"), ("Birthday sombrero", "no")], ["taco", "cup"], "The plate is hot. The plate has always been hot.")
    menu("menu_drive", (24, 24, 26), (232, 170, 40), (246, 240, 226), "ORDER HERE", [("Speak clearly into the box", ""), ("The box does not work", ""), ("Please pull forward", ""), ("Please stop honking", ""), ("Number 5, no onion", "$5.19"), ("Napkins, 40 of them", "free"), ("Correct order", "ask")], ["burger", "fries"], "CLEARANCE 9 FT 0 IN. We will not warn you again, Dale.")
    menu("menu_snack", (120, 22, 26), (246, 206, 90), (252, 240, 214), "CONCESSIONS", [("Popcorn, small (large)", "8.50"), ("Popcorn, large (tub)", "9.00"), ("Popcorn, bathtub", "9.25"), ("Soda, 44 oz", "6.50"), ("Candy, 4 pieces", "5.75"), ("Pickle", "2.00"), ("Outside food", "jail")], ["cup", "fries"], "Butter-flavoured since 2007.")
    # movie posters: all made up
    def sky(c1, c2):
        def f(d, w, h):
            for y in range(h): d.line((0, y, w, y), fill=tuple(int(a + (b - a) * y / h) for a, b in zip(c1, c2)))
        return f
    def silo(d, w, h):
        sky((230, 120, 40), (60, 20, 30))(d, w, h); d.ellipse((w * .3, h * .34, w * .7, h * .60), fill=(252, 220, 130))
        for i in range(4): d.rectangle((w * (.18 + i * .16), h * .52, w * (.31 + i * .16), h * .86), fill=(24, 14, 18))
    def crane(d, w, h):
        sky((40, 60, 96), (190, 140, 110))(d, w, h)
        for i in range(9): x, y = R.uniform(.1, .9) * w, R.uniform(.4, .75) * h; d.line((x - 22, y - 8, x, y, x + 22, y - 10), fill=(16, 18, 26), width=5); d.line((x, y, x + 12, y + 10), fill=(16, 18, 26), width=4)
    def eye(d, w, h):
        sky((12, 16, 14), (30, 70, 40))(d, w, h); d.ellipse((w * .15, h * .42, w * .85, h * .72), fill=(214, 220, 200)); d.ellipse((w * .37, h * .44, w * .63, h * .70), fill=(80, 150, 60)); d.ellipse((w * .45, h * .51, w * .55, h * .63), fill=(8, 8, 8))
    def road(d, w, h):
        sky((20, 30, 60), (220, 110, 60))(d, w, h); d.polygon([(w * .47, h * .5), (w * .53, h * .5), (w, h * .88), (0, h * .88)], fill=(36, 34, 38))
        for i in range(5): y = .54 + i * .07; d.polygon([(w * .495, h * y), (w * .505, h * y), (w * (.505 + i * .004), h * (y + .03)), (w * (.495 - i * .004), h * (y + .03))], fill=(230, 200, 90))
    def heart(d, w, h):
        sky((240, 190, 190), (200, 90, 110))(d, w, h); r = w * .2; x, y = w * .5, h * .55; d.ellipse((x - r * 1.5, y - r, x + r * .1, y + r * .6), fill=(170, 24, 40)); d.ellipse((x - r * .1, y - r, x + r * 1.5, y + r * .6), fill=(170, 24, 40)); d.polygon([(x - r * 1.4, y + r * .1), (x + r * 1.4, y + r * .1), (x, y + r * 1.7)], fill=(170, 24, 40))
    def cow(d, w, h):
        sky((110, 170, 200), (120, 160, 70))(d, w, h); d.ellipse((w * .2, h * .5, w * .8, h * .78), fill=(240, 236, 228))
        for a, b in ((.3, .55), (.5, .62), (.62, .54)): d.ellipse((w * a, h * b, w * (a + .15), h * (b + .1)), fill=(24, 20, 20))
        for a in (.28, .4, .6, .7): d.rectangle((w * a, h * .72, w * (a + .05), h * .87), fill=(226, 220, 208))
    poster("film_silo", (40, 16, 22), "THE LAST\nELEVATOR", "It only goes up.  Rated R for Rural", silo)
    poster("film_crane", (30, 40, 66), "500,000\nCRANES", "They came back. They brought friends.", crane, "alfa_slab")
    poster("film_eye", (10, 20, 14), "DO NOT\nOPEN 2", "Somebody opened it.", eye, "bebas")
    poster("film_road", (20, 24, 40), "EXIT 272", "He only wanted gas.", road, "anton", (250, 214, 120))
    poster("film_heart", (150, 50, 70), "Love at\n25th & 2nd", "The light was red. So was her truck.", heart, "lobster", (255, 246, 236))
    poster("film_cow", (60, 100, 60), "MOO-NITED\nSTATES", "For families. Mostly.", cow, "lilita", (255, 250, 230))
    poster("poster_team", (28, 48, 86), "TEAM\nWORK", "Two people can do the work of one.", crane, "oswald")
    poster("poster_wash", (228, 224, 206), "WASH\nYOUR\nHANDS", "Employees too, Kyle.", None, "anton", (150, 30, 26))
    poster("poster_job", (232, 196, 60), "NOW\nHIRING", "Ends of the world welcome. Must have own shoes.", None, "bebas", (40, 26, 20))
    poster("poster_missing", (232, 226, 206), "LOST\nDOG", "Answers to Biscuit. Has gotten bigger. Do not approach.", cow, "typewriter", (40, 34, 30))
    # notices
    notice("sign_men", 128, 160, (30, 44, 74), (240, 238, 226), "MEN", "oswald", (240, 238, 226)); notice("sign_women", 128, 160, (30, 44, 74), (240, 238, 226), "WOMEN", "oswald", (240, 238, 226)); notice("sign_exit", 200, 90, (30, 90, 50), (240, 244, 230), "EXIT", "oswald")
    notice("sign_staff", 300, 90, (240, 236, 222), (160, 30, 26), "EMPLOYEES ONLY\nAND NOW, YOU", "oswald", (160, 30, 26)); notice("sign_wash", 220, 140, (240, 236, 222), (40, 70, 130), "EMPLOYEES MUST\nWASH HANDS BEFORE\nLOOTING", "oswald", (40, 70, 130))
    notice("sign_closed", 240, 160, (236, 230, 210), (150, 28, 24), "CLOSED\ndue to everything", "marker"); notice("sign_other_door", 240, 100, (240, 236, 222), (40, 36, 34), "PLEASE USE\nOTHER DOOR", "roboto_condensed", (150, 28, 24)); notice("sign_hours", 200, 260, (246, 242, 230), (40, 36, 34), "HOURS\n\nMon-Fri 10-10\nSat 10-11\nSun 11-9\n\nHolidays: closed\nBombs: closed", "roboto_condensed")
    notice("sign_cash", 256, 128, (236, 230, 210), (30, 28, 28), "CASH ONLY\ncaps ok", "marker"); notice("sign_seated", 200, 260, (52, 34, 24), (240, 226, 190), "Please\nwait to be\nseated", "playfair", (200, 170, 100)); notice("sign_wet", 160, 260, (236, 190, 40), (24, 22, 20), "WET\nFLOOR\n(blood)", "anton")
    notice("sign_danger", 256, 180, (232, 226, 206), (170, 26, 22), "DANGER\nHIGH VOLTAGE", "anton", (170, 26, 22)); notice("sign_freezer", 256, 128, (220, 230, 236), (30, 60, 120), "KEEP DOOR SHUT\nOR ELSE", "oswald", (30, 60, 120)); notice("sign_speaker", 200, 120, (30, 30, 32), (240, 190, 50), "ORDER\nHERE", "anton")
    for i, (t, s) in enumerate([("1", "PRODUCE\nNEVER AGAIN"), ("2", "CEREAL\nSNACKS"), ("3", "CANNED GOODS\nMORE CANNED GOODS"), ("4", "SOUP\nRANCH"), ("5", "PET FOOD\n(FOOD)"), ("6", "SOAP\nPAPER: OUT"), ("7", "PAINT\nREGRET"), ("8", "LUMBER\nPLUMBING"), ("9", "ELECTRICAL\nSHOCKS"), ("10", "SEASONAL\nWINTER, NUCLEAR"), ("11", "TOYS\nBATTERIES: NO"), ("12", "HOME\nBEDDING")]):
        im, d = new("aisle_%s" % t, 256, 176, (238, 234, 222)); c = [(34, 98, 58), (176, 40, 32), (30, 66, 124), (206, 120, 26)][i % 4]; d.rectangle((0, 0, 74, 176), fill=c); put(d, t, "anton", (6, 30, 62, 110), (246, 240, 224)); put(d, s, "oswald", (84, 24, 164, 128), (40, 36, 34)); P["aisle_%s" % t] = age(im, .7, i)
    for i, (t, p) in enumerate([("BEANS", "2 for 5"), ("WATER", "$40"), ("MILK", "old"), ("BATTERIES", "sold out"), ("HAM", "?"), ("EGGS", "ha")]):
        im, d = new("price_%d" % i, 160, 112, (246, 214, 60) if i % 2 else (240, 236, 224)); d.rectangle((0, 0, 160, 34), fill=(176, 34, 28)); put(d, t, "anton", (6, 3, 148, 28), (246, 240, 224)); put(d, p, "anton", (8, 40, 144, 66), (30, 26, 24)); P["price_%d" % i] = age(im, .6, i)
    # hospital
    im, d = new("chart_eye", 200, 300, (244, 242, 232)); [put(d, t, "roboto_condensed", (100 - w / 2, y, w, h), (20, 20, 22), start=120) for t, w, y, h in (("K", 60, 14, 70), ("E A", 90, 92, 48), ("R N E", 96, 146, 36), ("Y Y O U", 96, 188, 26), ("C A N R E A D", 100, 222, 18), ("T H I S G E T A J O B H E R E", 110, 246, 11))]; P["chart_eye"] = age(im, .6, 3)
    im, d = new("chart_body", 220, 320, (238, 232, 212)); x = 110
    d.ellipse((x - 20, 26, x + 20, 72), outline=(120, 30, 26), width=4); d.rounded_rectangle((x - 34, 78, x + 34, 170), 16, outline=(120, 30, 26), width=4)
    for s in (-1, 1): d.line((x + s * 34, 86, x + s * 62, 170), fill=(120, 30, 26), width=6); d.line((x + s * 16, 170, x + s * 22, 280), fill=(120, 30, 26), width=8)
    for i in range(5): d.arc((x - 26, 88 + i * 13, x + 26, 108 + i * 13), 200, 340, fill=(170, 80, 70), width=3)
    put(d, "WHERE DOES IT HURT\n(circle all)", "roboto_condensed", (10, 286, 200, 30), (40, 36, 34)); P["chart_body"] = age(im, .8, 4)
    im, d = new("xray_a", 200, 240, (10, 16, 24)); [d.arc((40, 30 + i * 20, 160, 80 + i * 20), 190, 350, fill=(130, 170, 190), width=7) for i in range(7)]; d.line((100, 20, 100, 210), fill=(170, 200, 214), width=12); P["xray_a"] = im.filter(ImageFilter.GaussianBlur(2))
    im, d = new("xray_b", 200, 240, (10, 16, 24)); [d.line((60 + i * 20, 40 + abs(i - 2) * 12, 78 + i * 12, 140), fill=(150, 184, 200), width=8) for i in range(5)]; d.rounded_rectangle((74, 140, 130, 180), 10, fill=(130, 170, 190)); d.line((90, 180, 88, 236), fill=(150, 184, 200), width=12); d.line((114, 180, 116, 236), fill=(150, 184, 200), width=12); d.ellipse((84, 60, 104, 80), fill=(240, 244, 240)); P["xray_b"] = im.filter(ImageFilter.GaussianBlur(2))
    notice("board_ward", 420, 280, (240, 242, 238), (40, 60, 130), "ROOM 201  Mr. Weber  - do not wake\nROOM 202  Mrs. Dahl  - awake\nROOM 203  DO NOT OPEN\nROOM 204  see 203\n\nNURSE TODAY:  Deb. Always Deb.\nDays without incident:  0", "marker", None, .4)
    notice("sign_directory", 320, 420, (34, 72, 84), (240, 238, 226), "GOOD SAMARITAN\n\n<  Emergency\n<  Pharmacy\n^  Wards (stairs)\n>  Radiology\n>  Morgue\n\nCafeteria: be brave", "oswald", (200, 210, 206)); notice("sign_quiet", 220, 140, (240, 236, 222), (34, 72, 84), "QUIET PLEASE\nthey can hear you", "oswald", (34, 72, 84)); notice("sign_visit", 240, 160, (240, 236, 222), (34, 72, 84), "VISITING HOURS\nended", "oswald")
    # police
    im, d = new("board_police", 480, 320, (238, 240, 236)); put(d, "BRIEFING 0600", "marker", (14, 8, 300, 40), (160, 26, 24), "l"); put(d, "1. It is not a drill\n2. It was a drill last week\n3. Roadblock 2nd & 25th: Miller\n4. Somebody took the armoury key\n    HOME. Not cool. Check the desks.\n5. Doughnuts: evidence, not snacks", "marker", (18, 54, 440, 190), (30, 40, 90), "l")
    d.line((330, 262, 460, 262), fill=(30, 90, 40), width=4); d.line((390, 236, 390, 310), fill=(30, 90, 40), width=4); d.ellipse((380, 252, 400, 272), outline=(170, 30, 26), width=4); put(d, "Days since last mutiny: 1", "marker", (18, 262, 270, 34), (160, 26, 24), "l"); P["board_police"] = age(im, .4, 5)
    for i, (n, t) in enumerate([("WANTED", "for the shed fire\nand the other shed fire"), ("WANTED", "Raider. Smells of\nCopperfields."), ("SEEN?", "Man in a clean suit.\nToo clean.")]):
        im, d = new("wanted_%d" % i, 180, 250, (226, 212, 176)); put(d, n, "rye", (10, 8, 160, 40), (60, 34, 24)); d.rectangle((30, 56, 150, 170), fill=(170, 158, 130)); d.ellipse((66, 70, 114, 128), fill=(70, 60, 52)); d.chord((44, 126, 136, 220), 180, 360, fill=(56, 48, 44)); d.rectangle((30, 170, 150, 174), fill=(120, 100, 76)); put(d, t, "typewriter", (12, 182, 156, 56), (50, 34, 28)); P["wanted_%d" % i] = age(im, 1, i)
    im, d = new("map_town", 360, 300, (226, 222, 200)); [d.line((0, y, 360, y + R.randint(-6, 6)), fill=(150, 150, 150), width=3) for y in range(20, 300, 32)]; [d.line((x, 0, x + R.randint(-6, 6), 300), fill=(150, 150, 150), width=3) for x in range(20, 360, 34)]; d.line((190, 0, 186, 300), fill=(200, 120, 40), width=8); d.line((0, 250, 360, 262), fill=(60, 100, 170), width=9)
    for x, y in ((120, 90), (240, 150), (80, 200)): d.ellipse((x - 14, y - 14, x + 14, y + 14), outline=(180, 26, 24), width=5)
    put(d, "KEARNEY", "oswald", (20, 6, 120, 26), (40, 40, 44)); P["map_town"] = age(im, .9, 6)
    # motel, gas
    notice("motel_rules", 240, 320, (240, 234, 214), (50, 40, 36), "CHECKOUT 11 AM\n\nNo smoking\nNo pets\nNo parties\nNo raiders (over 2)\n\nTowels are counted.\nWe know, Gary.", "typewriter"); notice("motel_dnd", 90, 200, (166, 36, 32), (246, 240, 224), "DO\nNOT\nDIS-\nTURB\nEVER", "oswald"); notice("gas_notice", 240, 160, (240, 236, 222), (160, 30, 26), "PAY INSIDE\nBEFORE THE\nEND OF THE WORLD", "oswald", (160, 30, 26)); notice("gas_lottery", 200, 260, (30, 110, 70), (250, 220, 90), "$480\nMILLION\nstill\nunclaimed", "lilita"); notice("gas_dog", 240, 180, (206, 44, 30), (250, 226, 120), "2 HOT DOGS\n$2.22\nsince 1998\n(these ones)", "lilita")
    notice("painting_field", 300, 200, (170, 190, 190), (90, 110, 50), " ", "oswald"); im = P["painting_field"]; d = ImageDraw.Draw(im); d.rectangle((0, 110, 300, 200), fill=(186, 150, 60)); [d.line((x, 200, 150 + (x - 150) * .3, 110), fill=(140, 104, 40), width=3) for x in range(-200, 500, 22)]; d.rectangle((210, 66, 232, 112), fill=(150, 140, 130)); d.ellipse((40, 20, 100, 44), fill=(220, 224, 220)); P["painting_field"] = age(im.filter(ImageFilter.GaussianBlur(1.2)), 1, 9)
    # pack into a sheet 2048 wide, tallest first
    S = 2048; at = {}; x = y = row = 0
    for n in sorted(P, key=lambda k: (-P[k].height, -P[k].width)):
        w, h = P[n].size
        if x + w + 4 > S: x = 0; y += row + 4; row = 0
        at[n] = (x, y); x += w + 4; row = max(row, h)
    H = (y + row + 63) // 64 * 64; sheet = Image.new("RGB", (S, H), (60, 56, 50)); rect = {}
    for n, (x, y) in at.items():
        w, h = P[n].size; sheet.paste(P[n], (x, y)); rect[n] = [round((x + 1) / S, 5), round((y + 1) / H, 5), round((w - 2) / S, 5), round((h - 2) / H, 5), round(w / h, 4)]
    sheet.save(OUT + "prints.png"); print("prints", sheet.size)
    json.dump({"_": "Written by tools/places/build_place_prints.py: where each picture lies in assets/places/prints.png (x, y, w, h in 0..1, width / height).", "prints": rect}, open("data/landmarks/place_prints.json", "w"), indent=0)


goods(); prints()
