# D-218 S: draws every flat text of the school (tools/khs/ink_texts.json, written by build_kearney_high.tscn) into assets/khs/ink.png, white with worn
# alpha, and its places into tools/khs/ink.json. Order: build the school, this script, --import, build the school again. Run from the project's folder.
import json, numpy as np
from PIL import Image, ImageDraw, ImageFont
W = 2048; texts = json.load(open("tools/khs/ink_texts.json")); S = 48; K = 64 / S
items = []
for key in texts:
    font, s = key.split("|", 1); f = ImageFont.truetype("assets/fonts/%s.ttf" % font, S); a, b = f.getmetrics(); L = s.split("\n"); lh = a + b
    w = int(max(f.getlength(l) for l in L)) + 10; items.append((lh * len(L) + 4, w, key, f, L, lh))
items.sort(key=lambda t: (-t[0], -t[1])); x = y = row = 0; place = []
for h, w, key, f, L, lh in items:
    k = min(1.0, (W - 4) / w)
    if x + w * k > W: x = 0; y += row + 4; row = 0
    place.append((x, y, k)); x += int(w * k) + 6; row = max(row, int(h * k) + 1)
H = next(p for p in (256, 512, 1024, 2048) if p >= y + row); im = Image.new("L", (W, H)); rects = {}
for (h, w, key, f, L, lh), (x, y, k) in zip(items, place):
    t = Image.new("L", (w, h)); d = ImageDraw.Draw(t)
    for i, l in enumerate(L): d.text(((w - f.getlength(l)) / 2, i * lh + 2), l, font=f, fill=255)
    if k < 1: t = t.resize((int(w * k), int(h * k)), Image.LANCZOS)
    im.paste(t, (x, y)); rects[key] = [x / W, y / H, t.width / W, t.height / H, round(w * K, 2), round(h * K, 2)]
g = np.random.default_rng(5); n = np.asarray(Image.fromarray((g.random((H // 12, W // 12)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255
fine = np.asarray(Image.fromarray((g.random((H // 3, W // 3)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), dtype=np.float32) / 255
a = np.asarray(im, dtype=np.float32) / 255 * np.clip(1.25 - 1.0 * np.clip(n * .6 + fine * .4 - .45, 0, 1) * 2.4, .25, 1)
Image.fromarray(np.dstack([np.full((H, W, 3), 255, np.uint8), (a * 255).astype(np.uint8)]), "RGBA").save("assets/khs/ink.png")
json.dump({"note": "made by build_khs_ink.py", "rects": rects}, open("tools/khs/ink.json", "w"), indent=0, ensure_ascii=False); print(len(items), "texts", W, H)
