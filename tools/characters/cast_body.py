# cast_body - makes one person's body from MakeHuman targets: sex, age, muscle, weight, ancestry and named face / body
# targets give the full base mesh (skin + the helper surface clothes hang on); the skin weights come from our exported
# bodies (same vertices), the "Game engine" skeleton is rebuilt on this body's own joints and the game poses of
# poses.json are carried over to it. Has the same fields as fit_outfits.Body, so the fitting steps work on it.
# Used by build_cast.py. Depends on: numpy, mh_body, garment, fbx_io, fit_outfits (arms-down pose).
import gzip
import os
import re

import numpy as np

import garment as ga
import mh_body
from fbx_io import FbxFile
from fit_outfits import EXPORTS, PARTS, Body

ROOT_TURN = np.array([[0.0, 1, 0], [0, 0, 1], [1, 0, 0]])   # the exports' Root bone lies like this
EXTRA = ""   # MPFB2's targets folder (expressions: MakeHuman itself has none), set by build_dead.py
LEVELS = ("min", "average", "max")


def _levels(x):
    """Shares of the min / average / max target for a slider at x (0..1), as MakeHuman mixes them."""
    return dict(zip(LEVELS, (max(1 - 2 * x, 0.0), 1 - abs(2 * x - 1), max(2 * x - 1, 0.0))))


def macro(base, p):
    """The body of the macro sliders: {sex, age 0 young..1 old, muscle, weight, ancestry {caucasian, african, asian},
    cup, firmness, height, proportions (0..1, 0.5 = average)}."""
    sex, age = p["sex"], float(p.get("age", 0))
    g = {"young": 1 - age, "old": age}
    mus, wei = _levels(float(p.get("muscle", 0.5))), _levels(float(p.get("weight", 0.5)))
    anc = p["ancestry"]
    out = base.v.copy()
    for n, t in zip(base.names, base.t):
        q = str(n).split("/")[-1].split("-")
        if q[0] in ("caucasian", "african", "asian"):
            k = anc.get(q[0], 0) * (q[1] == sex) * g[q[2]]
        else:
            if q[0] == "universal":
                q = q[1:]
            k = (q[0] == sex) * g[q[1]] * mus[q[2][:-6]] * wei[q[3][:-6]]
            for x, key in (("height", "height"), ("proportions", "proportions"), ("cup", "cup"), ("firmness", "firmness")):
                for w in q[4:]:
                    if w.endswith(x):
                        lv = _levels(float(p.get(key, 0.5)))
                        k *= {"ideal": lv["max"], "uncommon": lv["min"]}.get(w[:-len(x)], lv.get(w[:-len(x)], 0))
        if k > 1e-6:
            out += k * t
    return out


def target(base, mh, name):
    """One detail target ("nose/nose-hump-incr"; "cheek/*-cheek-bones-incr" = both sides) as an offset per vertex."""
    d = np.zeros_like(base.v)
    for side in ("l", "r") if "*" in name else ("",):
        path = os.path.join(mh, "targets", name.replace("*", side) + ".target")
        for line in open(path) if os.path.exists(path) else gzip.open(EXTRA + name.replace("*", side) + ".target.gz", "rt"):
            w = line.split()
            if len(w) == 4 and w[0].isdigit():
                d[int(w[0])] += [float(x) * 0.1 for x in w[1:]]
    return d


def _turn(a, b):
    """Smallest rotation taking direction a to b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    x = np.cross(a, b)
    k = np.array([[0, -x[2], x[1]], [x[2], 0, -x[0]], [-x[1], x[0], 0]])
    return np.eye(3) + k + k @ k / (1 + a @ b)


class CastBody:
    _refs = {}
    form = Body.form

    def __init__(self, base, mh, spec, poses):
        sex = spec["sex"]
        if sex not in self._refs:
            f = FbxFile(os.path.join(PARTS, "body_%s_avg.fbx" % sex))
            skel = FbxFile(os.path.join(EXPORTS, "outfit_casual_%s_avg.fbx" % sex))
            m = f.meshes["body_%s_avg" % sex]
            self._refs[sex] = (m, f.bones, skel, base.rebuild(m.v))
        m, self.bones, skel, ref = self._refs[sex]
        assert skel.bones == self.bones
        self.parent = skel.parent
        full = macro(base, spec)
        for n, k in spec.get("targets", {}).items():
            full = full + float(k) * target(base, mh, n)
        full[:, 1] -= full[:mh_body.SKIN_VERTS, 1].min()
        self.full, self.v = full, full[:mh_body.SKIN_VERTS]
        self.w, self.faces, self.uv = m.w, m.faces, m.uv[m.uvi]
        self.tri, _ = ga.triangles(m.faces)
        self.n = ga.normals(self.v, self.tri)
        rig = {b.lower(): b for b in base.rig}
        head = lambda body, b: base.joint(body, rig[b.lower()])
        tail = lambda body, b: base.joint(body, rig[b.lower()], "tail")
        self.head = np.array([head(full, b) for b in self.bones])
        self.rest = np.zeros((len(self.bones), 4, 4))   # bone -> model, metres
        for i, b in enumerate(self.bones):
            self.rest[i] = np.eye(4)
            if self.parent[i] < 0:   # Root carries no skin, so the exports have no bind pose for it
                self.rest[i][:3, :3], self.rest[i][:3, 3] = ROOT_TURN, self.head[i]
                continue
            r = skel.link_xf[i][:3, :3] / np.linalg.norm(skel.link_xf[i][:3, :3], axis=0)
            self.rest[i][:3, :3] = _turn(tail(ref, b) - head(ref, b), tail(full, b) - head(full, b)) @ r
            self.rest[i][:3, 3] = self.head[i]
        near = sex + ("_heavy" if float(spec.get("weight", 0.5)) > 0.75 else "_avg")
        self.poses = {k: self._pose({b.lower(): np.array(x) for b, x in p.items()}, base, near) for k, p in poses[near].items()}
        self.poses["settle"] = Body._arms_down(self, base)
        low = [b.lower() for b in self.bones]
        self.arm = self.w[:, [i for i, b in enumerate(low) if "arm_" in b or "hand" in b]].sum(1)
        self.joint = {b: head(full, b) for b in ("spine_03", "neck_01", "pelvis")}
        self.joint["hand"] = head(full, "hand_l")
        self.joint["shoulder"] = head(full, "upperarm_l")

    def _pose(self, p, base, near):
        """The pose of a reference body on this one: the same turn per bone, places from this body's own joints."""
        out = np.zeros((len(self.bones), 3, 4))
        done = {}
        def put(i):
            if i in done:
                return out[i]
            r = p[self.bones[i].lower()][:, :3]
            r = r / np.linalg.norm(r, axis=0)
            h, q = self.head[i], self.parent[i]
            at = h + p[self.bones[i].lower()][:, 3] if q < 0 else put(q)[:, :3] @ h + out[q][:, 3]
            if q < 0:
                at = h
            out[i] = np.column_stack([r, at - r @ h])
            done[i] = True
            return out[i]
        for i in range(len(self.bones)):
            put(i)
        return out
