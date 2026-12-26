# grow_trees - D-219: grows every tree, bush, dead tree, fallen trunk, stump and branch of data/art/tree_shapes.json as a real branching
# plant (space colonisation: twigs grow towards free light inside the species' crown shape, thickness follows from what
# a limb carries) and writes the meshes for tools/trees/build_trees.tscn to a work file (default /tmp/grown_trees).
# Height 1, trunk base at the origin (bushes the same, fallen things in metres lying along X); so the instance scale = height.
# Two meshes a plant: near (all limbs, single twig cards) and mid (big limbs, fewer and bigger cards on the same limbs).
# Vertex: position, normal, tangent, colour (tint x own shade, a = phase of the leaf flutter), uv, uv2 = (kind, flex): kind 0-3 = bark
# layer, 8 = leaf card (uv in the card atlas), 9 = dead twig card; flex 0..1 = how much the wind bends it.
# Also "shape" (trunk / limbs / blobs, D-091) for trunk colliders and disc golf.
# Usage: python3 grow_trees.py <project dir> [out file] [only id,...]   Depends on: numpy, scipy.
import json
import struct
import sys
import zlib

import numpy as np
from scipy.spatial import cKDTree

UP = np.array([0., 1, 0])


def norm(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


# --- crown: how wide (radius in heights) at height y ---
def crown_r(sp, y):
    b, t = sp["crown"]           # lowest and highest leaf
    k = np.clip((y - b) / (t - b), 0, 1)
    w = sp["width"]
    form = sp["form"]
    if form == "round":
        return w * np.sqrt(np.maximum(1 - (2 * k - .85) ** 2 / 1.33, 0)) 
    if form == "vase":           # narrow below, widest at three quarters
        return w * np.interp(k, [0, .2, .5, .75, .92, 1], [.42, .74, .97, 1, .74, .2])
    if form == "tall":
        return w * np.interp(k, [0, .15, .4, .7, .9, 1], [.6, .95, 1, .88, .6, .15])
    if form == "cone":
        return w * np.interp(k, [0, .06, .2, 1], [.75, .98, .92, .02])
    if form == "column":
        return w * np.interp(k, [0, .12, .45, .8, 1], [.65, 1, .95, .6, .06])
    if form == "bush":
        return w * np.interp(k, [0, .25, .6, .85, 1], [.7, .95, 1, .75, .2])
    raise KeyError(form)


class Plant:
    def __init__(self, sp, seed):
        self.sp = sp
        self.rng = np.random.default_rng(seed)
        self.pos, self.par = [], []

    def grow(self):
        sp, rng = self.sp, self.rng
        b, t = sp["crown"]
        # free light: points in the crown, more of them near its skin, with lobes and holes so that no two outlines match
        n = sp.get("points", 700)
        lobes = norm(rng.normal(0, 1, (sp.get("lobes", 9), 3))) * np.array([1, .7, 1]); lr = rng.uniform(sp.get("deep", .5), 1.0, len(lobes))
        off = rng.normal(0, .085, 2) * sp["width"] / .35
        pts = []
        while len(pts) < n:
            y = rng.uniform(b, t); r = crown_r(sp, y)
            a = rng.uniform(0, 2 * np.pi); q = np.sqrt(rng.uniform(sp.get("hollow", .12), 1))
            p = np.array([np.cos(a) * r * q, y, np.sin(a) * r * q])
            d = norm(p - np.array([0, (b + t) / 2, 0]))
            near = lobes @ d; i = np.argmax(near)
            if q > lr[i] + .28 * max(near[i] - .75, 0) or rng.random() < (.5 if near[i] < .62 else 0):
                continue
            p[[0, 2]] += off * (y - b) / (t - b)
            pts.append(p)
        pts = np.array(pts)
        step = sp.get("step", .022)
        # the trunk (or stems) up to the crown
        stems = sp.get("stems", 1)
        tips = []
        for s in range(stems):
            a = 2 * np.pi * (s + rng.uniform(-.25, .25)) / max(stems, 1)
            p = np.array([0., 0, 0]) if stems == 1 else np.array([np.cos(a), 0, np.sin(a)]) * sp.get("foot", .08) * rng.uniform(.4, 1)
            d = norm(UP + (rng.normal(0, .035, 3) if stems == 1 else np.array([np.cos(a), 0, np.sin(a)]) * rng.uniform(.2, .7)) * np.array([1, 0, 1]))
            self.pos.append(p); self.par.append(-1); last = len(self.pos) - 1
            top = sp["leader"] if stems == 1 else rng.uniform(.25, .5)
            wob = rng.normal(0, 1, 2)
            while self.pos[last][1] < top:
                d = norm(d + np.r_[rng.normal(0, .035), 0, rng.normal(0, .035)] - np.array([self.pos[last][0], 0, self.pos[last][2]]) * (.25 if stems == 1 else 0))
                self.pos.append(self.pos[last] + d * step); self.par.append(last); last = len(self.pos) - 1
        reach, kill = sp.get("reach", 9) * step, sp.get("kill", 2.0) * step
        gx, straight = sp.get("rise", 0.12), sp.get("straight", .35)
        allow = [p[1] > sp.get("first", b * .8) for p in self.pos]     # only the trunk above the first fork branches
        kids = [0] * len(self.pos)
        for p in self.par:
            if p >= 0:
                kids[p] += 1
        alive = np.ones(len(pts), bool)
        idle = 0
        for it in range(120):
            if not alive.any() or len(self.pos) > sp.get("max_nodes", 2600):
                break
            P = np.array(self.pos); ok = np.flatnonzero(np.array(allow) & (np.array(kids) < 3))
            d, i = cKDTree(P[ok]).query(pts[alive])
            i = ok[i]
            use = d < (reach if it > 6 else 99)
            if not use.any():
                break
            A = pts[alive][use]; i = i[use]
            dirs = np.zeros_like(P); np.add.at(dirs, i, norm(A - P[i]))
            grew = 0
            for k in np.unique(i):
                back = norm(P[k] - P[self.par[k]]) if self.par[k] >= 0 else UP
                v = norm(norm(dirs[k]) + back * straight + UP * gx + rng.normal(0, .09, 3))
                q = P[k] + v * step
                if kids[k] and idle < 2 and any(np.linalg.norm(self.pos[c] - q) < step * .55 for c in self.childs(k)):
                    continue
                self.pos.append(q); self.par.append(int(k)); allow.append(True); kids.append(0); kids[k] += 1; grew += 1
                self.ch.setdefault(int(k), []).append(len(self.pos) - 1)
            P = np.array(self.pos)
            d, _ = cKDTree(P[-max(grew, 1):]).query(pts)
            alive &= d > kill
            idle = 0 if grew else idle + 1
            if idle > 6:
                break
        self.finish()

    ch = None

    def childs(self, k):
        return self.ch.get(int(k), [])

    # conifers: a leader with whorls of limbs, each limb with side twigs
    def whorls(self):
        sp, rng = self.sp, self.rng
        step = .03; last = -1; p = np.zeros(3)
        for i in range(int(.99 / step)):
            self.pos.append(p.copy()); self.par.append(last); last = i
            p = p + norm(UP + np.r_[rng.normal(0, .02), 0, rng.normal(0, .02)]) * step
        trunk = len(self.pos); b, t = sp["crown"]
        y = b; turn = 0.
        while y < t - .02:
            r = crown_r(sp, y); m = max(3, int(sp["ring"] * (.6 + .4 * r / sp["width"])))
            for k in range(m):
                if rng.random() < sp.get("gaps", .08):
                    continue
                a = turn + 2 * np.pi * (k + rng.uniform(-.3, .3)) / m
                l = r * rng.uniform(.72, 1.1); n = max(2, int(l / .03))
                lift = np.interp((y - b) / (t - b), [0, 1], sp["lift"]) + rng.normal(0, .08)
                d = norm(np.array([np.cos(a), lift, np.sin(a)])); q0 = min(int((y + rng.uniform(-.012, .012)) / step), trunk - 1); q0 = max(q0, 0)
                prev = q0; pp = self.pos[q0]; pp = pp + np.array([0, y - pp[1], 0])
                for j in range(n):
                    pp = pp + d * l / n; d = norm(d + np.array([0, sp.get("curl", .03), 0]))
                    self.pos.append(pp.copy()); self.par.append(prev); prev = len(self.pos) - 1
            turn += 1.1; y += sp["whorl"] * rng.uniform(.8, 1.2) * (1 - .5 * (y - b) / (t - b))
        self.finish()

    def finish(self):
        sp = self.sp
        P = self.P = np.array(self.pos)
        sag = sp.get("sag", .07)     # outer limbs hang under their own leaves, the low ones most
        rho = np.hypot(P[:, 0], P[:, 2]) / sp["width"]; P[:, 1] = np.maximum(P[:, 1] - sag * rho ** 2 * np.interp(P[:, 1], [0, .5, 1], [1.5, 1.1, .4]) * np.interp(P[:, 1], [.03, .25], [0, 1]), np.minimum(P[:, 1], .02))
        par = self.par = np.array(self.par); N = len(P)
        order = range(N - 1, -1, -1)
        r = np.zeros(N); kids = [[] for _ in range(N)]
        for i in range(N):
            if par[i] >= 0:
                kids[par[i]].append(i)
        e = sp.get("pipe", 2.35)
        for i in order:              # children always come after their parent
            r[i] = (sum(r[c] ** e for c in kids[i]) ** (1 / e)) if kids[i] else 1.0
            r[i] = max(r[i], 1.0)
        base = r[0] if sp.get("stems", 1) == 1 else r.max()
        r = (r / base) ** sp.get("taper", 1.0) * sp["trunk"]
        self.r = np.maximum(r, sp["trunk"] * .012); self.kids = kids
        far = np.zeros(N)            # way to the furthest tip: flex and "is this a tip"
        for i in order:
            for c in kids[i]:
                far[i] = max(far[i], far[c] + np.linalg.norm(P[c] - P[i]))
        self.far = far
        dep = np.zeros(N)
        for i in range(N):
            if par[i] >= 0:
                dep[i] = dep[par[i]] + (np.linalg.norm(P[i] - P[par[i]]) if self.r[i] < self.sp["trunk"] * .6 else 0)
        self.flex = np.clip(dep / .45, 0, 1)
        # dead limbs: some whole branches carry no leaves
        rng = self.rng; self.dead = np.full(N, bool(sp.get("bare", False))); self.cut = np.zeros(N, bool)
        size = np.zeros(N, int)
        for i in order:
            size[i] = 1 + sum(size[c] for c in kids[i])
        cand = [i for i in range(N) if .015 * N < size[i] < .09 * N and par[i] >= 0 and size[par[i]] > size[i] * 1.6]
        rng.shuffle(cand)
        for i in cand[:int(rng.integers(*sp.get("dead_limbs", [1, 4])))] if not sp.get("bare") else []:
            for j in self.sub(i):
                self.dead[j] = True
        if sp.get("bare"):           # a dead tree has lost much of its fine wood, a big limb or two broke off
            for i in cand[:int(len(cand) * sp.get("broken", .35))]:
                for j in self.sub(i)[2:]:
                    self.cut[j] = True

    def sub(self, i):
        out = [i]
        for k in out:
            out += self.kids[k]
        return out

    # limbs as chains: from a fork along the thickest child
    def chains(self):
        out = []
        roots = [i for i in range(len(self.P)) if self.par[i] < 0]
        st = [(i, None) for i in roots]
        while st:
            i, frm = st.pop()
            c = [i] if frm is None else [frm, i]
            while True:
                k = [x for x in self.kids[c[-1]] if not self.cut[x]]
                if not k:
                    break
                k.sort(key=lambda x: -self.r[x])
                st += [(x, c[-1]) for x in k[1:]]
                c.append(k[0])
            out.append((c, frm is None))
        return out


class Mesh:
    def __init__(self):
        self.v = {k: [] for k in ("p", "n", "t", "c", "uv", "k")}; self.i = []; self.count = 0

    def add(self, p, n, t, c, uv, k, idx):
        m = len(p)
        for key, val, w in (("p", p, 3), ("n", n, 3), ("t", t, 4), ("c", c, 4), ("uv", uv, 2), ("k", k, 2)):
            self.v[key].append(np.broadcast_to(np.asarray(val, np.float32), (m, w)))
        self.i.append(np.asarray(idx, np.uint32) + self.count); self.count += m

    def pack(self):
        a = {k: np.concatenate(v).astype("<f4") for k, v in self.v.items()}; i = np.concatenate(self.i).astype("<u4")
        return a, i


# a tube along points with own radii; v runs in metres / 1.2 (height_m = what one unit stands for)
def tube(m, P, R, sides, col, layer, flex, hm, flare=0., rough=0., rng=None, cap=False, phase=0.):
    n = len(P); T = np.gradient(P, axis=0) if n > 1 else np.array([UP]); T = norm(T)
    ref = np.array([0., 0, 1]) if abs(T[0][2]) < .9 else np.array([1., 0, 0])
    u = norm(ref - T[0] * (ref @ T[0])); ps, ns, ts, uvs, cs = [], [], [], [], []
    wraps = max(1, round(2 * np.pi * R[0] * hm / 1.3))
    along = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))] * hm / 1.3
    bump = rng.normal(0, rough, sides) if rng is not None and rough else np.zeros(sides)
    an = 2 * np.pi * np.arange(sides + 1) / sides
    for j in range(n):
        u = norm(u - T[j] * (u @ T[j])); w = np.cross(T[j], u)
        dirs = np.outer(np.cos(an), u) + np.outer(np.sin(an), w)
        rr = R[j] * (1 + bump[np.arange(sides + 1) % sides])
        if flare:                    # root flare: ribs that widen at the ground
            h = P[j][1]; k = np.exp(-max(h, 0) / (R[0] * 1.5)); rr = rr * (1 + flare * k * (.45 + .55 * np.maximum(np.cos(an * 5 + phase), 0) ** 1.5))
        ps.append(P[j] + dirs * rr[:, None]); ns.append(dirs); ts.append(np.c_[np.cross(dirs, T[j]) * -1, np.ones(sides + 1)])
        uvs.append(np.c_[an / (2 * np.pi) * wraps, np.full(sides + 1, -along[j])]); cs.append(np.full((sides + 1), 1.))
    ps = np.concatenate(ps); idx = []
    for j in range(n - 1):
        a = j * (sides + 1) + np.arange(sides); b = a + sides + 1
        idx.append(np.stack([a, b, a + 1, a + 1, b, b + 1], 1))
    k = np.c_[np.full(len(ps), layer), np.repeat(flex, sides + 1)]
    c = np.concatenate([np.tile(np.r_[col, phase % 1], (len(ps), 1))]); 
    m.add(ps, np.concatenate(ns), np.concatenate(ts), c, np.concatenate(uvs), k, np.concatenate(idx).ravel())


