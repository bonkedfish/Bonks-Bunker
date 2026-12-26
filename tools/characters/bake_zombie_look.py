# bake_zombie_look - D-212: bakes each Mixamo zombie's look textures from its own texture and rest-pose mesh:
#   <atlas>_albedo.png (2048): the source with blood turned dried brown-black, skin greyed with veins, bruises and
#     dark eye sockets, blacks lifted so forms read at noon, dyed cloth faded. Alpha: 0 = cut out, 0.4 .. 1 = how much
#     dust settles there (shins, feet, shoulders).
#   "rotten" atlases: the same body far gone - dried leather skin torn open over ribs, skull, teeth, finger bones -
#     plus <atlas>_normal.png with that bone carved in.
#   <atlas>_mask.png (1024): R 1 skin / 0.5 neither / 0 cloth, G ambient occlusion x cavity, B blood of a zombie that
#     has fed (mouth, chin, chest, hands), A blood of its own wounds. B / A are heights: the shader shows what is above
#     a per-zombie threshold, so one texture gives every amount of blood.
# Patterns are 3D noise on the rest-pose position, so they cross UV seams.
# Run: python tools/characters/bake_zombie_look.py <mesh dir from zombie_mesh_dump.gd> [model id ...] [--islands]
# Depends on: numpy, opencv-python, scipy, bpy (mathutils BVH); zombie_look_bake.json; the Mixamo files (not in git).
import json, os, sys
import cv2
import numpy as np
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
SRC = os.path.join(ROOT, "assets/characters/mixamo/characters")
OUT = os.path.join(ROOT, "assets/characters/mixamo/look")
N = 2048  # albedo and work size
M = 1024  # mask size
SKIN = 0.165  # median linear brightness of clean skin and of cloth (the world's walls and streets: 0.13 - 0.23)
CLOTH = 0.062


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return a + (b - a) * t


def noise(p, freq, seed=0):
    """Value noise 0..1 on (n,3) points; freq may be a number or per-axis."""
    q = p * np.asarray(freq, np.float32) + seed * 17.13 + 500.0
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3 - 2 * f)
    def h(o):
        x = (i[:, 0] + o[0]) * 73856093 ^ (i[:, 1] + o[1]) * 19349663 ^ (i[:, 2] + o[2]) * 83492791
        x = (x ^ (x >> 13)) * 1274126177 & 0x7FFFFFFF
        return ((x ^ (x >> 16)) & 0xFFFF).astype(np.float32) / 65535
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if c else 1 - f[:, 2])
                out = out + w * h((a, b, c))
    return out


def fbm(p, freq, seed=0, octaves=3):
    s, a, t = 0, 1.0, 0
    for o in range(octaves):
        s = s + a * noise(p, np.asarray(freq, np.float32) * 2.03 ** o, seed + o * 5)
        t += a
        a *= 0.5
    return s / t


def load_model(mesh_dir, mid):
    d = json.load(open(os.path.join(mesh_dir, mid + ".json")))
    for s in d["surfaces"]:
        s["v"] = np.array(s["v"], np.float32).reshape(-1, 3)
        s["n"] = np.array(s["n"], np.float32).reshape(-1, 3)
        s["uv"] = np.array(s["uv"], np.float32).reshape(-1, 2)
        s["i"] = np.array(s["i"]).reshape(-1, 3)
        s["b"] = np.array(s["b"])
        key = np.unique(np.round(s["uv"] * 4096).astype(int), axis=0, return_inverse=True)[1].ravel()
        t = key[s["i"]]
        e = np.concatenate([t[:, :2], t[:, 1:]])
        n = key.max() + 1
        s["isl"] = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)), directed=False)[1][key]
    return d["surfaces"]


