"""Purpose: generate a tileable skin micro-detail normal map (pores + fine crossed creases) for the character skin
shader (D-170), so skin reads as skin up close instead of smooth plastic. Pure numpy; deterministic (seed 170).
Output: assets/characters/skin/skin_pores_nrm.png (512x512, OpenGL-style +Y normal map).
Run: python tools/characters/make_skin_detail.py <project root>"""
import sys
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(170)


def band_noise(lo, hi):
    """Periodic noise keeping spatial frequencies between lo and hi cycles per tile."""
    f = np.fft.fftfreq(N) * N
    fx, fy = np.meshgrid(f, f)
    r = np.hypot(fx, fy)
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    spec *= (r >= lo) & (r <= hi)
    out = np.real(np.fft.ifft2(spec))
    return out / (np.abs(out).max() + 1e-9)


# pores: sparse round pits (negative noise peaks), fine bumps, two families of shallow creases
pores = band_noise(70, 110)
pores = -np.clip(pores - 0.35, 0, None) * 2.5
bumps = band_noise(120, 200) * 0.25
crease_a = np.abs(band_noise(20, 40))
crease_a = -np.exp(-crease_a * 30) * 0.35
crease_b = np.abs(band_noise(25, 45))
crease_b = -np.exp(-crease_b * 30) * 0.3
h = pores + bumps + crease_a + crease_b
h -= h.mean()

strength = 6.0
dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * strength
dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * strength
n = np.dstack([-dx, dy, np.ones_like(h)])  # +Y up (OpenGL); image rows run down
n /= np.linalg.norm(n, axis=2, keepdims=True)
img = ((n * 0.5 + 0.5) * 255).round().astype(np.uint8)
root = sys.argv[1] if len(sys.argv) > 1 else "."
Image.fromarray(img, "RGB").save(f"{root}/assets/characters/skin/skin_pores_nrm.png")
print("wrote skin_pores_nrm.png", img.shape)
