# make_ladder_step.py - D-219: four short hand / boot on steel rung clinks (synthesised: a few damped bar modes + a soft leather thud).
# Run: python3 tools/audio/make_ladder_step.py assets/audio/ladder_step
import sys, wave, numpy as np
out = sys.argv[1]; sr = 44100; rng = np.random.default_rng(219)
for n in range(4):
    t = np.arange(int(sr * 0.32)) / sr
    f0 = 410 * (1 + 0.09 * n)
    y = sum(a * np.sin(2 * np.pi * f0 * k * t + rng.random() * 6) * np.exp(-t * d) for k, a, d in [(1, .5, 22), (2.76, .32, 34), (5.4, .16, 55), (8.9, .06, 90)])
    nz = rng.standard_normal(len(t)); nz = np.convolve(nz, np.ones(60) / 60, 'same') * 6
    y = y * 0.5 + nz * np.exp(-t * 70) * 0.8
    y *= np.minimum(t / 0.0015, 1) * np.minimum((t[-1] - t) / 0.03, 1)
    y = np.clip(y / np.abs(y).max() * 0.8, -1, 1)
    w = wave.open(f"{out}/ladder_step_{n+1}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
    w.writeframes((y * 32767).astype('<i2').tobytes()); w.close()