GRID = 4


def card(m, base, up, right, l, w, tile, nrm, col, flex, phase, cup=0., kind=8):
    x, y = tile; e = .004
    hw = right * w / 2; face = np.cross(right, up)
    if cup:                          # bent along its length: 6 corners instead of 4, no flat boards
        mid = base + up * l * .55 + face * cup * l
        p = np.array([base - hw, base + hw, mid + hw, mid - hw, base + up * l + hw, base + up * l - hw])
        vs = [1, 1, .45, .45, 0, 0]; us = [0, 1, 1, 0, 1, 0]; idx = [0, 2, 1, 0, 3, 2, 3, 4, 2, 3, 5, 4]
    else:
        p = np.array([base - hw, base + hw, base + up * l + hw, base + up * l - hw])
        vs = [1, 1, 0, 0]; us = [0, 1, 1, 0]; idx = [0, 2, 1, 0, 3, 2]
    uv = np.c_[[(x + e + (1 - 2 * e) * a) / GRID for a in us], [(y + e + (1 - 2 * e) * a) / GRID for a in vs]]
    n = norm(nrm(p) + face * .0)
    fl = np.where(np.array(vs) < 1, flex, flex * .85)
    m.add(p, n, np.r_[right, 1.], np.r_[col, phase], uv, np.c_[np.full(len(p), kind), fl], idx)


