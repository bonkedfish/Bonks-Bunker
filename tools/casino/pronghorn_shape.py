# pronghorn_shape - D-216 the Golden Loper itself: a pronghorn antelope of our own design as a list of tapered capsules per pose
# (side view: x = forward, y = up, z = its left; metres, shoulder ~0.9). Used by build_loper.py (the statue, 3D) and
# build_casino_textures.py (the neon gallop frames, carpet medallion, cabinet art, 2D silhouettes). Depends on: numpy.
import numpy as np

def _rot(p, a):
    c, s = np.cos(a), np.sin(a)
    return np.array([p[0] * c - p[1] * s, p[0] * s + p[1] * c, p[2]])

def _leg(root, angles, lens, radii, z, out, tag, hoof=True):
    """angles: absolute directions (deg, 0 = forward, -90 = down) of each segment."""
    p = np.array([root[0], root[1], z], float)
    for i, (a, l) in enumerate(zip(angles, lens)):
        q = p + np.array([np.cos(np.radians(a)), np.sin(np.radians(a)), 0]) * l
        out.append((p.copy(), q.copy(), radii[i], radii[i + 1], tag))
        p = q
    if hoof:
        d = np.radians(angles[-1] + 18)
        out.append((p, p + np.array([np.cos(d), np.sin(d), 0]) * 0.055, radii[-1] * 1.15, radii[-1] * 1.0, "hoof"))

def parts(pose):
    """pose: {body: pitch deg, neck: deg, head: deg, fl, fr, hl, hr: [3 or 4 segment directions]}; -> [(a, b, ra, rb, tag)]"""
    o = []
    pit = np.radians(pose.get("body", 0))
    arch = pose.get("arch", 0.0)
    B = lambda x, y, z=0.0: _rot(np.array([x, y, z], float), pit)
    # trunk: deep chest, tucked waist, round haunch
    o += [(B(0.30, -0.055), B(0.10, -0.045), 0.185, 0.19, "body"), (B(0.10, -0.045), B(-0.18, 0.02 + arch), 0.185, 0.132, "body"),
          (B(-0.18, 0.02 + arch), B(-0.41, 0.015), 0.132, 0.155, "body"), (B(0.36, 0.07), B(-0.40, 0.085 + arch), 0.085, 0.09, "body")]
    for s, key in ((1, "hl"), (-1, "hr")):
        th = np.radians(pose[key][0])
        o += [(B(-0.40, 0.0, 0.075 * s), B(-0.40, -0.04, 0.09 * s) + np.array([np.cos(th), np.sin(th), 0]) * 0.12, 0.13, 0.095, "body"),   # thigh
              (B(0.31, 0.02, 0.085 * s), B(0.36, -0.14, 0.085 * s), 0.115, 0.075, "body")]  # shoulder
    o.append((B(-0.56, 0.05), B(-0.64, 0.0), 0.045, 0.02, "rump"))
    o.append((B(-0.50, 0.03), B(-0.52, -0.05), 0.115, 0.10, "rump"))
    # neck, head
    na = np.radians(pose.get("neck", 55))
    n0 = B(0.38, 0.06)
    n1 = n0 + np.array([np.cos(na), np.sin(na), 0]) * 0.36
    o.append((n0, n1, 0.135, 0.075, "neck"))
    o.append((B(0.40, -0.04), n0 + (n1 - n0) * 0.75, 0.10, 0.06, "neck"))
    ha = np.radians(pose.get("head", -12))
    H = lambda x, y, z=0.0: n1 + _rot(np.array([x, y, z], float), ha)
    o += [(H(-0.01, 0.02), H(0.09, 0.015), 0.078, 0.066, "head"), (H(0.09, 0.005), H(0.235, -0.028), 0.058, 0.036, "head"),
          (H(0.235, -0.028), H(0.262, -0.030), 0.036, 0.031, "nose"), (H(0.02, -0.035), H(0.17, -0.052), 0.045, 0.028, "head")]
    for s in (1, -1):
        o.append((H(-0.015, 0.06, 0.05 * s), H(-0.13, 0.135, 0.125 * s), 0.024, 0.006, "ear"))
        # horns: up from over the eye, a forward prong, the hooked tip curling back
        h = [H(0.05, 0.075, 0.042 * s), H(0.075, 0.19, 0.062 * s), H(0.075, 0.30, 0.082 * s), H(0.035, 0.385, 0.082 * s), H(-0.025, 0.405, 0.066 * s)]
        r = [0.030, 0.027, 0.020, 0.013, 0.005]
        for i in range(4):
            o.append((h[i], h[i + 1], r[i], r[i + 1], "horn"))
        o.append((h[1] + (h[2] - h[1]) * 0.25, H(0.155, 0.265, 0.075 * s), 0.019, 0.006, "horn"))
        o.append((H(0.075, 0.038, 0.058 * s), H(0.078, 0.038, 0.060 * s), 0.018, 0.018, "eye"))
    # legs
    fr, hr = [0.062, 0.036, 0.021, 0.022], [0.088, 0.045, 0.022, 0.023]
    for key, s in (("fl", 1), ("fr", -1)):
        _leg(B(0.36, -0.12), pose[key], [0.17, 0.235, 0.20], [0.066, 0.036, 0.024, 0.022], 0.085 * s, o, "leg")
    for key, s in (("hl", 1), ("hr", -1)):
        _leg(B(-0.39, -0.10), pose[key], [0.19, 0.225, 0.25], [0.098, 0.048, 0.027, 0.022], 0.09 * s, o, "leg")
    return o

