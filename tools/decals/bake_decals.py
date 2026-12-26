# tools/decals/bake_decals.py (D-141) - generates the decal textures (no downloads, CC0 by construction):
#   tire_marks   two dark rubber streaks with tread banding, fading in and out (512x128)
#   oil_stain    a dark, slightly iridescent spill with a soaked rim (256x256)
#   scorch       a burnt black-brown blot with sooty fringe (256x256)
#   bullet_hole  a small dark pit, cracked/chipped ring (64x64)
#   crosswalk    D-148 worn zebra stripes, the bars across x (512x128)
#   blood_drag   D-150 a dark smeared drag mark with drips, long along x (256x128)
#   peel         D-144 peeling paint: flakes of paint gone to bare grey plaster, dark curled edges (256x256)
# RGBA PNGs; alpha = coverage. Usage: python3 bake_decals.py <project root>
import os, struct, sys, zlib
import numpy as np

ROOT = sys.argv[1]
OUT = os.path.join(ROOT, "assets/textures/decals")
rng = np.random.default_rng(141)


def png(path, rgba):
    h, w, _ = rgba.shape
    raw = b"".join(b"\x00" + rgba[y].astype(np.uint8).tobytes() for y in range(h))
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    open(path, "wb").write(data)


def noise(h, w, scale, octaves=4):
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        gh, gw = max(2, int(h / scale) + 2), max(2, int(w / scale) + 2)
        g = rng.random((gh, gw))
        ys = np.linspace(0, gh - 1.001, h)
        xs = np.linspace(0, gw - 1.001, w)
        y0, x0 = ys.astype(int), xs.astype(int)
        fy, fx = (ys - y0)[:, None], (xs - x0)[None, :]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        a = g[y0][:, x0]; b = g[y0][:, x0 + 1]; c = g[y0 + 1][:, x0]; d = g[y0 + 1][:, x0 + 1]
        out += amp * (a * (1 - fx) * (1 - fy) + b * fx * (1 - fy) + c * (1 - fx) * fy + d * fx * fy)
        amp *= 0.5
        scale /= 2
    return out / (2 - 2 ** (1 - octaves))


def save(name, col, alpha):
    rgba = np.zeros(alpha.shape + (4,))
    rgba[..., :3] = np.clip(col, 0, 1) * 255
    rgba[..., 3] = np.clip(alpha, 0, 1) * 255
    png(os.path.join(OUT, name + ".png"), rgba)


os.makedirs(OUT, exist_ok=True)
# tire marks: two tracks across x
h, w = 128, 512
y = np.arange(h)[:, None] / h
x = np.arange(w)[None, :] / w
n = noise(h, w, 24)
track = np.zeros((h, w))
for cy in (0.3, 0.7):
    wob = 0.03 * np.sin(x * 6.0 + cy * 9)
    track += np.exp(-((y - cy - wob) / 0.1) ** 4)  # flat-topped rubber band
