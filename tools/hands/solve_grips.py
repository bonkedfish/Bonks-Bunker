# solve_grips - D-213: fits both hands onto every weapon mesh and writes data/weapons/hand_grips.json ("grips").
# Starts from grip_guesses.json (where the palm sits, which way the fingers point, trigger and thumb points), then a
# least-squares fit moves the palm a little and curls the fingers so pads touch the metal and nothing cuts into it
# (distance field of the weapon; the left hand also sees the finished right hand). Thumbs are fitted last.
# Usage: python3 solve_grips.py <arms dir from dump_arms.gd> <project dir> <preview dir> [weapon id ...]
# Depends on: hand_rig.py, numpy, scipy, Pillow.
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy.optimize import least_squares

from hand_rig import FINGERS, VIEWS, Field, Hand, draw, euler, load_glb, to_euler

FIT = 0.108     # palm length every first-person body is scaled to (hand_grips.json fp.palm_m)
LIM = {"f": ([-20, 0, 0, -10], [90, 100, 65, 10]), "t": ([-35, -25, -15, -45, -40], [45, 55, 70, 45, 40])}
PRESS = 0.0015  # flesh gives this much


def frame(y, z):  # knuckle direction, palm normal
    y = np.array(y, float) / np.linalg.norm(y)
    z = np.array(z, float) - y * np.dot(y, z)
    z /= np.linalg.norm(z)
    return np.stack([np.cross(y, z), y, z], 1)


class Solver:
    def __init__(self, h):
        self.h = h
        self.sel = np.where(h.is_hand)[0]
        d = h.dom[self.sel]
        self.fi = np.full(len(d), -1)  # -1 palm, 0..4 finger
        self.seg = np.zeros(len(d), int)
        for f in range(5):
            for j in range(3):
                m = d == h.fin[f][j]
                self.fi[m], self.seg[m] = f, j
        zs = np.array([h.rest[b][:3, 2] for b in d])
        self.pal = (h.norm[self.sel] * zs).sum(1) > 0.35
        self.pads = {}
        for f in range(5):
            t = np.where((self.fi == f) & (self.seg == 2) & self.pal)[0]
            y = h.verts[self.sel][t] @ h.rest[h.fin[f][2]][:3, 1]
            self.pads[f] = t[(y > np.quantile(y, 0.25)) & (y < np.quantile(y, 0.8))]
        self.fore = np.where(~h.is_hand & (h.verts[:, 1] < -0.08))[0][::3]  # wrist and forearm: only kept out of the stock
        web = (h.rest[h.fin[0][1]][:3, 3] + h.rest[h.fin[1][0]][:3, 3]) / 2  # the skin between thumb and index
        dw = np.linalg.norm(h.verts[self.sel] - web, axis=1) + np.where(self.fi < 0, 0, 1)
        self.web = np.argsort(dw)[:12]
        self.palm_w = np.where((self.fi < 0) & self.pal & (h.verts[self.sel][:, 1] > -0.03), 1.0, 0.0)

    def place(self, g, sel=None):
        return self.h.skin(g["curl"], sel) @ euler(g["rot"]).T + np.array(g["at"])

    def fit(self, g, field, cfg, side):
        g = json.loads(json.dumps(g))
        trig, web = cfg.get("trigger"), cfg.get("web")
        base_at, base_rot = np.array(g["at"], float), euler(g["rot"])
        order = [f for f in range(1, 5)]
        x0 = np.concatenate([np.zeros(6)] + [np.array(g["curl"][FINGERS[f]], float) / 30 for f in order])
        lo = np.concatenate([-np.full(3, cfg.get("move", 2.5)), -np.full(3, cfg.get("turn", 25) / 10)] + [np.array(LIM["f"][0]) / 30] * 4)
        hi = np.concatenate([np.full(3, cfg.get("move", 2.5)), np.full(3, cfg.get("turn", 25) / 10)] + [np.array(LIM["f"][1]) / 30] * 4)
        guess = x0.copy()
        free = cfg.get("free", [])  # fingers that only avoid the weapon

        def unpack(x):
            c = dict(g["curl"])
            for k, f in enumerate(order):
                c[FINGERS[f]] = list(x[6 + 4 * k:10 + 4 * k] * 30)
            return {"at": list(base_at + x[:3] * 0.01), "rot": list(to_euler(euler(x[3:6] * 10) @ base_rot)), "curl": c}
        cw = np.where(self.pal, 1.0, 0.0) * np.where(self.fi > 0, np.where(self.seg == 2, 1.6, 1.0), 0.0) + self.palm_w * cfg.get("palm_w", 0.7)
        cw[self.fi == 0] = 0
        for f in range(1, 5):
            if FINGERS[f] in free or (f == 1 and trig):
                cw[self.fi == f] = 0
        body = self.fi != 0
        thumb_w = np.where(body, 1.0, 0.25)

        def res(x):
            q = unpack(x)
            p = self.place(q, self.sel)
            d = field.at(p)
            r = [np.minimum(d + PRESS, 0) * 500 * thumb_w, np.sqrt(cw) * np.maximum(d, 0) / (1 + np.maximum(d, 0) / 0.012) * 45]
            pip, dip = x[7::4][:4] * 30, x[8::4][:4] * 30
            r += [(dip - 0.62 * pip) * 0.02, (x[6:] - guess[6:]) * 0.12, x[:3] * 0.25, x[3:6] * 0.25, x[9::4] * 0.8]
            m = x[6::4]
            r += [np.diff(m[1:]) * 0.5, np.diff(pip[1:]) / 30 * 0.5]  # neighbours bend alike
            if "top" in cfg:  # fingertips stay under the sight line
                r.append(np.maximum(p[self.fi > 0][:, 1] - cfg["top"], 0) * 300)
            if trig:
                r.append((p[self.pads[1]].mean(0) - np.array(trig)) * 350)
            r.append(np.minimum(field.at(self.place(q, self.fore)), 0) * 250)
            if web:
                r.append((p[self.web].mean(0) - np.array(web)) * cfg.get("web_w", 120))
            return np.concatenate(r)
        s = least_squares(res, np.clip(x0, lo + 1e-3, hi - 1e-3), bounds=(lo, hi), diff_step=2e-3, max_nfev=45)
        return unpack(s.x), s.cost

    def fit_thumb(self, g, field, cfg):
        g = json.loads(json.dumps(g))
        x0 = np.array(g["curl"]["thumb"], float) / 30
        lo, hi = np.array(LIM["t"][0]) / 30, np.array(LIM["t"][1]) / 30
        tgt = np.array(cfg["thumb"])
        t = np.where(self.fi == 0)[0]
        w = np.sqrt(np.where(self.pal[t], np.where(self.seg[t] == 2, 1.5, 0.6), 0))
        pads = self.pads[0]
        best = None
        for start in ([0, 0, 0, 0, 0], [20, 10, 10, 20, 0], [20, 10, 10, -20, 0], [-15, 10, 10, 20, 0], [-15, 0, 0, -20, 0]):
            def res(x):
                q = dict(g, curl=dict(g["curl"], thumb=list(x * 30)))
                p = self.place(q, self.sel)
                d = field.at(p[t])
                e = p[pads].mean(0) - tgt
                return np.concatenate([np.minimum(d + PRESS, 0) * 500, w * np.maximum(d, 0) / (1 + np.maximum(d, 0) / 0.012) * 40,
                                       e * cfg.get("thumb_w", 60), x * 0.25, [max(0, 0.3 - x[1]) * 2, max(0, 0.35 - x[2]) * 2]])
            s = least_squares(res, np.clip(x0 * 0.3 + np.array(start) / 30, lo + 1e-3, hi - 1e-3), bounds=(lo, hi), diff_step=2e-3, max_nfev=30)
            if best is None or s.cost < best.cost:
                best = s
        g["curl"]["thumb"] = list(best.x * 30)
        return g, best.cost

    def report(self, g, field):
        p = self.place(g, self.sel)
        d = field.at(p)
        pads = {FINGERS[f][:2]: round(float(d[self.pads[f]].min()) * 1000, 1) for f in range(5)}
        return "deepest %.1f mm, %d verts > 3 mm in, palm gap %.1f mm, pads %s" % (-d.min() * 1000, (d < -0.003).sum(),
            np.median(np.maximum(d[self.palm_w > 0], 0)) * 1000, pads)


