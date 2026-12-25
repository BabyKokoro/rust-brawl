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

# Impacts. Each surface rings at its own frequencies on top of a body thump.
PLATE = (1, 1.58, 2.24, 2.92, 3.46, 4.31, 5.12, 6.35, 7.7, 9.4)


def modes(n, base, ratios, decay, spread, gen):
    """The ringing of a struck object: one fading tone per ratio."""
    tt = np.arange(n) / R
    x = np.zeros(n)
    for k, ratio in enumerate(ratios):
        f = base * ratio * gen.uniform(1 - spread, 1 + spread)
        if f < R * .45:
            x += gen.uniform(.5, 1) / (1 + k * .22) * np.exp(-tt * decay * (1 + .35 * k)) * np.sin(2 * np.pi * f * tt + gen.uniform(0, 6))
    return x


def burst(n, lo, hi, decay, gen, delay=0.0):
    """A short burst of filtered noise."""
    tt = np.arange(n) / R - delay
    f = np.fft.rfftfreq(n, 1 / R)
    shape = np.exp(-np.clip((lo - f) / (lo * .4 + 1), 0, None) ** 2) * np.exp(-np.clip((f - hi) / (hi * .4), 0, None) ** 2)
    x = np.fft.irfft(np.fft.rfft(gen.standard_normal(n)) * shape, n)
    return x / (np.std(x) + 1e-9) * np.where(tt >= 0, np.exp(-np.clip(tt, 0, None) * decay), 0)


def thump(n, start, end, decay):
    """A low knock that drops in pitch."""
    tt = np.arange(n) / R
    f = end + (start - end) * np.exp(-tt * 28)
    return np.exp(-tt * decay) * np.sin(2 * np.pi * np.cumsum(f) / R)


def crunch(n, count, gen, lo=900, hi=6500):
    """Many tiny scrapes close together."""
    x = np.zeros(n)
    for _ in range(count):
        x += gen.uniform(.2, .8) * burst(n, lo * gen.uniform(.6, 1.6), hi, gen.uniform(60, 180), gen, abs(gen.normal(0, .06)))
    return x


def pieces(n, count, gen):
    """Small parts that fall and bounce."""
    x = np.zeros(n)
    short = int(.25 * R)
    for _ in range(count):
        at = int(gen.uniform(.03, .6) * R)
        x[at:at + short] += gen.uniform(.3, 1) * modes(short, gen.uniform(1100, 3200), (1, 1.7, 2.6), 42, .1, gen)[:n - at]
    return x


RECIPES = {
    "metal": (1.1, lambda n, g: 1.5 * thump(n, 130, 44, 9) + modes(n, 88, PLATE, 6.5, .06, g) + .28 * crunch(n, 5, g)),
    "car": (.85, lambda n, g: 1.3 * thump(n, 150, 52, 13) + .55 * modes(n, 210, PLATE, 15, .08, g) + .42 * crunch(n, 9, g)),
    "concrete": (.6, lambda n, g: 1.7 * thump(n, 120, 48, 17) + .55 * burst(n, 120, 1400, 26, g) + .2 * crunch(n, 6, g, 1500, 5000)),
    "wood": (.6, lambda n, g: thump(n, 190, 85, 22) + .9 * modes(n, 240, (1, 1.9, 2.7, 3.9, 5.2), 34, .12, g) + .34 * crunch(n, 8, g, 700, 3800)),
    "barrel": (.9, lambda n, g: .9 * thump(n, 170, 70, 14) + 1.2 * modes(n, 165, (1, 1.34, 2.05, 2.76, 3.9, 5.3, 6.8), 9, .05, g) + .16 * crunch(n, 3, g)),
    "rubber": (.4, lambda n, g: 1.6 * thump(n, 110, 58, 20) + .25 * burst(n, 80, 520, 30, g)),
    "debris": (1.0, lambda n, g: .5 * pieces(n, 12, g)),
}
for name, (seconds, recipe) in RECIPES.items():
    for i in range(2 if name == "rubber" else 3):
        n = int(seconds * R)
        x = np.tanh(recipe(n, np.random.default_rng(100 * i + sum(map(ord, name)))) * .8)
        save(f"impact_{name}_{i + 1}.wav", x * np.minimum(1, (n - np.arange(n)) / 900), .9)
