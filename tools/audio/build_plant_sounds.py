"""build_plant_sounds.py - D-219 synthesized rustles (our own): rustle_grass (soft swish), rustle_corn (dry papery leaves),
rustle_bush (leafy, fuller), corn_snap (a dry stalk breaks). 16-bit mono 44.1 kHz WAV, assets/audio/<event>/<event>_<n>.wav.
Usage: python3 tools/audio/build_plant_sounds.py <project root>"""
import os
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(219)
ROOT = sys.argv[1] if len(sys.argv) > 1 else "."


def save(event, n, x, peak):
    d = os.path.join(ROOT, "assets", "audio", event)
    os.makedirs(d, exist_ok=True)
    f = int(0.01 * SR)
    x[:f] *= np.linspace(0, 1, f) if event != "corn_snap" else 1
    x[-f:] *= np.linspace(1, 0, f)
    x = x / np.max(np.abs(x)) * peak
    with wave.open(os.path.join(d, "%s_%d.wav" % (event, n)), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def band(n, lo, hi):
    s = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    s *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(s, n)
    return x / np.std(x)


def swish(n, humps):
    e = np.zeros(n)
    x = np.arange(n) / n
    for _ in range(humps):
        c = rng.uniform(0.15, 0.75); w = rng.uniform(0.06, 0.16)
        e += rng.uniform(0.5, 1) * np.exp(-((x - c) / w) ** 2)
    return e * np.sin(np.pi * np.clip(x, 0, 1)) ** 0.5


def ticks(n, count, lo, hi, dec):
    """dry leaves touching: many tiny band-limited clicks"""
    x = np.zeros(n)
    for _ in range(count):
        m = int(rng.uniform(0.002, dec) * SR * 4)
        s = int(np.clip(rng.normal(0.45, 0.18), 0, 0.9) * n)
        g = band(max(m, 64), lo, hi) * np.exp(-np.arange(max(m, 64)) / (dec * SR))
        g = g[: n - s]
        x[s:s + len(g)] += g * rng.uniform(0.1, 1) ** 2
    return x


for v in range(5):
    n = int(SR * rng.uniform(0.32, 0.5))
    save("rustle_grass", v, band(n, 1800, 6500) * swish(n, 2) + 0.35 * ticks(n, 14, 2500, 9000, 0.004), 0.5)
    n = int(SR * rng.uniform(0.4, 0.62))
    save("rustle_corn", v, 0.45 * band(n, 1300, 5200) * swish(n, 3) + 0.9 * ticks(n, 55, 1200, 7000, 0.006) + 0.3 * ticks(n, 6, 500, 1800, 0.012), 0.6)
    n = int(SR * rng.uniform(0.4, 0.6))
    save("rustle_bush", v, 0.8 * band(n, 900, 4500) * swish(n, 3) + 0.5 * ticks(n, 30, 1500, 6000, 0.005), 0.6)
for v in range(4):
    n = int(SR * 0.28)
    tt = np.arange(n) / SR
    x = band(n, 900, 6000) * np.exp(-tt / 0.006) * 1.6
    for k in range(rng.integers(2, 5)):
        s = int(rng.uniform(0.004, 0.09) * SR)
        x[s:] += (band(n, 700, 5000) * np.exp(-tt / rng.uniform(0.003, 0.012)))[: n - s] * rng.uniform(0.3, 0.9)
    x += np.sin(2 * np.pi * rng.uniform(260, 420) * tt) * np.exp(-tt / 0.012) * 0.8
    x += 0.12 * band(n, 1500, 6000) * np.exp(-tt / 0.08)
    save("corn_snap", v, x, 0.75)