def build(sp, seed, meta):
    pl = Plant(sp, seed); pl.ch = {}
    (pl.whorls if sp.get("grow") == "whorls" else pl.grow)()
    rng = pl.rng; P, R = pl.P, pl.r
    hm = sp["mean_h"]; tint = np.array(sp["leaf"], float); tint = (tint * .8 + (tint @ [.3, .59, .11]) * np.array([.24, .2, .14])) * 2 * rng.uniform(.9, 1.1); bark = np.array(sp["bark_tint"], float)
    near, mid = Mesh(), Mesh(); tr = sp["trunk"]
    ch = pl.chains()
    deadc = np.array([.72, .69, .65])
    for c, first in ch:
        c = np.array(c)
        r = R[c].copy()
        if len(c) > 1 and pl.par[c[1]] == c[0] and r[0] > r[1] * 1.6:
            r[0] = r[1] * 1.25       # a side limb starts at its own thickness
        dead = pl.dead[c[-1]]
        pts = P[c].copy(); pts[1:-1] = pts[1:-1] * .5 + (pts[:-2] + pts[2:]) * .25
        if first:
            pts[0][1] -= .012
        if pl.cut.any() and not pl.kids[c[-1]] == [] and len(c) > 2:
            pts[-1] += rng.normal(0, .01, 3)
        for m, small, tol in ((near, tr * sp.get("fine", .085), .0025), (mid, tr * sp.get("fine_mid", .24), .008)):
            keep = r >= small if r[0] >= small else np.zeros(len(c), bool)
            n = int(keep.sum())
            if n < 2 and not (len(c) > 1 and r[0] >= small):
                continue
            n = max(n, 2) if n < len(c) else n
            n = min(n + 1, len(c)); ps, rs, fs = pts[:n], r[:n].copy(), pl.flex[c[:n]]
            sel = [0]; # leave out points that lie on the line
            for j in range(1, n - 1):
                a, b2 = ps[sel[-1]], ps[j + 1]; ab = b2 - a; q = a + ab * np.clip((ps[j] - a) @ ab / max(ab @ ab, 1e-9), 0, 1)
                if np.linalg.norm(ps[j] - q) > tol or np.linalg.norm(ps[j] - a) > .14 or (first and j < 3 and m is near):
                    sel.append(j)
            sel.append(n - 1)
            if not (dead and pl.cut.any()):
                rs[-1] *= .5
            rr = rs[0]; sides = (12 if first else 8 if rr > tr * .4 else 5 if rr > tr * .16 else 3) if m is near else (6 if first else 4 if rr > tr * .35 else 3)
            shade = rng.uniform(.86, 1.06)
            layer = 3 if dead and sp.get("bare") and (rng.random() < .75) else sp["bark"]
            tube(m, ps[sel], rs[sel], sides, (deadc if dead else bark) * shade, layer, fs[sel], hm,
                 flare=sp.get("flare", .8) if first and sp.get("stems", 1) == 1 else 0., rough=.05 if first else 0, rng=np.random.default_rng(seed), phase=seed * 1.7)
    # leaf cards where the wood is thin
    b, t = sp["crown"]; tiles = [meta["tiles"][x] for x in sp["cards"]]; dt = meta["tiles"]["dead"]
    lim = max(tr * sp.get("leaf_r", .16), R.min() * 1.7)
    spots = [i for i in range(len(P)) if pl.par[i] >= 0 and R[i] <= lim and not pl.cut[i] and (P[i][1] > b * .9)]
    live = [i for i in spots if not pl.dead[i]]; dead = [i for i in spots if pl.dead[i] and (pl.kids[i] == [] or rng.random() < .15)]
    cen = np.array([0, b + (t - b) * .45, 0])
    LP = P[live] if live else np.zeros((1, 3))
    tree = cKDTree(LP); want = sp["near_cards"]
    # crown parts: the cards' normals point away from the middle of their own part, so that light forms big soft clumps
    k = min(sp.get("clumps", 14), len(LP)); seeds = LP[rng.choice(len(LP), k, replace=False)]
    for _ in range(5):
        lab = np.argmin(((LP[:, None] - seeds[None]) ** 2).sum(2), 1)
        seeds = np.array([LP[lab == j].mean(0) if (lab == j).any() else seeds[j] for j in range(k)])
    dens = np.array([len(x) for x in tree.query_ball_point(LP, .09)]); dens = dens / max(dens.max(), 1)
    hang, size = sp.get("hang", 0.), sp["card"]

    def leaves(m, count, size, cup):
        if not live:
            return
        tips = [j for j, i in enumerate(live) if pl.kids[i] == []]
        pick = list(rng.permutation(tips))
        rest = list(rng.permutation(len(live)))
        pick = (pick + rest * 6)[:count] if count > len(pick) else pick[:count]
        for q in pick:
            i = live[q]; d = norm(P[i] - P[pl.par[i]]); c0 = seeds[lab[q]]
            out = norm(P[i] - cen); side = norm(rng.normal(0, 1, 3))
            y01 = (P[i][1] - b) / (t - b)
            if sp.get("grow") == "whorls":
                up = norm(d + side * .5 * np.array([1, .35, 1]) - UP * .1)
            else:
                up = norm(d * .6 + out * .3 + side * .95 + UP * .05)
            if hang:
                up = norm(np.array([d[0] * .22, -1, d[2] * .22]) * hang + up * (1 - hang))
            r0 = norm(np.cross(up, side))
            if sp.get("flat"):       # sprays lie flat and droop a little
                r0 = norm(np.cross(up, UP) + rng.normal(0, .35, 3)); r0 = norm(r0 - up * (r0 @ up))
            l = size * rng.choice([.62, .8, 1., 1.2]) * rng.uniform(.92, 1.08); w = l * sp.get("aspect", .92)
            if hang:
                l *= rng.uniform(1.2, 2.2); w = size * .9
                l = min(l, max((P[i][1] - rng.uniform(.05, .22)) / max(-up[1], .3), size * .6))
            base = P[i] - up * l * (.22 if not hang else .02)
            rel = np.linalg.norm((P[i] - cen) * np.array([1, .8, 1])) / max(crown_r(sp, P[i][1]), .05)
            ao = np.interp(min(rel, 1), [0, .55, 1], [.42, .72, 1.]) * np.interp(y01, [0, .35, 1], [.72, .88, 1.05])
            col = np.clip(tint * ao * rng.uniform(.86, 1.12) * np.array([rng.uniform(.93, 1.1), 1, rng.uniform(.9, 1.05)]), 0, 1)
            nf = lambda p, c0=c0: norm(norm(p - c0) * .75 + norm(p - cen) * .7 + UP * .28)
            card(m, base, up, r0, l, w, tiles[rng.integers(len(tiles))], nf, col, max(pl.flex[i], .35), rng.random(), cup=cup * rng.choice([-1, 0, 0, 1]))
    leaves(near, want, size, .09)
    leaves(mid, max(int(want * sp.get("mid_part", .3)), 8), size * sp.get("mid_grow", 1.62), 0.)
    for m, part, g in ((near, 1., 1.), (mid, .4, 1.4)):
        for i in dead:
            if rng.random() > part * sp.get("twigs", 1.):
                continue
            d = norm(P[i] - P[pl.par[i]]); s = norm(rng.normal(0, 1, 3)); l = size * rng.uniform(.8, 1.3) * g
            card(m, P[i] - d * .01, norm(d + s * .4), norm(np.cross(d, s)), l, l * .95, dt, lambda p: norm(p - cen), deadc * rng.uniform(.6, .9), max(pl.flex[i], .3), rng.random(), kind=9)
    # what colliders and discs feel
    fork = 0
    while pl.kids[fork] and len([x for x in pl.kids[fork] if R[x] > tr * .22]) == 1 and P[fork][1] < .6:
        fork = max(pl.kids[fork], key=lambda x: R[x])
    limbs = [[P[c[0]].tolist(), P[c[min(len(c) - 1, int(len(c) * .6) + 1)]].tolist(), float(R[c[1]] if len(c) > 1 else R[c[0]]), float(R[c[-1]])] for c, _ in ch if len(c) > 3 and R[c[1]] > tr * .12][:16]
    blobs = [[seeds[j].tolist(), float(np.sqrt(((LP[lab == j] - seeds[j]) ** 2).sum(1)).mean() + size * .3)] for j in range(k) if live and (lab == j).sum() > 2]
    # exactly one high
    top = max(np.concatenate(near.v["p"])[:, 1].max(), .3); f = 1.02 / top
    for m in (near, mid):
        m.v["p"] = [np.array(x * f) for x in m.v["p"]]
        for x in m.v["p"]:           # nothing hangs into the ground
            np.maximum(x[:, 1], -.012, out=x[:, 1])
    P = P * f; R = R * f; seeds = seeds * f
    for l in limbs:
        l[0], l[1], l[2], l[3] = [x * f for x in l[0]], [x * f for x in l[1]], l[2] * f, l[3] * f
    for q in blobs:
        q[0], q[1] = [x * f for x in q[0]], q[1] * f
    tr *= f
    shape = {"trunk": [[0, 0, 0], P[fork].tolist(), tr, float(max(R[fork], tr * .5))], "limbs": limbs, "blobs": blobs}
    return near, mid, shape