def vertex_ao(surfaces, reach):
    import bpy  # noqa: F401 (brings mathutils)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    vs, tris, base = [], [], 0
    for s in surfaces:
        if s["cut"]:
            continue  # hair cards, lace: they'd black out the face
        vs.append(s["v"]); tris.append(s["i"] + base); base += len(s["v"])
    tree = BVHTree.FromPolygons(np.concatenate(vs).tolist(), np.concatenate(tris).tolist())
    rng = np.random.default_rng(1)
    g = rng.normal(size=(40, 3)); g /= np.linalg.norm(g, axis=1)[:, None]
    for s in surfaces:
        ao = np.empty(len(s["v"]), np.float32)
        cache = {}
        for k, (p, n) in enumerate(zip(s["v"], s["n"])):
            key = (round(float(p[0]), 4), round(float(p[1]), 4), round(float(p[2]), 4), round(float(n[0]), 1), round(float(n[2]), 1))
            if key not in cache:
                d = g + n * 1.02
                o = Vector((p + n * 0.003).tolist())
                hit = 0.0
                for r in d:
                    q = tree.ray_cast(o, Vector(r.tolist()), reach)
                    if q[0] is not None:
                        hit += 1.0 - q[3] / reach
                cache[key] = 1.0 - hit / len(g)
            ao[k] = cache[key]
        s["ao"] = ao


def raster(surfaces, use, size):
    """Interpolates each used surface's per-vertex data into UV space: dict of maps + coverage."""
    ch = 3 + 3 + 1
    buf = np.zeros((size, size, ch), np.float32)
    isl = np.full((size, size), -1, np.int32)
    names = []
    for si in use:
        s = surfaces[si]
        data = np.concatenate([s["v"], s["n"], s["ao"][:, None]], 1)
        uv = (s["uv"] - np.floor(s["uv"].mean(0))) * size - 0.5
        base = len(names)
        names += [f"{si}.{j}" for j in range(s["isl"].max() + 1)]
        for t in s["i"]:
            a, b, c = uv[t]
            x0, x1 = int(max(min(a[0], b[0], c[0]) - 1, 0)), int(min(max(a[0], b[0], c[0]) + 2, size))
            y0, y1 = int(max(min(a[1], b[1], c[1]) - 1, 0)), int(min(max(a[1], b[1], c[1]) + 2, size))
            det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if x1 <= x0 or y1 <= y0 or abs(det) < 1e-6:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
            w0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / det
            w1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / det
            w2 = 1 - w0 - w1
            e = -0.02
            m = (w0 >= e) & (w1 >= e) & (w2 >= e)
            if not m.any():
                continue
            v = w0[m][:, None] * data[t[0]] + w1[m][:, None] * data[t[1]] + w2[m][:, None] * data[t[2]]
            buf[gy[m], gx[m]] = v
            isl[gy[m], gx[m]] = base + s["isl"][t[0]]
    return buf, isl, names


def pick(names, wanted):
    out = np.zeros(len(names) + 1, bool)
    for i, n in enumerate(names):
        out[i] = n in wanted or n.split(".")[0] + ".*" in wanted
    return out


def body_marks(surfaces, eye_islands):
    """Eye centres, mouth, wrist and height of the rest pose (T-pose, facing +z, metres)."""
    allv = np.concatenate([s["v"] for s in surfaces])
    eyes = []
    for e in eye_islands:
        si, j = map(int, e.split("."))
        v = surfaces[si]["v"][surfaces[si]["isl"] == j]
        for side in (v[v[:, 0] < 0], v[v[:, 0] > 0]):
            if len(side):
                eyes.append(side.mean(0))
    eyes = np.array(eyes)
    if len(eyes) == 1:
        eyes = np.array([eyes[0], eyes[0] * [-1, 1, 1]])
    h = float(allv[:, 1].max())
    hands = np.concatenate([s["v"][np.isin(s["b"], [i for i, n in enumerate(s["bones"]) if n in ("LeftHand", "RightHand")])] for s in surfaces])
    return {"eyes": eyes, "mid": eyes.mean(0), "h": h, "wrist": float(np.abs(hands[:, 0]).min()) + 0.03, "k": h / 1.8}


