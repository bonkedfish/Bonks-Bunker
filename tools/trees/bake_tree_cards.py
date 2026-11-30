# bake_tree_cards — D-130: turns the downloaded CC0 leaf / needle atlases into the leaf-card textures TreeMesh's
# textured trees use, so a re-download or re-tune is just a re-run. Writes assets/textures/tree_cards/:
#   broad_clusters.png  2x2 cells, each a twig carrying ~26 leaves cut from leaves_broad (LeafSet024)
#   needle_sprigs.png   the 3 sprigs of leaves_needle (LeafSet019) turned base-down / tip-up, side by side
#   cards.json          per texture: cells or sprig rects (UV, base at v1), so the mesh code needs no pixel numbers
# Colours become grey (linear luminance) scaled to 0.5 on average, so TreeMesh tints each species with
# vertex colour = canopy_color * 2 (Godot multiplies the linear texture by the vertex colour). Transparent pixels get
# the blurred leaf colour, so mipmaps don't fringe dark.
# Usage: python3 bake_tree_cards.py <project dir>   Depends on: numpy, Pillow.
import json
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELL = 512
SIZE = 1024


def to_lin(a):
    a = a / 255.0
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)


def to_srgb(a):
    a = np.clip(a, 0.0, 1.0)
    return np.where(a <= 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055) * 255.0


def load_rgba(folder):
    rgb = Image.open(os.path.join(folder, "albedo.jpg")).convert("RGB")
    a = Image.open(os.path.join(folder, "opacity.jpg")).convert("L")
    im = rgb.copy()
    im.putalpha(a)
    return im


def finish(im):
    """Normalise the mean linear colour of opaque pixels to 0.5 grey, and bleed colour into transparent pixels."""
    arr = np.asarray(im).astype(np.float64)
    a = arr[:, :, 3] / 255.0
    lin = to_lin(arr[:, :, :3])
    mask = a > 0.5
    mean = lin[mask].mean(0)
    lum = lin @ np.array([0.2126, 0.7152, 0.0722])  # grey: the species tint gives the colour (per-channel
    lum = lum / lum[mask].mean() * 0.5             # division turned brown needle tips magenta)
    rgb = to_srgb(np.repeat(lum[:, :, None], 3, 2))
    out = np.dstack([rgb, arr[:, :, 3]]).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    # colour bleed: blurred premultiplied colour / blurred alpha, used where alpha is low
    pre = Image.fromarray(np.dstack([rgb * a[:, :, None], a * 255]).astype(np.uint8), "RGBA")
    blur = np.asarray(pre.filter(ImageFilter.GaussianBlur(12))).astype(np.float64)
    ba = np.maximum(blur[:, :, 3:4] / 255.0, 1e-3)
    bleed = np.clip(blur[:, :, :3] / ba, 0, 255)
    keep = (a[:, :, None] > 0.02)
    rgb2 = np.where(keep, rgb, bleed)
    return Image.fromarray(np.dstack([rgb2, arr[:, :, 3]]).astype(np.uint8), "RGBA"), mean.tolist()


def leaves_from_atlas(im):
    """The 3x3 single leaves (stem down), each cropped to its alpha box."""
    out = []
    w = im.width // 3
    for gy in range(3):
        for gx in range(3):
            c = im.crop((gx * w, gy * w, gx * w + w, gy * w + w))
            box = c.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox()
            out.append(c.crop(box))
    return out


