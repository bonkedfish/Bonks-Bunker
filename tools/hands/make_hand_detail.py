# make_hand_detail - D-213: bakes assets/characters/skin/hand_detail.png, the close-up detail of a hand in its own
# corner of the MakeHuman skin UVs (one hand, 1024 px, about 0.2 mm a pixel; the left hand reads it mirrored / shifted
# by shaders/skin_hands.gdshader): R G = normal (knuckle and joint creases, tendons, veins, nail edges), B = cavity
# (0.5 neutral, darker in creases and round the nails: dirt), A = nail.
# All of it is computed from the dumped hand mesh (own work, no source images).
# Usage: python3 make_hand_detail.py <arms dir from dump_arms.gd> <project dir>
# Depends on: hand_rig.py, numpy, scipy, Pillow.
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

from hand_rig import Hand

PX = 1024
RECT = (0.356, 0.798, 0.203)  # u, v of the corner and the size (skin_hands.gdshader hand_rect)


def raster(uv, tris, vals):
    img = np.zeros((PX, PX, vals.shape[1]), np.float32)
    hit = np.zeros((PX, PX), bool)
    q = (uv - np.array(RECT[:2])) / RECT[2] * PX
    for t in tris:
        a, b, c = q[t]
        lo = np.maximum(np.floor(np.min([a, b, c], 0) - 1), 0).astype(int)
        hi = np.minimum(np.ceil(np.max([a, b, c], 0) + 1), PX - 1).astype(int)
        if (hi < lo).any() or np.ptp([a, b, c], 0).max() > 200:
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1) + 0.5, np.arange(lo[1], hi[1] + 1) + 0.5)
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        w0 = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / den
        w1 = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / den
        w2 = 1 - w0 - w1
        m = (w0 > -0.02) & (w1 > -0.02) & (w2 > -0.02)
        yy, xx = (y[m] - 0.5).astype(int), (x[m] - 0.5).astype(int)
        img[yy, xx] = w0[m][:, None] * vals[t[0]] + w1[m][:, None] * vals[t[1]] + w2[m][:, None] * vals[t[2]]
        hit[yy, xx] = True
    return img, hit


def noise(p, freq, seed):  # smooth 3D value noise -1..1
    rng = np.random.default_rng(seed)
    g = rng.uniform(-1, 1, (32, 32, 32))
    return ndimage.map_coordinates(g, ((p * freq) % 32).reshape(-1, 3).T, order=1, mode="wrap").reshape(p.shape[:-1])