def fed_blood(p, n, mk):
    k = mk["k"]
    mouth = mk["mid"] + np.array([0, -0.066 * k, 0.0])
    r = (p - mouth) / k
    dn = -r[:, 1]
    front = smooth(-0.15, 0.35, n[:, 2]) * smooth(-0.22, -0.02, r[:, 2])
    rough = fbm(p / k, 26, 3)
    muzzle = 1.15 - np.sqrt((r[:, 0] / 0.05) ** 2 + (np.where(dn > 0, dn / 0.10, dn / 0.03)) ** 2) + (rough - 0.5) * 1.3
    col = noise(p / k, (95, 5, 0.01), 11) * 0.65 + noise(p / k, (38, 3, 0.01), 12) * 0.35
    length = 0.08 + 0.75 * noise(p / k, (52, 0.01, 0.01), 13) ** 2
    env = np.exp(-(r[:, 0] / (0.045 + np.maximum(dn, 0) * 0.16)) ** 2)
    drips = env * smooth(0.42, 0.72, col) * smooth(1.0, 0.55, dn / length) * (dn > 0) * 0.95
    soak = 1.0 - np.sqrt((r[:, 0] / 0.13) ** 2 + ((dn - 0.30) / 0.20) ** 2) + (fbm(p / k, 13, 21, 4) - 0.5) * 1.8
    face = np.maximum(np.maximum(muzzle, drips), soak * 0.72) * front
    ax = np.abs(p[:, 0])
    along = smooth(mk["wrist"] - 0.24 * k, mk["wrist"] + 0.08 * k, ax) * (p[:, 1] > mk["h"] * 0.55)
    streak = noise(p / k, (6, 75, 75), 31) * 0.6 + fbm(p / k, 22, 32) * 0.4
    hands = along * (0.30 + 0.95 * streak) - (1 - along) * 0.3
    return np.clip(np.maximum(face, hands), 0, 1)


def wound_blood(p, n, mk, seed):
    k = mk["k"]
    rng = np.random.default_rng(seed)
    ok = np.flatnonzero((p[:, 1] > 0.12 * mk["h"]) & (p[:, 1] < 0.93 * mk["h"]))
    out = np.zeros(len(p), np.float32)
    warp = np.stack([fbm(p / k, 17, 41 + i) - 0.5 for i in range(3)], 1) * 0.10
    fine = fbm(p / k, 55, 47, 2)
    q = p / k + warp
    col = noise(p / k, (80, 4, 80), 51)
    length = 0.06 + 0.42 * noise(p / k, (45, 0.01, 45), 52) ** 2
    for i in range(13):
        c = ok[rng.integers(len(ok))]
        s, sn = p[c] / k, n[c]
        rad = rng.uniform(0.022, 0.06)
        top = rng.uniform(0.62, 1.0)
        d = q - s
        same = smooth(-0.1, 0.4, n @ sn)
        core = 1.0 - np.linalg.norm(d, axis=1) / (rad * 2.4) + (fine - 0.5) * 0.7
        side = np.sqrt(d[:, 0] ** 2 + d[:, 2] ** 2)
        dn = -(p[:, 1] / k - s[1])
        drip = np.exp(-(side / (rad * 0.9)) ** 2) * smooth(0.4, 0.7, col) * smooth(1.0, 0.5, dn / length) * (dn > 0)
        if abs(sn[1]) < 0.8 and abs(p[c][0]) < 0.35 * k:  # hanging arms: no T-pose drips across them
            core = np.maximum(core, drip * 0.85)
        out = np.maximum(out, core * same * top)
    stain = (fbm(p / k, 5.5, 61, 4) - 0.42) * 1.25 * smooth(0.25, 0.7, noise(p / k, 2.3, 66))
    return np.clip(np.maximum(out, stain), 0, 1)


