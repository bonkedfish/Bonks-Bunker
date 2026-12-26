# make_tee_texture - turns MakeHuman's sporty blue tee (big orange logo, orange piping) into a plain, washed-out
# cotton tee: logo and piping are filled with the cloth round them, the blue is faded and dusted, seams and hems get a
# darker worn edge. The tee's flat normal map gets soft wrinkles (armpits, under the bust, waist, small of the back,
# sleeves) and stitched hems, with a little of their shade in the colour; normal maps come out at 2k. Jeans / shorts in the same texture are left alone. Reads the originals in
# makehuman_exports/textures/, writes assets/characters/makehuman_parts/textures/ (same names, D-212).
# Run (repo root): python3 tools/characters/make_tee_texture.py     Depends on: numpy, scipy, Pillow.
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "makehuman_exports/textures")
OUT = os.path.join(HERE, "../../assets/characters/makehuman_parts/textures")
NAMES = ["female_casualsuit01_diffuse.png", "female_casualsuit02_diffuse.png"]
FOLD = 0.30          # steepest slope of a wrinkle
FADE = 0.30          # how far the blue goes toward its washed-out grey-blue
WASHED = np.array([112.0, 128.0, 146.0])
DUST = np.array([150.0, 132.0, 106.0])


def tee_mask(a):
    n = a.shape[0]
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    back = (np.abs(r - g) < 14) & (np.abs(g - b) < 14) & (r > 170)      # the texture's empty background
    lab, count = nd.label(nd.binary_opening(~back, iterations=3))
    mids = nd.center_of_mass(lab > 0, lab, range(1, count + 1))
    size = np.bincount(lab.ravel())
    tee = [i + 1 for i, (y, x) in enumerate(mids) if size[i + 1] > 0.005 * n * n
           and (y < 0.24 * n or x > 0.77 * n and y > 0.55 * n)]         # front, back and the two sleeves
    return nd.binary_fill_holes(np.isin(lab, tee))


def wrinkles(n):
    """Height of the tee's wrinkles in texture space (pixels up). The tee lies on its side there: hem left, neck right;
    a point is (t, c): t 0 = hem .. 1 = shoulder, c -1 .. 1 across."""
    rng = np.random.default_rng(11)
    h = np.zeros((n, n))
    yy, xx = np.mgrid[0:n, 0:n].astype(float)

    def stroke(isl, a, b, width, amp, bow):
        if rng.random() < 0.28:
            return
        u0, u1, mid, half = isl
        a, b = [(t + rng.normal(0, 0.025), c + rng.normal(0, 0.09)) for t, c in (a, b)]
        amp *= rng.uniform(0.5, 1.3)
        p = np.array([[u0 + (u1 - u0) * t, mid + half * c] for t, c in (a, b)]) * n
        d = p[1] - p[0]
        long_ = np.hypot(*d)
        d = d / long_
        x0, x1 = np.clip([p[:, 0].min() - 90, p[:, 0].max() + 90], 0, n).astype(int)
        y0, y1 = np.clip([p[:, 1].min() - 90, p[:, 1].max() + 90], 0, n).astype(int)
        x, y = xx[y0:y1, x0:x1] - p[0][0], yy[y0:y1, x0:x1] - p[0][1]
        k = (x * d[0] + y * d[1]) / long_
        off = -x * d[1] + y * d[0] - bow * long_ * 4 * k * (1 - k)
        w = width * (0.75 + 0.5 * k)
        fade = np.clip(k / 0.38, 0, 1) * np.clip((1 - k) / 0.45, 0, 1)
        ridge = np.exp(-(off / w) ** 2) - 0.55 * np.exp(-((off - 1.7 * w) / (1.2 * w)) ** 2)
        h[y0:y1, x0:x1] += amp * w * ridge * fade * (3 - 2 * fade) * fade
    back, front = (0.022, 0.485, 0.232, 0.17), (0.525, 0.965, 0.222, 0.165)
    r = lambda lo, hi: rng.uniform(lo, hi)
    for sd in (-1, 1):
        for k in range(5):      # from the armpits toward the bust / shoulder blade
            for isl, reach in ((front, 0.40), (back, 0.50)):
                stroke(isl, (0.70 + 0.025 * k + r(-.02, .02), sd * 0.95), (0.60 + 0.07 * k + r(-.03, .03), sd * (reach + r(0, .2))),
                       r(8, 13), r(.5, 1), sd * r(-.08, .08))
        for k in range(4):      # hanging from the bust
            stroke(front, (0.56 + r(-.03, .03), sd * (0.22 + 0.14 * k)), (0.10 + r(0, .15), sd * (0.18 + 0.2 * k + r(-.05, .05))),
                   r(12, 19), r(.4, .8), r(-.04, .04))
        for k in range(6):      # crumples at the waist, side seams inward
            for isl in (front, back):
                stroke(isl, (0.16 + 0.055 * k + r(-.02, .02), sd * 0.97), (0.10 + 0.07 * k + r(-.03, .03), sd * r(.25, .6)),
                       r(8, 14), r(.5, 1), sd * r(-.1, .1))
        for k in range(3):      # shoulder blades down
            stroke(back, (0.72 + r(-.04, .04), sd * (0.25 + 0.15 * k)), (0.34 + r(-.05, .05), sd * (0.18 + 0.12 * k)),
                   r(13, 20), r(.4, .7), r(-.05, .05))
    for k in range(5):          # small of the back
        c = r(-.35, .35)
        stroke(back, (0.24 + 0.045 * k, c - 0.45), (0.23 + 0.045 * k + r(-.02, .02), c + 0.45), r(9, 14), r(.4, .8), r(-.06, .06))
    for mid in (0.65, 0.785):   # sleeves: from the underarm corners up to the cap
        isl = (0.735, 0.985, mid, 0.06)
        for k in range(4):
            stroke(isl, (0.10 + 0.05 * k, 0.8 - 0.25 * k), (0.42 + r(-.05, .05), 0.3 - 0.35 * k), r(8, 12), r(.4, .8), r(-.08, .08))
            stroke(isl, (0.90 - 0.05 * k, 0.8 - 0.25 * k), (0.58 + r(-.05, .05), 0.3 - 0.35 * k), r(8, 12), r(.4, .8), r(-.08, .08))
    return h


