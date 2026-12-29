#!/usr/bin/env python3
"""Sounds of the bomb crater and The Yield (D-224 C), all synthesized here (no recordings), mono 44.1 kHz:
geiger_click, crater_bubble_loop, crater_boil, crater_burst, crater_wave_warn, crater_wave, boulder_land, yield_roar.
Usage: python3 tools/audio/build_crater_sounds.py <assets/audio folder>. Needs numpy, scipy, ffmpeg."""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
rng = np.random.default_rng(224)


def t(s): return np.arange(int(s * SR)) / SR
def noise(s): return rng.standard_normal(int(s * SR))
def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [max(lo, 5) / (SR / 2), min(hi, 20000) / (SR / 2)], "band", output="sos"), x)
def low(x, f, order=2): return sosfilt(butter(order, f / (SR / 2), "low", output="sos"), x)
def env(n, a, d, curve=3.0):
    k = np.arange(n) / SR
    return np.clip(k / max(a, 1e-4), 0, 1) * np.exp(-np.maximum(k - a, 0) * curve / d)


def hall(x, seconds=1.6, wet=0.3, f=2600):
    """A wide hole in the ground: a few late echoes from the far wall and a dark tail."""
    ir = low(noise(seconds), f) * np.exp(-t(seconds) * 5.0 / seconds)
    for at, g in ((0.13, 1.6), (0.21, 1.1), (0.34, 0.8)):
        ir[int(at * SR):int(at * SR) + 60] += g * np.hanning(60) * 6
    ir /= np.sqrt((ir ** 2).sum())
    y = np.concatenate([x, np.zeros(int(seconds * SR))])
    return y + wet * fftconvolve(y, ir)[:len(y)]


def save(folder, name, k, x, peak=0.85):
    x = np.asarray(x, float)
    x = x - x.mean()
    n = min(len(x), 400)
    x[-n:] *= np.linspace(1, 0, n)
    x = x / (np.abs(x).max() + 1e-9) * peak
    d = os.path.join(folder, name)
    os.makedirs(d, exist_ok=True)
    write(os.path.join(d, f"{name}_{k}"), x)


def write(path, x):
    with wave.open(path + ".wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    if len(x) > SR // 2:   # the long ones as ogg; the clicks stay wav
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path + ".wav", "-c:a", "libvorbis", "-q:a", "5", path + ".ogg"], check=True)
        os.remove(path + ".wav")


def bubble(f0, s, rise=1.7):
    """One bubble: a sine whose pitch climbs as it nears the surface."""
    k = t(s)
    f = f0 * (1 + (rise - 1) * (k / s) ** 2)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(k), 0.004, s, 4.5)


def bubbles(s, per_s, lo, hi, out=None):
    x = np.zeros(int((s + 0.5) * SR)) if out is None else out
    for _ in range(int(s * per_s)):
        b = bubble(np.exp(rng.uniform(np.log(lo), np.log(hi))), rng.uniform(0.05, 0.22), rng.uniform(1.2, 2.2)) * rng.uniform(0.2, 1.0) ** 2
        at = int(rng.uniform(0, s) * SR)
        x[at:at + len(b)] += b[:len(x) - at]
    return x


def fit(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]


def growl(s, f0, bend, rough, seed):
    """A big chest: a buzzing source with a slow flutter through three moving throat resonances."""
    r = np.random.default_rng(seed)
    k = t(s)
    wob = low(r.standard_normal(len(k)), 14); wob /= np.abs(wob).max()
    f = f0 * np.interp(k / s, np.linspace(0, 1, len(bend)), bend) * (1 + 0.07 * wob)
    ph = np.cumsum(f) / SR
    saw = 2 * (ph % 1) - 1
    sub = 2 * ((ph * 0.5) % 1) - 1
    flutter = 1 - rough * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * np.cumsum(f * 0.27 + 4 * wob) / SR)))
    flutter = low(flutter, 180)
    src = (0.7 * saw + 0.6 * sub + 0.55 * r.standard_normal(len(k))) * flutter
    y = 1.0 * band(src, 90, 260) + 0.9 * band(src, 330, 720) + 0.55 * band(src, 950, 1700) + 0.2 * band(src, 2300, 3600)
    e = np.interp(k / s, [0, 0.07, 0.3, 0.7, 1], [0, 0.8, 1, 0.75, 0])
    return np.tanh(y / (np.abs(y).max() + 1e-9) * 2.6) * e


