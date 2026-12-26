# D-200 synthesized casino sounds (CC0, made here): card snap, chip clicks, roulette ball rolling / dropping in, slot
# reel stop clunk, slot win chime. Usage: python3 build_casino_sounds.py <assets/audio dir>
import numpy as np, wave, os, sys
SR = 44100
out = sys.argv[1]
rng = np.random.default_rng(200)
def save(name, x, idx=0):
    d = os.path.join(out, name); os.makedirs(d, exist_ok=True)
    x = x / max(1e-6, np.abs(x).max()) * 0.8
    with wave.open(os.path.join(d, f"{name}_{idx}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(1, t / a) * np.exp(-t / d)
def click(f, dur, dec):
    n = int(SR * dur); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) * 0.6 + rng.normal(0, 1, n) * 0.5) * env(n, 0.0003, dec)
for i in range(3):  # card: papery snap
    n = int(SR * 0.12); nz = rng.normal(0, 1, n); nz = nz - np.convolve(nz, np.ones(8) / 8, "same")
    save("casino_card", nz * env(n, 0.001, 0.02 + i * 0.005), i)
for i in range(3):  # chips: a few clay clicks
    x = np.zeros(int(SR * 0.35))
    for k in range(3 + i):
        c = click(3800 + rng.uniform(-500, 500), 0.05, 0.006)
        o = int(SR * (0.03 * k + rng.uniform(0, 0.02)))
        x[o:o + c.size] += c[:x.size - o]
    save("casino_chips", x, i)
n = int(SR * 3.0); t = np.arange(n) / SR  # ball rolling: rumble with a rotating ripple, fading
nz = rng.normal(0, 1, n); nz = np.convolve(nz, np.ones(30) / 30, "same")
roll = nz * (0.6 + 0.4 * np.sin(2 * np.pi * (3.0 - t * 0.6) * t)) * np.minimum(1, t / 0.2) * np.minimum(1, (3.0 - t) / 0.5)
save("casino_ball", roll)
x = np.zeros(int(SR * 1.2))  # ball dropping in: bouncing clicks
tt = 0.0
for k in range(7):
    c = click(2600 + k * 120, 0.06, 0.01) * (1.0 - k * 0.12)
    o = int(SR * tt); x[o:o + c.size] += c[:x.size - o]; tt += 0.18 * (0.75 ** k)
save("casino_ball_drop", x)
for i in range(2):  # reel stop: mechanical clunk
    n = int(SR * 0.2); t = np.arange(n) / SR
    save("casino_reel_stop", np.sin(2 * np.pi * (180 + i * 30) * t) * env(n, 0.001, 0.04) + click(1200, 0.2, 0.01) * 0.5, i)
n = int(SR * 1.4); t = np.arange(n) / SR  # win chime: rising bell arpeggio
x = np.zeros(n)
for k, f in enumerate([784, 988, 1175, 1568]):
    o = int(SR * 0.12 * k); m = n - o; tk = np.arange(m) / SR
    x[o:] += (np.sin(2 * np.pi * f * tk) + 0.3 * np.sin(2 * np.pi * 2.76 * f * tk)) * np.exp(-tk / 0.4)
save("casino_win", x)
print("ok")
