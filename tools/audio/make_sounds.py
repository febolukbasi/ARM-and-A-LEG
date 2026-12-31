"""Makes the game's first sound effects from scratch (no samples, no licences needed). Usage: python make_sounds.py OUT_DIR"""
import sys, wave
import numpy as np
from scipy.signal import butter, sosfilt
R = 44100; rng = np.random.default_rng(4); out = sys.argv[1]
T = lambda s: np.arange(int(R * s)) / R
def band(x, lo, hi): return sosfilt(butter(2, [lo, hi], "band", fs=R, output="sos"), x)
def save(name, x, peak=.8):
    x = x / np.abs(x).max() * peak; n = min(200, len(x)); x[-n:] *= np.linspace(1, 0, n)
    w = wave.open(f"{out}/{name}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
def bubble(t, f0, f1, d): return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * np.clip(t / d, 0, 1)) / R) * np.exp(-t / d * 3) * (t < d * 2)
for i in range(3):                                         # wet pop as a part comes off
    t = T(.5); x = band(rng.normal(size=len(t)), 300, 2400) * np.exp(-t * 14) * (.5 + .5 * np.sin(2 * np.pi * (28 + 9 * i) * t) ** 2)
    for k in range(9): x += np.roll(bubble(t, rng.uniform(140, 420), rng.uniform(500, 1300), rng.uniform(.02, .06)), int(R * rng.uniform(0, .3))) * .35
    save(f"squelch_{i + 1}", x + np.sin(2 * np.pi * 90 * t * np.exp(-t * 3)) * np.exp(-t * 22))
t = T(.22); save("thud", np.sin(2 * np.pi * (95 - 160 * t) * t) * np.exp(-t * 20) + .25 * band(rng.normal(size=len(t)), 200, 900) * np.exp(-t * 45))
t = T(.12); save("card", band(rng.normal(size=len(t)), 1800, 9000) * (np.exp(-t * 60) + .5 * np.exp(-(t - .04) ** 2 * 60000)), .5)
t = T(.10); save("stitch", band(rng.normal(size=len(t)), 900, 5200) * np.exp(-((t - .035) / .02) ** 2), .5)
t = T(1.0); beat = lambda a, f: np.where(t > a, np.sin(2 * np.pi * f * (t - a)) * np.exp(-np.clip(t - a, 0, 9) * 22), 0)
tick = np.where(t > .02, band(rng.normal(size=len(t)), 3000, 8000) * np.exp(-np.clip(t - .02, 0, 9) * 190), 0)
save("loaner_heart", beat(0, 58) + .7 * beat(.24, 50) + .35 * tick, .6)                                # loops at 60 beats a minute, with a tick
t = T(1.3); save("win", sum(np.where(t > a, np.sin(2 * np.pi * f * t + 2.2 * np.sin(2 * np.pi * f * t)) * np.exp(-np.clip(t - a, 0, 9) * 5), 0) for a, f in [(0, 233), (.13, 294), (.26, 349), (.45, 466)]), .5)
t = T(1.1); save("lose", sum(np.where((t > a) & (t < a + .34), np.sin(2 * np.pi * f * (1 - .05 * (t - a)) * t + 2 * np.sin(2 * np.pi * f * t)), 0) * np.exp(-np.clip(t - a, 0, 9) * 3) for a, f in [(0, 196), (.32, 185), (.64, 174)]), .4)
# room tone: a low hum, a buzzing lamp and rain on a window, loops
t = T(8.0); n = band(rng.normal(size=len(t) + R), 400, 5000); f = np.linspace(0, 1, R); rain = n[:len(t)].copy(); rain[:R] = rain[:R] * np.sqrt(f) + n[len(t):] * np.sqrt(1 - f)
save("room", .05 * rain + .10 * np.sin(2 * np.pi * 50 * t) + .03 * np.sin(2 * np.pi * 150 * t) * (1 + .3 * np.sin(2 * np.pi * .5 * t)), .22)
