# hand_rig - D-213: loads the arms dumped by dump_arms.gd and a weapon .glb, poses a hand (finger curls in degrees) on
# it, builds distance fields and draws quick point previews. Used by solve_grips.py and make_hand_detail.py.
# Hand frame (same as scripts/visual/hand_pose.gd): origin halfway wrist -> middle knuckle, Y toward the knuckles,
# Z out of the palm, X = Y x Z (right hand: toward the index finger, left hand: toward the little finger).
# Curl of a finger: [knuckle, middle, tip flex, spread]; thumb: [base, middle, tip flex, abduct, roll], degrees about
# the bones' own rest axes (X flex, Z spread, Y roll).
# Depends on: numpy, scipy, Pillow.
import json
import struct

import numpy as np
from scipy import ndimage

FINGERS = ["thumb", "index", "middle", "ring", "pinky"]


def rot(axis, deg):
    a = np.radians(deg)
    c, s = np.cos(a), np.sin(a)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]],
                     "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


def euler(p):  # Godot's YXZ order, degrees [pitch x, yaw y, roll z]
    return rot("y", p[1]) @ rot("x", p[0]) @ rot("z", p[2])


def to_euler(m):
    x = np.arcsin(np.clip(-m[1, 2], -1, 1))
    return np.degrees([x, np.arctan2(m[0, 2], m[2, 2]), np.arctan2(m[1, 0], m[1, 1])])


def xf(a):
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = a[0:3], a[3:6], a[6:9], a[9:12]
    return m


class Hand:
    def __init__(self, path, side="r", fit=0.0, cloth=False):
        d = json.load(open(path))
        self.names = [b[0] for b in d["bones"]]
        k = d["scale"]
        rest = [xf(b[2]) for b in d["bones"]]
        ix = lambda n: self.names.index(n + "_" + side)
        o = lambda n: rest[ix(n)][:3, 3]
        self.palm_len = np.linalg.norm(o("middle_01") - o("hand")) * k
        if fit > 0:
            k *= fit / self.palm_len
        self.k = k
        hb = ix("hand")
        # hand frame in skeleton space
        y = o("middle_01") - o("hand")
        y /= np.linalg.norm(y)
        x = o("index_01") - o("pinky_01") if side == "r" else o("pinky_01") - o("index_01")
        x -= y * x.dot(y)
        x /= np.linalg.norm(x)
        fr = np.eye(4)
        fr[:3, 0], fr[:3, 1], fr[:3, 2] = x, y, np.cross(x, y)
        fr[:3, 3] = (o("hand") + o("middle_01")) / 2
        inv = np.linalg.inv(fr)
        self.side = side
        # every bone's rest in the hand frame, metres
        self.rest = []
        for r in rest:
            m = inv @ r
            m[:3, 3] *= k
            self.rest.append(m)
        self.hand = hb
        self.par = [b[1] for b in d["bones"]]
        self.fin = [[ix("%s_0%d" % (f, j)) for j in (1, 2, 3)] for f in FINGERS]
        sub = [hb] + sum(self.fin, [])
        self.verts, self.tris, self.w, self.uv, self.kind = [], [], [], [], []
        base = 0
        for m in d["meshes"]:
            skin = "skin" in m["mat"]
            if not skin and not (cloth and "cloth" in m["mat"] and "suit" in m["name"]):
                continue
            v = np.array(m["v"]).reshape(-1, 3)
            n = len(v)
            b = np.array(m["b"]).reshape(n, -1)
            w = np.array(m["w"]).reshape(n, -1)
            bi = np.array([q[0] for q in m["binds"]])
            bp = [xf(q[1]) for q in m["binds"]]
            mats = np.array([rest[bi[i]] @ bp[i] for i in range(len(bi))])  # rest position through the bind poses
            vh = np.concatenate([v, np.ones((n, 1))], 1)
            p = np.einsum("nk,nkij,nj->ni", w, mats[b], vh)
            full = np.zeros((n, len(rest)))
            np.add.at(full, (np.arange(n)[:, None], bi[b]), w)
            t = np.array(m["i"]).reshape(-1, 3)
            arm = full[:, sub + [ix("lowerarm")]].sum(1)
            t = t[arm[t].min(1) > 0.5]
            used, invx = np.unique(t.ravel(), return_inverse=True)
            self.verts.append(((inv @ p[used].T).T[:, :3]) * k)
            self.tris.append(invx.reshape(-1, 3) + base)
            self.w.append(full[used])
            self.uv.append(np.array(m["uv"]).reshape(-1, 2)[used])
            self.kind.append(np.full(len(used), 0 if skin else 1))
            base += len(used)
        self.verts, self.tris, self.w, self.uv, self.kind = [np.concatenate(q) for q in
            (self.verts, self.tris, self.w, self.uv, self.kind)]
        self.sub = sub
        self.wsub = self.w[:, sub].copy()
        self.wsub[:, 0] += 1 - self.wsub.sum(1)  # forearm goes with the hand here
        self.is_hand = self.w[:, sub].sum(1) > 0.97
        self.irest = [np.linalg.inv(self.rest[i]) for i in sub]
        self.vh = np.concatenate([self.verts, np.ones((len(self.verts), 1))], 1)
        self.norm = self.normals(self.verts)
        self.dom = np.array(sub)[self.wsub.argmax(1)]

    def normals(self, v):
        a = v[self.tris]
        fn = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
        n = np.zeros_like(v)
        for i in range(3):
            np.add.at(n, self.tris[:, i], fn)
        _, inv = np.unique(np.round(v / 1e-5).astype(np.int64), axis=0, return_inverse=True)  # weld by position
        inv = inv.ravel()
        s = np.zeros((inv.max() + 1, 3))
        np.add.at(s, inv, n)
        n = s[inv]
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12) * -1.0  # Godot winding

    # curls: dict finger -> angles. Returns bone matrices (hand frame) of `sub`.
    def bones(self, curls):
        out = {self.hand: self.rest[self.hand]}
        for fi, f in enumerate(FINGERS):
            c = curls.get(f, [0, 0, 0, 0, 0])
            p = self.hand
            for j in range(3):
                b = self.fin[fi][j]
                loc = np.linalg.inv(self.rest[p]) @ self.rest[b]
                r = np.eye(4)
                if j == 0:
                    r[:3, :3] = rot("z", c[3]) @ rot("x", c[0]) @ (rot("y", c[4]) if len(c) > 4 else np.eye(3))
                else:
                    r[:3, :3] = rot("x", c[j])
                out[b] = out[p] @ loc @ r
                p = b
        return [out[i] for i in self.sub]

    def skin(self, curls, sel=None):
        m = np.array([g @ i for g, i in zip(self.bones(curls), self.irest)])
        w = self.wsub if sel is None else self.wsub[sel]
        vh = self.vh if sel is None else self.vh[sel]
        mm = np.tensordot(w, m[:, :3, :], axes=(1, 0))
        return np.einsum("nij,nj->ni", mm, vh)


