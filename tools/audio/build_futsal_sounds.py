# D-198 synthesized futsal sounds (CC0, made here): ball kicks / touches, post ping, net swish, referee whistle.
import numpy as np, wave, os, sys
SR = 44100
out = sys.argv[1]
rng = np.random.default_rng(198)
def save(name, x, idx=0):
    d = os.path.join(out, name); os.makedirs(d, exist_ok=True)
    x = x / max(1e-6, np.abs(x).max()) * 0.85
    pcm = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(d, f"{name}_{idx}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
def env(n, a, d):
    t = np.arange(n) / SR
    return np.minimum(1, t / a) * np.exp(-t / d)
def thump(f0, dur, noise, click, decay):
    n = int(SR * dur); t = np.arange(n) / SR
    f = f0 * (1 + 1.5 * np.exp(-t / 0.012))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.001, decay)
    nz = rng.normal(0, 1, n); nz = np.convolve(nz, np.ones(6) / 6, "same")
    snap = nz * env(n, 0.0005, click)
    return body + snap * noise
for i in range(3):
    save("futsal_kick", thump(95 + i * 12, 0.35, 0.9, 0.012, 0.07), i)
    save("futsal_pass", thump(120 + i * 15, 0.25, 0.6, 0.008, 0.05), i)
    save("futsal_touch", thump(160 + i * 20, 0.15, 0.35, 0.004, 0.03) * 0.5, i)
# post: metallic ping
n = int(SR * 1.2); t = np.arange(n) / SR
ping = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / dd) * a for f, dd, a in [(720, 0.5, 1), (1830, 0.3, .6), (3110, 0.18, .4), (4420, 0.1, .3)])
save("futsal_post", ping + thump(110, 1.2, 0.5, 0.006, 0.04) * 0.6)
# net swish: band noise with a soft rise and fall
n = int(SR * 0.7); nz = rng.normal(0, 1, n)
k = np.ones(20) / 20; sw = nz - np.convolve(nz, k, "same")
e = np.sin(np.pi * np.clip(np.arange(n) / n, 0, 1)) ** 1.5
save("futsal_net", sw * e + thump(90, 0.7, 0.2, 0.01, 0.06) * 0.5)
# whistle: pea whistle ~ 3.1 kHz with the pea's trill
n = int(SR * 0.9); t = np.arange(n) / SR
trill = 1 + 0.035 * np.sin(2 * np.pi * 38 * t)
f = 3150 * trill
wh = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(2 * np.pi * 2 * np.cumsum(f) / SR)
wh *= (0.75 + 0.25 * np.sin(2 * np.pi * 38 * t)) * np.minimum(1, t / 0.02) * np.minimum(1, (0.9 - t) / 0.08)
wh += rng.normal(0, 0.05, n) * np.minimum(1, t / 0.02)
save("futsal_whistle", wh)
print("ok")