# --- lying and cut wood: sizes in metres, the ground at y 0 (they sink in a little) ---
def disc(m, c, ax, u, w, R, layer, col, broken, rng, sides):
    an = 2 * np.pi * np.arange(sides) / sides; rim = np.outer(np.cos(an), u) + np.outer(np.sin(an), w)
    out = broken * rng.uniform(-.2, 1, sides) if broken else np.zeros(sides)
    p = np.r_[[c + ax * (broken * .25 if broken else .004)], c + rim * R[:, None] + ax * out[:, None]]
    uv = np.r_[[[.5, .5]], .5 + np.c_[np.cos(an), np.sin(an)] * .48]
    n = norm(np.r_[[ax], ax + rim * .12]); i = np.arange(sides); k = np.stack([np.zeros(sides, int), 1 + i, 1 + (i + 1) % sides], 1).ravel()
    m.add(p, n, np.r_[u, 1.], np.r_[col, 0.], uv, [layer, 0.], k)


def wood(sp, seed, v):
    rng = np.random.default_rng(seed); near, mid = Mesh(), Mesh(); col = np.array(sp["leafs"][v % len(sp["leafs"])]); lay = sp["barks"][v % len(sp["barks"])]
    what = sp["wood"]; shape = {"trunk": [[0, 0, 0], [0, .5, 0], .4, .4], "limbs": [], "blobs": []}
    for m, sides, seg in ((near, 18, 9), (mid, 8, 3)):
        r = np.random.default_rng(seed)
        ribs = r.uniform(.5, 1.25, 7); turn = r.uniform(0, 6.28); H = [.42, .75, .3, 1.15][v % 4]; r0 = [.4, .36, .46, .3][v % 4]
        if what == "stump":
            P = []; top_r = None; ys = np.r_[-.12, np.geomspace(.02, H, seg)]
            an = 2 * np.pi * np.arange(sides + 1) / sides
            lobe = np.interp((an + turn) % (2 * np.pi) / (2 * np.pi) * 7, np.arange(8), np.r_[ribs, ribs[0]]) * np.maximum(np.cos((an + turn) * 3.5), 0) ** 1.4
            lobe[-1] = lobe[0]; wob = .04 * np.cos(an * 3 + turn) + .03 * np.cos(an * 5)
            ps, ns, uv, ts = [], [], [], []
            for y in ys:
                rr = r0 * (1 + wob + 1.05 * np.exp(-max(y, -.02) / .13) * lobe + .16 * np.exp(-max(y, 0) / .3))
                rim = np.c_[np.cos(an), np.zeros(sides + 1), np.sin(an)]; y2 = y
                if v % 4 in (1, 3) and y == ys[-1]:
                    y2 = y + r.uniform(-.18, .22, sides + 1); y2[-1] = y2[0]
                ps.append(np.c_[rim[:, 0] * rr, np.broadcast_to(y2, sides + 1), rim[:, 2] * rr]); ns.append(norm(rim + UP * .5 * np.exp(-max(y, 0) / .15)))
                uv.append(np.c_[an / 6.283 * 2, np.full(sides + 1, -y / 1.3)]); ts.append(np.c_[-np.sin(an), np.zeros(sides + 1), np.cos(an), np.ones(sides + 1)])
            idx = []
            for j in range(len(ys) - 1):
                a = j * (sides + 1) + np.arange(sides); b = a + sides + 1; idx.append(np.stack([a, a + 1, b, a + 1, b + 1, b], 1))
            m.add(np.concatenate(ps), np.concatenate(ns), np.concatenate(ts), np.r_[col, 0.], np.concatenate(uv), [lay, 0.], np.concatenate(idx).ravel()[::-1])
            top = ps[-1][:-1]; c = np.array([0, H - (.12 if v % 4 in (1, 3) else -.006), 0]); q = np.r_[[c], top]
            cu = np.r_[[[.5, .5]], .5 + np.c_[np.cos(an[:-1]), np.sin(an[:-1])] * .485]; i = np.arange(sides)
            m.add(q, norm(np.r_[[UP], UP + top * [.2, 0, .2]]), [1, 0, 0, 1.], np.r_[np.ones(3) * .95, 0.], cu, [5 if v % 4 in (1, 3) else 4, 0.], np.stack([np.zeros(sides, int), 1 + (i + 1) % sides, 1 + i], 1).ravel())
        elif what == "trunk":        # 4 m along X, as its box collider
            n = seg + 2; x = np.linspace(-2.05, 2.05, n); R = np.interp(x, [-2.05, -1.4, 2.05], [.44, .36, .25]) * [1, .92, 1.1][v % 3]
            P = np.c_[x, R * .86 - .03 + .03 * np.sin(x * 2 + v), .1 * np.sin(x * .9 + v * 2)]
            tube(m, P, R, sides, col, lay, np.zeros(n), 1., rough=.07, rng=np.random.default_rng(seed))
            for s, e in ((-1, 0), (1, n - 1)):
                ax = np.array([s * 1., 0, 0]); disc(m, P[e], ax, np.array([0, 1., 0]), np.array([0, 0, -1. * s]), np.full(sides, R[e] * .985), 4 if v % 3 == 0 and s > 0 else 5, np.ones(3) * .9, 0 if v % 3 == 0 and s > 0 else .22, r, sides)
            for q in range(4 if m is near else 2):
                x0 = r.uniform(-1.2, 1.8); a = r.uniform(-.9, 1.9); d = norm(np.array([.7, np.cos(a), np.sin(a)])); rb = r.uniform(.06, .12); l = r.uniform(.25, 1.3)
                j = np.argmin(abs(x - x0)); Q = np.array([P[j] + d * t2 * l + np.array([0, .06, 0]) * t2 ** 2 for t2 in np.linspace(.12, 1, 4)])
                Q[:, 1] = np.maximum(Q[:, 1], .03); tube(m, Q, rb * np.array([1, .8, .7, .45]), 6 if m is near else 4, col, lay, np.zeros(4), 1.)
            if v % 3 == 1:           # root plate
                for q in range(9 if m is near else 6):
                    a = 2 * np.pi * q / (9 if m is near else 6) + r.uniform(-.2, .2); d = norm(np.array([-.5, np.sin(a), np.cos(a)])); l = r.uniform(.5, .95)
                    Q = np.array([P[0] + np.array([.12, 0, 0]) + d * t2 * l + np.array([-.1, -.12, 0]) * t2 ** 2 for t2 in np.linspace(.1, 1, 4)]); Q[:, 1] = np.maximum(Q[:, 1], -.02)
                    tube(m, Q, np.array([.16, .11, .07, .02]), 6 if m is near else 3, col * .8, lay, np.zeros(4), 1.)
    return near, mid, shape