def load_glb(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + n])
    bin_ = b[20 + n + 8:]

    def acc(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(bin_, t, a["count"] * c, o).reshape(-1, c)
    V, T = [], []

    def walk(i, M):
        nd = g["nodes"][i]
        L = np.eye(4)
        if "matrix" in nd:
            L = np.array(nd["matrix"]).reshape(4, 4).T
        else:
            if "rotation" in nd:
                x, y, z, w = nd["rotation"]
                L[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                             [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                             [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
            L[:3, :3] = L[:3, :3] @ np.diag(nd.get("scale", [1, 1, 1]))
            L[:3, 3] = nd.get("translation", [0, 0, 0])
        M = M @ L
        if "mesh" in nd:
            for p in g["meshes"][nd["mesh"]]["primitives"]:
                v = acc(p["attributes"]["POSITION"]).astype(float)
                T.append(acc(p["indices"]).reshape(-1, 3).astype(np.int64) + sum(len(q) for q in V))
                V.append((M[:3, :3] @ v.T).T + M[:3, 3])
        for c in nd.get("children", []):
            walk(c, M)
    for r in g["scenes"][g.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4))
    return np.concatenate(V), np.concatenate(T)


def sample(v, t, step):
    a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]
    L = np.max([np.linalg.norm(a - b, axis=1), np.linalg.norm(b - c, axis=1), np.linalg.norm(c - a, axis=1)], axis=0)
    n = np.maximum(np.ceil(L / step).astype(int), 1)
    P, F = [], []
    for k in np.unique(n):
        s = np.where(n == k)[0]
        i, j = np.meshgrid(np.arange(k + 1), np.arange(k + 1))
        m = i + j <= k
        u, w = i[m] / k, j[m] / k
        for chunk in np.array_split(s, max(1, len(s) * len(u) // 2000000 + 1)):
            P.append((a[chunk][:, None] * (1 - u - w)[None, :, None] + b[chunk][:, None] * u[None, :, None]
                      + c[chunk][:, None] * w[None, :, None]).reshape(-1, 3))
            F.append(np.repeat(chunk, len(u)))
    return np.concatenate(P), np.concatenate(F)


class Field:  # signed distance (m, negative inside) of point-sampled surfaces in a box
    def __init__(self, parts, lo, hi, h=0.0015, filled=1):  # the first `filled` parts are solid across x (guns are hollow shells)
        self.lo, self.h = np.array(lo, float), h
        n = np.ceil((np.array(hi) - self.lo) / h).astype(int)
        self.solid = np.zeros(n, bool)
        for pi, (v, t) in enumerate(parts):
            a = v[t]
            ok = ((a.max(1) > self.lo) & (a.min(1) < self.lo + n * h)).all(1)
            if not ok.any():
                continue
            p, _ = sample(v, t[ok], h * 0.7)
            q = np.floor((p - self.lo) / h).astype(int)
            q = q[((q >= 0) & (q < n)).all(1)]
            m = np.zeros(n, bool)
            m[tuple(q.T)] = True
            if pi < filled:
                m = np.maximum.accumulate(m, 0) & np.maximum.accumulate(m[::-1], 0)[::-1]
            lab, _ = ndimage.label(~m)
            edge = np.unique(np.concatenate([lab[0].ravel(), lab[-1].ravel(), lab[:, 0].ravel(), lab[:, -1].ravel(),
                                             lab[:, :, 0].ravel(), lab[:, :, -1].ravel()]))
            self.solid |= ~np.isin(lab, edge[edge > 0])
        self.d = (ndimage.distance_transform_edt(~self.solid) - ndimage.distance_transform_edt(self.solid)).astype(np.float32) * h

    def at(self, p):
        q = (p - self.lo) / self.h - 0.5
        return ndimage.map_coordinates(self.d, q.T, order=1, mode="nearest")


def draw(parts, view, center, size, px=480):  # parts: [(v, t, rgb)], view: 3x3 rows right, up, back
    P, N, C = [], [], []
    for v, t, col in parts:
        p, f = sample(v, t, size / px * 0.8)
        a = v[t]
        fn = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
        fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-15)
        P.append(p)
        N.append(fn[f])
        C.append(np.tile(col, (len(p), 1)))
    P, N, C = np.concatenate(P), np.concatenate(N), np.concatenate(C)
    q = (P - center) @ view.T
    x = np.floor((q[:, 0] / size + 0.5) * px).astype(int)
    y = np.floor((0.5 - q[:, 1] / size) * px).astype(int)
    ok = (x >= 0) & (x < px) & (y >= 0) & (y < px)
    x, y, z, n, c = x[ok], y[ok], q[ok, 2], (N @ view.T)[ok], C[ok]
    o = np.argsort(z)
    img = np.full((px, px, 3), 40.0)
    zb = np.full((px, px), -9.0)
    sun = np.array([0.35, 0.6, 0.72]) / np.linalg.norm([0.35, 0.6, 0.72])
    img[y[o], x[o]] = (c * (0.25 + 0.75 * np.abs(n @ sun))[:, None])[o] * 255
    zb[y[o], x[o]] = z[o]
    img[np.abs(ndimage.gaussian_filter(zb, 1.2) - zb) > 0.004] *= 0.55
    return img.astype(np.uint8)


VIEWS = {"right": np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], float),   # seen from the right side, muzzle right
         "left": np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], float),
         "top": np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float),
         "back": np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1]], float),
         "front": np.array([[-1, 0, 0], [0, 1, 0], [0, 0, -1]], float),
         "bottom": np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)}
_e = np.array([-0.35, 0.75, 1.0]) / np.linalg.norm([-0.35, 0.75, 1.0])
_r = np.cross([0, 1, 0], _e) / np.linalg.norm(np.cross([0, 1, 0], _e))
VIEWS["eye"] = np.array([_r, np.cross(_e, _r), _e])
