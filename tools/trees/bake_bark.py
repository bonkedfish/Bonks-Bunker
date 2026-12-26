# bake_bark - D-219: the four bark kinds of all trees as one texture array (2x3 grid of 1024^2 layers) in assets/nature/trees/:
# bark.png (colour), bark_n.png (R,G = normal, B = roughness x hollow shade). Layers: 0 plated bark (Poly Haven, bark_broad), 1 pine
# (bark_pine), 2 deep furrows (elm, cottonwood, oak; bark_broad mirrored, grey, deepened), 3 bare grey dead wood (generated),
# 4 a sawn end with year rings, 5 a rotten broken end (both generated; uv 0..1 over the cut).
# Usage: python3 bake_bark.py <project dir>   Depends on: numpy, scipy, Pillow.
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

N = 1024
rng = np.random.default_rng(5)


def noise(fx, fy, seed, octaves=5):  # tiling noise with fx, fy cells across
    out = np.zeros((N, N)); amp = 1.
    r = np.random.default_rng(seed)
    for o in range(octaves):
        gx, gy = min(fx << o, N), min(fy << o, N)
        g = r.normal(0, 1, (gy, gx)); y = np.arange(N) * gy / N; x = np.arange(N) * gx / N
        out += amp * ndimage.map_coordinates(g, np.meshgrid(y, x, indexing="ij"), order=3, mode="grid-wrap"); amp *= .55
    return out / out.std()


def normal(h, k):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.stack([-dx, dy, np.ones_like(h)], 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True) * .5 + .5


def photo(root, name):
    d = "%s/assets/textures/%s/" % (root, name)
    g = lambda f: np.asarray(Image.open(d + f).convert("RGB").resize((N, N), Image.LANCZOS), float) / 255
    a = g("arm.jpg"); n = g("normal.jpg"); n[..., 2] = a[..., 1] * (.35 + .65 * a[..., 0])
    return g("albedo.jpg"), n


def warp(img, dx, dy):
    y, x = np.meshgrid(np.arange(N), np.arange(N), indexing="ij")
    return ndimage.map_coordinates(img, [y + dy, x + dx], order=1, mode="grid-wrap")


def calm(a, keep):  # dry Nebraska bark: less moss green and orange
    g = (a @ np.array([.3, .59, .11]))[..., None]
    return g * np.array([1.03, 1.0, .95]) * (1 - keep) + a * keep


def furrows(col, n):  # old elm / cottonwood / oak: the plated bark mirrored, greyer, its cracks much deeper
    col, n = col[:, ::-1], n[:, ::-1].copy()
    lum = col @ np.array([.3, .59, .11]); soft = ndimage.gaussian_filter(lum, 60, mode="wrap")
    k = np.clip(lum / np.maximum(soft, .02), .2, 2) ** 1.5
    c = np.clip(.40 * k, .05, .8)[..., None] * np.array([1.02, .97, .89])
    xy = np.stack([1 - n[..., 0], n[..., 1]], 2) * 2 - 1
    n[..., :2] = np.clip(xy * 1.5, -.92, .92) * .5 + .5
    n[..., 2] *= np.clip(.35 + .7 * k, .3, 1)
    return c, n


def deadwood():
    w = noise(2, 2, 21, 3) * 14 + noise(5, 3, 22, 3) * 6
    grain = warp(noise(170, 3, 23, 3), w, 0 * w); fine = warp(noise(400, 6, 24, 2), w, 0 * w)
    y, x = np.meshgrid(np.arange(N), np.arange(N), indexing="ij")
    crack = np.clip(1 - np.abs((((x + w * 2.2 + grain * 1.5) / N * 7) % 1) - .5) * 60, 0, 1) * np.clip(noise(7, 4, 25, 2), 0, 1)
    h = .6 + grain * .09 + fine * .035 - crack * .8
    tone = .5 + grain * .045 + fine * .02 + noise(4, 3, 26, 4) * .05 - crack * .38
    col = np.stack([tone * 1.0, tone * .965, tone * .91], 2)
    brown = np.clip(noise(5, 2, 27, 5) - .7, 0, 1)[..., None]       # last patches of bark still on
    col = col * (1 - brown * .7) + np.array([.3, .24, .19]) * (.8 + .2 * grain[..., None]) * brown * .7
    n = normal(h, 5.0); n[..., 2] = .85 * (1 - crack * .6)
    return np.clip(col, 0, 1), n


