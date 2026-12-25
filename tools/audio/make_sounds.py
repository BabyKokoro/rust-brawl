"""Creates the basic driving sounds from scratch. Needs numpy.

Usage: python3 tools/audio/make_sounds.py
"""
import os, wave
import numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio"); os.makedirs(OUT, exist_ok=True)
R = 22050; rng = np.random.default_rng(7)

def save(name, x, peak=.85):
    x = x / np.max(np.abs(x)) * peak
    with wave.open(os.path.join(OUT, name), "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((x * 32767).astype("<i2").tobytes())

def band(n, lo, hi, tilt=0.0):
    """Looping noise between two frequencies, made in the frequency domain."""
    s = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / R); g = np.exp(-np.clip((lo - f) / (lo * .3 + 1), 0, None) ** 2) * np.exp(-np.clip((f - hi) / (hi * .3), 0, None) ** 2)
    return np.fft.irfft(s * g * (np.maximum(f, 20) / 200.0) ** tilt, n) * 30

# V8 engine: eight uneven exhaust pulses over two crank turns, repeated in a loop
cycle = R // 14; cycles = 28; n = cycle * cycles; x = np.zeros(n + R)
gaps = np.array([0, .118, .252, .371, .5, .632, .742, .879]); level = np.array([1, .78, .92, .7, 1, .74, .95, .68])
t = np.arange(int(.075 * R)) / R
for c in range(cycles):
    for g, l in zip(gaps, level):
        at = int((c + g + rng.normal(0, .003)) * cycle); a = l * rng.uniform(.88, 1.1)
        pulse = np.exp(-t * 62) * (np.sin(2 * np.pi * 78 * t) + .55 * np.sin(2 * np.pi * 156 * t + .4) + .3 * np.sin(2 * np.pi * 271 * t)) + .30 * np.exp(-t * 120) * rng.standard_normal(len(t))
        x[at:at + len(t)] += a * pulse
x[:R] += x[n:n + R]; x = x[:n]
x = np.tanh(x * 1.5) + .05 * band(n, 300, 2500)
save("engine_loop.wav", x)

n = int(1.6 * R); tt = np.arange(n) / R
w = band(n, 700, 1500) * (1 + .35 * np.sin(2 * np.pi * 21.25 * tt)); tone = sum(np.sin(2 * np.pi * f * tt + 1.6 * np.sin(2 * np.pi * m * tt)) for f, m in ((880, 5), (1190, 7.5), (1435, 10)))
save("skid_loop.wav", w / np.std(w) + .5 * tone, .7)

w = band(n, 120, 5200, -.35); hiss = band(n, 2500, 7000)
save("turbo_loop.wav", w / np.std(w) * (1 + .2 * np.sin(2 * np.pi * 30 * tt)) + .4 * hiss / np.std(hiss), .75)

n = int(.7 * R); tt = np.arange(n) / R; x = np.exp(-tt * 16) * np.sin(2 * np.pi * (95 * tt - 40 * tt ** 2)) * 1.6 + np.exp(-tt * 34) * rng.standard_normal(n) * 1.2
for f, d, a in ((412, 9, .32), (683, 12, .28), (1127, 15, .22), (1840, 20, .16), (2710, 26, .12)): x += a * np.exp(-tt * d) * np.sin(2 * np.pi * f * tt + rng.uniform(0, 6))
save("impact.wav", np.tanh(x * 1.2) * np.minimum(1, (n - np.arange(n)) / 800))
