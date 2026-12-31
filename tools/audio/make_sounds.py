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
# ---- street
t = T(6.0); n = rng.normal(size=len(t) + R); w = band(n, 900, 9500) + .6 * band(n, 200, 900); f = np.linspace(0, 1, R); x = w[:len(t)].copy(); x[:R] = x[:R] * np.sqrt(f) + w[len(t):] * np.sqrt(1 - f)
for _ in range(700):
    i = rng.integers(0, len(t) - 900); x[i:i + 900] += rng.uniform(.5, 3) * np.sin(2 * np.pi * rng.uniform(900, 3200) * np.arange(900) / R) * np.exp(-np.arange(900) / 110)
save("rain", x, .35)
for i in range(3):
    t = T(.2); save(f"step_{i + 1}", band(rng.normal(size=len(t)), 150, 1400) * np.exp(-t * 34) + .5 * band(rng.normal(size=len(t)), 1500, 6000) * np.exp(-np.abs(t - .03) * 60), .4)
t = T(.9); save("door", np.sin(2 * np.pi * np.cumsum(230 + 90 * np.sin(9 * t) + 60 * t) / R) * np.sign(np.sin(2 * np.pi * 37 * t)) * np.exp(-t * 3) * .4 + np.where(t > .7, band(rng.normal(size=len(t)), 80, 900) * np.exp(-np.clip(t - .7, 0, 9) * 40), 0) * 2, .4)
t = T(2.2); save("kettle", band(rng.normal(size=len(t)), 300, 3000) * np.clip(t, 0, 1) * .5 + np.sin(2 * np.pi * np.cumsum(1500 + 700 * np.clip(t - .8, 0, 1)) / R) * np.clip(t - .8, 0, 1) * .5, .35)
t = T(.7); save("sneeze", band(rng.normal(size=len(t)), 500, 5000) * (np.exp(-((t - .12) / .07) ** 2) * .35 + np.where(t > .3, np.exp(-np.clip(t - .3, 0, 9) * 14), 0)) + np.where(t > .3, np.sin(2 * np.pi * (260 - 120 * t) * t), 0) * np.exp(-np.clip(t - .3, 0, 9) * 12) * .4, .6)
# ---- a small, tired jazz band: four stems that play together, so any one of them can fail to turn up
BPM = 96; B = 60 / BPM; BARS = 8; L = int(R * B * 4 * BARS); hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def put(tr, at, y):
    i = int(at * R); idx = (np.arange(len(y)) + i) % L; np.add.at(tr, idx, y)
bass, drums, piano, horn = (np.zeros(L) for _ in range(4))
roots = [(38, "m"), (43, "7"), (36, "m"), (41, "7"), (38, "h"), (43, "7"), (36, "m"), (43, "7")]         # D G C F / D G C G, minor and smoky
third = {"m": 3, "7": 4, "h": 3}; fifth = {"m": 7, "7": 7, "h": 6}
for b, (r0, q) in enumerate(roots):
    nxt = roots[(b + 1) % 8][0]
    for k, m in enumerate([r0, r0 + third[q], r0 + fifth[q], nxt + (1 if b % 2 else -1)]):
        t = T(B * 1.05); y = (np.sin(2 * np.pi * hz(m) * t) + .5 * np.sin(4 * np.pi * hz(m) * t) * np.exp(-t * 6) + .15 * rng.normal(size=len(t)) * np.exp(-t * 160)) * np.exp(-t * 3.2)
        put(bass, b * 4 * B + k * B + rng.uniform(0, .012), y)
    for k in range(4):
        t = T(.32); ride = band(rng.normal(size=len(t)), 5500, 12000) * np.exp(-t * 13); put(drums, (b * 4 + k) * B, ride * .5)
        if k % 2:
            put(drums, (b * 4 + k + .66) * B, ride * .3); t = T(.3); put(drums, (b * 4 + k) * B, band(rng.normal(size=len(t)), 900, 6000) * np.exp(-((t - .06) / .07) ** 2) * .6)
    for at in ([.0, 2.66] if b % 2 else [1.66, 3.0]):
        for m in [r0 + 24 + third[q], r0 + 24 + 10, r0 + 36 + 2, r0 + 36 + fifth[q]]:
            t = T(.55); put(piano, (b * 4 + at) * B + rng.uniform(0, .015), sum(np.sin(2 * np.pi * hz(m) * (h + 1) * (1 + .0006 * h) * t) / (h + 1) ** 1.7 for h in range(5)) * np.exp(-t * 7) * .35)
tune = [(0, 65, 1.5), (1.66, 64, .8), (2.66, 62, 1.8), (6, 59, .6), (6.66, 62, .6), (7.33, 65, 1.6), (9.66, 63, 1), (11, 60, 2.4), (14.66, 58, .6), (15.33, 57, 2), (17.66, 65, .6), (18.33, 68, 1.4), (20, 67, 1), (21.66, 65, .8), (22.66, 62, 1.6), (25, 63, .7), (25.66, 60, 2.6), (30, 59, 1.6)]
for at, m, d in tune:
    t = T(d * B); f0 = hz(m) * (1 - .05 * np.exp(-t * 14)) * (1 + .007 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 2.2, 0, 1)); ph = 2 * np.pi * np.cumsum(f0) / R
    y = band(np.sin(ph + (1.7 + .8 * np.sin(2 * np.pi * .9 * t)) * np.sin(ph)) + .05 * rng.normal(size=len(t)), 420, 2600) * np.minimum(1, t * 22) * np.minimum(1, (t[-1] - t) * 9)
    put(horn, at * B, y)
H = R // 2
for name, x, g in [("bass", bass, .6), ("drums", drums, .28), ("piano", piano, .35), ("horn", horn, .42)]:
    y = np.convolve(x, np.ones(2) / 2, "same")[::2]; y = y / np.abs(y).max() * g; w = wave.open(f"{out}/band_{name}.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(H); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()
# ---- the car and the law
t = T(1.0); rng = np.random.default_rng(8); x = sum(np.sin(2 * np.pi * 38 * k * t + rng.uniform(0, 6)) / k ** .8 for k in range(1, 14)); n = band(rng.normal(size=R * 2), 100, 900); f = np.linspace(0, 1, R); n = n[:R] * np.sqrt(f) + n[R:] * np.sqrt(1 - f)
save("engine", np.tanh(x * .8) * (1 + .35 * np.sin(2 * np.pi * 19 * t)) + n * .35 * (1 + np.sin(2 * np.pi * 19 * t)), .4)
t = T(1.1); save("crash", band(rng.normal(size=len(t)), 60, 1500) * np.exp(-t * 9) + sum(np.sin(2 * np.pi * fr * t) * np.exp(-t * rng.uniform(4, 11)) * .22 for fr in (312, 497, 811, 1290, 1733)) + np.where(t > .25, band(rng.normal(size=len(t)), 2500, 9000), 0) * np.exp(-np.clip(t - .25, 0, 9) * 9) * .5, .75)
t = T(1.2); save("whistle", np.sin(2 * np.pi * np.cumsum(2350 + 160 * np.sign(np.sin(2 * np.pi * 27 * t))) / R) * np.minimum(1, t * 40) * np.minimum(1, (1.2 - t) * 8) + .3 * band(rng.normal(size=len(t)), 2000, 5000) * .5, .4)
