# D-219 sounds of Dorn's railgun and his transmitter, all synthesised here (ours, CC0): rail_hum (a seamless 2 s loop, pitch raised by
# RailHum), railgun_dorn_ready (relay click and a bell), railgun_dorn_fire (crack, a thump you feel, ringing rails, thunder rolling off),
# relay_on (switch, capacitor whine, a short data chirp), broadcast_loop (2 s seamless: carrier and slow keyed tones, for the mast).
# Usage: python3 build_railgun_sounds.py <project dir>. Depends on: numpy, scipy, ffmpeg (libvorbis).
import sys, os, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
P = sys.argv[1]; SR = 44100; rng = np.random.default_rng(219)
def flt(x, f, kind, o=2): return sosfilt(butter(o, f, kind, fs=SR, output="sos"), x)
def T(s): return np.arange(int(s * SR)) / SR
def sweep(f): return np.sin(2 * np.pi * np.cumsum(f) / SR)
def save(name, x, peak=0.85, loop=False):
    d = os.path.join(P, "assets/audio", name); os.makedirs(d, exist_ok=True); x = x / np.abs(x).max() * peak
    if not loop: f = int(.02 * SR); x[-f:] *= np.linspace(1, 0, f)
    tmp = "/tmp/r_%s.wav" % name
    with wave.open(tmp, "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())
    out = os.path.join(d, name + "_0.ogg"); subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out], check=True); os.remove(tmp)
    print("%-20s %.1f s rms %.1f dB %d kB" % (name, len(x) / SR, 20 * np.log10(np.sqrt(np.mean(x ** 2))), os.path.getsize(out) // 1024))
def loopnoise(n, lo, hi):  # periodic noise: random phases in the band
    f = np.fft.rfftfreq(n, 1 / SR); s = np.where((f > lo) & (f < hi), 1.0, 0) * np.exp(2j * np.pi * rng.random(len(f))); x = np.fft.irfft(s, n); return x / np.abs(x).max()
t = T(2.0); n = len(t)  # whole cycles in 2 s, so it loops without a seam
hum = sum(np.sin(2 * np.pi * f * t + p) * a for f, a, p in ((120, .5, 0), (240, .3, 1), (360, .18, 2), (720, .2, .4), (721, .2, 1.4), (1440, .11, 0), (1443.5, .11, 2), (2880, .05, 1)))
save("rail_hum", hum * (1 + .12 * np.sin(2 * np.pi * 15 * t)) + .10 * loopnoise(n, 2500, 7000), .6, True)
t = T(.45); save("railgun_dorn_ready", flt(rng.normal(0, 1, len(t)), [900, 5000], "bandpass") * np.exp(-t / .004) + .35 * np.sin(2 * np.pi * 1760 * t) * np.exp(-t / .09) + .2 * np.sin(2 * np.pi * 2637 * t) * np.exp(-t / .12), .6)
t = T(3.2); N = lambda: rng.normal(0, 1, len(t))
crack = flt(N(), 1800, "high") * np.exp(-t / .006) * 1.6 + flt(N(), [500, 6000], "bandpass") * np.exp(-t / .028)
thump = sweep(38 + 150 * np.exp(-t / .03)) * np.exp(-t / .2) * 1.7
zap = sweep(5200 * np.exp(-t / .07) + 180) * np.exp(-t / .09) * .5
ring = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in ((1130, .5), (1874, .38), (2690, .3), (3911, .2))) * .1 * np.minimum(1, t / .004)
roll = flt(N(), 260, "low") * (np.exp(-t / .75)) * np.minimum(1, t / .05) * 2.4
x = np.tanh((crack + thump + zap) * 1.5) + ring + roll * .5
ir = flt(rng.normal(0, 1, int(1.6 * SR)), 2400, "low") * np.exp(-np.arange(int(1.6 * SR)) / SR / .4); ir[int(.21 * SR)] += 5; ir[int(.48 * SR)] += 3; ir /= np.sqrt((ir ** 2).sum())
save("railgun_dorn_fire", (x + .16 * fftconvolve(x, ir)[:len(x)]), .97)
t = T(1.9); o = flt(rng.normal(0, 1, len(t)), [700, 4200], "bandpass") * (np.exp(-t / .006) + .7 * (t > .13) * np.exp(-np.clip(t - .13, 0, 9) / .005)) * 1.3
o += .25 * sweep(300 + 900 * np.minimum(1, t / .8) ** 2) * np.minimum(1, t / .2) * (t < .95)
for i, f in enumerate((1200, 1200, 1650, 2200, 1650)): u = np.clip(t - 1.05 - i * .1, 0, 9); o += .3 * np.sin(2 * np.pi * f * t) * (u > 0) * (u < .07)
save("relay_on", o, .7)
t = T(4.0); n = len(t); key = np.zeros(n)
for a, b in ((0, .5), (.75, 1.0), (1.25, 1.5), (2.0, 2.5), (2.75, 3.25), (3.4, 3.5)): key += ((t >= a) & (t < b))
key = np.convolve(key, np.hanning(600) / np.hanning(600).sum(), "same"); save("broadcast_loop", (np.sin(2 * np.pi * 620 * t) + .4 * np.sin(2 * np.pi * 930 * t)) * key * .5 + .14 * np.sin(2 * np.pi * 60 * t) + .16 * loopnoise(n, 400, 2600) * (1 + .5 * np.sin(2 * np.pi * .5 * t)), .5, True)