def bones(p, n, mk, cav):
    """Dried-out torn body for a bare-chested model: open 0..1, bone 0..1, height for the normal map, teeth 0..1, shade of the
    hollows between the ribs."""
    q = p / mk["k"]
    x, y, z = q[:, 0], q[:, 1], q[:, 2]
    ax = np.abs(x)
    rag = fbm(q, 9, 201, 4) - 0.5
    fine = fbm(q, 48, 205, 3) - 0.5
    ang = np.arctan2(ax, z)  # 0 front .. pi back
    torso = smooth(0.215, 0.18, ax) * smooth(1.045, 1.09, y) * smooth(1.475, 1.44, y)
    phase = (y + 0.055 * np.cos(ang) + 0.030 * np.cos(2 * ang) + 0.016 * (noise(q, 11, 207) - 0.5)) / (0.037 + 0.002 * np.sin(ang))
    rib = 0.5 + 0.5 * np.cos(2 * np.pi * phase)
    stern = smooth(0.030, 0.016, ax) * (z > 0) * smooth(1.18, 1.22, y)
    spine = smooth(0.026, 0.012, ax) * (z < 0) * (0.45 + 0.55 * (0.5 + 0.5 * np.cos(2 * np.pi * y / 0.034)))
    h = np.maximum(np.maximum(smooth(0.25, 0.85, rib), stern), spine)
    hole = np.maximum(1.0 - np.sqrt(((x - 0.07) / 0.15) ** 2 + ((y - 1.27) / 0.18) ** 2),
                      (0.9 - np.sqrt(((x + 0.05) / 0.16) ** 2 + ((y - 1.33) / 0.15) ** 2)) * (z < 0))
    open_ = torso * smooth(0.0, 0.14, hole - 0.42 + rag * 1.9 + fine * 0.45)
    # head: scalp and cheeks gone to the skull, lips dried back off the teeth, no nose left
    m = mk["mid"] / mk["k"]
    head = smooth(m[1] - 0.115, m[1] - 0.095, y) * (ax < 0.13)
    crown = smooth(0.0, 0.08, rag * 1.1 + fine * 0.5 - 0.03 + 1.3 * (y - m[1] - 0.05)) * head
    cheek = smooth(0.0, 0.10, 1 - np.sqrt(((ax - 0.045) / 0.022) ** 2 + ((y - m[1] + 0.035) / 0.014) ** 2) + fine * 1.2) * head * (z > 0)
    skull = np.maximum(crown, cheek)
    mouth = (z > m[2] - 0.045) * smooth(0.036, 0.030, ax) * smooth(0.0185, 0.014, np.abs(y - (m[1] - 0.068)))
    stripe = 0.5 + 0.5 * np.cos(2 * np.pi * x / 0.0078)
    bite = smooth(0.0012, 0.003, np.abs(y - (m[1] - 0.068)))
    teeth = mouth * smooth(0.12, 0.4, stripe) * bite
    nose = (z > m[2] - 0.01) * smooth(0.016, 0.009, ax + 0.35 * np.maximum(y - (m[1] - 0.028), 0)) * smooth(0.017, 0.011, np.abs(y - (m[1] - 0.032)))
    # arms: hands dried to the bone, a torn forearm
    hand = smooth(mk["wrist"] / mk["k"] - 0.05, mk["wrist"] / mk["k"] + 0.02, ax)
    fore = smooth(0.0, 0.10, 1 - np.sqrt(((x - 0.62) / 0.11) ** 2 + ((z + 0.02) / 0.05) ** 2) + rag * 1.4) * (x > 0)
    limb = np.maximum(hand * smooth(-0.02, 0.05, cav + fine * 0.12), fore * smooth(0.0, 0.05, np.abs(np.sin(z * 110 + 0.4)) - 0.35))
    openall = np.maximum.reduce([open_, skull, mouth, nose, fore, hand * 0.75])
    bone = np.maximum.reduce([open_ * smooth(0.30, 0.62, h), skull * smooth(-0.10, 0.02, fine + 0.05), teeth, limb]) * (1 - nose)
    under = torso * (0.35 + 0.65 * open_)  # ribs also press through the dried skin that is left
    height = under * (h - 1.0) - 0.5 * nose + 0.35 * teeth - 0.30 * mouth - 0.12 * skull - 0.25 * fore * (1 - limb)
    sunk = 1 - under * (1 - h) * 0.75
    return openall, bone, height, teeth, sunk


