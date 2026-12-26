"""build_prop_sounds.py - D-153..D-156 synthesized one-shot / loop sounds for the street-detail round (our own,
no third-party recordings): glass_break, can_hit, prop_thud (D-153 physics props), fire_loop, steam_loop, drip
(D-154 fire / steam / water), door_slam, shelf_crash (D-155 zombie-driven motion), cap_pickup (D-156 bottle caps).
Writes 16-bit mono 44.1 kHz WAVs to assets/audio/<event>/<event>_<n>.wav (a few variants each).
Usage: python3 tools/audio/build_prop_sounds.py <project root>"""
import os
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(1153)
ROOT = sys.argv[1] if len(sys.argv) > 1 else "."


def save(event, n, x):
    d = os.path.join(ROOT, "assets", "audio", event)
    os.makedirs(d, exist_ok=True)
    x = np.clip(x / max(1e-6, np.max(np.abs(x))) * 0.85, -1, 1)
    with wave.open(os.path.join(d, "%s_%d.wav" % (event, n)), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack, decay):
    e = np.ones(n)
    a = max(1, int(attack * SR))
    e[:a] = np.linspace(0, 1, a)
    e[a:] = np.exp(-np.arange(n - a) / (decay * SR))
    return e


def ping(f, dur, decay, amp=1.0):
    tt = t(dur)
    return amp * np.sin(2 * np.pi * f * tt) * np.exp(-tt / decay)


def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, mode="same")


for v in range(3):
    # glass: a crack, then a shower of high tinkles
    n = int(SR * 1.2)
    x = rng.standard_normal(n) * env(n, 0.001, 0.05) * 0.8
    x -= lowpass(x, 6)
    for k in range(40):
        s = int(rng.uniform(0.0, 0.8) * SR)
        p = ping(rng.uniform(3000, 9000), 0.15, rng.uniform(0.01, 0.04), rng.uniform(0.1, 0.5))
        x[s:s + len(p)] += p[: n - s]
    save("glass_break", v, x)
    # can: a hollow metal tick with a short ring and a bounce
    x = np.zeros(int(SR * 0.5))
    for b, (start, amp) in enumerate([(0.0, 1.0), (rng.uniform(0.12, 0.2), 0.5), (rng.uniform(0.26, 0.34), 0.25)]):
        s = int(start * SR)
        f = rng.uniform(1800, 2600)
        p = ping(f, 0.15, 0.03, amp) + ping(f * 2.7, 0.15, 0.015, amp * 0.5)
        nz = rng.standard_normal(len(p)) * np.exp(-np.arange(len(p)) / (0.004 * SR)) * amp * 0.6
        x[s:s + len(p)] += (p + nz)[: len(x) - s]
    save("can_hit", v, x)
    # thud: low knock of wood / cardboard on the ground
    n = int(SR * 0.4)
    x = lowpass(rng.standard_normal(n), 40) * env(n, 0.002, 0.05) * 3 + ping(rng.uniform(90, 140), 0.4, 0.06)
    save("prop_thud", v, x)
    # door slam: a sharp wooden bang + low boom + rattle
    n = int(SR * 0.9)
    x = rng.standard_normal(n) * env(n, 0.001, 0.02) + ping(rng.uniform(70, 95), 0.9, 0.15) * 1.5
    x += lowpass(rng.standard_normal(n), 8) * env(n, 0.05, 0.15) * 0.3
    save("door_slam", v, x)
    # shelf crash: a heavy thump then cans / junk clattering
    n = int(SR * 1.6)
    x = ping(rng.uniform(60, 80), 1.6, 0.2) * 1.5 + lowpass(rng.standard_normal(n), 30) * env(n, 0.002, 0.12) * 3
    for k in range(18):
        s = int(rng.uniform(0.05, 1.2) * SR)
        p = ping(rng.uniform(700, 2600), 0.12, rng.uniform(0.01, 0.03), rng.uniform(0.2, 0.7))
        x[s:s + len(p)] += p[: n - s]
    save("shelf_crash", v, x)
    # drip: a tiny plip
    n = int(SR * 0.15)
    tt = t(0.15)
    f = rng.uniform(900, 1400) * (1 + 1.5 * np.exp(-tt / 0.01))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 0.02)
    save("drip", v, x)
    # bottle cap pickup: two quick bright metal clinks
    x = np.zeros(int(SR * 0.25))
    for start in (0.0, 0.06):
        p = ping(rng.uniform(4200, 5200), 0.15, 0.02, 1.0) + ping(rng.uniform(6500, 7500), 0.15, 0.012, 0.5)
        s = int(start * SR)
        x[s:s + len(p)] += p[: len(x) - s]
    save("cap_pickup", v, x)

# Loops (2 s, seamless by crossfading the ends): fire crackle and steam hiss.
for v in range(2):
    n = SR * 2
    roar = lowpass(rng.standard_normal(n + SR // 2), 60) * 2.0
    x = roar[:n]
    for k in range(60):
        s = int(rng.uniform(0, 1.95) * SR)
        p = rng.standard_normal(int(SR * 0.008)) * rng.uniform(0.3, 1.0)
        x[s:s + len(p)] += p
    fade = SR // 4
    x[:fade] = x[:fade] * np.linspace(0, 1, fade) + roar[n:n + fade] * np.linspace(1, 0, fade)
    save("fire_loop", v, x)
    hiss = rng.standard_normal(n + SR // 2)
    hiss = hiss - lowpass(hiss, 3)
    x = hiss[:n] * (0.8 + 0.2 * np.sin(2 * np.pi * 0.5 * t(2.0)))
    x[:fade] = x[:fade] * np.linspace(0, 1, fade) + hiss[n:n + fade] * np.linspace(1, 0, fade) * 0.8
    save("steam_loop", v, x)
print("prop sounds written")
