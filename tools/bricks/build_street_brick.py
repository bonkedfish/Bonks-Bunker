#!/usr/bin/env python3
"""build_street_brick.py - D-227 draws the paving brick of downtown Kearney (vitrified brick of 1915): assets/textures/street_brick/{albedo,normal,arm}.jpg, 3 x 3 m, seamless.
Courses run across the picture (x = across the street). arm: r = shade in the joints, g = roughness, b = where the joints are (weeds and dirt, shaders/street_surface.gdshader).
Usage: python3 tools/bricks/build_street_brick.py (project root)."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
N, M = 2048, 3.0
R = np.random.default_rng(1915)
OUT = "assets/textures/street_brick/"


def noise(cells, seed):  # seamless value noise, N x N, about -1..1
    r = np.random.default_rng(seed); g = r.uniform(-1, 1, (cells, cells)); g = np.pad(g, ((2, 3), (2, 3)), "wrap")
    a = (np.arange(N) + .5) / N * cells + 2; yy, xx = np.meshgrid(a, a, indexing="ij")
    return nd.map_coordinates(g, [yy, xx], order=3, mode="nearest").astype(np.float32)


rows, cols = 30, 14
px = (np.arange(N) + .5) / N * M
X, Y = np.meshgrid(px, px)
wob = noise(9, 1) * .006
yv = (Y + wob + noise(40, 2) * .0012) % M
row = np.floor(yv / (M / rows)).astype(int) % rows
xv = (X + (row % 2) * M / cols / 2 + noise(11, 3) * .004 + noise(48, 4) * .0014) % M
col = np.floor(xv / (M / cols)).astype(int) % cols
u = xv - (col + .5) * M / cols; v = yv - (row + .5) * M / rows
bid = row * cols + col; nb = rows * cols
q = lambda a, b: R.uniform(a, b, nb).astype(np.float32)[bid]
hw = M / cols / 2 - q(.0026, .0052); hh = M / rows / 2 - q(.0024, .0050)
# distance to the edge of the brick (rounded corners), worn uneven
r = .010
dx, dy = np.abs(u) - (hw - r), np.abs(v) - (hh - r)
d = r - np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) - np.minimum(np.maximum(dx, dy), 0) * 0
d = np.where((dx < 0) & (dy < 0), r - np.maximum(dx, dy), d)
d += noise(150, 5) * .0012 + noise(420, 6) * .0006 - np.clip(noise(70, 7) - .55, 0, 1) * .016  # chips
brick = np.clip(d / .0022, 0, 1)
edge = np.clip(d / .012, 0, 1); round_ = np.sqrt(np.clip(1 - (1 - edge) ** 2, 0, 1))
fine = noise(700, 8) * .5 + noise(330, 9) * .5
pit = np.clip(noise(260, 10) - .62, 0, 1) * 2.2
sunk = q(-.0024, .0016); tx, ty = q(-.010, .010), q(-.018, .018)
H = brick * (.0085 * round_ + sunk + u * tx + v * ty + fine * .0003 - pit * .0012 + noise(90, 11) * .0005) + (1 - brick) * (noise(200, 12) * .0012 - .001)
H = nd.gaussian_filter(H, .8, mode="wrap")
s = M / N
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / (2 * s); gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / (2 * s)
k = .85; n = np.dstack([-gx * k, gy * k, np.ones_like(H)]); n /= np.linalg.norm(n, axis=2, keepdims=True)  # OpenGL, green up = -row
# colours: every brick its own firing
pal = np.array([[.350, .165, .115], [.300, .140, .105], [.255, .130, .108], [.395, .205, .140], [.215, .118, .105], [.330, .190, .140], [.420, .250, .180]]); w = [.25, .23, .17, .14, .09, .08, .04]
c = pal[R.choice(len(pal), nb, p=w)] * R.uniform(.84, 1.14, (nb, 1)); alb = c[bid].astype(np.float32)
flash = np.clip(noise(26, 13) * .5 + noise(60, 14) * .5, -1, 1)
alb *= (1 + .13 * flash + .10 * fine)[..., None]
alb = alb * (1 - .35 * pit[..., None].clip(0, 1))
worn = np.clip(1 - edge, 0, 1) * brick * np.clip(.55 + noise(120, 15), 0, 1)  # arrises polished pale by a century of wheels
alb = alb * (1 - .34 * worn[..., None]) + np.array([.52, .40, .32]) * (.34 * worn[..., None])
dust = np.clip(noise(16, 16) * .6 + noise(44, 17) * .5, 0, 1)[..., None] * .20
alb = alb * (1 - dust) + np.array([.36, .315, .26]) * dust
iron = np.clip(noise(95, 18) - .70, 0, 1)[..., None] * 1.8; alb = alb * (1 - iron.clip(0, .7)) + np.array([.09, .065, .06]) * iron.clip(0, .7)
joint = np.array([.150, .125, .098]) * (1 + .35 * noise(500, 19)[..., None] + .25 * noise(60, 20)[..., None])
alb = alb * brick[..., None] + joint * (1 - brick[..., None])
ao = np.clip(.42 + .58 * np.clip((d + .004) / .012, 0, 1), 0, 1)
rough = np.where(brick > .5, .70 + .10 * fine - .10 * flash * .5, .97)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 0, 1) ** (1 / 2.4) - .055)
sv = lambda a, f, q=92: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(OUT + f, quality=q, subsampling=0)
sv(srgb(alb), "albedo.jpg", 90); sv(n * .5 + .5, "normal.jpg"); sv(np.dstack([ao, np.clip(rough, 0, 1), 1 - brick]), "arm.jpg", 88)
print("mean", alb.mean((0, 1)))