def rot_paint(c, p, n, mk, cav):
    k = mk["k"]
    openall, bone, height, teeth, sunk = bones(p, n, mk, cav)
    f = fbm(p / k, 30, 210, 3)[:, None]
    lum = (c @ [0.3, 0.55, 0.15])[:, None]
    leather = mix(lum, c, 0.7) * mix(np.array([0.62, 0.50, 0.38]), np.array([0.95, 0.84, 0.66]), smooth(0.35, 0.7, f)) * sunk[:, None]
    flesh = mix(np.array([0.020, 0.009, 0.007]), np.array([0.075, 0.030, 0.021]), smooth(0.3, 0.75, f)) * (sunk[:, None] ** 1.8)
    bony = mix(np.array([0.10, 0.065, 0.038]), np.array([0.29, 0.235, 0.15]), smooth(0.25, 0.68, f)) * sunk[:, None] * (0.85 + 0.3 * np.clip(cav, -0.3, 0.5))[:, None]
    lip = (smooth(0.05, 0.5, openall) * smooth(1.0, 0.6, openall))[:, None]
    out = mix(leather, flesh, smooth(0.35, 0.75, openall)[:, None])
    out = mix(out, np.array([0.055, 0.020, 0.014]), lip * 0.8)
    out = mix(out, bony, bone[:, None])
    out = mix(out, np.array([0.27, 0.21, 0.115]) * (0.8 + 0.4 * f), teeth[:, None])
    return out, openall, bone, height


def carve(normal_file, height, cover, strength=20.0):
    """The model's normal map with `height` (0 = skin, down to -1) carved in along the texture's own axes."""
    im = cv2.resize(cv2.imread(normal_file)[:, :, ::-1], (N, N), interpolation=cv2.INTER_AREA).astype(np.float32) / 127.5 - 1
    h = np.zeros((N, N), np.float32)
    h[cover] = height
    h = cv2.GaussianBlur(pad(h, cover), (0, 0), 1.6)
    im[:, :, 0] -= cv2.Sobel(h, cv2.CV_32F, 1, 0) / 8 * strength
    im[:, :, 1] += cv2.Sobel(h, cv2.CV_32F, 0, 1) / 8 * strength
    return im / np.linalg.norm(im, axis=2, keepdims=True)


def cavity(normal_file):
    """Crevice (<0.5) / ridge (>0.5) map from a tangent normal map (y up): the slope's divergence, blurred twice."""
    im = cv2.resize(cv2.imread(normal_file)[:, :, ::-1], (N, N), interpolation=cv2.INTER_AREA).astype(np.float32) / 127.5 - 1
    c = 0
    for sig, w in ((1.2, 0.6), (4.0, 0.45)):
        x, y = cv2.GaussianBlur(im[:, :, 0], (0, 0), sig), cv2.GaussianBlur(im[:, :, 1], (0, 0), sig)
        c = c + w * (cv2.Sobel(x, cv2.CV_32F, 1, 0) - cv2.Sobel(y, cv2.CV_32F, 0, 1)) / 8 * sig
    return c


def pad(img, cover):
    """Spreads the nearest covered texel outward so mipmaps don't pull in the background."""
    idx = ndimage.distance_transform_edt(~cover, return_distances=False, return_indices=True)
    return img[idx[0], idx[1]]