def under(c, v, t):  # "under_z": the palm below a handguard there, the thumb along its left side
    p = v[(np.abs(v[:, 2] - c["under_z"]) < c.get("span", 0.09)) & (np.abs(v[:, 0]) < 0.03)]
    if "y" in c:
        p = p[(p[:, 1] > c["y"][0]) & (p[:, 1] < c["y"][1])]
    lo, hi, x = p[:, 1].min(), p[:, 1].max(), p[:, 0].min()
    print("   under: y %.3f .. %.3f, left side %.3f" % (lo, hi, x))
    c = dict(c)
    c.setdefault("at", [-0.008, lo - 0.02, c["under_z"]])
    c.setdefault("fingers", [0.62, 0.12, -0.77])
    c.setdefault("palm", [0.25, 1.0, 0.0])
    c.setdefault("thumb", [x - 0.007, lo + min(0.34 * (hi - lo), 0.02), c["under_z"] - 0.078])  # along the side
    c.setdefault("thumb_w", 110)
    c.setdefault("top", hi - 0.014)
    return c


def disc():  # a golf disc: flight plate on top, hollow under it, rim 16 mm wide (scripts/discgolf/disc_mesh.gd)
    prof = np.array([[0, .008], [.09, .0075], [.1, .006], [.1055, .0], [.1, -.006], [.095, -.008], [.0895, -.007], [.0895, .001], [0, .001]])
    a = np.linspace(0, 2 * np.pi, 97)
    v = np.stack([np.outer(np.cos(a), prof[:, 0]), np.tile(prof[:, 1], (97, 1)), np.outer(np.sin(a), prof[:, 0])], -1).reshape(-1, 3)
    t, n = [], len(prof)
    for i in range(96):
        for j in range(n - 1):
            q = i * n + j
            t += [[q, q + 1, q + n], [q + 1, q + n + 1, q + n]]
    return v, np.array(t)