def place(canvas, leaf, base, ang, length):
    """Paste leaf so its stem end sits at base and it points along angle ang (radians, 0 = up), `length` px long."""
    k = length / leaf.height
    lf = leaf.resize((max(2, int(leaf.width * k)), max(2, int(leaf.height * k))), Image.LANCZOS)
    # pad so the stem (bottom centre) is the image centre, then rotate about it
    w, h = lf.size
    pad = Image.new("RGBA", (max(w, 2 * h), 2 * h), (0, 0, 0, 0))
    pad.paste(lf, ((pad.width - w) // 2, 0))
    rot = pad.rotate(-math.degrees(ang), resample=Image.BICUBIC, expand=False)
    canvas.alpha_composite(rot, (int(base[0] - rot.width / 2), int(base[1] - rot.height / 2)))


def broad_cell(rng, leaves, ox, oy):
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    draw = ImageDraw.Draw(cell)
    twigs = []
    # main twig from the bottom centre up, 3 side twigs
    a = (CELL * 0.5 + rng.uniform(-30, 30), CELL - 12)
    b = (CELL * 0.5 + rng.uniform(-60, 60), 70)
    twigs.append((a, b))
    for k in range(3):
        t = 0.3 + 0.22 * k
        p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        side = -1 if k % 2 == 0 else 1
        q = (p[0] + side * rng.uniform(120, 190), p[1] - rng.uniform(60, 130))
        twigs.append((p, q))
    for p, q in twigs:
        draw.line([p, q], fill=(70, 55, 40, 255), width=5)
    n = 0
    for p, q in twigs:
        steps = 9 if (p, q) == twigs[0] else 6
        for s in range(steps):
            t = (s + 0.7) / steps
            base = (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)
            twig_ang = math.atan2(q[0] - p[0], -(q[1] - p[1]))
            side = 1 if s % 2 else -1
            ang = twig_ang + side * rng.uniform(0.5, 1.1)
            place(cell, rng.choice(leaves), base, ang, rng.uniform(95, 135))
            n += 1
        place(cell, rng.choice(leaves), q, math.atan2(q[0] - p[0], -(q[1] - p[1])), rng.uniform(100, 130))
    return cell


def main():
    project = sys.argv[1]
    tex = os.path.join(project, "assets/textures")
    out_dir = os.path.join(tex, "tree_cards")
    os.makedirs(out_dir, exist_ok=True)
    rng = random.Random(130)
    meta = {"_comment": "D-130, written by tools/trees/bake_tree_cards.py. UV rects are [u0, v0, u1, v1] with the "
                        "twig / sprig base at v1 (bottom) and the tip at v0. Textures are grey, 0.5 on average (linear): "
                        "tint with vertex colour = canopy_color * 2."}
    # broadleaf clusters
    leaves = leaves_from_atlas(load_rgba(os.path.join(tex, "leaves_broad")))
    atlas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    rects = []
    for i in range(4):
        ox, oy = (i % 2) * CELL, (i // 2) * CELL
        atlas.alpha_composite(broad_cell(rng, leaves, ox, oy), (ox, oy))
        rects.append([ox / SIZE, oy / SIZE, (ox + CELL) / SIZE, (oy + CELL) / SIZE])
    img, mean = finish(atlas)
    img.save(os.path.join(out_dir, "broad_clusters.png"), optimize=True)
    cover = float((np.asarray(img)[:, :, 3] > 128).mean())
    meta["broad"] = {"texture": "res://assets/textures/tree_cards/broad_clusters.png", "rects": rects,
                     "aspect": [1.0] * 4, "source_mean_linear": mean, "coverage": round(cover, 3)}
    # needle sprigs: find the 3 sprigs as horizontal bands of the opacity map, turn tip-up
    im = load_rgba(os.path.join(tex, "leaves_needle"))
    alpha = np.asarray(im.getchannel("A")) > 40
    rows = alpha.any(1)
    bands, start = [], None
    for y, on in enumerate(rows):
        if on and start is None:
            start = y
        if not on and start is not None:
            if y - start > 40:
                bands.append((start, y))
            start = None
    if start is not None:
        bands.append((start, len(rows)))
    atlas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    col = SIZE // len(bands)
    rects, aspects = [], []
    for i, (y0, y1) in enumerate(bands):
        sub = im.crop((0, y0, im.width, y1))
        sub = sub.crop(sub.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
        sub = sub.rotate(-90, expand=True)  # stem was at the right: now at the bottom, tip up
        k = min((col - 8) / sub.width, (SIZE - 8) / sub.height)
        sub = sub.resize((int(sub.width * k), int(sub.height * k)), Image.LANCZOS)
        x = i * col + (col - sub.width) // 2
        y = SIZE - 4 - sub.height
        atlas.alpha_composite(sub, (x, y))
        rects.append([x / SIZE, y / SIZE, (x + sub.width) / SIZE, (y + sub.height) / SIZE])
        aspects.append(round(sub.width / sub.height, 3))
    img, mean = finish(atlas)
    img.save(os.path.join(out_dir, "needle_sprigs.png"), optimize=True)
    meta["needle"] = {"texture": "res://assets/textures/tree_cards/needle_sprigs.png", "rects": rects,
                      "aspect": aspects, "source_mean_linear": mean}
    with open(os.path.join(out_dir, "cards.json"), "w", encoding="utf-8") as fh:
        json.dump(meta, fh, indent="\t")
    print(json.dumps(meta, indent=1))


if __name__ == "__main__":
    main()
