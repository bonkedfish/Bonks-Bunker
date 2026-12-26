# cast_textures - paints the pictures of the cast: clothes atlases (several people share one: every garment is copied
# from its pack into a cell, dyed, faded, stained and dusted by where on the body each texel sits) and skins (brows,
# stubble, wrinkles, sunburn, dirt over the CC0 MakeHuman skins). Used by build_cast.py; numbers come from cast.json.
# Depends on: numpy, numba, Pillow, uv_raster, paint_brows.
import io
import os

import numba
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, UnidentifiedImageError

import paint_brows
from uv_raster import uv_map

FLAT = (128, 128, 255)


@numba.njit(cache=True)
def _noise(p, seed):
    out = np.zeros(len(p), np.float32)
    for i in range(len(p)):
        x, y, z = p[i, 0], p[i, 1], p[i, 2]
        fx, fy, fz = np.floor(x), np.floor(y), np.floor(z)
        ux, uy, uz = x - fx, y - fy, z - fz
        ux, uy, uz = ux * ux * (3 - 2 * ux), uy * uy * (3 - 2 * uy), uz * uz * (3 - 2 * uz)
        s = 0.0
        for a in range(2):
            for b in range(2):
                for c in range(2):
                    h = (int(fx) + a) * 374761393 + (int(fy) + b) * 668265263 + (int(fz) + c) * 2147483647 + seed * 144665
                    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
                    h = h ^ (h >> 16)
                    s += (h & 0xffff) / 65535.0 * (ux if a else 1 - ux) * (uy if b else 1 - uy) * (uz if c else 1 - uz)
        out[i] = s
    return out


def cloud(pos, size, seed, octaves=4):
    """Fractal noise 0..1 (mean 0.5) over places in metres; `size`: the biggest blobs, m."""
    out, amp, tot = np.zeros(len(pos), np.float32), 1.0, 0.0
    for k in range(octaves):
        out += amp * _noise(pos / size * 2 ** k + 100.0, seed + k)
        tot += amp
        amp *= 0.55
    return np.clip((out / tot - 0.5) * 1.8 + 0.5, 0, 1)


def picture(path):
    """A picture file; some of the packs' PNGs have odd extra chunks Pillow refuses: read without them."""
    try:
        return Image.open(path)
    except UnidentifiedImageError:
        d, k = open(path, "rb").read(), 8
        out = d[:8]
        while k < len(d):
            n = int.from_bytes(d[k:k + 4], "big") + 12
            if d[k + 4:k + 8] in (b"IHDR", b"PLTE", b"tRNS", b"IDAT", b"IEND"):
                out += d[k:k + n]
            k += n
        return Image.open(io.BytesIO(out))


def step(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-12), 0, 1)
    return t * t * (3 - 2 * t)


def spread(img, mask, steps=6):
    """Grows the painted parts outward, so mip-maps don't pull in the background at the seams."""
    img, mask = img.copy(), mask.copy()
    for k in range(steps):
        r = 2 ** k if k < 4 else 8
        for dy, dx in ((0, r), (0, -r), (r, 0), (-r, 0)):
            m2, i2 = np.roll(mask, (dy, dx), (0, 1)), np.roll(img, (dy, dx), (0, 1))
            new = m2 & ~mask
            img[new] = i2[new]
            mask |= m2
    return img


