# build_dead - makes the city's zombies: ordinary people (dead_people.json) with the bodies, clothes and fitting of
# build_cast, then dead: jaw hanging open over real teeth, wounds sunk into the body, clothes torn open over skin that is
# kept under the holes, and everything a person is made of packed into ONE picture (dead_atlas) and painted (dead_paint).
# Writes assets/characters/dead/<id>.gltf + .bin (two surfaces: solid skin, cut-out cloth / hair) and
# textures/<id>_albedo.webp (alpha: 0 = hole, 0.4 .. 1 = dust), _normal.jpg, _mask.png (same meaning as
# bake_zombie_look's masks: the zombie_skin shader and ZombieLook use both). Things a body can have or lack (hair, hat,
# a hand) are separate triangles whose vertex colour names a slot: R = slot, G = shown when it is on (1) / off (0).
#
# Run (repo root): python3.13 tools/characters/build_dead.py --mh <makehuman>/makehuman/data
#     --rig <mpfb2>/src/mpfb/data/rigs/standard/rig.game_engine.json --packs <folder with the unzipped packs>
#     [ids...] [--steps fit,paint] [--cache dir]     then  Godot --headless --path . --import
# Needs: what build_cast needs, opencv-python. Licences: assets/characters/dead/README.md.
import argparse
import json
import os
import pickle
import sys

import cv2
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bake_zombie_look as bz  # noqa: E402
import build_cast as bc  # noqa: E402
import cast_body  # noqa: E402
import cast_textures as ct  # noqa: E402
import dead_paint as dp  # noqa: E402
import garment as ga  # noqa: E402
import mh_body  # noqa: E402
from cast_body import CastBody  # noqa: E402
from dead_atlas import islands, pack  # noqa: E402
from fit_outfits import ROOT, cut  # noqa: E402
from gltf_out import Gltf  # noqa: E402
from uv_raster import draw  # noqa: E402

OUT = os.path.join(ROOT, "assets/characters/dead")
W, H = 2048, 1024
HAIR, HAT, ARM_R, ARM_L = 0, 1, 2, 3   # slots; 255 = always there
FEATURES = ["lips", "nosetip", "hollow", "finger", "toe", "hand", "down", "chest", "belly", "scalp", "head", "inside"]


class Part:
    """v, n, w per vertex; t triangles; uv (t, 3, 2) into its own picture; kind = how it is painted; weight = texels it
    deserves per metre compared with cloth; tag = (slot, shown) per triangle; feat per vertex."""

    def __init__(self, kind, v, t, uv, w, solid, weight=1.0, n=None, **more):
        self.kind, self.v, self.t, self.uv, self.w, self.solid, self.weight = kind, v, t, uv, w, solid, weight
        self.n = ga.normals(v, t) if n is None else n
        self.tag = np.tile([255, 1], (len(t), 1))
        self.feat = np.zeros((len(v), len(FEATURES)), np.float32)
        self.ao = np.ones(len(v), np.float32)
        self.name, self.whole = kind, False
        self.__dict__.update(more)


# --- shapes ---------------------------------------------------------------------------------------------------------

def features(body, plain):
    """Where on the body things are, per skin vertex (faces on the plain body of the sex: same vertices)."""
    v, at = plain.v, ct.landmarks(plain.v, plain.at)
    low = [b.lower() for b in body.bones]
    wt = lambda *k: body.w[:, [i for i, b in enumerate(low) if any(x in b for x in k)]].sum(1)
    x, y, eye, mouth = np.abs(v[:, 0]), v[:, 1], at["eye"], at["mouth"]
    front = ct.step(-0.07, -0.03, v[:, 2] - eye[2])
    head = ct.step(at["neck"][1] - 0.02, at["neck"][1] + 0.03, y) * (x < 0.14)
    spot = lambda c, r: np.exp(-(((x - c[0]) / r[0]) ** 2 + ((y - c[1]) / r[1]) ** 2))
    f = dict.fromkeys(FEATURES)
    f["lips"] = np.exp(-(((x / 0.029) ** 2 + ((y - mouth[1] - 0.001) / 0.013) ** 2)) ** 2) * front
    f["nosetip"] = spot((0, at["nose"][1]), (0.013, 0.012)) * front
    f["hollow"] = np.clip(spot((0.052, mouth[1] + 0.018), (0.014, 0.022)) + spot((0.066, eye[1] + 0.024), (0.014, 0.018)), 0, 1) * head
    f["finger"] = np.clip(wt("_02_", "_03_") * (wt("thumb", "index", "middle", "ring", "pinky") > 0.5), 0, 1)
    f["toe"] = np.clip(wt("ball_"), 0, 1)
    f["hand"] = np.clip(wt("hand", "thumb", "index", "middle", "ring", "pinky") + 0.35 * wt("lowerarm"), 0, 1)
    f["down"] = np.clip(1.0 * wt("hand", "thumb", "index", "middle", "ring", "pinky") + 0.55 * wt("lowerarm") + 0.65 * wt("calf") + wt("foot", "ball") + 0.2 * wt("thigh"), 0, 1)
    b, h = body.v, body.v[:, 1].max()
    trunk = np.clip(wt("spine", "pelvis", "clavicle"), 0, 1) * (1 - np.clip(body.arm * 1.5, 0, 1))
    f["chest"] = trunk * ct.step(0.60, 0.635, b[:, 1] / h) * ct.step(0.805, 0.775, b[:, 1] / h)
    f["belly"] = np.clip(np.exp(-((b[:, 1] / h - 0.60) / 0.10) ** 2) * (wt("spine", "pelvis", "thigh")), 0, 1)
    f["scalp"] = ct.scalp_mask(v, at) * head
    f["head"] = head
    f["inside"] = bc.inside_mouth(body).astype(float)
    return np.stack([f[k] for k in FEATURES], 1).astype(np.float32)


