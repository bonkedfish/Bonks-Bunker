# D-201 a synthesized club loop for Sweet Sensations (CC0, made here): 8 bars of 122 bpm house - kick on the beat,
# clap on 2 and 4, open hats on the off-beats, a sidechained bassline and minor-chord stabs. Loops seamlessly.
# Usage: python3 build_club_music.py <assets/audio dir>  -> club_music/club_music_0.wav
import numpy as np, wave, os, sys
SR = 44100
out = sys.argv[1]
rng = np.random.default_rng(201)
BPM = 122.0
beat = 60.0 / BPM
bars = 8
n = int(SR * beat * 4 * bars)
mix = np.zeros(n)
t_all = np.arange(n) / SR
def add(sig, at):
    o = int(at * SR) % n
    m = min(sig.size, n - o)
    mix[o:o + m] += sig[:m]
    if m < sig.size:
        mix[:sig.size - m] += sig[m:]
def kick():
    k = int(SR * 0.35); t = np.arange(k) / SR
    f = 50 + 110 * np.exp(-t / 0.03)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.16)
def clap():
    k = int(SR * 0.25); t = np.arange(k) / SR
    nz = rng.normal(0, 1, k); nz = nz - np.convolve(nz, np.ones(10) / 10, "same")
    env = sum(np.exp(-np.clip(t - d, 0, None) / 0.012) * (t >= d) for d in (0, 0.011, 0.022)) + np.exp(-t / 0.08) * 0.6
    return nz * env * 0.5
def hat():
    k = int(SR * 0.12); t = np.arange(k) / SR
    nz = rng.normal(0, 1, k); nz = nz - np.convolve(nz, np.ones(3) / 3, "same")
    return nz * np.exp(-t / 0.035) * 0.25
K, C, H = kick(), clap(), hat()
for b in range(bars * 4):
    add(K, b * beat)
    add(H, b * beat + beat * 0.5)
    if b % 2 == 1:
        add(C, b * beat)
# bassline (A minor: A, A, C, G per bar), off-beat 8ths, ducked by the kick
roots = [55.0, 55.0, 65.41, 49.0]
bass = np.zeros(n)
for bar in range(bars):
    f = roots[bar % 4]
    for e in range(8):
        if e % 2 == 0:
            continue
        st = (bar * 4 + e * 0.5) * beat; k = int(SR * beat * 0.45); t = np.arange(k) / SR
        s = np.sign(np.sin(2 * np.pi * f * t)) * 0.4 + np.sin(2 * np.pi * f * t)
        s = np.convolve(s, np.ones(12) / 12, "same") * np.exp(-t / 0.18)
        o = int(st * SR); bass[o:o + k] += s[:n - o]
chords = [[220.0, 261.63, 329.63], [220.0, 261.63, 329.63], [261.63, 329.63, 392.0], [196.0, 246.94, 293.66]]
pad = np.zeros(n)
for bar in range(bars):
    for hit in (0.5, 1.75, 2.5):
        st = (bar * 4 + hit) * beat; k = int(SR * 0.4); t = np.arange(k) / SR
        s = sum(np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t) for f in chords[bar % 4]) * np.exp(-t / 0.12) * 0.18
        o = int(st * SR); pad[o:o + k] += s[:n - o]
duck = 1.0 - 0.7 * np.exp(-((t_all % beat)) / 0.09)
mix += (bass * 0.6 + pad) * duck
mix = np.tanh(mix * 0.9)
d = os.path.join(out, "club_music"); os.makedirs(d, exist_ok=True)
mix = mix / np.abs(mix).max() * 0.85
with wave.open(os.path.join(d, "club_music_0.wav"), "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix * 32767).astype(np.int16).tobytes())
print("ok", n / SR, "s")