def garment(folder, g, dye, uv, pos, n, rework=None):
    """One garment's cell (n x n): (diffuse, normal) float pictures 0..255. uv, pos: triangles (t, 3, 2 / 3) of the
    fitted piece. dye keys: color + mix (0..1), lum (mean brightness 0..1 wanted), contrast,
    keep_white, patch [[rect, colour], ...], fade, grime, dust (0..1), dust_top_m, stain [[r, g, b], amount], plain [[u0, v0, u1, v1], ...] rects painted over."""
    im = picture(os.path.join(folder, g["diffuse"])).convert("RGBA").resize((n, n), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    rgb = a[..., :3].copy()
    if "holes" in g:   # see-through parts (webbing) become this dark colour: the clothes stay opaque
        rgb[a[..., 3] < 128] = g["holes"]
    p, used = uv_map(uv, pos, n)
    if g.get("wrap_u", 1) != 1:   # a layout wider than one picture: squeezed into the cell by build_cast
        rgb = np.asarray(Image.fromarray(np.concatenate([rgb] * int(g["wrap_u"]), 1).astype(np.uint8)).resize((n, n), Image.LANCZOS)).astype(np.float32)
    for r in dye.get("plain", []):
        x0, x1, y0, y1 = int(r[0] * n), int(r[2] * n), int((1 - r[3]) * n), int((1 - r[1]) * n)
        rgb[y0:y1, x0:x1] = np.median(rgb[used], 0) if len(r) < 5 else r[4]
    lum = rgb @ np.array([0.2126, 0.7152, 0.0722], np.float32)
    mean = max(float(np.median(lum[used])), 4.0)
    ratio = np.clip(lum / mean, 0.1, 4)   # not quite 0: holes painted black take the cloth's colour
    if "color" in dye:
        c = np.array(dye["color"], np.float32) * 255
        d = c * ratio[..., None] ** float(dye.get("contrast", 1.0))
        k = float(dye.get("mix", 1.0))
        rgb = rgb * (1 - k) + d * k
    if "lum" in dye:
        l = np.maximum(rgb @ np.array([0.2126, 0.7152, 0.0722], np.float32), 1.0) / 255
        now = max(float(np.median(l[used])), 0.008)
        if dye.get("keep_white"):   # a curve instead of a factor: white shirt and dark cloth in one picture
            rgb = rgb * (l ** (np.log(float(dye["lum"])) / np.log(now) - 1))[..., None]
        else:
            rgb = rgb * (float(dye["lum"]) / now)
    for r, col in dye.get("patch", []):   # one part (a tie) in a colour of its own
        x0, x1, y0, y1 = int(r[0] * n), int(r[2] * n), int((1 - r[3]) * n), int((1 - r[1]) * n)
        k = rgb[y0:y1, x0:x1].mean(-1, keepdims=True)
        rgb[y0:y1, x0:x1] = np.array(col) * 255 * np.clip(k / max(np.median(k), 1), 0, 2)
    if rework:   # D-216 printed cloth, trims, buttons (cloth_prints), before it is worn and dusty
        rgb = rework(rgb, p, used, ratio)
    q = p[used]
    c = rgb[used]
    seed = int(dye.get("seed", 1))
    big, mid, fine = cloud(q, 0.35, seed), cloud(q, 0.09, seed + 11), cloud(q, 0.018, seed + 23, 3)
    f = 0.6 * float(dye.get("fade", 0.3))   # sun and washing: lighter, greyer in patches, most on the shoulders / knees
    grey = c.mean(1, keepdims=True)
    k = (f * step(0.35, 0.8, big * 0.6 + mid * 0.4))[:, None]
    c = c * (1 - 0.45 * k) + (grey * 0.75 + c * 0.25 + 22) * 0.45 * k
    c *= (1 + 0.18 * (fine - 0.5) * 2 * float(dye.get("mottle", 0.6)))[:, None]
    g_ = float(dye.get("grime", 0.4))
    k = (g_ * step(0.52, 0.85, mid * 0.6 + fine * 0.4))[:, None]
    c = c * (1 - 0.62 * k) + np.array([34, 27, 20]) * 0.35 * k
    if "stain" in dye:
        s, am = dye["stain"]
        k = (am * step(0.66, 0.78, cloud(q, 0.14, seed + 40)))[:, None]
        c = c * (1 - k) + (c * 0.3 + np.array(s) * 255 * 0.7) * k
    top = float(dye.get("dust_top_m", 0.45))
    k = float(dye.get("dust", 0.4)) * (np.clip(1 - q[:, 1] / top, 0, 1) ** 1.3 * (0.45 + 0.9 * mid) + 0.16 * step(0.45, 0.9, big))
    k = np.clip(k, 0, 0.85)[:, None]
    c = c * (1 - k) + (np.array([134, 116, 92]) * (0.6 + 0.5 * fine[:, None])) * k
    out = np.zeros((n, n, 3), np.float32)
    out[used] = np.clip(c, 0, 255)
    nm = np.empty((n, n, 3), np.float32)
    nm[:] = FLAT
    if g.get("normal"):
        nm = np.asarray(picture(os.path.join(folder, g["normal"])).convert("RGB").resize((n, n), Image.LANCZOS)).astype(np.float32)
        if g.get("wrap_u", 1) != 1:
            nm = nm[:, (np.arange(n) * int(g["wrap_u"])) % n]
    return spread(out, used), spread(np.where(used[..., None], nm, 128.0), used)


# --- skins ----------------------------------------------------------------------------------------------------------

def landmarks(v, joint):
    """Places on the plain body of a sex that the painting goes by."""
    lid = (joint("joint-l-upperlid") + joint("joint-l-lowerlid")) / 2
    mid = v[(np.abs(v[:, 0]) < 0.004) & (v[:, 2] > lid[2] - 0.035) & (v[:, 1] > joint("joint-neck")[1])]
    up = lambda lo, hi: mid[(mid[:, 1] > lid[1] + lo) & (mid[:, 1] < lid[1] + hi)]
    nose = up(-0.055, -0.02)
    return {"eye": lid, "nose": nose[nose[:, 2].argmax()], "mouth": lid + np.array([0, -0.066, -0.004]),
            "neck": joint("joint-neck"), "hand": joint("joint-l-hand")}


def beard_mask(v, at):
    """0..1 per place on the head (plain body): where a beard grows."""
    x, y, back = np.abs(v[:, 0]), v[:, 1] - at["mouth"][1], at["mouth"][2] - v[:, 2]
    line = -0.006 + 0.062 * np.clip(back / 0.09, 0, 1) ** 1.5   # the cheek line rises to the sideburns
    low = 1 - step(-0.004, 0.012, y - line)
    tache = step(0.008, 0.013, y) * (1 - step(0.017, 0.022, y)) * (1 - step(0.024, 0.034, x)) * (back < 0.03)
    lips = 1 - np.exp(-(((x / 0.027) ** 2 + ((y + 0.002) / 0.0115) ** 2)) ** 3)
    m = np.maximum(low * step(-0.085, -0.055, y) * lips, tache)
    return np.clip(m * (1 - step(0.088, 0.098, back)), 0, 1)


def beard_part(kind, v, at):
    """1 where this cut of beard has hair (D-216): "" everything, tache, horseshoe (runs down beside the mouth), goatee, chops."""
    if not kind:
        return np.ones(len(v))
    x, y = np.abs(v[:, 0]), v[:, 1] - at["mouth"][1]
    tache = step(0.004, 0.009, y) * (1 - step(0.034, 0.042, x))
    if kind == "tache":
        return tache
    if kind == "horseshoe":
        return np.maximum(tache, step(0.018, 0.024, x) * (1 - step(0.036, 0.042, x)) * step(-0.05, -0.04, y))
    if kind == "goatee":
        return 1 - step(0.028, 0.038, x)
    return step(0.034, 0.044, x)   # chops


def scalp_mask(v, at):
    """0..1 per place on the head (plain body): where hair grows."""
    y, back = v[:, 1] - at["eye"][1], at["mouth"][2] - v[:, 2]
    x = np.abs(v[:, 0])
    line = np.interp(back, [0.0, 0.03, 0.06, 0.082, 0.092, 0.125, 0.14], [0.066, 0.064, 0.05, 0.02, 0.0, -0.012, -0.05])
    line = line + 0.010 * np.exp(-((x - 0.045) / 0.012) ** 2) * (back < 0.05)   # the temples recede
    ear = np.exp(-(((y + 0.014) / 0.036) ** 2 + ((back - 0.105) / 0.024) ** 2) ** 3) * step(0.064, 0.07, x)
    return step(-0.004, 0.010, y - line + (cloud(v, 0.012, 5) - 0.5) * 0.010) * (1 - ear)


def skin(src, dst, s, pos_tri, uv_tri, at, n=2048):
    """A person's skin from a MakeHuman one. s: base, tone [r, g, b] multiply, brow [r, g, b] 0-255, brow_thick,
    stubble (0..1) + stubble_color, scalp (0..1: shaved hair shadow), wrinkles, ruddy, freckles, dirt (0..1), lips."""
    thick = list(paint_brows.THICK)
    paint_brows.THICK = [t * float(s.get("brow_thick", 1.0)) for t in thick]
    paint_brows.paint(src, dst, tuple(s.get("brow", (50, 36, 26))), int(s.get("seed", 1)))
    paint_brows.THICK = thick
    a = np.asarray(Image.open(dst).convert("RGB").resize((n, n))).astype(np.float32)
    p, used = uv_map(uv_tri, pos_tri, n)
    q, c = p[used], a[used]
    seed = int(s.get("seed", 1))
    eye, mouth = at["eye"], at["mouth"]
    head = step(at["neck"][1] - 0.03, at["neck"][1] + 0.01, q[:, 1]) * (np.abs(q[:, 0]) < 0.14)
    ax = np.abs(q[:, 0])
    if "tone" in s:
        c = c * np.array(s["tone"], np.float32)
    c *= (1 + 0.10 * (cloud(q, 0.05, seed) - 0.5) * 2)[:, None]   # uneven, not airbrushed
    r = float(s.get("ruddy", 0.3))   # nose, cheeks, ears, knuckles catch the sun
    nose = np.exp(-((ax / 0.015) ** 2 + ((q[:, 1] - at["nose"][1]) / 0.012) ** 2)) * (q[:, 2] > eye[2] - 0.03)
    cheek = np.exp(-(((ax - 0.048) / 0.02) ** 2 + ((q[:, 1] - at["nose"][1] - 0.004) / 0.016) ** 2)) * (q[:, 2] > eye[2] - 0.06)
    k = (r * np.clip(nose + 0.8 * cheek, 0, 1) * head * (0.6 + 0.8 * cloud(q, 0.02, seed + 3)))[:, None]
    c = c * (1 - k) + c * np.array([1.05, 0.74, 0.70]) * k
    w = float(s.get("wrinkles", 0.0))
    if w:
        def line(d, wid):
            return np.exp(-(d / wid) ** 2)
        wob = (cloud(q, 0.02, seed + 5) - 0.5) * 0.006
        y, front = q[:, 1], step(-0.06, -0.03, q[:, 2] - eye[2])
        lines = np.zeros(len(q), np.float32)
        for up, st in ((0.034, 0.8), (0.042, 1.0), (0.050, 0.9), (0.057, 0.5)):   # forehead
            lines += st * line(y - eye[1] - up - 5 * ax ** 2 + wob, 0.0011) * (1 - step(0.035, 0.055, ax)) * front
        for sl in (-0.5, -0.1, 0.35):   # crow's feet
            lines += 0.8 * line(y - eye[1] - sl * (ax - eye[0] - 0.018) + wob * 0.6, 0.0009) * step(eye[0] + 0.019, eye[0] + 0.023, ax) * (1 - step(eye[0] + 0.032, eye[0] + 0.042, ax))
        lines += 0.7 * line(y - eye[1] + 0.016 + 5 * (ax - eye[0]) ** 2 + wob * 0.5, 0.0012) * (np.abs(ax - eye[0]) < 0.018)
        lines += 1.0 * line(ax - 0.017 - (at["nose"][1] - y) * 0.5 + wob * 0.5, 0.0016) * step(mouth[1] - 0.012, mouth[1] - 0.002, y) * (1 - step(at["nose"][1] - 0.002, at["nose"][1] + 0.006, y)) * front
        k = (np.clip(lines, 0, 1) * w * 0.42 * head)[:, None]
        c = c * (1 - k) + c * np.array([0.52, 0.40, 0.36]) * k
        k = (w * 0.35 * step(0.62, 0.75, cloud(q, 0.012, seed + 8)) * head)[:, None]   # age spots
        c = c * (1 - k) + c * np.array([0.78, 0.66, 0.56]) * k
    fr = float(s.get("freckles", 0.0))
    if fr:
        k = (fr * step(0.60, 0.70, cloud(q, 0.0045, seed + 9, 2)) * np.clip(cheek + nose * 0.7, 0, 1) * head)[:, None]
        c = c * (1 - k) + c * np.array([0.74, 0.58, 0.46]) * k
    grain = np.random.default_rng(seed).random(len(q)).astype(np.float32)
    gr = np.zeros((n, n), np.float32)   # hair ends: fine grain, softened so it reads as shadow, not as dots
    gr[used] = grain
    grain = np.asarray(Image.fromarray((gr * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))).astype(np.float32)[used] / 255
    grain = np.clip((grain - 0.5) * 2.2 + 0.5, 0, 1)
    b = float(s.get("stubble", 0.0))
    if b:
        k = np.clip(beard_mask(q, at) * head * b * (0.55 + 0.5 * cloud(q, 0.03, seed + 14)) * (0.55 + 0.75 * grain), 0, 0.9)[:, None]
        c = c * (1 - k) + np.array(s.get("stubble_color", s.get("brow", (50, 36, 26))), np.float32) * k
    h = float(s.get("scalp", 0.0))
    if h:   # shaved or thin hair in the hair colour
        k = np.clip(scalp_mask(q, at) * h * (0.7 + 0.5 * grain), 0, 0.92)[:, None] * head[:, None]
        c = c * (1 - k) + np.array(s.get("brow", (50, 36, 26)), np.float32) * 1.05 * k
    d = float(s.get("dirt", 0.0))
    if d:
        k = np.clip(d * step(0.5, 0.82, cloud(q, 0.05, seed + 17) * 0.65 + cloud(q, 0.012, seed + 18) * 0.35), 0, 0.8)[:, None]
        c = c * (1 - 0.55 * k) + np.array([70, 54, 40]) * 0.4 * k
    lid = np.exp(-((((ax - eye[0]) / 0.0165) ** 2 + ((q[:, 1] - eye[1]) / 0.0065) ** 2 - 1) / 0.35) ** 2) * head * (q[:, 2] > eye[2] - 0.04)
    k = (float(s.get("lash", 0.45)) * lid)[:, None]   # the lash line round the eyes
    c = c * (1 - k) + c * np.array([0.35, 0.27, 0.25]) * k
    c = c * float(s.get("gain", 1.0))
    a[used] = np.clip(c, 0, 255)
    Image.fromarray(np.clip(spread(a, used), 0, 255).astype(np.uint8)).save(dst)


def beard_picture(n=1024):
    """Hair ends for the beard shells: 4 quarters = 4 layers, the same strands thinning out outward (alpha)."""
    rng = np.random.default_rng(7)
    h = n // 2
    img = np.zeros((n, n, 4), np.uint8)
    base = Image.new("L", (h, h), 0)
    d = ImageDraw.Draw(base)
    for _ in range(26000):   # short strokes, falling
        x, y, ln = rng.random() * h, rng.random() * h, 5 + rng.random() * 10
        d.line([x, y, x + (rng.random() - 0.5) * 7, y + ln], fill=int(60 + 195 * rng.random()), width=1)
    strand = np.asarray(base).astype(np.float32)
    for k, cut in enumerate((40, 95, 150, 200)):
        y, x = (k // 2) * h, (k % 2) * h
        img[y:y + h, x:x + h, :3] = np.clip(35 + 18 * k + strand * 0.42 + rng.normal(0, 12, (h, h)), 0, 255)[..., None]
        img[y:y + h, x:x + h, 3] = np.where(strand > cut, 255, 0)
    return img


def hair_picture(dst, root, styles, beard_cell, n=2048):
    """Several hairstyles' pictures in one, all equally bright (the game tints them), with the beard's layers."""
    out = np.zeros((n, n, 4), np.uint8)
    for h in styles:
        x, y, w = h["cell"]
        a = np.asarray(picture(os.path.join(root, h["diffuse"])).convert("RGBA").resize((w, w), Image.LANCZOS)).astype(np.float32)
        on = a[..., 3] > 110
        l = a[..., :3] @ np.array([0.2126, 0.7152, 0.0722], np.float32)
        l = np.clip(0.30 * 255 * (l / max(np.median(l[on]), 3.0)) ** float(h.get("contrast", 0.8)), 0, 255)
        l = spread(l[..., None], on, 5)[..., 0]
        out[y:y + w, x:x + w, :3] = l[..., None]
        out[y:y + w, x:x + w, 3] = a[..., 3]
    if beard_cell:
        x, y, w = beard_cell
        out[y:y + w, x:x + w] = beard_picture(w)
    Image.fromarray(out).save(dst)
