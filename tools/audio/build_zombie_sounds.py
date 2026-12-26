# tools/audio/build_zombie_sounds.py (D-140) - synthesizes the zombie body sounds (no downloads):
#   zombie_step   heavy bare / shod footfalls: a low body thump (45-75 Hz, fast decay) + a gritty heel crunch +
#                 a short scuff of a dragged foot on some variants. 8 variants.
#   zombie_rumble a wet, close throat rumble (70-110 Hz pulsing with a slow irregular rattle, breathy noise on top)
#                 played under a groan when a zombie is close, so near zombies sound big. 5 variants.
# The game pitches both by body size (ZombieSound: bigger = lower). Needs Python 3 + numpy + ffmpeg (libvorbis).
# Usage: python3 build_zombie_sounds.py <project root>  -> assets/audio/zombie_step/*.ogg, zombie_rumble/*.ogg
import os, subprocess, sys
import numpy as np

SR = 44100
ROOT = sys.argv[1]
rng = np.random.default_rng(140)


def encode(x, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1, 1).astype(np.float32)
    subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", path], input=x.tobytes(), check=True)


def norm(x, db=-2.0):
    pk = np.abs(x).max()
    return x * (10 ** (db / 20) / pk) if pk > 0 else x


def lowpass(x, hz):
    a = np.exp(-2 * np.pi * hz / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def bandnoise(n, lo, hi):
    w = rng.standard_normal(n)
    return lowpass(w, hi) - lowpass(w, lo)


def step(v):
    dur = 0.55
    n = int(SR * dur)
    t = np.arange(n) / SR
    f0 = rng.uniform(45, 75)
    sweep = f0 * (1.0 + 0.6 * np.exp(-t / 0.02))  # the thump drops in pitch as it lands
    thump = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.exp(-t / rng.uniform(0.07, 0.11))
    crunch = bandnoise(n, 300, 2600) * np.exp(-t / 0.035) * rng.uniform(0.35, 0.6)
    heel = bandnoise(n, 120, 700) * np.exp(-t / 0.05) * 0.5
    x = thump * 1.0 + crunch + heel
    if v % 3 == 2:  # a dragged foot: scuff before the plant
        pre = int(SR * 0.18)
        scuff = bandnoise(pre, 500, 3500) * np.sin(np.linspace(0, np.pi, pre)) * 0.25
        x = np.concatenate([scuff, x])
    return norm(x, -1.5)


def rumble(v):
    dur = rng.uniform(1.4, 2.2)
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = rng.uniform(70, 110) * (1 + 0.08 * np.sin(2 * np.pi * rng.uniform(0.6, 1.4) * t))
    voice = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.6 + np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * 0.3
    rattle = 0.55 + 0.45 * np.clip(np.sin(2 * np.pi * rng.uniform(9, 15) * t + rng.uniform(0, 6)), 0, 1)
    voice = lowpass(voice * rattle, 600)
    breath = bandnoise(n, 200, 1800) * 0.35
    env = np.minimum(1, t / 0.25) * np.minimum(1, (dur - t) / 0.4)
    return norm((voice + breath) * env, -3.0)


for v in range(8):
    encode(step(v), os.path.join(ROOT, "assets/audio/zombie_step/step_%d.ogg" % v))
for v in range(5):
    encode(rumble(v), os.path.join(ROOT, "assets/audio/zombie_rumble/rumble_%d.ogg" % v))
print("zombie sounds written")
