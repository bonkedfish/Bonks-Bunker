# mh_body - rebuilds the complete MakeHuman base mesh (skin + the hidden helper surface clothes are fitted to) and
# the "Game engine" joints of a body from its exported skin alone: the export is an exact linear mix of MakeHuman's
# body targets, so a non-negative least-squares fit finds the mix (rms < 0.001 mm on our four bodies). Also places
# .mhclo clothes (community packs) on such a body. Used by fit_outfits.py.
# Depends on: numpy, scipy, a MakeHuman checkout (github.com/makehumancommunity/makehuman, CC0 data) and MPFB2's
# rig.game_engine.json (github.com/makehumancommunity/mpfb2).
import glob
import json
import os
import re

import numpy as np
from scipy.optimize import nnls

SKIN_VERTS = 13380           # base mesh vertices before the helpers = the vertices of body_<build>.fbx
GROUND = np.array([0.0, 0.8183050, 0.0])   # the exports stand on y = 0


class Base:
    """MakeHuman's base mesh, its groups and body targets (metres, y up, z forward)."""

    def __init__(self, mh_data, rig_json, cache="/tmp/mh_targets.npz"):
        self.v, self.groups, self.faces, grp = [], {}, [], None
        for line in open(os.path.join(mh_data, "3dobjs/base.obj")):
            if line.startswith("v "):
                self.v.append([float(x) for x in line.split()[1:4]])
            elif line.startswith("g "):
                grp = line.split()[1]
            elif line.startswith("f "):
                f = [int(t.split("/")[0]) - 1 for t in line.split()[1:]]
                self.faces.append(f)
                self.groups.setdefault(grp, set()).update(f)
        self.v = np.array(self.v) * 0.1 + GROUND
        rig = json.load(open(rig_json))
        self.rig = rig.get("bones", rig)
        if os.path.exists(cache):
            z = np.load(cache)
            self.names, self.t = list(z["names"]), z["t"]
        else:
            self.names, ts = [], []
            for p in sorted(glob.glob(mh_data + "/targets/macrodetails/**/*.target", recursive=True)
                            + glob.glob(mh_data + "/targets/breast/female-*.target")):
                n = os.path.relpath(p, mh_data + "/targets")[:-7]
                if re.search("baby|child", n):
                    continue
                d = np.zeros((len(self.v), 3), np.float32)
                rows = [l.split() for l in open(p) if l.strip() and not l.startswith("#")]
                for r in rows:
                    d[int(r[0])] = [float(r[1]), float(r[2]), float(r[3])]
                self.names.append(n)
                ts.append(d * 0.1)
            self.t = np.stack(ts)
            np.savez(cache, names=self.names, t=self.t)

    def rebuild(self, skin):
        """Full base mesh of the body whose exported skin vertices are `skin`; raises when it isn't an exact mix."""
        idx = np.arange(0, SKIN_VERTS, 6)
        a = self.t[:, idx].reshape(len(self.names), -1).T.astype(float)
        x, _ = nnls(a, (skin[idx] - self.v[idx]).reshape(-1), maxiter=20000)
        full = self.v + np.tensordot(x, self.t, 1)
        err = np.abs(full[:SKIN_VERTS] - skin).max()
        if err > 5e-4:
            raise ValueError("body is not a plain MakeHuman mix (off by %.1f mm)" % (err * 1000))
        return full

    def neutral(self):
        """The body MakeHuman starts with (gender slider in the middle): what stale exports' clothes were fitted to."""
        mix = [n for n in self.names if re.fullmatch(r"macrodetails/(caucasian|asian|african)-(fe)?male-young", n)]
        return self.v + sum(self.t[self.names.index(n)] for n in mix) / 6.0

    def joint(self, body, bone, end="head"):
        s = self.rig[bone][end]
        if s["strategy"] == "CUBE":
            return body[sorted(self.groups[s["cube_name"]])].mean(0)
        if s["strategy"] == "MEAN":
            return body[s["vertex_indices"]].mean(0)
        return body[s["vertex_index"]]


class Garment:
    """A piece of clothing in its rest place: v, faces, uv, uvi (per loop, matching faces), hidden skin vertices."""


def load_mhclo(path, body):
    """An .mhclo + .obj placed on `body` (a full base mesh) the way MakeHuman does it."""
    g = Garment()
    ref, scale, mode, g.hide = [], {}, "", set()
    obj = None
    for line in open(path, encoding="utf-8", errors="replace"):
        w = line.split()
        if not w or w[0].startswith("#"):
            continue
        if w[0] == "obj_file":
            obj = w[1]
        elif w[0] in ("x_scale", "y_scale", "z_scale"):
            scale[w[0][0]] = (int(w[1]), int(w[2]), float(w[3]))
        elif w[0] in ("verts", "delete_verts"):
            mode = w[0]
        elif mode == "verts" and re.fullmatch(r"\d+", w[0]):
            ref.append([float(x) for x in w])
        elif mode == "delete_verts" and re.match(r"[\d-]", w[0]):
            k = 0
            while k < len(w):
                a = int(w[k])
                if k + 2 < len(w) and w[k + 1] == "-":
                    g.hide.update(range(a, int(w[k + 2]) + 1))
                    k += 3
                else:
                    g.hide.add(a)
                    k += 1
        elif mode and w[0] != "material":   # some files name the material between "verts" and the list
            mode = ""
    s = np.ones(3)
    for i, ax in enumerate("xyz"):
        if ax in scale:
            a, b, d = scale[ax]
            s[i] = abs(body[a][i] - body[b][i]) / (d * 0.1)
    v = np.empty((len(ref), 3))
    for i, r in enumerate(ref):
        if len(r) == 1:
            v[i] = body[int(r[0])]
        else:
            v[i] = r[3] * body[int(r[0])] + r[4] * body[int(r[1])] + r[5] * body[int(r[2])] + np.array(r[6:9]) * 0.1 * s
    g.v, g.faces, uv, uvi = v, [], [], []
    for line in open(os.path.join(os.path.dirname(path), obj), errors="replace"):
        if line.startswith("vt "):
            uv.append([float(x) for x in line.split()[1:3]])
        elif line.startswith("f "):
            t = [x.split("/") for x in line.split()[1:]]
            g.faces.append(np.array([int(x[0]) - 1 for x in t]))
            uvi += [int(x[1]) - 1 for x in t]
    g.uv, g.uvi = np.array(uv), np.array(uvi)
    return g