tread = 0.9 + 0.1 * np.sin(x * w / 1.4)  # fine tread banding
fade = np.clip(np.minimum(x / 0.2, (1 - x) / 0.35), 0, 1)
a = track * tread * fade * (0.5 + 0.6 * n)
save("tire_marks", np.ones((h, w, 3)) * 0.03, np.clip(a * 1.3, 0, 0.95))
# oil stain
h = w = 256
yy, xx = np.mgrid[0:h, 0:w] / h - 0.5
r = np.sqrt(xx ** 2 + yy ** 2)
n = noise(h, w, 40)
blob = 1 - np.clip((r + (n - 0.5) * 0.25 - 0.3) / 0.06, 0, 1)
rim = np.exp(-((r + (n - 0.5) * 0.25 - 0.3) / 0.03) ** 2) * 0.4
sheen = np.stack([0.05 + 0.015 * np.sin(r * 40 + n * 6), 0.045 + 0.015 * np.sin(r * 40 + 2 + n * 6), 0.05 + 0.02 * np.sin(r * 40 + 4 + n * 6)], -1)
save("oil_stain", sheen, np.clip(blob * 0.85 + rim, 0, 0.95))
# scorch
n = noise(h, w, 32)
d = r + (n - 0.5) * 0.3
core = 1 - np.clip((d - 0.24) / 0.2, 0, 1)
col = np.stack([0.06 + 0.1 * (1 - core), 0.05 + 0.06 * (1 - core), 0.04 + 0.03 * (1 - core)], -1)
save("scorch", col, np.clip(core * 1.3, 0, 0.97) * (0.8 + 0.2 * noise(h, w, 8)))
# bullet hole
h = w = 64
yy, xx = np.mgrid[0:h, 0:w] / h - 0.5
r = np.sqrt(xx ** 2 + yy ** 2)
ang = np.arctan2(yy, xx)
chip = 0.16 + 0.05 * np.sin(ang * 7) + 0.03 * np.sin(ang * 13)
pit = (r < 0.07).astype(float)
ring = np.clip(1 - np.abs(r - chip) / 0.06, 0, 1) * (r < chip + 0.06)
cracks = (np.abs(np.sin(ang * 5 + 1)) < 0.06) * (r < 0.42) * (1 - r / 0.42)
a = np.clip(pit + ring * 0.6 + cracks * 0.7, 0, 1)
col = np.stack([0.05 + 0.25 * ring, 0.05 + 0.23 * ring, 0.05 + 0.2 * ring], -1) * (1 - pit[..., None])
save("bullet_hole", col, a)
# peeling paint (D-144): patches where paint has flaked off, a dark line under each lifted edge
h = w = 256
yy, xx = np.mgrid[0:h, 0:w] / h
r = np.sqrt((xx - 0.5) ** 2 + (yy - 0.5) ** 2)
n = noise(h, w, 40) * 0.65 + noise(h, w, 9) * 0.35
fall = np.clip(1.0 - r / 0.5, 0, 1)
v = n * (0.55 + fall * 0.7)
bare = (v > 0.62).astype(float)
edge = ((v > 0.57) & (v <= 0.62)).astype(float)
grain = noise(h, w, 4)
col = np.stack([0.56 + grain * 0.12, 0.54 + grain * 0.11, 0.5 + grain * 0.1], -1)
col = col * (1 - edge[..., None] * 0.75)
save("peel", col, np.clip(bare * 0.95 + edge * 0.8, 0, 1))
# crosswalk (D-148): 8 bars across x, worn and chipped
h, w = 128, 512
x = np.arange(w)[None, :] / w
y = np.arange(h)[:, None] / h
bars = ((x * 8.0) % 1.0 < 0.55).astype(float) * np.ones((h, 1))
edge = np.clip(np.minimum(y, 1 - y) / 0.06, 0, 1)
wornc = noise(h, w, 20) * 0.6 + noise(h, w, 5) * 0.4
a = bars * edge * np.clip((wornc - 0.28) * 3.0, 0, 1)
save("crosswalk", np.ones((h, w, 3)) * 0.86, np.clip(a, 0, 0.92))
# blood drag (D-150): a smear along x, heavier at one end, with drips
h, w = 128, 256
x = np.arange(w)[None, :] / w
y = np.arange(h)[:, None] / h
n = noise(h, w, 16)
band = np.exp(-((y - 0.5 - 0.06 * np.sin(x * 9)) / (0.12 + 0.08 * x)) ** 2)
streak = band * (0.35 + 0.65 * x) * (0.55 + 0.6 * n)
drips = np.zeros((h, w))
for k in range(9):
    cx, cy = rng.random() * 0.9 + 0.05, rng.random() * 0.8 + 0.1
    r = 0.02 + rng.random() * 0.03
    drips += np.clip(1 - np.sqrt((x - cx) ** 2 * 4 + (y - cy) ** 2) / r, 0, 1)
a = np.clip(streak * 1.4 + drips, 0, 0.95) * np.clip(np.minimum(x, 1 - x) / 0.08, 0, 1)
dark = 0.55 + 0.45 * n
save("blood_drag", np.stack([0.5 * dark, 0.06 * dark, 0.045 * dark], -1), a)
print("decals written to", OUT)