def place(body, m):
    """A wound's place: the skin nearest to <joint> + off."""
    low = [b.lower() for b in body.bones]
    at = body.head[low.index(m["joint"])] + np.array(m.get("off", [0, 0, 0]), float)
    i = cKDTree(body.v).query(at)[1]
    return dict(m, at=body.v[i].tolist())


def head_part(kind, folder, name, body, picture, tris, weight, weights=None):
    g = mh_body.load_mhclo(os.path.join(folder, name), body.full)
    v, f, uv = bc.reduce(g.v, g.faces, g.uv[g.uvi], tris)
    t, l = ga.triangles(f)
    w = np.zeros((len(v), len(body.bones)))
    w[:, [b.lower() for b in body.bones].index("head")] = 1
    return Part(kind, v, t, uv[l], w, True, weight, picture=picture)


def hat(spec, body):
    """A ball cap or knitted hat laid over this skull: a dome (and a peak), one seam at the back."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    low = [b.lower() for b in body.bones]
    h = body.head[low.index("head")]
    tree = BVHTree.FromPolygons(body.v.tolist(), body.tri.tolist())
    skull = body.v[(body.v[:, 1] > h[1] + 0.09) & (np.abs(body.v[:, 0]) < 0.12)]
    c = np.array([0, h[1] + 0.10, (skull[:, 2].min() + skull[:, 2].max()) / 2])
    knit = spec["kind"] == "beanie"
    na, ne = 28, 9
    v, uv = [], []
    for j in range(ne):
        e = j / (ne - 1)
        for i in range(na + 1):
            az = 2 * np.pi * i / na
            brow = 0.5 + 0.5 * np.cos(az)   # 1 front
            el = np.radians((-6 if not knit else -8) + 12 * brow * (0 if not knit else 1.2) - 14 * (1 - brow) * knit) * (1 - e) + np.radians(90) * e
            d = np.array([np.sin(az) * np.cos(el), np.sin(el), np.cos(az) * np.cos(el)])
            hit = tree.ray_cast(Vector((c + d * 0.4).tolist()), Vector((-d).tolist()), 0.4)
            r = (0.4 - hit[3]) if hit[0] is not None else 0.1
            v.append([az, el, max(r, 0.075)])
            uv.append([i / na, e * 0.36])
    v = np.array(v).reshape(ne, na + 1, 3)
    r = v[..., 2]
    for _ in range(3):   # the cap doesn't follow the ears
        r = np.maximum(r, (np.roll(r[:, :-1], 1, 1) + np.roll(r[:, :-1], -1, 1))[:, list(range(na)) + [0]] / 2)
    r = r + (0.010 if not knit else 0.009) + (0.012 * np.sin(np.linspace(0, np.pi, ne)) if not knit else 0.004)[..., None] if not knit else r + 0.010
    p = c + np.stack([np.sin(v[..., 0]) * np.cos(v[..., 1]) * r, np.sin(v[..., 1]) * r, np.cos(v[..., 0]) * np.cos(v[..., 1]) * r], -1)
    t = []
    for j in range(ne - 1):
        for i in range(na):
            a, b = j * (na + 1) + i, j * (na + 1) + i + 1
            t += [[a, b, b + na + 1], [a, b + na + 1, a + na + 1]]
    vs, uvs, ts = p.reshape(-1, 3), np.array(uv), np.array(t)
    if not knit:   # the peak
        o, m, pv, pu = len(vs), 12, [], []
        for k in range(4):
            for i in range(m + 1):
                az = np.radians(-62 + 124 * i / m)
                base = c + np.array([np.sin(az), 0, np.cos(az)]) * np.interp(az % (2 * np.pi), 2 * np.pi * np.arange(na + 1) / na, r[0]) + [0, 0.012 * np.cos(az) + 0.004, 0]
                out = k / 3 * 0.072 * np.cos(az * 1.25) ** 0.7
                pv.append(base + np.array([0.25 * np.sin(az), -0.20 - 0.9 * (k / 3) * np.sin(az) ** 2 * 0.35, 1.0]) * out)
                pu.append([i / m * 0.45 + 0.02, 0.40 + k / 3 * 0.2])
        q = []
        for k in range(3):
            for i in range(m):
                a = o + k * (m + 1) + i
                q += [[a, a + 1, a + m + 2], [a, a + m + 2, a + m + 1]]
        vs, uvs, ts = np.vstack([vs, pv]), np.vstack([uvs, pu]), np.vstack([ts, q])
    w = np.zeros((len(vs), len(body.bones)))
    w[:, low.index("head")] = 1
    P = Part("hat", vs, ts, uvs[ts], w, False, 0.9, spec=spec)
    P.n = np.where(((vs - c) * P.n).sum(1, keepdims=True) < 0, -P.n, P.n)
    P.tag[:] = [HAT, 1]
    return P


def stump(body, side, cut_t):
    """What is left where a forearm was torn off: a ragged sleeve of flesh round the two bones."""
    low = [b.lower() for b in body.bones]
    s = "_l" if side > 0 else "_r"
    a, b = body.head[low.index("lowerarm" + s)], body.head[low.index("hand" + s)]
    ax = (b - a) / np.linalg.norm(b - a)
    e1 = np.cross(ax, [0, 0, 1.0]); e1 /= np.linalg.norm(e1)
    e2 = np.cross(ax, e1)
    ln = np.linalg.norm(b - a)
    q = body.v - a
    t = q @ ax / ln
    mine = (np.abs(t - cut_t) < 0.10) & (body.v[:, 0] * side > 0) & (body.arm > 0.7)
    ang, rad = np.arctan2(q[mine] @ e2, q[mine] @ e1), np.hypot(q[mine] @ e2, q[mine] @ e1)
    m = 12
    th = 2 * np.pi * np.arange(m) / m
    r0 = np.array([np.median(rad[np.abs((ang - x + np.pi) % (2 * np.pi) - np.pi) < 0.45]) for x in th])
    rng = np.random.default_rng(3 + (side > 0))
    c0 = a + ax * ln * cut_t
    rings = [(-0.035, 1.02, 0), (-0.004, 1.05, 0.006), (0.010, 0.80, 0.010), (0.004, 0.45, 0.004), (0.002, 0.0, 0)]
    v = [c0 + ax * (d + j * rng.uniform(-1, 1)) + (e1 * np.cos(x) + e2 * np.sin(x)) * r * k for d, k, j in rings for x, r in zip(th, r0)]
    uv = [[i / m, 0.12 * k] for k in range(5) for i in range(m)]
    tri, tuv = [], []
    for k in range(4):
        for i in range(m):
            i2 = (i + 1) % m
            p = [k * m + i, k * m + i2, (k + 1) * m + i2, (k + 1) * m + i]
            u = [[i / m, 0.1 * k], [(i + 1) / m, 0.1 * k], [(i + 1) / m, 0.1 * (k + 1)], [i / m, 0.1 * (k + 1)]]
            for z in ((0, 1, 2), (0, 2, 3)):
                tri.append([p[j] for j in z]); tuv.append([u[j] for j in z])
    kind = [0] * len(tri)
    for off, rr, lng in ((e1 * 0.012, 0.0065, 0.030), (-e1 * 0.011, 0.0055, 0.018)):   # ulna and radius
        o = len(v)
        for k, (d, z) in enumerate(((-0.01, 1), (lng, 0.9), (lng + 0.003, 0.35))):
            v += [c0 + off + ax * (d + (0.006 * np.sin(j * 2.1) if k else 0)) + (e1 * np.cos(x) + e2 * np.sin(x)) * rr * z for j, x in enumerate(np.linspace(0, 2 * np.pi, 6, endpoint=False))]
        for k in range(2):
            for i in range(6):
                p = [o + k * 6 + i, o + k * 6 + (i + 1) % 6, o + k * 6 + 6 + (i + 1) % 6, o + k * 6 + 6 + i]
                u = [[i / 6 * 0.3, 0.5 + 0.1 * k], [(i + 1) / 6 * 0.3, 0.5 + 0.1 * k], [(i + 1) / 6 * 0.3, 0.6 + 0.1 * k], [i / 6 * 0.3, 0.6 + 0.1 * k]]
                for z in ((0, 1, 2), (0, 2, 3)):
                    tri.append([p[j] for j in z]); tuv.append([u[j] for j in z]); kind.append(1)
    v, tri = np.array(v), np.array(tri)
    w = np.zeros((len(v), len(body.bones)))
    w[:, low.index("lowerarm" + s)] = 1
    n = ga.normals(v, tri)
    if ((v[:m] - (c0 - ax * 0.035)) * n[:m]).sum() < 0:
        tri, tuv, n = tri[:, ::-1], np.array(tuv)[:, ::-1], -n
    P = Part("stump", v, tri, np.array(tuv, float), w, True, 1.2, n=n, bone=np.array(kind))
    P.tag[:] = [ARM_L if side > 0 else ARM_R, 0]
    return P


def beyond(part, body, side, cut_t):
    """Triangles of a part past the place where that arm can be missing."""
    low = [b.lower() for b in body.bones]
    s = "_l" if side > 0 else "_r"
    a, b = body.head[low.index("lowerarm" + s)], body.head[low.index("hand" + s)]
    c = part.v[part.t].mean(1)
    t = (c - a) @ (b - a) / ((b - a) @ (b - a))
    arm = part.w[:, [i for i, x in enumerate(low) if x.endswith(s) and any(k in x for k in ("lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"))]].sum(1)
    return (arm[part.t].mean(1) > 0.5) & (t > cut_t)


def drop_cards(p, share, crown, seed):
    """Hair falls out: whole strand cards go, most of them on the crown."""
    lab = ga.parts([list(t) for t in p.t], len(p.v))
    rng = np.random.default_rng(seed)
    n = lab.max() + 1
    c = np.stack([np.bincount(lab, p.v[:, i], n) for i in range(3)], 1) / np.bincount(lab, minlength=n)[:, None]
    top = ct.step(np.percentile(p.v[:, 1], 60), p.v[:, 1].max(), c[:, 1])
    gone = rng.random(n) < share * (1 - top) + crown * top
    k = ~gone[lab[p.t[:, 0]]]
    p.t, p.uv, p.tag = p.t[k], p.uv[k], p.tag[k]


def swell(body, m):
    """Gas: the trunk, neck and thighs blown up like a balloon, m metres at the belly (helper surface too, so clothes follow)."""
    full = body.full
    h = full[:, 1].max()
    mid = np.array([0, 0.60 * h, 0.02])
    near = cKDTree(body.v).query(full)[1]
    low = [b.lower() for b in body.bones]
    wt = lambda *k: body.w[near][:, [i for i, b in enumerate(low) if any(x in b for x in k)]].sum(1)
    trunk = np.clip(wt("spine", "pelvis") + 0.5 * wt("neck", "thigh", "upperarm", "clavicle"), 0, 1)
    k = trunk * np.exp(-((full[:, 1] - mid[1]) / (0.17 * h)) ** 2) + 0.30 * np.clip(wt("neck", "upperarm", "lowerarm", "thigh", "calf"), 0, 1)
    d = body.n[near] * [1, 0.35, 1.25]
    body.full = full + d * (k * m)[:, None]
    body.v = body.full[:len(body.v)]
    body.n = ga.normals(body.v, body.tri)


def fit(pid, p, data, body, base, a):
    """All parts of a person, at rest, still unpainted."""
    clothes = data["cloth"]
    tears = {}
    mk = [place(body, m) for m in p.get("wounds", [])]

    def show(worn):
        out = np.zeros(len(body.v), bool)
        for q in worn:
            t = clothes[q.cloth].get("tear")
            if not t:
                continue
            tears[q.cloth] = dp.slits(q.v, ga.normals(q.v, ga.triangles(q.faces)[0]), t)
            d = cKDTree(q.v).query(body.v)[0]
            out |= (d < 0.05) & (dp.tear_field(body.v, t, tears[q.cloth]) < 0.035)
        for m in mk:   # a dent must have all its skin
            out |= np.linalg.norm(body.v - m["at"], axis=1) < m["r"] * 1.3
        out |= body.v[:, 1] > body.joint["neck_01"][1] + 0.02
        return out

    pieces, s = bc.dress(body, p["wears"], data, a.packs, float(p.get("keep_skin_m", 0.03)), show)
    parts = []
    head = np.clip((body.v[:, 1] - body.joint["neck_01"][1] + 0.05) / 0.05, 0, 1)
    v, f, uv = bc.reduce(body.v, s.faces, s.uv, int(p.get("skin_tris", 5200)), head * float(p.get("face_keep", 0.62)))
    near = cKDTree(body.v).query(v)[1]
    t, l = ga.triangles(f)
    sk = Part("skin", v, t, uv[l], body.w[near], True, 1.0)
    feat = features(body, bc.CastBodyLike(base, a.mh, p["body"]["sex"]))
    sk.feat = feat[near]
    parts.append(sk)
    E = os.path.join(a.mh, "eyes/low-poly")
    parts.append(head_part("eye", E, "low-poly.mhclo", body, os.path.join(bc.SKINS, "brown_eye.png"), 9999, 2.2))
    T = os.path.join(a.packs, "teeth", p.get("teeth", "teeth_shape02"))
    parts.append(head_part("teeth", T, os.path.basename(T) + ".mhclo", body, T + "/teeth.png", 700, 1.6))
    G = os.path.join(a.packs, "tongue/tongue01")
    parts.append(head_part("tongue", G, "tongue01.mhclo", body, G + "/tongue01_diffuse.png", 160, 1.2))
    for q, back in zip(parts[1:], (0.0025, 0.0045, 0.004)):   # sunk eyes, teeth behind the lips
        q.v = q.v - [0, 0, back]
    for q in pieces:
        c = clothes[q.cloth]
        t, l = ga.triangles(q.faces)
        f = dp.tear_field(q.v, c["tear"], tears[q.cloth]) if "tear" in c else np.ones(len(q.v))
        k = ~(f[t] < -0.02).all(1)
        _, inv = np.unique(q.v.round(5), axis=0, return_inverse=True)   # one normal across split seams
        nn = ga.normals(q.v, t)
        su = np.zeros((inv.max() + 1, 3))
        np.add.at(su, inv.reshape(-1), nn)
        nn = su[inv.reshape(-1)]
        nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
        g = data["garments"][c["garment"]]
        cuff = feat[cKDTree(body.v).query(q.v)[1]] * [n == "hand" for n in FEATURES] * 0.9
        parts.append(Part("cloth", q.v, t[k], q.uv[l][k], q.w, not c.get("tear") and not g.get("see_through"), float(c.get("texels", 1.0)), n=nn, feat=cuff.astype(np.float32), cloth=q.cloth, whole_mesh=q.whole))
    if p.get("hair"):
        hd = {"hair": {p["hair"]["style"]: dict(data["hair"][p["hair"]["style"]], cell=[0, 0, 2048], tris=int(p["hair"].get("tris", 2200)))}}
        v, t, uv, w = bc.hair(p["hair"], body, hd, base, a.packs)
        h = Part("hair", v, t, uv, w, False, 1.1, n=bc.hair_normals(v, t, body), spec=p["hair"], picture=os.path.join(a.packs, data["hair"][p["hair"]["style"]]["diffuse"]))
        h.whole = True
        out = (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * h.n[t].sum(1)).sum(1) < 0
        h.t[out], h.uv[out] = h.t[out][:, ::-1], h.uv[out][:, ::-1]   # cards face away from the skull
        drop_cards(h, float(p["hair"].get("fallen", 0.25)), float(p["hair"].get("crown", 0.6)), 5)
        h.tag[:] = [HAIR, 1]
        parts.append(h)
    if p.get("beard"):
        v, t, uv, w = bc.beard(p["beard"], body, base, a.mh)
        b = Part("hair", v, t, np.stack([uv[..., 0] * 2 - 1, uv[..., 1] * 2], -1), w, False, 0.35, n=bc.hair_normals(v, t, body), spec=p["beard"], picture="beard")
        b.whole = True
        parts.append(b)
    if p.get("hat"):
        parts.append(hat(p["hat"], body))
    for side, slot in ((-1, ARM_R), (1, ARM_L)):
        ct_ = p.get("arm_r" if side < 0 else "arm_l")
        if ct_:
            for q in parts:
                if q.kind in ("skin", "cloth"):
                    b = beyond(q, body, side, ct_)
                    q.tag[b] = [slot, 1]
            parts.append(stump(body, side, ct_))
    # the clothes' tears are often wounds too
    for q in parts:
        if q.kind == "cloth" and clothes[q.cloth].get("tear", {}).get("wounds"):
            for sl in tears[q.cloth][:int(clothes[q.cloth]["tear"]["wounds"])]:
                i = cKDTree(body.v).query(sl[0])[1]
                mk.append({"at": body.v[i].tolist(), "r": float(sl[3]) * 0.55, "kind": "gash", "seed": len(mk) + 3})
    # sunk in: chunks are really missing
    o = dp.wounds(sk.v.astype(np.float32), sk.n, mk, 1.0)
    sk.v = sk.v - sk.n * (o[3] * 0.9)[:, None]
    sk.n = ga.normals(sk.v, sk.t)
    bz.vertex_ao(_ao(parts), 0.28)
    return parts, mk, tears


def _ao(parts):
    class S(dict):   # vertex_ao writes "ao" back
        def __setitem__(self, k, x):
            if k == "ao":
                self["part"].ao = x
            dict.__setitem__(self, k, x)
    return [S(v=q.v, n=q.n, i=q.t, cut=q.kind in ("hair", "hat", "stump"), part=q) for q in parts]


# --- picture --------------------------------------------------------------------------------------------------------

def sample(img, uv):
    """Bilinear, uv with v up, wraps."""
    h, w = img.shape[:2]
    x, y = (uv[:, 0] % 1.0) * w - 0.5, (1 - uv[:, 1] % 1.0) * h - 0.5
    out = cv2.remap(img, x.astype(np.float32).reshape(-1, 1)[:, :].copy(), y.astype(np.float32).reshape(-1, 1).copy(), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP) if len(x) < 32000 else None
    if out is None:   # cv2.remap's result may not be taller than 32767
        n = int(np.ceil(len(x) / 4096)) * 4096
        px, py = np.zeros(n, np.float32), np.zeros(n, np.float32)
        px[:len(x)], py[:len(x)] = x, y
        out = cv2.remap(img, px.reshape(-1, 4096), py.reshape(-1, 4096), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
        return out.reshape(n, -1)[:len(x)]
    return out.reshape(len(x), -1)


def lay_out(parts):
    """Gives every part its place in the picture: part.px (t, 3, 2) pixels. Returns metres per pixel at weight 1."""
    charts, who = [], []
    for q in parts:
        isl = np.zeros(len(q.t), int) if q.whole else islands(q.t, q.uv)
        for i in range(isl.max() + 1):
            m = isl == i
            uv = q.uv[m]
            a3 = np.linalg.norm(np.cross(q.v[q.t[m, 1]] - q.v[q.t[m, 0]], q.v[q.t[m, 2]] - q.v[q.t[m, 0]]), axis=1).sum()
            e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
            a2 = np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]).sum()
            k = q.weight
            if q.kind == "skin":   # the face and hands are what one looks at
                f = q.feat[q.t[m]].mean(1)
                k = 1.0 + 0.9 * np.average(np.maximum(f[:, FEATURES.index("head")], 0.45 * f[:, FEATURES.index("hand")])) - 0.35 * f[:, FEATURES.index("toe")].mean()
            s = 0.42 * k if q.whole else np.sqrt(a3 / max(a2, 1e-12)) * k
            charts.append(np.stack([uv[..., 0], -uv[..., 1]], -1) * s)
            who.append((q, m, s, k))
    scale, at = pack(charts, (W, H))
    for q in parts:
        q.px, q.mpp = np.zeros(q.uv.shape), np.ones(len(q.t))
    for (q, m, s, k), c, o in zip(who, charts, at):
        q.px[m] = c * scale + o
        q.mpp[m] = 1 / (scale * k)
    return scale


def srgb_in(a):
    return (np.clip(a, 0, 255) / 255.0) ** 2.2


def dead(pid, p, data, body, base, a, parts, mk, tears):
    scale = lay_out(parts)
    alb, al = np.zeros((H, W, 3), np.float32), np.full((H, W), 0.4, np.float32)
    nrm = np.zeros((H, W, 3), np.float32); nrm[..., 2] = 1
    msk = np.zeros((H, W, 4), np.float32); msk[..., :2] = [0.5, 1]
    rel, mpp, cover = np.zeros((H, W), np.float32), np.ones((H, W), np.float32), np.zeros((H, W), bool)
    seed = int(p["dead"].get("seed", 1))
    eyes = np.array([q for q in [parts[1].v[parts[1].v[:, 0] > 0].mean(0), parts[1].v[parts[1].v[:, 0] < 0].mean(0)]])
    eyes[:, 2] = parts[1].v[:, 2].max()
    k = body.v[:, 1].max() / 1.8
    teeth = parts[2].v
    mouth = np.array([0, teeth[:, 1].mean(), teeth[:, 2].max()])
    ground = min(q.v[:, 1].min() for q in parts)
    for q in parts:
        vals = np.concatenate([q.v[q.t], q.n[q.t], q.uv, q.ao[q.t][..., None], np.repeat(q.mpp[:, None, None], 3, 1), q.feat[q.t]], -1)
        if q.kind == "stump":
            vals = np.concatenate([vals, np.repeat(q.bone[:, None, None], 3, 1)], -1)
        buf, on = draw(q.px, vals, (H, W))
        on &= ~cover
        cover |= on
        b = buf[on]
        P, N, uv, ao = b[:, :3], b[:, 3:6], b[:, 6:8], np.clip(b[:, 8], 0, 1) ** 1.25
        N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-5)
        F = {n: b[:, 10 + i] for i, n in enumerate(FEATURES)}
        n = len(P)
        share, alive, field = np.zeros(n, np.float32), np.ones(n, bool), np.full(n, 0.2, np.float32)   # share: +1 skin, -1 cloth
        relief = np.zeros(n, np.float32)
        nm = np.tile(np.array([0, 0, 1], np.float32), (n, 1))
        none = np.zeros(n, np.float32)
        sore, bleeds = none, none
        if q.kind == "skin":
            path = os.path.join(a.cache, pid + "_skin.png")
            sp = data["skins"][p["skin"]]
            pl = bc.CastBodyLike(base, a.mh, sp["sex"])
            ct.skin(os.path.join(a.packs, "skins", sp["from"]), path, dict(sp, ruddy=0.0, tone=[0.96, 0.95, 0.94], **p.get("skin_change", {})), pl.v[pl.tri], pl.uv[pl.loops], ct.landmarks(pl.v, pl.at))
            c = srgb_in(sample(np.asarray(Image.open(path).convert("RGB")).astype(np.float32), uv))
            f = dict(F, k=k, eyes=eyes)
            f["open"], f["rim"], f["bone"], deep, f["sore"] = dp.wounds(P, N, mk, k)
            c, relief, share = dp.skin(c, P, N, p["dead"], f)
            sore, ao = f["sore"], ao * (1 - 0.5 * f["open"] * (1 - f["bone"]))
        elif q.kind == "cloth":
            cl = data["cloth"][q.cloth]
            g = data["garments"][cl["garment"]]
            wv, wf, wuv = q.whole_mesh
            t, l = ga.triangles(wf)
            wrap = np.array([g.get("wrap_u", 1), 1])
            d, gn = ct.garment(os.path.join(a.packs, os.path.dirname(g["mhclo"])), g, cl["dye"], wuv[l] / wrap, wv[t], 1024)
            if "tear" in cl:
                field = dp.tear_field(P, cl["tear"], tears[q.cloth])
            c = srgb_in(sample(d.astype(np.float32), uv / wrap))
            if "plaid" in cl["dye"]:   # woven checks: [size m, second colour, strength]
                pm, pc, ps = cl["dye"]["plaid"]
                bar = lambda x: dp.step(0.1, 0.35, np.sin(x * 2 * np.pi / pm)) * 0.6 + dp.step(0.93, 0.97, np.sin(x * 2 * np.pi / pm + 2.6)) * 0.7
                chk = bar(P[:, 1]) + bar(np.where(np.abs(N[:, 2]) > np.abs(N[:, 0]), P[:, 0], P[:, 2]))
                c = dp.mix(c, np.array(pc, np.float32) ** 2.2 * (c @ dp.LUM / np.median(c @ dp.LUM))[:, None], np.clip(chk * ps, 0, 0.85))
            c, relief, alive = dp.cloth(c, P, N, cl["dye"], field, ground)
            if g.get("see_through"):
                pic = np.asarray(Image.open(os.path.join(a.packs, os.path.dirname(g["mhclo"]), g["diffuse"])).convert("RGBA").resize((1024, 1024))).astype(np.float32)
                alive &= sample(pic[..., 3:].copy(), uv / wrap)[:, 0] > 120
            nm = sample(gn.astype(np.float32), uv / wrap) / 127.5 - 1
            share = -np.ones(n, np.float32) * float(cl.get("tint", 1.0))
            bleeds = np.full(n, float(cl.get("tear", {}).get("bleeds", 0.6)), np.float32)
        elif q.kind in ("eye", "teeth", "tongue"):
            c = srgb_in(sample(np.asarray(Image.open(q.picture).convert("RGB")).astype(np.float32), uv))
            lum = (c @ dp.LUM)[:, None]
            nz = ct.cloud(P, 0.004, seed + 5, 3)[:, None]
            if q.kind == "eye":   # clouded over
                gx, gy = p["dead"].get("gaze", [0, 0])
                r = np.min([np.hypot(P[:, 0] - e[0] - gx, P[:, 1] - e[1] - gy) for e in eyes], 0)[:, None]
                iris, pupil = dp.step(0.0068, 0.0058, r), dp.step(0.0033, 0.0022, r)
                c = np.array(p["dead"].get("eye", [0.33, 0.32, 0.25])) * (0.62 + 0.5 * nz)
                c = c * (1 - 0.42 * np.maximum(iris, pupil)) + np.array([0.02, 0.035, 0.05]) * np.maximum(iris, pupil) * 0.6
                c = c * (1 - pupil * 0.45)
                front = dp.step(eyes[0, 2] - 0.012, eyes[0, 2] - 0.002, P[:, 2])[:, None]
                c = c * (1 - 0.5 * dp.step(0.0060, 0.0095, r) * [0.3, 1, 1])   # bloodshot toward the lids
                c = c * (0.35 + 0.65 * front) * (1 - 0.5 * (1 - front) * [0, 1, 1])
            elif q.kind == "teeth":
                gum = np.clip((c[:, :1] - c[:, 1:2]) / np.maximum(lum, 0.02) - 0.3, 0, 1)
                c = lum * np.array([0.24, 0.185, 0.095]) * (0.45 + 0.9 * nz) * (1 - gum) + np.array([0.075, 0.022, 0.018]) * gum * (0.5 + nz)
            else:
                c = np.array([0.055, 0.026, 0.026]) * (0.6 + 0.8 * nz)
            field = np.full(n, 0.2, np.float32)
        elif q.kind == "hair":
            if q.picture == "beard":
                pic = ct.beard_picture(1024).astype(np.float32)
            else:
                pic = np.asarray(Image.open(q.picture).convert("RGBA").resize((1024, 1024), Image.LANCZOS)).astype(np.float32)
            s = sample(pic, uv)
            lum = s[:, :3] @ dp.LUM / 255
            on_ = s[:, 3] > 128
            c = np.array(q.spec.get("color", [0.055, 0.045, 0.035])) * (0.35 + 0.65 * np.clip(lum / max(np.median(lum[on_]), 0.02), 0.2, 2.5))[:, None]
            c = c * (0.7 + 0.5 * ct.cloud(np.column_stack([uv, uv[:, :1] * 0]), 0.05, seed))[:, None]
            ao = np.clip(0.18 + 0.22 * lum / max(np.median(lum[on_]), 0.02), 0, 0.7)   # strands shade each other: no plastic shine
            alive = (s[:, 3] > 128) & (ct.cloud(np.column_stack([uv * [1, 0.15], uv[:, :1] * 0]), 0.03, seed + 2, 3) > float(q.spec.get("thin", 0.3)))
        elif q.kind == "hat":
            c = np.tile(np.array(q.spec["color"], np.float32), (n, 1))
            if "front" in q.spec:   # the front panel of a trucker cap
                c = np.where((np.abs(P[:, 0]) < 0.062)[:, None] & (uv[:, 1:] < 0.37) & (N[:, 2:] > 0.1), np.array(q.spec["front"], np.float32), c)
            if q.spec["kind"] == "beanie":
                relief = 0.0016 * np.sin(uv[:, 0] * 2 * np.pi * 70)
                c = c * (0.85 + 0.15 * np.sin(uv[:, 0] * 2 * np.pi * 70))[:, None]
            else:
                seam = np.abs((uv[:, 0] * 6 + 0.5) % 1 - 0.5) / 6 * 0.6
                relief = -0.0008 * np.exp(-(seam / 0.0016) ** 2) * (uv[:, 1] < 0.37)
            d = dict({"dead_lum": 1.0, "sat": 0.9, "seed": 77, "mud": 0.0, "soaked": 0.4}, **q.spec.get("dye", {}))
            c, r2, alive = dp.cloth(c, P, N, d, field, ground)
            relief, share = relief + r2 * 0.6, -np.ones(n, np.float32)
        elif q.kind == "stump":
            bone = b[:, -1] > 0.5
            meat = ct.cloud(P, 0.008, seed + 7, 3)
            c = dp.mix(np.tile(dp.col(0.022, 0.008, 0.006), (n, 1)), np.tile(dp.col(0.12, 0.034, 0.024), (n, 1)), dp.step(0.3, 0.75, meat))
            c = np.where(bone[:, None], dp.mix(np.tile(dp.col(0.12, 0.07, 0.04), (n, 1)), np.tile(dp.col(0.33, 0.27, 0.18), (n, 1)), meat), c)
            old = dp.step(0.13, 0.07, uv[:, 1]) * ~bone
            c = dp.mix(c, np.tile(dp.col(0.13, 0.095, 0.075), (n, 1)) * (0.6 + 0.7 * meat[:, None]), old)
            relief = (meat - 0.5) * 0.003
            sore = np.ones(n, np.float32) * 0.6
        f = {"k": k, "mouth": mouth, "hand": F["hand"], "sleeve": q.kind == "cloth", "sore": sore, "marks": mk, "bleeds": bleeds}
        fed, wound = dp.blood(P, N, f, p["dead"], seed, field)
        if q.kind in ("eye", "teeth", "tongue"):
            fed, wound = fed * (0.25 if q.kind == "teeth" else 0), none
        if q.kind == "hair":
            fed, wound = (fed * 0.6 if q.picture == "beard" else none), wound * 0.4
        if q.kind != "hair":
            c = c * (0.65 + 0.35 * ao)[:, None]
        ds = dp.dust(P, N, k, seed) * {"eye": 0, "teeth": 0, "tongue": 0, "stump": 0, "hair": 0.3, "hat": 0.6}.get(q.kind, 1)
        alb[on], nrm[on], rel[on], mpp[on] = c, nm, relief, b[:, 9]
        al[on] = np.where(alive, 0.4 + 0.6 * ds, 0)
        msk[on] = np.stack([0.5 + 0.5 * share, ao, fed, wound], 1)
        lum = c @ dp.LUM
        print("    %-7s %-16s %6d tris %7d texels  lum %.3f  gone %.0f%%" % (q.kind, q.__dict__.get("cloth", ""), len(q.t), n, np.median(lum), 100 - 100 * alive.mean()))
    # relief into the normal map, per texel's own size
    r = ct.spread(rel[..., None], cover)[..., 0]
    r = cv2.GaussianBlur(r, (0, 0), 0.7)
    inner = cv2.erode(cover.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    nrm[..., 0] -= np.clip(cv2.Sobel(r, cv2.CV_32F, 1, 0) / 8 / mpp, -1.5, 1.5) * inner
    nrm[..., 1] += np.clip(cv2.Sobel(r, cv2.CV_32F, 0, 1) / 8 / mpp, -1.5, 1.5) * inner
    nrm /= np.maximum(np.linalg.norm(nrm, axis=2, keepdims=True), 1e-5)
    nrm = np.where(cover[..., None], nrm, [0, 0, 1]).astype(np.float32)
    T = os.path.join(OUT, "textures", pid)
    rgb = ct.spread(np.clip(alb, 0, 1) ** (1 / 2.2) * 255, cover)
    alpha = ct.spread(al[..., None], cover)[..., 0] * 255
    Image.fromarray(np.dstack([rgb, alpha]).clip(0, 255).astype(np.uint8)).save(T + "_albedo.webp", quality=90, alpha_quality=100, method=5)
    small = lambda x: cv2.resize(ct.spread(x, cover), (W // 2, H // 2), interpolation=cv2.INTER_AREA)
    m = small(msk)
    Image.fromarray((m * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(T + "_mask.png")
    nn = small(nrm)
    nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    Image.fromarray((nn * 127.5 + 127.5).clip(0, 255).astype(np.uint8)).save(T + "_normal.jpg", quality=92, subsampling=0)
    for end, normal in (("_albedo.webp", 0), ("_mask.png", 0), ("_normal.jpg", 1)):
        import_settings(T + end, normal)
    print("  %d texels a metre, picture %.0f%% used" % (scale, 100 * cover.mean()))


def import_settings(path, normal):
    """Video-compressed with mip-maps from the first import on (Godot fills in the rest)."""
    if os.path.exists(path + ".import"):
        return
    res = "res://" + os.path.relpath(path, ROOT)
    open(path + ".import", "w").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="%s"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/normal_map=%d\nmipmaps/generate=true\ndetect_3d/compress_to=0\n' % (res, 1 if normal else 2))


def write(pid, body, parts):
    low = min(q.v[:, 1].min() for q in parts)
    lift = np.array([0, -low, 0])
    rest = body.rest.copy()
    rest[1:, :3, 3] += lift
    g = Gltf(body.bones, body.parent, rest)
    tx = lambda e: "textures/%s_%s" % (pid, e)
    n = 0
    for name, solid in (("body", True), ("cloth", False)):
        qs = [q for q in parts if q.solid == solid and len(q.t)]
        o = np.cumsum([0] + [len(q.v) for q in qs])
        uv = np.concatenate([q.px for q in qs]) / [W, H]
        uv[..., 1] = 1 - uv[..., 1]
        tag = np.concatenate([q.tag for q in qs])
        tag = np.column_stack([tag[:, 0], tag[:, 1] * 255, np.zeros(len(tag), int), np.full(len(tag), 255)])
        r = g.mesh("%s_%s" % (name, pid), np.vstack([q.v for q in qs]) + lift, np.concatenate([q.t + i for q, i in zip(qs, o)]), uv,
                   np.vstack([q.n for q in qs]), np.vstack([q.w for q in qs]),
                   g.material(name, tx("albedo.webp"), tx("normal.jpg"), rough=0.8, cut=not solid, two_sided=not solid), tag)
        n += r[1]
        print("  %s: %d triangles, %d vertices" % (name, r[1], r[0]))
    g.save("%s/%s.gltf" % (OUT, pid))
    eye, low = parts[1].v, [b.lower() for b in body.bones]
    inv = np.linalg.inv(body.rest[low.index("head")])
    e = eye[eye[:, 0] > 0]
    c = np.array([e[:, 0].mean(), e[:, 1].mean(), e[:, 2].max() + 0.002, 1])
    print("%s: %d triangles; height %.2f m; eye from the head bone %s" % (pid, n, max(q.v[:, 1].max() for q in parts) - lift[1] * -1, np.round((inv @ c)[:3], 3).tolist()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("ids", nargs="*")
    for k in ("--mh", "--rig", "--packs"):
        ap.add_argument(k, required=True)
    ap.add_argument("--steps", default="fit,paint")
    ap.add_argument("--cache", default="/tmp/dead_cache")
    a = ap.parse_args()
    os.makedirs(a.cache, exist_ok=True)
    os.makedirs(OUT + "/textures", exist_ok=True)
    cast_body.EXTRA = os.path.join(os.path.dirname(a.rig), "../../targets/")
    data = json.load(open(os.path.join(HERE, "cast.json")))
    own = json.load(open(os.path.join(HERE, "dead_people.json")))
    for k in ("garments", "cloth", "recipes", "hair", "skins"):
        data[k].update(own.get(k, {}))
    base, poses = mh_body.Base(a.mh, a.rig), json.load(open(os.path.join(HERE, "poses.json")))
    for pid in a.ids or list(own["people"]):
        p = own["people"][pid]
        print(pid)
        body = CastBody(base, a.mh, p["body"], poses)
        if p.get("swell"):
            swell(body, float(p["swell"]))
        kept = os.path.join(a.cache, pid + ".pkl")
        if "fit" in a.steps or not os.path.exists(kept):
            got = fit(pid, p, data, body, base, a)
            pickle.dump(got, open(kept, "wb"))
        parts, mk, tears = pickle.load(open(kept, "rb"))
        if "paint" in a.steps:
            dead(pid, p, data, body, base, a, parts, mk, tears)
            write(pid, body, parts)


if __name__ == "__main__":
    import build_dead   # so the kept parts can be read back by other scripts
    build_dead.main()