def bake(mid, surfaces, mk, name, a, seed):
    stem = a["source"][:-6]
    use = [i for i, s in enumerate(surfaces) if s["albedo"] == a["source"] or (a.get("alpha") and s["albedo"][:-6] == stem)]
    buf, isl, names = raster(surfaces, use, N)
    cover = isl >= 0
    src = cv2.imread(os.path.join(SRC, a["source"]), cv2.IMREAD_UNCHANGED)
    src = cv2.resize(src, (N, N), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    alpha = src[:, :, 3] if src.shape[2] == 4 else None
    lin = src[:, :, 2::-1][cover] ** 2.2
    p, n, ao = buf[cover][:, :3], buf[cover][:, 3:6], buf[cover][:, 6]
    n = n / np.maximum(np.linalg.norm(n, axis=1), 1e-5)[:, None]
    ids = isl[cover]
    skin = pick(names, a["skin"])[ids].astype(np.float32)
    cloth = pick(names, a["cloth"])[ids].astype(np.float32)
    eye = pick(names, a_eyes)[ids]
    vv, uu = np.nonzero(cover)
    lum = lin @ [0.3, 0.55, 0.15]
    for u0, v0, u1, v1 in a.get("skin_rects", []):
        inr = (uu >= u0 * N) & (uu < u1 * N) & (vv >= v0 * N) & (vv < v1 * N) & (lum > 0.05)
        skin[inr] = 1; cloth[inr] = 0
    k = mk["k"]
    red = (lin[:, 0] - np.maximum(lin[:, 1], lin[:, 2])) / np.maximum(lin[:, 0], 0.02)
    blood = smooth(0.52, 0.80, red) * smooth(0.012, 0.04, lin[:, 0]) * (~eye)
    if a.get("dyed"):
        blood = blood * skin
    skin = skin * smooth(0.008, 0.03, lum + blood)  # painted black (hair, straps, holes) keeps no skin tone
    # skin: even brightness, greyed, sallow; bruises, veins, blotches
    c = lin.copy()
    clean = (skin > 0.5) & (blood < 0.1)
    if clean.sum() > 1000:
        gain = SKIN / np.median(lum[clean])
        s = lin * np.clip(gain, 0.5, 2.6)
        sl = (s @ [0.3, 0.55, 0.15])[:, None]
        s = mix(sl, s, 0.40) * [0.97, 0.99, 0.86]
        s = SKIN * (np.maximum(s, 1e-4) / SKIN) ** 0.92
        blotch = fbm(p / k, 7, 71, 4)
        s = s * mix(np.array([1, 1, 1]), np.array([0.66, 0.70, 0.62]), smooth(0.5, 0.72, blotch)[:, None])
        bruise = smooth(0.56, 0.74, fbm(p / k, 4.1, 75, 3))[:, None]
        s = s * mix(np.array([1, 1, 1]), np.array([0.62, 0.50, 0.60]), bruise * 0.85)
        w = p / k + (np.stack([noise(p / k, 14, 80 + i) for i in range(3)], 1) - 0.5) * 0.05
        ridge = 1 - np.abs(2 * noise(w, 17, 84) - 1)
        ridge2 = 1 - np.abs(2 * noise(w, 37, 85) - 1)
        vein = np.maximum(smooth(0.88, 0.99, ridge), 0.6 * smooth(0.9, 0.99, ridge2)) * smooth(0.45, 0.65, noise(p / k, 5, 86))
        s = s * mix(np.array([1, 1, 1]), np.array([0.50, 0.58, 0.62]), vein[:, None] * 0.75)
        d = np.min([np.linalg.norm((p - e) / k * [1, 1.25, 0.7], axis=1) for e in mk["eyes"]], axis=0)
        s = s * mix(np.array([1, 1, 1]), np.array([0.22, 0.15, 0.15]), smooth(0.046, 0.018, d)[:, None])
        c = mix(c, s, skin[:, None])
    # cloth: near-black dye lifted, colours washed out
    wear = (cloth > 0.5) & (blood < 0.3)
    if wear.sum() > 1000:
        s = np.maximum(lin, 1e-4) * a.get("cloth_light", 1.0)
        med = float(np.median(lum[wear]))
        s = s * np.clip(CLOTH / med, 0.55, 2.6)
        s = CLOTH * (s / CLOTH) ** 0.8
        sl = (s @ [0.3, 0.55, 0.15])[:, None]
        s = mix(sl, s, a.get("cloth_sat", 0.55)) * [1.04, 1.0, 0.92]
        c = mix(c, s, cloth[:, None])
    other = ((1 - skin) * (1 - cloth))[:, None]
    ol = lum[:, None]
    c = mix(c, 0.55 * mix(ol, lin, 0.6) + 0.012, other)
    # blood the artist painted: dry it
    bl = np.clip(lum / 0.10, 0, 1)[:, None]
    dried = mix(np.array([0.030, 0.011, 0.008]), np.array([0.082, 0.029, 0.020]), bl) * (0.75 + 0.5 * fbm(p / k, 40, 90, 2))[:, None]
    c = mix(c, dried, blood[:, None])
    if eye.any():
        c[eye] = mix(ol, lin, 0.5)[eye] * 0.45
    cav = cavity(os.path.join(SRC, a["normal"]))[cover]
    occ = np.clip(ao, 0, 1) ** 1.25 * np.clip(1 + cav * 2.2, 0.45, 1.0)
    c = c * np.clip(1 + cav * 1.4, 0.6, 1.25)[:, None]
    if a.get("rotten"):
        full = c
        c, openall, bone, height = rot_paint(c, p, n, mk, cav)
        body = pick(names, a["skin"])[ids]  # not the teeth, tongue and eyes
        c = np.where(body[:, None], c, full); openall *= body; bone *= body; height *= body
        occ = occ * (1 - 0.65 * smooth(0.3, 0.9, openall) * (1 - bone))
        nm = carve(os.path.join(SRC, a["normal"]), height, cover)
        cv2.imwrite(os.path.join(OUT, name + "_normal.png"), (nm[:, :, ::-1] * 127.5 + 128).clip(0, 255).astype(np.uint8))
        skin = skin * (1 - smooth(0.3, 0.7, openall))
    print(name, "skin lum %.3f  cloth lum %.3f  blood %.1f%%  ao %.2f" % (float((c @ [0.3, 0.55, 0.15])[clean].mean()) if clean.any() else 0,
        float((c @ [0.3, 0.55, 0.15])[wear].mean()) if wear.any() else 0, 100 * blood.mean(), occ.mean()))
    img = np.zeros((N, N, 3), np.float32); img[cover] = np.clip(c, 0, 1) ** (1 / 2.2)
    img = pad(img, cover)[:, :, ::-1]
    y18, side = p[:, 1] / k, np.abs(p[:, 0]) / k
    dust = 0.95 * smooth(0.62, 0.04, y18 + (fbm(p / k, 6, 95, 3) - 0.5) * 0.35) \
        + 0.55 * smooth(0.2, 0.9, n[:, 1]) * smooth(0.95, 1.2, y18) * smooth(0.34, 0.2, side)
    dust = np.clip(dust * (0.45 + 1.1 * fbm(p / k, 24, 96, 3)), 0, 1)
    al = np.zeros((N, N), np.float32)
    al[cover] = 0.4 + 0.6 * dust
    al = pad(al, cover)
    if a.get("alpha"):
        al = al * (alpha > 0.5)
    img = np.dstack([img, al])
    os.makedirs(OUT, exist_ok=True)
    cv2.imwrite(os.path.join(OUT, name + "_albedo.png"), (img * 255 + 0.5).astype(np.uint8))
    mask = np.zeros((N, N, 4), np.float32)
    mask[cover] = np.stack([0.5 + 0.5 * skin - 0.5 * cloth, occ, fed_blood(p, n, mk), wound_blood(p, n, mk, seed)], 1)
    mask[cover, 2] *= ~eye; mask[cover, 3] *= ~eye
    mask = cv2.resize(pad(mask, cover), (M, M), interpolation=cv2.INTER_AREA)
    cv2.imwrite(os.path.join(OUT, name + "_mask.png"), (mask[:, :, [2, 1, 0, 3]] * 255 + 0.5).astype(np.uint8))


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    cfg = json.load(open(os.path.join(HERE, "zombie_look_bake.json")))["models"]
    for i, (mid, m) in enumerate(cfg.items()):
        if len(args) > 1 and mid not in args[1:]:
            continue
        surf = load_model(args[0], mid)
        marks = body_marks(surf, m["eye_islands"])
        a_eyes = m["eye_islands"]
        print(mid, {k: np.round(v, 3).tolist() for k, v in marks.items()})
        vertex_ao(surf, 0.30 * marks["k"])
        for name, a in m["atlases"].items():
            if any(x.startswith("--only=") for x in sys.argv) and "--only=" + name not in sys.argv:
                continue
            bake(mid, surf, marks, name, a, 100 + i)
