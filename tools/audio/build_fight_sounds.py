# tools/audio/build_fight_sounds.py (D-214) - synthesizes two fight sounds (own work, no downloads):
#   zombie_fall   a body hitting the ground: a dull 40-70 Hz thump, a slap of cloth and flesh, then a second, softer
#                 thump as the limbs follow. 5 variants.
#   zombie_swipe  an arm cutting the air next to you: a short band-passed whoosh with a ragged breath in it. 4 variants.
# Needs Python 3 + numpy + ffmpeg (libvorbis). Usage: python3 build_fight_sounds.py <project root>
import os, subprocess, sys
import numpy as np

SR = 44100
ROOT = sys.argv[1]
rng = np.random.default_rng(214)


def encode(x, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", path], input=np.clip(x, -1, 1).astype(np.float32).tobytes(), check=True)


def band(n, lo, hi):  # noise between lo and hi Hz with soft edges
    f = np.fft.rfftfreq(n, 1 / SR)
    s = np.fft.rfft(rng.standard_normal(n)) * np.exp(-(lo / np.maximum(f, 1)) ** 2) * np.exp(-(f / hi) ** 2)
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def norm(x, db):
    return x * 10 ** (db / 20) / np.abs(x).max()


def thump(n, at, f0, decay, amp):
    t = np.maximum(np.arange(n) / SR - at, 0)
    f = f0 * (1 + 0.7 * np.exp(-t / 0.025))
    env = np.exp(-t / decay) * (np.arange(n) / SR >= at) * np.minimum(t / 0.002, 1)
    return amp * (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.8 * band(n, 60, 420)) * env


def fall():
    n = int(SR * 0.75)
    t = np.arange(n) / SR
    x = thump(n, 0.004, rng.uniform(42, 62), rng.uniform(0.07, 0.1), 1.0)
    x += band(n, 500, 2600) * np.exp(-t / 0.03) * 0.28  # cloth and skin on the ground
    for k in range(rng.integers(1, 3)):
        at = rng.uniform(0.09, 0.26) + 0.1 * k
        x += thump(n, at, rng.uniform(70, 100), 0.045, rng.uniform(0.25, 0.45))
        x += band(n, 700, 3000) * np.exp(-np.maximum(t - at, 0) / 0.05) * (t >= at) * 0.08
    return norm(x * np.minimum((n - np.arange(n)) / (SR * 0.1), 1), -1.5)


def swipe():
    n = int(SR * 0.34)
    u = np.linspace(0, 1, n)
    env = np.exp(-((u - 0.42) / 0.17) ** 2)
    x = band(n, 250, 900) * env + band(n, 900, 3200) * np.exp(-((u - 0.45) / 0.1) ** 2) * 0.55
    x *= 1 + 0.25 * np.sin(2 * np.pi * rng.uniform(28, 45) * u * n / SR)
    return norm(x * np.minimum(u / 0.05, 1) * np.minimum((1 - u) / 0.1, 1), -3)


for v in range(5):
    encode(fall(), f"{ROOT}/assets/audio/zombie_fall/{v}.ogg")
for v in range(4):
    encode(swipe(), f"{ROOT}/assets/audio/zombie_swipe/{v}.ogg")