LEAP = {"body": 20, "arch": 0.02, "neck": 62, "head": -8, "fl": [22, -62, -118], "fr": [2, -84, -150], "hl": [-128, -168, -140], "hr": [-112, -150, -122]}

# one bound of the gallop, 8 frames (gathered -> reaching -> floating -> landing)
GALLOP = [
    {"body": -4, "arch": 0.05, "neck": 34, "head": -22, "fl": [-128, -158, -178], "fr": [-112, -148, -170], "hl": [-52, -108, -66], "hr": [-44, -98, -58]},
    {"body": 0, "arch": 0.03, "neck": 38, "head": -20, "fl": [-86, -118, -165], "fr": [-70, -108, -160], "hl": [-66, -120, -82], "hr": [-58, -112, -74]},
    {"body": 7, "arch": 0.01, "neck": 46, "head": -14, "fl": [-34, -70, -120], "fr": [-20, -62, -110], "hl": [-98, -140, -108], "hr": [-88, -132, -98]},
    {"body": 12, "arch": -0.01, "neck": 50, "head": -10, "fl": [2, -34, -62], "fr": [12, -22, -46], "hl": [-126, -160, -138], "hr": [-116, -152, -130]},
    {"body": 6, "arch": -0.02, "neck": 44, "head": -14, "fl": [4, -14, -30], "fr": [-8, -28, -44], "hl": [-142, -170, -160], "hr": [-134, -164, -150]},
    {"body": -2, "arch": -0.01, "neck": 38, "head": -18, "fl": [-32, -44, -56], "fr": [-52, -62, -70], "hl": [-140, -196, -172], "hr": [-130, -186, -160]},
    {"body": -7, "arch": 0.02, "neck": 34, "head": -22, "fl": [-78, -86, -92], "fr": [-92, -100, -108], "hl": [-108, -178, -130], "hr": [-98, -168, -120]},
    {"body": -8, "arch": 0.05, "neck": 32, "head": -24, "fl": [-108, -124, -140], "fr": [-122, -140, -160], "hl": [-72, -140, -88], "hr": [-62, -130, -78]},
]

def sdf(pts, a, b, ra, rb):
    d = b - a
    l2 = max(float(d @ d), 1e-9)
    t = np.clip(((pts - a) @ d) / l2, 0, 1)
    return np.linalg.norm(pts - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)

def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)

def silhouette(pose, w, h, scale, ox, oy):
    """2D distance field (metres, < 0 inside) of the side view on a w x h raster; scale px per metre, origin (ox, oy) px."""
    ys, xs = np.mgrid[0:h, 0:w]
    P = np.stack([(xs - ox) / scale, (oy - ys) / scale, np.zeros_like(xs, float)], -1)
    d = np.full((h, w), 9.0)
    for a, b, ra, rb, tag in parts(pose):
        a = a * [1, 1, 0]; b = b * [1, 1, 0]
        d = smin(d, sdf(P, a, b, ra, rb), 0.03 if tag in ("body", "neck", "rump") else 0.012)
    return d