# a fallen limb: a small dead tree laid on the ground, pressed flat (length 1)
def lay_down(m):
    p = np.concatenate(m.v["p"]); f = lambda a: np.stack([a[:, 1], a[:, 0] * .38, a[:, 2]], 1)
    q = f(p); q[:, 0] -= .5; q[:, 1] = np.maximum(q[:, 1] - np.percentile(q[:, 1], 12), -.004)
    n = np.concatenate(m.v["n"]); t = np.concatenate(m.v["t"])
    m.v["p"], m.v["n"], m.v["t"] = [q], [norm(np.stack([n[:, 1], n[:, 0], n[:, 2]], 1) + UP * .2)], [np.c_[np.stack([t[:, 1], t[:, 0], t[:, 2]], 1), -t[:, 3]]]
    m.i = [np.concatenate(m.i)[::-1]]; m.v["k"] = [np.concatenate(m.v["k"]) * [1, 0]]


def main():
    root = sys.argv[1]; out = sys.argv[2] if len(sys.argv) > 2 else "/tmp/grown_trees"; only = sys.argv[3].split(",") if len(sys.argv) > 3 else []
    data = json.load(open(root + "/data/art/tree_shapes.json")); meta = json.load(open(root + "/assets/nature/trees/cards.json"))
    head, blob = [], b""
    for n, (sid, own) in enumerate(data["species"].items()):
        if only and sid not in only:
            continue
        sp = {**data["defaults"], **own}
        for v in range(sp["variants"]):
            q = dict(sp); r = np.random.default_rng(zlib.crc32(sid.encode()) + v * 101)
            q["width"] = sp.get("width", .3) * [1, .84, 1.07, .92, 1.05][v % 5]; c = sp.get("crown", [.2, 1]); q["crown"] = [c[0] * [1, 1.2, .85, 1.1, .95][v % 5], c[1]]
            if sp["form"] == "bush" and v % 4 == 2:   # an old leggy one: bare stems below, leaves only on top
                q["crown"] = [.34, 1.]; q["first"] = .25; q["dead_limbs"] = [4, 8]; q["near_cards"] = int(sp["near_cards"] * .7)
            if sp.get("stems", 1) == 1 and "leader" in sp:
                q["leader"] = sp["leader"] * [1, 1.12, .88, 1.05, .95][v % 5]
            q["leaf"] = np.array(sp["leafs"][v % len(sp["leafs"])]); q["points"] = int(sp.get("points", 700) * r.uniform(.85, 1.1))
            seed = int(r.integers(1 << 30))
            near, mid, shape = wood(q, seed, v) if "wood" in sp and sp["wood"] != "limb" else build(q, seed, meta)
            if sp.get("wood") == "limb":
                lay_down(near); lay_down(mid)
            e = {"id": sid, "variant": v, "shape": shape}
            for name, m in (("near", near), ("mid", mid)):
                a, i = m.pack(); e[name] = {"verts": len(a["p"]), "index": len(i), "at": len(blob)}
                blob += b"".join(a[k].tobytes() for k in ("p", "n", "t", "c", "uv", "k")) + i.tobytes()
            head.append(e); lo = a["p"].min(0); hi = a["p"].max(0)
            print(sid, v, "near %d tris, mid %d; size %.2f x %.2f x %.2f" % (e["near"]["index"] // 3, e["mid"]["index"] // 3, *(hi - lo)), flush=True)
    j = json.dumps(head, default=float).encode()
    open(out, "wb").write(struct.pack("<I", len(j)) + j + blob)


if __name__ == "__main__":
    main()
