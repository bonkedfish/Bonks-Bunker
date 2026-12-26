"""paint_brows.py (D-168) - adds eyebrows to the MakeHuman skin textures (the exports came without the eyebrow
proxy, so faces had none). Writes <skin>_brows.png next to each source; appearance.json points the skins at them.
Brows are drawn as many short hair strokes along two arcs above the eyes in MakeHuman's shared UV layout (the face is
turned 90 degrees in the texture: the top of the head is toward -x; 2048 px textures, coordinates scale with size).
Also recolours the pink button on the denim shorts (female_casualsuit02_diffuse.png, in place - it read as skin
showing through the fly) to dull brass; that edit is idempotent.
Run: python tools/characters/paint_brows.py  (from the project root; needs Pillow). Deterministic. Depends on nothing.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DIR = "assets/characters/makehuman_parts/textures"
SKINS = {  # source -> brow colour (r, g, b)
    "young_lightskinned_male_diffuse.png": (58, 40, 28),
    "young_lightskinned_female_diffuse.png": (70, 48, 32),
    "young_lightskinned_female_diffuse3.png": (52, 36, 24),
    "young_darkskinned_male_diffuse.png": (18, 13, 10),
}
MID_Y = 1058.0  # face midline (between the eyes), 2048 px
# one brow, from its inner end to its outer tail: (y offset from the midline, x) - x smaller = higher on the face
ARC = [(-26, 1682), (-48, 1675), (-74, 1672), (-98, 1676), (-120, 1687)]
THICK = [16, 14, 11, 8, 4]  # brow height (px) along the arc


def _along(t):
    i = min(int(t * (len(ARC) - 1)), len(ARC) - 2)
    f = t * (len(ARC) - 1) - i
    (y0, x0), (y1, x1) = ARC[i], ARC[i + 1]
    th = THICK[i] + (THICK[i + 1] - THICK[i]) * f
    return y0 + (y1 - y0) * f, x0 + (x1 - x0) * f, th


def paint(src, dst, colour, seed):
    img = Image.open(src).convert("RGB")
    s = img.size[0] / 2048.0
    layer = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    for side in (-1, 1):
        for k in range(40):  # a soft base under the hairs, so they don't read as hatching
            t = k / 39.0
            dy, x, th = _along(t)
            r = th * 0.42 * s
            cx, cy = x * s, (MID_Y + side * dy) * s
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=46)
        for _ in range(1600):
            t = rng.random() ** 0.85
            dy, x, th = _along(t)
            y = MID_Y + side * dy
            x += rng.uniform(-th, th) * 0.5
            y += rng.uniform(-2.0, 2.0)
            # hairs grow outward along the brow and a little up (toward -x), steeper at the inner end
            ang = math.atan2(-(0.9 - 0.7 * t), side * 1.0) + rng.uniform(-0.25, 0.25)
            ln = rng.uniform(5.0, 10.0)
            a = int(255 * rng.uniform(0.2, 0.45) * (0.6 + 0.4 * min(1.0, (1.0 - t) * 2.5)))
            p0 = (x * s, y * s)
            p1 = ((x + math.sin(ang) * ln * 0.4) * s, (y + math.cos(ang) * ln) * s)
            d.line([p0, p1], fill=a, width=max(1, int(round(1.2 * s))))  # drawn over the base
    layer = layer.filter(ImageFilter.GaussianBlur(0.6 * s))
    # multiply toward the hair colour, so the skin's own shading shows through (no grey paint look)
    m = np.minimum(np.asarray(layer, dtype=np.float32) / 255.0 * 1.6, 0.92)[..., None]
    rgb = np.asarray(img, dtype=np.float32)
    dark = rgb * (np.array(colour, dtype=np.float32) / 255.0) * 1.15
    Image.fromarray(np.clip(rgb * (1.0 - m) + dark * m, 0, 255).astype(np.uint8)).save(dst)


BUTTON = ("female_casualsuit02_diffuse.png", (1540, 840, 1680, 920))  # 2048 px box round the button


def brass_button(path, box):
    img = Image.open(path).convert("RGB")
    s = img.size[0] / 2048.0
    x0, y0, x1, y1 = [int(v * s) for v in box]
    a = np.asarray(img).astype(np.float32)
    part = a[y0:y1, x0:x1]
    pink = (part[..., 0] - part[..., 1] > 25) & (part[..., 0] > 140)
    lum = part.mean(axis=2, keepdims=True) / 255.0
    brass = np.array([150.0, 118.0, 62.0]) * (0.45 + 0.75 * lum)
    part[pink] = brass[pink]
    a[y0:y1, x0:x1] = part
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(path)


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    brass_button(os.path.join(root, DIR, BUTTON[0]), BUTTON[1])
    print("button recoloured in", BUTTON[0])
    for i, (name, col) in enumerate(SKINS.items()):
        src = os.path.join(root, DIR, name)
        dst = src.replace(".png", "_brows.png")
        paint(src, dst, col, 168 + i)
        print("wrote", dst)


if __name__ == "__main__":
    main()
