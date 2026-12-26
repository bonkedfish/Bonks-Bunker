# bake_shop_letters.py - D-218: the faded shop names on the sign bands of generated downtown fronts: one grey atlas (white = paint left on
# the board), 2 columns x 16 rows of 512 x 64 px, read by shaders/house_trim.gdshader (kind LETTERS); shop_fronts.gd picks a
# field. Every name is invented. Run: python3 tools/decals/bake_shop_letters.py. Depends on: PIL, numpy, assets/fonts.
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
NAMES = [("SANDHILL SHOE HOSPITAL", "rye"), ("Crane's Nest Diner", "lobster"), ("BISON BOB'S BAIT", "alfa_slab"), ("PRAIRIE TAILOR", "playfair"),
    ("THE SQUEAKY PLOW", "rye"), ("LAST ROW POPCORN", "bebas"), ("Milo & Daughter Hats", "playfair"), ("WINDBREAK DRUGS", "staatliches"),
    ("CORNSILK RECORDS", "righteous"), ("TWO SILOS HARDWARE", "alfa_slab"), ("Dusty Rose Florist", "pacifico"), ("FLATWATER CAMERA", "oswald"),
    ("HAILSTONE GLASS", "bebas"), ("Grandpa Lund's Candy", "lobster"), ("COTTONWOOD BOOKS", "playfair"), ("BIG SKY-ISH TRAVEL", "righteous"),
    ("HUSKED! TAMALES", "alfa_slab"), ("NICKEL CREEK SHAVES", "rye"), ("SOD HOUSE CARPETS", "staatliches"), ("Velma's Permanent Waves", "pacifico"),
    ("THE HONEST SCALE CO.", "oswald"), ("MEADOWLARK MUSIC", "playfair"), ("GRAIN BELT BUCKLES", "rye"), ("OVERPASS OPTICAL", "bebas"),
    ("Second Helping Cafe", "lobster"), ("TUMBLEWEED VACUUMS", "alfa_slab"), ("NORTH FORK KNIVES", "staatliches"), ("LEVEL LAND BILLIARDS", "righteous"),
    ("Aunt Opal's Yarn", "pacifico"), ("COLD FRONT ICE CREAM", "bebas"), ("SILVER HOE GARDEN CO.", "oswald"), ("PLENTY OF PARKING PIES", "alfa_slab")]
W, H = 512, 64
rng = np.random.default_rng(218)
sheet = Image.new("L", (W * 2, H * 16), 0)
for i, (name, face) in enumerate(NAMES):
    big = Image.new("L", (W * 4, H * 4), 0)
    d = ImageDraw.Draw(big)
    size = 210
    while True:
        font = ImageFont.truetype(os.path.join(ROOT, "assets/fonts", face + ".ttf"), size)
        x0, y0, x1, y1 = d.textbbox((0, 0), name, font=font)
        if x1 - x0 <= W * 4 - 90 and y1 - y0 <= H * 4 - 50:
            break
        size -= 4
    d.text(((W * 4 - x1 - x0) / 2, (H * 4 - y1 - y0) / 2), name, font=font, fill=255)
    a = np.asarray(big.resize((W, H), Image.LANCZOS), float) / 255
    n = np.asarray(Image.fromarray((rng.random((H // 4, W // 8)) * 255).astype("uint8")).resize((W, H), Image.BICUBIC), float) / 255
    n = n * 0.65 + rng.random((H, W)) * 0.35
    a *= np.clip((n - 0.22) * 5, 0.12, 1)        # flaked in patches
    sheet.paste(Image.fromarray((a * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.4)), ((i % 2) * W, (i // 2) * H))
out = os.path.join(ROOT, "assets/textures/shop_letters/letters.png")
sheet.save(out)
print(out, sheet.size)
