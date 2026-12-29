#!/usr/bin/env python3
"""club_prints.py - D-227 the painted portraits in the Kearney Country Club: turns studio photographs of the club's own people into oil paintings and packs them into one sheet
(assets/places/club_prints.png + data/landmarks/club_prints.json: name -> [x, y, w, h, ratio] in shares of the sheet; club_rooms.gd club_pic).
Usage: python3 tools/places/club/club_prints.py <folder with portrait_*.png>  (photographs: tests/studio.tscn, job in this folder: club_prints_job.json). Needs PIL, numpy, scipy."""
import json, sys
import numpy as np
from PIL import Image, ImageEnhance, ImageOps
from scipy.ndimage import uniform_filter, gaussian_filter, binary_fill_holes, binary_closing, label
W, H, COLS = 256, 320, 4
# which photograph hangs as which member: file, mirrored, warmth, name of the wall colour behind
WHO = [("chairman", 0, 1.08, (34, 44, 34)), ("member_m", 0, 1.04, (52, 38, 28)), ("member_f", 0, 1.05, (30, 40, 52)), ("member_m2", 0, 1.02, (48, 44, 30)), ("enforcer", 0, 1.0, (40, 30, 30)), ("member_m", 1, .92, (26, 34, 44)), ("member_m2", 1, 1.12, (56, 36, 26)), ("harriet", 0, 1.04, (44, 40, 52))]


def oil(a, r=3):
    """Kuwahara: every point takes the mean of the calmest of the four squares round it; that is what flat brush strokes look like."""
    a = a.astype(np.float32); g = a.mean(2); n = 2 * r + 1; best, out = None, np.zeros_like(a)
    m2 = uniform_filter(g * g, n); m = uniform_filter(g, n); var = m2 - m * m; cols = np.stack([uniform_filter(a[..., c], n) for c in range(3)], -1)
    for dy in (-r, r):
        for dx in (-r, r):
            v = np.roll(var, (dy, dx), (0, 1)); c = np.roll(cols, (dy, dx), (0, 1))
            if best is None: best, out = v.copy(), c.copy()
            else:
                k = v < best; best[k] = v[k]; out[k] = c[k]
    return out


def figure(a):
    """The person before the plain wall: the wall's light is a smooth surface through the picture's upper corners and sides; what differs is the figure, holes filled."""
    h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32) / h; f = np.stack([np.ones_like(xx), xx, yy, xx * xx, yy * yy, xx * yy], -1)
    side = np.zeros((h, w), bool); side[:int(h * .16)] = True; side[:int(h * .42), :int(w * .1)] = True; side[:int(h * .42), -int(w * .1):] = True
    wall = np.stack([f @ np.linalg.lstsq(f[side], a[side][:, c], rcond=None)[0] for c in range(3)], -1); d = gaussian_filter(np.abs(a - wall).sum(2), .8)
    k = binary_closing(d > 16, iterations=5); k[-1] = True; k = binary_fill_holes(k); k[-1] = k[-2]; parts, n = label(k); return parts == (np.argmax(np.bincount(parts.ravel())[1:]) + 1)


def paint(path, mirror, warm, wall, seed):
    im = Image.open(path).convert("RGB"); cut = figure(np.asarray(im).astype(np.float32)); w, h = im.size
    rows = np.nonzero(cut.any(1))[0]; top = rows[0]; head = np.nonzero(cut[top + int(h * .16)])[0].mean()
    k = h * .72 / H; x0 = min(max(head - W * k / 2, 0), w - W * k); y0 = min(max(top - h * .06, 0), h - H * k); box = [int(v) for v in (x0, y0, x0 + W * k, y0 + H * k)]
    im = im.crop(box).resize((W * 2, H * 2), Image.LANCZOS); m = Image.fromarray((cut * 255).astype(np.uint8)).crop(box).resize((W * 2, H * 2), Image.LANCZOS)
    if mirror: im, m = ImageOps.mirror(im), ImageOps.mirror(m)
    a = np.asarray(im).astype(np.float32); mask = gaussian_filter(np.asarray(m).astype(np.float32) / 255, 1.4)[..., None]
    rng = np.random.default_rng(seed); cloud = gaussian_filter(rng.normal(size=a.shape[:2]), 34); cloud = cloud / np.abs(cloud).max()
    yy, xx = np.mgrid[0:H * 2, 0:W * 2]; glow = np.exp(-(((xx - W) / (W * .9)) ** 2 + ((yy - H * .8) / (H * .9)) ** 2))
    back = np.array(wall, np.float32) * (0.55 + 1.1 * glow + .35 * cloud)[..., None]
    a = a * mask + back * (1 - mask); a = oil(oil(a, 2), 1); a += (a - gaussian_filter(a, (3, 3, 0))) * .5
    a[..., 0] *= warm; a[..., 2] *= 2 - warm; a *= .93; a = a * .92 + np.array([20, 14, 5])      # old varnish
    edge = np.clip(1.15 - .55 * (((xx - W) / W) ** 2 + ((yy - H) / H) ** 2), .45, 1)[..., None]; a = a * edge
    crack = gaussian_filter(rng.normal(size=a.shape[:2]), (1.2, .5)); a += (crack * 9)[..., None]
    return ImageEnhance.Color(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))).enhance(1.08).resize((W, H), Image.LANCZOS)


def main(folder):
    rows = (len(WHO) + COLS - 1) // COLS; sheet = Image.new("RGB", (COLS * W, rows * H)); prints = {}
    for i, (f, m, warm, wall) in enumerate(WHO):
        x, y = i % COLS * W, i // COLS * H; sheet.paste(paint("%s/portrait_%s.png" % (folder, f), m, warm, wall, 40 + i), (x, y))
        p = 1.5; prints["member_%d" % i] = [round((x + p) / sheet.width, 5), round((y + p) / sheet.height, 5), round((W - 2 * p) / sheet.width, 5), round((H - 2 * p) / sheet.height, 5), W / H]
    sheet.save("assets/places/club_prints.png")
    json.dump({"note": "Written by tools/places/club/club_prints.py (D-227).", "prints": prints}, open("data/landmarks/club_prints.json", "w"), indent="\t")


if __name__ == "__main__": main(sys.argv[1])