def main():
    arms, proj, prev = sys.argv[1:4]
    os.makedirs(prev, exist_ok=True)
    guesses = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "grip_guesses.json")))
    ids = sys.argv[4:] or list(guesses["weapons"])
    out_path = os.path.join(proj, "data/weapons/hand_grips.json")
    out = json.load(open(out_path)) if os.path.exists(out_path) else {"grips": {}}
    hands = {s: Hand(os.path.join(arms, "male_avg_work.json"), s, FIT) for s in "rl"}
    sol = {s: Solver(hands[s]) for s in "rl"}
    for wid in ids:
        cfg = guesses["weapons"][wid]
        v, t = disc() if wid.startswith("disc") else load_glb(os.path.join(proj, "assets/weapons/real", wid + ".glb"))
        parts, draws, res = [(v, t)], [(v, t if len(t) < 25000 else t[::3], [0.62, 0.66, 0.72])], {}   # D-219 a big mesh: every third triangle in the picture
        for side, key in (("r", "right"), ("l", "left")):
            if key not in cfg:
                continue
            c = under(cfg[key], v, t) if "under_z" in cfg[key] else cfg[key]
            if "mirror" in c:  # a round handle: the other hand's grip mirrored, moved back by this much
                r = res["right"]
                m = euler(r["rot"]) * np.array([[1], [-1], [-1]]) * -1.0
                m[:, 0] *= -1
                res[key] = {"at": [-r["at"][0], r["at"][1], round(r["at"][2] + c["mirror"], 4)],
                            "rot": [round(float(q), 1) for q in to_euler(m)],
                            "curl": {f: r["curl"][f][:3] + [-q for q in r["curl"][f][3:]] for f in FINGERS}}
                draws.append((sol[side].place(res[key]), hands[side].tris, [0.55, 0.75, 0.5]))
                continue
            at = np.array(c["at"], float)
            fld = Field(parts, at - 0.14, at + 0.14, filled=0 if wid.startswith("disc") else 1)
            curl = {f: list(c.get("curl", {}).get(f, guesses["curl"][f])) for f in FINGERS}
            g = {"at": list(at), "rot": list(to_euler(frame(c["fingers"], c["palm"]))), "curl": curl}
            g, cost = sol[side].fit(g, fld, c, side)
            hv = sol[side].place(g)
            hand_t = hands[side].tris
            no_thumb = ~np.isin(hands[side].dom[hand_t], hands[side].fin[0]).any(1) & hands[side].is_hand[hand_t].all(1)
            fingers = no_thumb & np.isin(hands[side].dom[hand_t], sum(hands[side].fin[1:], [])).any(1)
            fld2 = Field(parts + [(hv, hand_t[fingers])], at - 0.14, at + 0.14, filled=0 if wid.startswith("disc") else 1)
            g, tc = sol[side].fit_thumb(g, fld2, c)
            print(wid, key, "cost %.2f thumb %.2f" % (cost, tc), sol[side].report(g, fld))
            hv = sol[side].place(g)
            parts.append((hv, hand_t[hands[side].is_hand[hand_t].all(1)]))
            draws.append((hv, hand_t, [0.85, 0.6, 0.48] if side == "r" else [0.55, 0.75, 0.5]))
            res[key] = {"at": [round(float(q), 4) for q in g["at"]], "rot": [round(float(q), 1) for q in g["rot"]],
                        "curl": {f: [round(float(q), 1) for q in g["curl"][f]] for f in FINGERS}}
        out["grips"][wid] = res
        write(out, out_path)
        rows = []
        for key in res:
            c = np.array(res[key]["at"])
            rows.append(np.concatenate([draw(draws, VIEWS[k], c, 0.26, 340) for k in ("right", "left", "top", "front", "eye")], 1))
        Image.fromarray(np.concatenate(rows, 0)).save(os.path.join(prev, wid + ".png"))
        json.dump(out, open(out_path, "w"), indent=None)
    write(out, out_path)


def write(d, path):  # one grip per line
    lines = ["{"]
    keys = [k for k in d if k != "grips"]
    for k in keys:
        lines.append("\t%s: %s," % (json.dumps(k), json.dumps(d[k])))
    lines.append('\t"grips": {')
    for i, (w, g) in enumerate(d["grips"].items()):
        lines.append("\t\t%s: {" % json.dumps(w))
        lines.append(",\n".join("\t\t\t%s: %s" % (json.dumps(s), json.dumps(q)) for s, q in g.items()))
        lines.append("\t\t}" + ("," if i < len(d["grips"]) - 1 else ""))
    lines += ["\t}", "}"]
    open(path, "w").write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