def main(folder):
    for i in range(4):   # a tube counter's dry tick
        n = int(0.012 * SR)
        x = np.zeros(n); x[2] = 1; x[3] = -0.7
        x = band(np.concatenate([x, np.zeros(600)]), 1700 + 250 * i, 7800) + 0.3 * np.sin(2 * np.pi * (2850 + 130 * i) * np.arange(n + 600) / SR) * np.exp(-np.arange(n + 600) / 60)
        save(folder, "geiger_click", i, x, 0.7)
    s = 9.0   # loop: start and end cross-faded
    x = bubbles(s + 1.0, 9, 60, 420) + 0.55 * bubbles(s + 1.0, 14, 300, 1100)
    x += 0.10 * low(noise(len(x) / SR)[:len(x)], 240) / 0.1 * 0.12
    n, f = int(s * SR), int(0.8 * SR)
    loop = x[:n].copy()
    loop[:f] = loop[:f] * np.linspace(0, 1, f) + x[n:n + f] * np.linspace(1, 0, f)
    d = os.path.join(folder, "crater_bubble_loop"); os.makedirs(d, exist_ok=True)
    loop = loop / np.abs(loop).max() * 0.6
    write(os.path.join(d, "crater_bubble_loop_0"), loop)
    for i in range(2):   # ground about to break: bubbling that hurries, a rising hiss
        s = 1.9
        x = bubbles(s, 30, 70, 380) * np.linspace(0.2, 1, int((s + 0.5) * SR))
        h = band(noise(s + 0.5), 500, 5200) * np.linspace(0, 1, int((s + 0.5) * SR)) ** 2.5 * 0.22
        rum = low(noise(s + 0.5), 70) * np.linspace(0.3, 1, int((s + 0.5) * SR)) * 2.2
        save(folder, "crater_boil", i, x + h + rum, 0.75)
    for i in range(3):   # it breaks: a wet boom, a jet, falling drops
        k = t(2.0)
        boom = np.sin(2 * np.pi * np.cumsum(38 + 85 * np.exp(-k * 13)) / SR) * env(len(k), 0.003, 0.55)
        jet = band(noise(2.0), 260, 3400) * env(len(k), 0.02, 0.8) * 0.75
        x = 1.25 * boom + jet
        x += 0.5 * fit(bubbles(1.4, 34, 250, 1500), len(x)) * np.linspace(0.2, 1, len(x)) * env(len(k), 0.25, 1.3, 2)
        save(folder, "crater_burst", i, hall(np.tanh(x * 1.6), 1.2, 0.25), 0.9)
    k = t(3.6)   # the pool gathers itself: a siren out of the ground, never quite in tune
    f = 58 * 2 ** (np.clip(k / 3.4, 0, 1) ** 1.6 * 1.9)
    x = sum(a * np.sin(2 * np.pi * np.cumsum(f * m * (1 + 0.006 * np.sin(2 * np.pi * v * k))) / SR) for m, a, v in ((1, 1, 5.1), (1.503, 0.6, 6.3), (2.01, 0.5, 4.2), (3.03, 0.28, 7.0)))
    x = np.tanh(x * 1.3) * (0.15 + 0.85 * (k / 3.6) ** 1.3)
    x += band(noise(3.6), 300, 4200) * (k / 3.6) ** 4 * 0.45 + 0.4 * fit(bubbles(3.1, 30, 60, 300), len(k)) * (k / 3.6)
    save(folder, "crater_wave_warn", 0, hall(x, 1.0, 0.25), 0.85)
    k = t(2.6)   # and lets go
    x = 1.4 * np.sin(2 * np.pi * np.cumsum(30 + 70 * np.exp(-k * 8)) / SR) * env(len(k), 0.004, 1.0)
    sweep = noise(2.6)
    parts = [band(sweep, a, b) for a, b in ((1800, 5200), (700, 2100), (240, 800))]
    x += sum(p * np.exp(-((k - c) / 0.33) ** 2) * g for p, c, g in zip(parts, (0.25, 0.6, 1.1), (0.7, 0.9, 1.0)))
    save(folder, "crater_wave", 0, hall(np.tanh(x * 1.4), 1.8, 0.35), 0.95)
    for i in range(3):   # two tons of rock on glass
        k = t(1.5)
        x = 1.2 * np.sin(2 * np.pi * np.cumsum(44 + 60 * np.exp(-k * 22)) / SR) * env(len(k), 0.002, 0.35)
        x += band(noise(1.5), 120, 1500) * env(len(k), 0.002, 0.2) * 0.9
        for _ in range(26):
            at = int((rng.random() ** 2 * 1.0 + 0.03) * SR)
            c = np.sin(2 * np.pi * rng.uniform(1900, 6200) * t(0.1)) * np.exp(-t(0.1) * rng.uniform(50, 140)) * rng.uniform(0.04, 0.2)
            x[at:at + len(c)] += c[:len(x) - at]
        for _ in range(9):
            at = int((rng.random() * 0.8 + 0.1) * SR)
            c = band(noise(0.09), 150, 900) * env(int(0.09 * SR), 0.002, 0.06) * rng.uniform(0.2, 0.6)
            x[at:at + len(c)] += c[:len(x) - at]
        save(folder, "boulder_land", i, hall(np.tanh(x * 1.5), 1.0, 0.22), 0.92)
    for i, (s, f0, bend) in enumerate(((2.3, 62, (0.8, 1.35, 1.2, 0.75)), (1.9, 70, (0.9, 1.5, 1.05, 0.6)), (2.6, 56, (0.7, 1.1, 1.45, 0.8)))):
        x = growl(s, f0, bend, 0.75, 40 + i) + 0.45 * growl(s, f0 * 1.52, bend, 0.5, 60 + i)
        x[:int((s) * SR)] += 0.25 * fit(bubbles(s, 26, 90, 500), int(s * SR))
        save(folder, "yield_roar", i, hall(x, 1.6, 0.3), 0.95)


if __name__ == "__main__":
    main(sys.argv[1])