def main():
    rng = np.random.default_rng(5)
    cloth = None
    for name in NAMES:
        a = np.asarray(Image.open(os.path.join(SRC, name)).convert("RGB")).astype(float)
        n = a.shape[0]
        r, b = a[..., 0], a[..., 2]
        if cloth is None:   # both textures share the tee's layout; only in the first is it clear of the trousers
            cloth = tee_mask(a)
            deep = nd.distance_transform_edt(cloth)
            h = wrinkles(n) * np.clip(deep / 40.0, 0, 1)
            gy, gx = np.gradient(nd.gaussian_filter(h, 1.5))
            peak = np.percentile(np.hypot(gx, gy)[cloth], 99.5)
            gx, gy = gx * FOLD / peak, gy * FOLD / peak
            hem = 2.2 * np.exp(-((deep - 24) / 2.5) ** 2)               # the stitch line round the hems and seams
            sy, sx = np.gradient(-hem)
            gx, gy = gx + sx * 0.25, gy + sy * 0.25
            shade = np.clip((h - nd.gaussian_filter(h, 28)) / (3 * h[cloth].std()), -1, 1)
        blue = cloth & (b - r > 70)
        bad = nd.binary_dilation(cloth & ~blue, iterations=5) & cloth       # logo, ring, piping
        good = (cloth & ~bad).astype(float)
        blur = lambda q, s: nd.gaussian_filter(q, s)
        smooth = np.stack([blur(a[..., k] * good, 26) / np.maximum(blur(good, 26), 1e-4) for k in range(3)], -1)
        fine = np.stack([a[..., k] - blur(a[..., k], 5) for k in range(3)], -1) * good[..., None]
        fine = np.roll(fine, (0, int(0.16 * n)), (0, 1))                    # weave borrowed from beside it
        k = np.clip(blur(bad.astype(float), 2.0) * 1.6, 0, 1)[..., None]
        out = a * (1 - k) + (smooth + fine) * k
        lum = out.mean(-1, keepdims=True)
        out = out + (WASHED * (lum / 95.0) ** 0.8 - out) * FADE
        low = blur(rng.standard_normal((n, n)), 60)
        low = low / low.std()
        out *= (1 + 0.035 * low)[..., None]                                  # uneven wash
        edge = np.clip(nd.distance_transform_edt(cloth) / (0.012 * n), 0, 1)
        out *= (0.80 + 0.20 * edge)[..., None]                              # seams and hems
        out *= (1 + 0.09 * shade)[..., None]                                # valleys a little darker
        dust = np.clip(blur(rng.standard_normal((n, n)), 45) * 45 * 1.6 - 0.3, 0, 1) * 0.10
        out += (DUST - out) * dust[..., None]
        m = nd.binary_dilation(cloth, iterations=6)[..., None]              # keep a few px of bleed round the islands
        res = np.where(m, np.where(cloth[..., None], out, smooth * 0.75), a)
        Image.fromarray(np.clip(res, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name))
        nm = name.replace("diffuse", "normal")
        old = np.asarray(Image.open(os.path.join(SRC, nm)).convert("RGB").resize((n, n), Image.LANCZOS)).astype(float)
        nz = 1.0 / np.sqrt(gx ** 2 + gy ** 2 + 1)
        new = np.stack([-gx * nz, gy * nz, nz], -1) * 127.5 + 127.5
        Image.fromarray(np.clip(np.where(cloth[..., None], new, old), 0, 255).astype(np.uint8)).save(os.path.join(OUT, nm))
        print(name, "cloth %.2f, refilled %.3f of the texture" % (cloth.mean(), bad.mean()))


if __name__ == "__main__":
    main()