def main():
    arms, proj = sys.argv[1:3]
    h = Hand(os.path.join(arms, "male_avg_work.json"), "r", 0.108)
    m = h.is_hand[h.tris].any(1)
    zs = np.array([h.rest[b][:3, 2] for b in h.dom])
    vals = np.concatenate([h.verts, h.norm, h.wsub], 1)
    img, hit = raster(h.uv, h.tris[m], vals)
    near = ndimage.distance_transform_edt(~hit, return_distances=False, return_indices=True)
    img = img[near[0], near[1]]
    P, N, W = img[..., :3], img[..., 3:6], img[..., 6:]
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    H = np.zeros((PX, PX))        # height in mm
    cav = np.zeros((PX, PX))
    nail = np.zeros((PX, PX))
    wob = noise(P, 260, 1) * 0.5 + noise(P, 700, 2) * 0.25
    g = lambda d, s: np.exp(-(d / s) ** 2)
    ss = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
    for f in range(5):
        bones = h.fin[f]
        tip_v = h.verts[(h.dom == bones[2])]
        for j in range(3):
            r = h.rest[bones[j]]
            q = (P - r[:3, 3]) @ r[:3, :3] * 1000      # mm in the bone's frame: y along, z palm side
            wf = W[..., 1 + f * 3:4 + f * 3].sum(-1)
            dors = ss(0.1, 0.6, -(N @ r[:3, 2])) * ss(0.4, 0.8, wf if j else np.ones_like(wf))
            palm = ss(0.1, 0.6, N @ r[:3, 2]) * ss(0.4, 0.8, wf)
            width = 7.5 if f else 9.0
            lat = np.abs(q[..., 0]) / width
            near_j = np.linalg.norm(q, axis=-1) < 26
            if j == 0 and f > 0:                       # knuckles: loose folds
                k = g(q[..., 1] + 1, 7) * g(q[..., 0], 8) * ss(0.1, 0.6, -(N @ r[:3, 2])) * near_j
                H -= 0.10 * k * (0.5 + 0.5 * np.sin(q[..., 1] * 2.6 + wob * 3.0 + q[..., 0] * 0.15))
                cav -= 0.25 * k
                bend = ss(0.1, 0.6, N @ r[:3, 2]) * near_j * ss(0.2, 0.6, W[..., 1 + f * 3])
                for y0 in (10.0, 12.6):                # base creases on the palm side
                    c = g(q[..., 1] - y0 + wob * 0.9, 0.45) * bend
                    H -= 0.22 * c
                    cav -= 0.6 * c
                continue
            if j == 0:
                continue
            lines = [(-4.6, .5), (-3.0, .8), (-1.4, 1.), (0.1, 1.), (1.7, .9), (3.3, .7), (4.9, .4)] if j == 1 or f == 0 and j == 2 \
                else [(-1.9, .7), (-0.5, 1.), (0.9, .8)]
            for y0, a in lines:                        # curved folds across the joint, back of the finger
                yy = q[..., 1] - y0 * (1 + 0.25 * lat ** 2) + wob * 1.1 + noise(P, 120, 200 + int(y0 * 10)) * 0.7
                c = g(yy, 0.33) * dors * a * ss(1.05, 0.45, lat) * near_j
                H -= 0.20 * c
                cav -= 0.55 * c
            H += 0.25 * g(q[..., 1], 5.0) * dors * near_j * ss(1.0, 0.4, lat)
            for y0 in ((-1.1, 1.2) if j == 1 else (0.0,)):
                c = g(q[..., 1] - y0 + wob * 0.8, 0.42) * palm * near_j
                H -= 0.22 * c
                cav -= 0.6 * c
            if j == 2:                                 # the nail
                L = ((tip_v - r[:3, 3]) @ r[:3, 1]).max() * 1000
                w0 = np.quantile(np.abs((tip_v - r[:3, 3]) @ r[:3, 0]), 0.95) * 1000 * 0.74
                yl = (q[..., 1] / L - 0.72) / 0.27
                xl = q[..., 0] / w0
                e = (np.abs(xl) ** 3.0 + np.abs(yl) ** 3.2) ** (1 / 3.1)
                back = ss(0.0, 0.35, -(N @ r[:3, 2])) * near_j * ss(0.3, 0.6, wf)
                inside = ss(1.04, 0.97, e) * back
                nail = np.maximum(nail, inside)
                rim = g(e - 1.03, 0.055) * back
                H += 0.14 * inside - 0.16 * rim + 0.10 * g(e - 1.16, 0.08) * back
                cav -= 0.9 * rim + 0.95 * g(yl - 1.0, 0.13) * inside * (0.6 + 0.4 * wob)
                cav += 0.35 * inside * g(yl - 0.80, 0.09)  # the pale free edge
    wr = h.rest[h.hand]
    back = ss(0.1, 0.6, -N[..., 2]) * (1 - np.clip(W[..., 1:].sum(-1), 0, 1) * 0.7)
    for f in range(1, 5):                              # tendons from the wrist to each knuckle
        a = wr[:3, 3] * 1000 + np.array([(2.5 - f) * 3.0, 8, 0])
        b = h.rest[h.fin[f][0]][:3, 3] * 1000
        t = np.clip(((P * 1000 - a)[..., :2] @ (b - a)[:2]) / ((b - a)[:2] @ (b - a)[:2]), 0, 1)
        d = np.linalg.norm((P * 1000)[..., :2] - (a + t[..., None] * (b - a))[..., :2], axis=-1)
        H += 0.35 * g(d, 2.2) * back * ss(0.05, 0.5, t) * ss(1.0, 0.8, t)
    v = np.abs(noise(P + noise(P, 60, 5)[..., None] * 0.004, 48, 6))  # veins: thin bands where noise crosses zero
    H += 0.13 * np.exp(-(v / 0.09) ** 2) * back * (np.linalg.norm(P, axis=-1) < 0.06)
    fine = noise(P, 900, 7) * 0.5 + noise(P, 1500, 8) * 0.5   # leathery skin between the folds
    H += 0.018 * fine * (1 - nail)
    smear = 0.6 * noise(P, 55, 9) + 0.3 * noise(P, 170, 11) + 0.25 * noise(P, 600, 12)       # ground-in dirt
    knuck = np.zeros((PX, PX))
    for f in range(1, 5):
        for j in (0, 1):
            knuck += g(np.linalg.norm(P - h.rest[h.fin[f][j]][:3, 3], axis=-1) * 1000, 11) * ss(0.0, 0.6, -N[..., 2])
    cav += -0.75 * np.clip(smear + 0.05, 0, 1) * (1 - 0.6 * nail) - 0.08 * np.abs(fine) - 0.32 * np.clip(knuck, 0, 1) * (0.6 + 0.8 * smear)
    keep = ss(-0.036, -0.016, P[..., 1])                      # nothing at the wrist: the UVs run together there
    H, cav = H * keep, cav * (0.35 + 0.65 * keep)
    # normal from height: metres a pixel along u and v
    H = ndimage.gaussian_filter(H, 0.6)
    pu = np.linalg.norm(np.gradient(P, axis=1), axis=-1) * 1000
    pv = np.linalg.norm(np.gradient(P, axis=0), axis=-1) * 1000
    pu, pv = [np.clip(ndimage.median_filter(q, 9), 0.05, 0.6) for q in (pu, pv)]
    dx, dy = np.gradient(H, axis=1) / pu, np.gradient(H, axis=0) / pv
    n = np.stack([-dx, dy, np.ones_like(dx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    out = np.concatenate([n[..., :2] * 0.5 + 0.5, np.clip(0.5 + 0.5 * cav, 0, 1)[..., None], nail[..., None]], -1)
    path = os.path.join(proj, "assets/characters/skin/hand_detail.png")
    Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(path)
    l = Hand(os.path.join(arms, "male_avg_work.json"), "l", 0.108)
    print("mm a pixel u %.2f v %.2f" % (np.median(pu[hit]), np.median(pv[hit])), "right u+left u",
          (h.uv[h.is_hand][:, 0].mean() + l.uv[l.is_hand][:, 0].mean()), "left - right", l.uv[l.is_hand].mean(0) - h.uv[h.is_hand].mean(0))


main()