def rings(rot):
    y, x = (np.meshgrid(np.arange(N), np.arange(N), indexing="ij")); u, v = (x + .5) / N * 2 - 1.06, (y + .5) / N * 2 - .97
    a = np.arctan2(v, u); d = np.hypot(u, v)
    wob = noise(3, 3, 31, 3) * .018 + .03 * np.cos(a * 2 + 1) * d + .012 * np.cos(a * 5) * d
    k = (d + wob) * 23 + noise(4, 4, 33, 2) * .12
    ring = (k % 1) ** 3
    crack = np.zeros((N, N))
    for ang, reach, wide in ((.4, .95, .012), (2.1, .75, .008), (3.6, .85, .010), (5.2, .55, .007), (1.2, .5, .005)):
        off = np.abs((a - ang - .12 * np.sin(d * 9 + ang) + np.pi) % (2 * np.pi) - np.pi) * d
        crack = np.maximum(crack, np.clip(1.2 - off / (wide * (1.3 - d / reach * .9) + 1e-4), 0, 1) * (d < reach))
    saw = noise(6, 90, 35, 3)
    tone = .56 - ring * .16 + noise(12, 12, 36, 5) * .03 + saw * .012 - crack * .42
    heart = np.clip(1 - d / .55, 0, 1)
    col = np.stack([tone, tone * (.90 - .08 * heart), tone * (.77 - .14 * heart)], 2)
    grey = np.clip(.55 + noise(4, 4, 37, 4) * .3, 0, 1)[..., None]
    col = col * (1 - grey * .7) + (col @ np.array([.3, .59, .11]))[..., None] * np.array([1, .98, .94]) * grey * .7
    h = -ring * .25 + saw * .1 - crack * 2
    if rot:
        q = noise(9, 9, 38, 6); hole = np.clip(.75 - d + q * .16, 0, 1)
        col = col * np.array([.78, .66, .52]) * (1 - .75 * hole[..., None]) * (.85 + .1 * q[..., None]); h = h + q * 1.6 - hole * 5
    bark_edge = np.clip((d - .93) * 30, 0, 1)[..., None]
    col = col * (1 - bark_edge) + np.array([.24, .2, .16]) * bark_edge
    n = normal(h, 1.6); n[..., 2] = .9 * np.clip(1 - crack * .6, 0, 1)
    return np.clip(col, 0, 1), n


def main(root):
    a0, n0 = photo(root, "bark_broad"); a1, n1 = photo(root, "bark_pine")
    a2, n2 = furrows(a0, n0); a0 = calm(a0, .45); a1 = calm(a1, .7); a3, n3 = deadwood(); a4, n4 = rings(False); a5, n5 = rings(True)
    grid = lambda q: np.concatenate([np.concatenate(q[:2], 1), np.concatenate(q[2:4], 1), np.concatenate(q[4:], 1)], 0)
    out = root + "/assets/nature/trees/"
    A = (grid([a0, a1, a2, a3, a4, a5]) * 255).astype(np.uint8); B = (np.clip(grid([n0, n1, n2, n3, n4, n5]), 0, 1) * 255).astype(np.uint8)
    Image.fromarray(A).save(out + "bark.png"); Image.fromarray(B).save(out + "bark_n.png")
    Image.fromarray(np.concatenate([A, B], 1)).resize((1600, 1200)).save("/tmp/bark.jpg")


if __name__ == "__main__":
    main(sys.argv[1])
